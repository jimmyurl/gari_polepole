// lib/screens/orders/orders_screen.dart
import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/supabase_service.dart';
import '../../models/models.dart';
import 'order_detail_screen.dart';

class OrdersScreen extends StatefulWidget {
  final Dealer? dealer;
  const OrdersScreen({super.key, required this.dealer});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin {
  final _service = SupabaseService();
  late TabController _tabController;
  List<Order> _orders = [];
  bool _loading = true;

  final _tabs = ['Yote', 'Inasubiri', 'Inaendelea', 'Imekamilika'];
  final _statuses = [null, 'Pending', 'Active', 'Completed'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    if (widget.dealer == null) return;
    setState(() => _loading = true);
    try {
      _orders = await _service.getOrdersForDealer(widget.dealer!.id);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Order> _filterOrders(String? status) {
    if (status == null) return _orders;
    return _orders.where((o) => o.status == status).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Maagizo'),
        automaticallyImplyLeading: false,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: AppColors.accent,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadOrders,
              child: TabBarView(
                controller: _tabController,
                children: _statuses
                    .map((s) => _buildOrderList(_filterOrders(s)))
                    .toList(),
              ),
            ),
    );
  }

  Widget _buildOrderList(List<Order> orders) {
    if (orders.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_outlined, size: 64, color: AppColors.border),
            SizedBox(height: 16),
            Text('Hakuna maagizo', style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (_, i) => _orderCard(orders[i]),
    );
  }

  Widget _orderCard(Order order) {
    final statusColor = _statusColor(order.status);
    final progress = order.durationMonths > 0
        ? order.paymentsMade / (order.durationMonths + 1)
        : 0.0;

    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => OrderDetailScreen(
              orderId: order.id, dealerId: widget.dealer!.id)))
          .then((_) => _loadOrders()),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(order.car?.fullName ?? 'Gari',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(order.status,
                      style: TextStyle(color: statusColor, fontWeight: FontWeight.w600, fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.person_outline, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(order.customer?.fullName ?? '—',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                const SizedBox(width: 12),
                const Icon(Icons.phone_outlined, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(order.customer?.phone ?? '—',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _infoChip('${AppFormat.currency(order.monthlyInstalment)}/mwezi',
                    AppColors.primary),
                _infoChip('${order.durationMonths} miezi', AppColors.textSecondary),
                _infoChip(order.orderNumber, AppColors.textHint),
              ],
            ),
            if (order.status == 'Active') ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                        backgroundColor: AppColors.border,
                        valueColor: const AlwaysStoppedAnimation(AppColors.success),
                        minHeight: 6,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('${order.paymentsMade}/${order.durationMonths + 1}',
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _infoChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w500)),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Active': return AppColors.success;
      case 'Pending': return AppColors.warning;
      case 'Completed': return AppColors.info;
      case 'Approved': return AppColors.primary;
      case 'Defaulted': return AppColors.error;
      case 'Upfront_Paid': return AppColors.primaryLight;
      default: return AppColors.textSecondary;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}
