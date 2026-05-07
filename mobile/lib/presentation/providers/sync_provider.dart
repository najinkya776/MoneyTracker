import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../services/sync_service.dart';
import 'auth_provider.dart';

final syncServiceProvider = Provider((ref) => SyncService(
      api: ApiClient(),
      txnRepo: TransactionRepository(),
      accRepo: AccountRepository(),
      catRepo: CategoryRepository(),
    ));

final syncNotifierProvider =
    StateNotifierProvider<SyncNotifier, SyncState>((ref) {
  return SyncNotifier(ref.read(syncServiceProvider), ref);
});

class SyncState {
  final bool syncing;
  final String? error;
  final DateTime? lastSyncedAt;
  final int lastSyncedCount;

  const SyncState({
    this.syncing = false,
    this.error,
    this.lastSyncedAt,
    this.lastSyncedCount = 0,
  });

  SyncState copyWith({
    bool? syncing,
    String? error,
    DateTime? lastSyncedAt,
    int? lastSyncedCount,
  }) =>
      SyncState(
        syncing: syncing ?? this.syncing,
        error: error,
        lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
        lastSyncedCount: lastSyncedCount ?? this.lastSyncedCount,
      );
}

class SyncNotifier extends StateNotifier<SyncState> {
  SyncNotifier(this._service, this._ref) : super(const SyncState());

  final SyncService _service;
  final Ref _ref;

  Future<void> sync() async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || state.syncing) return;

    state = state.copyWith(syncing: true, error: null);
    try {
      final result = await _service.push(user.uid);
      state = state.copyWith(
        syncing: false,
        lastSyncedAt: DateTime.now(),
        lastSyncedCount: result.total,
        error: result.hasErrors ? result.errors.first : null,
      );
    } catch (e) {
      state = state.copyWith(syncing: false, error: e.toString());
    }
  }
}
