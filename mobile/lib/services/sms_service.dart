import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/network/api_client.dart';

class SmsService {
  static const _channel = MethodChannel('com.moneytracker.money_tracker/sms');

  final ApiClient _api;

  SmsService(this._api);

  Future<bool> requestPermission() async {
    final status = await Permission.sms.request();
    return status.isGranted;
  }

  Future<bool> hasPermission() async {
    return Permission.sms.isGranted;
  }

  /// Reads bank SMS from the Android ContentProvider via MethodChannel.
  Future<List<SmsMessage>> readBankSms({int maxCount = 200}) async {
    final raw = await _channel.invokeMethod<List<dynamic>>('getBankSms', {
      'maxCount': maxCount,
    });
    if (raw == null) return [];
    return raw
        .cast<Map<dynamic, dynamic>>()
        .map((m) => SmsMessage(
              body: m['body'] as String? ?? '',
              address: m['address'] as String? ?? '',
              dateMs: (m['date'] as num?)?.toInt() ?? 0,
            ))
        .toList();
  }

  /// Sends raw SMS messages to the backend for parsing + import.
  Future<SmsImportResult> importToBackend(
    List<SmsMessage> messages,
    String accountId,
  ) async {
    final payload = {
      'account_id': accountId,
      'messages': messages
          .map((m) => {
                'body': m.body,
                'address': m.address,
                'date_ms': m.dateMs,
              })
          .toList(),
    };
    final resp = await _api.post('/sms/import', data: payload);
    final data = resp.data as Map<String, dynamic>;
    return SmsImportResult(
      imported: data['imported'] as int,
      skipped: data['skipped'] as int,
    );
  }
}

class SmsMessage {
  final String body;
  final String address;
  final int dateMs;
  const SmsMessage({required this.body, required this.address, required this.dateMs});
}

class SmsImportResult {
  final int imported;
  final int skipped;
  const SmsImportResult({required this.imported, required this.skipped});
}
