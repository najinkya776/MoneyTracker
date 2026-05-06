import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../domain/entities/transaction.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../widgets/amount_display.dart';

class RecentTransactionsList extends StatelessWidget {
  final List<Transaction> transactions;
  const RecentTransactionsList({super.key, required this.transactions});

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.receipt_long_outlined, size: 48, color: AppColors.textHint),
              SizedBox(height: 12),
              Text('No transactions yet', style: TextStyle(color: AppColors.textSecondary)),
              SizedBox(height: 4),
              Text('Tap + to add your first transaction',
                  style: TextStyle(color: AppColors.textHint, fontSize: 12)),
            ],
          ),
        ),
      );
    }

    return Column(
      children: transactions
          .map((t) => TransactionTile(transaction: t))
          .toList(),
    );
  }
}

class TransactionTile extends StatelessWidget {
  final Transaction transaction;
  const TransactionTile({super.key, required this.transaction});

  @override
  Widget build(BuildContext context) {
    final isExpense = transaction.type == TransactionType.debit;
    final isTransfer = transaction.type == TransactionType.transfer;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => context.push('/transaction/${transaction.id}'),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isTransfer
                      ? AppColors.transfer.withOpacity(0.1)
                      : isExpense
                          ? AppColors.expense.withOpacity(0.1)
                          : AppColors.income.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isTransfer
                      ? Icons.swap_horiz_rounded
                      : isExpense
                          ? Icons.arrow_upward_rounded
                          : Icons.arrow_downward_rounded,
                  color: isTransfer
                      ? AppColors.transfer
                      : isExpense
                          ? AppColors.expense
                          : AppColors.income,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.merchant ?? transaction.description,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormat('MMM d, h:mm a').format(transaction.transactionDate),
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AmountDisplay(
                    amount: transaction.amount,
                    isExpense: isExpense,
                    fontSize: 15,
                  ),
                  const SizedBox(height: 2),
                  _SourceBadge(source: transaction.source),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceBadge extends StatelessWidget {
  final TransactionSource source;
  const _SourceBadge({required this.source});

  @override
  Widget build(BuildContext context) {
    if (source == TransactionSource.manual) return const SizedBox();
    final (label, color) = switch (source) {
      TransactionSource.gmail => ('Gmail', Colors.red),
      TransactionSource.sms => ('SMS', Colors.green),
      TransactionSource.receipt => ('Receipt', Colors.orange),
      _ => ('Manual', Colors.grey),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(label, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)),
    );
  }
}
