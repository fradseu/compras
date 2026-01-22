import 'package:flutter/material.dart';

class Category {
  final String id;
  final String name;
  final int colorValue;

  Category({required this.id, required this.name, required this.colorValue});

  Color get color => Color(colorValue);

  Map<String, dynamic> toMap() {
    return {'id': id, 'name': name, 'colorValue': colorValue};
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as String,
      name: map['name'] as String,
      colorValue: map['colorValue'] as int,
    );
  }
}
