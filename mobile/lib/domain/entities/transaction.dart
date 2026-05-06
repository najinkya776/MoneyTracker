enum TransactionType { debit, credit, transfer }
enum TransactionSource { manual, gmail, sms, receipt }

class Transaction {
  final String id;
  final String userId;
  final String accountId;
  final String? categoryId;
  final TransactionType type;
  final double amount;
  final String currency;
  final String description;
  final String? merchant;
  final TransactionSource source;
  final String? tags;
  final String? notes;
  final String? receiptUrl;
  final bool isRecurring;
  final DateTime transactionDate;
  final DateTime createdAt;
  final bool isDeleted;

  const Transaction({
    required this.id,
    required this.userId,
    required this.accountId,
    this.categoryId,
    required this.type,
    required this.amount,
    required this.currency,
    required this.description,
    this.merchant,
    required this.source,
    this.tags,
    this.notes,
    this.receiptUrl,
    this.isRecurring = false,
    required this.transactionDate,
    required this.createdAt,
    this.isDeleted = false,
  });

  Transaction copyWith({
    String? categoryId,
    double? amount,
    String? description,
    String? merchant,
    String? notes,
    DateTime? transactionDate,
  }) {
    return Transaction(
      id: id,
      userId: userId,
      accountId: accountId,
      categoryId: categoryId ?? this.categoryId,
      type: type,
      amount: amount ?? this.amount,
      currency: currency,
      description: description ?? this.description,
      merchant: merchant ?? this.merchant,
      source: source,
      notes: notes ?? this.notes,
      receiptUrl: receiptUrl,
      isRecurring: isRecurring,
      transactionDate: transactionDate ?? this.transactionDate,
      createdAt: createdAt,
      isDeleted: isDeleted,
    );
  }
}
