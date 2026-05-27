// lib/screens/home/loan_application_screen.dart
// Customer-facing screen to apply for bank financing.
// Launched from CarDetailSheet when customer taps "Omba Mkopo wa Benki".

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/models.dart';

const _kNavy      = Color(0xFF0A0F1E);
const _kSlate     = Color(0xFF1E2A3A);
const _kSlateL    = Color(0xFF2D3E52);
const _kTeal      = Color(0xFF00C9A7);
const _kTealDark  = Color(0xFF00897B);
const _kGold      = Color(0xFFFFBE0B);
const _kTextDim   = Color(0xFF8899AA);
const _kWhite90   = Color(0xE6FFFFFF);

const _kBanks = [
  {'id': 'CRDB',    'name': 'CRDB Bank',    'emoji': '🏦', 'color': 0xFF16a34a,
   'rate': '16–22%', 'ltv': '80%', 'term': 'Hadi miaka 5'},
  {'id': 'NMB',     'name': 'NMB Bank',     'emoji': '🏛️', 'color': 0xFFdc2626,
   'rate': '17–24%', 'ltv': '75%', 'term': 'Hadi miaka 4'},
  {'id': 'NBC',     'name': 'NBC Bank',     'emoji': '🏢', 'color': 0xFF2563eb,
   'rate': '15–21%', 'ltv': '70%', 'term': 'Hadi miaka 5'},
  {'id': 'Stanbic', 'name': 'Stanbic Bank', 'emoji': '🌍', 'color': 0xFF7c3aed,
   'rate': '18–26%', 'ltv': '85%', 'term': 'Hadi miaka 6'},
];

const _kEmployment = ['Employed', 'Self-employed', 'Business owner', 'Other'];

class LoanApplicationScreen extends StatefulWidget {
  final Car car;
  final String dealerId;

  const LoanApplicationScreen({
    super.key,
    required this.car,
    required this.dealerId,
  });

  @override
  State<LoanApplicationScreen> createState() => _LoanApplicationScreenState();
}

class _LoanApplicationScreenState extends State<LoanApplicationScreen> {
  final _formKey       = GlobalKey<FormState>();
  final _nameCtrl      = TextEditingController();
  final _phoneCtrl     = TextEditingController();
  final _emailCtrl     = TextEditingController();
  final _nationalIdCtrl = TextEditingController();
  final _employerCtrl  = TextEditingController();
  final _incomeCtrl    = TextEditingController();
  final _downPayCtrl   = TextEditingController();

  String _employment   = 'Employed';
  int    _termMonths   = 36;
  final  Set<String> _selectedBanks = {};
  bool   _saving       = false;
  int    _step         = 0; // 0=personal 1=financial 2=banks 3=review

  @override
  void dispose() {
    for (final c in [_nameCtrl,_phoneCtrl,_emailCtrl,_nationalIdCtrl,
                     _employerCtrl,_incomeCtrl,_downPayCtrl]) c.dispose();
    super.dispose();
  }

  double get _carPrice    => widget.car.price;
  double get _downPayment => double.tryParse(_downPayCtrl.text) ?? (_carPrice * 0.2);
  double get _requested   => _carPrice - _downPayment;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedBanks.isEmpty) {
      _snack('Chagua benki moja angalau', isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final user = Supabase.instance.client.auth.currentUser;
      await Supabase.instance.client.from('loan_applications').insert({
        'car_id':           widget.car.id,
        'dealer_id':        widget.dealerId,
        'customer_id':      null, // link if customer profile exists
        'full_name':        _nameCtrl.text.trim(),
        'phone':            _phoneCtrl.text.trim(),
        'email':            _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
        'national_id':      _nationalIdCtrl.text.trim().isEmpty ? null : _nationalIdCtrl.text.trim(),
        'employment_status': _employment,
        'employer_name':    _employerCtrl.text.trim().isEmpty ? null : _employerCtrl.text.trim(),
        'monthly_income':   double.tryParse(_incomeCtrl.text),
        'car_price':        _carPrice,
        'requested_amount': _requested,
        'down_payment':     _downPayment,
        'loan_term_months': _termMonths,
        'preferred_banks':  _selectedBanks.toList(),
        'status':           'Submitted',
      });
      if (mounted) {
        Navigator.pop(context);
        _snack('Ombi lako limewasilishwa! Dealer atawasiliana nawe. ✓');
      }
    } catch (e) {
      _snack('Kosa: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.red : _kTeal,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kNavy,
      appBar: AppBar(
        backgroundColor: _kNavy,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _kWhite90),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Omba Mkopo wa Benki',
            style: TextStyle(color: _kWhite90, fontSize: 16, fontWeight: FontWeight.w700)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: _StepIndicator(currentStep: _step),
        ),
      ),
      body: Form(
        key: _formKey,
        child: IndexedStack(
          index: _step,
          children: [
            _buildStep0Personal(),
            _buildStep1Financial(),
            _buildStep2Banks(),
            _buildStep3Review(),
          ],
        ),
      ),
    );
  }

  // ── Step 0: Personal info ─────────────────────────────────────────────────
  Widget _buildStep0Personal() => _StepScaffold(
    title: 'Taarifa Zako',
    subtitle: 'Jaza maelezo yako ya kibinafsi',
    onNext: () {
      if (_nameCtrl.text.isEmpty || _phoneCtrl.text.isEmpty) {
        _snack('Jaza jina na simu', isError: true); return;
      }
      setState(() => _step = 1);
    },
    child: Column(children: [
      _field(_nameCtrl,      'Jina Kamili *',       hint: 'Juma Mwangi'),
      _field(_phoneCtrl,     'Namba ya Simu *',     hint: '+255712345678', keyboardType: TextInputType.phone),
      _field(_emailCtrl,     'Barua Pepe',          hint: 'email@mfano.com', keyboardType: TextInputType.emailAddress),
      _field(_nationalIdCtrl,'Namba ya Kitambulisho', hint: '19900101-12345-00001-0'),
      const SizedBox(height: 12),
      _dropLabel('Hali ya Ajira'),
      Container(
        decoration: _boxDeco,
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: _employment,
            dropdownColor: _kSlate,
            isExpanded: true,
            style: const TextStyle(color: _kWhite90, fontSize: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            onChanged: v => setState(() => _employment = v!),
            items: _kEmployment.map(e =>
              DropdownMenuItem(value: e, child: Text(e))).toList(),
          ),
        ),
      ),
      _field(_employerCtrl, 'Mwajiri / Kampuni', hint: 'Jina la kampuni'),
    ]),
  );

  // ── Step 1: Financial details ─────────────────────────────────────────────
  Widget _buildStep1Financial() => _StepScaffold(
    title: 'Maelezo ya Kifedha',
    subtitle: 'Tunahitaji hii kukupata mkopo bora',
    onBack: () => setState(() => _step = 0),
    onNext: () {
      if (_incomeCtrl.text.isEmpty) {
        _snack('Jaza mapato ya kila mwezi', isError: true); return;
      }
      setState(() => _step = 2);
    },
    child: Column(children: [
      // Car price summary
      Container(
        padding: const EdgeInsets.all(14),
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: _kTeal.withOpacity(0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _kTeal.withOpacity(0.2)),
        ),
        child: Column(children: [
          _summaryRow('Bei ya Gari', _fmt(_carPrice)),
          _summaryRow('Malipo ya Awali (20%)', _fmt(_carPrice * 0.2)),
          _summaryRow('Mkopo unaohitajika', _fmt(_carPrice * 0.8),
              highlight: true),
        ]),
      ),
      _field(_incomeCtrl, 'Mapato ya Kila Mwezi (TZS) *',
          hint: '1,200,000', keyboardType: TextInputType.number),
      _field(_downPayCtrl, 'Malipo ya Awali (TZS)',
          hint: _fmt(_carPrice * 0.2), keyboardType: TextInputType.number),
      const SizedBox(height: 16),
      _dropLabel('Muda wa Mkopo'),
      Row(children: [12, 24, 36, 48, 60, 72].map((m) {
        final sel = _termMonths == m;
        return Expanded(child: GestureDetector(
          onTap: () => setState(() => _termMonths = m),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(right: 6),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: sel ? _kTeal.withOpacity(0.15) : _kSlate,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: sel ? _kTeal : _kSlateL),
            ),
            child: Column(children: [
              Text('${m}', style: TextStyle(
                color: sel ? _kTeal : _kTextDim, fontWeight: FontWeight.w800, fontSize: 14)),
              Text('miezi', style: TextStyle(
                color: sel ? _kTeal : _kTextDim, fontSize: 9)),
            ]),
          ),
        ));
      }).toList()),
    ]),
  );

  // ── Step 2: Bank selection ────────────────────────────────────────────────
  Widget _buildStep2Banks() => _StepScaffold(
    title: 'Chagua Benki',
    subtitle: 'Unaweza kuchagua benki zaidi ya moja',
    onBack: () => setState(() => _step = 1),
    onNext: () {
      if (_selectedBanks.isEmpty) {
        _snack('Chagua benki moja angalau', isError: true); return;
      }
      setState(() => _step = 3);
    },
    child: Column(
      children: _kBanks.map((bank) {
        final sel = _selectedBanks.contains(bank['id']);
        final color = Color(bank['color'] as int);
        return GestureDetector(
          onTap: () => setState(() {
            sel ? _selectedBanks.remove(bank['id']) : _selectedBanks.add(bank['id'] as String);
          }),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: sel ? color.withOpacity(0.1) : _kSlate,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: sel ? color : _kSlateL, width: sel ? 2 : 1),
            ),
            child: Row(children: [
              Text(bank['emoji'] as String, style: const TextStyle(fontSize: 26)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(bank['name'] as String,
                  style: TextStyle(color: sel ? color : _kWhite90,
                    fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Row(children: [
                  _chip('Riba: ${bank['rate']}', color),
                  const SizedBox(width: 6),
                  _chip('LTV: ${bank['ltv']}', color),
                  const SizedBox(width: 6),
                  _chip(bank['term'] as String, color),
                ]),
              ])),
              Icon(
                sel ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                color: sel ? color : _kSlateL, size: 22,
              ),
            ]),
          ),
        );
      }).toList(),
    ),
  );

  // ── Step 3: Review & submit ───────────────────────────────────────────────
  Widget _buildStep3Review() => _StepScaffold(
    title: 'Kagua na Wasilisha',
    subtitle: 'Hakikisha taarifa zako ni sahihi',
    onBack: () => setState(() => _step = 2),
    nextLabel: _saving ? 'Inawasilisha...' : 'Wasilisha Ombi',
    onNext: _saving ? null : _submit,
    child: Column(children: [
      _reviewSection('Taarifa za Kibinafsi', [
        _reviewRow('Jina', _nameCtrl.text),
        _reviewRow('Simu', _phoneCtrl.text),
        if (_emailCtrl.text.isNotEmpty) _reviewRow('Barua Pepe', _emailCtrl.text),
        _reviewRow('Ajira', _employment),
      ]),
      const SizedBox(height: 12),
      _reviewSection('Maelezo ya Mkopo', [
        _reviewRow('Bei ya Gari', _fmt(_carPrice)),
        _reviewRow('Malipo ya Awali', _fmt(_downPayment)),
        _reviewRow('Mkopo', _fmt(_requested)),
        _reviewRow('Muda', '$_termMonths miezi'),
        _reviewRow('Mapato/Mwezi', _fmt(double.tryParse(_incomeCtrl.text) ?? 0)),
      ]),
      const SizedBox(height: 12),
      _reviewSection('Benki Zilizochaguliwa', [
        for (final b in _selectedBanks)
          _reviewRow('', _kBanks.firstWhere((x) => x['id'] == b)['name'] as String,
              icon: '🏦'),
      ]),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _kTeal.withOpacity(0.07),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _kTeal.withOpacity(0.2)),
        ),
        child: const Text(
          '📌 Ombi lako litatumwa kwa dealer ambaye atawasiliana na benki kwa niaba yako. '
          'Utapata jibu ndani ya siku 2–5 za kazi.',
          style: TextStyle(color: _kTextDim, fontSize: 12, height: 1.5),
        ),
      ),
    ]),
  );

  // ── Helpers ───────────────────────────────────────────────────────────────
  Widget _field(TextEditingController ctrl, String label,
      {String? hint, TextInputType? keyboardType}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _dropLabel(label),
        TextFormField(
          controller: ctrl,
          keyboardType: keyboardType,
          style: const TextStyle(color: _kWhite90, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: _kTextDim),
            filled: true,
            fillColor: _kSlate,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _kSlateL),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _kSlateL),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _kTeal, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ]),
    );

  Widget _chip(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: color.withOpacity(0.12),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
  );

  Widget _dropLabel(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(label, style: const TextStyle(
        color: _kTextDim, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
  );

  BoxDecoration get _boxDeco => BoxDecoration(
    color: _kSlate,
    borderRadius: BorderRadius.circular(10),
    border: Border.all(color: _kSlateL),
  );

  Widget _summaryRow(String label, String value, {bool highlight = false}) =>
    Padding(padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(color: _kTextDim, fontSize: 12)),
        Text(value, style: TextStyle(
          color: highlight ? _kTeal : _kWhite90,
          fontSize: 13, fontWeight: highlight ? FontWeight.w800 : FontWeight.w600)),
      ]));

  Widget _reviewSection(String title, List<Widget> rows) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _kSlate, borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _kSlateL),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(
          color: _kTextDim, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
      const SizedBox(height: 8),
      ...rows,
    ]),
  );

  Widget _reviewRow(String label, String value, {String? icon}) =>
    Padding(padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        if (icon != null) Text(icon + ' ', style: const TextStyle(fontSize: 13)),
        if (label.isNotEmpty) ...[
          Text(label + ': ', style: const TextStyle(color: _kTextDim, fontSize: 12)),
        ],
        Expanded(child: Text(value,
          style: const TextStyle(color: _kWhite90, fontSize: 12, fontWeight: FontWeight.w600))),
      ]));

  String _fmt(double n) => 'TZS ' + n.toStringAsFixed(0).replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
}

// ── Step scaffold (progress + nav buttons) ────────────────────────────────────
class _StepScaffold extends StatelessWidget {
  final String title, subtitle;
  final Widget child;
  final VoidCallback? onNext, onBack;
  final String? nextLabel;

  const _StepScaffold({
    required this.title, required this.subtitle,
    required this.child, this.onNext, this.onBack, this.nextLabel,
  });

  @override
  Widget build(BuildContext context) => Column(children: [
    Expanded(child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(
            color: _kWhite90, fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(color: _kTextDim, fontSize: 13)),
        const SizedBox(height: 20),
        child,
      ]),
    )),
    Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).padding.bottom + 16),
      child: Row(children: [
        if (onBack != null) ...[
          Expanded(child: OutlinedButton(
            onPressed: onBack,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: _kSlateL),
              foregroundColor: _kTextDim,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Nyuma'),
          )),
          const SizedBox(width: 12),
        ],
        Expanded(flex: 2, child: ElevatedButton(
          onPressed: onNext,
          style: ElevatedButton.styleFrom(
            backgroundColor: _kTeal,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Text(nextLabel ?? 'Endelea →',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
        )),
      ]),
    ),
  ]);
}

// ── Step indicator bar ────────────────────────────────────────────────────────
class _StepIndicator extends StatelessWidget {
  final int currentStep;
  const _StepIndicator({required this.currentStep});

  @override
  Widget build(BuildContext context) => Row(
    children: List.generate(4, (i) => Expanded(
      child: Container(
        height: 3,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: i <= currentStep ? _kTeal : _kSlateL,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    )),
  );
}