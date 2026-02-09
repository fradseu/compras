import 'dart:async';
import 'package:flutter/material.dart';

enum ToastType { success, warning, error }

class ToastMessage {
  final String id;
  final String message;
  final ToastType type;
  final Duration duration;

  ToastMessage({
    required this.id,
    required this.message,
    required this.type,
    this.duration = const Duration(seconds: 4),
  });
}

class ToastProvider with ChangeNotifier {
  final List<ToastMessage> _toasts = [];
  List<ToastMessage> get toasts => List.unmodifiable(_toasts);
  static int _idCounter = 0;

  void show({
    required String message,
    ToastType type = ToastType.success,
    Duration duration = const Duration(seconds: 4),
  }) {
    final id = '${DateTime.now().millisecondsSinceEpoch}_${_idCounter++}';
    final toast = ToastMessage(
      id: id,
      message: message,
      type: type,
      duration: duration,
    );

    _toasts.add(toast);
    notifyListeners();

    // Auto-remove after duration
    Timer(duration, () => remove(id));
  }

  void remove(String id) {
    _toasts.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  void success(String message) =>
      show(message: message, type: ToastType.success);
  void warning(String message) =>
      show(message: message, type: ToastType.warning);
  void error(String message) => show(message: message, type: ToastType.error);
}
