import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/product.dart' as product_model;
import '../models/category.dart' as category_model;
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

  Future<void> addProduct(product_model.Product product) async {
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
    } else {
      // If ID exists but name was modified, we should ideally check if it matches another catalog item
      // but for now let's assume if it has an ID, it's a catalog selection.
    }

    // 2. Add to active shopping list (shoppingListBD)
    // If already in list, increment quantity
    final existingInList = _products
        .where((p) => p.id == catalogProduct.id)
        .toList();

    product_model.Product productToAdd;
    if (existingInList.isNotEmpty) {
      productToAdd = existingInList.first.copyWith(
        desiredQuantity: existingInList.first.desiredQuantity + 1,
      );
    } else {
      productToAdd = catalogProduct.copyWith(
        desiredQuantity: catalogProduct.desiredQuantity == 0
            ? 1
            : catalogProduct.desiredQuantity,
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
      } else {
        await _dbService.insertProduct(product);
      }
    } else {
      await _dbService.updateProduct(product);
    }
    await _loadCatalog();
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

  Future<void> clearList() async {
    await _dbService.clearShoppingList();
    await _loadProducts();
  }
}
