import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../domain/entities/budget.dart';
import '../../../domain/entities/category.dart';
import '../../providers/budget_provider.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(budgetMonthProvider);
    final budgetsAsync = ref.watch(budgetsWithSpendProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budgets'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showInfo(context),
            tooltip: 'About Budgets',
          ),
        ],
      ),
      body: Column(
        children: [
          _MonthSelector(month: month, onChanged: (m) {
            ref.read(budgetMonthProvider.notifier).state = m;
          }),
          Expanded(
            child: budgetsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (budgets) => budgets.isEmpty
                  ? _EmptyState()
                  : _BudgetList(budgets: budgets),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/add-budget'),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Set Budget', style: TextStyle(color: Colors.white)),
      ),
    );
  }

  void _showInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('How budgets work'),
        content: const Text(
          'Set a monthly spending limit for any category.\n\n'
          '• Green — under 80% spent\n'
          '• Amber — 80–100% spent\n'
          '• Red — over budget\n\n'
          'Spend is calculated from your transactions for the selected month.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: const Text('Got it'))
        ],
      ),
    );
  }
}

// ── Month selector ────────────────────────────────────────────────────────────

class _MonthSelector extends StatelessWidget {
  final DateTime month;
  final ValueChanged<DateTime> onChanged;

  const _MonthSelector({required this.month, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isCurrentMonth = month.year == now.year && month.month == now.month;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () =>
                onChanged(DateTime(month.year, month.month - 1)),
            color: AppColors.primary,
          ),
          GestureDetector(
            onTap: isCurrentMonth
                ? null
                : () => onChanged(DateTime(now.year, now.month)),
            child: Text(
              DateFormat('MMMM yyyy').format(month),
              style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: AppColors.primary),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: isCurrentMonth
                ? null
                : () => onChanged(DateTime(month.year, month.month + 1)),
            color: isCurrentMonth ? AppColors.textHint : AppColors.primary,
          ),
        ],
      ),
    );
  }
}

// ── Budget list ───────────────────────────────────────────────────────────────

class _BudgetList extends StatelessWidget {
  final List<BudgetWithSpend> budgets;

  const _BudgetList({required this.budgets});

  @override
  Widget build(BuildContext context) {
    final onTrack = budgets.where((b) => !b.isOver && !b.isNearLimit).length;
    final total = budgets.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        // Summary chip
        _SummaryRow(onTrack: onTrack, total: total),
        const SizedBox(height: 16),
        ...budgets.map((b) => _BudgetCard(bws: b)),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final int onTrack;
  final int total;

  const _SummaryRow({required this.onTrack, required this.total});

  @override
  Widget build(BuildContext context) {
    final allGood = onTrack == total;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: allGood
            ? AppColors.income.withOpacity(0.08)
            : AppColors.budgetAmber.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(
            allGood ? Icons.check_circle_outline : Icons.warning_amber_outlined,
            color: allGood ? AppColors.income : AppColors.budgetAmber,
            size: 18,
          ),
          const SizedBox(width: 8),
          Text(
            allGood
                ? 'All $total budgets on track'
                : '$onTrack of $total budgets on track',
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: allGood ? AppColors.income : AppColors.budgetAmber),
          ),
        ],
      ),
    );
  }
}

// ── Budget card ───────────────────────────────────────────────────────────────

class _BudgetCard extends ConsumerWidget {
  final BudgetWithSpend bws;

  const _BudgetCard({required this.bws});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = bws.budget;
    final fmt = NumberFormat('#,##0', 'en_IN');

    return FutureBuilder<Category?>(
      future: CategoryRepository().getById(b.categoryId),
      builder: (context, snap) {
        final cat = snap.data;
        final color = cat != null ? _hexColor(cat.color) : AppColors.primary;
        final barColor = bws.isOver
            ? AppColors.budgetRed
            : bws.isNearLimit
                ? AppColors.budgetAmber
                : AppColors.budgetGreen;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => context.push('/add-budget', extra: b),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // Category icon
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                            color: color.withOpacity(0.12),
                            shape: BoxShape.circle),
                        child: Icon(
                          cat != null ? _iconData(cat.icon) : Icons.category,
                          color: color,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cat?.name ?? '…',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15),
                            ),
                            Text(
                              _periodLabel(b.period),
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      // Percent badge
                      _PercentBadge(percent: bws.percent, isOver: bws.isOver),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Progress bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: bws.percent.clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: AppColors.divider,
                      valueColor: AlwaysStoppedAnimation<Color>(barColor),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Spend / Limit row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '₹${fmt.format(bws.spent.round())} spent',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: barColor),
                      ),
                      Text(
                        bws.isOver
                            ? '₹${fmt.format((bws.spent - bws.limit).round())} over'
                            : '₹${fmt.format(bws.remaining.round())} left',
                        style: TextStyle(
                            fontSize: 13,
                            color: bws.isOver
                                ? AppColors.budgetRed
                                : AppColors.textSecondary),
                      ),
                    ],
                  ),

                  // Limit label
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'of ₹${fmt.format(bws.limit.round())}',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textHint),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static String _periodLabel(BudgetPeriod p) =>
      const ['Monthly', 'Weekly', 'Custom'][p.index];

  static Color _hexColor(String hex) {
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppColors.primary;
    }
  }

  static IconData _iconData(String name) {
    const map = {
      'restaurant': Icons.restaurant,
      'local_grocery_store': Icons.local_grocery_store,
      'directions_bus': Icons.directions_bus,
      'local_gas_station': Icons.local_gas_station,
      'shopping_bag': Icons.shopping_bag,
      'movie': Icons.movie,
      'local_hospital': Icons.local_hospital,
      'bolt': Icons.bolt,
      'home': Icons.home,
      'school': Icons.school,
      'flight': Icons.flight,
      'security': Icons.security,
      'subscriptions': Icons.subscriptions,
      'face': Icons.face,
      'card_giftcard': Icons.card_giftcard,
      'more_horiz': Icons.more_horiz,
    };
    return map[name] ?? Icons.category;
  }
}

class _PercentBadge extends StatelessWidget {
  final double percent;
  final bool isOver;

  const _PercentBadge({required this.percent, required this.isOver});

  @override
  Widget build(BuildContext context) {
    final pct = (percent * 100).round();
    final color = isOver
        ? AppColors.budgetRed
        : percent >= 0.8
            ? AppColors.budgetAmber
            : AppColors.budgetGreen;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(20)),
      child: Text(
        '$pct%',
        style: TextStyle(
            color: color, fontWeight: FontWeight.w700, fontSize: 13),
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.savings_outlined, size: 72, color: AppColors.textHint),
          const SizedBox(height: 16),
          const Text('No budgets yet',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text(
            'Set spending limits per category\nand track them in real time.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          FilledButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Set Your First Budget'),
            onPressed: () => context.push('/add-budget'),
          ),
        ],
      ),
    );
  }
}
