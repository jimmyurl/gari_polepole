// lib/screens/home/home_screen.dart
//
// Redesigned homepage — navy/teal/gold palette matching the login screen.
// Works for both authenticated users and guests (isGuest: true).
// Shows cars grouped by category (Sedans, SUVs, Trucks, etc.) with
// horizontal scrollable card rows, a hero banner, and a car detail sheet.
//
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../utils/constants.dart';
import '../../services/supabase_service.dart';
import '../../models/models.dart';
import '../auth/login_screen.dart';

// ── Palette (matches login / splash) ─────────────────────────────────────────
const _kNavy      = Color(0xFF0A0F1E);
const _kNavyMid   = Color(0xFF111827);
const _kTeal      = Color(0xFF00C9A7);
const _kTealDark  = Color(0xFF00897B);
const _kGold      = Color(0xFFFFBE0B);
const _kSlate     = Color(0xFF1E2A3A);
const _kSlateLight = Color(0xFF2D3E52);
const _kTextDim   = Color(0xFF8899AA);
const _kWhite90   = Color(0xE6FFFFFF);

// ── Category ordering ─────────────────────────────────────────────────────────
const _kCategories = ['Sedan', 'SUV', 'Truck', 'Van', 'Hatchback', 'Other'];

class HomeScreen extends StatefulWidget {
  final bool isGuest;
  final Dealer? dealer;

  const HomeScreen({super.key, this.isGuest = false, this.dealer});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final _service = SupabaseService();

  // Animated background
  late final AnimationController _bgCtrl;

  // Page-load stagger
  late final AnimationController _entryCtrl;
  late final Animation<double> _entryFade;
  late final Animation<Offset> _entrySlide;

  // Data
  Map<String, List<Car>> _grouped = {};
  bool _loading = true;
  String? _error;

  // Search
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();

    _bgCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 14))
      ..repeat(reverse: true);

    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1000));
    _entryFade  = CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut);
    _entrySlide = Tween(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutCubic));

    _loadCars();
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    _entryCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCars() async {
    setState(() { _loading = true; _error = null; });
    try {
      final all = await _service.getAllAvailableCars();
      final grouped = <String, List<Car>>{};
      for (final cat in _kCategories) {
        final list = all.where((c) => c.category == cat).toList();
        if (list.isNotEmpty) grouped[cat] = list;
      }
      // Any category not in the ordered list
      final rest = all.where((c) => !_kCategories.contains(c.category)).toList();
      if (rest.isNotEmpty) grouped['Other'] = [...(grouped['Other'] ?? []), ...rest];

      setState(() { _grouped = grouped; _loading = false; });
      _entryCtrl.forward();
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  List<Car> get _searchResults {
    if (_query.trim().isEmpty) return [];
    final q = _query.toLowerCase();
    return _grouped.values
        .expand((l) => l)
        .where((c) =>
            c.make.toLowerCase().contains(q) ||
            c.model.toLowerCase().contains(q) ||
            c.fullName.toLowerCase().contains(q))
        .toList();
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
        body: Stack(
          children: [
            _AnimatedMesh(controller: _bgCtrl),
            SafeArea(
              child: _loading
                  ? _buildLoader()
                  : _error != null
                      ? _buildError()
                      : FadeTransition(
                          opacity: _entryFade,
                          child: SlideTransition(
                            position: _entrySlide,
                            child: _buildContent(),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Loader ─────────────────────────────────────────────────────────────────
  Widget _buildLoader() {
    return const Center(
      child: CircularProgressIndicator(color: _kTeal, strokeWidth: 2.5),
    );
  }

  // ── Error ──────────────────────────────────────────────────────────────────
  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, color: _kTextDim, size: 56),
            const SizedBox(height: 16),
            Text('Tatizo la muunganiko',
                style: const TextStyle(
                    color: _kWhite90, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(_error ?? '', textAlign: TextAlign.center,
                style: const TextStyle(color: _kTextDim, fontSize: 12)),
            const SizedBox(height: 24),
            _TealButton(label: 'Jaribu Tena', onTap: _loadCars),
          ],
        ),
      ),
    );
  }

  // ── Main content ───────────────────────────────────────────────────────────
  Widget _buildContent() {
    final searching = _query.trim().isNotEmpty;
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // ── Top bar ──────────────────────────────────────────────────────────
        SliverToBoxAdapter(child: _buildHeader()),

        // ── Search bar ───────────────────────────────────────────────────────
        SliverToBoxAdapter(child: _buildSearchBar()),

        if (widget.isGuest)
          SliverToBoxAdapter(child: _buildGuestBanner()),

        if (searching) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: Text('Matokeo ya "${_query}"',
                  style: const TextStyle(
                      color: _kWhite90, fontSize: 15, fontWeight: FontWeight.w700)),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate(
                (_, i) => _CarGridCard(
                  car: _searchResults[i],
                  onTap: () => _openDetail(_searchResults[i]),
                ),
                childCount: _searchResults.length,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.72,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
            ),
          ),
          if (_searchResults.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Column(
                  children: [
                    Icon(Icons.search_off_rounded, color: _kTextDim, size: 48),
                    const SizedBox(height: 12),
                    const Text('Hakuna gari linalofanana',
                        style: TextStyle(color: _kTextDim, fontSize: 14)),
                  ],
                ),
              ),
            ),
        ] else ...[
          // ── Hero featured ───────────────────────────────────────────────
          SliverToBoxAdapter(child: _buildHero()),

          // ── Categories ──────────────────────────────────────────────────
          for (final entry in _grouped.entries) ...[
            SliverToBoxAdapter(
              child: _buildSectionHeader(entry.key),
            ),
            SliverToBoxAdapter(
              child: _buildHorizontalRow(entry.value),
            ),
          ],

          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ],
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    final name = widget.isGuest
        ? 'Mgeni'
        : (widget.dealer?.businessName ?? 'Karibu!');
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          // Hamburger / menu icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _kSlate,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _kSlateLight),
            ),
            child: const Icon(Icons.menu_rounded, color: _kWhite90, size: 20),
          ),

          const Spacer(),

          // App name pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_kTeal, _kTealDark]),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: _kTeal.withOpacity(0.35), blurRadius: 14)],
            ),
            child: const Text('Gari Polepole',
                style: TextStyle(
                    color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800,
                    letterSpacing: 0.3)),
          ),

          const Spacer(),

          // Avatar / notification
          GestureDetector(
            onTap: widget.isGuest ? _promptLogin : null,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _kSlate,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _kSlateLight),
              ),
              child: widget.isGuest
                  ? const Icon(Icons.person_outline_rounded, color: _kTextDim, size: 20)
                  : const Icon(Icons.notifications_none_rounded, color: _kWhite90, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  // ── Greeting ───────────────────────────────────────────────────────────────
  // (embedded in hero now, but you can also place it below the header)

  // ── Search bar ─────────────────────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: _kSlate,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _kSlateLight),
        ),
        child: Row(
          children: [
            const SizedBox(width: 14),
            const Icon(Icons.search_rounded, color: _kTextDim, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                style: const TextStyle(color: _kWhite90, fontSize: 14),
                decoration: const InputDecoration(
                  hintText: 'Tafuta gari...',
                  hintStyle: TextStyle(color: _kTextDim, fontSize: 14),
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
            if (_query.isNotEmpty)
              GestureDetector(
                onTap: () { _searchCtrl.clear(); setState(() => _query = ''); },
                child: const Padding(
                  padding: EdgeInsets.only(right: 12),
                  child: Icon(Icons.close_rounded, color: _kTextDim, size: 18),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ── Guest banner ───────────────────────────────────────────────────────────
  Widget _buildGuestBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: GestureDetector(
        onTap: _promptLogin,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: _kGold.withOpacity(0.09),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kGold.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.lock_outline_rounded, color: _kGold, size: 18),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Ingia au Jisajili ili kuweza kuagiza gari',
                  style: TextStyle(color: _kGold, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, color: _kGold, size: 12),
            ],
          ),
        ),
      ),
    );
  }

  // ── Hero card ──────────────────────────────────────────────────────────────
  Widget _buildHero() {
    // Pick the first available car as "featured"
    final featured = _grouped.values.expand((l) => l).firstOrNull;
    if (featured == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
      child: GestureDetector(
        onTap: () => _openDetail(featured),
        child: Container(
          height: 200,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0D2137), Color(0xFF0A1A2E)],
            ),
            boxShadow: [
              BoxShadow(
                  color: _kTeal.withOpacity(0.18),
                  blurRadius: 30,
                  offset: const Offset(0, 10)),
            ],
            border: Border.all(color: _kTeal.withOpacity(0.2)),
          ),
          child: Stack(
            children: [
              // Background orb
              Positioned(
                right: -30, top: -30,
                child: Container(
                  width: 180, height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [
                      _kTeal.withOpacity(0.12), Colors.transparent,
                    ]),
                  ),
                ),
              ),

              // Car image
              Positioned(
                right: 0, top: 0, bottom: 0,
                child: ClipRRect(
                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(22)),
                  child: SizedBox(
                    width: 200,
                    child: featured.primaryImageUrl.isNotEmpty
                        ? Image.network(featured.primaryImageUrl, fit: BoxFit.cover)
                        : Container(
                            color: _kTeal.withOpacity(0.08),
                            child: const Center(
                              child: Icon(Icons.directions_car_rounded,
                                  color: _kTeal, size: 72),
                            ),
                          ),
                  ),
                ),
              ),

              // Text content
              Positioned(
                left: 20, top: 20, bottom: 20, right: 140,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _kGold.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _kGold.withOpacity(0.3)),
                      ),
                      child: const Text('⭐  ILIYOPENDEKEZWA',
                          style: TextStyle(
                              color: _kGold, fontSize: 9, fontWeight: FontWeight.w800,
                              letterSpacing: 0.8)),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(featured.make,
                            style: const TextStyle(
                                color: _kTextDim, fontSize: 12, fontWeight: FontWeight.w500)),
                        Text(featured.model,
                            style: const TextStyle(
                                color: _kWhite90, fontSize: 22,
                                fontWeight: FontWeight.w900, height: 1.1)),
                        const SizedBox(height: 2),
                        Text('${featured.year}',
                            style: const TextStyle(color: _kTextDim, fontSize: 12)),
                      ],
                    ),
                    Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Bei', style: TextStyle(color: _kTextDim, fontSize: 10)),
                            Text(AppFormat.shortCurrency(featured.price),
                                style: const TextStyle(
                                    color: _kTeal, fontSize: 16,
                                    fontWeight: FontWeight.w800)),
                          ],
                        ),
                        const SizedBox(width: 16),
                        GestureDetector(
                          onTap: () => _openDetail(featured),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: _kTeal,
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(color: _kTeal.withOpacity(0.4), blurRadius: 10),
                              ],
                            ),
                            child: const Icon(Icons.arrow_forward_rounded,
                                color: Colors.white, size: 16),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Section header ─────────────────────────────────────────────────────────
  Widget _buildSectionHeader(String cat) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
      child: Row(
        children: [
          Text(cat.toUpperCase(),
              style: const TextStyle(
                  color: _kWhite90,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2)),
          const SizedBox(width: 8),
          Container(width: 6, height: 6, decoration: const BoxDecoration(
              shape: BoxShape.circle, color: _kTeal)),
          const Spacer(),
          GestureDetector(
            onTap: () => _openCategory(cat),
            child: const Text('Ona Zote',
                style: TextStyle(
                    color: _kTeal, fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  // ── Horizontal car row ─────────────────────────────────────────────────────
  Widget _buildHorizontalRow(List<Car> cars) {
    return SizedBox(
      height: 220,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        itemCount: cars.length,
        itemBuilder: (_, i) => Padding(
          padding: EdgeInsets.only(right: i < cars.length - 1 ? 14 : 0),
          child: _CarHorizontalCard(car: cars[i], onTap: () => _openDetail(cars[i])),
        ),
      ),
    );
  }

  // ── Navigate to category list ───────────────────────────────────────────────
  void _openCategory(String cat) {
    final cars = _grouped[cat] ?? [];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CategorySheet(category: cat, cars: cars,
          onCarTap: (car) {
            Navigator.pop(context);
            _openDetail(car);
          }),
    );
  }

  // ── Car detail sheet ───────────────────────────────────────────────────────
  void _openDetail(Car car) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CarDetailSheet(
        car: car,
        isGuest: widget.isGuest,
        onLogin: _promptLogin,
      ),
    );
  }

  // ── Prompt guest to login ──────────────────────────────────────────────────
  void _promptLogin() {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const LoginScreen()));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Horizontal car card (for category rows)
// ─────────────────────────────────────────────────────────────────────────────
class _CarHorizontalCard extends StatelessWidget {
  final Car car;
  final VoidCallback onTap;
  const _CarHorizontalCard({required this.car, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 175,
        decoration: BoxDecoration(
          color: _kSlate,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _kSlateLight),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 14,
                offset: const Offset(0, 6)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image area
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
              child: SizedBox(
                height: 110,
                width: double.infinity,
                child: car.primaryImageUrl.isNotEmpty
                    ? Image.network(car.primaryImageUrl, fit: BoxFit.cover)
                    : Container(
                        color: _kTeal.withOpacity(0.08),
                        child: const Center(
                          child: Icon(Icons.directions_car_rounded,
                              color: _kTeal, size: 44),
                        ),
                      ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(car.make,
                      style: const TextStyle(
                          color: _kTextDim, fontSize: 10, fontWeight: FontWeight.w500)),
                  Text(car.model,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: _kWhite90, fontSize: 14,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(AppFormat.shortCurrency(car.price),
                          style: const TextStyle(
                              color: _kTeal, fontSize: 13,
                              fontWeight: FontWeight.w700)),
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: _kTeal.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.arrow_forward_rounded,
                            color: _kTeal, size: 13),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Grid car card (for search results)
// ─────────────────────────────────────────────────────────────────────────────
class _CarGridCard extends StatelessWidget {
  final Car car;
  final VoidCallback onTap;
  const _CarGridCard({required this.car, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: _kSlate,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _kSlateLight),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                child: SizedBox(
                  width: double.infinity,
                  child: car.primaryImageUrl.isNotEmpty
                      ? Image.network(car.primaryImageUrl, fit: BoxFit.cover)
                      : Container(
                          color: _kTeal.withOpacity(0.08),
                          child: const Center(
                            child: Icon(Icons.directions_car_rounded,
                                color: _kTeal, size: 48),
                          ),
                        ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${car.make} ${car.model}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: _kWhite90, fontSize: 13, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(AppFormat.shortCurrency(car.price),
                      style: const TextStyle(
                          color: _kTeal, fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('${car.year}  ·  ${car.condition}',
                      style: const TextStyle(color: _kTextDim, fontSize: 10)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Category sheet
// ─────────────────────────────────────────────────────────────────────────────
class _CategorySheet extends StatelessWidget {
  final String category;
  final List<Car> cars;
  final void Function(Car) onCarTap;
  const _CategorySheet({
    required this.category,
    required this.cars,
    required this.onCarTap,
  });

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (_, sc) => Container(
        decoration: const BoxDecoration(
          color: _kNavyMid,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: _kSlateLight)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4,
                decoration: BoxDecoration(
                    color: _kSlateLight,
                    borderRadius: BorderRadius.circular(4))),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Text(category.toUpperCase(),
                      style: const TextStyle(
                          color: _kWhite90, fontSize: 18,
                          fontWeight: FontWeight.w800, letterSpacing: 1)),
                  const SizedBox(width: 8),
                  Container(width: 8, height: 8, decoration: const BoxDecoration(
                      shape: BoxShape.circle, color: _kTeal)),
                ],
              ),
            ),
            Expanded(
              child: GridView.builder(
                controller: sc,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.72,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: cars.length,
                itemBuilder: (_, i) => _CarGridCard(
                  car: cars[i],
                  onTap: () => onCarTap(cars[i]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Car detail sheet
// ─────────────────────────────────────────────────────────────────────────────
class _CarDetailSheet extends StatelessWidget {
  final Car car;
  final bool isGuest;
  final VoidCallback onLogin;
  const _CarDetailSheet({required this.car, required this.isGuest, required this.onLogin});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      maxChildSize: 0.96,
      minChildSize: 0.5,
      builder: (_, sc) => Container(
        decoration: const BoxDecoration(
          color: _kNavyMid,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: ListView(
          controller: sc,
          padding: EdgeInsets.zero,
          children: [
            // Handle
            const SizedBox(height: 12),
            Center(
              child: Container(width: 40, height: 4,
                  decoration: BoxDecoration(
                      color: _kSlateLight,
                      borderRadius: BorderRadius.circular(4))),
            ),
            const SizedBox(height: 16),

            // Car image
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: SizedBox(
                  height: 220,
                  child: car.primaryImageUrl.isNotEmpty
                      ? Image.network(car.primaryImageUrl, fit: BoxFit.cover)
                      : Container(
                          color: _kTeal.withOpacity(0.08),
                          child: const Center(
                            child: Icon(Icons.directions_car_rounded,
                                color: _kTeal, size: 80),
                          ),
                        ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Name
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(car.fullName.toUpperCase(),
                  style: const TextStyle(
                      color: _kWhite90, fontSize: 22,
                      fontWeight: FontWeight.w900, letterSpacing: 0.5)),
            ),

            const SizedBox(height: 14),

            // Cost & year pills
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _InfoPill(label: 'BEI', value: AppFormat.currency(car.price)),
                  const SizedBox(width: 12),
                  _InfoPill(label: 'MWAKA', value: '${car.year}'),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Spec rows
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: BoxDecoration(
                  color: _kSlate,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _kSlateLight),
                ),
                child: Column(
                  children: [
                    _SpecRow('Hali', car.condition),
                    _divider(),
                    _SpecRow('Gearbox', car.transmission),
                    _divider(),
                    _SpecRow('Mafuta', car.fuelType),
                    _divider(),
                    _SpecRow('Malipo ya Kwanza',
                        AppFormat.currency(car.upfrontAmount)),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Tags
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Tag(car.condition),
                  _Tag(car.transmission),
                  _Tag(car.fuelType),
                  if (car.isAvailable)
                    _Tag('Inapatikana', color: _kTeal),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // CTA
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: isGuest
                  ? Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _kGold.withOpacity(0.09),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _kGold.withOpacity(0.3)),
                          ),
                          child: const Text(
                            'Ingia au Jisajili ili kuweza kuagiza gari hili.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: _kGold, fontSize: 13,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _TealButton(label: 'INGIA / JISAJILI', onTap: onLogin),
                      ],
                    )
                  : _TealButton(
                      label: 'AGIZA SASA',
                      onTap: () => Navigator.pop(context),
                    ),
            ),

            const SizedBox(height: 36),
          ],
        ),
      ),
    );
  }

  Widget _divider() => Divider(height: 1, color: _kSlateLight);
}

class _InfoPill extends StatelessWidget {
  final String label, value;
  const _InfoPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          color: _kSlate,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _kSlateLight),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: _kTextDim, fontSize: 10,
                fontWeight: FontWeight.w600, letterSpacing: 0.8)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(color: _kWhite90, fontSize: 16,
                fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  final String label, value;
  const _SpecRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: _kTextDim, fontSize: 13)),
          Text(value, style: const TextStyle(
              color: _kWhite90, fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color color;
  const _Tag(this.label, {this.color = _kTextDim});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Text(label,
          style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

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
            BoxShadow(color: _kTeal.withOpacity(0.4), blurRadius: 16,
                offset: const Offset(0, 6)),
          ],
        ),
        child: Center(
          child: Text(label,
              style: const TextStyle(
                  color: Colors.white, fontSize: 14,
                  fontWeight: FontWeight.w800, letterSpacing: 1)),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Animated mesh background (identical to login)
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
        r: size.width * 0.5, color: _kTeal.withOpacity(0.06));

    _orb(canvas, size,
        cx: size.width * (0.88 + 0.07 * math.cos(t * math.pi * 2)),
        cy: size.height * (0.6 + 0.09 * math.sin(t * math.pi * 2 + 1)),
        r: size.width * 0.42, color: const Color(0xFF1565C0).withOpacity(0.07));

    _orb(canvas, size,
        cx: size.width * 0.5,
        cy: size.height * (0.9 + 0.05 * math.sin(t * math.pi * 2 + 2)),
        r: size.width * 0.35, color: _kGold.withOpacity(0.04));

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
      {required double cx, required double cy,
      required double r, required Color color}) {
    canvas.drawCircle(
      Offset(cx, cy), r,
      Paint()
        ..shader = RadialGradient(colors: [color, Colors.transparent])
            .createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)),
    );
  }

  @override
  bool shouldRepaint(_MeshPainter old) => old.t != t;
}