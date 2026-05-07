import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../providers/gmail_provider.dart';
import '../../providers/account_provider.dart';

class ConnectGmailScreen extends ConsumerWidget {
  const ConnectGmailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(gmailStatusProvider);
    final gmailState = ref.watch(gmailNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Connect Gmail')),
      body: statusAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (status) => _Body(status: status, gmailState: gmailState),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  final dynamic status;
  final GmailState gmailState;

  const _Body({required this.status, required this.gmailState});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connected = status.connected as bool;
    final notifier = ref.read(gmailNotifierProvider.notifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _HeaderCard(connected: connected, email: status.email as String?),
          const SizedBox(height: 24),
          if (!connected) ...[
            _InfoTile(
              icon: Icons.security,
              title: 'Read-only access',
              subtitle: 'MoneyTracker only reads transaction alert emails — never your personal messages.',
            ),
            const SizedBox(height: 12),
            _InfoTile(
              icon: Icons.lock_outline,
              title: 'Encrypted storage',
              subtitle: 'Gmail tokens are AES-256-GCM encrypted and stored only on your backend.',
            ),
            const SizedBox(height: 12),
            _InfoTile(
              icon: Icons.account_balance_outlined,
              title: 'Supported banks',
              subtitle: 'HDFC, ICICI, SBI, Axis, Kotak, Yes Bank, Paytm, Google Pay & more.',
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              icon: const Icon(Icons.email_outlined),
              label: gmailState.loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Connect Gmail Account'),
              onPressed: gmailState.loading
                  ? null
                  : () async {
                      final ok = await notifier.connect();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(ok ? 'Gmail connected!' : 'Connection cancelled'),
                          backgroundColor: ok ? AppColors.income : AppColors.textSecondary,
                        ));
                      }
                    },
            ),
          ] else ...[
            _SyncCard(gmailState: gmailState, onSync: () => notifier.sync()),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              icon: const Icon(Icons.link_off, color: AppColors.expense),
              label: const Text('Disconnect Gmail', style: TextStyle(color: AppColors.expense)),
              onPressed: gmailState.loading
                  ? null
                  : () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('Disconnect Gmail?'),
                          content: const Text(
                              'Future emails will no longer be imported. Existing transactions are kept.'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancel'),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.expense),
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Disconnect'),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) notifier.disconnect();
                    },
            ),
          ],
          if (gmailState.error != null) ...[
            const SizedBox(height: 16),
            Text(gmailState.error!, style: const TextStyle(color: AppColors.expense)),
          ],
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final bool connected;
  final String? email;

  const _HeaderCard({required this.connected, this.email});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: connected ? AppColors.income.withOpacity(0.08) : AppColors.primaryLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: connected ? AppColors.income.withOpacity(0.15) : AppColors.primaryLight,
            child: Icon(
              Icons.email_outlined,
              color: connected ? AppColors.income : AppColors.primary,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  connected ? 'Gmail Connected' : 'Connect Gmail',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: connected ? AppColors.income : AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email ?? 'Auto-import bank transactions from your inbox',
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          if (connected)
            const Icon(Icons.check_circle, color: AppColors.income),
        ],
      ),
    );
  }
}

class _SyncCard extends StatelessWidget {
  final GmailState gmailState;
  final VoidCallback onSync;

  const _SyncCard({required this.gmailState, required this.onSync});

  @override
  Widget build(BuildContext context) {
    final last = gmailState.lastSync;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.divider),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Sync Transactions', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          const SizedBox(height: 8),
          Text(
            'Scans your last 30 days of bank emails and imports new transactions.',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          if (last != null) ...[
            const SizedBox(height: 12),
            Text(
              'Last sync: ${last.imported} imported, ${last.skipped} skipped',
              style: const TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: gmailState.loading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.sync),
            label: Text(gmailState.loading ? 'Syncing…' : 'Sync Now'),
            onPressed: gmailState.loading ? null : onSync,
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _InfoTile({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primary, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            ],
          ),
        ),
      ],
    );
  }
}
