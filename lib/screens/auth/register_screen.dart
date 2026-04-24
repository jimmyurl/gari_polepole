// lib/screens/auth/register_screen.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../utils/constants.dart';
import '../../services/supabase_service.dart';
import '../dashboard/dashboard_screen.dart';

// ── Same palette as login_screen ─────────────────────────────────────────────
const _kNavy       = Color(0xFF0A0F1E);
const _kNavyMid    = Color(0xFF111827);
const _kTeal       = Color(0xFF00C9A7);
const _kTealDark   = Color(0xFF00897B);
const _kGold       = Color(0xFFFFBE0B);
const _kSlate      = Color(0xFF1E2A3A);
const _kSlateLight = Color(0xFF2D3E52);
const _kTextDim    = Color(0xFF8899AA);

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with TickerProviderStateMixin {
  final _formKey   = GlobalKey<FormState>();
  final _service   = SupabaseService();
  int  _step       = 0;
  bool _loading    = false;
  bool _obscure    = true;

  // Controllers
  final _emailCtrl        = TextEditingController();
  final _passCtrl         = TextEditingController();
  final _businessNameCtrl = TextEditingController();
  final _ownerNameCtrl    = TextEditingController();
  final _phoneCtrl        = TextEditingController();
  final _locationCtrl     = TextEditingController();
  final _tinCtrl          = TextEditingController();
  String _selectedRegion  = AppConstants.tanzaniaRegions[1];

  // Animations
  late final AnimationController _bgCtrl;
  late final AnimationController _cardCtrl;
  late final Animation<double>   _cardFade;
  late final Animation<Offset>   _cardSlide;

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 12))
      ..repeat(reverse: true);
    _cardCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _cardFade  = CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOut);
    _cardSlide = Tween(begin: const Offset(0, 0.06), end: Offset.zero).animate(
        CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOutCubic));
    _cardCtrl.forward();
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    _cardCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _businessNameCtrl.dispose();
    _ownerNameCtrl.dispose();
    _phoneCtrl.dispose();
    _locationCtrl.dispose();
    _tinCtrl.dispose();
    super.dispose();
  }

  void _animateToStep(int s) {
    _cardCtrl.reset();
    setState(() => _step = s);
    _cardCtrl.forward();
  }

  // ── Build ───────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kNavy,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          _AnimatedMesh(controller: _bgCtrl),
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(children: [
                      const SizedBox(height: 4),
                      _buildHeader(),
                      const SizedBox(height: 20),
                      _buildStepIndicator(),
                      const SizedBox(height: 24),
                      _buildCard(),
                      const SizedBox(height: 28),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(children: [
        IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: _kTextDim, size: 20),
          onPressed: () {
            if (_step > 0) {
              _animateToStep(_step - 1);
            } else {
              Navigator.pop(context);
            }
          },
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: _kSlate,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _kSlateLight),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.storefront_outlined, color: _kTeal, size: 14),
              SizedBox(width: 6),
              Text('Usajili wa Dealer',
                  style: TextStyle(
                      fontSize: 11, color: _kTeal, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _buildHeader() {
    return Column(children: [
      Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_kTeal, _kTealDark]),
          boxShadow: [
            BoxShadow(color: _kTeal.withOpacity(0.4),
                blurRadius: 20, offset: const Offset(0, 8)),
          ],
        ),
        child: const Icon(Icons.directions_car_rounded,
            color: Colors.white, size: 28),
      ),
      const SizedBox(height: 12),
      const Text('Gari Polepole',
          style: TextStyle(
              fontSize: 22, fontWeight: FontWeight.w900,
              color: Colors.white, letterSpacing: -0.5)),
      const SizedBox(height: 4),
      Text('Fungua duka lako la magari leo',
          style: TextStyle(fontSize: 12, color: _kTextDim,
              fontStyle: FontStyle.italic)),
    ]);
  }

  Widget _buildStepIndicator() {
    return Row(children: [
      _stepDot(0, 'Akaunti'),
      Expanded(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          height: 2,
          decoration: BoxDecoration(
            gradient: _step >= 1
                ? const LinearGradient(colors: [_kTeal, _kTealDark])
                : null,
            color: _step >= 1 ? null : _kSlateLight,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
      _stepDot(1, 'Duka Lako'),
    ]);
  }

  Widget _stepDot(int idx, String label) {
    final done    = _step > idx;
    final current = _step == idx;
    return Column(children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 32, height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: (done || current)
              ? const LinearGradient(colors: [_kTeal, _kTealDark])
              : null,
          color: (done || current) ? null : _kSlate,
          border: Border.all(
              color: (done || current) ? _kTeal : _kSlateLight, width: 2),
          boxShadow: current
              ? [BoxShadow(color: _kTeal.withOpacity(0.4),
                  blurRadius: 10, offset: const Offset(0, 3))]
              : null,
        ),
        child: Center(
          child: done
              ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
              : Text('${idx + 1}',
                  style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700,
                    color: current ? Colors.white : _kTextDim,
                  )),
        ),
      ),
      const SizedBox(height: 4),
      Text(label,
          style: TextStyle(
            fontSize: 10,
            color: (done || current) ? _kTeal : _kTextDim,
            fontWeight: current ? FontWeight.w600 : FontWeight.w400,
          )),
    ]);
  }

  Widget _buildCard() {
    return FadeTransition(
      opacity: _cardFade,
      child: SlideTransition(
        position: _cardSlide,
        child: Container(
          decoration: BoxDecoration(
            color: _kNavyMid,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: _kSlateLight, width: 1.5),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.4),
                  blurRadius: 40, offset: const Offset(0, 20)),
            ],
          ),
          padding: const EdgeInsets.all(28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _step == 0 ? 'Taarifa za Akaunti' : 'Taarifa za Duka',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800,
                      color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  _step == 0
                      ? 'Tengeneza akaunti yako ya kuingia'
                      : 'Tuambie kuhusu duka lako la magari',
                  style: TextStyle(fontSize: 13, color: _kTextDim),
                ),
                const SizedBox(height: 24),
                if (_step == 0) ..._buildAccountFields()
                else            ..._buildDealerFields(),
                const SizedBox(height: 28),
                _buildActionButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildAccountFields() => [
    _field(
      controller: _emailCtrl,
      label: 'Barua Pepe',
      hint: 'mfano@email.com',
      icon: Icons.alternate_email_rounded,
      type: TextInputType.emailAddress,
      validator: (v) {
        if (v!.isEmpty) return 'Ingiza barua pepe';
        if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v)) {
          return 'Barua pepe si sahihi';
        }
        return null;
      },
    ),
    const SizedBox(height: 16),
    _field(
      controller: _passCtrl,
      label: 'Nywila (angalau herufi 6)',
      hint: '••••••••',
      icon: Icons.lock_outline_rounded,
      obscure: _obscure,
      suffixIcon: IconButton(
        icon: Icon(_obscure
            ? Icons.visibility_off_outlined
            : Icons.visibility_outlined,
            color: _kTextDim, size: 20),
        onPressed: () => setState(() => _obscure = !_obscure),
      ),
      validator: (v) => v!.length < 6 ? 'Nywila fupi sana' : null,
    ),
  ];

  List<Widget> _buildDealerFields() => [
    _field(
      controller: _businessNameCtrl,
      label: 'Jina la Duka',
      hint: 'e.g., Amani Motors',
      icon: Icons.storefront_outlined,
      validator: (v) => v!.isEmpty ? 'Ingiza jina la duka' : null,
    ),
    const SizedBox(height: 16),
    _field(
      controller: _ownerNameCtrl,
      label: 'Jina la Mmiliki',
      hint: 'Jina kamili',
      icon: Icons.person_outline_rounded,
      validator: (v) => v!.isEmpty ? 'Ingiza jina lako' : null,
    ),
    const SizedBox(height: 16),
    _field(
      controller: _phoneCtrl,
      label: 'Namba ya Simu',
      hint: '0712 000 000',
      icon: Icons.phone_outlined,
      type: TextInputType.phone,
      validator: (v) {
        if (v!.isEmpty) return 'Ingiza namba ya simu';
        if (v.replaceAll(RegExp(r'\D'), '').length < 10) {
          return 'Namba ya simu si sahihi';
        }
        return null;
      },
    ),
    const SizedBox(height: 16),
    // Region dropdown — styled dark
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Mkoa',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
              color: _kTextDim, letterSpacing: 0.4)),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(
        value: _selectedRegion,
        dropdownColor: _kNavyMid,
        style: const TextStyle(color: Colors.white, fontSize: 15),
        icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _kTextDim),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.location_on_outlined,
              color: _kTeal, size: 20),
          filled: true,
          fillColor: _kSlate,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _kSlateLight, width: 1.5)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _kTeal, width: 2)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
        items: AppConstants.tanzaniaRegions
            .map((r) => DropdownMenuItem(
                value: r,
                child: Text(r,
                    style: const TextStyle(color: Colors.white))))
            .toList(),
        onChanged: (v) => setState(() => _selectedRegion = v!),
        validator: (v) => v == null ? 'Chagua mkoa' : null,
      ),
    ]),
    const SizedBox(height: 16),
    _field(
      controller: _locationCtrl,
      label: 'Eneo la Duka',
      hint: 'e.g., Kariakoo, Dar es Salaam',
      icon: Icons.map_outlined,
      validator: (v) => v!.isEmpty ? 'Ingiza eneo' : null,
    ),
    const SizedBox(height: 16),
    _field(
      controller: _tinCtrl,
      label: 'Namba ya TIN (si lazima)',
      hint: 'Tax Identification Number',
      icon: Icons.receipt_outlined,
    ),
    const SizedBox(height: 16),
    Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kGold.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kGold.withOpacity(0.25)),
      ),
      child: Row(children: [
        const Icon(Icons.info_outline_rounded, color: _kGold, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Akaunti yako itakaguliwa na timu yetu kabla ya kuanza kutumika.',
            style: TextStyle(fontSize: 12,
                color: _kGold.withOpacity(0.9), height: 1.5),
          ),
        ),
      ]),
    ),
  ];

  Widget _buildActionButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [_kTeal, _kTealDark]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: _kTeal.withOpacity(0.4),
                blurRadius: 20, offset: const Offset(0, 8)),
          ],
        ),
        child: ElevatedButton(
          onPressed: _loading ? null : _onContinue,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
          ),
          child: _loading
              ? const SizedBox(width: 22, height: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5))
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _step == 1 ? 'JISAJILI SASA' : 'ENDELEA',
                      style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w800,
                        color: Colors.white, letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      _step == 1
                          ? Icons.check_circle_outline_rounded
                          : Icons.arrow_forward_rounded,
                      color: Colors.white, size: 18,
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? type,
    bool obscure = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
              color: _kTextDim, letterSpacing: 0.4)),
      const SizedBox(height: 8),
      TextFormField(
        controller: controller,
        keyboardType: type,
        obscureText: obscure,
        style: const TextStyle(color: Colors.white, fontSize: 15),
        validator: validator,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: _kTextDim.withOpacity(0.6), fontSize: 14),
          prefixIcon: Icon(icon, color: _kTeal, size: 20),
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: _kSlate,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _kSlateLight, width: 1.5)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _kTeal, width: 2)),
          errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
          focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.redAccent, width: 2)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    ]);
  }

  Future<void> _onContinue() async {
    if (_step == 0) {
      if (_emailCtrl.text.isEmpty || _passCtrl.text.length < 6) {
        _showError('Jaza taarifa zote sahihi');
        return;
      }
      _animateToStep(1);
    } else {
      if (!_formKey.currentState!.validate()) return;
      await _register();
    }
  }

  Future<void> _register() async {
    setState(() => _loading = true);
    try {
      final authResponse = await _service.signUp(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );
      if (authResponse.user == null) throw Exception('Haikuweza kuunda akaunti');

      await _service.registerDealer({
        'business_name': _businessNameCtrl.text.trim(),
        'owner_name':    _ownerNameCtrl.text.trim(),
        'phone':         _phoneCtrl.text.trim(),
        'email':         _emailCtrl.text.trim(),
        'location':      _locationCtrl.text.trim(),
        'region':        _selectedRegion,
        'tin_number':    _tinCtrl.text.trim().isNotEmpty
                            ? _tinCtrl.text.trim()
                            : null,
      });

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
          (_) => false,
        );
      }
    } on AuthException catch (e) {
      String msg = e.message;
      if (msg.toLowerCase().contains('already registered') ||
          msg.toLowerCase().contains('already exists')) {
        msg = 'Barua pepe hii tayari imesajiliwa. Ingia badala yake.';
      } else if (msg.toLowerCase().contains('weak password')) {
        msg = 'Nywila dhaifu sana. Ongeza herufi, nambari na alama.';
      }
      _showError(msg);
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.error_outline, color: Colors.white, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(msg, style: const TextStyle(fontSize: 13))),
      ]),
      backgroundColor: Colors.redAccent.shade700,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      duration: const Duration(seconds: 4),
    ));
  }
}

// ── Animated mesh background (shared with login) ──────────────────────────────
class _AnimatedMesh extends StatelessWidget {
  final AnimationController controller;
  const _AnimatedMesh({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) => CustomPaint(
        painter: _MeshPainter(controller.value),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _MeshPainter extends CustomPainter {
  final double t;
  _MeshPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_kNavy, Color(0xFF080D18)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    _drawOrb(canvas, size,
        cx: size.width * (0.15 + 0.1 * math.sin(t * math.pi * 2)),
        cy: size.height * (0.2 + 0.08 * math.cos(t * math.pi * 2)),
        r: size.width * 0.45, color: _kTeal.withOpacity(0.06));
    _drawOrb(canvas, size,
        cx: size.width * (0.85 + 0.08 * math.cos(t * math.pi * 2)),
        cy: size.height * (0.6 + 0.1 * math.sin(t * math.pi * 2 + 1)),
        r: size.width * 0.4, color: const Color(0xFF1565C0).withOpacity(0.07));
    _drawOrb(canvas, size,
        cx: size.width * 0.5,
        cy: size.height * (0.85 + 0.06 * math.sin(t * math.pi * 2 + 2)),
        r: size.width * 0.3, color: _kGold.withOpacity(0.04));
    _drawGrid(canvas, size);
  }

  void _drawOrb(Canvas canvas, Size size,
      {required double cx, required double cy,
      required double r, required Color color}) {
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..shader = RadialGradient(colors: [color, Colors.transparent])
            .createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)),
    );
  }

  void _drawGrid(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withOpacity(0.025)
      ..strokeWidth = 0.5;
    for (double x = 0; x < size.width; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = 0; y < size.height; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(_MeshPainter old) => old.t != t;
}