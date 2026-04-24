// lib/screens/auth/login_screen.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../utils/constants.dart';
import '../../services/supabase_service.dart';
import 'register_screen.dart';
import '../dashboard/dashboard_screen.dart';

// ── Palette override for the new login design ────────────────────────────────
// Deep navy + electric teal + warm gold
const _kNavy      = Color(0xFF0A0F1E);
const _kNavyMid   = Color(0xFF111827);
const _kTeal      = Color(0xFF00C9A7);
const _kTealDark  = Color(0xFF00897B);
const _kGold      = Color(0xFFFFBE0B);
const _kSlate     = Color(0xFF1E2A3A);
const _kSlateLight = Color(0xFF2D3E52);
const _kTextDim   = Color(0xFF8899AA);
const _kWhite90   = Color(0xE6FFFFFF);

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  // ── State ──────────────────────────────────────────────────────────────────
  int _role = 1; // 0 = Customer, 1 = Car Dealer
  bool _loading = false;
  bool _obscure = true;

  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  final _service   = SupabaseService();

  // ── Animations ─────────────────────────────────────────────────────────────
  late final AnimationController _bgCtrl;
  late final AnimationController _cardCtrl;
  late final AnimationController _roleCtrl;
  late final Animation<double> _cardFade;
  late final Animation<Offset> _cardSlide;
  late final Animation<double> _roleSlide; // 0 → dealer side, 1 → customer side

  @override
  void initState() {
    super.initState();

    _bgCtrl = AnimationController(vsync: this,
        duration: const Duration(seconds: 12))..repeat(reverse: true);

    _cardCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 900));
    _cardFade  = CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOut);
    _cardSlide = Tween(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOutCubic));

    _roleCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 400));
    _roleSlide = CurvedAnimation(parent: _roleCtrl, curve: Curves.easeInOut);

    _cardCtrl.forward();
    // start as dealer (role=1), pill already at right
    _roleCtrl.value = 1.0;
  }

  void _switchRole(int r) {
    if (_role == r) return;
    setState(() => _role = r);
    if (r == 0) {
      _roleCtrl.reverse();
    } else {
      _roleCtrl.forward();
    }
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    _cardCtrl.dispose();
    _roleCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kNavy,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          // Animated mesh background
          _AnimatedMesh(controller: _bgCtrl),

          // Scrollable content
          SafeArea(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 36),
                  _buildLogo(),
                  const SizedBox(height: 32),
                  _buildRoleToggle(),
                  const SizedBox(height: 28),
                  _buildCard(),
                  const SizedBox(height: 24),
                  _buildRegisterRow(),
                  const SizedBox(height: 20),
                  _buildGuestButton(),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Logo ───────────────────────────────────────────────────────────────────
  Widget _buildLogo() {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_kTeal, _kTealDark],
            ),
            boxShadow: [
              BoxShadow(color: _kTeal.withOpacity(0.45),
                  blurRadius: 28, offset: const Offset(0, 10)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.asset(
              'assets/images/car-logo.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(
                  Icons.directions_car_rounded, color: Colors.white, size: 38),
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Gari Polepole',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Lipa Kidogo Kidogo · Pata Gari Lako',
          style: TextStyle(fontSize: 12, color: _kTextDim,
              fontStyle: FontStyle.italic),
        ),
      ],
    );
  }

  // ── Role toggle ────────────────────────────────────────────────────────────
  Widget _buildRoleToggle() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final toggleWidth = constraints.maxWidth;
        final pillWidth = (toggleWidth - 8) / 2; // 4px inset each side
        return Container(
          height: 48,
          decoration: BoxDecoration(
            color: _kSlate,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: _kSlateLight, width: 1.5),
          ),
          child: Stack(
            children: [
              // Sliding pill
              AnimatedBuilder(
                animation: _roleSlide,
                builder: (_, __) {
                  return Positioned(
                    left: 4 + _roleSlide.value * pillWidth,
                    top: 4,
                    bottom: 4,
                    width: pillWidth,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [_kTeal, _kTealDark],
                        ),
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: [
                          BoxShadow(color: _kTeal.withOpacity(0.4),
                              blurRadius: 12, offset: const Offset(0, 4)),
                        ],
                      ),
                    ),
                  );
                },
              ),
              // Labels
              Row(
                children: [
                  Expanded(child: _roleBtn(0, '👤  Mteja', Icons.person_outline)),
                  Expanded(child: _roleBtn(1, '🚗  Dealer', Icons.storefront_outlined)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _roleBtn(int idx, String label, IconData icon) {
    final active = _role == idx;
    return GestureDetector(
      onTap: () => _switchRole(idx),
      behavior: HitTestBehavior.opaque,
      child: AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 300),
        style: TextStyle(
          fontSize: 13,
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          color: active ? Colors.white : _kTextDim,
        ),
        child: Center(child: Text(label)),
      ),
    );
  }

  // ── Card ───────────────────────────────────────────────────────────────────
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
                // Card header
                Text(
                  _role == 1 ? 'Dealer Login' : 'Ingia kama Mteja',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _role == 1
                      ? 'Ingia kusimamia magari na maagizo yako'
                      : 'Angalia hali ya agizo lako',
                  style: TextStyle(fontSize: 13, color: _kTextDim),
                ),

                const SizedBox(height: 28),

                // Email
                _buildField(
                  controller: _emailCtrl,
                  label: 'Barua Pepe',
                  hint: 'mfano@email.com',
                  icon: Icons.alternate_email_rounded,
                  type: TextInputType.emailAddress,
                  validator: (v) => v!.isEmpty ? 'Ingiza email' : null,
                ),
                const SizedBox(height: 16),

                // Password
                _buildField(
                  controller: _passCtrl,
                  label: 'Nywila',
                  hint: '••••••••',
                  icon: Icons.lock_outline_rounded,
                  obscure: _obscure,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                      color: _kTextDim, size: 20,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                  validator: (v) =>
                      v!.length < 6 ? 'Nywila fupi sana' : null,
                ),

                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text('Umesahau nywila?',
                      style: TextStyle(fontSize: 12, color: _kTeal,
                          fontWeight: FontWeight.w600)),
                ),

                const SizedBox(height: 28),

                // Button
                _buildLoginButton(),

                if (_role == 0) ...[
                  const SizedBox(height: 20),
                  _buildCustomerNote(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? type,
    bool obscure = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _kSlateLight, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _kTeal, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.redAccent, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
        ),
      ],
    );
  }

  Widget _buildLoginButton() {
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
          onPressed: _loading ? null : _login,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: _loading
              ? const SizedBox(
                  width: 22, height: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5),
                )
              : Text(
                  _role == 1 ? 'INGIA KAMA DEALER' : 'INGIA KAMA MTEJA',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 1.2,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildCustomerNote() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kGold.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kGold.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: _kGold, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Wateja wanaingia kwa nambari ya simu iliyotumika wakati wa agizo.',
              style: TextStyle(fontSize: 12, color: _kGold.withOpacity(0.9),
                  height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  // ── Register row ───────────────────────────────────────────────────────────
  Widget _buildRegisterRow() {
    if (_role == 0) {
      // Customer: no self-registration
      return Text(
        'Wateja wanasajiliwa na dealer wakati wa agizo.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, color: _kTextDim, fontStyle: FontStyle.italic),
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('Dealer mpya? ',
            style: TextStyle(fontSize: 13, color: _kTextDim)),
        GestureDetector(
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const RegisterScreen())),
          child: const Text(
            'Jisajili Hapa →',
            style: TextStyle(fontSize: 13, color: _kTeal,
                fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }


  // ── Guest button ───────────────────────────────────────────────────────────
  Widget _buildGuestButton() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Divider(color: _kSlateLight, thickness: 1)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text("au", style: TextStyle(fontSize: 12, color: _kTextDim)),
            ),
            Expanded(child: Divider(color: _kSlateLight, thickness: 1)),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton.icon(
            onPressed: _continueAsGuest,
            icon: const Icon(Icons.explore_outlined, size: 18),
            label: const Text("ENDELEA BILA AKAUNTI",
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
            style: OutlinedButton.styleFrom(
              foregroundColor: _kTextDim,
              side: const BorderSide(color: _kSlateLight, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Tazama magari bila kuingia — usajili unahitajika kwa maagizo.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: _kTextDim, height: 1.5),
        ),
      ],
    );
  }

  void _continueAsGuest() {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const DashboardScreen(isGuest: true),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  // ── Auth ───────────────────────────────────────────────────────────────────
  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await _service.signIn(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );
      if (mounted) {
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => const DashboardScreen()));
      }
    } on AuthException catch (e) {
      if (mounted) {
        // Translate common Supabase auth errors to Swahili
        String message = e.message;
        if (message.toLowerCase().contains('invalid login credentials') ||
            message.toLowerCase().contains('invalid email or password')) {
          message = 'Barua pepe au nywila si sahihi. Tafadhali jaribu tena.';
        } else if (message.toLowerCase().contains('email not confirmed')) {
          message = 'Thibisha barua pepe yako kwanza kabla ya kuingia.';
        } else if (message.toLowerCase().contains('too many requests')) {
          message = 'Majaribio mengi. Subiri dakika chache kisha jaribu tena.';
        } else if (message.toLowerCase().contains('network')) {
          message = 'Tatizo la mtandao. Angalia muunganiko wako wa intaneti.';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 18),
                const SizedBox(width: 10),
                Expanded(child: Text(message,
                    style: const TextStyle(fontSize: 13))),
              ],
            ),
            backgroundColor: Colors.redAccent.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

// ── Animated mesh background ─────────────────────────────────────────────────
class _AnimatedMesh extends StatelessWidget {
  final AnimationController controller;
  const _AnimatedMesh({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) {
        return CustomPaint(
          painter: _MeshPainter(controller.value),
          child: const SizedBox.expand(),
        );
      },
    );
  }
}

class _MeshPainter extends CustomPainter {
  final double t;
  _MeshPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    // Base gradient
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_kNavy, Color(0xFF080D18)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Floating orbs
    _drawOrb(canvas, size,
        cx: size.width * (0.15 + 0.1 * math.sin(t * math.pi * 2)),
        cy: size.height * (0.2 + 0.08 * math.cos(t * math.pi * 2)),
        r: size.width * 0.45,
        color: _kTeal.withOpacity(0.06));

    _drawOrb(canvas, size,
        cx: size.width * (0.85 + 0.08 * math.cos(t * math.pi * 2)),
        cy: size.height * (0.6 + 0.1 * math.sin(t * math.pi * 2 + 1)),
        r: size.width * 0.4,
        color: const Color(0xFF1565C0).withOpacity(0.07));

    _drawOrb(canvas, size,
        cx: size.width * 0.5,
        cy: size.height * (0.85 + 0.06 * math.sin(t * math.pi * 2 + 2)),
        r: size.width * 0.3,
        color: _kGold.withOpacity(0.04));

    // Grid lines
    _drawGrid(canvas, size);
  }

  void _drawOrb(Canvas canvas, Size size,
      {required double cx, required double cy,
      required double r, required Color color}) {
    final paint = Paint()
      ..shader = RadialGradient(colors: [color, Colors.transparent])
          .createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r));
    canvas.drawCircle(Offset(cx, cy), r, paint);
  }

  void _drawGrid(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.025)
      ..strokeWidth = 0.5;
    const step = 40.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_MeshPainter old) => old.t != t;
}