import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';

/// Konfigurasi template struk thermal (disimpan lokal di SQLite).
///
/// NPWP **tidak** disimpan di sini — nilainya dari profil merchant
/// (`tbl_merchants.npwp`) supaya terpusat dan tidak berbeda antar perangkat.
class ReceiptTemplate {
  const ReceiptTemplate({
    this.printLogo = true,
    this.header1 = '',
    this.header2 = '',
    this.address = '',
    this.showNpwp = false,
    this.showCashierName = true,
    this.showQueueNumber = true,
    this.showCustomerName = true,
    this.fontType = 'B',
    this.boldHeader = true,
    this.tightSpacing = true,
    this.density = 'high',
    this.footerMessage = 'Terima kasih atas kunjungan Anda!',
  });

  final bool printLogo;
  final String header1;
  final String header2;
  final String address;
  final bool showNpwp;
  final bool showCashierName;
  final bool showQueueNumber;
  final bool showCustomerName;
  final String fontType; // A | B | double
  final bool boldHeader;
  final bool tightSpacing;
  final String density; // normal | high
  final String footerMessage;

  ReceiptTemplate copyWith({
    bool? printLogo,
    String? header1,
    String? header2,
    String? address,
    bool? showNpwp,
    bool? showCashierName,
    bool? showQueueNumber,
    bool? showCustomerName,
    String? fontType,
    bool? boldHeader,
    bool? tightSpacing,
    String? density,
    String? footerMessage,
  }) {
    return ReceiptTemplate(
      printLogo: printLogo ?? this.printLogo,
      header1: header1 ?? this.header1,
      header2: header2 ?? this.header2,
      address: address ?? this.address,
      showNpwp: showNpwp ?? this.showNpwp,
      showCashierName: showCashierName ?? this.showCashierName,
      showQueueNumber: showQueueNumber ?? this.showQueueNumber,
      showCustomerName: showCustomerName ?? this.showCustomerName,
      fontType: fontType ?? this.fontType,
      boldHeader: boldHeader ?? this.boldHeader,
      tightSpacing: tightSpacing ?? this.tightSpacing,
      density: density ?? this.density,
      footerMessage: footerMessage ?? this.footerMessage,
    );
  }

  Map<String, dynamic> toJson() => {
        'printLogo': printLogo,
        'header1': header1,
        'header2': header2,
        'address': address,
        'showNpwp': showNpwp,
        'showCashierName': showCashierName,
        'showQueueNumber': showQueueNumber,
        'showCustomerName': showCustomerName,
        'fontType': fontType,
        'boldHeader': boldHeader,
        'tightSpacing': tightSpacing,
        'density': density,
        'footerMessage': footerMessage,
      };

  factory ReceiptTemplate.fromJson(Map<String, dynamic> json) => ReceiptTemplate(
        printLogo: json['printLogo'] as bool? ?? true,
        header1: json['header1'] as String? ?? '',
        header2: json['header2'] as String? ?? '',
        address: json['address'] as String? ?? '',
        showNpwp: json['showNpwp'] as bool? ?? false,
        showCashierName: json['showCashierName'] as bool? ?? true,
        showQueueNumber: json['showQueueNumber'] as bool? ?? true,
        showCustomerName: json['showCustomerName'] as bool? ?? true,
        // 'npwp' diabaikan bila ada di JSON lama — sumbernya kini merchant.
        fontType: json['fontType'] as String? ?? 'B',
        boldHeader: json['boldHeader'] as bool? ?? true,
        tightSpacing: json['tightSpacing'] as bool? ?? true,
        density: json['density'] as String? ?? 'high',
        footerMessage: json['footerMessage'] as String? ?? '',
      );
}

const _templateKey = 'receipt_template';

/// Sumber kebenaran template struk adalah server (`tbl_merchants.receipt_template`),
/// sehingga setelan tetap ada saat APK di-update / ganti perangkat. SQLite lokal
/// dipakai hanya sebagai cache offline (mode offline / request gagal).
final receiptTemplateProvider = FutureProvider<ReceiptTemplate>((ref) async {
  // 1. Coba server dulu.
  try {
    final res = await ref.watch(apiClientProvider).get('/merchants/me/receipt-template');
    final tpl = (res['receipt_template'] as Map<String, dynamic>?);
    if (tpl != null) {
      // Cache ke lokal agar tetap tersedia offline.
      final parsed = ReceiptTemplate.fromJson(tpl);
      await ref.read(databaseProvider).setMeta(_templateKey, jsonEncode(parsed.toJson()));
      return parsed;
    }
  } catch (_) {
    // offline / gagal: jatuh ke cache lokal.
  }

  // 2. Cache lokal (mode offline).
  final raw = await ref.watch(databaseProvider).getMeta(_templateKey);
  if (raw == null || raw.isEmpty) return const ReceiptTemplate();
  try {
    return ReceiptTemplate.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  } catch (_) {
    return const ReceiptTemplate();
  }
});

class ReceiptTemplateScreen extends ConsumerStatefulWidget {
  const ReceiptTemplateScreen({super.key});

  @override
  ConsumerState<ReceiptTemplateScreen> createState() => _ReceiptTemplateScreenState();
}

class _ReceiptTemplateScreenState extends ConsumerState<ReceiptTemplateScreen> {
  ReceiptTemplate? _draft;
  bool _saving = false;
  Map<String, dynamic>? _merchant;

  @override
  void initState() {
    super.initState();
    _loadMerchant();
  }

  /// Data merchant untuk NPWP & alamat gerai (sumber pusat, bukan perangkat).
  Future<void> _loadMerchant() async {
    try {
      final data = await ref.read(apiClientProvider).get('/merchants/me');
      if (mounted) setState(() => _merchant = data);
    } catch (_) {
      // Offline: template tetap bisa diedit, NPWP fallback ke kosong.
    }
  }

  /// NPWP dari profil merchant — bukan nilai yang diketik manual di sini.
  String get _merchantNpwp => (_merchant?['npwp'] as String?) ?? '';

  /// Alamat gerai dari profil merchant — fallback bila template kosong.
  String get _merchantAddress {
    final parts = [
      (_merchant?['address'] as String?) ?? '',
      if ((_merchant?['city'] as String?)?.isNotEmpty ?? false)
        (_merchant?['city'] as String?)!,
      if ((_merchant?['phone'] as String?)?.isNotEmpty ?? false)
        'Telp ${_merchant?['phone']}',
    ].where((p) => p.isNotEmpty).toList();
    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(receiptTemplateProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Template Struk'),
        actions: [
          TextButton(
            onPressed: () => setState(() => _draft = const ReceiptTemplate()),
            child: const Text('Reset', style: TextStyle(color: AppColors.cloudWhite, fontSize: 12)),
          ),
        ],
      ),
      body: loaded.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, __) => Center(child: Text('$e')),
        data: (saved) {
          final t = _draft ?? saved;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Template Struk Kustom',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.midnight),
              ),
              const Text(
                'Atur logo, informasi gerai, tipografi, dan footer promo pelanggan.',
                style: TextStyle(fontSize: 11.5, color: AppColors.slate),
              ),
              const SizedBox(height: 14),

              // Header & Informasi Gerai (termasuk switch logo)
              const _SectionLabel('Header & Informasi Gerai'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      SwitchListTile(
                        value: t.printLogo,
                        onChanged: (v) => setState(() => _draft = t.copyWith(printLogo: v)),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: AppColors.mintDark,
                        title: const Text('Cetak logo di atas struk', style: TextStyle(fontSize: 12)),
                        subtitle: const Text(
                          'Optimal untuk printer thermal 58mm & 80mm',
                          style: TextStyle(fontSize: 10),
                        ),
                      ),
                      const Divider(height: 16),
                      _Field(
                        label: 'Nama gerai (header 1)',
                        value: t.header1,
                        onChanged: (v) => setState(() => _draft = t.copyWith(header1: v)),
                      ),
                      const SizedBox(height: 10),
                      _Field(
                        label: 'Slogan / sub-header',
                        value: t.header2,
                        onChanged: (v) => setState(() => _draft = t.copyWith(header2: v)),
                      ),
                      const SizedBox(height: 10),
                      _Field(
                        label: 'Alamat & kontak',
                        value: t.address,
                        maxLines: 2,
                        onChanged: (v) => setState(() => _draft = t.copyWith(address: v)),
                      ),
                      CheckboxListTile(
                        value: t.showNpwp,
                        onChanged: (v) => setState(() => _draft = t.copyWith(showNpwp: v ?? false)),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: AppColors.mintDark,
                        title: const Text('Tampilkan NPWP', style: TextStyle(fontSize: 11.5)),
                        subtitle: Text(
                          _merchantNpwp.isEmpty
                              ? 'Isi NPWP di Pengaturan → Profil Merchant dahulu'
                              : _merchantNpwp,
                          style: const TextStyle(fontSize: 10),
                        ),
                      ),
                      const Divider(height: 16),
                      const Text(
                        'Info Transaksi di Struk',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.slate),
                      ),
                      CheckboxListTile(
                        value: t.showCashierName,
                        onChanged: (v) => setState(() => _draft = t.copyWith(showCashierName: v ?? true)),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: AppColors.mintDark,
                        title: const Text('Tampilkan nama kasir', style: TextStyle(fontSize: 11.5)),
                      ),
                      CheckboxListTile(
                        value: t.showQueueNumber,
                        onChanged: (v) => setState(() => _draft = t.copyWith(showQueueNumber: v ?? true)),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: AppColors.mintDark,
                        title: const Text('Tampilkan nomor antrean', style: TextStyle(fontSize: 11.5)),
                      ),
                      CheckboxListTile(
                        value: t.showCustomerName,
                        onChanged: (v) => setState(() => _draft = t.copyWith(showCustomerName: v ?? true)),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: AppColors.mintDark,
                        title: const Text('Tampilkan nama pelanggan', style: TextStyle(fontSize: 11.5)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Tipografi
              const _SectionLabel('Tipografi & Karakter (ESC/POS)'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final entry in const [
                        ('A', 'Font A', 'Standar · 32/48 kolom'),
                        ('B', 'Font B', 'Hemat kertas · 42/64 kolom'),
                        ('double', 'Double Height', 'Bold & kontras · tinggi ×2'),
                      ])
                        RadioListTile<String>(
                          value: entry.$1,
                          groupValue: t.fontType,
                          onChanged: (v) => setState(() => _draft = t.copyWith(fontType: v)),
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          activeColor: AppColors.mintDark,
                          title: Text(entry.$2, style: const TextStyle(fontSize: 12)),
                          subtitle: Text(entry.$3, style: const TextStyle(fontSize: 10)),
                        ),
                      CheckboxListTile(
                        value: t.boldHeader,
                        onChanged: (v) => setState(() => _draft = t.copyWith(boldHeader: v ?? false)),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: AppColors.mintDark,
                        title: const Text('Bold header & total', style: TextStyle(fontSize: 11.5)),
                      ),
                      CheckboxListTile(
                        value: t.tightSpacing,
                        onChanged: (v) => setState(() => _draft = t.copyWith(tightSpacing: v ?? false)),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: AppColors.mintDark,
                        title: const Text('Mode hemat spasi', style: TextStyle(fontSize: 11.5)),
                        subtitle: const Text('Menghemat ~20% kertas', style: TextStyle(fontSize: 10)),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: t.density,
                        decoration: const InputDecoration(labelText: 'Kepadatan cetak'),
                        items: const [
                          DropdownMenuItem(value: 'normal', child: Text('Normal (203 DPI)')),
                          DropdownMenuItem(value: 'high', child: Text('Ekstra pekat (High Density)')),
                        ],
                        onChanged: (v) => setState(() => _draft = t.copyWith(density: v)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Footer
              const _SectionLabel('Footer & Pesan'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      _Field(
                        label: 'Pesan penutup',
                        value: t.footerMessage,
                        maxLines: 2,
                        onChanged: (v) => setState(() => _draft = t.copyWith(footerMessage: v)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Pratinjau
              const _SectionLabel('Pratinjau Kertas Thermal 80mm'),
              _ThermalPreview(
                template: t,
                npwp: _merchantNpwp,
                merchantAddress: _merchantAddress,
              ),
              const SizedBox(height: 16),

              FilledButton.icon(
                onPressed: _saving ? null : () => _save(t),
                icon: _saving
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.midnight),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_saving ? 'Menyimpan…' : 'Simpan & Terapkan Template'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _save(ReceiptTemplate template) async {
    setState(() => _saving = true);
    try {
      // Simpan ke SERVER (sumber kebenaran) + cache lokal (offline).
      try {
        await ref
            .read(apiClientProvider)
            .patch('/merchants/me/receipt-template', data: template.toJson());
      } catch (_) {
        // Offline: tetap simpan lokal, akan tersinkron saat online.
      }
      await ref.read(databaseProvider).setMeta(_templateKey, jsonEncode(template.toJson()));
      ref.invalidate(receiptTemplateProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Template struk disimpan.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _ThermalPreview extends StatelessWidget {
  const _ThermalPreview({
    required this.template,
    required this.npwp,
    required this.merchantAddress,
  });

  final ReceiptTemplate template;

  /// NPWP gerai dari profil merchant (bukan disimpan di template).
  final String npwp;

  /// Alamat & kontak gabungan dari profil merchant.
  final String merchantAddress;

  @override
  Widget build(BuildContext context) {
    final compact = template.fontType == 'B';
    final base = compact ? 9.0 : 10.0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (template.printLogo)
            const Padding(
              padding: EdgeInsets.only(bottom: 6),
              child: Icon(Icons.local_cafe, size: 20, color: AppColors.midnight),
            ),
          Text(
            template.header1,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: base + 1,
              fontWeight: template.boldHeader ? FontWeight.w800 : FontWeight.w500,
              fontFamily: 'monospace',
            ),
          ),
          if (template.header2.isNotEmpty)
            Text(
              template.header2,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: base - 1, fontFamily: 'monospace'),
            ),
          if (template.address.isNotEmpty || merchantAddress.isNotEmpty)
            Text(
              template.address.isNotEmpty ? template.address : merchantAddress,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: base - 1.5, fontFamily: 'monospace', color: AppColors.slate),
            ),
          if (template.showNpwp && npwp.isNotEmpty)
            Text(
              'NPWP: $npwp',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: base - 1.5, fontFamily: 'monospace', color: AppColors.slate),
            ),
          const SizedBox(height: 6),
          Text(
            '--------------------------------',
            style: TextStyle(fontSize: base - 1, fontFamily: 'monospace'),
          ),
          Text(
            '24/10/2024 14:35  Kasir: Siti',
            style: TextStyle(fontSize: base - 1, fontFamily: 'monospace'),
          ),
          Text(
            '#INV-20241024-0042  Meja 08',
            style: TextStyle(fontSize: base - 1, fontFamily: 'monospace'),
          ),
          Text(
            '--------------------------------',
            style: TextStyle(fontSize: base - 1, fontFamily: 'monospace'),
          ),
          Text(
            '1x Es Kopi Susu Aren (L)  22.000',
            style: TextStyle(fontSize: base - 1, fontFamily: 'monospace'),
          ),
          Text(
            '1x Butter Croissant       18.000',
            style: TextStyle(fontSize: base - 1, fontFamily: 'monospace'),
          ),
          Text(
            '--------------------------------',
            style: TextStyle(fontSize: base - 1, fontFamily: 'monospace'),
          ),
          Text(
            'TOTAL                     40.000',
            style: TextStyle(
              fontSize: base - 1,
              fontFamily: 'monospace',
              fontWeight: template.boldHeader ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            template.footerMessage,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: base - 1.5, fontFamily: 'monospace'),
          ),
          Text(
            '— SNDQ —',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: base - 2, fontFamily: 'monospace', color: AppColors.slate),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.value,
    required this.onChanged,
    this.maxLines = 1,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: value,
      maxLines: maxLines,
      onChanged: onChanged,
      decoration: InputDecoration(labelText: label),
      style: const TextStyle(fontSize: 12),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          color: AppColors.slate,
        ),
      ),
    );
  }
}