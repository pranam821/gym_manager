import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/payment.dart';
import '../providers/payment_providers.dart';

class PaymentDetailScreen extends ConsumerStatefulWidget {
  final Payment payment;

  const PaymentDetailScreen({super.key, required this.payment});

  @override
  ConsumerState<PaymentDetailScreen> createState() =>
      _PaymentDetailScreenState();
}

class _PaymentDetailScreenState extends ConsumerState<PaymentDetailScreen> {
  late String _currentMode;

  @override
  void initState() {
    super.initState();
    _currentMode = widget.payment.paymentMode;
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Future<void> _editPaymentMode() async {
    String selectedMode = _currentMode;

    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Payment Mode'),
              content: DropdownButtonFormField<String>(
                initialValue: selectedMode,
                decoration: const InputDecoration(
                  labelText: 'Payment Mode',
                ),
                items: const [
                  DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                  DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                  DropdownMenuItem(value: 'Card', child: Text('Card')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => selectedMode = value);
                  }
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(selectedMode),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null && result != _currentMode) {
      try {
        await ref
            .read(paymentServiceProvider)
            .updatePaymentMode(widget.payment.id, result);
        if (!mounted) return;
        setState(() => _currentMode = result);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Payment mode updated'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final payment = widget.payment;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment Detail'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Payment Mode',
            onPressed: _editPaymentMode,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  const Icon(Icons.receipt_long, size: 56),
                  const SizedBox(height: 8),
                  Text(
                    payment.receiptNumber,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _InfoRow(label: 'Member Name', value: payment.memberName),
            _InfoRow(label: 'Member ID', value: payment.memberId),
            _InfoRow(label: 'Membership Plan', value: payment.membershipPlanName),
            _InfoRow(label: 'Amount', value: '₹${payment.amount.toStringAsFixed(0)}'),
            _InfoRow(label: 'Date', value: _formatDate(payment.date)),
            _InfoRow(label: 'Payment Mode', value: _currentMode),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 15)),
          ),
        ],
      ),
    );
  }
}