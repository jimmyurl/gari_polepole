// lib/screens/home/loan_application_screen.dart
// Loan application — microfinance financing flow (LOLC / Tujijenge pilot).
// Customer pays a 40–50% down payment to the dealer; the lender pays the rest
// and the customer repays the lender monthly. Rates shown are ESTIMATES only.
// pubspec.yaml dependencies needed:
//   image_picker: ^1.0.7
//   supabase_flutter: (already present)
// AndroidManifest: READ_EXTERNAL_STORAGE / CAMERA permissions
// Info.plist: NSCameraUsageDescription, NSPhotoLibraryUsageDescription

import '../../utils/palette.dart';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/models.dart';
import '../../services/supabase_service.dart';
import '../../utils/lenders.dart';

// ── Palette ───────────────────────────────────────────────────────────────────
const _kNavy      = Pal.bg;
const _kSlate     = Pal.card;
const _kSlateL    = Pal.cardHi;
const _kTeal      = Pal.blue;
const _kTealDark  = Pal.blueDark;
const _kGold      = Pal.gold;
const _kTextDim   = Pal.textDim;
const _kWhite90   = Pal.text;


const _kEmployment = ['Employed', 'Self-employed', 'Business owner', 'Other'];

// ── EMI helper ────────────────────────────────────────────────────────────────
/// Standard reducing-balance EMI formula
double _calcEMI(double principal, double annualRatePercent, int months) {
  if (months <= 0 || principal <= 0) return 0;
  final r = annualRatePercent / 100 / 12;
  if (r == 0) return principal / months;
  return principal * r * math.pow(1 + r, months) / (math.pow(1 + r, months) - 1);
}

// ─────────────────────────────────────────────────────────────────────────────
class LoanApplicationScreen extends StatefulWidget {
  final Car car;
  final String dealerId;
  const LoanApplicationScreen({super.key, required this.car, required this.dealerId});

  @override
  State<LoanApplicationScreen> createState() => _LoanApplicationScreenState();
}

class _LoanApplicationScreenState extends State<LoanApplicationScreen> {
  final _formKey        = GlobalKey<FormState>();
  final _nameCtrl       = TextEditingController();
  final _phoneCtrl      = TextEditingController();
  final _emailCtrl      = TextEditingController();
  final _nationalIdCtrl = TextEditingController();
  final _employerCtrl   = TextEditingController();
  final _incomeCtrl     = TextEditingController();

  String          _employment   = 'Employed';
  int             _termMonths   = 36;
  final Set<String> _selectedBanks = {};   // single lender per application
  int             _downPct      = 40;
  Set<String>?    _dealerLenderIds;          // null = no per-dealer config
  bool            _saving       = false;
  int             _step         = 0; // 0=personal 1=financial 2=banks 3=review

  // Document upload
  File?   _idFrontFile;
  File?   _idBackFile;
  File?   _payslipFile;
  bool    _uploadingDocs = false;
  final   _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    // Pre-select the first enabled lender (LOLC for the pilot).
    final first = kLenders.where((l) => l.enabled).toList();
    if (first.isNotEmpty) {
      _selectedBanks.add(first.first.id);
      _downPct = first.first.minDownPct;
    }
    _loadDealerLenders();
  }

  Future<void> _loadDealerLenders() async {
    final ids = await SupabaseService().getLenderIdsForDealer(widget.dealerId);
    if (!mounted || ids == null) return;
    setState(() {
      _dealerLenderIds = ids;
      // Drop a pre-selection the dealer has no contract with.
      _selectedBanks.removeWhere((id) => !ids.contains(id));
      final l = _selected;
      if (l != null) _downPct = _downPct.clamp(l.minDownPct, l.maxDownPct).toInt();
    });
  }

  bool _isAvailable(Lender l) =>
      l.enabled && (_dealerLenderIds == null || _dealerLenderIds!.contains(l.id));

  Lender? get _selected {
    for (final l in kLenders) {
      if (_selectedBanks.contains(l.id)) return l;
    }
    return null;
  }

  void _selectLender(Lender l) => setState(() {
        _selectedBanks..clear()..add(l.id);
        _downPct = _downPct.clamp(l.minDownPct, l.maxDownPct).toInt();
        if (!l.terms.contains(_termMonths)) _termMonths = l.terms.last;
      });

  @override
  void dispose() {
    for (final c in [_nameCtrl,_phoneCtrl,_emailCtrl,_nationalIdCtrl,_employerCtrl,_incomeCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  // ── Computed values ───────────────────────────────────────────────────────
  double get _carPrice    => widget.car.price;
  double get _downPayment => _carPrice * _downPct / 100;
  double get _requested   => _carPrice - _downPayment;

  double get _income => double.tryParse(
    _incomeCtrl.text.replaceAll(',', '').replaceAll(' ', '')) ?? 0;

  /// Estimated annual rate of the selected lender (placeholder until confirmed).
  double get _avgRate => _selected?.estimateRate ?? kPlaceholderRate;

  double get _emi => _calcEMI(_requested, _avgRate, _termMonths);

  double get _dsr => _income > 0 ? (_emi / _income) * 100 : 0;

  String get _dtiLabel {
    if (_income <= 0) return '—';
    if (_dsr < 30) return 'Nzuri ✓';
    if (_dsr < 50) return 'Inakubalika';
    return 'Juu sana ⚠';
  }

  Color get _dtiColor {
    if (_dsr < 30) return _kTeal;
    if (_dsr < 50) return _kGold;
    return Colors.redAccent;
  }

  // ── Document upload ───────────────────────────────────────────────────────
  Future<void> _pickImage(String slot) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: _kSlate,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: const Icon(Icons.camera_alt_rounded, color: _kTeal),
          title: const Text('Piga picha', style: TextStyle(color: _kWhite90)),
          onTap: () => Navigator.pop(context, ImageSource.camera),
        ),
        ListTile(
          leading: const Icon(Icons.photo_library_rounded, color: _kTeal),
          title: const Text('Chagua kutoka gallery', style: TextStyle(color: _kWhite90)),
          onTap: () => Navigator.pop(context, ImageSource.gallery),
        ),
      ])),
    );
    if (source == null) return;
    final xfile = await _picker.pickImage(source: source, imageQuality: 80);
    if (xfile == null) return;
    setState(() {
      final file = File(xfile.path);
      if (slot == 'front')   _idFrontFile = file;
      if (slot == 'back')    _idBackFile  = file;
      if (slot == 'payslip') _payslipFile = file;
    });
  }

  Future<String?> _uploadDoc(File file, String path) async {
    try {
      final bytes = await file.readAsBytes();
      await Supabase.instance.client.storage
          .from('loan_documents')
          .uploadBinary(path, bytes,
              fileOptions: const FileOptions(upsert: true));
      return Supabase.instance.client.storage
          .from('loan_documents')
          .getPublicUrl(path);
    } catch (_) {
      return null;
    }
  }

  // ── Submit ────────────────────────────────────────────────────────────────
  Future<void> _submit() async {
    if (_selectedBanks.isEmpty) {
      _snack('Chagua mkopeshaji', isError: true); return;
    }
    setState(() { _saving = true; _uploadingDocs = true; });
    try {
      final user = Supabase.instance.client.auth.currentUser;
      final uid  = user?.id ?? 'guest';
      final ts   = DateTime.now().millisecondsSinceEpoch;

      // Upload docs concurrently
      String? idFrontUrl, idBackUrl, payslipUrl;
      await Future.wait([
        if (_idFrontFile != null)
          _uploadDoc(_idFrontFile!, 'id_front/${uid}_$ts.jpg')
              .then((u) => idFrontUrl = u),
        if (_idBackFile  != null)
          _uploadDoc(_idBackFile!,  'id_back/${uid}_$ts.jpg')
              .then((u) => idBackUrl  = u),
        if (_payslipFile != null)
          _uploadDoc(_payslipFile!, 'payslip/${uid}_$ts.jpg')
              .then((u) => payslipUrl = u),
      ]);

      setState(() => _uploadingDocs = false);

      await Supabase.instance.client.from('loan_applications').insert({
        'car_id':             widget.car.id,
        'dealer_id':          widget.dealerId,
        'customer_id':        user?.id,
        'full_name':          _nameCtrl.text.trim(),
        'phone':              _phoneCtrl.text.trim(),
        'email':              _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
        'national_id':        _nationalIdCtrl.text.trim().isEmpty ? null : _nationalIdCtrl.text.trim(),
        'employment_status':  _employment,
        'employer_name':      _employerCtrl.text.trim().isEmpty ? null : _employerCtrl.text.trim(),
        'monthly_income':     _income > 0 ? _income : null,
        'car_price':          _carPrice,
        'requested_amount':   _requested,
        'down_payment':       _downPayment,
        'loan_term_months':   _termMonths,
        'estimated_emi':      _emi,
        'preferred_banks':    _selectedBanks.toList(),
        'status':             'Submitted',
        'id_front_url':       idFrontUrl,
        'id_back_url':        idBackUrl,
        'payslip_url':        payslipUrl,
      });

      if (mounted) {
        Navigator.pop(context);
        _snack('✓ Ombi limewasilishwa! Dealer atawasiliana nawe.');
      }
    } catch (e) {
      setState(() => _uploadingDocs = false);
      _snack('Kosa: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _snack(String msg, {bool isError = false}) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.redAccent : _kTeal,
      behavior: SnackBarBehavior.floating,
    ));

  // ── Build ─────────────────────────────────────────────────────────────────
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
        title: const Text('Omba Mkopo wa Gari',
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
      _field(_nameCtrl,       'Jina Kamili *',           hint: 'Juma Mwangi'),
      _field(_phoneCtrl,      'Namba ya Simu *',         hint: '+255712345678',  keyboardType: TextInputType.phone),
      _field(_emailCtrl,      'Barua Pepe',              hint: 'email@mfano.com', keyboardType: TextInputType.emailAddress),
      _field(_nationalIdCtrl, 'Namba ya Kitambulisho',   hint: '19900101-12345-00001-0'),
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
            onChanged: (v) { if (v != null) setState(() => _employment = v); },
            items: _kEmployment.map((e) =>
                DropdownMenuItem(value: e, child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text(e),
                ))).toList(),
          ),
        ),
      ),
      _field(_employerCtrl, 'Mwajiri / Kampuni', hint: 'Jina la kampuni'),

      // ── Document upload section ──────────────────────────────────────────
      const SizedBox(height: 20),
      _sectionHeader('📎 Pakia Nyaraka (si lazima lakini husaidia)'),
      const SizedBox(height: 4),
      const Text(
        'Nyaraka zitasaidia mkopeshaji kukujibu haraka zaidi.',
        style: TextStyle(color: _kTextDim, fontSize: 11),
      ),
      const SizedBox(height: 14),
      _docUploadTile(
        slot:  'front',
        label: 'Kitambulisho — Upande wa Mbele',
        icon:  Icons.badge_rounded,
        file:  _idFrontFile,
      ),
      const SizedBox(height: 10),
      _docUploadTile(
        slot:  'back',
        label: 'Kitambulisho — Upande wa Nyuma',
        icon:  Icons.flip_rounded,
        file:  _idBackFile,
      ),
      const SizedBox(height: 10),
      _docUploadTile(
        slot:  'payslip',
        label: 'Slip ya Mshahara (hiari)',
        icon:  Icons.receipt_long_rounded,
        file:  _payslipFile,
      ),
    ]),
  );

  Widget _docUploadTile({
    required String slot,
    required String label,
    required IconData icon,
    required File? file,
  }) {
    final uploaded = file != null;
    return GestureDetector(
      onTap: () => _pickImage(slot),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: uploaded ? _kTeal.withOpacity(0.08) : _kSlate,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: uploaded ? _kTeal.withOpacity(0.5) : _kSlateL,
            width: uploaded ? 1.5 : 1,
          ),
        ),
        child: Row(children: [
          // Preview or icon
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: uploaded
                ? Image.file(file!, width: 48, height: 40, fit: BoxFit.cover)
                : Container(
                    width: 48, height: 40,
                    color: _kSlateL,
                    child: Icon(icon, color: _kTextDim, size: 22),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(
              color: uploaded ? _kTeal : _kWhite90,
              fontSize: 12, fontWeight: FontWeight.w600,
            )),
            const SizedBox(height: 3),
            Text(uploaded ? '✓ Imepakiwa — gusa kubadilisha' : 'Gusa kupiga picha / kuchagua',
              style: const TextStyle(color: _kTextDim, fontSize: 10)),
          ])),
          Icon(
            uploaded ? Icons.check_circle_rounded : Icons.add_photo_alternate_rounded,
            color: uploaded ? _kTeal : _kTextDim, size: 20,
          ),
        ]),
      ),
    );
  }

  // ── Step 1: Financial + EMI calculator ───────────────────────────────────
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
          _summaryRow('Bei ya Gari',          _fmt(_carPrice)),
          _summaryRow('Malipo ya Awali ($_downPct%)', _fmt(_downPayment)),
          _summaryRow('Mkopo unaohitajika',   _fmt(_requested), highlight: true),
        ]),
      ),

      _field(_incomeCtrl, 'Mapato ya Kila Mwezi (TZS) *',
        hint: '1,200,000',
        keyboardType: TextInputType.number,
        onChanged: (_) => setState(() {}),
      ),

      // Down payment — chosen within the lender's range (e.g. 40–50%)
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _dropLabel('Malipo ya Awali'),
          Row(children: (_selected?.downPctOptions ?? [40, 45, 50]).map((p) {
            final sel = _downPct == p;
            return Expanded(child: GestureDetector(
              onTap: () => setState(() => _downPct = p),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: sel ? _kTeal.withOpacity(0.12) : _kSlate,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: sel ? _kTeal : _kSlateL),
                ),
                child: Column(children: [
                  Text('$p%', style: TextStyle(
                    color: sel ? _kTeal : _kTextDim,
                    fontWeight: FontWeight.w800, fontSize: 14)),
                  Text(_fmt(_carPrice * p / 100), style: TextStyle(
                    color: sel ? _kTeal : _kTextDim, fontSize: 9)),
                ]),
              ),
            ));
          }).toList()),
          const SizedBox(height: 4),
          Text(
            'Unamlipa dealer ${_fmt(_downPayment)} kwanza. Mkopeshaji analipa salio, kisha unamlipa mkopeshaji kila mwezi.',
            style: const TextStyle(color: _kTextDim, fontSize: 10, height: 1.4)),
        ]),
      ),

      // Loan term
      _dropLabel('Muda wa Mkopo'),
      Row(children: (_selected?.terms ?? const [12, 24, 36]).map((m) {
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
              Text('$m', style: TextStyle(
                color: sel ? _kTeal : _kTextDim,
                fontWeight: FontWeight.w800, fontSize: 14)),
              Text('miezi', style: TextStyle(
                color: sel ? _kTeal : _kTextDim, fontSize: 9)),
            ]),
          ),
        ));
      }).toList()),

      // ── Live EMI Calculator ──────────────────────────────────────────────
      const SizedBox(height: 20),
      _EmiCalculator(
        principal:   _requested,
        termMonths:  _termMonths,
        avgRate:     _avgRate,
        emi:         _emi,
        income:      _income,
        dsr:         _dsr,
        dsrLabel:    _dtiLabel,
        dsrColor:    _dtiColor,
        fmt:         _fmt,
        selectedBanks: _selectedBanks,
      ),
    ]),
  );

  // ── Step 2: Lender selection ───────────────────────────────────────────────
  Widget _buildStep2Banks() => _StepScaffold(
    title: 'Mkopeshaji Wako',
    subtitle: 'Kampuni ya fedha inayofanya kazi na dealer huyu',
    onBack: () => setState(() => _step = 1),
    onNext: () {
      if (_selectedBanks.isEmpty) {
        _snack('Chagua mkopeshaji', isError: true); return;
      }
      setState(() => _step = 3);
    },
    child: Column(children: [
      if (_income > 0) _EmiReminderBar(emi: _emi, fmt: _fmt),
      const SizedBox(height: 10),
      ...kLenders.map((l) {
        final available = _isAvailable(l);
        final sel   = available && _selectedBanks.contains(l.id);
        final color = Color(l.color);
        return Opacity(
          opacity: available ? 1 : 0.5,
          child: GestureDetector(
            onTap: available ? () => _selectLender(l) : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: sel ? color.withOpacity(0.08) : (available ? _kSlate : Pal.bgMid),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: sel ? color : _kSlateL, width: sel ? 2 : 1),
              ),
              child: Row(children: [
                Text(l.emoji, style: TextStyle(
                  fontSize: 26, color: available ? null : _kTextDim)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    Text(l.name, style: TextStyle(
                      color: sel ? color : _kWhite90,
                      fontSize: 14, fontWeight: FontWeight.w700)),
                    if (!available)
                      _chip('Inakuja hivi karibuni', _kTextDim)
                    else if (l.isMicrofinance)
                      _chip('Microfinance', color),
                  ]),
                  const SizedBox(height: 6),
                  if (available)
                    Wrap(spacing: 6, runSpacing: 4, children: [
                      _chip('Awali: ${l.minDownPct}–${l.maxDownPct}%', color),
                      _chip('Hadi miezi ${l.terms.last}', color),
                    ])
                  else
                    Text(
                      l.type == 'bank'
                          ? 'Mikopo ya benki itapatikana hivi karibuni.'
                          : 'Haipatikani kwa sasa.',
                      style: const TextStyle(color: _kTextDim, fontSize: 11)),
                  if (available && _income > 0 && _requested > 0) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Makadirio ~${_fmt(_calcEMI(_requested, l.estimateRate, _termMonths))}/mwezi',
                      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ],
                ])),
                Icon(
                  !available
                      ? Icons.lock_outline_rounded
                      : sel ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                  color: sel ? color : _kTextDim, size: 22,
                ),
              ]),
            ),
          ),
        );
      }),
      const SizedBox(height: 4),
      const Text(
        'Makadirio ni ya kukuonyesha tu, si ofa. Masharti ya mwisho (riba, ada, muda) yanatolewa na mkopeshaji.',
        textAlign: TextAlign.center,
        style: TextStyle(color: _kTextDim, fontSize: 10, height: 1.5)),
    ]),
  );

  // ── Step 3: Review & submit ───────────────────────────────────────────────
  Widget _buildStep3Review() => _StepScaffold(
    title: 'Kagua na Wasilisha',
    subtitle: 'Hakikisha taarifa zako ni sahihi',
    onBack: () => setState(() => _step = 2),
    nextLabel: _saving
        ? (_uploadingDocs ? 'Inapakia nyaraka...' : 'Inawasilisha...')
        : 'Wasilisha Ombi',
    onNext: _saving ? null : _submit,
    child: Column(children: [
      _reviewSection('Taarifa za Kibinafsi', [
        _reviewRow('Jina',       _nameCtrl.text),
        _reviewRow('Simu',       _phoneCtrl.text),
        if (_emailCtrl.text.isNotEmpty) _reviewRow('Email', _emailCtrl.text),
        _reviewRow('Ajira',      _employment),
        if (_employerCtrl.text.isNotEmpty) _reviewRow('Kampuni', _employerCtrl.text),
      ]),
      const SizedBox(height: 12),
      _reviewSection('Maelezo ya Mkopo', [
        _reviewRow('Bei ya Gari',   _fmt(_carPrice)),
        _reviewRow('Awali ($_downPct%)', _fmt(_downPayment)),
        _reviewRow('Mkopo',         _fmt(_requested)),
        _reviewRow('Muda',          '$_termMonths miezi'),
        _reviewRow('Mapato/Mwezi',  _income > 0 ? _fmt(_income) : '—'),
      ]),
      const SizedBox(height: 12),
      // EMI summary card in review
      _EmiCalculator(
        principal:    _requested,
        termMonths:   _termMonths,
        avgRate:      _avgRate,
        emi:          _emi,
        income:       _income,
        dsr:          _dsr,
        dsrLabel:     _dtiLabel,
        dsrColor:     _dtiColor,
        fmt:          _fmt,
        selectedBanks: _selectedBanks,
        compact:      true,
      ),
      const SizedBox(height: 12),
      _reviewSection('Mkopeshaji', [
        _reviewRow('', _selected?.name ?? '—'),
      ]),
      // Document status
      const SizedBox(height: 12),
      _reviewSection('Nyaraka', [
        _reviewRow('Kitambulisho (mbele)', _idFrontFile != null ? '✓ Imepakiwa' : 'Haijakupakiwa'),
        _reviewRow('Kitambulisho (nyuma)', _idBackFile  != null ? '✓ Imepakiwa' : 'Haijakupakiwa'),
        _reviewRow('Slip ya Mshahara',     _payslipFile  != null ? '✓ Imepakiwa' : 'Haijakupakiwa'),
      ]),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _kTeal.withOpacity(0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _kTeal.withOpacity(0.2)),
        ),
        child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('📌 ', style: TextStyle(fontSize: 14)),
          Expanded(child: Text(
            'Ombi lako litatumwa kwa dealer na mkopeshaji. Utapigiwa simu kuthibitisha masharti ya mwisho. Hakuna malipo yanayofanyika kupitia programu hii.',
            style: TextStyle(color: _kTextDim, fontSize: 12, height: 1.55),
          )),
        ]),
      ),
    ]),
  );

  // ── Helpers ───────────────────────────────────────────────────────────────
  Widget _field(TextEditingController ctrl, String label, {
    String? hint, TextInputType? keyboardType, ValueChanged<String>? onChanged,
  }) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _dropLabel(label),
        TextFormField(
          controller: ctrl,
          keyboardType: keyboardType,
          onChanged: onChanged,
          style: const TextStyle(color: _kWhite90, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: _kTextDim, fontSize: 13),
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
      color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(6)),
    child: Text(label, style: TextStyle(
      color: color, fontSize: 10, fontWeight: FontWeight.w600)),
  );

  Widget _dropLabel(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(label, style: const TextStyle(
      color: _kTextDim, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
  );

  Widget _sectionHeader(String label) => Align(
    alignment: Alignment.centerLeft,
    child: Text(label, style: const TextStyle(
      color: _kWhite90, fontSize: 13, fontWeight: FontWeight.w700)),
  );

  BoxDecoration get _boxDeco => BoxDecoration(
    color: _kSlate, borderRadius: BorderRadius.circular(10),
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

  Widget _reviewRow(String label, String value) =>
    Padding(padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        if (label.isNotEmpty) ...[
          Text('$label: ', style: const TextStyle(color: _kTextDim, fontSize: 12)),
        ],
        Expanded(child: Text(value, style: const TextStyle(
          color: _kWhite90, fontSize: 12, fontWeight: FontWeight.w600))),
      ]));

  String _fmt(double n) => 'TZS ' + n.toStringAsFixed(0)
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
}

// ─────────────────────────────────────────────────────────────────────────────
// Live EMI Calculator widget
// ─────────────────────────────────────────────────────────────────────────────
class _EmiCalculator extends StatelessWidget {
  final double   principal, avgRate, emi, income, dsr;
  final int      termMonths;
  final String   dsrLabel;
  final Color    dsrColor;
  final String   Function(double) fmt;
  final Set<String> selectedBanks;
  final bool     compact;

  const _EmiCalculator({
    required this.principal,
    required this.termMonths,
    required this.avgRate,
    required this.emi,
    required this.income,
    required this.dsr,
    required this.dsrLabel,
    required this.dsrColor,
    required this.fmt,
    required this.selectedBanks,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final totalPayable = emi * termMonths;
    final totalInterest = totalPayable - principal;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Pal.blueSoft,
            _kNavy,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kTeal.withOpacity(0.3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('💡 ', style: TextStyle(fontSize: 16)),
          const Text('Hesabu ya Mkopo',
            style: TextStyle(color: _kWhite90, fontSize: 13, fontWeight: FontWeight.w800)),
          const Spacer(),
          if (selectedBanks.isNotEmpty)
            Text('Riba (makadirio): ~${avgRate.toStringAsFixed(1)}%',
              style: TextStyle(color: _kTeal.withOpacity(0.8), fontSize: 11)),
        ]),
        const SizedBox(height: 14),

        // Big EMI number
        Center(child: Column(children: [
          Text(
            emi > 0 ? fmt(emi) : '—',
            style: TextStyle(
              color: emi > 0 ? _kTeal : _kTextDim,
              fontSize: compact ? 28 : 36,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
            ),
          ),
          Text('kwa mwezi (${termMonths} miezi)',
            style: const TextStyle(color: _kTextDim, fontSize: 11)),
        ])),

        if (!compact) ...[
          const SizedBox(height: 16),
          const Divider(color: Pal.cardHi),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _miniStat('Jumla ya Malipo', emi > 0 ? fmt(totalPayable) : '—', _kWhite90)),
            const SizedBox(width: 12),
            Expanded(child: _miniStat('Riba Jumla', emi > 0 ? fmt(totalInterest) : '—', Colors.redAccent.shade100)),
          ]),
        ],

        const SizedBox(height: 12),

        // DSR bar
        if (income > 0) ...[
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Mzigo wa Mapato (DSR)',
              style: TextStyle(color: _kTextDim, fontSize: 11)),
            Text(dsrLabel, style: TextStyle(
              color: dsrColor, fontSize: 11, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (dsr / 100).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: _kSlateL,
              valueColor: AlwaysStoppedAnimation<Color>(dsrColor),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'EMI ni ${dsr.toStringAsFixed(1)}% ya mapato yako ya kila mwezi. '
            '${dsr < 30 ? "Mzigo mzuri — nafasi nzuri ya kukubaliwa." : dsr < 50 ? "Inakubalika — ingiza mapato zaidi ili kupata kiwango bora." : "Mzigo mkubwa — fikiria awali kubwa zaidi au muda mrefu."}',
            style: const TextStyle(color: _kTextDim, fontSize: 10, height: 1.4),
          ),
        ] else ...[
          const Text('↑ Jaza mapato yako hapo juu kuona uchambuzi wa DSR',
            style: TextStyle(color: _kTextDim, fontSize: 10)),
        ],

        if (selectedBanks.isEmpty) ...[
          const SizedBox(height: 8),
          const Text('Makadirio tu — masharti ya mwisho yanatolewa na mkopeshaji',
            style: TextStyle(color: _kTextDim, fontSize: 10)),
        ],
      ]),
    );
  }

  Widget _miniStat(String label, String value, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: _kTextDim, fontSize: 10)),
      const SizedBox(height: 3),
      Text(value, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700)),
    ],
  );
}

// ── EMI reminder bar shown at top of bank selection step ─────────────────────
class _EmiReminderBar extends StatelessWidget {
  final double emi;
  final String Function(double) fmt;
  const _EmiReminderBar({required this.emi, required this.fmt});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: _kTeal.withOpacity(0.1),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: _kTeal.withOpacity(0.25)),
    ),
    child: Row(children: [
      const Text('💰 ', style: TextStyle(fontSize: 14)),
      Expanded(child: Text(
        'EMI iliyokadiriwa: ${emi > 0 ? fmt(emi) : "—"}/mwezi — makadirio tu',
        style: const TextStyle(color: _kTeal, fontSize: 11, fontWeight: FontWeight.w600),
      )),
    ]),
  );
}

// ── Step scaffold ─────────────────────────────────────────────────────────────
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
        const SizedBox(height: 20),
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

// ── Step indicator ────────────────────────────────────────────────────────────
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