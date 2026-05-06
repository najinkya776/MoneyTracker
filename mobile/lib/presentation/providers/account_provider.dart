import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/account_repository.dart';
import '../../domain/entities/account.dart';
import 'auth_provider.dart';

final accountRepositoryProvider = Provider((ref) => AccountRepository());

final accountsProvider = FutureProvider<List<Account>>((ref) async {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return [];
  final repo = ref.read(accountRepositoryProvider);
  return repo.getAll(user.uid);
});

final totalBalanceProvider = FutureProvider<double>((ref) async {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return 0.0;
  final repo = ref.read(accountRepositoryProvider);
  return repo.getTotalBalance(user.uid);
});

class AccountNotifier extends StateNotifier<AsyncValue<void>> {
  final AccountRepository _repo;
  final Ref _ref;

  AccountNotifier(this._repo, this._ref) : super(const AsyncValue.data(null));

  Future<Account?> addAccount({
    required String name,
    required AccountType type,
    String? institution,
    required String currency,
    required double initialBalance,
    String color = '#6C63FF',
    String icon = 'account_balance',
  }) async {
    try {
      state = const AsyncValue.loading();
      final user = _ref.read(authStateProvider).value;
      if (user == null) throw Exception('Not authenticated');

      final account = await _repo.create(
        userId: user.uid,
        name: name,
        type: type,
        institution: institution,
        currency: currency,
        initialBalance: initialBalance,
        color: color,
        icon: icon,
      );
      _ref.invalidate(accountsProvider);
      _ref.invalidate(totalBalanceProvider);
      state = const AsyncValue.data(null);
      return account;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return null;
    }
  }
}

final accountNotifierProvider =
    StateNotifierProvider<AccountNotifier, AsyncValue<void>>((ref) {
  return AccountNotifier(ref.read(accountRepositoryProvider), ref);
});
