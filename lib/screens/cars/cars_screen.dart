// lib/screens/cars/cars_screen.dart
import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/supabase_service.dart';
import '../../models/models.dart';

class CarsScreen extends StatefulWidget {
  final Dealer? dealer;
  const CarsScreen({super.key, required this.dealer});

  @override
  State<CarsScreen> createState() => _CarsScreenState();
}

class _CarsScreenState extends State<CarsScreen> {
  final _service = SupabaseService();
  List<Car> _cars = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.dealer == null) return;
    setState(() => _loading = true);
    try {
      _cars = await _service.getCarsForDealer(widget.dealer!.id);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Magari Yangu'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _cars.isEmpty
              ? _buildEmpty()
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _cars.length,
                    itemBuilder: (_, i) => _carCard(_cars[i]),
                  ),
                ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.directions_car_outlined, size: 80, color: AppColors.border),
          const SizedBox(height: 16),
          const Text('Bado hujaorodhesha gari',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text('Bonyeza + kuongeza gari lako la kwanza',
              style: TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _carCard(Car car) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: SizedBox(
              height: 180,
              width: double.infinity,
              child: car.primaryImageUrl.isNotEmpty
                  ? Image.network(car.primaryImageUrl, fit: BoxFit.cover)
                  : Container(
                      color: AppColors.primary.withOpacity(0.1),
                      child: const Center(
                        child: Icon(Icons.directions_car, size: 60, color: AppColors.primary),
                      ),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(car.fullName,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: car.isAvailable
                            ? AppColors.activeBg
                            : AppColors.pendingBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        car.isAvailable ? 'Inapatikana' : 'Haipatikani',
                        style: TextStyle(
                          fontSize: 11,
                          color: car.isAvailable ? AppColors.activeText : AppColors.pendingText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _tag(car.condition),
                    const SizedBox(width: 6),
                    _tag(car.transmission),
                    const SizedBox(width: 6),
                    _tag(car.fuelType),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(AppFormat.currency(car.price),
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800,
                                color: AppColors.primary)),
                        Text('Malipo ya kwanza: ${AppFormat.currency(car.upfrontAmount)}',
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.textSecondary)),
                      ],
                    ),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => _toggleAvailability(car),
                          icon: Icon(
                            car.isAvailable ? Icons.visibility : Icons.visibility_off,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        IconButton(
                          onPressed: () => _confirmDelete(car),
                          icon: const Icon(Icons.delete_outline, color: AppColors.error),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
    );
  }

  Future<void> _toggleAvailability(Car car) async {
    await _service.updateCar(car.id, {'is_available': !car.isAvailable});
    _load();
  }

  Future<void> _confirmDelete(Car car) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Futa Gari'),
        content: Text('Je, unataka kufuta ${car.fullName}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hapana')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Futa'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _service.deleteCar(car.id);
      _load();
    }
  }
}
