// lib/utils/constants.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// ── Colours ───────────────────────────────────────────────────────────────────
class AppColors {
  AppColors._();

  // Brand
  static const Color primary      = Color(0xFF1565C0);   // brand blue
  static const Color primaryDark  = Color(0xFF0D47A1);   // gradient start (darker)
  static const Color primaryLight = Color(0xFF42A5F5);   // gradient end / Approved badge

  static const Color accent       = Color(0xFFFFC107);   // amber
  static const Color accentLight  = Color(0xFFFFECB3);   // light amber (on dark bg text)

  // Semantic
  static const Color success  = Color(0xFF2E7D32);
  static const Color error    = Color(0xFFC62828);
  static const Color warning  = Color(0xFFF57F17);
  static const Color info     = Color(0xFF0277BD);   // blue — Completed / info

  // Surfaces & borders
  static const Color surface  = Color(0xFFF5F8FD);
  static const Color border   = Color(0xFFD9E4F5);

  // Text
  static const Color textPrimary   = Color(0xFF0F1B33);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textHint      = Color(0xFFBDBDBD);

  // Status badge backgrounds
  static const Color activeBg  = Color(0xFFE8F5E9);   // light green (status: active)
  static const Color pendingBg = Color(0xFFFFF8E1);   // light amber
  static const Color errorBg   = Color(0xFFFFEBEE);   // light red

  // Status badge foreground text / icons
  static const Color activeText  = Color(0xFF2E7D32);
  static const Color pendingText = Color(0xFFF57F17);
  static const Color errorText   = Color(0xFFC62828);
}

// ── Theme ─────────────────────────────────────────────────────────────────────
class AppTheme {
  AppTheme._();

  static ThemeData get theme => ThemeData(
        useMaterial3: true,
        colorSchemeSeed: AppColors.primary,
        scaffoldBackgroundColor: AppColors.surface,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700,
                letterSpacing: 0.5),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary, width: 2),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.border),
          ),
          color: Colors.white,
        ),
      );
}

// ── Constants ─────────────────────────────────────────────────────────────────
class AppConstants {
  AppConstants._();

  // ── Supabase credentials (hardcoded from .env) ──
  static const String supabaseUrl     = 'https://jwseypmwlcnyxabfaqmd.supabase.co';
  static const String supabaseAnonKey = 'sb_publishable_q3UfU8uZXnOB2OpReNHDZA_3x_zJzSQ';

  // ── App info ──
  static const String appName = 'Gari Polepole';

  // ── Tanzania regions ──
  static const List<String> tanzaniaRegions = [
    'Arusha', 'Dar es Salaam', 'Dodoma', 'Geita', 'Iringa',
    'Kagera', 'Katavi', 'Kigoma', 'Kilimanjaro', 'Lindi',
    'Manyara', 'Mara', 'Mbeya', 'Morogoro', 'Mtwara',
    'Mwanza', 'Njombe', 'Pemba North', 'Pemba South', 'Pwani',
    'Rukwa', 'Ruvuma', 'Shinyanga', 'Simiyu', 'Singida',
    'Songwe', 'Tabora', 'Tanga', 'Zanzibar North', 'Zanzibar South',
    'Zanzibar West',
  ];

  // ── Car makes ──
  static const List<String> carMakes = [
    'Toyota', 'Honda', 'Nissan', 'Mitsubishi', 'Suzuki',
    'Mazda', 'Subaru', 'Isuzu', 'Mercedes-Benz', 'BMW',
    'Volkswagen', 'Hyundai', 'Kia', 'Ford', 'Land Rover',
    'Jeep', 'Lexus', 'Peugeot', 'Renault', 'Volvo',
    'Chery', 'Haval', 'BYD', 'Other',
  ];

  // ── Instalment durations (months) ──
  static const List<int> instalmentDurations = [6, 12, 24];
}

// ── Formatters ────────────────────────────────────────────────────────────────
class AppFormat {
  AppFormat._();

  static final _currencyFmt = NumberFormat('#,##0', 'en_US');
  static final _dateFmt     = DateFormat('dd MMM yyyy');

  /// Full: "TZS 25,000,000"
  static String currency(num amount) =>
      'TZS ${_currencyFmt.format(amount.round())}';

  /// Compact: "TZS 25M" / "TZS 500K"
  static String shortCurrency(num amount) {
    if (amount >= 1000000) {
      final m = amount / 1000000;
      return 'TZS ${m % 1 == 0 ? m.toInt() : m.toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      final k = amount / 1000;
      return 'TZS ${k % 1 == 0 ? k.toInt() : k.toStringAsFixed(1)}K';
    }
    return currency(amount);
  }

  /// Date: "24 Apr 2026"
  static String date(DateTime? d) =>
      d == null ? '—' : _dateFmt.format(d);
}