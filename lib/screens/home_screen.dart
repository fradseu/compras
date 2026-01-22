import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/shopping_list_provider.dart';
import '../widgets/product_card.dart';
import '../widgets/search_bar_widget.dart';
import '../models/product.dart';
import '../models/category.dart' as category_model;
import '../widgets/main_drawer.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: 'R\$',
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      drawer: const MainDrawer(),
      appBar: AppBar(
        title: const Text(
          'Minha Lista',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          const SearchBarWidget(),
          Expanded(
            child: Consumer<ShoppingListProvider>(
              builder: (context, provider, child) {
                if (!provider.isInitialized) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (provider.products.isEmpty) {
                  return Center(
                    child: Text(
                      'Sua lista está vazia',
                      style: TextStyle(color: Colors.grey[600], fontSize: 18),
                    ),
                  );
                }

                // Prepare flattened list
                final List<dynamic> flattenedItems = [];

                // Optimization: Pre-calculate counts/existence instead of full map if possible,
                // but grouping is necessary for the UI.
                for (var category in provider.categories) {
                  final catProducts = provider.products
                      .where(
                        (p) =>
                            p.categoryId == category.id &&
                            (p.desiredQuantity > 0 || p.isChecked),
                      )
                      .toList();

                  if (catProducts.isNotEmpty) {
                    flattenedItems.add(category);
                    flattenedItems.addAll(catProducts);
                  }
                }

                final others = provider.products
                    .where(
                      (p) =>
                          (p.categoryId == null ||
                              !provider.categories.any(
                                (c) => c.id == p.categoryId,
                              )) &&
                          (p.desiredQuantity > 0 || p.isChecked),
                    )
                    .toList();

                if (others.isNotEmpty) {
                  flattenedItems.add('Outros');
                  flattenedItems.addAll(others);
                }

                if (flattenedItems.isNotEmpty) {
                  flattenedItems.add(const SizedBox(height: 20));
                  if (provider.products.any((p) => p.isChecked)) {
                    flattenedItems.add('finalize_button');
                  }
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 20),
                  itemCount: flattenedItems.length,
                  itemBuilder: (context, index) {
                    final item = flattenedItems[index];

                    if (item is Product) {
                      return ProductCard(
                        key: ValueKey(item.id ?? item.name),
                        product: item,
                      );
                    } else if (item is category_model.Category) {
                      return _buildCategoryHeader(
                        context,
                        item.name,
                        item.color,
                      );
                    } else if (item is String) {
                      if (item == 'finalize_button') {
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: FilledButton.icon(
                            onPressed: () =>
                                _showFinalizeDialog(context, provider),
                            icon: const Icon(Icons.check),
                            label: const Text('Finalizar'),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.green,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        );
                      }
                      return _buildCategoryHeader(context, item, Colors.grey);
                    } else if (item is SizedBox) {
                      return item;
                    }
                    return const SizedBox.shrink();
                  },
                );
              },
            ),
          ),
          Consumer<ShoppingListProvider>(
            builder: (context, provider, child) {
              return Container(
                padding: const EdgeInsets.all(16),
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  InkWell(
                                    onTap: () =>
                                        _showBudgetDialog(context, provider),
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).primaryColor
                                            .withAlpha(
                                              (0.1 * 255).toInt(),
                                            ), // 10% de opacidade
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        Icons.calculate_outlined,
                                        color: Theme.of(context).primaryColor,
                                        size: 24,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Orçamento',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blueGrey[700],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                currencyFormat.format(provider.budget),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Disponível: ${currencyFormat.format(provider.availableBudget)}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: provider.availableBudget < 0
                                      ? Colors.red
                                      : Colors.green[700],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Planejado: ${currencyFormat.format(provider.plannedTotalPrice)}',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 8),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 400),
                              transitionBuilder: (child, animation) =>
                                  ScaleTransition(
                                    scale: animation,
                                    child: child,
                                  ),
                              child: Text(
                                'Total: ${currencyFormat.format(provider.totalPrice)}',
                                key: ValueKey(provider.totalPrice),
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).primaryColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryHeader(BuildContext context, String title, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: color.withAlpha((0.1 * 255).toInt()), // 10% de opacidade
      child: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: color,
          fontSize: 16,
        ),
      ),
    );
  }

  void _showBudgetDialog(BuildContext context, ShoppingListProvider provider) {
    final controller = TextEditingController(
      text: provider.budget.toStringAsFixed(2).replaceAll('.', ','),
    );
    final focusNode = FocusNode();

    void onPriceChanged() {
      String text = controller.text;
      if (focusNode.hasFocus && text.isEmpty) return;
      String digits = text.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.isEmpty) digits = '0';
      double value = int.parse(digits) / 100;
      String newText = value.toStringAsFixed(2).replaceAll('.', ',');
      if (newText != text) {
        controller.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: newText.length),
        );
      }
    }

    controller.addListener(onPriceChanged);

    focusNode.addListener(() {
      if (focusNode.hasFocus && controller.text == '0,00') {
        controller.clear();
      } else if (!focusNode.hasFocus && controller.text.isEmpty) {
        controller.text = '0,00';
      }
    });

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Definir Orçamento'),
        content: TextField(
          controller: controller,
          focusNode: focusNode,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Valor disponível (R\$)',
            hintText: '0,00',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCELAR'),
          ),
          ElevatedButton(
            onPressed: () {
              final text = controller.text.replaceAll(',', '.');
              final val = double.tryParse(text) ?? 0.0;
              provider.setBudget(val);
              Navigator.pop(context);
            },
            child: const Text('SALVAR'),
          ),
        ],
      ),
    ).then((_) {
      controller.removeListener(onPriceChanged);
      focusNode.dispose();
      controller.dispose();
    });
  }

  void _showFinalizeDialog(
    BuildContext context,
    ShoppingListProvider provider,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Finalizar Compras?'),
        content: const Text(
          'Isso limpará sua lista atual. Os itens serão mantidos no histórico.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              provider.clearList();
              Navigator.pop(context);
            },
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
  }
}
