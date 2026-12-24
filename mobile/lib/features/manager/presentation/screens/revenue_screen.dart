import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/helpers.dart';
import '../../../../models/revenue.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/app_sheet.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/segmented_tabs.dart';
import '../../../../widgets/status_badge.dart';
import '../../../../widgets/surface_card.dart';

class RevenueScreen extends StatefulWidget {
  const RevenueScreen({super.key});

  @override
  State<RevenueScreen> createState() => _RevenueScreenState();
}

class _RevenueScreenState extends State<RevenueScreen> {
  RevenuePeriod _period = RevenuePeriod.month;

  /// Copies the report as CSV.
  void _export(RevenueSummary summary, List<RevenueTransaction> transactions) {
    String cell(Object value) => '"${'$value'.replaceAll('"', '""')}"';
    final rows = [
      ['Period', _period.label],
      ['Total', summary.total],
      ['Completed', summary.completed],
      ['Pending', summary.pending],
      ['Refunds', summary.refunds],
      ['Transaction', 'Detail', 'Amount', 'Status'],
      for (final t in transactions) [t.name, t.detail, t.amount, t.status.name],
    ];
    copyText(
      context,
      rows.map((row) => row.map(cell).join(',')).join('\n'),
      'Report copied as CSV',
    );
  }

  Future<void> _requestPayout(String studioId, int amount) async {
    final confirmed = await confirmSheet(
      context,
      title: 'Request Payout?',
      message: '${Format.taka(amount)} will be sent to your payout account.',
      confirmLabel: 'Request',
    );
    if (!confirmed || !mounted) return;
    await runAction(
      context,
      () => DatabaseService.instance.requestPayout(studioId),
      done: 'Payout requested',
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: DatabaseService.instance,
    builder: (context, _) {
      final user = AuthService.instance.currentUser;
      if (user == null) return const SizedBox.shrink();
      final db = DatabaseService.instance;
      final studioId = db.studioForOwner(user).id;
      final summary = db.revenue(studioId, _period);
      final transactions = db.transactions(studioId);
      final available = db.payoutAvailable(studioId);

      return AppPage(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        header: ScreenHeader(
          'Revenue Analytics',
          fontSize: 20,
          trailing: CircleIconButton(
            tooltip: 'Copy report',
            size: 32,
            icon: const AppIcon('download', size: 16),
            onPressed: () => _export(summary, transactions),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedTabs(
              height: 36,
              fontSize: 11,
              labels: [for (final p in RevenuePeriod.values) p.label],
              selected: _period.index,
              onChanged: (i) =>
                  setState(() => _period = RevenuePeriod.values[i]),
            ),
            const SizedBox(height: 12),
            _TotalCard(summary: summary, period: _period),
            const SizedBox(height: 16),
            Text('Weekly Trend', style: AppTypography.sora(14)),
            const SizedBox(height: 10),
            _TrendChart(values: db.weeklyTrend(studioId)),
            const SizedBox(height: 16),
            Text('Recent Transactions', style: AppTypography.sora(14)),
            const SizedBox(height: 12),
            if (transactions.isEmpty)
              Text(
                'No transactions yet.',
                style: AppTypography.geist(
                  12,
                  color: AppColors.textSecondaryDark,
                ),
              )
            else
              Column(
                spacing: 10,
                children: [for (final t in transactions) _TransactionRow(t)],
              ),
            const SizedBox(height: 32),
            AppButton(
              'Request Payout',
              height: 42,
              onPressed: available == 0
                  ? null
                  : () => _requestPayout(studioId, available),
            ),
          ],
        ),
      );
    },
  );
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.summary, required this.period});

  final RevenueSummary summary;
  final RevenuePeriod period;

  @override
  Widget build(BuildContext context) {
    final change = summary.change;
    return SurfaceCard(
      border: AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total Revenue',
                  style: AppTypography.sora(
                    15,
                    color: AppColors.textSecondaryDark,
                  ),
                ),
              ),
              if (change != null)
                Text(
                  '${change < 0 ? '' : '+'}$change% vs ${period.comparedTo}',
                  style: AppTypography.geist(
                    12,
                    weight: FontWeight.w600,
                    color: change < 0 ? AppColors.danger : AppColors.success,
                  ),
                ),
            ],
          ),
          Text(
            Format.taka(summary.total),
            style: AppTypography.sora(36, weight: FontWeight.w800),
          ),
          const CardLine(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _part('Completed', summary.completed, Colors.white),
              _part('Pending', summary.pending, AppColors.warning),
              _part('Refunds', summary.refunds, Colors.white),
            ],
          ),
        ],
      ),
    );
  }

  Widget _part(String label, int amount, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 4,
    children: [
      Text(
        label,
        style: AppTypography.geist(11, color: AppColors.textSecondaryDark),
      ),
      Text(Format.taka(amount), style: AppTypography.sora(14, color: color)),
    ],
  );
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.values});

  final List<double> values;

  @override
  Widget build(BuildContext context) {
    final best = values.indexOf(values.reduce((a, b) => a > b ? a : b));
    return SurfaceCard(
      border: null,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: SizedBox(
        height: 84,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final (i, value) in values.indexed)
              Semantics(
                label:
                    '${weekdayShort[i]}: ${(value * 100).round()}% of the best '
                    'day',
                excludeSemantics: true,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: 4,
                  children: [
                    Container(
                      width: 14,
                      height: (value * 60).roundToDouble(),
                      decoration: BoxDecoration(
                        color: i == best
                            ? AppColors.secondary
                            : AppColors.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Text(
                      weekdayShort[i],
                      style: AppTypography.geist(
                        10,
                        color: AppColors.textSecondaryDark,
                      ),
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

class _TransactionRow extends StatelessWidget {
  const _TransactionRow(this.transaction);

  final RevenueTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (transaction.status) {
      TransactionStatus.received => ('RECEIVED', AppColors.success),
      TransactionStatus.pending => ('PENDING', AppColors.warning),
      TransactionStatus.refunded => ('REFUNDED', AppColors.danger),
    };
    return SurfaceCard(
      radius: AppRadius.sm,
      border: null,
      padding: const EdgeInsets.all(12),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(transaction.name, style: AppTypography.sora(13)),
                Text(
                  transaction.detail,
                  style: AppTypography.geist(
                    11,
                    color: AppColors.textSecondaryDark,
                  ),
                ),
              ],
            ),
          ),
          Text(Format.taka(transaction.amount), style: AppTypography.sora(13)),
          StatusBadge(
            label,
            color: color,
            fontSize: 9,
            weight: FontWeight.w700,
            padding: StatusBadge.tight,
          ),
        ],
      ),
    );
  }
}
