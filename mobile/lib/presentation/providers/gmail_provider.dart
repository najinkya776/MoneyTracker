import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../services/gmail_service.dart';

final _apiClientProvider = Provider((ref) => ApiClient());
final _gmailServiceProvider = Provider((ref) => GmailService(ref.read(_apiClientProvider)));

// ── Status ───────────────────────────────────────────────────────────────────

final gmailStatusProvider = FutureProvider.autoDispose<GmailStatus>((ref) async {
  return ref.read(_gmailServiceProvider).getStatus();
});

// ── Connect / Disconnect / Sync ───────────────────────────────────────────────

final gmailNotifierProvider =
    StateNotifierProvider<GmailNotifier, GmailState>((ref) {
  return GmailNotifier(ref.read(_gmailServiceProvider), ref);
});

class GmailState {
  final bool loading;
  final String? error;
  final GmailSyncResult? lastSync;

  const GmailState({this.loading = false, this.error, this.lastSync});

  GmailState copyWith({bool? loading, String? error, GmailSyncResult? lastSync}) =>
      GmailState(
        loading: loading ?? this.loading,
        error: error,
        lastSync: lastSync ?? this.lastSync,
      );
}

class GmailNotifier extends StateNotifier<GmailState> {
  GmailNotifier(this._service, this._ref) : super(const GmailState());

  final GmailService _service;
  final Ref _ref;

  Future<bool> connect() async {
    state = state.copyWith(loading: true, error: null);
    try {
      final ok = await _service.connect();
      if (ok) _ref.invalidate(gmailStatusProvider);
      state = state.copyWith(loading: false);
      return ok;
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      return false;
    }
  }

  Future<void> disconnect() async {
    state = state.copyWith(loading: true, error: null);
    try {
      await _service.disconnect();
      _ref.invalidate(gmailStatusProvider);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    } finally {
      state = state.copyWith(loading: false);
    }
  }

  Future<void> sync({String? accountId}) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final result = await _service.sync(accountId: accountId);
      state = state.copyWith(loading: false, lastSync: result);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }
}
