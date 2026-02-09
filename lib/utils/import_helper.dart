import 'dart:convert';
import 'package:flutter/foundation.dart';

class ImportHelper {
  static const String appKey = '13012026';
  static const String appName = 'Lista de Compras';
  static const String urlScheme = 'compras://import?data=';

  /// Extracts and decodes JSON from various input formats:
  /// - Direct JSON string
  /// - Deep link URL (compras://import?data=...)
  /// - Base64 encoded JSON
  /// - Full message containing the deep link URL
  static String? processImportInput(String input) {
    String? base64Data;

    // 1. Check if it contains a 'data=' parameter (handles deep links and https links inside text)
    if (input.contains('data=')) {
      try {
        // Extract data value even if surrounded by other text
        final dataPart = input.split('data=').last;
        // The value normally ends at a space or the end of the string
        base64Data = dataPart.split(RegExp(r'\s')).first;
        // If it was captured from a URL query, it might have trailing fragments
        if (base64Data.contains('#')) {
          base64Data = base64Data.split('#').first;
        }
        if (base64Data.contains('&')) {
          base64Data = base64Data.split('&').first;
        }
      } catch (e) {
        debugPrint('Error manually extracting data: $e');
      }
    }
    // 2. Check if it's raw JSON (starts with [)
    else if (input.trim().startsWith('[')) {
      if (isValidJson(input.trim())) {
        return input.trim();
      }
    }
    // 3. Assume it might be raw base64
    else {
      final trimmed = input.trim();
      // Only process as base64 if it's not a random URL and seems to be a valid base64 string
      if (trimmed.startsWith('http') || trimmed.isEmpty) return null;
      base64Data = trimmed;
    }

    if (base64Data != null) {
      try {
        // Try base64Url first (standard for URLs)
        return utf8.decode(base64Url.decode(base64Data));
      } catch (_) {
        try {
          // Fallback to standard base64
          return utf8.decode(base64.decode(base64Data));
        } catch (e) {
          debugPrint('Error decoding base64: $e');
        }
      }
    }

    return null;
  }

  /// Validates if the decoded JSON contains the required app header
  static bool validateDecodedData(String jsonString) {
    try {
      final data = jsonDecode(jsonString);
      if (data is List && data.isNotEmpty) {
        final header = data[0];
        if (header is Map &&
            header['appName'] == appName &&
            header['key'] == appKey) {
          return true;
        }
      }
    } catch (e) {
      debugPrint('Error validating JSON: $e');
    }
    return false;
  }

  static bool isValidJson(String str) {
    try {
      jsonDecode(str);
      return true;
    } catch (_) {
      return false;
    }
  }

  static String encodeBase64(String text) {
    return base64Url.encode(utf8.encode(text));
  }

  /// High-level check to see if an input string contains valid import data
  static bool isValidImportData(String input) {
    if (input.isEmpty) return false;
    final processed = processImportInput(input);
    if (processed == null) return false;
    return validateDecodedData(processed);
  }
}
