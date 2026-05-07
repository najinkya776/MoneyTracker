import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/budget_repository.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../domain/entities/budget.dart';
import '../../domain/entities/category.dart';
import 'auth_provider.dart';
import 'account_provider.dart';

// ── Month selector ────────────────────────────────────────────────────────────

final budgetMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month);
});

// ── Repositories ──────────────────────────────────────────────────────────────

final budgetRepoProvider = Provider((ref) => BudgetRepository());
final txnRepoProvider = Provider((ref) => TransactionRepository());

// ── Budgets with live spend ───────────────────────────────────────────────────

class BudgetWithSpend {
  final Budget budget;
  final Category? category;
  final double spent;

  const BudgetWithSpend({
    required this.budget,
    this.category,
    required this.spent,
  });

  double get limit => budget.amount;
  double get percent => limit > 0 ? (spent / limit).clamp(0.0, 999.0) : 0.0;
  double get remaining => (limit - spent).clamp(0.0, double.infinity);
  bool get isOver => spent > limit;
  bool get isNearLimit => !isOver && percent >= budget.alertAtPercent / 100;
}

final budgetsWithSpendProvider =
    FutureProvider.autoDispose<List<BudgetWithSpend>>((ref) async {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return [];

  final month = ref.watch(budgetMonthProvider);
  final budgetRepo = ref.read(budgetRepoProvider);
  final txnRepo = ref.read(txnRepoProvider);

  final budgets = await budgetRepo.getAll(user.uid);
  if (budgets.isEmpty) return [];

  // Date range for the selected period
  final rangeStart = DateTime(month.year, month.month, 1);
  final rangeEnd = DateTime(month.year, month.month + 1, 1)
      .subtract(const Duration(microseconds: 1));

  final spendMap = await txnRepo.getSpendByCategory(rangeStart, rangeEnd);

  return budgets.map((b) {
    final spent = spendMap[b.categoryId] ?? 0.0;
    return BudgetWithSpend(budget: b, spent: spent);
  }).toList();
});

// ── Notifier ──────────────────────────────────────────────────────────────────

final budgetNotifierProvider =
    StateNotifierProvider<BudgetNotifier, AsyncValue<void>>((ref) {
  return BudgetNotifier(ref.read(budgetRepoProvider), ref);
});

class BudgetNotifier extends StateNotifier<AsyncValue<void>> {
  BudgetNotifier(this._repo, this._ref) : super(const AsyncValue.data(null));

  final BudgetRepository _repo;
  final Ref _ref;

  Future<bool> create({
    required String categoryId,
    required double amount,
    BudgetPeriod period = BudgetPeriod.monthly,
    int alertAtPercent = 80,
    bool rollover = false,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return false;
    state = const AsyncValue.loading();
    try {
      await _repo.create(
        userId: user.uid,
        categoryId: categoryId,
        amount: amount,
        period: period,
        alertAtPercent: alertAtPercent,
        rollover: rollover,
      );
      _ref.invalidate(budgetsWithSpendProvider);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> update(Budget b) async {
    state = const AsyncValue.loading();
    try {
      await _repo.update(b);
      _ref.invalidate(budgetsWithSpendProvider);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    _ref.invalidate(budgetsWithSpendProvider);
  }
}
