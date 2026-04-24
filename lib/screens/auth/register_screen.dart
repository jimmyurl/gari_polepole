// lib/screens/auth/register_screen.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../utils/constants.dart';
import '../../services/supabase_service.dart';
import '../dashboard/dashboard_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = SupabaseService();
  int _currentStep = 0;
  bool _loading = false;

  // Account fields
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  // Dealer fields
  final _businessNameCtrl = TextEditingController();
  final _ownerNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _tinCtrl = TextEditingController();
  String _selectedRegion = AppConstants.tanzaniaRegions[1]; // Dar es Salaam

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Jisajili - Duka la Magari'),
        leading: const BackButton(color: Colors.white),
      ),
      body: Form(
        key: _formKey,
        child: Stepper(
          currentStep: _currentStep,
          onStepContinue: _onContinue,
          onStepCancel: _currentStep > 0
              ? () => setState(() => _currentStep--)
              : null,
          controlsBuilder: (context, details) {
            return Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _loading ? null : details.onStepContinue,
                      child: _loading
                          ? const SizedBox(
                              height: 20, width: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : Text(_currentStep == 1 ? 'JISAJILI' : 'ENDELEA'),
                    ),
                  ),
                  if (_currentStep > 0) ...[
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: details.onStepCancel,
                      child: const Text('RUDI'),
                    ),
                  ],
                ],
              ),
            );
          },
          steps: [
            Step(
              title: const Text('Akaunti'),
              subtitle: const Text('Taarifa za kuingia'),
              isActive: _currentStep >= 0,
              state: _currentStep > 0 ? StepState.complete : StepState.indexed,
              content: _buildAccountStep(),
            ),
            Step(
              title: const Text('Duka Lako'),
              subtitle: const Text('Taarifa za biashara'),
              isActive: _currentStep >= 1,
              state: _currentStep > 1 ? StepState.complete : StepState.indexed,
              content: _buildDealerStep(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccountStep() {
    return Column(
      children: [
        TextFormField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Barua Pepe *',
            prefixIcon: Icon(Icons.email_outlined),
          ),
          validator: (v) {
            if (v!.isEmpty) return 'Ingiza barua pepe';
            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v)) {
              return 'Barua pepe si sahihi';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _passCtrl,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Nywila * (angalau herufi 6)',
            prefixIcon: Icon(Icons.lock_outline),
          ),
          validator: (v) => v!.length < 6 ? 'Nywila fupi sana' : null,
        ),
      ],
    );
  }

  Widget _buildDealerStep() {
    return Column(
      children: [
        TextFormField(
          controller: _businessNameCtrl,
          decoration: const InputDecoration(
            labelText: 'Jina la Duka *',
            prefixIcon: Icon(Icons.store_outlined),
            hintText: 'e.g., Amani Motors',
          ),
          validator: (v) => v!.isEmpty ? 'Ingiza jina la duka' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _ownerNameCtrl,
          decoration: const InputDecoration(
            labelText: 'Jina la Mmiliki *',
            prefixIcon: Icon(Icons.person_outline),
          ),
          validator: (v) => v!.isEmpty ? 'Ingiza jina lako' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _phoneCtrl,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Namba ya Simu *',
            prefixIcon: Icon(Icons.phone_outlined),
            hintText: '0712 000 000',
          ),
          validator: (v) {
            if (v!.isEmpty) return 'Ingiza namba ya simu';
            if (v.replaceAll(RegExp(r'\D'), '').length < 10) {
              return 'Namba ya simu si sahihi';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: _selectedRegion,
          decoration: const InputDecoration(
            labelText: 'Mkoa *',
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
          items: AppConstants.tanzaniaRegions
              .map((r) => DropdownMenuItem(value: r, child: Text(r)))
              .toList(),
          onChanged: (v) => setState(() => _selectedRegion = v!),
          validator: (v) => v == null ? 'Chagua mkoa' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _locationCtrl,
          decoration: const InputDecoration(
            labelText: 'Eneo la Duka *',
            prefixIcon: Icon(Icons.map_outlined),
            hintText: 'e.g., Kariakoo, Dar es Salaam',
          ),
          validator: (v) => v!.isEmpty ? 'Ingiza eneo' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _tinCtrl,
          decoration: const InputDecoration(
            labelText: 'Namba ya TIN (si lazima)',
            prefixIcon: Icon(Icons.receipt_outlined),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.accent.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.accent.withOpacity(0.3)),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, size: 18, color: AppColors.warning),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Akaunti yako itakaguliwa na timu yetu kabla ya kuanza kutumika.',
                  style: TextStyle(fontSize: 12, color: AppColors.warning),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _onContinue() async {
    if (_currentStep == 0) {
      // Validate account fields only
      if (_emailCtrl.text.isEmpty || _passCtrl.text.length < 6) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Jaza taarifa zote'), backgroundColor: AppColors.error),
        );
        return;
      }
      setState(() => _currentStep = 1);
    } else {
      if (!_formKey.currentState!.validate()) return;
      await _register();
    }
  }

  Future<void> _register() async {
    setState(() => _loading = true);
    try {
      // Create auth account
      final authResponse = await _service.signUp(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );

      if (authResponse.user == null) throw Exception('Haikuweza kuunda akaunti');

      // Register dealer profile
      await _service.registerDealer({
        'business_name': _businessNameCtrl.text.trim(),
        'owner_name': _ownerNameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'location': _locationCtrl.text.trim(),
        'region': _selectedRegion,
        'tin_number': _tinCtrl.text.trim().isNotEmpty ? _tinCtrl.text.trim() : null,
      });

      if (mounted) {
        Navigator.pushAndRemoveUntil(context,
            MaterialPageRoute(builder: (_) => const DashboardScreen()),
            (_) => false);
      }
    } on AuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _businessNameCtrl.dispose();
    _ownerNameCtrl.dispose();
    _phoneCtrl.dispose();
    _locationCtrl.dispose();
    _tinCtrl.dispose();
    super.dispose();
  }
}
