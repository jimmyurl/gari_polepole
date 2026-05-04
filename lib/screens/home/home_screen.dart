// lib/screens/home/home_screen.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../utils/constants.dart';
import '../../services/supabase_service.dart';
import '../../models/models.dart';
import '../auth/login_screen.dart';

// ── Palette ───────────────────────────────────────────────────────────────────
const _kNavy       = Color(0xFF0A0F1E);
const _kNavyMid    = Color(0xFF111827);
const _kTeal       = Color(0xFF00C9A7);
const _kTealDark   = Color(0xFF00897B);
const _kGold       = Color(0xFFFFBE0B);
const _kSlate      = Color(0xFF1E2A3A);
const _kSlateLight = Color(0xFF2D3E52);
const _kTextDim    = Color(0xFF8899AA);
const _kWhite90    = Color(0xE6FFFFFF);

const _kAllCategories = ['Sedan', 'SUV', 'Truck', 'Van', 'Hatchback', 'Other'];

class HomeScreen extends StatefulWidget {
  final bool isGuest;
  final Dealer? dealer;
  const HomeScreen({super.key, this.isGuest = false, this.dealer});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final _service = SupabaseService();

  late final AnimationController _bgCtrl;
  late final AnimationController _entryCtrl;
  late final Animation<double>   _entryFade;
  late final Animation<Offset>   _entrySlide;

  List<Car> _allCars = [];
  Map<String, List<Car>> _grouped = {};
  bool _loading = true;
  String? _error;

  final _searchCtrl = TextEditingController();
  String _query = '';
  String _activeCategory = 'ALL';

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 14))
      ..repeat(reverse: true);
    _entryCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _entryFade  = CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut);
    _entrySlide = Tween(begin: const Offset(0, 0.05), end: Offset.zero)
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
      // ✅ FIX: Pass no region filter — getAllAvailableCars already correctly
      // avoids filtering on the joined dealers table column (is_active).
      // The underlying query only filters cars.is_available = true, which is safe.
      final all = await _service.getAllAvailableCars();
      final grouped = <String, List<Car>>{};
      for (final cat in _kAllCategories) {
        final list = all.where((c) => c.category == cat).toList();
        if (list.isNotEmpty) grouped[cat] = list;
      }
      final rest = all.where((c) => !_kAllCategories.contains(c.category)).toList();
      if (rest.isNotEmpty) grouped['Other'] = [...(grouped['Other'] ?? []), ...rest];
      setState(() { _allCars = all; _grouped = grouped; _loading = false; });
      _entryCtrl.forward();
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  List<Car> get _displayCars {
    var source = _activeCategory == 'ALL' ? _allCars : (_grouped[_activeCategory] ?? []);
    if (_query.trim().isNotEmpty) {
      final q = _query.toLowerCase();
      source = source.where((c) =>
          c.make.toLowerCase().contains(q) ||
          c.model.toLowerCase().contains(q) ||
          c.fullName.toLowerCase().contains(q)).toList();
    }
    return source;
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

  Widget _buildLoader() => const Center(
      child: CircularProgressIndicator(color: _kTeal, strokeWidth: 2.5));

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.wifi_off_rounded, color: _kTextDim, size: 56),
          const SizedBox(height: 16),
          const Text('Tatizo la muunganiko',
              style: TextStyle(color: _kWhite90, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(_error ?? '', textAlign: TextAlign.center,
              style: const TextStyle(color: _kTextDim, fontSize: 12)),
          const SizedBox(height: 24),
          _TealButton(label: 'Jaribu Tena', onTap: _loadCars),
        ]),
      ),
    );
  }

  Widget _buildContent() {
    final showGrid = _activeCategory != 'ALL' || _query.isNotEmpty;
    final cars = _displayCars;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // ── App bar ────────────────────────────────────────────────────────
        SliverToBoxAdapter(child: _buildAppBar()),

        // ── Search ─────────────────────────────────────────────────────────
        SliverToBoxAdapter(child: _buildSearchBar()),

        // ── Guest banner ───────────────────────────────────────────────────
        if (widget.isGuest)
          SliverToBoxAdapter(child: _buildGuestBanner()),

        // ── Category pills ─────────────────────────────────────────────────
        SliverToBoxAdapter(child: _buildCategoryTabs()),

        // ── "Top Offers" hero banner (ALL + no search only) ────────────────
        if (!showGrid && _allCars.isNotEmpty) ...[
          SliverToBoxAdapter(child: _buildSectionLabel('Ofa Bora')),
          SliverToBoxAdapter(child: _buildHero()),
        ],

        // ── Horizontal category rows (ALL view) ────────────────────────────
        if (!showGrid) ...[
          for (final entry in _grouped.entries) ...[
            SliverToBoxAdapter(child: _buildSectionHeader(entry.key)),
            SliverToBoxAdapter(child: _buildHorizontalRow(entry.value)),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ]

        // ── Filtered grid ──────────────────────────────────────────────────
        else ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: Row(children: [
                Text(
                  _query.isNotEmpty ? 'Matokeo ya "$_query"' : _activeCategory,
                  style: const TextStyle(color: _kWhite90, fontSize: 15,
                      fontWeight: FontWeight.w800),
                ),
                const SizedBox(width: 6),
                Container(width: 5, height: 5,
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: _kTeal)),
                const Spacer(),
                Text('${cars.length} magari',
                    style: const TextStyle(color: _kTextDim, fontSize: 12)),
              ]),
            ),
          ),
          if (cars.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 60),
                child: Column(children: const [
                  Icon(Icons.search_off_rounded, color: _kTextDim, size: 48),
                  SizedBox(height: 12),
                  Text('Hakuna gari linalofanana',
                      style: TextStyle(color: _kTextDim, fontSize: 14)),
                ]),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => _CarGridCard(car: cars[i], onTap: () => _openDetail(cars[i])),
                  childCount: cars.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2, childAspectRatio: 0.70,
                  crossAxisSpacing: 12, mainAxisSpacing: 12,
                ),
              ),
            ),
        ],
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // APP BAR — Partners-style: bold title left · location chip + icon right
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildAppBar() {
    final firstName = widget.isGuest
        ? null
        : widget.dealer?.ownerName.split(' ').first;

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // ── Left: greeting + sub-title ───────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.isGuest ? 'Magari' : 'Habari, $firstName 👋',
                  style: const TextStyle(
                    color: _kWhite90,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Gari Polepole',
                  style: TextStyle(
                      color: _kTeal, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),

          // ── Right: location chip + icon ──────────────────────────────────
          Row(children: [
            // Location pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _kSlate,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _kSlateLight),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.location_on_rounded, color: _kTeal, size: 13),
                const SizedBox(width: 4),
                Text(
                  widget.isGuest ? 'Tanzania' : (widget.dealer?.region ?? 'Tanzania'),
                  style: const TextStyle(
                      color: _kTeal, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ]),
            ),

            const SizedBox(width: 10),

            // Bell / person icon
            GestureDetector(
              onTap: widget.isGuest ? _promptLogin : null,
              child: Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  color: _kSlate,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _kSlateLight),
                ),
                child: Icon(
                  widget.isGuest
                      ? Icons.person_outline_rounded
                      : Icons.notifications_none_rounded,
                  color: widget.isGuest ? _kTextDim : _kWhite90,
                  size: 18,
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  // ── Search bar ─────────────────────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: _kSlate,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _kSlateLight),
        ),
        child: Row(children: [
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
        ]),
      ),
    );
  }

  // ── Guest banner ───────────────────────────────────────────────────────────
  Widget _buildGuestBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: GestureDetector(
        onTap: _promptLogin,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: _kGold.withOpacity(0.09),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _kGold.withOpacity(0.3)),
          ),
          child: const Row(children: [
            Icon(Icons.lock_outline_rounded, color: _kGold, size: 16),
            SizedBox(width: 10),
            Expanded(
              child: Text('Ingia au Jisajili ili kuweza kuagiza gari',
                  style: TextStyle(
                      color: _kGold, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
            Icon(Icons.arrow_forward_ios_rounded, color: _kGold, size: 12),
          ]),
        ),
      ),
    );
  }

  // ── Category pills — Partners-style scrollable row ─────────────────────────
  Widget _buildCategoryTabs() {
    final tabs = ['ALL', ..._grouped.keys];
    return SizedBox(
      height: 60,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
        itemCount: tabs.length,
        itemBuilder: (_, i) {
          final cat = tabs[i];
          final active = _activeCategory == cat;
          return GestureDetector(
            onTap: () => setState(() => _activeCategory = cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                color: active ? _kTeal : _kSlate,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: active ? _kTeal : _kSlateLight, width: active ? 0 : 1),
                boxShadow: active
                    ? [BoxShadow(color: _kTeal.withOpacity(0.35), blurRadius: 10)]
                    : null,
              ),
              child: Text(
                _catLabel(cat),
                style: TextStyle(
                  color: active ? Colors.white : _kTextDim,
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  String _catLabel(String cat) {
    const map = {
      'ALL': 'ZOTE', 'Sedan': 'SEDAN', 'SUV': 'SUV',
      'Truck': 'TRUCK', 'Van': 'VAN', 'Hatchback': 'HATCHBACK',
    };
    return map[cat] ?? cat.toUpperCase();
  }

  // ── Small section label (like "Top Offers" heading) ────────────────────────
  Widget _buildSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Text(
        label,
        style: const TextStyle(
          color: _kWhite90,
          fontSize: 16,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  // ── Hero — Partners-style full-width banner card ───────────────────────────
  Widget _buildHero() {
    final featured = _allCars.firstWhere(
        (c) => c.featured, orElse: () => _allCars.first);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: GestureDetector(
        onTap: () => _openDetail(featured),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Container(
            height: 200,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Color(0xFF0D2137), Color(0xFF0A1A2E)],
              ),
            ),
            child: Stack(children: [
              // Teal glow orb
              Positioned(
                right: -40, top: -40,
                child: Container(
                  width: 220, height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [
                      _kTeal.withOpacity(0.18), Colors.transparent,
                    ]),
                  ),
                ),
              ),

              // Car image — right half
              Positioned(
                right: 0, top: 0, bottom: 0,
                child: SizedBox(
                  width: 200,
                  child: featured.primaryImageUrl.isNotEmpty
                      ? Image.network(featured.primaryImageUrl, fit: BoxFit.cover)
                      : Container(
                          color: _kTeal.withOpacity(0.07),
                          child: const Center(child: Icon(Icons.directions_car_rounded,
                              color: _kTeal, size: 72))),
                ),
              ),

              // Gradient fade over image for readability
              Positioned(
                left: 0, top: 0, bottom: 0, right: 100,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                        colors: [Color(0xFF0D2137), Colors.transparent]),
                  ),
                ),
              ),

              // Text overlay
              Positioned(
                left: 20, top: 20, bottom: 20, right: 150,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _kGold.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _kGold.withOpacity(0.3)),
                      ),
                      child: const Text('⭐  TOP OFFER',
                          style: TextStyle(
                              color: _kGold, fontSize: 9,
                              fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                    ),
                    // Name
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(featured.make,
                          style: const TextStyle(color: _kTextDim, fontSize: 11)),
                      Text(featured.model,
                          style: const TextStyle(color: _kWhite90, fontSize: 20,
                              fontWeight: FontWeight.w900, height: 1.1)),
                      Text('${featured.year}',
                          style: const TextStyle(color: _kTextDim, fontSize: 11)),
                    ]),
                    // Price + arrow button — "REDEEM"-style
                    _RedeemButton(label: AppFormat.shortCurrency(featured.price)),
                  ],
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  // ── Section header with "Ona Zote" ────────────────────────────────────────
  Widget _buildSectionHeader(String cat) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
      child: Row(children: [
        Text(cat.toUpperCase(),
            style: const TextStyle(color: _kWhite90, fontSize: 14,
                fontWeight: FontWeight.w800, letterSpacing: 1.1)),
        const SizedBox(width: 6),
        Container(width: 5, height: 5,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: _kTeal)),
        const Spacer(),
        GestureDetector(
          onTap: () => setState(() { _activeCategory = cat; _query = ''; }),
          child: const Text('Ona Zote',
              style: TextStyle(color: _kTeal, fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }

  // ── Horizontal row ─────────────────────────────────────────────────────────
  Widget _buildHorizontalRow(List<Car> cars) {
    return SizedBox(
      height: 212,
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

  void _openDetail(Car car) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CarDetailSheet(
          car: car, isGuest: widget.isGuest, onLogin: _promptLogin),
    );
  }

  void _promptLogin() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => const LoginScreen()));
}

// ─────────────────────────────────────────────────────────────────────────────
// "REDEEM"-style teal pill button (Partners-inspired)
// ─────────────────────────────────────────────────────────────────────────────
class _RedeemButton extends StatelessWidget {
  final String label;
  const _RedeemButton({required this.label});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: _kTeal,
      borderRadius: BorderRadius.circular(10),
      boxShadow: [BoxShadow(color: _kTeal.withOpacity(0.45), blurRadius: 12)],
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Text(label, style: const TextStyle(color: Colors.white, fontSize: 12,
          fontWeight: FontWeight.w800)),
      const SizedBox(width: 6),
      const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 13),
    ]),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Horizontal car card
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
        width: 168,
        decoration: BoxDecoration(
          color: _kSlate,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _kSlateLight),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.22),
                blurRadius: 14, offset: const Offset(0, 6)),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            child: SizedBox(
              height: 108, width: double.infinity,
              child: car.primaryImageUrl.isNotEmpty
                  ? Image.network(car.primaryImageUrl, fit: BoxFit.cover)
                  : Container(color: _kTeal.withOpacity(0.07),
                      child: const Center(child: Icon(Icons.directions_car_rounded,
                          color: _kTeal, size: 42))),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(11),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(car.make, style: const TextStyle(color: _kTextDim, fontSize: 10)),
              Text(car.model,
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _kWhite90, fontSize: 14,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(AppFormat.shortCurrency(car.price),
                    style: const TextStyle(color: _kTeal, fontSize: 12,
                        fontWeight: FontWeight.w700)),
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(color: _kTeal.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(7)),
                  child: const Icon(Icons.arrow_forward_rounded, color: _kTeal, size: 12),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Grid car card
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
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _kSlateLight),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: SizedBox(
                width: double.infinity,
                child: car.primaryImageUrl.isNotEmpty
                    ? Image.network(car.primaryImageUrl, fit: BoxFit.cover)
                    : Container(color: _kTeal.withOpacity(0.07),
                        child: const Center(child: Icon(Icons.directions_car_rounded,
                            color: _kTeal, size: 46))),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${car.make} ${car.model}',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _kWhite90, fontSize: 12,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(AppFormat.shortCurrency(car.price),
                  style: const TextStyle(color: _kTeal, fontSize: 12,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('${car.year}  ·  ${car.condition}',
                  style: const TextStyle(color: _kTextDim, fontSize: 10)),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Car detail sheet — accessible to guests (view-only) and dealers (can order)
// ─────────────────────────────────────────────────────────────────────────────
class _CarDetailSheet extends StatelessWidget {
  final Car car;
  final bool isGuest;
  final VoidCallback onLogin;
  const _CarDetailSheet(
      {required this.car, required this.isGuest, required this.onLogin});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.88, maxChildSize: 0.96, minChildSize: 0.5,
      builder: (_, sc) => Container(
        decoration: const BoxDecoration(
          color: _kNavyMid,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: ListView(controller: sc, padding: EdgeInsets.zero, children: [
          const SizedBox(height: 12),
          Center(child: Container(width: 40, height: 4,
              decoration: BoxDecoration(color: _kSlateLight,
                  borderRadius: BorderRadius.circular(4)))),
          const SizedBox(height: 16),

          // Car image
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                height: 220,
                child: car.primaryImageUrl.isNotEmpty
                    ? Image.network(car.primaryImageUrl, fit: BoxFit.cover)
                    : Container(color: _kTeal.withOpacity(0.07),
                        child: const Center(child: Icon(Icons.directions_car_rounded,
                            color: _kTeal, size: 80))),
              ),
            ),
          ),

          const SizedBox(height: 20),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(car.fullName.toUpperCase(),
                style: const TextStyle(color: _kWhite90, fontSize: 22,
                    fontWeight: FontWeight.w900, letterSpacing: 0.3)),
          ),

          const SizedBox(height: 14),

          // Cost + Year
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              _InfoPill(label: 'BEI', value: AppFormat.currency(car.price)),
              const SizedBox(width: 12),
              _InfoPill(label: 'MWAKA', value: '${car.year}'),
            ]),
          ),

          const SizedBox(height: 16),

          // Specs
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              decoration: BoxDecoration(color: _kSlate,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _kSlateLight)),
              child: Column(children: [
                _SpecRow('Hali', car.condition),
                _div, _SpecRow('Gearbox', car.transmission),
                _div, _SpecRow('Mafuta', car.fuelType),
                _div, _SpecRow('Malipo ya Kwanza', AppFormat.currency(car.upfrontAmount)),
                if (car.engineSize != null) ...[_div, _SpecRow('Injini', car.engineSize!)],
              ]),
            ),
          ),

          if (car.dealer != null) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(color: _kSlate,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _kSlateLight)),
                child: Row(children: [
                  const Icon(Icons.storefront_rounded, color: _kTeal, size: 16),
                  const SizedBox(width: 10),
                  Expanded(child: Text(car.dealer!.businessName,
                      style: const TextStyle(color: _kWhite90, fontSize: 13,
                          fontWeight: FontWeight.w600))),
                  if (car.dealer!.isVerified)
                    const Icon(Icons.verified_rounded, color: _kTeal, size: 16),
                ]),
              ),
            ),
          ],

          const SizedBox(height: 24),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: isGuest
                ? Column(children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                          color: _kGold.withOpacity(0.09),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _kGold.withOpacity(0.3))),
                      child: const Text(
                          'Ingia au Jisajili ili kuweza kuagiza gari hili.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _kGold, fontSize: 13,
                              fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(height: 12),
                    _TealButton(label: 'INGIA / JISAJILI', onTap: onLogin),
                  ])
                : _TealButton(
                    label: 'AGIZA SASA', onTap: () => Navigator.pop(context)),
          ),

          const SizedBox(height: 36),
        ]),
      ),
    );
  }

  static const _div = Divider(height: 1, color: _kSlateLight);
}

class _InfoPill extends StatelessWidget {
  final String label, value;
  const _InfoPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
      decoration: BoxDecoration(color: _kSlate,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: _kSlateLight)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: _kTextDim, fontSize: 10,
            fontWeight: FontWeight.w600, letterSpacing: 0.7)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: _kWhite90, fontSize: 15,
            fontWeight: FontWeight.w800)),
      ]),
    ),
  );
}

class _SpecRow extends StatelessWidget {
  final String label, value;
  const _SpecRow(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(color: _kTextDim, fontSize: 13)),
      Text(value, style: const TextStyle(color: _kWhite90, fontSize: 13,
          fontWeight: FontWeight.w600)),
    ]),
  );
}

class _TealButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _TealButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      height: 52,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_kTeal, _kTealDark]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: _kTeal.withOpacity(0.4),
            blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Center(child: Text(label,
          style: const TextStyle(color: Colors.white, fontSize: 14,
              fontWeight: FontWeight.w800, letterSpacing: 1))),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Animated mesh background
// ─────────────────────────────────────────────────────────────────────────────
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
    canvas.drawRect(Offset.zero & size, Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [_kNavy, Color(0xFF080D18)],
      ).createShader(Offset.zero & size));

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