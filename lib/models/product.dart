class Product {
  int? id;
  final String name;
  final double unitPrice;
  int desiredQuantity;
  int purchasedQuantity;
  bool isChecked;
  String? categoryId;

  Product({
    this.id,
    required this.name,
    required this.unitPrice,
    this.desiredQuantity = 1,
    this.purchasedQuantity = 0,
    this.isChecked = false,
    this.categoryId,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'unitPrice': unitPrice,
      'desiredQuantity': desiredQuantity,
      'purchasedQuantity': purchasedQuantity,
      'isChecked': isChecked,
      'categoryId': categoryId,
    };
  }

  factory Product.fromMap(int id, Map<String, dynamic> map) {
    return Product(
      id: id,
      name: map['name'] as String,
      unitPrice: (map['unitPrice'] as num).toDouble(),
      desiredQuantity: map['desiredQuantity'] as int? ?? 1,
      purchasedQuantity:
          map['purchasedQuantity'] as int? ??
          map['cartQuantity'] as int? ??
          0, // Fallback for old data
      isChecked: map['isChecked'] as bool? ?? false,
      categoryId: map['categoryId'] as String?,
    );
  }

  Product copyWith({
    int? id,
    String? name,
    double? unitPrice,
    int? desiredQuantity,
    int? purchasedQuantity,
    bool? isChecked,
    String? categoryId,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      unitPrice: unitPrice ?? this.unitPrice,
      desiredQuantity: desiredQuantity ?? this.desiredQuantity,
      purchasedQuantity: purchasedQuantity ?? this.purchasedQuantity,
      isChecked: isChecked ?? this.isChecked,
      categoryId: categoryId ?? this.categoryId,
    );
  }
}
