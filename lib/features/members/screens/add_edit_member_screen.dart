import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../membership_plans/providers/membership_plan_providers.dart';
import '../../membership_plans/models/membership_plan.dart';
import '../models/member.dart';
import '../providers/member_providers.dart';

class AddEditMemberScreen extends ConsumerStatefulWidget {
  final Member? existingMember;

  const AddEditMemberScreen({super.key, this.existingMember});

  @override
  ConsumerState<AddEditMemberScreen> createState() => _AddEditMemberScreenState();
}

class _AddEditMemberScreenState extends ConsumerState<AddEditMemberScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _memberIdController;
  late final TextEditingController _fullNameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _ageController;
  late final TextEditingController _addressController;

  String _gender = 'Male';
  String _memberType = 'Student';
  String? _selectedPlanId;
  DateTime _joiningDate = DateTime.now();
  DateTime _membershipStartDate = DateTime.now();

  bool _isSaving = false;
  String? _memberIdError;

  bool get _isEditMode => widget.existingMember != null;

  @override
  void initState() {
    super.initState();
    final member = widget.existingMember;
    _memberIdController = TextEditingController(text: member?.memberId ?? '');
    _fullNameController = TextEditingController(text: member?.fullName ?? '');
    _phoneController = TextEditingController(text: member?.phoneNumber ?? '');
    _ageController = TextEditingController(text: member?.age.toString() ?? '');
    _addressController = TextEditingController(text: member?.address ?? '');
    _gender = member?.gender ?? 'Male';
    _memberType = member?.memberType ?? 'Student';
    _selectedPlanId = member?.membershipPlanId;
    _joiningDate = member?.joiningDate ?? DateTime.now();
    _membershipStartDate = member?.membershipStartDate ?? DateTime.now();
  }

  @override
  void dispose() {
    _memberIdController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _ageController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({
    required DateTime initialDate,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) onPicked(picked);
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  DateTime? _calculateEndDate(List<MembershipPlan> allPlans) {
    if (_selectedPlanId == null) return null;
    final plan = allPlans.where((p) => p.id == _selectedPlanId).firstOrNull;
    if (plan == null) return null;
    return _membershipStartDate.add(Duration(days: plan.durationDays));
  }

  Future<void> _handleSave(List<MembershipPlan> allPlans) async {
    setState(() => _memberIdError = null);

    if (!_formKey.currentState!.validate()) return;

    if (_selectedPlanId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a membership plan'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final memberId = _memberIdController.text.trim();
    final service = ref.read(memberServiceProvider);

    setState(() => _isSaving = true);

    try {
      // Duplicate check only on Add mode, only on Save tap.
      if (!_isEditMode) {
        final exists = await service.memberIdExists(memberId);
        if (exists) {
          setState(() {
            _isSaving = false;
            _memberIdError = 'This Member ID already exists';
          });
          _formKey.currentState!.validate();
          return;
        }
      }

      final plan = allPlans.firstWhere((p) => p.id == _selectedPlanId);
      final endDate = _membershipStartDate.add(Duration(days: plan.durationDays));
      final now = DateTime.now();

      final member = Member(
        memberId: memberId,
        fullName: _fullNameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        gender: _gender,
        age: int.parse(_ageController.text.trim()),
        address: _addressController.text.trim(),
        memberType: _memberType,
        membershipPlanId: plan.id,
        membershipPlanName: plan.planName,
        joiningDate: _joiningDate,
        membershipStartDate: _membershipStartDate,
        membershipEndDate: endDate,
        createdAt: widget.existingMember?.createdAt ?? now,
        updatedAt: now,
      );

      if (_isEditMode) {
        await service.updateMember(member);
      } else {
        await service.addMember(member);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditMode ? 'Member updated successfully' : 'Member added successfully'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save member: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plansAsync = ref.watch(membershipPlansProvider);

    return Scaffold(
      appBar: AppBar(title: Text(_isEditMode ? 'Edit Member' : 'Add Member')),
      body: plansAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error loading plans: $error')),
        data: (allPlans) {
          // Only Active plans matching the selected Member Type are selectable.
          final eligiblePlans = allPlans
              .where((p) => p.isActive && p.memberType == _memberType)
              .toList();

          // If current selection is no longer valid for this member type, clear it.
          if (_selectedPlanId != null &&
              !eligiblePlans.any((p) => p.id == _selectedPlanId)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => _selectedPlanId = null);
            });
          }

          final calculatedEndDate = _calculateEndDate(allPlans);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _memberIdController,
                    enabled: !_isEditMode,
                    decoration: InputDecoration(
                      labelText: 'Member ID',
                      prefixIcon: const Icon(Icons.badge_outlined),
                      errorText: _memberIdError,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a member ID';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _fullNameController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter full name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      prefixIcon: Icon(Icons.phone_outlined),
                      counterText: '',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter phone number';
                      }
                      if (!RegExp(r'^\d{10}$').hasMatch(value.trim())) {
                        return 'Enter a valid 10-digit number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _gender,
                    decoration: const InputDecoration(
                      labelText: 'Gender',
                      prefixIcon: Icon(Icons.wc_outlined),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Male', child: Text('Male')),
                      DropdownMenuItem(value: 'Female', child: Text('Female')),
                      DropdownMenuItem(value: 'Other', child: Text('Other')),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _gender = value);
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _ageController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Age',
                      prefixIcon: Icon(Icons.cake_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter age';
                      }
                      final parsed = int.tryParse(value.trim());
                      if (parsed == null || parsed <= 0 || parsed > 120) {
                        return 'Please enter a valid age';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _addressController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Address',
                      prefixIcon: Icon(Icons.home_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _memberType,
                    decoration: const InputDecoration(
                      labelText: 'Member Type',
                      prefixIcon: Icon(Icons.school_outlined),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Student', child: Text('Student')),
                      DropdownMenuItem(
                        value: 'Working Professional',
                        child: Text('Working Professional'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _memberType = value;
                          _selectedPlanId = null;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedPlanId,
                    decoration: const InputDecoration(
                      labelText: 'Membership Plan',
                      prefixIcon: Icon(Icons.card_membership_outlined),
                    ),
                    items: eligiblePlans.map((plan) {
                      return DropdownMenuItem(
                        value: plan.id,
                        child: Text('${plan.planName} (${plan.durationDays} days • ₹${plan.price.toStringAsFixed(0)})'),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() => _selectedPlanId = value);
                    },
                    validator: (value) {
                      if (value == null) return 'Please select a plan';
                      return null;
                    },
                    hint: eligiblePlans.isEmpty
                        ? const Text('No active plans for this member type')
                        : const Text('Select a plan'),
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () => _pickDate(
                      initialDate: _joiningDate,
                      onPicked: (date) => setState(() => _joiningDate = date),
                    ),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Joining Date',
                        prefixIcon: Icon(Icons.calendar_today_outlined),
                      ),
                      child: Text(_formatDate(_joiningDate)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () => _pickDate(
                      initialDate: _membershipStartDate,
                      onPicked: (date) => setState(() => _membershipStartDate = date),
                    ),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Membership Start Date',
                        prefixIcon: Icon(Icons.event_available_outlined),
                      ),
                      child: Text(_formatDate(_membershipStartDate)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Membership End Date (auto-calculated)',
                      prefixIcon: Icon(Icons.event_busy_outlined),
                    ),
                    child: Text(
                      calculatedEndDate != null ? _formatDate(calculatedEndDate) : '—',
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _isSaving ? null : () => _handleSave(allPlans),
                    child: _isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Save'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}