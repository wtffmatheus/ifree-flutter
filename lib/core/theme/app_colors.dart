import 'package:flutter/material.dart';

/// Paleta do iFree, tirada da logo oficial (public/logo-ifree.png):
/// vermelho da marca, preto carvão e fundos brancos/neutros.
class AppColors {
  AppColors._();

  // Marca
  static const Color red = Color(0xFFD60A13); // cor principal (logo)
  static const Color redDark = Color(0xFFA8070F); // hover e pressionado
  static const Color redSoft = Color(0xFFFDECED); // fundos de destaque
  static const Color charcoal = Color(0xFF1F1F1F); // textos e painel escuro (logo)

  // Fundos e superfícies (tema claro)
  static const Color background = Color(0xFFF6F6F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF0F0F2);
  static const Color border = Color(0xFFE3E4E7);

  // Textos (tema claro). Todos com contraste AA sobre branco.
  static const Color textPrimary = charcoal;
  static const Color textSecondary = Color(0xFF5E6066);
  static const Color textMuted = Color(0xFF7A7D84);

  // Tema escuro
  static const Color darkBackground = Color(0xFF161616);
  static const Color darkSurface = Color(0xFF222222);
  static const Color darkSurfaceMuted = Color(0xFF2C2C2C);
  static const Color darkBorder = Color(0xFF3A3A3A);
  static const Color darkTextPrimary = Color(0xFFF4F4F5);
  static const Color darkTextSecondary = Color(0xFFB4B6BC);
  static const Color redOnDark = Color(0xFFFF4D55);

  // Estados. Sempre usados junto com ícone e texto, nunca só pela cor.
  static const Color success = Color(0xFF1B7A4A);
  static const Color successSoft = Color(0xFFE7F4EC);
  static const Color warning = Color(0xFF9A5B00);
  static const Color warningSoft = Color(0xFFFFF3DC);
  static const Color error = Color(0xFFB3261E);
  static const Color errorSoft = Color(0xFFFCE8E6);
  static const Color info = Color(0xFF2C5BB8);
  static const Color infoSoft = Color(0xFFE8EFFC);
  static const Color star = Color(0xFFE5A100);
}
