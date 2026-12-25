enum RevenuePeriod {
  today('Today', 'yesterday'),
  week('Week', 'last week'),
  month('Month', 'last month'),
  allTime('All Time', '');

  const RevenuePeriod(this.label, this.comparedTo);

  final String label;
  final String comparedTo;
}

class RevenueSummary {
  final int completed;
  final int pending;
  final int refunds;

  /// Change against the period before, in percent.
  final double? change;

  const RevenueSummary({
    required this.completed,
    required this.pending,
    required this.refunds,
    this.change,
    int? total,
  }) : total = total ?? completed + pending + refunds;

  final int total;
}

enum TransactionStatus { received, pending, refunded }

class RevenueTransaction {
  final String name;
  final String detail;
  final int amount;
  final TransactionStatus status;

  const RevenueTransaction(this.name, this.detail, this.amount, this.status);
}

class ActivityEntry {
  final bool accepted;
  final String before;
  final String name;
  final String after;

  const ActivityEntry({
    required this.accepted,
    required this.before,
    required this.name,
    required this.after,
  });
}
