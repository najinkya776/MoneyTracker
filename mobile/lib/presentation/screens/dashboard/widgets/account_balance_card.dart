import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../domain/entities/account.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../providers/account_provider.dart';
import '../../../widgets/amount_display.dart';

class AccountBalanceCard extends ConsumerWidget {
  const AccountBalanceCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider);

    return accounts.when(
      data: (list) {
        if (list.isEmpty) {
          return _AddAccountPrompt();
        }
        return SizedBox(
          height: 120,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: list.length + 1,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (ctx, i) {
              if (i == list.length) return _AddAccountButton();
              return _AccountCard(account: list[i]);
            },
          ),
        );
      },
      loading: () => const SizedBox(height: 120, child: Center(child: CircularProgressIndicator())),
      error: (_, __) => const SizedBox(),
    );
  }
}

class _AccountCard extends StatelessWidget {
  final Account account;
  const _AccountCard({required this.account});

  @override
  Widget build(BuildContext context) {
    final color = _parseColor(account.color);
    return GestureDetector(
      onTap: () => context.push('/accounts/${account.id}'),
      child: Container(
        width: 160,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color, color.withOpacity(0.7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_accountIcon(account.type), color: Colors.white, size: 18),
                const Spacer(),
                Text(
                  _typeLabel(account.type),
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
            const Spacer(),
            Text(
              account.name,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            CurrencyText(
              amount: account.currentBalance,
              fontSize: 18,
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ],
        ),
      ),
    );
  }

  Color _parseColor(String hex) {
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppColors.primary;
    }
  }

  IconData _accountIcon(AccountType type) => switch (type) {
        AccountType.bank => Icons.account_balance,
        AccountType.creditCard => Icons.credit_card,
        AccountType.cash => Icons.money,
        AccountType.wallet => Icons.account_balance_wallet,
      };

  String _typeLabel(AccountType type) => switch (type) {
        AccountType.bank => 'Bank',
        AccountType.creditCard => 'Credit Card',
        AccountType.cash => 'Cash',
        AccountType.wallet => 'Wallet',
      };
}

class _AddAccountButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/add-account'),
      child: Container(
        width: 120,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.divider, width: 2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_circle_outline, color: AppColors.primary, size: 32),
            SizedBox(height: 8),
            Text('Add Account', style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _AddAccountPrompt extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/add-account'),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: const [
              Icon(Icons.add_circle_outline, color: AppColors.primary, size: 32),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Add your first account', style: TextStyle(fontWeight: FontWeight.w600)),
                    Text('Bank, credit card, cash, or wallet', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
