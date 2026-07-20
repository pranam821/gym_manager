import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/membership_plan.dart';
import '../providers/membership_plan_providers.dart';

class AddEditPlanScreen extends ConsumerStatefulWidget {
  final MembershipPlan? existingPlan;

  const AddEditPlanScreen({super.key, this.existingPlan});

  @override
  ConsumerState<AddEditPlanScreen> createState() => _AddEditPlanScreenState();
}

class _AddEditPlanScreenState extends ConsumerState<AddEditPlanScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _planNameController;
  late final TextEditingController _durationController;
  late final TextEditingController _priceController;

  String _memberType = 'Student';
  bool _isActive = true;
  bool _isSaving = false;

  bool get _isEditMode => widget.existingPlan != null;

  @override
  void initState() {
    super.initState();
    final plan = widget.existingPlan;
    _planNameController = TextEditingController(text: plan?.planName ?? '');
    _durationController =
        TextEditingController(text: plan?.durationDays.toString() ?? '');
    _priceController =
        TextEditingController(text: plan?.price.toStringAsFixed(0) ?? '');
    _memberType = plan?.memberType ?? 'Student';
    _isActive = plan?.isActive ?? true;
  }

  @override
  void dispose() {
    _planNameController.dispose();
    _durationController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final service = ref.read(membershipPlanServiceProvider);

    try {
      if (_isEditMode) {
        await service.updatePlan(
          planId: widget.existingPlan!.id,
          planName: _planNameController.text.trim(),
          durationDays: int.parse(_durationController.text.trim()),
          price: double.parse(_priceController.text.trim()),
          memberType: _memberType,
          isActive: _isActive,
        );
      } else {
        await service.addPlan(
          planName: _planNameController.text.trim(),
          durationDays: int.parse(_durationController.text.trim()),
          price: double.parse(_priceController.text.trim()),
          memberType: _memberType,
          isActive: _isActive,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditMode
              ? 'Plan updated successfully'
              : 'Plan added successfully'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save plan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Plan' : 'Add Plan'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _planNameController,
                  decoration: const InputDecoration(
                    labelText: 'Plan Name',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a plan name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _durationController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Duration (Days)',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter duration in days';
                    }
                    final parsed = int.tryParse(value.trim());
                    if (parsed == null || parsed <= 0) {
                      return 'Please enter a valid positive number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _priceController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Price (₹)',
                    prefixIcon: Icon(Icons.currency_rupee),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a price';
                    }
                    final parsed = double.tryParse(value.trim());
                    if (parsed == null || parsed <= 0) {
                      return 'Please enter a valid positive price';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _memberType,
                  decoration: const InputDecoration(
                    labelText: 'Member Type',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Student',
                      child: Text('Student'),
                    ),
                    DropdownMenuItem(
                      value: 'Working Professional',
                      child: Text('Working Professional'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _memberType = value);
                    }
                  },
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  subtitle: const Text(
                    'Inactive plans are hidden from new members and renewals',
                  ),
                  value: _isActive,
                  onChanged: (value) => setState(() => _isActive = value),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _isSaving ? null : _handleSave,
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}