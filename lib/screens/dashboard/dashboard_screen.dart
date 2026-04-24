// lib/screens/dashboard/dashboard_screen.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../utils/constants.dart';
import '../../services/supabase_service.dart';
import '../../models/models.dart';
import '../cars/cars_screen.dart';
import '../orders/orders_screen.dart';
import '../plans/plans_screen.dart';
import '../cars/add_car_screen.dart';
import '../orders/new_order_screen.dart';
import '../auth/login_screen.dart';
import '../home/home_screen.dart';   // ← the new HomeScreen

// ── Palette (matches login / home_screen) ─────────────────────────────────────
const _kNavy      = Color(0xFF0A0F1E);
const _kNavyMid   = Color(0xFF111827);
const _kTeal      = Color(0xFF00C9A7);
const _kTealDark  = Color(0xFF00897B);
const _kGold      = Color(0xFFFFBE0B);
const _kSlate     = Color(0xFF1E2A3A);
const _kSlateLight = Color(0xFF2D3E52);
const _kTextDim   = Color(0xFF8899AA);
const _kWhite90   = Color(0xE6FFFFFF);

class DashboardScreen extends StatefulWidget {
  final bool isGuest;

  const DashboardScreen({
    super.key,
    this.isGuest = false,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  final _service = SupabaseService();

  int _selectedIndex = 0;
  Dealer? _dealer;
  Map<String, dynamic>? _stats;
  List<Order> _recentOrders = [];
  bool _loading = true;

  // Background mesh animation (for dealer home tab)
  late final AnimationController _bgCtrl;

  bool get _isGuest => widget.isGuest;

  @override
  void initState() {
    super.initState();

    _bgCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 14))
      ..repeat(reverse: true);

    if (!_isGuest) {
      _loadData();
    } else {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      _dealer = await _service.getCurrentDealer();
      if (_dealer != null) {
        _stats = await _service.getDealerStats(_dealer!.id);
        _recentOrders = await _service.getOrdersForDealer(_dealer!.id);
        _recentOrders = _recentOrders.take(5).toList();
      }
    } catch (_) {
      // handle silently
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _kNavy,
        body: IndexedStack(
          index: _selectedIndex,
          children: [
            // Tab 0: Home — same HomeScreen for both guest & dealer
            HomeScreen(isGuest: _isGuest, dealer: _dealer),

            // Tabs 1-3: locked for guests
            if (!_isGuest) CarsScreen(dealer: _dealer) else _buildLockedTab(),
            if (!_isGuest) OrdersScreen(dealer: _dealer) else _buildLockedTab(),
            if (!_isGuest) PlansScreen(dealer: _dealer) else _buildLockedTab(),
          ],
        ),
        bottomNavigationBar: _buildBottomNav(),
        floatingActionButton: _buildFab(),
      ),
    );
  }

  // ── Bottom navigation bar (navy themed) ────────────────────────────────────
  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: _kNavyMid,
        border: const Border(top: BorderSide(color: _kSlateLight, width: 1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              _navItem(0, Icons.home_outlined, Icons.home_rounded, 'Nyumbani'),
              _navItem(1, Icons.directions_car_outlined,
                  Icons.directions_car_rounded, 'Magari'),
              _navItem(2, Icons.receipt_long_outlined,
                  Icons.receipt_long_rounded, 'Maagizo'),
              _navItem(3, Icons.schedule_outlined,
                  Icons.schedule_rounded, 'Mipango'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int idx, IconData icon, IconData activeIcon, String label) {
    final selected = _selectedIndex == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (_isGuest && idx != 0) {
            _promptLogin();
            return;
          }
          setState(() => _selectedIndex = idx);
        },
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: selected
              ? BoxDecoration(
                  color: _kTeal.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _kTeal.withOpacity(0.25)),
                )
              : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? activeIcon : icon,
                color: selected ? _kTeal : _kTextDim,
                size: 22,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: selected ? _kTeal : _kTextDim,
                  fontSize: 10,
                  fontWeight:
                      selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── FAB ────────────────────────────────────────────────────────────────────
  Widget? _buildFab() {
    if (_isGuest) return null;

    if (_selectedIndex == 1) {
      return FloatingActionButton.extended(
        onPressed: () => _dealer != null
            ? Navigator.push(context,
                MaterialPageRoute(builder: (_) => AddCarScreen(dealer: _dealer!)))
            : null,
        backgroundColor: _kTeal,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Ongeza Gari',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.w700)),
      );
    }

    if (_selectedIndex == 2) {
      return FloatingActionButton.extended(
        onPressed: () => _dealer != null
            ? Navigator.push(context,
                MaterialPageRoute(
                    builder: (_) => NewOrderScreen(dealer: _dealer!)))
            : null,
        backgroundColor: _kGold,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Agizo Jipya',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.w700)),
      );
    }

    return null;
  }

  // ── Locked tab (guests tapping non-home tabs) ─────────────────────────────
  Widget _buildLockedTab() {
    return Stack(
      children: [
        // Match the home screen mesh background
        _AnimatedMesh(controller: _bgCtrl),
        SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: _kSlate,
                      shape: BoxShape.circle,
                      border: Border.all(color: _kSlateLight, width: 2),
                    ),
                    child: const Icon(Icons.lock_outline_rounded,
                        color: _kTextDim, size: 36),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Inahitaji Akaunti',
                    style: TextStyle(
                        color: _kWhite90,
                        fontSize: 18,
                        fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Sehemu hii inapatikana kwa Dealers tu.\nIngia au jisajili kuendelea.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: _kTextDim, fontSize: 13, height: 1.6),
                  ),
                  const SizedBox(height: 28),
                  _TealButton(label: 'INGIA / JISAJILI', onTap: _promptLogin),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _promptLogin() {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const LoginScreen()));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared teal button
// ─────────────────────────────────────────────────────────────────────────────
class _TealButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _TealButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [_kTeal, _kTealDark]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: _kTeal.withOpacity(0.4),
                blurRadius: 16,
                offset: const Offset(0, 6)),
          ],
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 1),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Animated mesh background (same as login / home_screen)
// ─────────────────────────────────────────────────────────────────────────────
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
        cy: size.height * (0.15 + 0.08 * math.cos(t * math.pi * 2)),
        r: size.width * 0.5,
        color: _kTeal.withOpacity(0.06));

    _orb(canvas, size,
        cx: size.width * (0.88 + 0.07 * math.cos(t * math.pi * 2)),
        cy: size.height * (0.6 + 0.09 * math.sin(t * math.pi * 2 + 1)),
        r: size.width * 0.42,
        color: const Color(0xFF1565C0).withOpacity(0.07));

    _orb(canvas, size,
        cx: size.width * 0.5,
        cy: size.height * (0.9 + 0.05 * math.sin(t * math.pi * 2 + 2)),
        r: size.width * 0.35,
        color: _kGold.withOpacity(0.04));

    final gp = Paint()
      ..color = Colors.white.withOpacity(0.022)
      ..strokeWidth = 0.5;
    for (double x = 0; x < size.width; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gp);
    }
    for (double y = 0; y < size.height; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gp);
    }
  }

  void _orb(Canvas canvas, Size size,
      {required double cx,
      required double cy,
      required double r,
      required Color color}) {
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..shader = RadialGradient(colors: [color, Colors.transparent])
            .createShader(
                Rect.fromCircle(center: Offset(cx, cy), radius: r)),
    );
  }

  @override
  bool shouldRepaint(_MeshPainter old) => old.t != t;
}