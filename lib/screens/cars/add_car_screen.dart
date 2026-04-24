// lib/screens/cars/add_car_screen.dart
import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/supabase_service.dart';
import '../../models/models.dart';

class AddCarScreen extends StatefulWidget {
  final Dealer dealer;
  const AddCarScreen({super.key, required this.dealer});

  @override
  State<AddCarScreen> createState() => _AddCarScreenState();
}

class _AddCarScreenState extends State<AddCarScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = SupabaseService();
  bool _loading = false;

  String _make = AppConstants.carMakes[0];
  final _modelCtrl = TextEditingController();
  final _yearCtrl = TextEditingController(text: '2020');
  final _colorCtrl = TextEditingController();
  final _mileageCtrl = TextEditingController(text: '0');
  final _engineCtrl = TextEditingController();
  String _transmission = 'Automatic';
  String _fuel = 'Petrol';
  String _condition = 'Foreign Used';
  final _priceCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ongeza Gari'),
        leading: const BackButton(color: Colors.white),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _section('Taarifa za Msingi'),
              DropdownButtonFormField<String>(
                value: _make,
                decoration: const InputDecoration(labelText: 'Chapa *'),
                items: AppConstants.carMakes
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (v) => setState(() => _make = v!),
              ),
              const SizedBox(height: 14),
              _field(_modelCtrl, 'Modeli *', hintText: 'e.g., Corolla, X-Trail',
                  validator: (v) => v!.isEmpty ? 'Ingiza modeli' : null),
              Row(
                children: [
                  Expanded(
                    child: _field(_yearCtrl, 'Mwaka *', type: TextInputType.number,
                        validator: (v) => v!.isEmpty ? 'Ingiza mwaka' : null),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: _field(_colorCtrl, 'Rangi *',
                      validator: (v) => v!.isEmpty ? 'Ingiza rangi' : null)),
                ],
              ),
              _section('Maelezo ya Kiufundi'),
              DropdownButtonFormField<String>(
                value: _condition,
                decoration: const InputDecoration(labelText: 'Hali *'),
                items: const [
                  DropdownMenuItem(value: 'New', child: Text('Mpya')),
                  DropdownMenuItem(value: 'Foreign Used', child: Text('Foreign Used')),
                  DropdownMenuItem(value: 'Local Used', child: Text('Local Used')),
                ],
                onChanged: (v) => setState(() => _condition = v!),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _transmission,
                      decoration: const InputDecoration(labelText: 'Gearbox'),
                      items: const [
                        DropdownMenuItem(value: 'Automatic', child: Text('Automatic')),
                        DropdownMenuItem(value: 'Manual', child: Text('Manual')),
                      ],
                      onChanged: (v) => setState(() => _transmission = v!),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _fuel,
                      decoration: const InputDecoration(labelText: 'Mwendo'),
                      items: const [
                        DropdownMenuItem(value: 'Petrol', child: Text('Petrol')),
                        DropdownMenuItem(value: 'Diesel', child: Text('Diesel')),
                        DropdownMenuItem(value: 'Hybrid', child: Text('Hybrid')),
                        DropdownMenuItem(value: 'Electric', child: Text('Electric')),
                      ],
                      onChanged: (v) => setState(() => _fuel = v!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _field(_mileageCtrl, 'Kilomita',
                      type: TextInputType.number)),
                  const SizedBox(width: 12),
                  Expanded(child: _field(_engineCtrl, 'Injini (cc)',
                      hintText: 'e.g., 1500cc')),
                ],
              ),
              _section('Bei na Maelezo'),
              _field(_priceCtrl, 'Bei ya Gari (TZS) *',
                  type: TextInputType.number, hintText: 'e.g., 25000000',
                  validator: (v) => v!.isEmpty ? 'Ingiza bei' : null),
              const SizedBox(height: 4),
              if (_priceCtrl.text.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.activeBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      _previewRow('Malipo ya Kwanza (50%)',
                          AppFormat.currency((double.tryParse(_priceCtrl.text.replaceAll(',', '')) ?? 0) * 0.5)),
                      _previewRow('6 mwezi/mwezi',
                          AppFormat.currency((double.tryParse(_priceCtrl.text.replaceAll(',', '')) ?? 0) * 0.5 / 6)),
                      _previewRow('12 miezi/mwezi',
                          AppFormat.currency((double.tryParse(_priceCtrl.text.replaceAll(',', '')) ?? 0) * 0.5 / 12)),
                      _previewRow('24 miezi/mwezi',
                          AppFormat.currency((double.tryParse(_priceCtrl.text.replaceAll(',', '')) ?? 0) * 0.5 / 24)),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Maelezo ya Ziada',
                  hintText: 'Hali ya gari, vifaa maalum, historia...',
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          height: 20, width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('HIFADHI GARI'),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 14),
      child: Text(title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.primary)),
    );
  }

  Widget _field(TextEditingController ctrl, String label,
      {TextInputType? type, String? hintText, String? Function(String?)? validator}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: ctrl,
        keyboardType: type,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(labelText: label, hintText: hintText),
        validator: validator,
      ),
    );
  }

  Widget _previewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.activeText)),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await _service.addCar({
        'dealer_id': widget.dealer.id,
        'make': _make,
        'model': _modelCtrl.text.trim(),
        'year': int.parse(_yearCtrl.text),
        'color': _colorCtrl.text.trim(),
        'mileage': int.tryParse(_mileageCtrl.text) ?? 0,
        'engine_size': _engineCtrl.text.trim().isNotEmpty ? _engineCtrl.text.trim() : null,
        'transmission': _transmission,
        'fuel_type': _fuel,
        'condition': _condition,
        'price': double.parse(_priceCtrl.text.replaceAll(',', '')),
        'description': _descCtrl.text.trim().isNotEmpty ? _descCtrl.text.trim() : null,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✓ Gari limeongezwa!'), backgroundColor: AppColors.success),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hitilafu: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _modelCtrl.dispose();
    _yearCtrl.dispose();
    _colorCtrl.dispose();
    _mileageCtrl.dispose();
    _engineCtrl.dispose();
    _priceCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }
}
