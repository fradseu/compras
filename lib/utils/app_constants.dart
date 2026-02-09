import 'package:flutter/material.dart';

class AppConstants {
  // Border Radius
  static const double borderRadius = 12.0;
  static final BorderRadius cardBorderRadius = BorderRadius.circular(
    borderRadius,
  );

  // Shadows
  static final List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Colors.black.withAlpha((0.1 * 255).toInt()), // Aumentado para 0.1
      blurRadius: 12, // Aumentado para ser mais visível
      offset: const Offset(0, 4),
    ),
  ];

  // Spacing / Gaps / Paddings
  //the gap betwen items cards
  static const double gap = 6.0;
  static const double edgePadding = 16.0; // Margem externa das laterais
  static const double cardPadding =
      12.0; // Preenchimento interno padrão dos cards
  static const double customPadding = 8.0; // Unidade base sugerida

  // Cores do background do card de itens quando checados
  static const Color cardCheckedSuccess = Color.fromARGB(
    255,
    190,
    226,
    148,
  ); // Verde suave (M3)
  static const Color cardCheckedWarning = Color.fromARGB(
    255,
    238,
    217,
    147,
  ); // Amarelo suave (M3)

  // Cores de Feedback (Toasts / Snackbar)
  static const Color toastSuccess = Color(
    0xFF2E7D32,
  ); // Verde Profundo / Elegante
  static const Color toastWarning = Color(
    0xFFEF6C00,
  ); // Laranja Queimado / Elegante
  static const Color toastError = Color(0xFFC62828); // Vermelho Profundo
}
