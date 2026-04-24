// lib/screens/orders/order_detail_screen.dart
import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/supabase_service.dart';
import '../../models/models.dart';

class OrderDetailScreen extends StatefulWidget {
  final String orderId;
  final String dealerId;
  const OrderDetailScreen({
    super.key, required this.orderId, required this.dealerId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final _service = SupabaseService();
  Order? _order;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _order = await _service.getOrder(widget.orderId);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_order?.orderNumber ?? 'Agizo'),
        leading: const BackButton(color: Colors.white),
        actions: [
          if (_order?.status == 'Pending')
            TextButton.icon(
              onPressed: _approveOrder,
              icon: const Icon(Icons.check, color: Colors.white),
              label: const Text('Thibitisha', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _order == null
              ? const Center(child: Text('Agizo halipatikani'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildStatusCard(),
                        const SizedBox(height: 16),
                        _buildCarInfo(),
                        const SizedBox(height: 16),
                        _buildCustomerInfo(),
                        const SizedBox(height: 16),
                        _buildFinancialSummary(),
                        const SizedBox(height: 16),
                        _buildPaymentSchedule(),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildStatusCard() {
    final statusColor = _statusColor(_order!.status);
    final progress = _order!.durationMonths > 0
        ? _order!.paymentsMade / (_order!.durationMonths + 1)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Hali ya Agizo',
                  style: TextStyle(color: statusColor, fontWeight: FontWeight.w600)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(_order!.status,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          if (_order!.status == 'Active') ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Maendeleo ya Malipo',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                Text('${_order!.paymentsMade} / ${_order!.durationMonths + 1}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                backgroundColor: Colors.white,
                valueColor: AlwaysStoppedAnimation(statusColor),
                minHeight: 10,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Kilicholipwa: ${AppFormat.currency(_order!.totalPaid)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                Text('Kimebaki: ${AppFormat.currency(_order!.remainingBalance)}',
                    style: TextStyle(fontSize: 12, color: statusColor, fontWeight: FontWeight.w600)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCarInfo() {
    final car = _order!.car;
    if (car == null) return const SizedBox.shrink();
    return _sectionCard(
      'Taarifa za Gari',
      Icons.directions_car,
      [
        _infoRow('Gari', car.fullName),
        _infoRow('Rangi', car.color),
        _infoRow('Hali', car.condition),
        _infoRow('Transmission', car.transmission),
        _infoRow('Mwendo', car.fuelType),
        if (car.mileage > 0) _infoRow('Kilomita', '${car.mileage.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},')} km'),
      ],
    );
  }

  Widget _buildCustomerInfo() {
    final customer = _order!.customer;
    if (customer == null) return const SizedBox.shrink();
    return _sectionCard(
      'Taarifa za Mteja',
      Icons.person,
      [
        _infoRow('Jina', customer.fullName),
        _infoRow('Simu', customer.phone),
        if (customer.email != null) _infoRow('Email', customer.email!),
        if (customer.nationalId != null) _infoRow('Kitambulisho', customer.nationalId!),
        if (customer.region != null) _infoRow('Mkoa', customer.region!),
        if (customer.employmentStatus != null) _infoRow('Ajira', customer.employmentStatus!),
        if (customer.monthlyIncome != null)
          _infoRow('Mapato/Mwezi', AppFormat.currency(customer.monthlyIncome!)),
      ],
    );
  }

  Widget _buildFinancialSummary() {
    return _sectionCard(
      'Muhtasari wa Kifedha',
      Icons.account_balance_wallet,
      [
        _infoRow('Bei ya Gari', AppFormat.currency(_order!.carPrice)),
        _infoRow('Malipo ya Kwanza (50%)', AppFormat.currency(_order!.upfrontAmount)),
        _infoRow('Inayobaki (50%)', AppFormat.currency(_order!.remainingAmount)),
        if (_order!.interestAmount > 0)
          _infoRow('Riba', AppFormat.currency(_order!.interestAmount)),
        if (_order!.processingFee > 0)
          _infoRow('Ada ya Usindikaji', AppFormat.currency(_order!.processingFee)),
        _infoRow('Jumla', AppFormat.currency(_order!.totalAmount), bold: true),
        _infoRow('Malipo/Mwezi', AppFormat.currency(_order!.monthlyInstalment), highlight: true),
        _infoRow('Miezi', '${_order!.durationMonths} miezi'),
      ],
    );
  }

  Widget _buildPaymentSchedule() {
    final payments = List<Payment>.from(_order!.payments)
      ..sort((a, b) => a.paymentNumber.compareTo(b.paymentNumber));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Ratiba ya Malipo',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        if (payments.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.pendingBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.pendingText.withOpacity(0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: AppColors.pendingText),
                SizedBox(width: 12),
                Expanded(child: Text(
                  'Ratiba ya malipo itaundwa baada ya agizo kuthibitishwa.',
                  style: TextStyle(color: AppColors.pendingText),
                )),
              ],
            ),
          )
        else
          ...payments.map((p) => _paymentTile(p)),
      ],
    );
  }

  Widget _paymentTile(Payment payment) {
    Color statusColor;
    IconData icon;

    switch (payment.status) {
      case 'Paid':
        statusColor = AppColors.success;
        icon = Icons.check_circle;
        break;
      case 'Overdue':
        statusColor = AppColors.error;
        icon = Icons.warning;
        break;
      default:
        statusColor = payment.isOverdue ? AppColors.error : AppColors.warning;
        icon = payment.isOverdue ? Icons.warning : Icons.schedule;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        leading: CircleAvatar(
          radius: 20,
          backgroundColor: statusColor.withOpacity(0.1),
          child: Icon(icon, color: statusColor, size: 20),
        ),
        title: Text(
          payment.isUpfront ? 'Malipo ya Kwanza' : 'Malipo ${payment.paymentNumber}',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Text(
          'Tarehe: ${AppFormat.date(payment.dueDate)}',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(AppFormat.currency(payment.amountDue),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            if (payment.status != 'Paid' && _order!.status == 'Active' ||
                _order!.status == 'Approved' && payment.isUpfront)
              GestureDetector(
                onTap: () => _showPaymentDialog(payment),
                child: Container(
                  margin: const EdgeInsets.only(top: 2),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('Lipa', style: TextStyle(color: Colors.white, fontSize: 11)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─── ACTIONS ────────────────────────────────────────────────

  Future<void> _approveOrder() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Thibitisha Agizo'),
        content: const Text('Je, unataka kuthibitisha agizo hili? Ratiba ya malipo itaundwa.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hapana')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Ndio')),
        ],
      ),
    );

    if (confirmed != true) return;
    setState(() => _loading = true);
    try {
      await _service.updateOrderStatus(widget.orderId, 'Approved');
      await _load();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showPaymentDialog(Payment payment) {
    final methods = ['M-Pesa', 'Tigo Pesa', 'Airtel Money', 'Halopesa', 'Bank Transfer', 'Cash'];
    String selectedMethod = methods[0];
    final refCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 20),
              const Text('Rekodi Malipo',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('Kiasi: ${AppFormat.currency(payment.amountDue)}',
                  style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                value: selectedMethod,
                decoration: const InputDecoration(
                  labelText: 'Njia ya Malipo',
                  prefixIcon: Icon(Icons.payment),
                ),
                items: methods.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                onChanged: (v) => setModalState(() => selectedMethod = v!),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: refCtrl,
                decoration: const InputDecoration(
                  labelText: 'Namba ya Risiti/Kumbukumbu',
                  prefixIcon: Icon(Icons.confirmation_number_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Maelezo (si lazima)',
                  prefixIcon: Icon(Icons.notes),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await _recordPayment(
                      payment: payment,
                      method: selectedMethod,
                      ref: refCtrl.text,
                      notes: notesCtrl.text,
                    );
                  },
                  child: const Text('THIBITISHA MALIPO'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _recordPayment({
    required Payment payment,
    required String method,
    required String ref,
    required String notes,
  }) async {
    setState(() => _loading = true);
    try {
      await _service.recordPayment(
        paymentId: payment.id,
        amountPaid: payment.amountDue,
        paymentMethod: method,
        transactionReference: ref.isNotEmpty ? ref : null,
        notes: notes.isNotEmpty ? notes : null,
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✓ Malipo yamerekodiwa!'),
              backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hitilafu: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ─── HELPERS ────────────────────────────────────────────────

  Widget _sectionCard(String title, IconData icon, List<Widget> children) {
    return Container(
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
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ],
          ),
          const Divider(height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, {bool bold = false, bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          Text(value,
              style: TextStyle(
                fontWeight: bold || highlight ? FontWeight.w700 : FontWeight.w500,
                fontSize: highlight ? 15 : 13,
                color: highlight ? AppColors.primary : AppColors.textPrimary,
              )),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Active': return AppColors.success;
      case 'Pending': return AppColors.warning;
      case 'Completed': return AppColors.info;
      case 'Approved': return AppColors.primary;
      case 'Defaulted': return AppColors.error;
      default: return AppColors.textSecondary;
    }
  }
}
