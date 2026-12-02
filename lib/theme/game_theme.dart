import 'package:material_ui/material_ui.dart';

class GameTheme {
  GameTheme._();

  static const Color forest = Color(0xFF244C3A);
  static const Color forestLight = Color(0xFF52765F);
  static const Color espresso = Color(0xFF38291F);
  static const Color wood = Color(0xFF8C674B);
  static const Color cream = Color(0xFFF3EBDD);
  static const Color paper = Color(0xFFFFFCF5);
  static const Color bronze = Color(0xFFC49A68);
  static const Color textDark = Color(0xFF28251F);
  static const Color textMuted = Color(0xFF756B5F);
  static const Color accentRed = Color(0xFFB54E42);
  static const Color accentGreen = Color(0xFF4F855E);

  static String formatRupiah(num amount) {
    final rounded = amount.round();
    final isNegative = rounded < 0;
    final digits = rounded.abs().toString();
    final formatted = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        formatted.write('.');
      }
      formatted.write(digits[index]);
    }
    return '${isNegative ? '-' : ''}Rp ${formatted.toString()}';
  }
}
