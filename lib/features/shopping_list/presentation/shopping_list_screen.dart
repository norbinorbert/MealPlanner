import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/components/error_view.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/dimensions.dart';
import '../../../core/theme/typography.dart';
import '../domain/shopping_item.dart';
import 'shopping_list_providers.dart';

/// The shopping list: check entries off, add your own, remove what you do
/// not need.
class ShoppingListScreen extends ConsumerWidget {
  const ShoppingListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(shoppingListProvider);
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.contentPaddingLarge,
              AppDimensions.contentPaddingLarge,
              AppDimensions.contentPadding,
              AppDimensions.contentPaddingSmall,
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Shopping List', style: AppTypography.title),
                ),
                TextButton.icon(
                  onPressed: () => _addItem(context, ref),
                  icon: const Icon(Icons.add),
                  label: const Text('Add item'),
                ),
              ],
            ),
          ),
          Expanded(
            child: items.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => ErrorView(
                message: 'Could not load the shopping list.',
                onRetry: () => ref.invalidate(shoppingListProvider),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(
                        AppDimensions.contentPaddingLarge,
                      ),
                      child: Text(
                        'Your shopping list is empty. Add items here, or '
                        'add the ingredients of a meal plan from the Meal '
                        'Plan tab.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.only(
                    bottom: AppDimensions.contentPadding,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _ShoppingItemTile(
                      key: ValueKey(item.id),
                      item: item,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addItem(BuildContext context, WidgetRef ref) async {
    final item = await showDialog<ShoppingItemDraft>(
      context: context,
      builder: (context) => const _AddItemDialog(),
    );
    if (item != null) {
      await ref.read(shoppingListProvider.notifier).addItem(item);
    }
  }
}

class _ShoppingItemTile extends ConsumerWidget {
  const _ShoppingItemTile({super.key, required this.item});

  final ShoppingItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(shoppingListProvider.notifier);
    final quantity = item.quantityLabel;
    return CheckboxListTile(
      value: item.isPurchased,
      onChanged: (isPurchased) {
        notifier.setPurchased(item, isPurchased: isPurchased ?? false);
      },
      controlAffinity: ListTileControlAffinity.leading,
      activeColor: AppColors.accent,
      contentPadding: const EdgeInsets.only(
        left: AppDimensions.contentPaddingSmall,
        right: AppDimensions.contentPaddingSmall,
      ),
      title: Text(
        item.name,
        style: item.isPurchased
            ? AppTypography.bodyLarge.copyWith(
                color: AppColors.contentTertiary,
                decoration: TextDecoration.lineThrough,
              )
            : AppTypography.bodyLarge,
      ),
      subtitle: quantity.isEmpty ? null : Text(quantity),
      secondary: IconButton(
        tooltip: 'Remove ${item.name}',
        icon: const Icon(Icons.delete_outline),
        onPressed: () => notifier.remove(item),
      ),
    );
  }
}

/// Asks for the name and, optionally, the quantity of a new entry.
///
/// Closes with a [ShoppingItemDraft], or with nothing when cancelled.
class _AddItemDialog extends StatefulWidget {
  const _AddItemDialog();

  @override
  State<_AddItemDialog> createState() => _AddItemDialogState();
}

class _AddItemDialogState extends State<_AddItemDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _unitController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add item'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppDimensions.itemSpacingMedium,
          children: [
            TextFormField(
              controller: _nameController,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Item'),
              validator: (value) {
                return value == null || value.trim().isEmpty
                    ? 'Enter a name'
                    : null;
              },
            ),
            Row(
              spacing: AppDimensions.itemSpacingMedium,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: AppDimensions.quantityFieldWidth,
                  child: TextFormField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Amount'),
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      return text.isEmpty || _parseAmount(text) != null
                          ? null
                          : 'Not a number';
                    },
                  ),
                ),
                Expanded(
                  child: TextFormField(
                    controller: _unitController,
                    decoration: const InputDecoration(
                      labelText: 'Unit',
                      hintText: 'g, ml, pieces',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _submit, child: const Text('Add')),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    Navigator.of(context).pop(
      ShoppingItemDraft(
        name: _nameController.text.trim(),
        amount: _parseAmount(_amountController.text.trim()),
        unit: _unitController.text.trim(),
      ),
    );
  }

  /// A positive number, accepting a decimal comma; otherwise `null`.
  double? _parseAmount(String text) {
    final amount = double.tryParse(text.replaceFirst(',', '.'));
    return amount != null && amount > 0 ? amount : null;
  }
}
