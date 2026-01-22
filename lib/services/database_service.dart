import 'dart:async';
import 'package:flutter/foundation.dart' hide Category;
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';
import 'package:sembast_web/sembast_web.dart';

import '../models/product.dart';
import '../models/category.dart'
    as model; // Use alias for Category to avoid confusion if needed, or stick to hiding.

class DatabaseService {
  static final DatabaseService _singleton = DatabaseService._internal();
  static Database? _database;

  factory DatabaseService() {
    return _singleton;
  }

  DatabaseService._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    const dbName = 'shopping_list.db';
    if (kIsWeb) {
      var factory = databaseFactoryWeb;
      return await factory.openDatabase(dbName);
    } else {
      var dir = await getApplicationDocumentsDirectory();
      await dir.create(recursive: true);
      var dbPath = join(dir.path, dbName);
      var factory = databaseFactoryIo;
      return await factory.openDatabase(dbPath);
    }
  }

  final _store = intMapStoreFactory.store('products'); // _productsDB
  final _shoppingListStore = intMapStoreFactory.store(
    'shopping_list',
  ); // shoppingListBD

  // Master Catalog (_productsDB) Methods
  Future<int> insertProduct(Product product) async {
    var db = await database;
    return await _store.add(db, product.toMap());
  }

  Future<void> updateProduct(Product product) async {
    if (product.id == null) return;
    var db = await database;
    await _store.record(product.id!).update(db, product.toMap());
  }

  Future<void> deleteProduct(int id) async {
    var db = await database;
    await _store.record(id).delete(db);
  }

  // Active Shopping List (shoppingListBD) Methods
  Future<void> addToShoppingList(Product product) async {
    var db = await database;
    // We use the same ID as the master product to link them easily
    if (product.id == null) return;
    await _shoppingListStore.record(product.id!).put(db, product.toMap());
  }

  Future<void> updateShoppingListProduct(Product product) async {
    if (product.id == null) return;
    var db = await database;
    await _shoppingListStore.record(product.id!).update(db, product.toMap());
  }

  Future<void> removeFromShoppingList(int id) async {
    var db = await database;
    await _shoppingListStore.record(id).delete(db);
  }

  Future<void> clearShoppingList() async {
    var db = await database;
    await _shoppingListStore.delete(db);
  }

  Future<List<Product>> getShoppingList() async {
    var db = await database;
    var snapshots = await _shoppingListStore.find(db);
    return snapshots.map((snapshot) {
      return Product.fromMap(snapshot.key, snapshot.value);
    }).toList();
  }

  Future<List<Product>> getAllProducts() async {
    var db = await database;
    var snapshots = await _store.find(
      db,
      finder: Finder(sortOrders: [SortOrder('name')]),
    );
    return snapshots.map((snapshot) {
      return Product.fromMap(snapshot.key, snapshot.value);
    }).toList();
  }

  Future<List<Product>> searchProducts(String query) async {
    var db = await database;
    var finder = Finder(
      filter: Filter.matches(
        'name',
        query,
        anyInList: true,
      ), // Simple contains check
    );
    // Sembast doesn't have a direct 'starts with' or 'contains' designed for autocomplete optimization easily exposed without regex usually,
    // but matches with regex is powerful.
    // For simple 'contains', we can use regex.
    finder = Finder(
      filter: Filter.matchesRegExp('name', RegExp(query, caseSensitive: false)),
    );

    var snapshots = await _store.find(db, finder: finder);
    return snapshots.map((snapshot) {
      return Product.fromMap(snapshot.key, snapshot.value);
    }).toList();
  }

  final _categoryStore = intMapStoreFactory.store('categories');

  Future<void> insertCategory(model.Category category) async {
    var db = await database;
    // We use the ID from the category object as the key if possible, or let Sembast generate one.
    // To keep it simple with models, let's just use string IDs or generate int IDs?
    // The Category model uses String ID. Sembast by default uses int keys.
    // Let's use the ID generation or map string ID to key?
    // Simplest: Use generated int key as ID, but Model has String id.
    // Let's auto-generate string ID if empty or just use add/put.
    // Actually, let's treat ID as the key. But model has String.
    // Let's just use add and ignore the ID in the model for creation, then update it?
    // Or better: Use stringMapStoreFactory for categories to match String ID.
    // But sticking to intMapStoreFactory is consistent. Let's use int ID formatted as String.
    await _categoryStore.add(db, category.toMap());
  }

  // Actually, let's switch to string based store for categories if we want to provide our own IDs (like 'cat1'),
  // or just use int keys and convert to string.
  // Let's use String Map Store for categories for flexibility.
  final _categoryStringsStore = stringMapStoreFactory.store('categories_str');
  final _settingsStore = stringMapStoreFactory.store('settings');

  Future<void> saveBudget(double budget) async {
    var db = await database;
    await _settingsStore.record('budget').put(db, {'value': budget});
  }

  Future<double> getBudget() async {
    var db = await database;
    var map = await _settingsStore.record('budget').get(db);
    return (map?['value'] as num?)?.toDouble() ?? 0.0;
  }

  Future<void> saveCategory(model.Category category) async {
    var db = await database;
    await _categoryStringsStore.record(category.id).put(db, category.toMap());
  }

  Future<void> deleteCategory(String id) async {
    var db = await database;
    await _categoryStringsStore.record(id).delete(db);
  }

  Future<List<model.Category>> getAllCategories() async {
    var db = await database;
    var snapshots = await _categoryStringsStore.find(
      db,
      finder: Finder(sortOrders: [SortOrder('name')]),
    );
    return snapshots.map((snapshot) {
      return model.Category.fromMap(snapshot.value);
    }).toList();
  }
}
