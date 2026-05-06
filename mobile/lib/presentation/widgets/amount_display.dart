import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';

class AmountDisplay extends StatelessWidget {
  final double amount;
  final bool isExpense;
  final double fontSize;
  final bool showSign;

  const AmountDisplay({
    super.key,
    required this.amount,
    this.isExpense = true,
    this.fontSize = 16,
    this.showSign = true,
  });

  @override
  Widget build(BuildContext context) {
    final formatted = NumberFormat.currency(
      symbol: AppConstants.currencySymbol,
      decimalDigits: 2,
    ).format(amount);

    return Text(
      showSign ? (isExpense ? '-$formatted' : '+$formatted') : formatted,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        color: isExpense ? AppColors.expense : AppColors.income,
      ),
    );
  }
}

class CurrencyText extends StatelessWidget {
  final double amount;
  final double fontSize;
  final Color? color;
  final FontWeight? fontWeight;

  const CurrencyText({
    super.key,
    required this.amount,
    this.fontSize = 16,
    this.color,
    this.fontWeight,
  });

  @override
  Widget build(BuildContext context) {
    final formatted = NumberFormat.currency(
      symbol: AppConstants.currencySymbol,
      decimalDigits: 2,
    ).format(amount);

    return Text(
      formatted,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight ?? FontWeight.w600,
        color: color ?? AppColors.textPrimary,
      ),
    );
  }
}
