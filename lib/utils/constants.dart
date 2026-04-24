// lib/utils/constants.dart
// Uses --dart-define to inject env vars at build time (loaded from .env)
// Run with: flutter run --dart-define-from-file=.env

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class AppConstants {
  // ── Supabase ────────────────────────────────────────────────
  // Values are injected via --dart-define-from-file=.env
  // Fallbacks are clearly labelled so the error message is obvious
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'MISSING_SUPABASE_URL',
  );
  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'MISSING_SUPABASE_ANON_KEY',
  );

  // ── App Meta ─────────────────────────────────────────────────
  static const appName = 'Gari Polepole';
  static const appTagline = 'Lipa Kidogo Kidogo, Pata Gari Lako';
  static const appEnv = String.fromEnvironment('APP_ENV', defaultValue: 'development');

  // ── Demo Admin ───────────────────────────────────────────────
  static const demoAdminEmail = String.fromEnvironment(
    'DEMO_ADMIN_EMAIL',
    defaultValue: 'admin@garipolepole.co.tz',
  );
  static const demoAdminPassword = String.fromEnvironment(
    'DEMO_ADMIN_PASSWORD',
    defaultValue: 'GariDemo2026!',
  );
}

class AppColors {
  static const primary = Color(0xFF1B5E20);       // Deep forest green
  static const primaryLight = Color(0xFF2E7D32);
  static const accent = Color(0xFFE65100);         // Orange accent
  static const accentLight = Color(0xFFFF6D00);
  static const background = Color(0xFFF5F5F5);
  static const surface = Colors.white;
  static const textPrimary = Color(0xFF1A1A1A);
  static const textSecondary = Color(0xFF757575);
  static const error = Color(0xFFD32F2F);
  static const success = Color(0xFF388E3C);
  static const warning = Color(0xFFF57C00);
  static const info = Color(0xFF1565C0);

  // Credit company badge
  static const creditBadge = Color(0xFF6A1B9A);   // Purple
  static const dealerBadge = Color(0xFF0277BD);    // Blue
}

class AppTheme {
  static ThemeData get theme => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: AppColors.background,
        textTheme: GoogleFonts.plusJakartaSansTextTheme(),
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          titleTextStyle: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary, width: 2),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
        cardTheme: CardTheme(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          color: AppColors.surface,
        ),
      );
}

class AppFormatters {
  static final _tzsCurrency = NumberFormat('#,###', 'en_US');

  static String formatTZS(num amount) =>
      'TZS ${_tzsCurrency.format(amount)}';

  static String formatDate(DateTime date) =>
      DateFormat('dd MMM yyyy').format(date);

  static String formatDateTime(DateTime date) =>
      DateFormat('dd MMM yyyy, HH:mm').format(date);
}

// ── Tanzania Regions ─────────────────────────────────────────
const kTanzaniaRegions = [
  'Arusha', 'Dar es Salaam', 'Dodoma', 'Geita', 'Iringa',
  'Kagera', 'Katavi', 'Kigoma', 'Kilimanjaro', 'Lindi',
  'Manyara', 'Mara', 'Mbeya', 'Morogoro', 'Mtwara',
  'Mwanza', 'Njombe', 'Pemba Kaskazini', 'Pemba Kusini',
  'Pwani', 'Rukwa', 'Ruvuma', 'Shinyanga', 'Simiyu',
  'Singida', 'Songwe', 'Tabora', 'Tanga',
  'Unguja Kaskazini', 'Unguja Kusini',
];

// ── Payment Methods ──────────────────────────────────────────
const kPaymentMethods = [
  'M-Pesa', 'Tigo Pesa', 'Airtel Money',
  'Halopesa', 'Bank Transfer', 'Cash',
];

// ── Instalment Durations ─────────────────────────────────────
const kInstalmentMonths = [6, 12, 24];

// ── Payment Model Types ──────────────────────────────────────
// TZ-specific: dealer manages repayment OR connects to a credit co.
enum RepaymentModel {
  dealer,       // Dealer collects monthly payments themselves
  creditCompany // Dealer connects customer to a 3rd-party credit company
}

const kRepaymentModelLabels = {
  RepaymentModel.dealer: 'Duka Linashughulikia',        // Dealer manages
  RepaymentModel.creditCompany: 'Kampuni ya Mkopo',      // Credit company
};