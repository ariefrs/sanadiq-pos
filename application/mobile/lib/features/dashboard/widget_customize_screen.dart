import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';

/// Satu widget dashboard yang bisa diatur urutan & visibilitasnya.
class DashboardWidget {
  const DashboardWidget({
    required this.id,
    required this.title,
    required this.description,
    required this.badge,
    required this.icon,
    this.mandatory = false,
  });

  final String id;
  final String title;
  final String description;
  final String badge;
  final IconData icon;
  final bool mandatory;
}

const kDashboardWidgets = <DashboardWidget>[
  DashboardWidget(
    id: 'kpi',
    title: 'Ringkasan Omzet & Quick KPI',
    description: 'Omzet, transaksi, rata-rata keranjang, rasio void',
    badge: 'Wajib',
    icon: Icons.speed,
    mandatory: true,
  ),
  DashboardWidget(
    id: 'payments',
    title: 'Metode Bayar & Kas',
    description: 'Komposisi QRIS, tunai, transfer, e-wallet',
    badge: 'Finansial',
    icon: Icons.payments_outlined,
  ),
  DashboardWidget(
    id: 'hourly',
    title: 'Grafik Jam Ramai (Peak)',
    description: 'Trafik order per jam & rekomendasi shift',
    badge: 'Operasional',
    icon: Icons.schedule,
  ),
  DashboardWidget(
    id: 'products',
    title: 'Produk Terlaris & Menu',
    description: 'Ranking produk berdasarkan omzet',
    badge: 'Menu',
    icon: Icons.local_cafe_outlined,
  ),
  DashboardWidget(
    id: 'categories',
    title: 'Performa per Kategori',
    description: 'Ringkasan penjualan teragregasi per kategori produk',
    badge: 'Menu',
    icon: Icons.category_outlined,
  ),
  DashboardWidget(
    id: 'stock',
    title: 'Stok Kritis & Mutasi',
    description: 'Item di bawah minimum & ringkasan mutasi',
    badge: 'Inventori',
    icon: Icons.inventory_2_outlined,
  ),
  DashboardWidget(
    id: 'branches',
    title: 'Performa Multi-Cabang',
    description: 'Kontribusi omzet tiap outlet',
    badge: 'Multi-Cabang',
    icon: Icons.storefront_outlined,
  ),
  DashboardWidget(
    id: 'audit',
    title: 'Audit Laci Kas & Shift',
    description: 'Selisih kas per shift & status tutup kasir',
    badge: 'Kasir',
    icon: Icons.lock_outline,
  ),
  DashboardWidget(
    id: 'tokens',
    title: 'Konsumsi Token & Fastify',
    description: 'Pemakaian token cloud & sinkronisasi',
    badge: 'SaaS Dev',
    icon: Icons.bolt,
  ),
];

/// Konfigurasi tampilan dashboard (disimpan lokal per perangkat).
class DashboardLayout {
  const DashboardLayout({
    this.order = const [
      'kpi', 'payments', 'hourly', 'products', 'categories', 'stock', 'branches', 'audit', 'tokens',
    ],
    this.hidden = const {'tokens'},
    this.density = 'standard',
    this.autoHide = true,
  });

  final List<String> order;
  final Set<String> hidden;
  final String density; // standard | compact
  final bool autoHide;

  bool isVisible(String id) {
    final widget = kDashboardWidgets.firstWhere((w) => w.id == id);
    if (widget.mandatory) return true;
    return !hidden.contains(id);
  }

  int get visibleCount => kDashboardWidgets.where((w) => isVisible(w.id)).length;

  DashboardLayout copyWith({
    List<String>? order,
    Set<String>? hidden,
    String? density,
    bool? autoHide,
  }) {
    return DashboardLayout(
      order: order ?? this.order,
      hidden: hidden ?? this.hidden,
      density: density ?? this.density,
      autoHide: autoHide ?? this.autoHide,
    );
  }

  Map<String, dynamic> toJson() => {
        'order': order,
        'hidden': hidden.toList(),
        'density': density,
        'autoHide': autoHide,
      };

  factory DashboardLayout.fromJson(Map<String, dynamic> json) {
    final order = (json['order'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .where((id) => kDashboardWidgets.any((w) => w.id == id))
        .toList();

    // Pastikan semua widget terwakili (termasuk yang baru ditambahkan).
    for (final w in kDashboardWidgets) {
      if (!order.contains(w.id)) order.add(w.id);
    }

    return DashboardLayout(
      order: order,
      hidden: (json['hidden'] as List<dynamic>? ?? const ['tokens'])
          .map((e) => e.toString())
          .toSet(),
      density: json['density'] as String? ?? 'standard',
      autoHide: json['autoHide'] as bool? ?? true,
    );
  }
}

const _layoutKey = 'dashboard_layout';

final dashboardLayoutProvider = FutureProvider<DashboardLayout>((ref) async {
  final raw = await ref.watch(databaseProvider).getMeta(_layoutKey);
  if (raw == null || raw.isEmpty) return const DashboardLayout();
  try {
    return DashboardLayout.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  } catch (_) {
    return const DashboardLayout();
  }
});

class WidgetCustomizeScreen extends ConsumerStatefulWidget {
  const WidgetCustomizeScreen({super.key});

  @override
  ConsumerState<WidgetCustomizeScreen> createState() => _WidgetCustomizeScreenState();
}

class _WidgetCustomizeScreenState extends ConsumerState<WidgetCustomizeScreen> {
  DashboardLayout? _draft;
  bool _saving = false;

  static const _presets = <String, List<String>>{
    'Lengkap': ['kpi', 'payments', 'hourly', 'products', 'stock', 'branches', 'audit', 'tokens'],
    'Kasir Simpel': ['kpi', 'payments', 'hourly', 'products'],
    'Manajerial': ['kpi', 'payments', 'products', 'stock', 'branches', 'audit'],
  };

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(dashboardLayoutProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kustomisasi Dashboard'),
        actions: [
          TextButton(
            onPressed: () => setState(() => _draft = const DashboardLayout()),
            child: const Text('Reset', style: TextStyle(color: AppColors.cloudWhite, fontSize: 12)),
          ),
        ],
      ),
      body: loaded.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, __) => Center(child: Text('$e')),
        data: (saved) {
          final layout = _draft ?? saved;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text(
                      'Susun kartu statistik dan sembunyikan modul yang tidak dipakai '
                      'agar dashboard tetap ringkas dan cepat.',
                      style: TextStyle(fontSize: 11.5, color: AppColors.slate, height: 1.4),
                    ),
                    const SizedBox(height: 14),

                    const _SectionLabel('PRESET SUSUNAN CEPAT'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final preset in _presets.entries)
                          ActionChip(
                            label: Text(preset.key, style: const TextStyle(fontSize: 11)),
                            onPressed: () => setState(() {
                              final next = layout.copyWith(
                                order: [
                                  ...preset.value,
                                  ...kDashboardWidgets
                                      .map((w) => w.id)
                                      .where((id) => !preset.value.contains(id)),
                                ],
                                hidden: kDashboardWidgets
                                    .where((w) => !w.mandatory && !preset.value.contains(w.id))
                                    .map((w) => w.id)
                                    .toSet(),
                              );
                              _draft = next;
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.mint.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.widgets_outlined, size: 16, color: AppColors.mintDark),
                          const SizedBox(width: 8),
                          Text(
                            '${layout.visibleCount} dari ${kDashboardWidgets.length} widget tampil',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.mintDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    const _SectionLabel('URUTAN WIDGET DASHBOARD'),
                    const Text(
                      'Tahan ikon ⋮⋮ untuk menggeser urutan',
                      style: TextStyle(fontSize: 10, color: AppColors.slate),
                    ),
                    const SizedBox(height: 8),
                    ReorderableListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      buildDefaultDragHandles: false,
                      itemCount: layout.order.length,
                      onReorder: (oldIndex, newIndex) {
                        final order = [...layout.order];
                        if (newIndex > oldIndex) newIndex -= 1;
                        final item = order.removeAt(oldIndex);
                        order.insert(newIndex, item);
                        setState(() => _draft = layout.copyWith(order: order));
                      },
                      itemBuilder: (context, index) {
                        final id = layout.order[index];
                        final widget = kDashboardWidgets.firstWhere((w) => w.id == id);
                        final visible = layout.isVisible(id);

                        return Card(
                          key: ValueKey(id),
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Opacity(
                            opacity: visible ? 1 : 0.55,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              child: Row(
                                children: [
                                  ReorderableDragStartListener(
                                    index: index,
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 4),
                                      child: Icon(Icons.drag_indicator,
                                          size: 18, color: AppColors.slate),
                                    ),
                                  ),
                                  Icon(widget.icon, size: 17, color: AppColors.midnight),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                widget.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 5, vertical: 1),
                                              decoration: BoxDecoration(
                                                color: widget.mandatory
                                                    ? AppColors.mint
                                                    : AppColors.surfaceMuted,
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                widget.badge,
                                                style: TextStyle(
                                                  fontSize: 8,
                                                  fontWeight: FontWeight.w800,
                                                  color: widget.mandatory ? Colors.white : AppColors.midnight,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        Text(
                                          widget.description,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 9.5, color: AppColors.slate),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Switch(
                                    value: visible,
                                    onChanged: widget.mandatory
                                        ? null
                                        : (v) {
                                            final hidden = {...layout.hidden};
                                            if (v) {
                                              hidden.remove(id);
                                            } else {
                                              hidden.add(id);
                                            }
                                            setState(() =>
                                                _draft = layout.copyWith(hidden: hidden));
                                          },
                                    activeThumbColor: AppColors.mintDark,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),

                    const _SectionLabel('KERAPATAN TAMPILAN'),
                    Row(
                      children: [
                        for (final entry in const [
                          ('standard', 'Standar', 'Kartu lega, mudah dibaca'),
                          ('compact', 'Ringkas', 'Lebih banyak data per layar'),
                        ])
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => setState(
                                    () => _draft = layout.copyWith(density: entry.$1)),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: layout.density == entry.$1
                                        ? AppColors.mint.withValues(alpha: 0.15)
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: layout.density == entry.$1
                                          ? AppColors.mintDark
                                          : AppColors.border,
                                      width: layout.density == entry.$1 ? 2 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            entry.$2,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const Spacer(),
                                          if (layout.density == entry.$1)
                                            const Icon(Icons.check_circle,
                                                size: 15, color: AppColors.mintDark),
                                        ],
                                      ),
                                      Text(
                                        entry.$3,
                                        style: const TextStyle(
                                            fontSize: 9.5, color: AppColors.slate),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Card(
                      child: SwitchListTile(
                        value: layout.autoHide,
                        onChanged: (v) =>
                            setState(() => _draft = layout.copyWith(autoHide: v)),
                        activeThumbColor: AppColors.mintDark,
                        title: const Text(
                          'Auto-hide modul non-aktif',
                          style: TextStyle(fontSize: 12.5),
                        ),
                        subtitle: const Text(
                          'Widget yang bergantung pada modul SaaS non-aktif disembunyikan otomatis',
                          style: TextStyle(fontSize: 10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _saving ? null : () => _save(layout),
                          icon: _saving
                              ? const SizedBox(
                                  height: 16,
                                  width: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: AppColors.midnight),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(_saving ? 'Menyimpan…' : 'Simpan Susunan Widget'),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: _saving
                              ? null
                              : () async {
                                  await _save(layout);
                                  if (context.mounted) Navigator.pop(context);
                                },
                          child: const Text(
                            'Terapkan & Lihat Dashboard',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _save(DashboardLayout layout) async {
    setState(() => _saving = true);
    try {
      await ref
          .read(databaseProvider)
          .setMeta(_layoutKey, jsonEncode(layout.toJson()));
      ref.invalidate(dashboardLayoutProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Susunan widget disimpan.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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
