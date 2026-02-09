import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/product.dart' as product_model;
import '../models/category.dart' as category_model;
import '../models/import_item.dart';
import 'dart:convert';
import '../services/database_service.dart';

class ShoppingListProvider with ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  final _uuid = const Uuid();
  List<product_model.Product> _products = [];
  List<product_model.Product> _catalogProducts = [];
  List<category_model.Category> _categories = [];
  double _totalPrice = 0.0;
  double _plannedTotalPrice = 0.0;
  double _budget = 0.0;
  bool _isInitialized = false;

  List<product_model.Product> get products => _products;
  List<product_model.Product> get catalogProducts => _catalogProducts;
  List<category_model.Category> get categories => _categories;
  double get totalPrice => _totalPrice; // Real total (checked items)
  double get plannedTotalPrice => _plannedTotalPrice; // All items
  double get budget => _budget;
  double get availableBudget => _budget - _totalPrice;
  bool get isInitialized => _isInitialized;

  int get totalItemsCount =>
      _products.where((p) => p.desiredQuantity > 0 || p.isChecked).length;
  int get checkedItemsCount => _products.where((p) => p.isChecked).length;

  // Search logic
  List<product_model.Product> _searchResults = [];
  List<product_model.Product> get searchResults => _searchResults;

  ShoppingListProvider() {
    _loadData();
  }

  Future<void> _loadData() async {
    await _loadCategories();
    await _loadProducts();
    await _loadCatalog();
    await _loadBudget();
    _isInitialized = true;
    notifyListeners();
  }

  String _normalizeName(String name) {
    return name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[àáâãäå]'), 'a')
        .replaceAll(RegExp(r'[èéêë]'), 'e')
        .replaceAll(RegExp(r'[ìíîï]'), 'i')
        .replaceAll(RegExp(r'[òóôõö]'), 'o')
        .replaceAll(RegExp(r'[ùúûü]'), 'u')
        .replaceAll(RegExp(r'[ç]'), 'c');
  }

  Future<void> _loadBudget() async {
    _budget = await _dbService.getBudget();
    notifyListeners();
  }

  Future<void> setBudget(double value) async {
    _budget = value;
    await _dbService.saveBudget(value);
    notifyListeners();
  }

  Future<void> _loadCategories() async {
    final cats = await _dbService.getAllCategories();
    _categories = cats;
    // Use default categories if empty?
    if (_categories.isEmpty) {
      await addCategory('Frutas, ovos e verduras', 0xFF4CAF50); // Green
      await addCategory('Mercearia', 0xFF795548); // Brown
      await addCategory('Higiene', 0xFF2196F3); // Blue
      // Reload
      _categories = await _dbService.getAllCategories();
    }
    notifyListeners();
  }

  Future<void> _loadProducts() async {
    _products = await _dbService.getShoppingList();
    _calculateTotals();
    notifyListeners();
  }

  Future<void> _loadCatalog() async {
    _catalogProducts = await _dbService.getAllProducts();
    notifyListeners();
  }

  void _calculateTotals() {
    _totalPrice = _products
        .where((p) => p.isChecked)
        .fold(
          0,
          (sum, item) => sum + (item.unitPrice * item.purchasedQuantity),
        );

    // For planned total, maybe use desiredQuantity * unitPrice? Or purchasedQuantity?
    // Usually valid price * desired.
    // If unitPrice is 0 (not bought yet/unknown), this might be 0.
    _plannedTotalPrice = _products.fold(
      0,
      (sum, item) => sum + (item.unitPrice * item.desiredQuantity),
    );
  }

  Future<void> search(String query) async {
    if (query.isEmpty) {
      _searchResults = [];
    } else {
      _searchResults = await _dbService.searchProducts(query);
    }
    notifyListeners();
  }

  Future<List<product_model.Product>> getSuggestions(String query) async {
    return await _dbService.searchProducts(query); // Master catalog search
  }

  Future<void> addProduct(
    product_model.Product product, {
    int? quantity,
  }) async {
    product_model.Product catalogProduct = product;

    // 1. Ensure product is in master catalog
    if (product.id == null) {
      // Check if item with same name exists in catalog to avoid duplicates
      final nameNorm = _normalizeName(product.name);
      final existing = _catalogProducts.where((p) {
        return _normalizeName(p.name) == nameNorm;
      }).toList();

      if (existing.isNotEmpty) {
        catalogProduct = existing.first;
      } else {
        final id = await _dbService.insertProduct(product);
        catalogProduct = product.copyWith(id: id);
        // FORCE reload catalog immediately so it's available for next search
        await _loadCatalog();
      }
    }

    // 2. Add to active shopping list (shoppingListBD)
    final existingInList = _products
        .where((p) => p.id == catalogProduct.id)
        .toList();

    product_model.Product productToAdd;
    if (existingInList.isNotEmpty) {
      final additionalQty =
          quantity ??
          (product.desiredQuantity > 0 ? product.desiredQuantity : 1);
      productToAdd = existingInList.first.copyWith(
        desiredQuantity: existingInList.first.desiredQuantity + additionalQty,
      );
    } else {
      productToAdd = catalogProduct.copyWith(
        desiredQuantity:
            quantity ??
            (product.desiredQuantity == 0 ? 1 : product.desiredQuantity),
      );
    }

    await _dbService.addToShoppingList(productToAdd);
    await _loadProducts();
    await _loadCatalog();
  }

  Future<void> addCategory(String name, int colorValue) async {
    final category = category_model.Category(
      id: _uuid.v4(),
      name: name,
      colorValue: colorValue,
    );
    await _dbService.saveCategory(category);
    await _loadCategories();
  }

  // Category CRUD operations
  Future<void> updateCategory(category_model.Category category) async {
    await _dbService.saveCategory(category);
    await _loadCategories();
  }

  Future<void> deleteCategory(String id) async {
    await _dbService.deleteCategory(id);
    await _loadCategories();
  }

  Future<void> updateProduct(product_model.Product product) async {
    await _dbService.updateShoppingListProduct(product);
    await _loadProducts();
  }

  Future<void> deleteProduct(int id) async {
    await _dbService.removeFromShoppingList(id);
    await _loadProducts();
  }

  // Master catalog management (used by ManageScreen)
  Future<void> saveToCatalog(product_model.Product product) async {
    if (product.id == null) {
      // Before inserting, double check name to avoid duplicates if user typed a name that exists
      final nameLower = product.name.trim().toLowerCase();
      final existing = _catalogProducts
          .where((p) => p.name.trim().toLowerCase() == nameLower)
          .toList();

      if (existing.isNotEmpty) {
        // Update existing instead?
        final toUpdate = product.copyWith(id: existing.first.id);
        await _dbService.updateProduct(toUpdate);

        // Also update in shopping list if it exists there
        final existsInList = _products.any((p) => p.id == existing.first.id);
        if (existsInList) {
          await _dbService.updateShoppingListProduct(toUpdate);
        }
      } else {
        await _dbService.insertProduct(product);
      }
    } else {
      // Update existing product in catalog
      await _dbService.updateProduct(product);

      // Also update in shopping list if it exists there
      final existsInList = _products.any((p) => p.id == product.id);
      if (existsInList) {
        await _dbService.updateShoppingListProduct(product);
      }
    }

    await _loadCatalog();
    await _loadProducts(); // Refresh shopping list to reflect changes
  }

  Future<int> saveToCatalogAndGetId(product_model.Product product) async {
    // Verifica se já existe
    final nameNorm = _normalizeName(product.name);
    final existing = _catalogProducts.where((p) {
      return _normalizeName(p.name) == nameNorm;
    }).toList();

    if (existing.isNotEmpty) {
      return existing.first.id!;
    }

    // Inserir no master
    final newId = await _dbService.insertProduct(product);
    await _loadCatalog(); // recarrega o catálogo
    return newId;
  }

  Future<void> deleteFromCatalog(int id) async {
    // Also remove from shopping list if present?
    // User didn't specify, but usually deletions in catalog mean "gone".
    await _dbService.deleteProduct(id);
    await _dbService.removeFromShoppingList(id);
    await _loadCatalog();
    await _loadProducts();
  }

  Future<void> clearSearch() async {
    _searchResults = [];
    notifyListeners();
  }

  // QR Code Export
  String exportListToJson() {
    final List<Map<String, dynamic>> data = [];

    // Header
    data.add({
      'appName': 'Lista de Compras',
      'key': '13012026',
      // 'createdAt': DateTime.now().toIso8601String(),
    });

    // Products (only items in the list with quantity > 0 or checked)
    for (var prod in _products) {
      if (prod.desiredQuantity > 0 || prod.isChecked) {
        // Buscar o nome da categoria se o produto tiver uma
        String? categoryName;
        if (prod.categoryId != null) {
          final category = _categories.firstWhere(
            (cat) => cat.id == prod.categoryId,
            orElse: () =>
                category_model.Category(id: '', name: '', colorValue: 0),
          );
          if (category.id.isNotEmpty) {
            categoryName = category.name;
          }
        }

        // Essential fields only
        final prodMap = <String, dynamic>{
          'name': prod.name,
          'desiredQuantity': prod.desiredQuantity,
          'category': categoryName, // Nome da categoria ou null
        };

        data.add(prodMap);
        print(
          'Exporting product to QR: ${prod.name} (Category: $categoryName)',
        );
      }
    }

    final jsonStr = jsonEncode(data);
    print('Generated QR JSON (${jsonStr.length} chars): $jsonStr');
    return jsonStr;
  }

  // QR Code Import
  Future<void> importListFromJson(
    String jsonString, {
    bool replaceCurrentList = false,
  }) async {
    print("Receiving JSON for import: $jsonString");
    try {
      final List<dynamic> data = jsonDecode(jsonString);
      print("Decoded JSON data: $data");

      if (data.isEmpty) throw Exception('Invalid JSON');
      final header = data.first as Map<String, dynamic>;

      if (header['appName'] != 'Lista de Compras' ||
          header['key'] != '13012026') {
        throw Exception('QR Code inválido ou incompatível.');
      }

      if (replaceCurrentList) {
        await clearList();
      }

      // Process Products
      for (var item in data.skip(1)) {
        // Novo formato: não tem 'type', apenas verifica se tem 'name' e 'desiredQuantity'
        if (item['name'] != null && item['desiredQuantity'] != null) {
          // Buscar categoria pelo nome se fornecido
          String? categoryId;
          if (item['category'] != null && item['category'] is String) {
            final categoryName = item['category'] as String;
            final matchingCategory = _categories.where(
              (cat) => _normalizeName(cat.name) == _normalizeName(categoryName),
            );

            if (matchingCategory.isNotEmpty) {
              categoryId = matchingCategory.first.id;
            } else {
              // Categoria não existe, criar uma nova com cor padrão
              final newCatId = _uuid.v4();
              final newCategory = category_model.Category(
                id: newCatId,
                name: categoryName,
                colorValue: 0xFF9E9E9E, // Cor cinza padrão
              );
              await _dbService.saveCategory(newCategory);
              await _loadCategories();
              categoryId = newCatId;
            }
          }

          // Create product model
          final product = product_model.Product(
            name: item['name'],
            unitPrice: (item['unitPrice'] as num?)?.toDouble() ?? 0.0,
            desiredQuantity: item['desiredQuantity'] as int,
            purchasedQuantity: (item['purchasedQuantity'] as int?) ?? 0,
            isChecked: (item['isChecked'] as bool?) ?? false,
            categoryId: categoryId,
          );

          print(
            "Importing product: ${product.name} (Category: ${item['category'] ?? 'null'})",
          );

          // Add to list (logic inside addProduct handles catalog checking)
          await addProduct(product);
        }
      }

      await _loadCatalog();
      await _loadProducts(); // Refresh UI
    } catch (e) {
      print("Error importing JSON: $e");
      rethrow;
    }
  }

  Future<void> clearList() async {
    await _dbService.clearShoppingList();
    await _loadProducts();
  }

  // Optimized import methods as per refactoring plan
  Future<void> importItems(List<ImportedItem> items) async {
    for (final item in items) {
      // 1. Find or create category
      String? categoryId;
      if (item.category != null) {
        final matchingCategory = _categories.where(
          (cat) => _normalizeName(cat.name) == _normalizeName(item.category!),
        );

        if (matchingCategory.isNotEmpty) {
          categoryId = matchingCategory.first.id;
        } else {
          final newCatId = _uuid.v4();
          final newCategory = category_model.Category(
            id: newCatId,
            name: item.category!,
            colorValue: 0xFF9E9E9E,
          );
          await _dbService.saveCategory(newCategory);
          await _loadCategories();
          categoryId = newCatId;
        }
      }

      // 2. Look for existing product in catalog to reuse ID
      final nameNorm = _normalizeName(item.name);
      final catalogMatch = _catalogProducts.where(
        (p) => _normalizeName(p.name) == nameNorm,
      );

      product_model.Product product;
      if (catalogMatch.isNotEmpty) {
        product = catalogMatch.first;
      } else {
        product = product_model.Product(
          name: item.name,
          unitPrice: 0.0,
          categoryId: categoryId,
        );
      }

      // addProduct handles both catalog insertion (if new) and accumulation in active list
      await addProduct(product, quantity: item.quantity);
    }
    await _loadProducts();
  }

  Future<void> syncMasterProducts(List<ImportedItem> items) async {
    for (final item in items) {
      final nameNorm = _normalizeName(item.name);
      final exists = _catalogProducts.any(
        (p) => _normalizeName(p.name) == nameNorm,
      );

      if (!exists) {
        // Find or create category for master as well
        String? categoryId;
        if (item.category != null) {
          final matchingCategory = _categories.where(
            (cat) => _normalizeName(cat.name) == _normalizeName(item.category!),
          );
          if (matchingCategory.isNotEmpty) {
            categoryId = matchingCategory.first.id;
          }
        }

        final newProd = product_model.Product(
          name: item.name,
          unitPrice: 0.0,
          categoryId: categoryId,
          // Other fields default to 0
        );
        await _dbService.insertProduct(newProd);
      }
    }
    await _loadCatalog();
  }
}
