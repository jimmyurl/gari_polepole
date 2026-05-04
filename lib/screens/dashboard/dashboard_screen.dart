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

class DashboardScreen extends StatefulWidget {
  final bool isGuest;
  const DashboardScreen({super.key, this.isGuest = false});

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

  // Home screen state
  List<Car> _allCars = [];
  Map<String, List<Car>> _grouped = {};
  bool _carsLoading = true;
  String? _carsError;
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _activeCategory = 'ALL';

  late final AnimationController _bgCtrl;

  bool get _isGuest => widget.isGuest;

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 14))
      ..repeat(reverse: true);

    _loadCars();
    if (!_isGuest) _loadDealerData();
    else _loading = false;
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Load dealer stats ──────────────────────────────────────────────────────
  Future<void> _loadDealerData() async {
    setState(() => _loading = true);
    try {
      _dealer = await _service.getCurrentDealer();
      if (_dealer != null) {
        _stats = await _service.getDealerStats(_dealer!.id);
        _recentOrders = (await _service.getOrdersForDealer(_dealer!.id)).take(5).toList();
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  // ── Load public car listing ────────────────────────────────────────────────
  Future<void> _loadCars() async {
    setState(() { _carsLoading = true; _carsError = null; });
    try {
      final all = await _service.getAllAvailableCars();
      final grouped = <String, List<Car>>{};
      for (final cat in _kAllCategories) {
        final list = all.where((c) => c.category == cat).toList();
        if (list.isNotEmpty) grouped[cat] = list;
      }
      final rest = all.where((c) => !_kAllCategories.contains(c.category)).toList();
      if (rest.isNotEmpty) grouped['Other'] = [...(grouped['Other'] ?? []), ...rest];
      if (mounted) setState(() { _allCars = all; _grouped = grouped; _carsLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _carsError = e.toString(); _carsLoading = false; });
    }
  }

  List<Car> get _displayCars {
    var source = _activeCategory == 'ALL' ? _allCars : (_grouped[_activeCategory] ?? []);
    if (_query.trim().isNotEmpty) {
      final q = _query.toLowerCase();
      source = source.where((c) =>
          c.make.toLowerCase().contains(q) ||
          c.model.toLowerCase().contains(q)).toList();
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
            // Shared animated mesh background
            _AnimatedMesh(controller: _bgCtrl),

            SafeArea(
              child: IndexedStack(
                index: _selectedIndex,
                children: [
                  // Tab 0: Home (guests + dealers both see car browsing)
                  _buildHomeTab(),

                  // Tab 1: My Cars (dealer only)
                  _isGuest
                      ? _buildLockedTab('Magari')
                      : CarsScreen(dealer: _dealer),

                  // Tab 2: Orders (dealer only)
                  _isGuest
                      ? _buildLockedTab('Maagizo')
                      : OrdersScreen(dealer: _dealer),

                  // Tab 3: Plans (dealer only)
                  _isGuest
                      ? _buildLockedTab('Mipango')
                      : PlansScreen(dealer: _dealer),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: _buildBottomNav(),
        floatingActionButton: _buildFab(),
      ),
    );
  }

  // ── Bottom nav ─────────────────────────────────────────────────────────────
  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: _kNavyMid,
        border: const Border(top: BorderSide(color: _kSlateLight, width: 1)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 20,
              offset: const Offset(0, -4)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(children: [
            _navItem(0, Icons.home_outlined, Icons.home_rounded, 'Nyumbani'),
            _navItem(1, Icons.directions_car_outlined, Icons.directions_car_rounded, 'Magari'),
            _navItem(2, Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Maagizo'),
            _navItem(3, Icons.schedule_outlined, Icons.schedule_rounded, 'Mipango'),
          ]),
        ),
      ),
    );
  }

  Widget _navItem(int idx, IconData icon, IconData activeIcon, String label) {
    final selected = _selectedIndex == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedIndex = idx),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: selected
              ? BoxDecoration(
                  color: _kTeal.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _kTeal.withOpacity(0.25)),
                )
              : null,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(selected ? activeIcon : icon,
                color: selected ? _kTeal : _kTextDim, size: 22),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(
                color: selected ? _kTeal : _kTextDim,
                fontSize: 10,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
          ]),
        ),
      ),
    );
  }

  // ── FAB ────────────────────────────────────────────────────────────────────
  Widget? _buildFab() {
    if (_isGuest || _dealer == null) return null;
    if (_selectedIndex == 1) {
      return FloatingActionButton.extended(
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => AddCarScreen(dealer: _dealer!))),
        backgroundColor: _kTeal,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Ongeza Gari',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      );
    }
    if (_selectedIndex == 2) {
      return FloatingActionButton.extended(
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => NewOrderScreen(dealer: _dealer!))),
        backgroundColor: _kGold,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Agizo Jipya',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      );
    }
    return null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // HOME TAB
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildHomeTab() {
    if (_carsLoading && _loading) {
      return const Center(child: CircularProgressIndicator(color: _kTeal));
    }

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // ── App bar ──────────────────────────────────────────────────────
        SliverToBoxAdapter(child: _buildAppBar()),

        // ── Search ───────────────────────────────────────────────────────
        SliverToBoxAdapter(child: _buildSearchBar()),

        // ── Guest banner ─────────────────────────────────────────────────
        if (_isGuest)
          SliverToBoxAdapter(child: _buildGuestBanner()),

        // ── Category pills ───────────────────────────────────────────────
        SliverToBoxAdapter(child: _buildCategoryTabs()),

        // ── Cars error state ─────────────────────────────────────────────
        if (_carsError != null)
          SliverToBoxAdapter(child: _buildCarsError()),

        // ── ALL view: hero + horizontal rows ─────────────────────────────
        // NOTE: Dart collection-if does not allow else-if/else after a spread
        // (...[]) — each branch must be its own top-level if expression.
        if (_carsError == null && _activeCategory == 'ALL' && _query.isEmpty) ...[
          if (_allCars.isNotEmpty)
            SliverToBoxAdapter(child: _buildHero()),
          for (final entry in _grouped.entries) ...[
            SliverToBoxAdapter(child: _buildSectionHeader(entry.key)),
            SliverToBoxAdapter(child: _buildHorizontalRow(entry.value)),
          ],
          if (!_isGuest && _dealer != null)
            SliverToBoxAdapter(child: _buildDealerStatsSection()),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],

        // ── Filtered grid ─────────────────────────────────────────────────
        if (_carsError == null && !(_activeCategory == 'ALL' && _query.isEmpty)) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: Row(children: [
                Text(_query.isNotEmpty ? 'Matokeo: "$_query"' : _activeCategory,
                    style: const TextStyle(color: _kWhite90, fontSize: 15,
                        fontWeight: FontWeight.w800)),
                const SizedBox(width: 6),
                Container(width: 5, height: 5,
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: _kTeal)),
                const Spacer(),
                Text('${_displayCars.length} magari',
                    style: const TextStyle(color: _kTextDim, fontSize: 12)),
              ]),
            ),
          ),
          if (_displayCars.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 60),
                child: Column(children: [
                  const Icon(Icons.search_off_rounded, color: _kTextDim, size: 48),
                  const SizedBox(height: 12),
                  const Text('Hakuna gari', style: TextStyle(color: _kTextDim, fontSize: 14)),
                ]),
              ),
            ),
          if (_displayCars.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => _CarGridCard(
                    car: _displayCars[i],
                    onTap: () => _openDetail(_displayCars[i]),
                  ),
                  childCount: _displayCars.length,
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

  // ── App bar — Partners-style ───────────────────────────────────────────────
  Widget _buildAppBar() {
    final firstName = !_isGuest && _dealer != null
        ? _dealer!.ownerName.split(' ').first
        : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        // Left: title
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              _isGuest ? 'Magari' : 'Habari, $firstName 👋',
              style: const TextStyle(
                color: _kWhite90, fontSize: 26,
                fontWeight: FontWeight.w900, letterSpacing: -0.5, height: 1.1,
              ),
            ),
            const SizedBox(height: 3),
            const Text('Gari Polepole',
                style: TextStyle(color: _kTeal, fontSize: 13, fontWeight: FontWeight.w600)),
          ]),
        ),

        // Right: location chip + bell
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: _kSlate, borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _kSlateLight),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.location_on_rounded, color: _kTeal, size: 13),
              const SizedBox(width: 4),
              Text(
                _isGuest ? 'Tanzania' : (_dealer?.region ?? 'Tanzania'),
                style: const TextStyle(color: _kTeal, fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ]),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _isGuest ? _promptLogin : null,
            child: Container(
              width: 38, height: 38,
              decoration: BoxDecoration(color: _kSlate,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _kSlateLight)),
              child: Icon(
                _isGuest ? Icons.person_outline_rounded : Icons.notifications_none_rounded,
                color: _isGuest ? _kTextDim : _kWhite90, size: 18,
              ),
            ),
          ),
        ]),
      ]),
    );
  }

  // ── Search bar ─────────────────────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        height: 50,
        decoration: BoxDecoration(color: _kSlate,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kSlateLight)),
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
                border: InputBorder.none, isDense: true,
              ),
            ),
          ),
          if (_query.isNotEmpty)
            GestureDetector(
              onTap: () { _searchCtrl.clear(); setState(() => _query = ''); },
              child: const Padding(padding: EdgeInsets.only(right: 12),
                  child: Icon(Icons.close_rounded, color: _kTextDim, size: 18)),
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
            Expanded(child: Text('Ingia au Jisajili ili kuweza kuagiza gari',
                style: TextStyle(color: _kGold, fontSize: 12, fontWeight: FontWeight.w600))),
            Icon(Icons.arrow_forward_ios_rounded, color: _kGold, size: 12),
          ]),
        ),
      ),
    );
  }

  // ── Category pills ─────────────────────────────────────────────────────────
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
          const labels = {
            'ALL': 'ZOTE', 'Sedan': 'SEDAN', 'SUV': 'SUV',
            'Truck': 'TRUCK', 'Van': 'VAN', 'Hatchback': 'HATCHBACK',
          };
          return GestureDetector(
            onTap: () => setState(() => _activeCategory = cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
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
              child: Text(labels[cat] ?? cat.toUpperCase(),
                  style: TextStyle(
                    color: active ? Colors.white : _kTextDim,
                    fontSize: 12,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                  )),
            ),
          );
        },
      ),
    );
  }

  // ── Cars error ─────────────────────────────────────────────────────────────
  Widget _buildCarsError() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.wifi_off_rounded, color: _kTextDim, size: 48),
        const SizedBox(height: 12),
        const Text('Tatizo la muunganiko',
            style: TextStyle(color: _kWhite90, fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(_carsError ?? '', textAlign: TextAlign.center,
            style: const TextStyle(color: _kTextDim, fontSize: 11)),
        const SizedBox(height: 18),
        GestureDetector(
          onTap: _loadCars,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_kTeal, _kTealDark]),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: _kTeal.withOpacity(0.4), blurRadius: 12)],
            ),
            child: const Text('Jaribu Tena',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
        ),
      ]),
    );
  }

  // ── Hero card ──────────────────────────────────────────────────────────────
  Widget _buildHero() {
    final featured = _allCars.firstWhere(
        (c) => c.featured, orElse: () => _allCars.first);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: GestureDetector(
        onTap: () => _openDetail(featured),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Container(
            height: 186,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Color(0xFF0D2137), Color(0xFF0A1A2E)],
              ),
            ),
            child: Stack(children: [
              // Glow
              Positioned(right: -40, top: -40,
                child: Container(width: 200, height: 200,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [_kTeal.withOpacity(0.15), Colors.transparent])))),
              // Car image
              Positioned(right: 0, top: 0, bottom: 0,
                child: SizedBox(width: 190,
                  child: featured.primaryImageUrl.isNotEmpty
                      ? Image.network(featured.primaryImageUrl, fit: BoxFit.cover)
                      : Container(color: _kTeal.withOpacity(0.07),
                          child: const Center(child: Icon(Icons.directions_car_rounded, color: _kTeal, size: 72))))),
              // Fade overlay
              Positioned(left: 0, top: 0, bottom: 0, right: 100,
                child: Container(decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [Color(0xFF0D2137), Colors.transparent])))),
              // Text
              Positioned(left: 20, top: 20, bottom: 20, right: 140,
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
                      child: const Text('⭐  TOP OFFER',
                          style: TextStyle(color: _kGold, fontSize: 9,
                              fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                    ),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(featured.make, style: const TextStyle(color: _kTextDim, fontSize: 11)),
                      Text(featured.model, style: const TextStyle(color: _kWhite90, fontSize: 20,
                          fontWeight: FontWeight.w900, height: 1.1)),
                      Text('${featured.year}', style: const TextStyle(color: _kTextDim, fontSize: 11)),
                    ]),
                    Row(children: [
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('BEI', style: TextStyle(color: _kTextDim, fontSize: 9,
                            fontWeight: FontWeight.w600, letterSpacing: 0.6)),
                        Text(AppFormat.shortCurrency(featured.price),
                            style: const TextStyle(color: _kTeal, fontSize: 14, fontWeight: FontWeight.w800)),
                      ]),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(color: _kTeal, borderRadius: BorderRadius.circular(9),
                          boxShadow: [BoxShadow(color: _kTeal.withOpacity(0.4), blurRadius: 8)]),
                        child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 14),
                      ),
                    ]),
                  ],
                )),
            ]),
          ),
        ),
      ),
    );
  }

  // ── Section header ─────────────────────────────────────────────────────────
  Widget _buildSectionHeader(String cat) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
      child: Row(children: [
        Text(cat.toUpperCase(), style: const TextStyle(color: _kWhite90, fontSize: 14,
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
      height: 210,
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

  // ── Dealer stats section (shown to logged-in dealers on home tab) ──────────
  Widget _buildDealerStatsSection() {
    if (_loading || _stats == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Text('MUHTASARI WAKO', style: TextStyle(color: _kWhite90, fontSize: 14,
              fontWeight: FontWeight.w800, letterSpacing: 1.1)),
          SizedBox(width: 6),
          Icon(Icons.bar_chart_rounded, color: _kTeal, size: 16),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          _StatPill('Maagizo', '${_stats!['total_orders']}', Icons.receipt_long_rounded),
          const SizedBox(width: 10),
          _StatPill('Yanayoendelea', '${_stats!['active_orders']}', Icons.directions_car_rounded),
          const SizedBox(width: 10),
          _StatPill('Mapato/Mwezi',
              AppFormat.shortCurrency((_stats!['monthly_expected'] as num).toDouble()),
              Icons.trending_up_rounded),
        ]),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: _QuickAction('Ongeza Gari', Icons.add_circle_outline,
              () => setState(() => _selectedIndex = 1))),
          const SizedBox(width: 12),
          Expanded(child: _QuickAction('Agizo Jipya', Icons.post_add_rounded,
              () => setState(() => _selectedIndex = 2))),
        ]),
      ]),
    );
  }

  // ── Open detail sheet ──────────────────────────────────────────────────────
  void _openDetail(Car car) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CarDetailSheet(
        car: car, isGuest: _isGuest, onLogin: _promptLogin),
    );
  }

  // ── Locked tab (guests) — NO navigation to login, just a prompt ────────────
  Widget _buildLockedTab(String tabName) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(color: _kSlate, shape: BoxShape.circle,
                border: Border.all(color: _kSlateLight, width: 2)),
            child: const Icon(Icons.lock_outline_rounded, color: _kTextDim, size: 32),
          ),
          const SizedBox(height: 20),
          const Text('Inahitaji Akaunti', style: TextStyle(color: _kWhite90, fontSize: 18,
              fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Text('Sehemu ya $tabName inapatikana kwa Dealers tu.\nIngia au jisajili kuendelea.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _kTextDim, fontSize: 13, height: 1.6)),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: _promptLogin,
            child: Container(
              height: 50, width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_kTeal, _kTealDark]),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: _kTeal.withOpacity(0.4), blurRadius: 14, offset: const Offset(0, 6))],
              ),
              child: const Center(child: Text('INGIA / JISAJILI',
                  style: TextStyle(color: Colors.white, fontSize: 14,
                      fontWeight: FontWeight.w800, letterSpacing: 1))),
            ),
          ),
        ]),
      ),
    );
  }

  // ── Push to login WITHOUT replacing dashboard ──────────────────────────────
  void _promptLogin() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stat pill for dealer home
// ─────────────────────────────────────────────────────────────────────────────
class _StatPill extends StatelessWidget {
  final String label, value;
  final IconData icon;
  const _StatPill(this.label, this.value, this.icon);

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(color: _kSlate, borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _kSlateLight)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: _kTeal, size: 16),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(color: _kWhite90, fontSize: 15,
            fontWeight: FontWeight.w800)),
        Text(label, style: const TextStyle(color: _kTextDim, fontSize: 9)),
      ]),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Quick action button
// ─────────────────────────────────────────────────────────────────────────────
class _QuickAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _QuickAction(this.label, this.icon, this.onTap);

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(color: _kTeal.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _kTeal.withOpacity(0.25))),
      child: Column(children: [
        Icon(icon, color: _kTeal, size: 26),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: _kTeal, fontSize: 12,
            fontWeight: FontWeight.w700)),
      ]),
    ),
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
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 168,
      decoration: BoxDecoration(color: _kSlate, borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _kSlateLight),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.22),
              blurRadius: 14, offset: const Offset(0, 6))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          child: SizedBox(height: 108, width: double.infinity,
            child: car.primaryImageUrl.isNotEmpty
                ? Image.network(car.primaryImageUrl, fit: BoxFit.cover)
                : Container(color: _kTeal.withOpacity(0.07),
                    child: const Center(child: Icon(Icons.directions_car_rounded, color: _kTeal, size: 42)))),
        ),
        Padding(padding: const EdgeInsets.all(11),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(car.make, style: const TextStyle(color: _kTextDim, fontSize: 10)),
            Text(car.model, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _kWhite90, fontSize: 14, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(AppFormat.shortCurrency(car.price),
                  style: const TextStyle(color: _kTeal, fontSize: 12, fontWeight: FontWeight.w700)),
              Container(padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(color: _kTeal.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(7)),
                  child: const Icon(Icons.arrow_forward_rounded, color: _kTeal, size: 12)),
            ]),
          ])),
      ]),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Grid car card
// ─────────────────────────────────────────────────────────────────────────────
class _CarGridCard extends StatelessWidget {
  final Car car;
  final VoidCallback onTap;
  const _CarGridCard({required this.car, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      decoration: BoxDecoration(color: _kSlate, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _kSlateLight)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: SizedBox(width: double.infinity,
              child: car.primaryImageUrl.isNotEmpty
                  ? Image.network(car.primaryImageUrl, fit: BoxFit.cover)
                  : Container(color: _kTeal.withOpacity(0.07),
                      child: const Center(child: Icon(Icons.directions_car_rounded, color: _kTeal, size: 46)))),
          ),
        ),
        Padding(padding: const EdgeInsets.all(10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${car.make} ${car.model}', maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _kWhite90, fontSize: 12, fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text(AppFormat.shortCurrency(car.price),
                style: const TextStyle(color: _kTeal, fontSize: 12, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text('${car.year}  ·  ${car.condition}',
                style: const TextStyle(color: _kTextDim, fontSize: 10)),
          ])),
      ]),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Car detail bottom sheet
// ─────────────────────────────────────────────────────────────────────────────
class _CarDetailSheet extends StatelessWidget {
  final Car car;
  final bool isGuest;
  final VoidCallback onLogin;
  const _CarDetailSheet({required this.car, required this.isGuest, required this.onLogin});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.88, maxChildSize: 0.96, minChildSize: 0.5,
      builder: (_, sc) => Container(
        decoration: const BoxDecoration(color: _kNavyMid,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
        child: ListView(controller: sc, padding: EdgeInsets.zero, children: [
          const SizedBox(height: 12),
          Center(child: Container(width: 40, height: 4,
              decoration: BoxDecoration(color: _kSlateLight,
                  borderRadius: BorderRadius.circular(4)))),
          const SizedBox(height: 16),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ClipRRect(borderRadius: BorderRadius.circular(20),
              child: SizedBox(height: 220,
                child: car.primaryImageUrl.isNotEmpty
                    ? Image.network(car.primaryImageUrl, fit: BoxFit.cover)
                    : Container(color: _kTeal.withOpacity(0.07),
                        child: const Center(child: Icon(Icons.directions_car_rounded,
                            color: _kTeal, size: 80)))))),
          const SizedBox(height: 18),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(car.fullName.toUpperCase(),
                style: const TextStyle(color: _kWhite90, fontSize: 22,
                    fontWeight: FontWeight.w900, letterSpacing: 0.3))),
          const SizedBox(height: 14),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              _InfoPill(label: 'BEI', value: AppFormat.currency(car.price)),
              const SizedBox(width: 12),
              _InfoPill(label: 'MWAKA', value: '${car.year}'),
            ])),
          const SizedBox(height: 14),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              decoration: BoxDecoration(color: _kSlate, borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _kSlateLight)),
              child: Column(children: [
                _SpecRow('Hali', car.condition),
                const Divider(height: 1, color: _kSlateLight),
                _SpecRow('Gearbox', car.transmission),
                const Divider(height: 1, color: _kSlateLight),
                _SpecRow('Mafuta', car.fuelType),
                const Divider(height: 1, color: _kSlateLight),
                _SpecRow('Malipo ya Kwanza', AppFormat.currency(car.upfrontAmount)),
                if (car.engineSize != null) ...[
                  const Divider(height: 1, color: _kSlateLight),
                  _SpecRow('Injini', car.engineSize!),
                ],
              ]),
            )),
          if (car.dealer != null) ...[
            const SizedBox(height: 12),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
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
              )),
          ],
          const SizedBox(height: 24),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
            child: isGuest
                ? Column(children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: _kGold.withOpacity(0.09),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _kGold.withOpacity(0.3))),
                      child: const Text('Ingia au Jisajili ili kuweza kuagiza gari hili.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _kGold, fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(height: 12),
                    _TealBtn(label: 'INGIA / JISAJILI', onTap: onLogin),
                  ])
                : _TealBtn(label: 'AGIZA SASA', onTap: () => Navigator.pop(context))),
          const SizedBox(height: 36),
        ]),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final String label, value;
  const _InfoPill({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
      decoration: BoxDecoration(color: _kSlate, borderRadius: BorderRadius.circular(13),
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

class _TealBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _TealBtn({required this.label, required this.onTap});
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
      child: Center(child: Text(label, style: const TextStyle(color: Colors.white,
          fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 1))),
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
      painter: _MeshPainter(controller.value), child: const SizedBox.expand()),
  );
}

class _MeshPainter extends CustomPainter {
  final double t;
  _MeshPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()
      ..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [_kNavy, Color(0xFF080D18)]).createShader(Offset.zero & size));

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
    for (double x = 0; x < size.width; x += 40) canvas.drawLine(Offset(x, 0), Offset(x, size.height), gp);
    for (double y = 0; y < size.height; y += 40) canvas.drawLine(Offset(0, y), Offset(size.width, y), gp);
  }

  void _orb(Canvas canvas, Size size, {required double cx, required double cy,
      required double r, required Color color}) {
    canvas.drawCircle(Offset(cx, cy), r, Paint()
      ..shader = RadialGradient(colors: [color, Colors.transparent])
          .createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)));
  }

  @override
  bool shouldRepaint(_MeshPainter old) => old.t != t;
}