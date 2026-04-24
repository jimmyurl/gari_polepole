import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/supabase_service.dart';
import '../../models/models.dart';
import '../cars/cars_screen.dart';
import '../orders/orders_screen.dart';
import '../plans/plans_screen.dart';
import '../cars/add_car_screen.dart';
import '../orders/new_order_screen.dart';
import '../auth/login_screen.dart';

class DashboardScreen extends StatefulWidget {
  final bool isGuest;
  
  const DashboardScreen({
    super.key,
    this.isGuest = false,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _service = SupabaseService();
  int _selectedIndex = 0;
  Dealer? _dealer;
  Map<String, dynamic>? _stats;
  List<Order> _recentOrders = [];
  bool _loading = true;

  bool get _isGuest => widget.isGuest;

  @override
  void initState() {
    super.initState();
    if (!_isGuest) {
      _loadData();
    } else {
      _loading = false;
    }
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
    } catch (e) {
      // handle silently
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildHome(),
          if (!_isGuest) CarsScreen(dealer: _dealer) else _buildGuestBlock(),
          if (!_isGuest) OrdersScreen(dealer: _dealer) else _buildGuestBlock(),
          if (!_isGuest) PlansScreen(dealer: _dealer) else _buildGuestBlock(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        backgroundColor: Colors.white,
        indicatorColor: AppColors.primary.withOpacity(0.15),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard, color: AppColors.primary),
            label: 'Nyumbani',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_car_outlined),
            selectedIcon: Icon(Icons.directions_car, color: AppColors.primary),
            label: 'Magari',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long, color: AppColors.primary),
            label: 'Maagizo',
          ),
          NavigationDestination(
            icon: Icon(Icons.schedule_outlined),
            selectedIcon: Icon(Icons.schedule, color: AppColors.primary),
            label: 'Mipango',
          ),
        ],
      ),
      floatingActionButton: !_isGuest && _selectedIndex == 1
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => AddCarScreen(dealer: _dealer!))),
              backgroundColor: AppColors.primary,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Ongeza Gari', style: TextStyle(color: Colors.white)),
            )
          : !_isGuest && _selectedIndex == 2
              ? FloatingActionButton.extended(
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => NewOrderScreen(dealer: _dealer!))),
                  backgroundColor: AppColors.accent,
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: const Text('Agizo Jipya', style: TextStyle(color: Colors.white)),
                )
              : null,
    );
  }

  Widget _buildHome() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_isGuest) {
      return _buildGuestHome();
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildWelcomeCard(),
                const SizedBox(height: 20),
                _buildStatsGrid(),
                const SizedBox(height: 24),
                _buildQuickActions(),
                const SizedBox(height: 24),
                _buildRecentOrders(),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuestHome() {
    return CustomScrollView(
      slivers: [
        _buildAppBar(),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryLight],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.explore, color: Colors.white, size: 52),
                    const SizedBox(height: 16),
                    const Text('Karibu Gari Polepole',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    const Text(
                        'Unaweza kutazama magari bila akaunti. Ili kuweka agizo au kuongeza gari, tafadhali jisajili kama Dealer.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.5)),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const LoginScreen())),
                            style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(vertical: 14)),
                            child: const Text('Ingia / Jisajili',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text('Magari ya Umma',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('Orodha ya magari ya umma itaonekana hapa',
                      style: TextStyle(color: AppColors.textSecondary)),
                ),
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildGuestBlock() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_outline, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text('Sehemu hii inahitaji akaunti',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('Tafadhali ingia kama Dealer kuona sehemu hii',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.pushReplacement(
                  context, MaterialPageRoute(builder: (_) => const LoginScreen())),
              child: const Text('Ingia Sasa'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 120,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(AppConstants.appName,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primaryDark, AppColors.primary],
            ),
          ),
        ),
      ),
      actions: [
        if (!_isGuest)
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () async {
              await _service.signOut();
              if (mounted) {
                Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
              }
            },
          ),
      ],
    );
  }

  Widget _buildWelcomeCard() {
    if (_dealer == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryLight],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Habari, ${_dealer!.ownerName.split(' ').first}! 👋',
                    style: const TextStyle(
                        color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(_dealer!.businessName,
                    style: const TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      _dealer!.isVerified ? Icons.verified : Icons.pending,
                      color: _dealer!.isVerified ? AppColors.accentLight : Colors.white54,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _dealer!.isVerified ? 'Imethibitishwa' : 'Inasubiri uthibitisho',
                      style: TextStyle(
                        color: _dealer!.isVerified ? AppColors.accentLight : Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.directions_car, color: Colors.white30, size: 60),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    if (_stats == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Muhtasari',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.4,
          children: [
            _statCard('Maagizo Yote', '${_stats!['total_orders']}',
                Icons.receipt_long, AppColors.primary),
            _statCard('Yanayoendelea', '${_stats!['active_orders']}',
                Icons.directions_car, AppColors.info),
            _statCard('Yanayosubiri', '${_stats!['pending_orders']}',
                Icons.hourglass_empty, AppColors.warning),
            _statCard('Mapato/Mwezi',
                AppFormat.shortCurrency((_stats!['monthly_expected'] as num).toDouble()),
                Icons.trending_up, AppColors.success),
          ],
        ),
      ],
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 28),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
              Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Vitendo vya Haraka',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _actionButton(
                'Ongeza Gari',
                Icons.add_circle_outline,
                AppColors.primary,
                () => setState(() => _selectedIndex = 1),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _actionButton(
                'Agizo Jipya',
                Icons.post_add,
                AppColors.accent,
                () => setState(() => _selectedIndex = 2),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _actionButton(String label, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentOrders() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Maagizo ya Hivi Karibuni',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            TextButton(
              onPressed: () => setState(() => _selectedIndex = 2),
              child: const Text('Ona Yote'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_recentOrders.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text('Bado hakuna maagizo', style: TextStyle(color: AppColors.textSecondary)),
            ),
          )
        else
          ...(_recentOrders.map((o) => _orderListTile(o))),
      ],
    );
  }

  Widget _orderListTile(Order order) {
    final statusColor = _statusColor(order.status);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withOpacity(0.1),
          child: const Icon(Icons.directions_car, color: AppColors.primary, size: 20),
        ),
        title: Text(order.car?.fullName ?? 'Gari',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text(order.customer?.fullName ?? '—',
            style: const TextStyle(fontSize: 12)),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(order.status,
                  style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 4),
            Text(order.orderNumber,
                style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Active': return AppColors.success;
      case 'Pending': return AppColors.warning;
      case 'Completed': return AppColors.info;
      case 'Approved': return AppColors.primaryLight;
      case 'Defaulted': return AppColors.error;
      default: return AppColors.textSecondary;
    }
  }
}