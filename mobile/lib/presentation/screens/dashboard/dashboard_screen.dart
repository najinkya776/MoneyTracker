import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/account_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/amount_display.dart';
import '../../../core/constants/app_colors.dart';
import 'widgets/spending_chart.dart';
import 'widgets/recent_transactions_list.dart';
import 'widgets/account_balance_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final totalBalance = ref.watch(totalBalanceProvider);
    final summary = ref.watch(monthlySummaryProvider);
    final recentTxns = ref.watch(recentTransactionsProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: AppColors.primary,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Good ${_greeting()}, ${user?.displayName?.split(' ').first ?? 'there'}',
                                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Total Balance',
                                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                            CircleAvatar(
                              backgroundImage: user?.photoURL != null
                                  ? NetworkImage(user!.photoURL!)
                                  : null,
                              backgroundColor: Colors.white24,
                              child: user?.photoURL == null
                                  ? const Icon(Icons.person, color: Colors.white)
                                  : null,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        totalBalance.when(
                          data: (balance) => CurrencyText(
                            amount: balance,
                            fontSize: 36,
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                          loading: () => const Text('...', style: TextStyle(color: Colors.white, fontSize: 36)),
                          error: (_, __) => const Text('₹0.00', style: TextStyle(color: Colors.white, fontSize: 36)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  summary.when(
                    data: (s) => _MonthlySummaryRow(
                      income: s['income'] ?? 0,
                      expense: s['expense'] ?? 0,
                      savings: s['savings'] ?? 0,
                    ),
                    loading: () => const _SummaryRowSkeleton(),
                    error: (_, __) => const SizedBox(),
                  ),
                  const SizedBox(height: 20),
                  const Text('Accounts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  const AccountBalanceCard(),
                  const SizedBox(height: 20),
                  summary.when(
                    data: (s) => SpendingChart(expense: s['expense'] ?? 0, income: s['income'] ?? 0),
                    loading: () => const SizedBox(height: 200),
                    error: (_, __) => const SizedBox(),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Recent Transactions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      TextButton(
                        onPressed: () => context.go('/transactions'),
                        child: const Text('See all'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  recentTxns.when(
                    data: (txns) => RecentTransactionsList(transactions: txns),
                    loading: () => const _TransactionsSkeleton(),
                    error: (_, __) => const Center(child: Text('Could not load transactions')),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/add-transaction'),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'morning';
    if (h < 17) return 'afternoon';
    return 'evening';
  }
}

class _MonthlySummaryRow extends StatelessWidget {
  final double income;
  final double expense;
  final double savings;
  const _MonthlySummaryRow({required this.income, required this.expense, required this.savings});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _SummaryCard(label: 'Income', amount: income, color: AppColors.income, icon: Icons.arrow_downward_rounded)),
        const SizedBox(width: 12),
        Expanded(child: _SummaryCard(label: 'Expense', amount: expense, color: AppColors.expense, icon: Icons.arrow_upward_rounded)),
        const SizedBox(width: 12),
        Expanded(child: _SummaryCard(label: 'Savings', amount: savings, color: AppColors.savings, icon: Icons.savings_rounded)),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  final IconData icon;
  const _SummaryCard({required this.label, required this.amount, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 4),
                Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
            const SizedBox(height: 8),
            CurrencyText(amount: amount, fontSize: 14, color: color, fontWeight: FontWeight.w700),
          ],
        ),
      ),
    );
  }
}

class _SummaryRowSkeleton extends StatelessWidget {
  const _SummaryRowSkeleton();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(3, (_) => Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          height: 80,
          decoration: BoxDecoration(
            color: AppColors.divider,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      )),
    );
  }
}

class _TransactionsSkeleton extends StatelessWidget {
  const _TransactionsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(5, (_) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        height: 64,
        decoration: BoxDecoration(
          color: AppColors.divider,
          borderRadius: BorderRadius.circular(12),
        ),
      )),
    );
  }
}
