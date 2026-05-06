import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../widgets/amount_display.dart';

class SpendingChart extends StatelessWidget {
  final double expense;
  final double income;
  const SpendingChart({super.key, required this.expense, required this.income});

  @override
  Widget build(BuildContext context) {
    if (income == 0 && expense == 0) {
      return const _EmptyChart();
    }

    final total = income + expense;
    final expensePercent = (expense / total * 100).toStringAsFixed(1);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('This Month', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 20),
            SizedBox(
              height: 160,
              child: Row(
                children: [
                  Expanded(
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 4,
                        centerSpaceRadius: 50,
                        sections: [
                          PieChartSectionData(
                            value: expense,
                            color: AppColors.expense,
                            radius: 30,
                            title: '',
                          ),
                          PieChartSectionData(
                            value: income,
                            color: AppColors.income,
                            radius: 30,
                            title: '',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _LegendItem(color: AppColors.expense, label: 'Expense', amount: expense),
                      const SizedBox(height: 20),
                      _LegendItem(color: AppColors.income, label: 'Income', amount: income),
                      const SizedBox(height: 20),
                      Text(
                        'Spent $expensePercent%',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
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

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final double amount;
  const _LegendItem({required this.color, required this.label, required this.amount});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            CurrencyText(amount: amount, fontSize: 14, color: color, fontWeight: FontWeight.w700),
          ],
        ),
      ],
    );
  }
}

class _EmptyChart extends StatelessWidget {
  const _EmptyChart();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: const [
            Icon(Icons.pie_chart_outline_rounded, size: 48, color: AppColors.textHint),
            SizedBox(height: 16),
            Text('No transactions this month', style: TextStyle(color: AppColors.textSecondary)),
            SizedBox(height: 8),
            Text('Add transactions to see your spending breakdown',
                style: TextStyle(color: AppColors.textHint, fontSize: 12),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
