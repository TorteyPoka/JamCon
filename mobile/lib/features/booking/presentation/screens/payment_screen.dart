import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/router/navigation.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/app_clock.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/helpers.dart';
import '../../../../models/booking.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/database_service.dart';
import '../../../../services/payment_service.dart';
import '../../../../services/preferences_service.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/app_text_field.dart';
import '../../../../widgets/app_toggle.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/surface_card.dart';

import 'package:flutter/services.dart';

import '../../../../models/booking_quote.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key, required this.quote});

  final BookingQuote quote;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  static const _card = 'Card';
  static const _netBanking = 'Net Banking';

  final _number = TextEditingController();
  final _expiry = TextEditingController();
  final _cvc = TextEditingController();
  String _method = PreferencesService.instance.paymentMethod;
  bool _paying = false;

  @override
  void dispose() {
    _number.dispose();
    _expiry.dispose();
    _cvc.dispose();
    super.dispose();
  }

  void _select(String method) {
    if (_method != method) setState(() => _method = method);
  }

  String? get _cardProblem {
    if (_method != _card) return null;
    if (_number.text.replaceAll(' ', '').length != 16) {
      return 'Enter the 16-digit card number.';
    }
    final parts = _expiry.text.split('/');
    final month = int.tryParse(parts.first) ?? 0;
    if (_expiry.text.length != 5 || month < 1 || month > 12) {
      return 'Enter the expiry date as MM/YY.';
    }
    final firstInvalidDay = DateTime(2000 + int.parse(parts.last), month + 1);
    if (!AppClock.now().isBefore(firstInvalidDay)) {
      return 'This card has expired.';
    }
    if (_cvc.text.length < 3) return 'Enter the CVV / CVC.';
    return null;
  }

  Future<void> _pay() async {
    final problem = _cardProblem;
    if (problem != null) return showMessage(context, problem);

    final BookingQuote(:studio, :day, :shift, :advance, :total) = widget.quote;
    final db = DatabaseService.instance;
    if (!db.isShiftOpen(studio, day, shift)) {
      return showMessage(context, 'This shift was just taken. Pick another.');
    }

    setState(() => _paying = true);
    try {
      final trxId = await PaymentService.instance.pay(
        method: _method,
        amount: advance,
      );
      final artist = AuthService.instance.currentUser;
      if (artist == null || !mounted) return;
      final booking = db.createBooking(
        artist: artist,
        studio: studio,
        date: formatDate(day),
        shift: shift.key,
        method: _method,
        trxId: trxId,
        total: total,
        status: BookingStatus.confirmed,
      );
      context.go(AppPaths.confirmed(booking.id));
    } catch (e) {
      debugPrint('Payment failed: $e');
      if (mounted) showMessage(context, 'The payment failed. Try again.');
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final BookingQuote(:studio, :day, :shift, :advance) = widget.quote;
    return PopScope(
      canPop: !_paying,
      child: AppPage(
        header: ScreenHeader(
          'Select Payment Method',
          onBack: () {
            if (_paying) return;
            context.popOr(AppPaths.summary(studio.id, day, shift));
          },
        ),
        bottomBar: BottomActionBar(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: AppButton(
              'Pay Now (${Format.taka(advance)})',
              loading: _paying,
              onPressed: _pay,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 20,
          children: [
            _AmountCard(amount: advance),
            _Group(
              title: 'Online Payment Options',
              children: [
                _MethodRow(
                  label: 'bKash',
                  logo: 'assets/images/bkash.png',
                  selected: _method == 'bKash',
                  onTap: () => _select('bKash'),
                ),
                _MethodRow(
                  label: 'Rocket',
                  logo: 'assets/images/rocket.jpg',
                  selected: _method == 'Rocket',
                  onTap: () => _select('Rocket'),
                ),
              ],
            ),
            _Group(
              title: 'Credit or Debit Card',
              children: [
                _CardForm(
                  number: _number,
                  expiry: _expiry,
                  cvc: _cvc,
                  selected: _method == _card,
                  onEdit: () => _select(_card),
                ),
              ],
            ),
            SurfaceCard(
              radius: AppRadius.sm,
              padding: const EdgeInsets.all(14),
              border: _method == _netBanking
                  ? AppColors.primary
                  : AppColors.border,
              onTap: () => _select(_netBanking),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _netBanking,
                      style: AppTypography.geist(
                        14,
                        weight: _method == _netBanking
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (_method == _netBanking)
                    const SelectionDot(selected: true, size: 18)
                  else
                    const AppIcon(
                      'arrow_right',
                      size: 16,
                      color: AppColors.textSecondaryDark,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmountCard extends StatelessWidget {
  const _AmountCard({required this.amount});

  final int amount;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                'ADVANCE PAYABLE NOW',
                style: AppTypography.geist(
                  12,
                  color: AppColors.textSecondaryDark,
                ),
              ),
              Text(
                Format.taka(amount, decimals: true),
                style: AppTypography.sora(
                  22,
                  weight: FontWeight.w800,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.primaryTint,
            borderRadius: BorderRadius.circular(AppRadius.xs),
          ),
          child: Row(
            spacing: 6,
            children: [
              const AppIcon('user_lock', size: 14, color: AppColors.primary),
              Text(
                '100% SECURE',
                style: AppTypography.geist(
                  11,
                  weight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      Text(title, style: AppTypography.sora(14)),
      ...children,
    ],
  );
}

class _MethodRow extends StatelessWidget {
  const _MethodRow({
    required this.label,
    required this.logo,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String logo;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: SurfaceCard(
      radius: AppRadius.sm,
      padding: const EdgeInsets.all(14),
      border: selected ? AppColors.primary : AppColors.border,
      onTap: onTap,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.xs),
            child: Image.asset(logo, width: 32, height: 32, fit: BoxFit.cover),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: AppTypography.geist(
                14,
                weight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          SelectionDot(selected: selected, size: 18),
        ],
      ),
    ),
  );
}

class _CardForm extends StatelessWidget {
  const _CardForm({
    required this.number,
    required this.expiry,
    required this.cvc,
    required this.selected,
    required this.onEdit,
  });

  final TextEditingController number;
  final TextEditingController expiry;
  final TextEditingController cvc;
  final bool selected;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    border: selected ? AppColors.primary : AppColors.border,
    child: Column(
      spacing: 14,
      children: [
        AppTextField(
          label: 'CARD NUMBER',
          compact: true,
          controller: number,
          hint: '4532  8471  9022  3412',
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.creditCardNumber],
          textInputAction: TextInputAction.next,
          onTap: onEdit,
          inputFormatters: const [
            _GroupedDigits(groups: [4, 4, 4, 4], separator: '  '),
          ],
        ),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: AppTextField(
                label: 'EXPIRY DATE',
                compact: true,
                controller: expiry,
                hint: '12/29',
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.creditCardExpirationDate],
                textInputAction: TextInputAction.next,
                onTap: onEdit,
                inputFormatters: const [
                  _GroupedDigits(groups: [2, 2], separator: '/'),
                ],
              ),
            ),
            Expanded(
              child: AppTextField(
                label: 'CVV / CVC',
                compact: true,
                controller: cvc,
                hint: '***',
                obscure: true,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.creditCardSecurityCode],
                onTap: onEdit,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Keeps digits only and puts [separator] between the [groups].
class _GroupedDigits extends TextInputFormatter {
  const _GroupedDigits({required this.groups, required this.separator});

  final List<int> groups;
  final String separator;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final parts = <String>[];
    var start = 0;
    for (final size in groups) {
      if (start >= digits.length) break;
      final end = (start + size).clamp(0, digits.length);
      parts.add(digits.substring(start, end));
      start = end;
    }
    final text = parts.join(separator);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
