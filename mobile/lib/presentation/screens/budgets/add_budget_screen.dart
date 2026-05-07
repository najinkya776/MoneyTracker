import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../domain/entities/budget.dart';
import '../../../domain/entities/category.dart';
import '../../providers/budget_provider.dart';
import '../../../data/repositories/category_repository.dart';

class AddBudgetScreen extends ConsumerStatefulWidget {
  final Budget? existing;
  const AddBudgetScreen({super.key, this.existing});

  @override
  ConsumerState<AddBudgetScreen> createState() => _AddBudgetScreenState();
}

class _AddBudgetScreenState extends ConsumerState<AddBudgetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();

  List<Category> _categories = [];
  String? _selectedCategoryId;
  BudgetPeriod _period = BudgetPeriod.monthly;
  double _alertPercent = 80;
  bool _rollover = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    if (widget.existing != null) {
      final b = widget.existing!;
      _amountController.text = b.amount.toStringAsFixed(0);
      _selectedCategoryId = b.categoryId;
      _period = b.period;
      _alertPercent = b.alertAtPercent.toDouble();
      _rollover = b.rollover;
    }
  }

  Future<void> _loadCategories() async {
    final cats = await CategoryRepository().getByType(CategoryType.expense);
    if (mounted) setState(() => _categories = cats);
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category')),
      );
      return;
    }
    setState(() => _submitting = true);
    final notifier = ref.read(budgetNotifierProvider.notifier);
    bool ok;

    if (widget.existing == null) {
      ok = await notifier.create(
        categoryId: _selectedCategoryId!,
        amount: double.parse(_amountController.text),
        period: _period,
        alertAtPercent: _alertPercent.round(),
        rollover: _rollover,
      );
    } else {
      ok = await notifier.update(widget.existing!.copyWith(
        categoryId: _selectedCategoryId!,
        amount: double.parse(_amountController.text),
        period: _period,
        alertAtPercent: _alertPercent.round(),
        rollover: _rollover,
      ));
    }

    if (mounted) {
      setState(() => _submitting = false);
      if (ok) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Budget' : 'Set Budget'),
        actions: [
          TextButton(
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Category picker
            const Text('Category', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 10),
            _CategoryGrid(
              categories: _categories,
              selected: _selectedCategoryId,
              onSelect: (id) => setState(() => _selectedCategoryId = id),
            ),
            const SizedBox(height: 24),

            // Amount
            const Text('Monthly Limit', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 10),
            TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: false),
              decoration: const InputDecoration(
                prefixText: '₹  ',
                hintText: '0',
                border: OutlineInputBorder(),
              ),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Enter an amount';
                final n = double.tryParse(v);
                if (n == null || n <= 0) return 'Enter a valid amount';
                return null;
              },
            ),
            const SizedBox(height: 24),

            // Period
            const Text('Period', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 10),
            _PeriodSelector(
              selected: _period,
              onSelect: (p) => setState(() => _period = p),
            ),
            const SizedBox(height: 24),

            // Alert threshold
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Alert at', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                Text('${_alertPercent.round()}%',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        fontSize: 14)),
              ],
            ),
            Slider(
              value: _alertPercent,
              min: 50,
              max: 100,
              divisions: 10,
              activeColor: AppColors.primary,
              onChanged: (v) => setState(() => _alertPercent = v),
            ),
            const SizedBox(height: 8),

            // Rollover toggle
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Roll over unspent amount',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: const Text('Add unused budget to next period',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              value: _rollover,
              activeColor: AppColors.primary,
              onChanged: (v) => setState(() => _rollover = v),
            ),

            if (isEdit) ...[
              const SizedBox(height: 24),
              OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline, color: AppColors.expense),
                label: const Text('Delete Budget',
                    style: TextStyle(color: AppColors.expense)),
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Delete Budget?'),
                      content: const Text('This cannot be undone.'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancel')),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.expense),
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true && mounted) {
                    await ref
                        .read(budgetNotifierProvider.notifier)
                        .delete(widget.existing!.id);
                    if (mounted) Navigator.pop(context);
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  final List<Category> categories;
  final String? selected;
  final ValueChanged<String> onSelect;

  const _CategoryGrid(
      {required this.categories, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) {
      return const SizedBox(
          height: 48, child: Center(child: CircularProgressIndicator()));
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.85,
      ),
      itemCount: categories.length,
      itemBuilder: (_, i) {
        final cat = categories[i];
        final isSelected = cat.id == selected;
        final color = _hexColor(cat.color);
        return GestureDetector(
          onTap: () => onSelect(cat.id),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: isSelected ? color : color.withOpacity(0.12),
                  shape: BoxShape.circle,
                  border: isSelected
                      ? Border.all(color: color, width: 2.5)
                      : null,
                ),
                child: Icon(
                  _iconData(cat.icon),
                  color: isSelected ? Colors.white : color,
                  size: 22,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                cat.name,
                style: TextStyle(
                    fontSize: 10,
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.normal,
                    color: isSelected ? color : AppColors.textSecondary),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
      },
    );
  }

  static Color _hexColor(String hex) {
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppColors.primary;
    }
  }

  static IconData _iconData(String name) {
    const map = {
      'restaurant': Icons.restaurant,
      'local_grocery_store': Icons.local_grocery_store,
      'directions_bus': Icons.directions_bus,
      'local_gas_station': Icons.local_gas_station,
      'shopping_bag': Icons.shopping_bag,
      'movie': Icons.movie,
      'local_hospital': Icons.local_hospital,
      'bolt': Icons.bolt,
      'home': Icons.home,
      'school': Icons.school,
      'flight': Icons.flight,
      'security': Icons.security,
      'subscriptions': Icons.subscriptions,
      'face': Icons.face,
      'card_giftcard': Icons.card_giftcard,
      'more_horiz': Icons.more_horiz,
    };
    return map[name] ?? Icons.category;
  }
}

class _PeriodSelector extends StatelessWidget {
  final BudgetPeriod selected;
  final ValueChanged<BudgetPeriod> onSelect;

  const _PeriodSelector({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: BudgetPeriod.values.map((p) {
        final label = ['Monthly', 'Weekly', 'Custom'][p.index];
        final isSelected = p == selected;
        return Expanded(
          child: GestureDetector(
            onTap: () => onSelect(p),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.primary),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

extension on Budget {
  Budget copyWith({
    String? categoryId,
    double? amount,
    BudgetPeriod? period,
    int? alertAtPercent,
    bool? rollover,
  }) =>
      Budget(
        id: id,
        userId: userId,
        categoryId: categoryId ?? this.categoryId,
        accountId: accountId,
        amount: amount ?? this.amount,
        period: period ?? this.period,
        startDate: startDate,
        endDate: endDate,
        alertAtPercent: alertAtPercent ?? this.alertAtPercent,
        rollover: rollover ?? this.rollover,
        createdAt: createdAt,
      );
}
