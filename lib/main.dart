// lib/main.dart
import 'utils/palette.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'utils/constants.dart';
import 'screens/auth/login_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';

// ── Same palette used across auth screens ─────────────────────────────────────
const _kNavy     = Pal.bg;
const _kTeal     = Pal.blue;
const _kTealDark = Pal.blueDark;
const _kGold     = Pal.gold;
const _kSlate    = Pal.card;
const _kTextDim  = Pal.textDim;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
  ));

  await Supabase.initialize(
    url: AppConstants.supabaseUrl,
    anonKey: AppConstants.supabaseAnonKey,
  );

  runApp(const GariPolepoleApp());
}

class GariPolepoleApp extends StatelessWidget {
  const GariPolepoleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: const SplashScreen(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Splash Screen — dark navy, matching the login palette so there's no jarring
// colour flash when transitioning to LoginScreen.
// ─────────────────────────────────────────────────────────────────────────────
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // Content animations
  late final AnimationController _contentCtrl;
  late final Animation<double>   _fadeAnim;
  late final Animation<double>   _scaleAnim;
  late final Animation<Offset>   _slideAnim;

  // Background mesh (same as login/register)
  late final AnimationController _bgCtrl;

  @override
  void initState() {
    super.initState();

    _bgCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 12))
      ..repeat(reverse: true);

    _contentCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400));

    _fadeAnim = CurvedAnimation(
        parent: _contentCtrl,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut));

    _scaleAnim = Tween(begin: 0.7, end: 1.0).animate(CurvedAnimation(
        parent: _contentCtrl,
        curve: const Interval(0.0, 0.6, curve: Curves.elasticOut)));

    _slideAnim =
        Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(
            CurvedAnimation(
                parent: _contentCtrl,
                curve: const Interval(0.2, 0.8, curve: Curves.easeOut)));

    _contentCtrl.forward();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    // Minimum 2 s for branding, then navigate
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;

    final session = Supabase.instance.client.auth.currentSession;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) =>
            session != null ? const DashboardScreen() : const LoginScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kNavy,
      body: Stack(
        children: [
          // Same animated mesh as login — no colour flash
          _SplashMesh(controller: _bgCtrl),

          // Centred branding
          Center(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: ScaleTransition(
                  scale: _scaleAnim,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Logo container
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [_kTeal, _kTealDark],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _kTeal.withOpacity(0.45),
                              blurRadius: 36,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: Image.asset(
                            'assets/images/car-logo.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.directions_car_rounded,
                              color: Pal.blue,
                              size: 50,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 28),

                      const Text(
                        'Gari Polepole',
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          color: Pal.text,
                          letterSpacing: -0.8,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'Lipa Kidogo Kidogo · Pata Gari Lako',
                        style: TextStyle(
                          fontSize: 13,
                          color: _kTextDim,
                          fontStyle: FontStyle.italic,
                        ),
                      ),

                      const SizedBox(height: 56),

                      // Teal spinner matching the palette
                      SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          color: _kTeal.withOpacity(0.8),
                          strokeWidth: 2.5,
                        ),
                      ),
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

  @override
  void dispose() {
    _bgCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }
}

// ── Reusable mesh painter (identical to login/register) ───────────────────────
class _SplashMesh extends StatelessWidget {
  final AnimationController controller;
  const _SplashMesh({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) => CustomPaint(
        painter: _SplashMeshPainter(controller.value),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _SplashMeshPainter extends CustomPainter {
  final double t;
  _SplashMeshPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    // Background gradient
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_kNavy, Color(0xFF080D18)],
        ).createShader(Offset.zero & size),
    );

    // Floating orbs
    _orb(canvas, size,
        cx: size.width * (0.15 + 0.1 * math.sin(t * math.pi * 2)),
        cy: size.height * (0.2 + 0.08 * math.cos(t * math.pi * 2)),
        r: size.width * 0.45,
        color: _kTeal.withOpacity(0.07));

    _orb(canvas, size,
        cx: size.width * (0.85 + 0.08 * math.cos(t * math.pi * 2)),
        cy: size.height * (0.65 + 0.1 * math.sin(t * math.pi * 2 + 1)),
        r: size.width * 0.4,
        color: const Color(0xFF1565C0).withOpacity(0.08));

    _orb(canvas, size,
        cx: size.width * 0.5,
        cy: size.height * (0.88 + 0.06 * math.sin(t * math.pi * 2 + 2)),
        r: size.width * 0.35,
        color: _kGold.withOpacity(0.04));

    // Subtle grid
    final gp = Paint()
      ..color = Pal.blue.withOpacity(0.05)
      ..strokeWidth = 0.5;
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
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..shader = RadialGradient(colors: [color, Colors.transparent])
            .createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)),
    );
  }

  @override
  bool shouldRepaint(_SplashMeshPainter old) => old.t != t;
}