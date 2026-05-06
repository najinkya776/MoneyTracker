import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/amount_display.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  DateTime _selectedMonth = DateTime.now();

  DateTime get _from => DateTime(_selectedMonth.year, _selectedMonth.month, 1);
  DateTime get _to => DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0, 23, 59, 59);

  @override
  Widget build(BuildContext context) {
    final summary = ref.watch(monthlySummaryProvider);
    final range = DateRange(from: _from, to: _to);
    final spendByCategory = ref.watch(spendByCategoryProvider(range));

    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Month selector
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => setState(() => _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1)),
                  ),
                  Text(
                    DateFormat('MMMM yyyy').format(_selectedMonth),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: _selectedMonth.month == DateTime.now().month && _selectedMonth.year == DateTime.now().year
                        ? null
                        : () => setState(() => _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Summary cards
          summary.when(
            data: (s) => Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _SummaryCard(label: 'Income', amount: s['income'] ?? 0, color: AppColors.income)),
                    const SizedBox(width: 12),
                    Expanded(child: _SummaryCard(label: 'Expense', amount: s['expense'] ?? 0, color: AppColors.expense)),
                    const SizedBox(width: 12),
                    Expanded(child: _SummaryCard(label: 'Savings', amount: s['savings'] ?? 0, color: AppColors.savings)),
                  ],
                ),
                const SizedBox(height: 16),
                // Savings rate
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Savings Rate', style: TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                          value: (s['income'] ?? 0) == 0 ? 0 : ((s['savings'] ?? 0) / (s['income'] ?? 1)).clamp(0.0, 1.0),
                          backgroundColor: AppColors.divider,
                          color: AppColors.savings,
                          minHeight: 10,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          (s['income'] ?? 0) == 0 ? '0%' : '${(((s['savings'] ?? 0) / (s['income'] ?? 1)) * 100).toStringAsFixed(1)}% saved',
                          style: const TextStyle(color: AppColors.savings, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            loading: () => const CircularProgressIndicator(),
            error: (_, __) => const SizedBox(),
          ),

          const SizedBox(height: 16),

          // Spend by category
          spendByCategory.when(
            data: (cats) => cats.isEmpty
                ? const _EmptyCategoryChart()
                : _CategoryBreakdown(data: cats),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const SizedBox(),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  const _SummaryCard({required this.label, required this.amount, required this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            CurrencyText(amount: amount, fontSize: 14, color: color, fontWeight: FontWeight.w700),
          ],
        ),
      ),
    );
  }
}

class _CategoryBreakdown extends StatelessWidget {
  final Map<String, double> data;
  const _CategoryBreakdown({required this.data});

  @override
  Widget build(BuildContext context) {
    final sorted = data.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final total = sorted.fold(0.0, (s, e) => s + e.value);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Spending by Category', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            SizedBox(
              height: 180,
              child: BarChart(
                BarChartData(
                  barGroups: sorted.take(6).toList().asMap().entries.map((e) {
                    final color = AppColors.categoryColors[e.key % AppColors.categoryColors.length];
                    return BarChartGroupData(
                      x: e.key,
                      barRods: [BarChartRodData(toY: e.value.value, color: color, width: 28, borderRadius: BorderRadius.circular(6))],
                    );
                  }).toList(),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, _) {
                          final idx = v.toInt();
                          if (idx >= sorted.length) return const SizedBox();
                          return Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              sorted[idx].key.split(' ').first,
                              style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                            ),
                          );
                        },
                        reservedSize: 28,
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(show: false),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ...sorted.map((e) {
              final pct = (e.value / total * 100).toStringAsFixed(1);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Expanded(child: Text(e.key, style: const TextStyle(fontSize: 14))),
                    Text('$pct%', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                    const SizedBox(width: 12),
                    CurrencyText(amount: e.value, fontSize: 14, fontWeight: FontWeight.w600),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _EmptyCategoryChart extends StatelessWidget {
  const _EmptyCategoryChart();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: Text('No expense data for this period', style: TextStyle(color: AppColors.textSecondary)),
        ),
      ),
    );
  }
}
