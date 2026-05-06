class AppConstants {
  AppConstants._();

  static const appName = 'MoneyTracker';
  static const backendBaseUrl = 'http://10.0.2.2:8000/api/v1'; // Android emulator localhost
  static const connectTimeout = Duration(seconds: 15);
  static const receiveTimeout = Duration(seconds: 30);

  static const pinLength = 6;
  static const sessionTimeoutMinutes = 5;

  static const defaultCurrency = 'INR';
  static const currencySymbol = '₹';

  static const maxReceiptSizeMb = 10;

  static const List<String> defaultCategories = [
    'Food & Dining',
    'Groceries',
    'Transport',
    'Fuel',
    'Shopping',
    'Entertainment',
    'Health & Medical',
    'Utilities',
    'Rent & Housing',
    'Education',
    'Travel',
    'Insurance',
    'Subscriptions',
    'Personal Care',
    'Gifts & Donations',
    'Investments',
    'Salary',
    'Freelance',
    'Business',
    'Other Income',
    'Other Expense',
  ];
}
