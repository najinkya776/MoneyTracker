import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../domain/entities/account.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../providers/account_provider.dart';

class AddAccountScreen extends ConsumerStatefulWidget {
  const AddAccountScreen({super.key});

  @override
  ConsumerState<AddAccountScreen> createState() => _AddAccountScreenState();
}

class _AddAccountScreenState extends ConsumerState<AddAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _institutionCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController(text: '0');
  AccountType _type = AccountType.bank;
  String _selectedColor = '#6C63FF';
  bool _saving = false;

  static const _accountTypes = [
    (AccountType.bank, Icons.account_balance, 'Bank Account'),
    (AccountType.creditCard, Icons.credit_card, 'Credit Card'),
    (AccountType.cash, Icons.money, 'Cash'),
    (AccountType.wallet, Icons.account_balance_wallet, 'Digital Wallet'),
  ];

  static const _colorOptions = [
    '#6C63FF', '#2ECC71', '#E74C3C', '#F39C12',
    '#3498DB', '#9B59B6', '#1ABC9C', '#E67E22',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _institutionCtrl.dispose();
    _balanceCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final account = await ref.read(accountNotifierProvider.notifier).addAccount(
      name: _nameCtrl.text.trim(),
      type: _type,
      institution: _institutionCtrl.text.trim().isEmpty ? null : _institutionCtrl.text.trim(),
      currency: AppConstants.defaultCurrency,
      initialBalance: double.tryParse(_balanceCtrl.text) ?? 0,
      color: _selectedColor,
    );

    setState(() => _saving = false);
    if (account != null && mounted) {
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account added'), backgroundColor: AppColors.income),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Account'),
        leading: IconButton(icon: const Icon(Icons.close), onPressed: () => context.pop()),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Account type selector
            const Text('Account Type', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 2.5,
              children: _accountTypes.map((t) {
                final (type, icon, label) = t;
                final selected = _type == type;
                return GestureDetector(
                  onTap: () => setState(() => _type = type),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primaryLight : AppColors.backgroundLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.divider,
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(icon, size: 20, color: selected ? AppColors.primary : AppColors.textSecondary),
                        const SizedBox(width: 8),
                        Text(label, style: TextStyle(
                          fontSize: 13,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                          color: selected ? AppColors.primary : AppColors.textPrimary,
                        )),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // Name
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Account Name *',
                prefixIcon: Icon(Icons.label_outline),
                hintText: 'e.g., HDFC Savings',
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 16),

            // Institution
            TextFormField(
              controller: _institutionCtrl,
              decoration: const InputDecoration(
                labelText: 'Bank / Institution (optional)',
                prefixIcon: Icon(Icons.account_balance_outlined),
                hintText: 'e.g., HDFC Bank',
              ),
            ),
            const SizedBox(height: 16),

            // Starting balance
            TextFormField(
              controller: _balanceCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Current Balance',
                prefixIcon: Icon(Icons.currency_rupee),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return null;
                if (double.tryParse(v) == null) return 'Invalid amount';
                return null;
              },
            ),
            const SizedBox(height: 24),

            // Color selector
            const Text('Color', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              children: _colorOptions.map((hex) {
                final color = Color(int.parse(hex.replaceFirst('#', '0xFF')));
                final selected = _selectedColor == hex;
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = hex),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: selected ? Border.all(color: Colors.black, width: 3) : null,
                    ),
                    child: selected ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
