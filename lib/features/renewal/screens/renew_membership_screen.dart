import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../members/models/member.dart';
import '../../membership_plans/models/membership_plan.dart';
import '../../membership_plans/providers/membership_plan_providers.dart';
import '../providers/renewal_providers.dart';

class RenewMembershipScreen extends ConsumerStatefulWidget {
  final Member member;

  const RenewMembershipScreen({super.key, required this.member});

  @override
  ConsumerState<RenewMembershipScreen> createState() =>
      _RenewMembershipScreenState();
}

class _RenewMembershipScreenState extends ConsumerState<RenewMembershipScreen> {
  String? _selectedPlanId;
  DateTime _renewalDate = DateTime.now();
  String _paymentMode = 'Cash';
  bool _isSaving = false;

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Future<void> _pickRenewalDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _renewalDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _renewalDate = picked);
    }
  }

  DateTime? _calculateNewStartDate() {
    final service = ref.read(renewalServiceProvider);
    return service.calculateNewStartDate(
      currentEndDate: widget.member.membershipEndDate,
      renewalDate: _renewalDate,
    );
  }

  Future<void> _handleConfirm(List<MembershipPlan> allPlans) async {
    if (_selectedPlanId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a plan'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final plan = allPlans.firstWhere((p) => p.id == _selectedPlanId);
    final service = ref.read(renewalServiceProvider);

    setState(() => _isSaving = true);

    try {
      await service.renewMembership(
        memberId: widget.member.memberId,
        memberName: widget.member.fullName,
        planId: plan.id,
        planName: plan.planName,
        planDurationDays: plan.durationDays,
        amount: plan.price,
        paymentMode: _paymentMode,
        renewalDate: _renewalDate,
        previousEndDate: widget.member.membershipEndDate,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Membership renewed successfully'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to renew membership: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plansAsync = ref.watch(membershipPlansProvider);
    final isCurrentlyActive = widget.member.isActive;

    return Scaffold(
      appBar: AppBar(title: const Text('Renew Membership')),
      body: plansAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error loading plans: $error')),
        data: (allPlans) {
          final eligiblePlans = allPlans
              .where((p) =>
                  p.isActive && p.memberType == widget.member.memberType)
              .toList();

          final selectedPlan = eligiblePlans
              .where((p) => p.id == _selectedPlanId)
              .cast<MembershipPlan?>()
              .firstWhere((p) => p != null, orElse: () => null);

          final newStartDate = _calculateNewStartDate();
          final newEndDate = (selectedPlan != null && newStartDate != null)
              ? newStartDate.add(Duration(days: selectedPlan.durationDays))
              : null;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.member.fullName,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        Text('Current Plan: ${widget.member.membershipPlanName}'),
                        Text('Current End Date: ${_formatDate(widget.member.membershipEndDate)}'),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: isCurrentlyActive
                                ? Colors.green.shade50
                                : Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isCurrentlyActive
                                  ? Colors.green
                                  : Colors.red,
                            ),
                          ),
                          child: Text(
                            widget.member.status,
                            style: TextStyle(
                              color: isCurrentlyActive
                                  ? Colors.green.shade800
                                  : Colors.red.shade800,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  initialValue: _selectedPlanId,
                  decoration: const InputDecoration(
                    labelText: 'Select Plan',
                    prefixIcon: Icon(Icons.card_membership_outlined),
                  ),
                  items: eligiblePlans.map((plan) {
                    return DropdownMenuItem(
                      value: plan.id,
                      child: Text(
                          '${plan.planName} (${plan.durationDays} days • ₹${plan.price.toStringAsFixed(0)})'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => _selectedPlanId = value);
                  },
                  hint: eligiblePlans.isEmpty
                      ? const Text('No active plans for this member type')
                      : const Text('Select a plan'),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: _pickRenewalDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Renewal Date',
                      prefixIcon: Icon(Icons.calendar_today_outlined),
                    ),
                    child: Text(_formatDate(_renewalDate)),
                  ),
                ),
                const SizedBox(height: 16),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'New Membership End Date (auto-calculated)',
                    prefixIcon: Icon(Icons.event_available_outlined),
                  ),
                  child: Text(
                    newEndDate != null ? _formatDate(newEndDate) : '—',
                  ),
                ),
                const SizedBox(height: 16),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Payment Amount (₹)',
                    prefixIcon: Icon(Icons.currency_rupee),
                  ),
                  child: Text(
                    selectedPlan != null
                        ? '₹${selectedPlan.price.toStringAsFixed(0)}'
                        : '—',
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _paymentMode,
                  decoration: const InputDecoration(
                    labelText: 'Payment Mode',
                    prefixIcon: Icon(Icons.payment_outlined),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                    DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                    DropdownMenuItem(value: 'Card', child: Text('Card')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _paymentMode = value);
                  },
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _isSaving ? null : () => _handleConfirm(allPlans),
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Confirm Renewal'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}