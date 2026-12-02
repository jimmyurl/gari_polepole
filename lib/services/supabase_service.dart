// lib/services/supabase_service.dart
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  SupabaseClient get client => Supabase.instance.client;
  User? get currentUser => client.auth.currentUser;

  // ─── AUTH ───────────────────────────────────────────────────

  Future<AuthResponse> signUp({
    required String email,
    required String password,
  }) async {
    return await client.auth.signUp(email: email, password: password);
  }

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signOut() async => await client.auth.signOut();

  Stream<AuthState> get authStateChanges => client.auth.onAuthStateChange;

  // ─── DEALERS ────────────────────────────────────────────────

  Future<Dealer?> getCurrentDealer() async {
    if (currentUser == null) return null;
    final response = await client
        .from('dealers')
        .select()
        .eq('user_id', currentUser!.id)
        .maybeSingle();
    return response != null ? Dealer.fromJson(response) : null;
  }

  Future<Dealer> registerDealer(Map<String, dynamic> data) async {
    final response = await client
        .from('dealers')
        .insert({...data, 'user_id': currentUser!.id})
        .select()
        .single();
    return Dealer.fromJson(response);
  }

  Future<Dealer> updateDealer(String dealerId, Map<String, dynamic> data) async {
    final response = await client
        .from('dealers')
        .update(data)
        .eq('id', dealerId)
        .select()
        .single();
    return Dealer.fromJson(response);
  }

  Future<String?> uploadDealerLogo(String dealerId, File file) async {
    final ext = file.path.split('.').last;
    final path = 'dealers/$dealerId/logo.$ext';
    await client.storage.from('dealer-logos').upload(path, file,
        fileOptions: const FileOptions(upsert: true));
    return client.storage.from('dealer-logos').getPublicUrl(path);
  }

  // ─── CARS ────────────────────────────────────────────────────

  Future<List<Car>> getCarsForDealer(String dealerId) async {
    final response = await client
        .from('cars')
        .select('*, car_images(*)')
        .eq('dealer_id', dealerId)
        .order('created_at', ascending: false);
    return (response as List).map((e) => Car.fromJson(e)).toList();
  }

  // ✅ FIX: Removed `.eq('is_available', true)` — this column does not yet
  // exist in the cars table (error code 42703). The query now fetches ALL cars
  // so the home screen loads even before stock is added.
  //
  // Once you add an `is_available` boolean column to your `cars` table in
  // Supabase, uncomment the line marked [ENABLE LATER] below.
  //
  // For region filtering, we still use the safe two-step approach:
  //   Step 1 — get dealer IDs for the region from the dealers table.
  //   Step 2 — filter cars by those dealer IDs.
  // This avoids the PostgREST 42703 error from filtering a joined table column.
  Future<List<Car>> getAllAvailableCars({
    String? make,
    String? condition,
    double? maxPrice,
    String? region,
    int? maxMileage,
  }) async {
    // Step 1 (optional): resolve region → dealer IDs
    List<String>? dealerIds;
    if (region != null) {
      final dealerRows = await client
          .from('dealers')
          .select('id')
          .eq('region', region)
          .eq('is_active', true);
      dealerIds = (dealerRows as List).map((r) => r['id'] as String).toList();
      if (dealerIds.isEmpty) return [];
    }

    // Step 2: query cars — only filter on cars-table columns
    var query = client
        .from('cars')
        .select('*, car_images(*), dealers(business_name, region, is_verified)');
    // [ENABLE LATER] .eq('is_available', true)  ← uncomment once column exists

    if (make != null)       query = query.eq('make', make);
    if (condition != null)  query = query.eq('condition', condition);
    if (maxPrice != null)   query = query.lte('price', maxPrice);
    if (maxMileage != null) query = query.lte('mileage', maxMileage);
    if (dealerIds != null)  query = query.inFilter('dealer_id', dealerIds);

    final response = await query
        .order('created_at', ascending: false);

    return (response as List).map((e) => Car.fromJson(e)).toList();
  }

  Future<Car> addCar(Map<String, dynamic> data) async {
    final response = await client
        .from('cars')
        .insert(data)
        .select('*, car_images(*)')
        .single();
    return Car.fromJson(response);
  }

  Future<Car> updateCar(String carId, Map<String, dynamic> data) async {
    final response = await client
        .from('cars')
        .update(data)
        .eq('id', carId)
        .select('*, car_images(*)')
        .single();
    return Car.fromJson(response);
  }

  Future<void> deleteCar(String carId) async {
    await client.from('cars').delete().eq('id', carId);
  }

  Future<String> uploadCarImage(String carId, File file, int index) async {
    final ext = file.path.split('.').last;
    final path = 'cars/$carId/image_$index.$ext';
    await client.storage.from('car-images').upload(path, file,
        fileOptions: const FileOptions(upsert: true));
    return client.storage.from('car-images').getPublicUrl(path);
  }

  Future<void> addCarImage(String carId, String imageUrl,
      {bool isPrimary = false, int order = 0}) async {
    await client.from('car_images').insert({
      'car_id': carId,
      'image_url': imageUrl,
      'is_primary': isPrimary,
      'display_order': order,
    });
  }

  Future<void> deleteCarImage(String imageId) async {
    await client.from('car_images').delete().eq('id', imageId);
  }

  // ─── INSTALMENT PLANS ────────────────────────────────────────

  Future<List<InstalmentPlan>> getPlansForDealer(String dealerId) async {
    final response = await client
        .from('instalment_plans')
        .select()
        .eq('dealer_id', dealerId)
        .eq('is_active', true)
        .order('duration_months');
    return (response as List).map((e) => InstalmentPlan.fromJson(e)).toList();
  }

  Future<InstalmentPlan> addPlan(Map<String, dynamic> data) async {
    final response = await client
        .from('instalment_plans')
        .insert(data)
        .select()
        .single();
    return InstalmentPlan.fromJson(response);
  }

  Future<void> deletePlan(String planId) async {
    await client
        .from('instalment_plans')
        .update({'is_active': false})
        .eq('id', planId);
  }

  // ─── CUSTOMERS ───────────────────────────────────────────────

  Future<List<Customer>> getCustomersForDealer(String dealerId) async {
    final response = await client
        .from('customers')
        .select()
        .inFilter('id', await _getCustomerIdsForDealer(dealerId))
        .order('created_at', ascending: false);
    return (response as List).map((e) => Customer.fromJson(e)).toList();
  }

  Future<List<String>> _getCustomerIdsForDealer(String dealerId) async {
    final response = await client
        .from('orders')
        .select('customer_id')
        .eq('dealer_id', dealerId);
    return (response as List)
        .map((e) => e['customer_id'] as String)
        .toSet()
        .toList();
  }

  Future<Customer> addCustomer(Map<String, dynamic> data) async {
    final response = await client
        .from('customers')
        .insert(data)
        .select()
        .single();
    return Customer.fromJson(response);
  }

  // ─── ORDERS ──────────────────────────────────────────────────

  Future<List<Order>> getOrdersForDealer(String dealerId,
      {String? status}) async {
    var query = client
        .from('orders')
        .select('*, customers(*), cars(*, car_images(*)), payments(*)')
        .eq('dealer_id', dealerId);
    if (status != null) query = query.eq('status', status);
    final response = await query.order('created_at', ascending: false);
    return (response as List).map((e) => Order.fromJson(e)).toList();
  }

  Future<Order> getOrder(String orderId) async {
    final response = await client
        .from('orders')
        .select('*, customers(*), cars(*, car_images(*)), payments(*)')
        .eq('id', orderId)
        .single();
    return Order.fromJson(response);
  }

  Future<Order> createOrder(Map<String, dynamic> data) async {
    final response = await client
        .from('orders')
        .insert(data)
        .select('*, customers(*), cars(*, car_images(*))')
        .single();
    return Order.fromJson(response);
  }

  Future<Order> updateOrderStatus(String orderId, String status) async {
    final updateData = <String, dynamic>{'status': status};
    if (status == 'Approved') {
      updateData['approved_by'] = currentUser!.id;
      updateData['approved_at'] = DateTime.now().toIso8601String();
    }
    final response = await client
        .from('orders')
        .update(updateData)
        .eq('id', orderId)
        .select('*, customers(*), cars(*, car_images(*)), payments(*)')
        .single();
    return Order.fromJson(response);
  }

  // ─── PAYMENTS ────────────────────────────────────────────────

  Future<List<Payment>> getPaymentsForOrder(String orderId) async {
    final response = await client
        .from('payments')
        .select()
        .eq('order_id', orderId)
        .order('payment_number');
    return (response as List).map((e) => Payment.fromJson(e)).toList();
  }

  Future<Payment> recordPayment({
    required String paymentId,
    required double amountPaid,
    required String paymentMethod,
    String? transactionReference,
    String? notes,
  }) async {
    final response = await client
        .from('payments')
        .update({
          'amount_paid': amountPaid,
          'paid_date': DateTime.now().toIso8601String().split('T')[0],
          'payment_method': paymentMethod,
          'transaction_reference': transactionReference,
          'status': 'Paid',
          'notes': notes,
          'recorded_by': currentUser!.id,
        })
        .eq('id', paymentId)
        .select()
        .single();
    return Payment.fromJson(response);
  }

  // ─── LENDERS ─────────────────────────────────────────────────

  /// Lender ids this dealer has a financing contract with.
  /// Returns null when the `dealer_lenders` table is missing/empty/unreachable,
  /// so the app falls back to the built-in lender list instead of breaking.
  Future<Set<String>?> getLenderIdsForDealer(String dealerId) async {
    try {
      final rows = await client
          .from('dealer_lenders')
          .select('lender_id')
          .eq('dealer_id', dealerId)
          .eq('is_active', true);
      final ids = (rows as List).map((r) => r['lender_id'] as String).toSet();
      return ids.isEmpty ? null : ids;
    } catch (_) {
      return null;
    }
  }

  // ─── ANALYTICS ───────────────────────────────────────────────

  Future<Map<String, dynamic>> getDealerStats(String dealerId) async {
    final orders = await client
        .from('orders')
        .select('status, total_amount, monthly_instalment')
        .eq('dealer_id', dealerId);

    final orderList = orders as List;
    return {
      'total_orders': orderList.length,
      'active_orders':
          orderList.where((o) => o['status'] == 'Active').length,
      'completed_orders':
          orderList.where((o) => o['status'] == 'Completed').length,
      'pending_orders':
          orderList.where((o) => o['status'] == 'Pending').length,
      'total_revenue': orderList
          .where((o) => ['Active', 'Completed'].contains(o['status']))
          .fold(0.0, (sum, o) => sum + (o['total_amount'] as num)),
      'monthly_expected': orderList
          .where((o) => o['status'] == 'Active')
          .fold(0.0, (sum, o) => sum + (o['monthly_instalment'] as num)),
    };
  }
}