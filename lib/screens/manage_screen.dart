// Management Screen for Products and Categories
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/shopping_list_provider.dart';
import '../models/product.dart' as model;
import '../models/category.dart' as model_cat;
import '../widgets/custom_header.dart';

class ManageScreen extends StatelessWidget {
  final int initialIndex;
  const ManageScreen({super.key, this.initialIndex = 0});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: initialIndex,
      child: Scaffold(
        body: Column(
          children: [
            const CustomHeader(title: 'Gerenciar'),
            const TabBar(
              tabs: [
                Tab(icon: Icon(Icons.list), text: 'Produtos'),
                Tab(icon: Icon(Icons.category), text: 'Categorias'),
              ],
              labelColor: Color(0xFF6750A4),
              indicatorColor: Color(0xFF6750A4),
            ),
            const Expanded(
              child: TabBarView(
                children: [
                  ProductManagementScreen(),
                  CategoryManagementScreen(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- Product Management Screen ----------------
class ProductManagementScreen extends StatelessWidget {
  const ProductManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ShoppingListProvider>(context);

    // Group products by category
    final List<dynamic> groupedItems = [];

    for (var category in provider.categories) {
      final catProducts = provider.catalogProducts
          .where((p) => p.categoryId == category.id)
          .toList();

      if (catProducts.isNotEmpty) {
        groupedItems.add(category);
        groupedItems.addAll(catProducts);
      }
    }

    // Add uncategorized products
    final uncategorized = provider.catalogProducts
        .where(
          (p) =>
              p.categoryId == null ||
              !provider.categories.any((c) => c.id == p.categoryId),
        )
        .toList();

    if (uncategorized.isNotEmpty) {
      groupedItems.add('Sem grupo');
      groupedItems.addAll(uncategorized);
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // If used inside ManageScreen (tabs), we don't want a double header.
          // But MainScreen uses it directly.
          if (ModalRoute.of(context)?.settings.name != 'ManageScreen')
            const CustomHeader(title: 'Produtos'),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 100),
              itemCount: groupedItems.length,
              itemBuilder: (context, index) {
                final item = groupedItems[index];

                if (item is model_cat.Category) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    color: item.color.withValues(alpha: 0.1),
                    child: Text(
                      item.name,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: item.color,
                        fontSize: 16,
                      ),
                    ),
                  );
                }

                if (item is String) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    color: Colors.grey.withValues(alpha: 0.1),
                    child: Text(
                      item,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                        fontSize: 16,
                      ),
                    ),
                  );
                }

                if (item is model.Product) {
                  final product = item;
                  final category = provider.categories.firstWhere(
                    (c) => c.id == product.categoryId,
                    orElse: () => model_cat.Category(
                      id: 'uncategorized',
                      name: 'Sem Categoria',
                      colorValue: 0xFFCCCCCC,
                    ),
                  );

                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: category.color,
                      radius: 12,
                    ),
                    title: Text(product.name),
                    subtitle: Text(
                      'Preço: R\$${product.unitPrice.toStringAsFixed(2)} | Qtd: ${product.desiredQuantity}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.edit,
                            color: Color(0xFF6750A4),
                          ),
                          onPressed: () =>
                              showAddDialog(context, product: product),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete,
                            color: Colors.redAccent,
                          ),
                          onPressed: () async {
                            if (product.id != null) {
                              await provider.deleteFromCatalog(product.id!);
                            }
                          },
                        ),
                      ],
                    ),
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }

  void showAddDialog(BuildContext context, {model.Product? product}) {
    final provider = Provider.of<ShoppingListProvider>(context, listen: false);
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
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
            FilledButton(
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
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF6750A4),
              ),
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    );
  }
}

// ---------------- Category Management Screen ----------------
class CategoryManagementScreen extends StatelessWidget {
  const CategoryManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ShoppingListProvider>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          if (ModalRoute.of(context)?.settings.name != 'ManageScreen')
            const CustomHeader(title: 'Categorias'),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 100),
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
                        icon: const Icon(Icons.edit, color: Color(0xFF6750A4)),
                        onPressed: () =>
                            showAddDialog(context, category: category),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent),
                        onPressed: () async {
                          await provider.deleteCategory(category.id);
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void showAddDialog(BuildContext context, {model_cat.Category? category}) {
    final provider = Provider.of<ShoppingListProvider>(context, listen: false);
    final isNew = category == null;
    final nameController = TextEditingController(text: category?.name ?? '');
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
    Color selectedColor = category?.color ?? Colors.green;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Text(isNew ? 'Nova Categoria' : 'Editar Categoria'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Nome'),
                    textCapitalization: TextCapitalization.sentences,
                  ),
                  const SizedBox(height: 16),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Escolha a cor:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: colorOptions.map((color) {
                      final isSelected = color.value == selectedColor.value;
                      return GestureDetector(
                        onTap: () => setState(() => selectedColor = color),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(color: Colors.black45, width: 3)
                                : Border.all(color: Colors.black12),
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 20,
                                )
                              : null,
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
                FilledButton(
                  onPressed: () async {
                    if (isNew) {
                      await provider.addCategory(
                        nameController.text,
                        selectedColor.toARGB32(),
                      );
                    } else {
                      await provider.updateCategory(
                        model_cat.Category(
                          id: category.id,
                          name: nameController.text,
                          colorValue: selectedColor.toARGB32(),
                        ),
                      );
                    }
                    if (context.mounted) Navigator.pop(context);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF6750A4),
                  ),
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
