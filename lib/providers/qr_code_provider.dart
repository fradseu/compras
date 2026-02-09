import 'package:flutter/material.dart';

class QrCodeProvider with ChangeNotifier {
  String? _scannedData;

  String? get scannedData => _scannedData;

  void setScannedData(String? data) {
    _scannedData = data;
    notifyListeners();
  }

  void clearScannedData() {
    _scannedData = null;
    notifyListeners();
  }
}
