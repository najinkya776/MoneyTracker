import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../providers/auth_provider.dart';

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
          _SettingsTile(
            icon: Icons.email_outlined,
            title: 'Connect Gmail',
            subtitle: 'Auto-import bank transactions',
            onTap: () {},
            trailing: const Icon(Icons.lock_clock_outlined, size: 16, color: AppColors.textHint),
          ),
          _SettingsTile(
            icon: Icons.sms_outlined,
            title: 'SMS Auto-import',
            subtitle: 'Read bank SMS alerts',
            onTap: () {},
            trailing: const Icon(Icons.lock_clock_outlined, size: 16, color: AppColors.textHint),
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
            subtitle: 'CSV or PDF',
            onTap: () {},
          ),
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
