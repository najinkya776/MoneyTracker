enum AccountType { bank, creditCard, cash, wallet }

class Account {
  final String id;
  final String userId;
  final String name;
  final AccountType type;
  final String? institution;
  final String currency;
  final double currentBalance;
  final String color;
  final String icon;
  final bool isActive;
  final DateTime createdAt;

  const Account({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    this.institution,
    required this.currency,
    required this.currentBalance,
    this.color = '#6C63FF',
    this.icon = 'account_balance',
    this.isActive = true,
    required this.createdAt,
  });
}
