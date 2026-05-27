// lib/screens/auth/login_screen.dart
//
// Redesigned login — stripped back, spacious, focused.
// One card, clear hierarchy, no clutter.
//
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../utils/constants.dart';
import '../../services/supabase_service.dart';
import 'register_screen.dart';
import '../dashboard/dashboard_screen.dart';

const _kNavy      = Color(0xFF0A0F1E);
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
  int  _role    = 1; // 0 = Customer, 1 = Dealer
  bool _loading = false;
  bool _obscure = true;

  final _formKey   = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  final _service   = SupabaseService();

  late final AnimationController _bgCtrl;
  late final AnimationController _entryCtrl;
  late final AnimationController _roleCtrl;
  late final Animation<double> _entryFade;
  late final Animation<Offset> _entrySlide;
  late final Animation<double> _roleAnim;

  @override
  void initState() {
    super.initState();

    _bgCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 14))
      ..repeat(reverse: true);

    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _entryFade  = CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut);
    _entrySlide = Tween(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutCubic));

    _roleCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _roleAnim = CurvedAnimation(parent: _roleCtrl, curve: Curves.easeInOut);

    _entryCtrl.forward();
    _roleCtrl.value = 1.0; // start as Dealer
  }

  void _switchRole(int r) {
    if (_role == r) return;
    setState(() => _role = r);
    r == 0 ? _roleCtrl.reverse() : _roleCtrl.forward();
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    _entryCtrl.dispose();
    _roleCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kNavy,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          _AnimatedMesh(controller: _bgCtrl),
          SafeArea(
            child: FadeTransition(
              opacity: _entryFade,
              child: SlideTransition(
                position: _entrySlide,
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 52),
                      _buildHeader(),
                      const SizedBox(height: 40),
                      _buildRoleToggle(),
                      const SizedBox(height: 32),
                      _buildForm(),
                      const SizedBox(height: 28),
                      _buildSubmitButton(),
                      const SizedBox(height: 24),
                      _buildFooterLinks(),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Header: logo + title + subtitle ───────────────────────────────────────
  Widget _buildHeader() {
    return Row(
      children: [
        // Small logo mark
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_kTeal, _kTealDark],
            ),
            boxShadow: [
              BoxShadow(color: _kTeal.withOpacity(0.4),
                  blurRadius: 20, offset: const Offset(0, 8)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              'assets/images/car-logo.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(
                  Icons.directions_car_rounded, color: Colors.white, size: 28),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Gari Polepole',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              'Karibu tena',
              style: TextStyle(fontSize: 13, color: _kTextDim),
            ),
          ],
        ),
      ],
    );
  }

  // ── Role toggle — compact pill ─────────────────────────────────────────────
  Widget _buildRoleToggle() {
    return LayoutBuilder(
      builder: (_, constraints) {
        final pillW = (constraints.maxWidth - 8) / 2;
        return Container(
          height: 44,
          decoration: BoxDecoration(
            color: _kSlate,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: _kSlateLight, width: 1),
          ),
          child: Stack(
            children: [
              // Sliding pill
              AnimatedBuilder(
                animation: _roleAnim,
                builder: (_, __) => Positioned(
                  left: 4 + _roleAnim.value * pillW,
                  top: 4, bottom: 4,
                  width: pillW,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [_kTeal, _kTealDark]),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [BoxShadow(
                          color: _kTeal.withOpacity(0.35),
                          blurRadius: 10, offset: const Offset(0, 3))],
                    ),
                  ),
                ),
              ),
              Row(children: [
                Expanded(child: _roleBtn(0, '👤  Mteja')),
                Expanded(child: _roleBtn(1, '🚗  Dealer')),
              ]),
            ],
          ),
        );
      },
    );
  }

  Widget _roleBtn(int idx, String label) {
    final active = _role == idx;
    return GestureDetector(
      onTap: () => _switchRole(idx),
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 280),
          style: TextStyle(
            fontSize: 13,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? Colors.white : _kTextDim,
          ),
          child: Text(label),
        ),
      ),
    );
  }

  // ── Form fields ────────────────────────────────────────────────────────────
  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Email label
          Text(
            _role == 0 ? 'Nambari ya Simu / Barua Pepe' : 'Barua Pepe',
            style: const TextStyle(
                color: _kTextDim, fontSize: 12, fontWeight: FontWeight.w600,
                letterSpacing: 0.4),
          ),
          const SizedBox(height: 8),
          _inputField(
            controller: _emailCtrl,
            hint: _role == 0 ? '0712 345 678 au email@mail.com' : 'email@dealership.com',
            icon: Icons.alternate_email_rounded,
            keyboardType: _role == 0
                ? TextInputType.phone
                : TextInputType.emailAddress,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Jaza sehemu hii' : null,
          ),
          const SizedBox(height: 20),
          Text(
            'Nywila',
            style: const TextStyle(
                color: _kTextDim, fontSize: 12, fontWeight: FontWeight.w600,
                letterSpacing: 0.4),
          ),
          const SizedBox(height: 8),
          _inputField(
            controller: _passCtrl,
            hint: '••••••••',
            icon: Icons.lock_outline_rounded,
            obscure: _obscure,
            suffixIcon: GestureDetector(
              onTap: () => setState(() => _obscure = !_obscure),
              child: Icon(
                _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: _kTextDim, size: 18,
              ),
            ),
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Jaza nywila' : null,
          ),

          // Customer hint (only when customer tab active)
          if (_role == 0) ...[
            const SizedBox(height: 12),
            Row(children: [
              const Icon(Icons.info_outline_rounded, color: _kGold, size: 14),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Tumia nambari ya simu uliyotumia wakati wa agizo.',
                  style: TextStyle(
                      fontSize: 11, color: _kGold.withOpacity(0.85), height: 1.4),
                ),
              ),
            ]),
          ],
        ],
      ),
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    Widget? suffixIcon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(color: _kWhite90, fontSize: 15),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: _kTextDim.withOpacity(0.6), fontSize: 14),
        prefixIcon: Icon(icon, color: _kTextDim, size: 18),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: _kSlate,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _kSlateLight, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _kSlateLight, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _kTeal, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.redAccent.shade200, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.redAccent.shade200, width: 1.5),
        ),
      ),
    );
  }

  // ── Submit button ──────────────────────────────────────────────────────────
  Widget _buildSubmitButton() {
    return GestureDetector(
      onTap: _loading ? null : _login,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 54,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: _loading
                ? [_kTealDark, _kTealDark]
                : [_kTeal, _kTealDark],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: _loading
              ? []
              : [BoxShadow(
                  color: _kTeal.withOpacity(0.4),
                  blurRadius: 18, offset: const Offset(0, 7))],
        ),
        child: Center(
          child: _loading
              ? const SizedBox(
                  width: 22, height: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5))
              : const Text(
                  'INGIA',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
        ),
      ),
    );
  }

  // ── Footer: register + guest ───────────────────────────────────────────────
  Widget _buildFooterLinks() {
    return Column(
      children: [
        // Register row
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Bado huna akaunti?  ',
              style: TextStyle(fontSize: 13, color: _kTextDim),
            ),
            GestureDetector(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const RegisterScreen())),
              child: const Text(
                'Jisajili →',
                style: TextStyle(
                    fontSize: 13, color: _kTeal, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        // Divider
        Row(children: [
          Expanded(child: Divider(color: _kSlateLight.withOpacity(0.6), thickness: 1)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text('au', style: TextStyle(fontSize: 12, color: _kTextDim)),
          ),
          Expanded(child: Divider(color: _kSlateLight.withOpacity(0.6), thickness: 1)),
        ]),

        const SizedBox(height: 20),

        // Guest
        GestureDetector(
          onTap: _continueAsGuest,
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _kSlateLight, width: 1.2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.explore_outlined, size: 16, color: _kTextDim),
                const SizedBox(width: 8),
                Text(
                  'Tazama bila kuingia',
                  style: TextStyle(
                      fontSize: 13, color: _kTextDim, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Actions ────────────────────────────────────────────────────────────────
  void _continueAsGuest() {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const DashboardScreen(isGuest: true),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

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
        String msg = e.message;
        if (msg.toLowerCase().contains('invalid login credentials') ||
            msg.toLowerCase().contains('invalid email or password')) {
          msg = 'Barua pepe au nywila si sahihi.';
        } else if (msg.toLowerCase().contains('email not confirmed')) {
          msg = 'Thibisha barua pepe yako kwanza.';
        } else if (msg.toLowerCase().contains('too many requests')) {
          msg = 'Majaribio mengi. Subiri kisha jaribu tena.';
        } else if (msg.toLowerCase().contains('network')) {
          msg = 'Tatizo la mtandao. Angalia muunganiko wako.';
        }
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Row(children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 16),
            const SizedBox(width: 10),
            Expanded(child: Text(msg, style: const TextStyle(fontSize: 13))),
          ]),
          backgroundColor: Colors.redAccent.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 4),
        ));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

// ── Animated mesh background (identical to splash / register) ─────────────────
class _AnimatedMesh extends StatelessWidget {
  final AnimationController controller;
  const _AnimatedMesh({required this.controller});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: controller,
        builder: (_, __) => CustomPaint(
          painter: _MeshPainter(controller.value),
          child: const SizedBox.expand(),
        ),
      );
}

class _MeshPainter extends CustomPainter {
  final double t;
  _MeshPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_kNavy, Color(0xFF080D18)],
        ).createShader(Offset.zero & size),
    );
    _orb(canvas, size,
        cx: size.width * (0.15 + 0.1 * math.sin(t * math.pi * 2)),
        cy: size.height * (0.2 + 0.08 * math.cos(t * math.pi * 2)),
        r: size.width * 0.45, color: _kTeal.withOpacity(0.06));
    _orb(canvas, size,
        cx: size.width * (0.85 + 0.08 * math.cos(t * math.pi * 2)),
        cy: size.height * (0.65 + 0.1 * math.sin(t * math.pi * 2 + 1)),
        r: size.width * 0.4, color: const Color(0xFF1565C0).withOpacity(0.07));
    _orb(canvas, size,
        cx: size.width * 0.5,
        cy: size.height * (0.88 + 0.06 * math.sin(t * math.pi * 2 + 2)),
        r: size.width * 0.35, color: _kGold.withOpacity(0.04));
    final gp = Paint()..color = Colors.white.withOpacity(0.022)..strokeWidth = 0.5;
    for (double x = 0; x < size.width; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gp);
    }
    for (double y = 0; y < size.height; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gp);
    }
  }

  void _orb(Canvas canvas, Size size,
      {required double cx, required double cy,
      required double r, required Color color}) {
    canvas.drawCircle(Offset(cx, cy), r, Paint()
      ..shader = RadialGradient(colors: [color, Colors.transparent])
          .createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)));
  }

  @override
  bool shouldRepaint(_MeshPainter old) => old.t != t;
}