// lib/screens/home/home_screen.dart
import '../../utils/palette.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../utils/constants.dart';
import '../../services/supabase_service.dart';
import '../../models/models.dart';
import '../auth/login_screen.dart';
import '../info/how_it_works_screen.dart';
import 'car_detail_sheet.dart';
import 'loan_application_screen.dart';

// ── Palette ───────────────────────────────────────────────────────────────────
const _kNavy       = Pal.bg;
const _kNavyMid    = Pal.bgMid;
const _kTeal       = Pal.blue;
const _kTealDark   = Pal.blueDark;
const _kGold       = Pal.gold;
const _kSlate      = Pal.card;
const _kSlateLight = Pal.cardHi;
const _kTextDim    = Pal.textDim;
const _kWhite90    = Pal.text;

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

  // Feature 3: Wishlist
  final Set<String> _wishlist = {};

  // Feature 4: Advanced filters
  double _filterMinPrice = 0;
  double _filterMaxPrice = double.infinity;
  int    _filterMinYear  = 2000;
  int    _filterMaxYear  = DateTime.now().year + 1;
  String _filterCondition = 'ALL'; // ALL / New / Used

  // Feature 6: Offline cache (last loaded list)
  List<Car> _cachedCars = [];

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
      final all = await _service.getAllAvailableCars();
      final grouped = <String, List<Car>>{};
      for (final cat in _kAllCategories) {
        final list = all.where((c) => c.category == cat).toList();
        if (list.isNotEmpty) grouped[cat] = list;
      }
      final rest = all.where((c) => !_kAllCategories.contains(c.category)).toList();
      if (rest.isNotEmpty) grouped['Other'] = [...(grouped['Other'] ?? []), ...rest];
      // Feature 6: update cache on successful load
      setState(() { _allCars = all; _grouped = grouped; _loading = false; _cachedCars = all; });
      _entryCtrl.forward();
    } catch (e) {
      // Feature 6: fall back to cached cars if available
      if (_cachedCars.isNotEmpty) {
        final grouped = <String, List<Car>>{};
        for (final cat in _kAllCategories) {
          final list = _cachedCars.where((c) => c.category == cat).toList();
          if (list.isNotEmpty) grouped[cat] = list;
        }
        setState(() { _allCars = _cachedCars; _grouped = grouped; _loading = false; });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Unaona data iliyohifadhiwa — muunganiko haupatikani'),
          backgroundColor: Color(0xFFFFBE0B),
          behavior: SnackBarBehavior.floating,
        ));
      } else {
        setState(() { _error = e.toString(); _loading = false; });
      }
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
    // Feature 4: apply advanced filters
    source = source.where((c) {
      if (c.price < _filterMinPrice) return false;
      if (_filterMaxPrice != double.infinity && c.price > _filterMaxPrice) return false;
      if (c.year < _filterMinYear) return false;
      if (c.year > _filterMaxYear) return false;
      if (_filterCondition != 'ALL' && c.condition != _filterCondition) return false;
      return true;
    }).toList();
    return source;
  }

  bool get _hasActiveFilters =>
    _filterMinPrice > 0 ||
    _filterMaxPrice != double.infinity ||
    _filterMinYear > 2000 ||
    _filterMaxYear < DateTime.now().year + 1 ||
    _filterCondition != 'ALL';

  void _resetFilters() => setState(() {
    _filterMinPrice  = 0;
    _filterMaxPrice  = double.infinity;
    _filterMinYear   = 2000;
    _filterMaxYear   = DateTime.now().year + 1;
    _filterCondition = 'ALL';
  });

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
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
          GestureDetector(
            onTap: _loadCars,
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 32),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_kTeal, _kTealDark]),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [BoxShadow(color: _kTeal.withOpacity(0.4),
                    blurRadius: 14, offset: const Offset(0, 5))],
              ),
              child: const Center(child: Text('Jaribu Tena',
                  style: TextStyle(color: Colors.white, fontSize: 14,
                      fontWeight: FontWeight.w700))),
            ),
          ),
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
        // ── Gradient header (appbar + search + optional guest banner) ─────
        SliverToBoxAdapter(child: _buildGradientHeader()),

        // ── Category pills ─────────────────────────────────────────────────
        SliverToBoxAdapter(child: _buildCategoryTabs()),

        // ── "How It Works" banner ──────────────────────────────────────────
        if (!showGrid && _allCars.isNotEmpty)
          SliverToBoxAdapter(child: _buildHowItWorksBanner()),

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
  // GRADIENT HEADER — Bunny Search style: full-width gradient container
  // with greeting, location chip, icon button, and embedded search bar.
  // Replaces the old separate _buildAppBar + _buildSearchBar + _buildGuestBanner.
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildGradientHeader() {
    final firstName = widget.isGuest
        ? null
        : widget.dealer?.ownerName.split(' ').first;
    final region = widget.isGuest
        ? 'Tanzania'
        : (widget.dealer?.region ?? 'Tanzania');

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0D2137), // deep navy-blue
            Color(0xFF0A1528), // darker navy
            Color(0xFF07201F), // teal-tinted dark
          ],
          stops: [0.0, 0.55, 1.0],
        ),
      ),
      child: Stack(
        children: [
          // ── Decorative teal glow top-right ──────────────────────────────
          Positioned(
            right: -60, top: -60,
            child: Container(
              width: 260, height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [_kTeal.withOpacity(0.14), Colors.transparent],
                ),
              ),
            ),
          ),
          // ── Decorative gold glow bottom-left ────────────────────────────
          Positioned(
            left: -40, bottom: -40,
            child: Container(
              width: 160, height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [_kGold.withOpacity(0.07), Colors.transparent],
                ),
              ),
            ),
          ),

          // ── Content ─────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Row 1: greeting + chips ────────────────────────────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Greeting
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.isGuest ? 'Karibu! 🚗' : 'Habari, $firstName 👋',
                            style: const TextStyle(
                              color: _kWhite90,
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'Gari Polepole',
                            style: TextStyle(
                              color: _kTeal,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Location pill
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: _kTeal.withOpacity(0.35)),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.location_on_rounded, color: _kTeal, size: 13),
                        const SizedBox(width: 5),
                        Text(
                          region,
                          style: const TextStyle(
                            color: _kTeal, fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ]),
                    ),

                    const SizedBox(width: 10),

                    // Person / bell icon
                    GestureDetector(
                      onTap: widget.isGuest ? _promptLogin : null,
                      child: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: Pal.cardHi),
                        ),
                        child: Icon(
                          widget.isGuest
                              ? Icons.person_outline_rounded
                              : Icons.notifications_none_rounded,
                          color: widget.isGuest ? _kTextDim : _kWhite90,
                          size: 19,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // ── Row 2: Search bar ──────────────────────────────────────
                Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Pal.cardHi),
                    boxShadow: [
                      BoxShadow(
                        color: Pal.blue.withOpacity(0.12),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(children: [
                    const SizedBox(width: 14),
                    Icon(Icons.search_rounded,
                        color: _kTextDim.withOpacity(0.8), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (v) => setState(() => _query = v),
                        style: const TextStyle(color: _kWhite90, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'Tafuta gari, brand, aina...',
                          hintStyle: TextStyle(
                              color: _kTextDim.withOpacity(0.7), fontSize: 14),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    if (_query.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: Container(
                            width: 22, height: 22,
                            decoration: BoxDecoration(
                              color: _kSlateLight,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close_rounded,
                                color: _kTextDim, size: 14),
                          ),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _kTeal.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: _kTeal.withOpacity(0.3)),
                          ),
                          child: const Text(
                            'Tafuta',
                            style: TextStyle(
                              color: _kTeal, fontSize: 10, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                  ]),
                ),

                // ── Row 3: Guest banner (conditional) ─────────────────────
                // Feature 4: filter button row
                const SizedBox(height: 10),
                Row(children: [
                  // Filter button
                  GestureDetector(
                    onTap: _openFilterSheet,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: _hasActiveFilters ? _kTeal.withOpacity(0.15) : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _hasActiveFilters ? _kTeal.withOpacity(0.5) : Pal.cardHi),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.tune_rounded,
                          color: _hasActiveFilters ? _kTeal : _kTextDim, size: 15),
                        const SizedBox(width: 5),
                        Text('Chuja',
                          style: TextStyle(
                            color: _hasActiveFilters ? _kTeal : _kTextDim,
                            fontSize: 11, fontWeight: FontWeight.w700)),
                        if (_hasActiveFilters) ...[
                          const SizedBox(width: 5),
                          Container(
                            width: 6, height: 6,
                            decoration: const BoxDecoration(color: _kTeal, shape: BoxShape.circle),
                          ),
                        ],
                      ]),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Wishlist button
                  GestureDetector(
                    onTap: () => setState(() {}), // opens wishlist view
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Pal.cardHi),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(
                          _wishlist.isNotEmpty ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          color: _wishlist.isNotEmpty ? Colors.redAccent : _kTextDim, size: 15),
                        const SizedBox(width: 5),
                        Text('Vipenzi${_wishlist.isNotEmpty ? " (${_wishlist.length})" : ""}',
                          style: const TextStyle(color: _kTextDim, fontSize: 11, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ),
                  if (_hasActiveFilters) ...[
                    const Spacer(),
                    GestureDetector(
                      onTap: _resetFilters,
                      child: Text('Futa chuja',
                        style: TextStyle(color: _kTeal.withOpacity(0.8), fontSize: 11,
                          fontWeight: FontWeight.w600, decoration: TextDecoration.underline)),
                    ),
                  ],
                ]),

                if (widget.isGuest) ...[
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: _promptLogin,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: _kGold.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _kGold.withOpacity(0.28)),
                      ),
                      child: const Row(children: [
                        Icon(Icons.lock_outline_rounded, color: _kGold, size: 15),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Ingia au Jisajili ili kuweza kuagiza gari',
                            style: TextStyle(
                              color: _kGold, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios_rounded, color: _kGold, size: 11),
                      ]),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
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

  // ── "Jinsi Inavyofanya Kazi" promo banner ─────────────────────────────────
  Widget _buildHowItWorksBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: GestureDetector(
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const HowItWorksScreen())),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                _kTeal.withOpacity(0.12),
                const Color(0xFF7C4DFF).withOpacity(0.08),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kTeal.withOpacity(0.22), width: 1),
          ),
          child: Row(children: [
            // Icon bubble
            Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [_kTeal, _kTealDark]),
                borderRadius: BorderRadius.circular(11),
                boxShadow: [BoxShadow(
                    color: _kTeal.withOpacity(0.35),
                    blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: const Icon(Icons.help_outline_rounded,
                  color: Colors.white, size: 18),
            ),
            const SizedBox(width: 14),
            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Jinsi Inavyofanya Kazi',
                    style: TextStyle(
                        color: _kWhite90,
                        fontSize: 13,
                        fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Angalia mfumo wetu wa malipo ya awamu',
                    style: TextStyle(
                        color: _kTextDim, fontSize: 11),
                  ),
                ],
              ),
            ),
            // Arrow
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: _kTeal.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.arrow_forward_ios_rounded,
                  color: _kTeal, size: 12),
            ),
          ]),
        ),
      ),
    );
  }

  void _openDetail(Car car) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CarDetailSheet(
        car: car,
        isGuest: widget.isGuest,
        onLogin: _promptLogin,
        isWishlisted: _wishlist.contains(car.id),
        onToggleWishlist: () => setState(() {
          _wishlist.contains(car.id)
              ? _wishlist.remove(car.id)
              : _wishlist.add(car.id);
        }),
        onApplyLoan: () => _openLoanScreen(car),
      ),
    );
  }

  Future<void> _openLoanScreen(Car car) async {
    Navigator.pop(context);
    await Future.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => LoanApplicationScreen(car: car, dealerId: car.dealerId),
    ));
  }

  void _promptLogin() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => const LoginScreen()));

  // Feature 4: Advanced filter sheet
  void _openFilterSheet() {
    // Local copies so cancel works correctly
    double minP   = _filterMinPrice;
    double maxP   = _filterMaxPrice == double.infinity ? 200000000 : _filterMaxPrice;
    int    minY   = _filterMinYear;
    int    maxY   = _filterMaxYear;
    String cond   = _filterCondition;
    final maxPossible = 200000000.0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setLocal) {
        return Container(
          padding: EdgeInsets.fromLTRB(24, 20, 24, MediaQuery.of(ctx).padding.bottom + 20),
          decoration: const BoxDecoration(
            color: Pal.bgMid,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Handle
            Center(child: Container(width: 36, height: 3,
              decoration: BoxDecoration(color: Pal.cardHi,
                borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 18),

            Row(children: [
              const Text('Chuja Magari',
                style: TextStyle(color: Color(0xE6FFFFFF), fontSize: 17, fontWeight: FontWeight.w800)),
              const Spacer(),
              GestureDetector(
                onTap: () {
                  setLocal(() { minP=0; maxP=maxPossible; minY=2000; maxY=DateTime.now().year+1; cond='ALL'; });
                },
                child: const Text('Weka upya',
                  style: TextStyle(color: Pal.blue, fontSize: 12)),
              ),
            ]),
            const SizedBox(height: 20),

            // Price range
            const Text('Bei (TZS)', style: TextStyle(color: Color(0xFF8899AA), fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
            const SizedBox(height: 8),
            Row(children: [
              Text(_fmtShort(minP), style: const TextStyle(color: Pal.blue, fontSize: 12, fontWeight: FontWeight.w700)),
              const Spacer(),
              Text(_fmtShort(maxP >= maxPossible ? maxPossible : maxP),
                style: const TextStyle(color: Pal.blue, fontSize: 12, fontWeight: FontWeight.w700)),
            ]),
            RangeSlider(
              values: RangeValues(minP, maxP.clamp(0, maxPossible)),
              min: 0, max: maxPossible,
              divisions: 200,
              activeColor: Pal.blue,
              inactiveColor: Pal.cardHi,
              onChanged: (v) => setLocal(() { minP = v.start; maxP = v.end; }),
            ),
            const SizedBox(height: 16),

            // Year range
            const Text('Mwaka', style: TextStyle(color: Color(0xFF8899AA), fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
            const SizedBox(height: 8),
            Row(children: [
              Text('$minY', style: const TextStyle(color: Pal.blue, fontSize: 12, fontWeight: FontWeight.w700)),
              const Spacer(),
              Text('$maxY', style: const TextStyle(color: Pal.blue, fontSize: 12, fontWeight: FontWeight.w700)),
            ]),
            RangeSlider(
              values: RangeValues(minY.toDouble(), maxY.toDouble()),
              min: 2000, max: (DateTime.now().year + 1).toDouble(),
              divisions: DateTime.now().year - 1999,
              activeColor: Pal.blue,
              inactiveColor: Pal.cardHi,
              onChanged: (v) => setLocal(() { minY = v.start.round(); maxY = v.end.round(); }),
            ),
            const SizedBox(height: 16),

            // Condition
            const Text('Hali ya Gari', style: TextStyle(color: Color(0xFF8899AA), fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
            const SizedBox(height: 10),
            Row(children: ['ALL', 'New', 'Used'].map((c) {
              final sel = cond == c;
              return GestureDetector(
                onTap: () => setLocal(() => cond = c),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.only(right: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: sel ? Pal.blue.withOpacity(0.12) : Pal.card,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: sel ? Pal.blue : Pal.cardHi),
                  ),
                  child: Text(c == 'ALL' ? 'Zote' : c == 'New' ? 'Mpya' : 'Ilitumika',
                    style: TextStyle(color: sel ? Pal.blue : Pal.textDim,
                      fontSize: 13, fontWeight: FontWeight.w700)),
                ),
              );
            }).toList()),
            const SizedBox(height: 24),

            // Apply
            SizedBox(width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  setState(() {
                    _filterMinPrice  = minP;
                    _filterMaxPrice  = maxP >= maxPossible ? double.infinity : maxP;
                    _filterMinYear   = minY;
                    _filterMaxYear   = maxY;
                    _filterCondition = cond;
                  });
                  Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Pal.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Tumia Vichujio', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              ),
            ),
          ]),
        );
      }),
    );
  }

  String _fmtShort(double n) {
    if (n >= 1000000) return 'TZS ${(n/1000000).toStringAsFixed(0)}M';
    if (n >= 1000)    return 'TZS ${(n/1000).toStringAsFixed(0)}K';
    return 'TZS ${n.toStringAsFixed(0)}';
  }
} // end _HomeScreenState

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
            BoxShadow(color: Pal.blue.withOpacity(0.12),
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

    final gp = Paint()..color = Pal.blue.withOpacity(0.05)..strokeWidth = 0.5;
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