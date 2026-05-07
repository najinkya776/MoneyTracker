import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import '../core/network/api_client.dart';

class GmailService {
  static const _callbackScheme = 'moneytracker';
  static const _callbackUri = '$_callbackScheme://oauth-callback';

  final ApiClient _api;

  GmailService(this._api);

  Future<bool> connect() async {
    // 1. Get OAuth URL from backend
    final authUrlResp = await _api.get(
      '/gmail/auth-url',
      params: {'redirect_uri': _callbackUri},
    );
    final authUrl = authUrlResp.data['auth_url'] as String;

    // 2. Open in Chrome Custom Tab, wait for redirect back to moneytracker://
    final resultUrl = await FlutterWebAuth2.authenticate(
      url: authUrl,
      callbackUrlScheme: _callbackScheme,
    );

    // 3. Extract code from redirect URL
    final uri = Uri.parse(resultUrl);
    final code = uri.queryParameters['code'];
    if (code == null || code.isEmpty) return false;

    // 4. Exchange code for tokens via backend
    await _api.post('/gmail/exchange-token', data: {
      'code': code,
      'redirect_uri': _callbackUri,
    });
    return true;
  }

  Future<GmailStatus> getStatus() async {
    final resp = await _api.get('/gmail/status');
    return GmailStatus(
      connected: resp.data['connected'] as bool,
      email: resp.data['email'] as String?,
    );
  }

  Future<GmailSyncResult> sync({String? accountId}) async {
    final params = <String, dynamic>{};
    if (accountId != null) params['account_id'] = accountId;
    final resp = await _api.post('/gmail/sync', data: null);
    final data = resp.data as Map<String, dynamic>;
    return GmailSyncResult(
      imported: data['imported'] as int,
      skipped: data['skipped'] as int,
    );
  }

  Future<void> disconnect() async {
    await _api.delete('/gmail/disconnect');
  }

  Future<String> suggestCategory(String merchant, String description) async {
    final resp = await _api.post('/categorize', data: {
      'merchant': merchant,
      'description': description,
    });
    return resp.data['category'] as String? ?? 'Other Expense';
  }
}

class GmailStatus {
  final bool connected;
  final String? email;
  const GmailStatus({required this.connected, this.email});
}

class GmailSyncResult {
  final int imported;
  final int skipped;
  const GmailSyncResult({required this.imported, required this.skipped});
}
