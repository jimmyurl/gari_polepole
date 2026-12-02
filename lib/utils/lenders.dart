// lib/utils/lenders.dart
// ─────────────────────────────────────────────────────────────────────────────
// Financing partners.
//
// Pilot model: the customer pays a down payment (40–50%) to the dealer, the
// lender (e.g. LOLC / Tujijenge) pays the dealer the remaining amount, and the
// customer repays the LENDER monthly with interest. This app does NOT hold or
// move money — it only connects the customer, dealer and lender, and tracks
// the application.
//
// ⚠ All rates below are PLACEHOLDERS used only for a rough on-screen estimate.
//   Replace them with the real terms once confirmed with each lender.
// ─────────────────────────────────────────────────────────────────────────────

/// Master switch for bank loans. Banks are shown as "Inakuja hivi karibuni"
/// (coming soon) and cannot be selected while this is false.
const bool kBankLoansEnabled = false;

/// Indicative annual rate (%) used ONLY for estimates, until a lender's real
/// rate is confirmed. TODO: confirm with LOLC and replace.
const double kPlaceholderRate = 24.0;

class Lender {
  final String id;          // stored in loan_applications.preferred_banks
  final String name;
  final String emoji;
  final int    color;       // 0xFFRRGGBB
  final String type;        // 'microfinance' | 'bank' | 'finance'
  final int    minDownPct;  // minimum down payment, %
  final int    maxDownPct;  // maximum down payment, %
  final List<int> terms;    // repayment terms offered, in months
  final double? rate;       // annual rate %, null = not confirmed yet
  final bool   enabled;     // can customers pick it right now?

  const Lender({
    required this.id,
    required this.name,
    required this.emoji,
    required this.color,
    required this.type,
    required this.minDownPct,
    required this.maxDownPct,
    required this.terms,
    this.rate,
    this.enabled = false,
  });

  bool get isMicrofinance => type == 'microfinance';
  double get estimateRate => rate ?? kPlaceholderRate;

  /// Down-payment options in 5% steps, e.g. [40, 45, 50].
  List<int> get downPctOptions => [
        for (var p = minDownPct; p <= maxDownPct; p += 5) p,
      ];
}

const List<Lender> kLenders = [
  // ── Active for the pilot ───────────────────────────────────────────────────
  Lender(
    id: 'LOLC', name: 'LOLC (Tujijenge)', emoji: '🌱', color: 0xFF1565C0,
    type: 'microfinance', minDownPct: 40, maxDownPct: 50,
    terms: [6, 12, 18, 24, 36], // TODO: confirm real terms with LOLC
    enabled: true,
  ),

  // ── Coming soon ────────────────────────────────────────────────────────────
  Lender(id: 'CRDB',     name: 'CRDB Bank',      emoji: '🏦', color: 0xFF16A34A, type: 'bank',
      minDownPct: 20, maxDownPct: 30, terms: [12, 24, 36, 48, 60], enabled: kBankLoansEnabled),
  Lender(id: 'NMB',      name: 'NMB Bank',       emoji: '🏛️', color: 0xFFDC2626, type: 'bank',
      minDownPct: 20, maxDownPct: 30, terms: [12, 24, 36, 48],     enabled: kBankLoansEnabled),
  Lender(id: 'NBC',      name: 'NBC Bank',       emoji: '🏢', color: 0xFF2563EB, type: 'bank',
      minDownPct: 20, maxDownPct: 30, terms: [12, 24, 36, 48, 60], enabled: kBankLoansEnabled),
  Lender(id: 'Stanbic',  name: 'Stanbic Bank',   emoji: '🌍', color: 0xFF7C3AED, type: 'bank',
      minDownPct: 15, maxDownPct: 30, terms: [12, 24, 36, 48, 60], enabled: kBankLoansEnabled),
  Lender(id: 'Platinum', name: 'Platinum Credit', emoji: '💎', color: 0xFF0891B2, type: 'finance',
      minDownPct: 30, maxDownPct: 40, terms: [12, 24, 36, 48],     enabled: false),
  Lender(id: 'Zane',     name: 'Zane Finance',   emoji: '📊', color: 0xFFD97706, type: 'finance',
      minDownPct: 25, maxDownPct: 40, terms: [12, 24, 36, 48],     enabled: false),
  Lender(id: 'AML',      name: 'AML Finance',    emoji: '🏗️', color: 0xFFBE185D, type: 'finance',
      minDownPct: 28, maxDownPct: 40, terms: [12, 24, 36, 48, 60], enabled: false),
];
