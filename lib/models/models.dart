// lib/models/models.dart

class Dealer {
  final String id;
  final String? userId;
  final String businessName;
  final String ownerName;
  final String phone;
  final String email;
  final String location;
  final String region;
  final String? tinNumber;
  final String? logoUrl;
  final bool isVerified;
  final bool isActive;
  final DateTime createdAt;

  const Dealer({
    required this.id,
    this.userId,
    required this.businessName,
    required this.ownerName,
    required this.phone,
    required this.email,
    required this.location,
    required this.region,
    this.tinNumber,
    this.logoUrl,
    this.isVerified = false,
    this.isActive = true,
    required this.createdAt,
  });

  factory Dealer.fromJson(Map<String, dynamic> json) => Dealer(
    id: json['id'],
    userId: json['user_id'],
    businessName: json['business_name'],
    ownerName: json['owner_name'],
    phone: json['phone'],
    email: json['email'],
    location: json['location'] as String? ?? '',
    region: json['region'],
    tinNumber: json['tin_number'],
    logoUrl: json['logo_url'],
    isVerified: json['is_verified'] ?? false,
    isActive: json['is_active'] ?? true,
    createdAt: DateTime.parse(json['created_at']),
  );

  Map<String, dynamic> toJson() => {
    'business_name': businessName,
    'owner_name': ownerName,
    'phone': phone,
    'email': email,
    'location': location,
    'region': region,
    'tin_number': tinNumber,
    'logo_url': logoUrl,
  };
}

class Car {
  final String id;
  final String dealerId;
  final String make;
  final String model;
  final int year;
  final String color;
  final int mileage;
  final String? engineSize;
  final String transmission;
  final String fuelType;
  final String condition;
  final double price;
  final String? description;
  final bool isAvailable;
  final bool featured;
  final DateTime createdAt;
  final List<CarImage> images;
  final Dealer? dealer;

  /// Body style from the DB `category` column (e.g. "Sedan", "SUV", "Truck").
  final String category;

  const Car({
    required this.id,
    required this.dealerId,
    required this.make,
    required this.model,
    required this.year,
    required this.color,
    required this.mileage,
    this.engineSize,
    required this.transmission,
    required this.fuelType,
    required this.condition,
    required this.price,
    this.description,
    this.isAvailable = true,
    this.featured = false,
    required this.createdAt,
    this.images = const [],
    this.dealer,
    this.category = 'Other',
  });

  // ── Computed getters ──────────────────────────────────────────────────────

  String get fullName => '$year $make $model';

  /// URL of the primary image, or first image, or empty string.
  String get primaryImageUrl => images.isNotEmpty
      ? images.firstWhere((i) => i.isPrimary, orElse: () => images.first).imageUrl
      : '';

  /// Flat list of all image URLs.
  List<String> get imageUrls => images.map((i) => i.imageUrl).toList();

  /// Images filtered by angle key ('front','rear','sides','interior').
  List<CarImage> imagesByAngle(String angle) =>
      images.where((i) => i.angle == angle).toList();

  double get upfrontAmount => price * 0.5;
  double get remainingAmount => price * 0.5;

  double monthlyInstalment(int months, {double interestRate = 0}) {
    if (interestRate == 0) return remainingAmount / months;
    final totalInterest = remainingAmount * (interestRate / 100) * months;
    return (remainingAmount + totalInterest) / months;
  }

  factory Car.fromJson(Map<String, dynamic> json) => Car(
    id: json['id'],
    dealerId: json['dealer_id'],
    make: json['make'],
    model: json['model'],
    year: json['year'],
    color: json['color'] as String? ?? '',
    mileage: json['mileage'] ?? 0,
    engineSize: json['engine_size'],
    transmission: json['transmission'] as String? ?? 'Manual',
    fuelType: json['fuel_type'] as String? ?? 'Petrol',
    condition: json['condition'] as String? ?? 'Used',
    price: (json['price'] as num).toDouble(),
    description: json['description'],
    isAvailable: json['is_available'] ?? true,
    featured: json['featured'] ?? false,
    createdAt: DateTime.parse(json['created_at']),
    images: (json['car_images'] as List<dynamic>?)
        ?.map((i) => CarImage.fromJson(i))
        .toList() ?? [],
    dealer: json['dealers'] != null ? Dealer.fromJson(json['dealers']) : null,
    category: json['category'] as String? ?? 'Other',
  );

  Map<String, dynamic> toJson() => {
    'dealer_id': dealerId,
    'make': make,
    'model': model,
    'year': year,
    'color': color,
    'mileage': mileage,
    'engine_size': engineSize,
    'transmission': transmission,
    'fuel_type': fuelType,
    'condition': condition,
    'price': price,
    'description': description,
    'is_available': isAvailable,
    'featured': featured,
    'category': category,
  };
}

class CarImage {
  final String id;
  final String carId;
  final String imageUrl;
  final bool isPrimary;
  final int displayOrder;

  /// Angle this image belongs to: 'front' | 'rear' | 'sides' | 'interior'
  final String angle;

  const CarImage({
    required this.id,
    required this.carId,
    required this.imageUrl,
    this.isPrimary = false,
    this.displayOrder = 0,
    this.angle = 'front',
  });

  factory CarImage.fromJson(Map<String, dynamic> json) => CarImage(
    id: json['id'],
    carId: json['car_id'],
    imageUrl: json['url'] as String? ?? '',
    isPrimary: json['is_primary'] ?? false,
    displayOrder: json['display_order'] as int? ?? 0,
    angle: json['angle'] as String? ?? 'front',
  );
}

class InstalmentPlan {
  final String id;
  final String dealerId;
  final String planName;
  final double upfrontPercentage;
  final int durationMonths;
  final double interestRate;
  final double processingFee;
  final bool isActive;

  const InstalmentPlan({
    required this.id,
    required this.dealerId,
    required this.planName,
    required this.upfrontPercentage,
    required this.durationMonths,
    this.interestRate = 0,
    this.processingFee = 0,
    this.isActive = true,
  });

  String get label => '$durationMonths Months';

  factory InstalmentPlan.fromJson(Map<String, dynamic> json) => InstalmentPlan(
    id: json['id'],
    dealerId: json['dealer_id'],
    planName: json['plan_name'],
    upfrontPercentage: (json['upfront_percentage'] as num).toDouble(),
    durationMonths: json['duration_months'],
    interestRate: (json['interest_rate'] as num?)?.toDouble() ?? 0,
    processingFee: (json['processing_fee'] as num?)?.toDouble() ?? 0,
    isActive: json['is_active'] ?? true,
  );

  Map<String, dynamic> toJson() => {
    'dealer_id': dealerId,
    'plan_name': planName,
    'upfront_percentage': upfrontPercentage,
    'duration_months': durationMonths,
    'interest_rate': interestRate,
    'processing_fee': processingFee,
    'is_active': isActive,
  };
}

class Customer {
  final String id;
  final String? userId;
  final String fullName;
  final String phone;
  final String? email;
  final String? nationalId;
  final String? address;
  final String? region;
  final String? employmentStatus;
  final double? monthlyIncome;
  final DateTime createdAt;

  const Customer({
    required this.id,
    this.userId,
    required this.fullName,
    required this.phone,
    this.email,
    this.nationalId,
    this.address,
    this.region,
    this.employmentStatus,
    this.monthlyIncome,
    required this.createdAt,
  });

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
    id: json['id'],
    userId: json['user_id'],
    fullName: json['full_name'],
    phone: json['phone'],
    email: json['email'],
    nationalId: json['national_id'],
    address: json['address'],
    region: json['region'],
    employmentStatus: json['employment_status'],
    monthlyIncome: (json['monthly_income'] as num?)?.toDouble(),
    createdAt: DateTime.parse(json['created_at']),
  );

  Map<String, dynamic> toJson() => {
    'full_name': fullName,
    'phone': phone,
    'email': email,
    'national_id': nationalId,
    'address': address,
    'region': region,
    'employment_status': employmentStatus,
    'monthly_income': monthlyIncome,
  };
}

class Order {
  final String id;
  final String orderNumber;
  final String? customerId;
  final String carId;
  final String dealerId;
  final String? planId;
  final double carPrice;
  final double upfrontAmount;
  final double remainingAmount;
  final double interestAmount;
  final double processingFee;
  final double totalAmount;
  final double monthlyInstalment;
  final int durationMonths;
  final String status;
  final String? notes;
  final DateTime createdAt;
  final Customer? customer;
  final Car? car;
  final List<Payment> payments;

  const Order({
    required this.id,
    required this.orderNumber,
    this.customerId,
    required this.carId,
    required this.dealerId,
    this.planId,
    required this.carPrice,
    required this.upfrontAmount,
    required this.remainingAmount,
    this.interestAmount = 0,
    this.processingFee = 0,
    required this.totalAmount,
    required this.monthlyInstalment,
    required this.durationMonths,
    required this.status,
    this.notes,
    required this.createdAt,
    this.customer,
    this.car,
    this.payments = const [],
  });

  int get paymentsMade => payments.where((p) => p.status == 'Paid').length;
  double get totalPaid => payments.fold(0, (sum, p) => sum + p.amountPaid);
  double get remainingBalance => totalAmount - totalPaid;

  factory Order.fromJson(Map<String, dynamic> json) => Order(
    id: json['id'],
    orderNumber: json['order_number'],
    customerId: json['customer_id'],
    carId: json['car_id'],
    dealerId: json['dealer_id'],
    planId: json['plan_id'],
    carPrice: (json['car_price'] as num).toDouble(),
    upfrontAmount: (json['upfront_amount'] as num).toDouble(),
    remainingAmount: (json['remaining_amount'] as num).toDouble(),
    interestAmount: (json['interest_amount'] as num?)?.toDouble() ?? 0,
    processingFee: (json['processing_fee'] as num?)?.toDouble() ?? 0,
    totalAmount: (json['total_amount'] as num).toDouble(),
    monthlyInstalment: (json['monthly_instalment'] as num).toDouble(),
    durationMonths: json['duration_months'],
    status: json['status'],
    notes: json['notes'],
    createdAt: DateTime.parse(json['created_at']),
    customer: json['customers'] != null ? Customer.fromJson(json['customers']) : null,
    car: json['cars'] != null ? Car.fromJson(json['cars']) : null,
    payments: (json['payments'] as List<dynamic>?)
        ?.map((p) => Payment.fromJson(p))
        .toList() ?? [],
  );
}

class Payment {
  final String id;
  final String orderId;
  final int paymentNumber;
  final double amountDue;
  final double amountPaid;
  final DateTime dueDate;
  final DateTime? paidDate;
  final String? paymentMethod;
  final String? transactionReference;
  final String status;
  final String? notes;

  const Payment({
    required this.id,
    required this.orderId,
    required this.paymentNumber,
    required this.amountDue,
    required this.amountPaid,
    required this.dueDate,
    this.paidDate,
    this.paymentMethod,
    this.transactionReference,
    required this.status,
    this.notes,
  });

  bool get isUpfront => paymentNumber == 0;
  bool get isOverdue => status == 'Pending' && dueDate.isBefore(DateTime.now());

  factory Payment.fromJson(Map<String, dynamic> json) => Payment(
    id: json['id'],
    orderId: json['order_id'],
    paymentNumber: json['payment_number'],
    amountDue: (json['amount_due'] as num).toDouble(),
    amountPaid: (json['amount_paid'] as num?)?.toDouble() ?? 0,
    dueDate: DateTime.parse(json['due_date']),
    paidDate: json['paid_date'] != null ? DateTime.parse(json['paid_date']) : null,
    paymentMethod: json['payment_method'],
    transactionReference: json['transaction_reference'],
    status: json['status'],
    notes: json['notes'],
  );
}