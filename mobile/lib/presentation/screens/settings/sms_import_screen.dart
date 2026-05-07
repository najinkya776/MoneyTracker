import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../providers/sms_provider.dart';
import '../../providers/account_provider.dart';

class SmsImportScreen extends ConsumerStatefulWidget {
  const SmsImportScreen({super.key});

  @override
  ConsumerState<SmsImportScreen> createState() => _SmsImportScreenState();
}

class _SmsImportScreenState extends ConsumerState<SmsImportScreen> {
  String? _selectedAccountId;

  @override
  Widget build(BuildContext context) {
    final smsState = ref.watch(smsNotifierProvider);
    final notifier = ref.read(smsNotifierProvider.notifier);
    final accountsAsync = ref.watch(accountsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('SMS Auto-Import')),
      body: Column(
        children: [
          // Permission / info header
          _HeaderBanner(
            hasPermission: smsState.hasPermission,
            onGrantPermission: () async {
              final granted = await notifier.requestPermission();
              if (granted && context.mounted) {
                notifier.loadMessages();
              }
            },
          ),

          if (smsState.hasPermission) ...[
            // Account selector
            accountsAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (accounts) => Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Import into account',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  value: _selectedAccountId,
                  items: accounts
                      .map((a) => DropdownMenuItem(value: a.id.toString(), child: Text(a.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedAccountId = v),
                ),
              ),
            ),

            // SMS list
            Expanded(
              child: smsState.loading
                  ? const Center(child: CircularProgressIndicator())
                  : smsState.pending.isEmpty
                      ? _EmptyState(onRefresh: notifier.loadMessages)
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: smsState.pending.length,
                          itemBuilder: (_, i) {
                            final msg = smsState.pending[i];
                            final date = DateTime.fromMillisecondsSinceEpoch(msg.dateMs);
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: const Icon(Icons.sms_outlined, color: AppColors.primary),
                                title: Text(
                                  msg.body.length > 80 ? '${msg.body.substring(0, 80)}…' : msg.body,
                                  style: const TextStyle(fontSize: 13),
                                ),
                                subtitle: Text(
                                  '${msg.address}  ·  ${DateFormat('dd MMM yyyy').format(date)}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                              ),
                            );
                          },
                        ),
            ),

            // Import button
            if (smsState.pending.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (smsState.lastImport != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          'Last import: ${smsState.lastImport!.imported} imported, ${smsState.lastImport!.skipped} skipped',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.primary, fontSize: 13),
                        ),
                      ),
                    if (smsState.error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(smsState.error!, style: const TextStyle(color: AppColors.expense)),
                      ),
                    FilledButton.icon(
                      icon: const Icon(Icons.upload_outlined),
                      label: Text('Import ${smsState.pending.length} SMS'),
                      onPressed: _selectedAccountId == null
                          ? null
                          : () => notifier.importAll(_selectedAccountId!),
                    ),
                    if (_selectedAccountId == null)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'Select an account above first',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textHint, fontSize: 12),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _HeaderBanner extends StatelessWidget {
  final bool hasPermission;
  final VoidCallback onGrantPermission;

  const _HeaderBanner({required this.hasPermission, required this.onGrantPermission});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: hasPermission
          ? AppColors.income.withOpacity(0.07)
          : AppColors.primaryLight,
      child: Row(
        children: [
          Icon(
            hasPermission ? Icons.check_circle : Icons.sms_outlined,
            color: hasPermission ? AppColors.income : AppColors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              hasPermission
                  ? 'SMS permission granted — bank alerts will be read locally.'
                  : 'Grant SMS permission to read bank transaction alerts.',
              style: TextStyle(
                fontSize: 13,
                color: hasPermission ? AppColors.income : AppColors.primary,
              ),
            ),
          ),
          if (!hasPermission)
            TextButton(
              onPressed: onGrantPermission,
              child: const Text('Grant'),
            ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onRefresh;

  const _EmptyState({required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inbox_outlined, size: 56, color: AppColors.textHint),
          const SizedBox(height: 12),
          const Text(
            'No bank SMS found in the last 30 days.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
            onPressed: onRefresh,
          ),
        ],
      ),
    );
  }
}
