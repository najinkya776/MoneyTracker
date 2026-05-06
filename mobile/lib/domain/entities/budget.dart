enum BudgetPeriod { monthly, weekly, custom }

class Budget {
  final String id;
  final String userId;
  final String categoryId;
  final String? accountId;
  final double amount;
  final BudgetPeriod period;
  final DateTime? startDate;
  final DateTime? endDate;
  final int alertAtPercent;
  final bool rollover;
  final DateTime createdAt;
  final double currentSpend;
  final double spendPercent;

  const Budget({
    required this.id,
    required this.userId,
    required this.categoryId,
    this.accountId,
    required this.amount,
    required this.period,
    this.startDate,
    this.endDate,
    this.alertAtPercent = 80,
    this.rollover = false,
    required this.createdAt,
    this.currentSpend = 0.0,
    this.spendPercent = 0.0,
  });
}
