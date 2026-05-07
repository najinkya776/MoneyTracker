import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/gmail_provider.dart';
import '../../providers/sync_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          // Profile section
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundImage: user?.photoURL != null ? NetworkImage(user!.photoURL!) : null,
                  backgroundColor: AppColors.primaryLight,
                  child: user?.photoURL == null
                      ? const Icon(Icons.person, size: 32, color: AppColors.primary)
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user?.displayName ?? 'User',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      Text(user?.email ?? '',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(),

          _SettingsTile(
            icon: Icons.lock_outline,
            title: 'Change PIN',
            onTap: () => context.push('/pin-setup'),
          ),
          _GmailTile(),
          _SettingsTile(
            icon: Icons.sms_outlined,
            title: 'SMS Auto-import',
            subtitle: 'Read bank SMS alerts',
            onTap: () => context.push('/sms-import'),
          ),
          _SettingsTile(
            icon: Icons.currency_rupee,
            title: 'Default Currency',
            subtitle: 'INR — Indian Rupee',
            onTap: () {},
          ),
          _SettingsTile(
            icon: Icons.notifications_outlined,
            title: 'Notifications',
            onTap: () {},
          ),
          _SettingsTile(
            icon: Icons.backup_outlined,
            title: 'Backup & Restore',
            onTap: () {},
          ),
          _SettingsTile(
            icon: Icons.download_outlined,
            title: 'Export Data',
            subtitle: 'CSV — see Reports screen',
            onTap: () {},
          ),
          _SyncTile(),
          const Divider(),
          _SettingsTile(
            icon: Icons.logout,
            title: 'Sign Out',
            titleColor: AppColors.expense,
            onTap: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Sign Out'),
                  content: const Text('Are you sure you want to sign out?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.expense),
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Sign Out'),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await ref.read(authProvider.notifier).signOut();
              }
            },
          ),
          const SizedBox(height: 40),
          const Center(
            child: Text('MoneyTracker v1.0.0', style: TextStyle(color: AppColors.textHint, fontSize: 12)),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _SyncTile extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(syncNotifierProvider);
    final lastSynced = sync.lastSyncedAt;
    final subtitle = sync.syncing
        ? 'Syncing…'
        : lastSynced != null
            ? 'Last synced: ${_ago(lastSynced)}'
            : 'Not yet synced';

    return ListTile(
      leading: sync.syncing
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.sync, color: AppColors.textSecondary),
      title: const Text('Sync to Cloud'),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 13)),
      trailing: sync.syncing
          ? null
          : IconButton(
              icon: const Icon(Icons.sync, color: AppColors.primary),
              onPressed: () => ref.read(syncNotifierProvider.notifier).sync(),
            ),
      onTap: sync.syncing
          ? null
          : () => ref.read(syncNotifierProvider.notifier).sync(),
    );
  }

  static String _ago(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _GmailTile extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(gmailStatusProvider);
    final connected = statusAsync.maybeWhen(data: (s) => s.connected, orElse: () => false);
    return ListTile(
      leading: Icon(Icons.email_outlined,
          color: connected ? AppColors.income : AppColors.textSecondary),
      title: const Text('Connect Gmail'),
      subtitle: Text(
        connected ? 'Connected — tap to sync' : 'Auto-import bank transactions',
        style: const TextStyle(fontSize: 13),
      ),
      trailing: connected
          ? const Icon(Icons.check_circle, color: AppColors.income, size: 18)
          : const Icon(Icons.chevron_right, color: AppColors.textHint),
      onTap: () => context.push('/connect-gmail'),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? titleColor;
  final Widget? trailing;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.titleColor,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: titleColor ?? AppColors.textSecondary),
      title: Text(title, style: TextStyle(color: titleColor)),
      subtitle: subtitle != null ? Text(subtitle!) : null,
      trailing: trailing ?? const Icon(Icons.chevron_right, color: AppColors.textHint),
      onTap: onTap,
    );
  }
}
