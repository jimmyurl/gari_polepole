// lib/screens/orders/new_order_screen.dart
import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/supabase_service.dart';
import '../../models/models.dart';

class NewOrderScreen extends StatefulWidget {
  final Dealer dealer;
  const NewOrderScreen({super.key, required this.dealer});

  @override
  State<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends State<NewOrderScreen> {
  final _service = SupabaseService();
  final _formKey = GlobalKey<FormState>();
  int _step = 0;
  bool _loading = false;

  // Selected data
  Car? _selectedCar;
  int _selectedMonths = 12;
  InstalmentPlan? _selectedPlan;

  // Customer form
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _nationalIdCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  String? _employmentStatus;
  final _incomeCtrl = TextEditingController();
  String _customerRegion = AppConstants.tanzaniaRegions[1];
  final _notesCtrl = TextEditingController();

  List<Car> _cars = [];
  List<InstalmentPlan> _plans = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final cars = await _service.getCarsForDealer(widget.dealer.id);
      final plans = await _service.getPlansForDealer(widget.dealer.id);
      setState(() {
        _cars = cars.where((c) => c.isAvailable).toList();
        _plans = plans;
        if (_plans.isNotEmpty) {
          _selectedPlan = _plans.firstWhere(
              (p) => p.durationMonths == 12,
              orElse: () => _plans.first);
          _selectedMonths = _selectedPlan!.durationMonths;
        }
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Financial calculations
  double get carPrice => _selectedCar?.price ?? 0;
  double get upfrontAmount => carPrice * 0.5;
  double get remainingAmount => carPrice * 0.5;
  double get interestRate => _selectedPlan?.interestRate ?? 0;
  double get totalInterest => remainingAmount * (interestRate / 100) * _selectedMonths;
  double get processingFee => _selectedPlan?.processingFee ?? 0;
  double get monthlyInstalment => _selectedMonths > 0
      ? (remainingAmount + totalInterest) / _selectedMonths
      : 0;
  double get totalAmount => carPrice + totalInterest + processingFee;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Agizo Jipya'),
        leading: const BackButton(color: Colors.white),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_step + 1) / 3,
            backgroundColor: Colors.white24,
            valueColor: const AlwaysStoppedAnimation(AppColors.accent),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: _buildCurrentStep(),
            ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildCurrentStep() {
    switch (_step) {
      case 0: return _buildCarSelectionStep();
      case 1: return _buildPlanStep();
      case 2: return _buildCustomerStep();
      default: return const SizedBox.shrink();
    }
  }

  // ─── STEP 1: Car Selection ───────────────────────────────────
  Widget _buildCarSelectionStep() {
    return Column(
      children: [
        _stepHeader('Chagua Gari', 'Gari ambalo mteja anafanya agizo', 1),
        Expanded(
          child: _cars.isEmpty
              ? _emptyState('Hakuna magari yanayopatikana',
                  'Ongeza magari kwanza kabla ya kuunda agizo')
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _cars.length,
                  itemBuilder: (_, i) => _carTile(_cars[i]),
                ),
        ),
      ],
    );
  }

  Widget _carTile(Car car) {
    final selected = _selectedCar?.id == car.id;
    return GestureDetector(
      onTap: () => setState(() => _selectedCar = car),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 2.5 : 1,
          ),
          boxShadow: selected
              ? [BoxShadow(color: AppColors.primary.withOpacity(0.15), blurRadius: 12)]
              : [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4)],
        ),
        child: Row(
          children: [
            // Car image
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(14)),
              child: SizedBox(
                width: 110,
                height: 100,
                child: car.primaryImageUrl.isNotEmpty
                    ? Image.network(car.primaryImageUrl, fit: BoxFit.cover)
                    : Container(
                        color: AppColors.primary.withOpacity(0.1),
                        child: const Icon(Icons.directions_car,
                            size: 40, color: AppColors.primary),
                      ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(car.fullName,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _chip(car.condition),
                        const SizedBox(width: 6),
                        _chip(car.transmission),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(AppFormat.currency(car.price),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary)),
                    Text('Malipo ya kwanza: ${AppFormat.currency(car.price * 0.5)}',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ),
            if (selected)
              const Padding(
                padding: EdgeInsets.only(right: 12),
                child: Icon(Icons.check_circle, color: AppColors.primary, size: 28),
              ),
          ],
        ),
      ),
    );
  }

  // ─── STEP 2: Plan & Calculator ───────────────────────────────
  Widget _buildPlanStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stepHeader('Chagua Mpango', 'Chagua idadi ya miezi ya kulipa', 2),
          const SizedBox(height: 4),

          // Months selector
          const Text('Miezi ya Kulipa',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Row(
            children: AppConstants.instalmentDurations
                .map((months) => Expanded(child: _monthChip(months)))
                .toList(),
          ),

          const SizedBox(height: 24),

          // Financial breakdown card
          _buildCalculatorCard(),

          const SizedBox(height: 20),

          // Payment schedule preview
          _buildSchedulePreview(),
        ],
      ),
    );
  }

  Widget _monthChip(int months) {
    final selected = _selectedMonths == months;
    // Find plan for this duration
    final plan = _plans.where((p) => p.durationMonths == months).firstOrNull;

    return GestureDetector(
      onTap: () => setState(() {
        _selectedMonths = months;
        _selectedPlan = plan;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Text('$months',
                style: TextStyle(
                    fontSize: 26, fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : AppColors.textPrimary)),
            Text('Miezi',
                style: TextStyle(
                    fontSize: 11, color: selected ? Colors.white70 : AppColors.textSecondary)),
            if (plan?.interestRate != null && plan!.interestRate > 0) ...[
              const SizedBox(height: 4),
              Text('${plan.interestRate.toStringAsFixed(0)}%/mwezi',
                  style: TextStyle(
                      fontSize: 10, color: selected ? AppColors.accentLight : AppColors.warning)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCalculatorCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryDark, AppColors.primary],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_selectedCar!.fullName,
              style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 16),
          _calcRow('Bei ya Gari', AppFormat.currency(carPrice), large: true),
          const Divider(color: Colors.white24, height: 24),
          _calcRow('Malipo ya Kwanza (50%)', AppFormat.currency(upfrontAmount)),
          _calcRow('Inayobaki (50%)', AppFormat.currency(remainingAmount)),
          if (interestRate > 0)
            _calcRow('Riba ($interestRate%/mwezi)', AppFormat.currency(totalInterest),
                color: AppColors.accentLight),
          if (processingFee > 0)
            _calcRow('Ada ya Usindikaji', AppFormat.currency(processingFee),
                color: AppColors.accentLight),
          const Divider(color: Colors.white24, height: 24),
          _calcRow('Jumla', AppFormat.currency(totalAmount), bold: true),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Malipo/Mwezi',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                Text(AppFormat.currency(monthlyInstalment),
                    style: const TextStyle(
                        color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _calcRow(String label, String value,
      {bool large = false, bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  color: Colors.white70, fontSize: large ? 14 : 13)),
          Text(value,
              style: TextStyle(
                  color: color ?? Colors.white,
                  fontSize: large ? 16 : 14,
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildSchedulePreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Ratiba ya Malipo',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        // Upfront
        _scheduleRow(0, 'Leo - Malipo ya Kwanza', upfrontAmount,
            isUpfront: true),
        // First 3 months as preview
        for (int i = 1; i <= (_selectedMonths > 3 ? 3 : _selectedMonths); i++)
          _scheduleRow(
            i,
            'Mwezi $i',
            monthlyInstalment,
          ),
        if (_selectedMonths > 3)
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              '... + malipo ${_selectedMonths - 3} zaidi ya ${AppFormat.currency(monthlyInstalment)} kila mwezi',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ),
      ],
    );
  }

  Widget _scheduleRow(int num, String label, double amount,
      {bool isUpfront = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isUpfront ? AppColors.primary.withOpacity(0.08) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isUpfront ? AppColors.primary.withOpacity(0.3) : AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: isUpfront ? AppColors.primary : AppColors.surface,
            child: Text('$num',
                style: TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w700,
                    color: isUpfront ? Colors.white : AppColors.textSecondary)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
          Text(AppFormat.currency(amount),
              style: TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 13,
                  color: isUpfront ? AppColors.primary : AppColors.textPrimary)),
        ],
      ),
    );
  }

  // ─── STEP 3: Customer Info ───────────────────────────────────
  Widget _buildCustomerStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stepHeader('Taarifa za Mteja', 'Jaza taarifa za mnunuzi', 3),
          _field(_nameCtrl, 'Jina Kamili *', Icons.person_outline,
              validator: (v) => v!.isEmpty ? 'Ingiza jina' : null),
          _field(_phoneCtrl, 'Namba ya Simu *', Icons.phone_outlined,
              type: TextInputType.phone,
              validator: (v) => v!.isEmpty ? 'Ingiza simu' : null),
          _field(_emailCtrl, 'Barua Pepe', Icons.email_outlined,
              type: TextInputType.emailAddress),
          _field(_nationalIdCtrl, 'Namba ya Kitambulisho', Icons.badge_outlined),
          DropdownButtonFormField<String>(
            value: _customerRegion,
            decoration: const InputDecoration(
              labelText: 'Mkoa',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
            items: AppConstants.tanzaniaRegions
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (v) => setState(() => _customerRegion = v!),
          ),
          const SizedBox(height: 16),
          _field(_addressCtrl, 'Makazi', Icons.home_outlined),
          DropdownButtonFormField<String>(
            value: _employmentStatus,
            decoration: const InputDecoration(
              labelText: 'Hali ya Ajira',
              prefixIcon: Icon(Icons.work_outline),
            ),
            hint: const Text('Chagua...'),
            items: const [
              DropdownMenuItem(value: 'Employed', child: Text('Mfanyakazi')),
              DropdownMenuItem(value: 'Self-Employed', child: Text('Kujitegemea')),
              DropdownMenuItem(value: 'Business Owner', child: Text('Mfanyabiashara')),
              DropdownMenuItem(value: 'Other', child: Text('Nyingine')),
            ],
            onChanged: (v) => setState(() => _employmentStatus = v),
          ),
          const SizedBox(height: 16),
          _field(_incomeCtrl, 'Mapato/Mwezi (TZS)', Icons.account_balance_wallet_outlined,
              type: TextInputType.number),
          _field(_notesCtrl, 'Maelezo Mengine', Icons.notes_outlined, maxLines: 3),
          const SizedBox(height: 24),

          // Summary before submit
          _buildOrderSummary(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildOrderSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.activeBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.activeText.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Muhtasari wa Agizo',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const Divider(height: 20),
          _summaryRow('Gari', _selectedCar!.fullName),
          _summaryRow('Bei', AppFormat.currency(carPrice)),
          _summaryRow('Malipo ya Kwanza', AppFormat.currency(upfrontAmount)),
          _summaryRow('Miezi ya Kulipa', '$_selectedMonths miezi'),
          _summaryRow('Malipo/Mwezi', AppFormat.currency(monthlyInstalment)),
          _summaryRow('Jumla', AppFormat.currency(totalAmount)),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        ],
      ),
    );
  }

  // ─── HELPERS ────────────────────────────────────────────────

  Widget _stepHeader(String title, String subtitle, int stepNum) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Hatua $stepNum/3',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label, IconData icon,
      {TextInputType? type, String? Function(String?)? validator, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: ctrl,
        keyboardType: type,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
        ),
        validator: validator,
      ),
    );
  }

  Widget _chip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
    );
  }

  Widget _emptyState(String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.directions_car_outlined, size: 64, color: AppColors.border),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            const SizedBox(height: 8),
            Text(subtitle, textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  // ─── BOTTOM BAR ─────────────────────────────────────────────
  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          if (_step > 0)
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _step--),
                child: const Text('RUDI'),
              ),
            ),
          if (_step > 0) const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: _loading ? null : _onNext,
              child: _loading
                  ? const SizedBox(
                      height: 20, width: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : Text(
                      _step == 2 ? 'WASILISHA AGIZO' : 'ENDELEA',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onNext() async {
    if (_step == 0) {
      if (_selectedCar == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chagua gari kwanza'), backgroundColor: AppColors.warning),
        );
        return;
      }
      setState(() => _step = 1);
    } else if (_step == 1) {
      setState(() => _step = 2);
    } else {
      await _submitOrder();
    }
  }

  Future<void> _submitOrder() async {
    if (!_formKey.currentState!.validate()) return;
    if (_nameCtrl.text.isEmpty || _phoneCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jaza taarifa za lazima'), backgroundColor: AppColors.error),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      // Create customer
      final customer = await _service.addCustomer({
        'full_name': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'email': _emailCtrl.text.trim().isNotEmpty ? _emailCtrl.text.trim() : null,
        'national_id': _nationalIdCtrl.text.trim().isNotEmpty ? _nationalIdCtrl.text.trim() : null,
        'address': _addressCtrl.text.trim().isNotEmpty ? _addressCtrl.text.trim() : null,
        'region': _customerRegion,
        'employment_status': _employmentStatus,
        'monthly_income': _incomeCtrl.text.isNotEmpty
            ? double.tryParse(_incomeCtrl.text.replaceAll(',', ''))
            : null,
      });

      // Create order
      final order = await _service.createOrder({
        'customer_id': customer.id,
        'car_id': _selectedCar!.id,
        'dealer_id': widget.dealer.id,
        'plan_id': _selectedPlan?.id,
        'car_price': carPrice,
        'upfront_amount': upfrontAmount,
        'remaining_amount': remainingAmount,
        'interest_amount': totalInterest,
        'processing_fee': processingFee,
        'total_amount': totalAmount,
        'monthly_instalment': monthlyInstalment,
        'duration_months': _selectedMonths,
        'status': 'Pending',
        'notes': _notesCtrl.text.trim().isNotEmpty ? _notesCtrl.text.trim() : null,
      });

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle, color: AppColors.success, size: 64),
                const SizedBox(height: 16),
                const Text('Agizo Limewasilishwa!',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(order.orderNumber,
                    style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Text(
                  'Agizo lako limepokelewa na linasubiri uthibitisho.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                child: const Text('SAWA'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hitilafu: ${e.toString()}'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _nationalIdCtrl.dispose();
    _addressCtrl.dispose();
    _incomeCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }
}
