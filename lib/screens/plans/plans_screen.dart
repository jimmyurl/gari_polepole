// lib/screens/plans/plans_screen.dart
import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/supabase_service.dart';
import '../../models/models.dart';

class PlansScreen extends StatefulWidget {
  final Dealer? dealer;
  const PlansScreen({super.key, required this.dealer});

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
  final _service = SupabaseService();
  List<InstalmentPlan> _plans = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.dealer == null) return;
    setState(() => _loading = true);
    try {
      _plans = await _service.getPlansForDealer(widget.dealer!.id);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mipango ya Malipo'),
        automaticallyImplyLeading: false,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddPlanDialog,
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Mpango Mpya', style: TextStyle(color: Colors.white)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Info card
                    _buildInfoCard(),
                    const SizedBox(height: 20),
                    const Text('Mipango Yako',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    if (_plans.isEmpty)
                      _buildEmpty()
                    else
                      ..._plans.map((p) => _planCard(p)),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryLight],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.info_outline, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text('Jinsi Mipango Inavyofanya Kazi',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 12),
          _infoPoint('Mteja analipa 50% ya bei ya gari mara moja kama malipo ya kwanza'),
          _infoPoint('Kilichobaki (50%) kinagawanywa kwa miezi 6, 12, au 24'),
          _infoPoint('Unaweza kuweka riba kwa kila mpango'),
          _infoPoint('Ada ya usindikaji ni ya ziada na ya hiari'),
        ],
      ),
    );
  }

  Widget _infoPoint(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(color: AppColors.accentLight, fontSize: 16)),
          Expanded(
            child: Text(text, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Icon(Icons.schedule_outlined, size: 80, color: AppColors.border),
            const SizedBox(height: 16),
            const Text('Bado huna mipango ya malipo',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            const Text(
              'Unda mipango ya miezi 6, 12, au 24 ili wateja waweze kuchagua',
              style: TextStyle(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _showAddPlanDialog,
              icon: const Icon(Icons.add),
              label: const Text('Unda Mpango wa Kwanza'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _planCard(InstalmentPlan plan) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10)],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _monthColor(plan.durationMonths).withOpacity(0.1),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: _monthColor(plan.durationMonths),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text('${plan.durationMonths}',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(plan.planName,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      Text('${plan.durationMonths} Miezi ya Kulipa',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _confirmDelete(plan),
                  icon: const Icon(Icons.delete_outline, color: AppColors.error),
                ),
              ],
            ),
          ),
          // Details
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(child: _planStat(
                    'Malipo ya Kwanza', '${plan.upfrontPercentage.toStringAsFixed(0)}%',
                    Icons.payments_outlined, AppColors.primary)),
                Expanded(child: _planStat(
                    'Riba/Mwezi', '${plan.interestRate.toStringAsFixed(1)}%',
                    Icons.trending_up, AppColors.warning)),
                Expanded(child: _planStat(
                    'Ada ya Usindikaji',
                    plan.processingFee > 0
                        ? AppFormat.shortCurrency(plan.processingFee)
                        : 'Hakuna',
                    Icons.receipt_outlined, AppColors.info)),
              ],
            ),
          ),
          // Example calculation
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Mfano: Gari la TZS 20,000,000',
                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Malipo ya Kwanza:',
                        style: TextStyle(fontSize: 12)),
                    Text(AppFormat.currency(10000000),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Malipo/${plan.durationMonths} miezi:',
                        style: const TextStyle(fontSize: 12)),
                    Text(
                      AppFormat.currency(
                        (10000000 * (1 + plan.interestRate / 100 * plan.durationMonths)) /
                            plan.durationMonths,
                      ),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                          color: AppColors.primary),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _planStat(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color)),
        Text(label,
            style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
            textAlign: TextAlign.center),
      ],
    );
  }

  Color _monthColor(int months) {
    switch (months) {
      case 6: return AppColors.success;
      case 12: return AppColors.primary;
      case 24: return AppColors.info;
      default: return AppColors.textSecondary;
    }
  }

  // ─── ADD PLAN DIALOG ────────────────────────────────────────

  void _showAddPlanDialog() {
    final nameCtrl = TextEditingController();
    int selectedMonths = 12;
    final interestCtrl = TextEditingController(text: '0');
    final feeCtrl = TextEditingController(text: '0');
    bool saving = false;

    // Set default name based on month
    nameCtrl.text = 'Mpango wa Miezi 12';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 20),
              const Text('Unda Mpango Mpya',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),

              // Month selector
              const Text('Miezi ya Kulipa',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Row(
                children: AppConstants.instalmentDurations.map((m) {
                  final sel = selectedMonths == m;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setModalState(() {
                        selectedMonths = m;
                        nameCtrl.text = 'Mpango wa Miezi $m';
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: sel ? AppColors.primary : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: sel ? AppColors.primary : AppColors.border,
                              width: sel ? 2 : 1),
                        ),
                        child: Center(
                          child: Text('$m Miezi',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: sel ? Colors.white : AppColors.textPrimary)),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Jina la Mpango',
                  prefixIcon: Icon(Icons.label_outline),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: interestCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Riba % / Mwezi',
                        prefixIcon: Icon(Icons.percent),
                        hintText: '0',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: feeCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Ada ya Usindikaji (TZS)',
                        prefixIcon: Icon(Icons.receipt_outlined),
                        hintText: '0',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          setModalState(() => saving = true);
                          try {
                            await _service.addPlan({
                              'dealer_id': widget.dealer!.id,
                              'plan_name': nameCtrl.text.trim().isNotEmpty
                                  ? nameCtrl.text.trim()
                                  : 'Mpango wa Miezi $selectedMonths',
                              'upfront_percentage': 50.0,
                              'duration_months': selectedMonths,
                              'interest_rate': double.tryParse(interestCtrl.text) ?? 0,
                              'processing_fee':
                                  double.tryParse(feeCtrl.text.replaceAll(',', '')) ?? 0,
                            });
                            if (ctx.mounted) Navigator.pop(ctx);
                            _load();
                          } catch (e) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(content: Text('Hitilafu: $e'),
                                    backgroundColor: AppColors.error),
                              );
                            }
                          } finally {
                            setModalState(() => saving = false);
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          height: 20, width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('HIFADHI MPANGO'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(InstalmentPlan plan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Futa Mpango'),
        content: Text('Je, unataka kufuta "${plan.planName}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hapana')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Futa'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _service.deletePlan(plan.id);
      _load();
    }
  }
}
