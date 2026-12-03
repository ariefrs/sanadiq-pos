import 'package:flutter/material.dart';

/// Palet **Sanadiq POS — Navy & Crimson** (sumber: `design/`).
///
/// - Primary Deep Navy  `#0B1749` — AppBar, navigasi aktif, teks utama.
/// - Accent Crimson Red  `#960807` — CTA utama (**Bayar/Checkout**), badge.
/// - Canvas `#F6F7FB`, Surface `#FFFFFF`, Border `#DCE1EE`.
/// - Success `#15803D`, Warning `#D97706`.
///
/// Nama token lama ("Velocity & Trust" → "Fidelity Sage") **dipertahankan**
/// agar seluruh call-site tetap terkompilasi; nilainya di-remap ke Navy/Crimson.
/// Pemetaan peran:
///   mint        -> accent/CTA (crimson)
///   midnight    -> primary (navy): chrome gelap, teks utama
///   cyan        -> secondary-container (pale navy): fill aksen/info
///   cloudWhite  -> surface (canvas): latar terang
///   slate       -> on-surface-variant: teks sekunder
///   amber       -> fill peringatan (amber muda)
///   mintDark    -> primary (navy): teks/ikon di atas latar terang
///   cyanDark    -> secondary: teks/ikon info
///   amberDark   -> teks/ikon peringatan
///
/// Kontras WCAG: teks di atas navy/crimson WAJIB putih `#FFFFFF`. Dilarang
/// menumpuk crimson `#960807` langsung di atas navy `#0B1749` (atau sebaliknya).
class AppColors {
  AppColors._();

  // ---------------- Remap (nama lama -> Navy/Crimson) ----------------
  /// Crimson `#960807`: CTA, aksen, state terpilih/aktif.
  static const Color mint = Color(0xFF960807);

  /// Navy `#0B1749`: header, nav bar, teks utama.
  static const Color midnight = Color(0xFF0B1749);

  /// Pale-navy `#E8ECF7`: fill aksen/info.
  static const Color cyan = Color(0xFFE8ECF7);

  /// Canvas `#F6F7FB`: latar terang.
  static const Color cloudWhite = Color(0xFFF6F7FB);

  /// On-surface-variant `#475569`: teks sekunder.
  static const Color slate = Color(0xFF475569);

  /// Fill peringatan (amber muda) untuk badge token menipis/stok kritis/pending.
  static const Color amber = Color(0xFFFDE68A);

  // ---------------- Turunan (teks/ikon di atas latar terang) ----------------
  static const Color error = Color(0xFF960807);

  /// Navy `#0B1749`: teks/ikon primary di atas latar terang.
  static const Color mintDark = Color(0xFF0B1749);

  /// Secondary `#525F75`: teks/ikon info di atas latar terang.
  static const Color cyanDark = Color(0xFF525F75);

  /// Teks/ikon peringatan di atas latar terang.
  static const Color amberDark = Color(0xFF92400E);

  // ---------------- Permukaan turunan ----------------
  /// Surface-container `#E8ECF7`: permukaan teredam.
  static const Color surfaceMuted = Color(0xFFE8ECF7);

  /// Outline-variant `#DCE1EE`: garis batas halus.
  static const Color border = Color(0xFFDCE1EE);

  /// Permukaan gelap terangkat (dark mode) — lebih terang dari [midnight].
  static const Color midnightSoft = Color(0xFF16265A);

  // ---------------- Alias kanonik Navy/Crimson ------------------
  static const Color primary = Color(0xFF0B1749); // navy
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFF960807); // crimson (CTA Bayar)
  static const Color onPrimaryContainer = Color(0xFFFFFFFF);
  static const Color secondary = Color(0xFF525F75);
  static const Color secondaryContainer = Color(0xFFE8ECF7);
  static const Color onSecondaryContainer = Color(0xFF0B1749);
  static const Color tertiary = Color(0xFF0B1749);
  static const Color tertiaryContainer = Color(0xFFFCEAEA);
  static const Color onTertiaryContainer = Color(0xFF960807);
  static const Color surface = Color(0xFFF6F7FB);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainer = Color(0xFFE8ECF7);
  static const Color onSurface = Color(0xFF0B1749);
  static const Color onSurfaceVariant = Color(0xFF475569);
  static const Color inverseSurface = Color(0xFF0B1749);
  static const Color inverseOnSurface = Color(0xFFFFFFFF);
  static const Color inversePrimary = Color(0xFF9FB0D8);
  static const Color outline = Color(0xFF475569);
  static const Color outlineVariant = Color(0xFFDCE1EE);
  static const Color errorContainer = Color(0xFFFCEAEA);
  static const Color onErrorContainer = Color(0xFF960807);

  // ---------------- Akses eksplisit (semantik) ----------------
  /// Crimson `#960807`: CTA utama Bayar/Checkout + badge keranjang.
  static const Color accent = Color(0xFF960807);
  static const Color onAccent = Color(0xFFFFFFFF);

  /// Hijau sukses (sinkron, terverifikasi, kenaikan).
  static const Color success = Color(0xFF15803D);

  /// Amber peringatan (stok kritis, saldo menipis).
  static const Color warning = Color(0xFFD97706);

  /// Warna teks yang aman di atas latar [background].
  static Color onSurfaceFor(Color background) =>
      background.computeLuminance() > 0.5 ? midnight : cloudWhite;
}

/// Status billing merchant (tbl_merchants.billing_state).
enum BillingState {
  active(0, 'Aktif', AppColors.success, Colors.white, Icons.check_circle),
  low(1, 'Menipis', AppColors.amber, AppColors.midnight, Icons.warning_amber_rounded),
  grace(2, 'Grace', AppColors.amber, AppColors.midnight, Icons.lock_clock),
  suspended(3, 'Suspended', AppColors.error, Colors.white, Icons.block);

  const BillingState(this.value, this.label, this.background, this.foreground, this.icon);

  final int value;
  final String label;
  final Color background;
  final Color foreground;
  final IconData icon;

  static BillingState fromValue(int? value) {
    return BillingState.values.firstWhere(
      (s) => s.value == value,
      orElse: () => BillingState.active,
    );
  }

  /// Fitur modular terkunci pada grace & suspended.
  bool get featuresLocked => this == grace || this == suspended;

  /// Order baru diblokir hanya saat suspended.
  bool get ordersBlocked => this == suspended;
}