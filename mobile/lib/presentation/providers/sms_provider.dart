import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../services/sms_service.dart';

final _smsServiceProvider = Provider((ref) => SmsService(ApiClient()));

final smsNotifierProvider =
    StateNotifierProvider<SmsNotifier, SmsState>((ref) {
  return SmsNotifier(ref.read(_smsServiceProvider));
});

class SmsState {
  final bool loading;
  final bool hasPermission;
  final String? error;
  final SmsImportResult? lastImport;
  final List<SmsMessage> pending;

  const SmsState({
    this.loading = false,
    this.hasPermission = false,
    this.error,
    this.lastImport,
    this.pending = const [],
  });

  SmsState copyWith({
    bool? loading,
    bool? hasPermission,
    String? error,
    SmsImportResult? lastImport,
    List<SmsMessage>? pending,
  }) =>
      SmsState(
        loading: loading ?? this.loading,
        hasPermission: hasPermission ?? this.hasPermission,
        error: error,
        lastImport: lastImport ?? this.lastImport,
        pending: pending ?? this.pending,
      );
}

class SmsNotifier extends StateNotifier<SmsState> {
  SmsNotifier(this._service) : super(const SmsState()) {
    _checkPermission();
  }

  final SmsService _service;

  Future<void> _checkPermission() async {
    final granted = await _service.hasPermission();
    state = state.copyWith(hasPermission: granted);
  }

  Future<bool> requestPermission() async {
    final granted = await _service.requestPermission();
    state = state.copyWith(hasPermission: granted);
    return granted;
  }

  Future<void> loadMessages() async {
    state = state.copyWith(loading: true, error: null);
    try {
      final messages = await _service.readBankSms();
      state = state.copyWith(loading: false, pending: messages);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<void> importAll(String accountId) async {
    if (state.pending.isEmpty) return;
    state = state.copyWith(loading: true, error: null);
    try {
      final result = await _service.importToBackend(state.pending, accountId);
      state = state.copyWith(loading: false, lastImport: result, pending: []);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }
}
