import 'dart:io';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../domain/entities/category.dart';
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
  DateTime get _to =>
      DateTime(_selectedMonth.year, _selectedMonth.month + 1, 1)
          .subtract(const Duration(microseconds: 1));

  DateRange get _range => DateRange(from: _from, to: _to);

  bool _exporting = false;

  Future<void> _exportCsv() async {
    setState(() => _exporting = true);
    try {
      final repo = ref.read(transactionRepositoryProvider);
      final csv = await repo.exportCsv(_from, _to);
      final dir = await getTemporaryDirectory();
      final label = DateFormat('yyyy-MM').format(_selectedMonth);
      final file = File('${dir.path}/moneytracker_$label.csv');
      await file.writeAsString(csv);
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'MoneyTracker — $label transactions',
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = ref.watch(summaryForRangeProvider(_range));
    final spendByCategory = ref.watch(spendByCategoryProvider(_range));
    final dailyTotals = ref.watch(dailyTotalsProvider(_range));
    final topMerchants = ref.watch(topMerchantsProvider(_range));
    final monthlyTrend = ref.watch(monthlyTrendProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        actions: [
          _exporting
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                )
              : IconButton(
                  icon: const Icon(Icons.download_outlined),
                  tooltip: 'Export CSV',
                  onPressed: _exportCsv,
                ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Month selector ──────────────────────────────────────────────
          _MonthSelector(
            month: _selectedMonth,
            onPrev: () => setState(() =>
                _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1)),
            onNext: () => setState(() =>
                _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1)),
          ),
          const SizedBox(height: 16),

          // ── Summary cards ───────────────────────────────────────────────
          summary.when(
            loading: () => const _LoadingCard(),
            error: (_, __) => const SizedBox(),
            data: (s) => _SummarySection(summary: s),
          ),
          const SizedBox(height: 16),

          // ── Pie chart ───────────────────────────────────────────────────
          spendByCategory.when(
            loading: () => const _LoadingCard(),
            error: (_, __) => const SizedBox(),
            data: (cats) => cats.isEmpty
                ? const _EmptyCard(label: 'No expense data this month')
                : _PieChartCard(data: cats),
          ),
          const SizedBox(height: 16),

          // ── Daily trend ─────────────────────────────────────────────────
          dailyTotals.when(
            loading: () => const _LoadingCard(),
            error: (_, __) => const SizedBox(),
            data: (data) => _DailyTrendCard(data: data, month: _selectedMonth),
          ),
          const SizedBox(height: 16),

          // ── Top merchants ───────────────────────────────────────────────
          topMerchants.when(
            loading: () => const _LoadingCard(),
            error: (_, __) => const SizedBox(),
            data: (merchants) => merchants.isEmpty
                ? const SizedBox()
                : _TopMerchantsCard(merchants: merchants),
          ),
          const SizedBox(height: 16),

          // ── 6-month trend ───────────────────────────────────────────────
          monthlyTrend.when(
            loading: () => const _LoadingCard(),
            error: (_, __) => const SizedBox(),
            data: (data) =>
                data.length < 2 ? const SizedBox() : _MonthlyTrendCard(data: data),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ── Month selector ────────────────────────────────────────────────────────────

class _MonthSelector extends StatelessWidget {
  final DateTime month;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  const _MonthSelector({required this.month, required this.onPrev, required this.onNext});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isNow = month.year == now.year && month.month == now.month;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(icon: const Icon(Icons.chevron_left), onPressed: onPrev, color: AppColors.primary),
            Text(DateFormat('MMMM yyyy').format(month),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: isNow ? null : onNext,
              color: isNow ? AppColors.textHint : AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Summary section ───────────────────────────────────────────────────────────

class _SummarySection extends StatelessWidget {
  final Map<String, double> summary;
  const _SummarySection({required this.summary});

  @override
  Widget build(BuildContext context) {
    final income = summary['income'] ?? 0;
    final expense = summary['expense'] ?? 0;
    final savings = summary['savings'] ?? 0;
    final rate = income == 0 ? 0.0 : (savings / income).clamp(0.0, 1.0);

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _SummaryCard(label: 'Income', amount: income, color: AppColors.income)),
            const SizedBox(width: 10),
            Expanded(child: _SummaryCard(label: 'Expense', amount: expense, color: AppColors.expense)),
            const SizedBox(width: 10),
            Expanded(child: _SummaryCard(label: 'Savings', amount: savings, color: AppColors.savings)),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Savings Rate', style: TextStyle(fontWeight: FontWeight.w600)),
                    Text('${(rate * 100).toStringAsFixed(1)}%',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.savings)),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: rate,
                    backgroundColor: AppColors.divider,
                    color: AppColors.savings,
                    minHeight: 10,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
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

// ── Pie chart by category ─────────────────────────────────────────────────────

class _PieChartCard extends StatefulWidget {
  final Map<String, double> data;
  const _PieChartCard({required this.data});

  @override
  State<_PieChartCard> createState() => _PieChartCardState();
}

class _PieChartCardState extends State<_PieChartCard> {
  int _touched = -1;
  List<Category> _categories = [];

  @override
  void initState() {
    super.initState();
    CategoryRepository().getAll().then((cats) {
      if (mounted) setState(() => _categories = cats);
    });
  }

  @override
  Widget build(BuildContext context) {
    final sorted = widget.data.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top5 = sorted.take(5).toList();
    final restTotal = sorted.skip(5).fold(0.0, (s, e) => s + e.value);
    if (restTotal > 0) top5.add(MapEntry('other', restTotal));
    final total = top5.fold(0.0, (s, e) => s + e.value);

    final sections = top5.asMap().entries.map((entry) {
      final i = entry.key;
      final e = entry.value;
      final color = AppColors.categoryColors[i % AppColors.categoryColors.length];
      final isTouched = i == _touched;
      return PieChartSectionData(
        value: e.value,
        color: color,
        radius: isTouched ? 80 : 66,
        title: isTouched ? '${(e.value / total * 100).toStringAsFixed(1)}%' : '',
        titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
        showTitle: isTouched,
      );
    }).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Spending by Category',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 20),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sections: sections,
                  centerSpaceRadius: 36,
                  sectionsSpace: 2,
                  pieTouchData: PieTouchData(
                    touchCallback: (event, response) {
                      setState(() {
                        _touched = (event.isInterestedForInteractions &&
                                response?.touchedSection != null)
                            ? response!.touchedSection!.touchedSectionIndex
                            : -1;
                      });
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            ...top5.asMap().entries.map((entry) {
              final i = entry.key;
              final e = entry.value;
              final catId = e.key;
              final cat = _categories.where((c) => c.id == catId).firstOrNull;
              final label = catId == 'other'
                  ? 'Other'
                  : cat?.name ?? catId.substring(0, catId.length.clamp(0, 16));
              final color = AppColors.categoryColors[i % AppColors.categoryColors.length];
              final pct = (e.value / total * 100);
              final fmt = NumberFormat('#,##0', 'en_IN');
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(width: 12, height: 12,
                        decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
                    Text('${pct.toStringAsFixed(1)}%',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    const SizedBox(width: 12),
                    Text('₹${fmt.format(e.value.round())}',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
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

// ── Daily trend line chart ────────────────────────────────────────────────────

class _DailyTrendCard extends StatelessWidget {
  final Map<String, Map<String, double>> data;
  final DateTime month;

  const _DailyTrendCard({required this.data, required this.month});

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
    final fmt = DateFormat('yyyy-MM-dd');

    final expenseSpots = <FlSpot>[];
    final incomeSpots = <FlSpot>[];

    for (int d = 1; d <= daysInMonth; d++) {
      final key = fmt.format(DateTime(month.year, month.month, d));
      expenseSpots.add(FlSpot(d.toDouble(), data[key]?['debit'] ?? 0));
      incomeSpots.add(FlSpot(d.toDouble(), data[key]?['credit'] ?? 0));
    }

    final allValues = [...expenseSpots, ...incomeSpots].map((s) => s.y);
    final maxY = allValues.isEmpty ? 100.0 : allValues.reduce((a, b) => a > b ? a : b) * 1.2;

    if (maxY < 1) {
      return const _EmptyCard(label: 'No daily data yet');
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('Daily Activity',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const Spacer(),
                _Legend(color: AppColors.income, label: 'Income'),
                const SizedBox(width: 12),
                _Legend(color: AppColors.expense, label: 'Expense'),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 160,
              child: LineChart(
                LineChartData(
                  minX: 1,
                  maxX: daysInMonth.toDouble(),
                  minY: 0,
                  maxY: maxY,
                  lineBarsData: [
                    _lineBar(incomeSpots, AppColors.income),
                    _lineBar(expenseSpots, AppColors.expense),
                  ],
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 7,
                        getTitlesWidget: (v, _) => Text(
                          v.toInt().toString(),
                          style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                        ),
                        reservedSize: 22,
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) =>
                        const FlLine(color: AppColors.divider, strokeWidth: 1),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static LineChartBarData _lineBar(List<FlSpot> spots, Color color) {
    return LineChartBarData(
      spots: spots,
      color: color,
      barWidth: 2,
      isCurved: true,
      curveSmoothness: 0.3,
      dotData: const FlDotData(show: false),
      belowBarData: BarAreaData(
        show: true,
        color: color.withOpacity(0.08),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 3, color: color),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }
}

// ── Top merchants ─────────────────────────────────────────────────────────────

class _TopMerchantsCard extends StatelessWidget {
  final List<MapEntry<String, double>> merchants;
  const _TopMerchantsCard({required this.merchants});

  @override
  Widget build(BuildContext context) {
    final max = merchants.first.value;
    final fmt = NumberFormat('#,##0', 'en_IN');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Top Merchants',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            ...merchants.asMap().entries.map((entry) {
              final i = entry.key;
              final e = entry.value;
              final barWidth = max > 0 ? e.value / max : 0.0;
              final color = AppColors.categoryColors[i % AppColors.categoryColors.length];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(e.key,
                              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
                              overflow: TextOverflow.ellipsis),
                        ),
                        Text('₹${fmt.format(e.value.round())}',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: barWidth,
                        minHeight: 6,
                        backgroundColor: AppColors.divider,
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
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

// ── 6-month trend ─────────────────────────────────────────────────────────────

class _MonthlyTrendCard extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  const _MonthlyTrendCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final maxVal = data.fold(0.0, (m, d) {
      final inc = (d['income'] as num).toDouble();
      final exp = (d['expense'] as num).toDouble();
      return [m, inc, exp].reduce((a, b) => a > b ? a : b);
    });

    final groups = data.asMap().entries.map((entry) {
      final i = entry.key;
      final d = entry.value;
      return BarChartGroupData(
        x: i,
        barsSpace: 3,
        barRods: [
          BarChartRodData(
              toY: (d['income'] as num).toDouble(),
              color: AppColors.income,
              width: 10,
              borderRadius: BorderRadius.circular(3)),
          BarChartRodData(
              toY: (d['expense'] as num).toDouble(),
              color: AppColors.expense,
              width: 10,
              borderRadius: BorderRadius.circular(3)),
        ],
      );
    }).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('6-Month Trend',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const Spacer(),
                _Legend(color: AppColors.income, label: 'Income'),
                const SizedBox(width: 12),
                _Legend(color: AppColors.expense, label: 'Expense'),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 180,
              child: BarChart(
                BarChartData(
                  barGroups: groups,
                  maxY: maxVal * 1.2,
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, _) {
                          final idx = v.toInt();
                          if (idx >= data.length) return const SizedBox();
                          final month = data[idx]['month'] as String;
                          final label = DateFormat('MMM')
                              .format(DateTime.parse('$month-01'));
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(label,
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.textSecondary)),
                          );
                        },
                        reservedSize: 28,
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) =>
                        const FlLine(color: AppColors.divider, strokeWidth: 1),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();
  @override
  Widget build(BuildContext context) =>
      const Card(child: Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator())));
}

class _EmptyCard extends StatelessWidget {
  final String label;
  const _EmptyCard({required this.label});
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          ),
        ),
      );
}
