import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/helpers.dart';
import '../../models/studio.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../services/payment_service.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/gradient_button.dart';

class PaymentArgs {
  final Studio studio;
  final String date;
  final String shift;
  const PaymentArgs(this.studio, this.date, this.shift);
}

class PaymentScreen extends StatefulWidget {
  final PaymentArgs args;
  const PaymentScreen({super.key, required this.args});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String _method = AppConstants.paymentMethods.first;
  final _trx = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _trx.dispose();
    super.dispose();
  }

  Future<void> _submit(int advance) async {
    final a = widget.args;
    setState(() => _loading = true);
    // TODO(bKash Merchant): replace with real payment verification
    final ok = await PaymentService.instance.verifyTransaction(
      _trx.text,
      advance,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (!ok) return showSnack(context, 'Enter a valid TrxID');

    // TODO(MongoDB): save booking in the database
    DatabaseService.instance.createBooking(
      artist: AuthService.instance.currentUser!,
      studio: a.studio,
      date: a.date,
      shift: a.shift,
      method: _method,
      trxId: _trx.text.trim(),
    );
    Navigator.popUntil(context, (r) => r.isFirst);
    showSnack(context, 'Booking sent! Waiting for studio to verify payment.');
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.args;
    final total = a.studio.ratePerShift;
    final advance = (total * AppConstants.advancePercent).round();

    return Scaffold(
      appBar: AppBar(title: const Text('Confirm & Pay')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.studio.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${a.date}  •  ${a.shift}',
                  style: const TextStyle(color: Colors.white70),
                ),
                const Divider(height: 28),
                _row('Total', '৳$total'),
                _row('Pay now (30%)', '৳$advance', color: AppColors.cyan),
                _row(
                  'Pay at studio after session (70%)',
                  '৳${total - advance}',
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final m in AppConstants.paymentMethods)
                ChoiceChip(
                  label: Text(m),
                  selected: _method == m,
                  onSelected: (_) => setState(() => _method = m),
                ),
            ],
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Send ৳$advance via $_method (Send Money) to:'),
                Row(
                  children: [
                    const Text(
                      AppConstants.paymentNumber,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.cyan,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy),
                      onPressed: () {
                        Clipboard.setData(
                          const ClipboardData(text: AppConstants.paymentNumber),
                        );
                        showSnack(context, 'Number copied');
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          TextField(
            controller: _trx,
            decoration: const InputDecoration(
              hintText: 'Enter Transaction ID (TrxID)',
              prefixIcon: Icon(Icons.receipt_long),
            ),
          ),
          const SizedBox(height: 20),
          GradientButton(
            text: 'Submit Booking',
            loading: _loading,
            onTap: () => _submit(advance),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {Color? color}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: Text(label)),
        Text(
          value,
          style: TextStyle(fontWeight: FontWeight.bold, color: color),
        ),
      ],
    ),
  );
}
