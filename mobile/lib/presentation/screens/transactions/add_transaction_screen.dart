import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../domain/entities/transaction.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/category.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/account_provider.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../services/receipt_service.dart';
import 'receipt_scanner_screen.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _merchantCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  TransactionType _type = TransactionType.debit;
  Account? _selectedAccount;
  Category? _selectedCategory;
  DateTime _date = DateTime.now();
  bool _saving = false;
  List<Category> _categories = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _type = _tabController.index == 0 ? TransactionType.debit : TransactionType.credit;
        _selectedCategory = null;
      });
    });
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final cats = await CategoryRepository().getAll();
    setState(() => _categories = cats);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _amountCtrl.dispose();
    _descCtrl.dispose();
    _merchantCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedAccount == null) {
      _showError('Please select an account');
      return;
    }

    setState(() => _saving = true);
    final notifier = ref.read(transactionNotifierProvider.notifier);
    final result = await notifier.addTransaction(
      accountId: _selectedAccount!.id,
      categoryId: _selectedCategory?.id,
      type: _type,
      amount: double.parse(_amountCtrl.text),
      currency: AppConstants.defaultCurrency,
      description: _descCtrl.text.trim(),
      merchant: _merchantCtrl.text.trim().isEmpty ? null : _merchantCtrl.text.trim(),
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      transactionDate: _date,
    );

    setState(() => _saving = false);
    if (result != null && mounted) {
      ref.invalidate(recentTransactionsProvider);
      ref.invalidate(monthlySummaryProvider);
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaction added'), backgroundColor: AppColors.income),
      );
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.expense),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider).value ?? [];
    final filteredCats = _categories.where((c) {
      if (_type == TransactionType.debit) return c.type == CategoryType.expense;
      if (_type == TransactionType.credit) return c.type == CategoryType.income;
      return c.type == CategoryType.transfer;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Transaction'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.camera_alt_outlined),
            tooltip: 'Scan receipt',
            onPressed: _scanReceipt,
          ),
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [Tab(text: 'Expense'), Tab(text: 'Income')],
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Amount
            TextFormField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
              decoration: InputDecoration(
                prefixText: '${AppConstants.currencySymbol} ',
                prefixStyle: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: AppColors.textSecondary),
                hintText: '0.00',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Enter an amount';
                if (double.tryParse(v) == null) return 'Invalid amount';
                if (double.parse(v) <= 0) return 'Amount must be > 0';
                return null;
              },
            ),
            const Divider(),
            const SizedBox(height: 16),

            // Description
            TextFormField(
              controller: _descCtrl,
              decoration: const InputDecoration(
                labelText: 'Description *',
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 16),

            // Merchant
            TextFormField(
              controller: _merchantCtrl,
              decoration: const InputDecoration(
                labelText: 'Merchant (optional)',
                prefixIcon: Icon(Icons.storefront_outlined),
              ),
            ),
            const SizedBox(height: 16),

            // Account picker
            _PickerField(
              label: 'Account *',
              icon: Icons.account_balance_outlined,
              value: _selectedAccount?.name,
              onTap: () => _pickAccount(accounts),
            ),
            const SizedBox(height: 16),

            // Category picker
            _PickerField(
              label: 'Category',
              icon: Icons.category_outlined,
              value: _selectedCategory?.name,
              onTap: filteredCats.isEmpty ? null : () => _pickCategory(filteredCats),
            ),
            const SizedBox(height: 16),

            // Date picker
            _PickerField(
              label: 'Date',
              icon: Icons.calendar_today_outlined,
              value: DateFormat('MMM d, yyyy • h:mm a').format(_date),
              onTap: _pickDate,
            ),
            const SizedBox(height: 16),

            // Notes
            TextFormField(
              controller: _notesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                prefixIcon: Icon(Icons.notes_rounded),
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAccount(List<Account> accounts) async {
    final picked = await showModalBottomSheet<Account>(
      context: context,
      builder: (_) => _AccountPicker(accounts: accounts),
    );
    if (picked != null) setState(() => _selectedAccount = picked);
  }

  Future<void> _pickCategory(List<Category> cats) async {
    final picked = await showModalBottomSheet<Category>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CategoryPicker(categories: cats),
    );
    if (picked != null) setState(() => _selectedCategory = picked);
  }

  Future<void> _scanReceipt() async {
    final data = await Navigator.push<ReceiptData>(
      context,
      MaterialPageRoute(
        builder: (_) => const ReceiptScannerScreen(),
        fullscreenDialog: true,
      ),
    );
    if (data == null || !mounted) return;
    setState(() {
      _amountCtrl.text = data.amount.toStringAsFixed(2);
      _descCtrl.text = data.description;
      _merchantCtrl.text = data.merchant ?? '';
      _date = data.date;
      _type = TransactionType.debit;
      _tabController.animateTo(0);
    });
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_date));
    if (time != null) {
      setState(() => _date = DateTime(date.year, date.month, date.day, time.hour, time.minute));
    }
  }
}

class _PickerField extends StatelessWidget {
  final String label;
  final IconData icon;
  final String? value;
  final VoidCallback? onTap;

  const _PickerField({required this.label, required this.icon, this.value, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.backgroundLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value ?? label,
                style: TextStyle(
                  fontSize: 15,
                  color: value != null ? AppColors.textPrimary : AppColors.textHint,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }
}

class _AccountPicker extends StatelessWidget {
  final List<Account> accounts;
  const _AccountPicker({required this.accounts});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Select Account', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          if (accounts.isEmpty)
            const Center(child: Text('No accounts. Add one first.'))
          else
            ...accounts.map((a) => ListTile(
                  leading: const Icon(Icons.account_balance_outlined),
                  title: Text(a.name),
                  subtitle: Text(a.institution ?? ''),
                  onTap: () => Navigator.pop(context, a),
                )),
        ],
      ),
    );
  }
}

class _CategoryPicker extends StatelessWidget {
  final List<Category> categories;
  const _CategoryPicker({required this.categories});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      expand: false,
      builder: (_, ctrl) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Category', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.builder(
                controller: ctrl,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.1,
                ),
                itemCount: categories.length,
                itemBuilder: (_, i) {
                  final cat = categories[i];
                  final color = _parseColor(cat.color);
                  return GestureDetector(
                    onTap: () => Navigator.pop(context, cat),
                    child: Container(
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: color.withOpacity(0.3)),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.category_outlined, color: color, size: 28),
                          const SizedBox(height: 6),
                          Text(
                            cat.name,
                            style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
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
}
