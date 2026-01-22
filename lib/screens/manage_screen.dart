// Management Screen for Products and Categories
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/shopping_list_provider.dart';
import '../models/product.dart' as model;
import '../models/category.dart' as model_cat;
import '../widgets/main_drawer.dart';

class ManageScreen extends StatelessWidget {
  final int initialIndex;
  const ManageScreen({super.key, this.initialIndex = 0});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: initialIndex,
      child: Scaffold(
        drawer: const MainDrawer(),
        appBar: AppBar(
          title: const Text('Gerenciar'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.list), text: 'Produtos'),
              Tab(icon: Icon(Icons.category), text: 'Categorias'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [_ProductManagementTab(), _CategoryManagementTab()],
        ),
      ),
    );
  }
}

// ---------------- Product Management Tab ----------------
class _ProductManagementTab extends StatelessWidget {
  const _ProductManagementTab();

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ShoppingListProvider>(context);

    return Scaffold(
      body: ListView.builder(
        itemCount: provider.catalogProducts.length,
        itemBuilder: (context, index) {
          final product = provider.catalogProducts[index];
          final category = provider.categories.firstWhere(
            (c) => c.id == product.categoryId,
            orElse: () => model_cat.Category(
              id: 'uncategorized',
              name: 'Sem Categoria',
              colorValue: 0xFFCCCCCC,
            ),
          );

          return ListTile(
            leading: CircleAvatar(backgroundColor: category.color, radius: 12),
            title: Text(product.name),
            subtitle: Text(
              'Preço: R\$${product.unitPrice.toStringAsFixed(2)} | Desejada: ${product.desiredQuantity} | Comprada: ${product.purchasedQuantity}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () =>
                      _showProductDialog(context, provider, product: product),
                ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () async {
                    if (product.id != null) {
                      await provider.deleteFromCatalog(product.id!);
                    }
                  },
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showProductDialog(context, provider),
        tooltip: 'Adicionar Produto',
        child: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  void _showProductDialog(
    BuildContext context,
    ShoppingListProvider provider, {
    model.Product? product,
  }) {
    final isNew = product == null;
    final nameController = TextEditingController(text: product?.name ?? '');
    final initialPriceNum = product?.unitPrice ?? 0.0;
    final initialPriceText = initialPriceNum
        .toStringAsFixed(2)
        .replaceAll('.', ',');
    final priceController = TextEditingController(text: initialPriceText);
    final priceFocusNode = FocusNode();

    void onPriceChanged() {
      String text = priceController.text;
      if (priceFocusNode.hasFocus && text.isEmpty) return;
      String digits = text.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.isEmpty) digits = '0';
      double value = int.parse(digits) / 100;
      String newText = value.toStringAsFixed(2).replaceAll('.', ',');
      if (newText != text) {
        priceController.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: newText.length),
        );
      }
    }

    priceController.addListener(onPriceChanged);
    priceFocusNode.addListener(() {
      if (priceFocusNode.hasFocus && priceController.text == '0,00') {
        priceController.clear();
      } else if (!priceFocusNode.hasFocus && priceController.text.isEmpty) {
        priceController.text = '0,00';
      }
    });

    final desiredController = TextEditingController(
      text: product?.desiredQuantity.toString() ?? '1',
    );
    final purchasedController = TextEditingController(
      text: product?.purchasedQuantity.toString() ?? '0',
    );
    String? selectedCategoryId = product?.categoryId;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isNew ? 'Novo Produto' : 'Editar Produto'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Nome'),
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: priceController,
                  focusNode: priceFocusNode,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Preço unitário (R\$)',
                    hintText: '0,00',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: desiredController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Qtd Desejada',
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextField(
                        controller: purchasedController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Qtd Comprada',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Categoria',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedCategoryId,
                  items:
                      provider.categories
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Row(
                                children: [
                                  Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: c.color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(c.name),
                                ],
                              ),
                            ),
                          )
                          .toList()
                        ..insert(
                          0,
                          const DropdownMenuItem(
                            value: null,
                            child: Text('Sem Categoria'),
                          ),
                        ),
                  onChanged: (value) => selectedCategoryId = value,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                priceController.removeListener(onPriceChanged);
                priceFocusNode.dispose();
                Navigator.pop(context);
              },
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final priceText = priceController.text.replaceAll(',', '.');
                final newProduct = model.Product(
                  id: product?.id,
                  name: nameController.text,
                  unitPrice: double.tryParse(priceText) ?? 0.0,
                  desiredQuantity: int.tryParse(desiredController.text) ?? 1,
                  purchasedQuantity:
                      int.tryParse(purchasedController.text) ?? 0,
                  isChecked: product?.isChecked ?? false,
                  categoryId: selectedCategoryId,
                );
                await provider.saveToCatalog(newProduct);
                priceController.removeListener(onPriceChanged);
                priceFocusNode.dispose();
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    );
  }
}

// ---------------- Category Management Tab ----------------
class _CategoryManagementTab extends StatelessWidget {
  const _CategoryManagementTab();

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ShoppingListProvider>(context);

    return Scaffold(
      body: ListView.builder(
        itemCount: provider.categories.length,
        itemBuilder: (context, index) {
          final category = provider.categories[index];
          return ListTile(
            leading: CircleAvatar(backgroundColor: category.color),
            title: Text(category.name),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => _showCategoryDialog(
                    context,
                    provider,
                    category: category,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () async {
                    await provider.deleteCategory(category.id);
                  },
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCategoryDialog(context, provider),
        child: const Icon(Icons.add),
        tooltip: 'Adicionar Categoria',
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  void _showCategoryDialog(
    BuildContext context,
    ShoppingListProvider provider, {
    model_cat.Category? category,
  }) {
    final isNew = category == null;
    final nameController = TextEditingController(text: category?.name ?? '');

    // Lista de cores sugeridas (10 cores)
    final List<Color> colorOptions = [
      Colors.red,
      Colors.pink,
      Colors.purple,
      Colors.deepPurple,
      Colors.blue,
      Colors.cyan,
      Colors.green,
      Colors.lime,
      Colors.orange,
      Colors.brown,
    ];

    // Cor inicial selecionada
    Color selectedColor = category?.color ?? Colors.green;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(isNew ? 'Nova Categoria' : 'Editar Categoria'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Nome'),
                  ),
                  const SizedBox(height: 16),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Escolha a cor:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: colorOptions.map((color) {
                      final isSelected = color == selectedColor;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedColor = color;
                          });
                        },
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(color: Colors.black, width: 2)
                                : null,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final colorValue = selectedColor.value;
                    if (isNew) {
                      await provider.addCategory(
                        nameController.text,
                        colorValue,
                      );
                    } else {
                      final updated = model_cat.Category(
                        id: category.id,
                        name: nameController.text,
                        colorValue: colorValue,
                      );
                      await provider.updateCategory(updated);
                    }
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Salvar'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
