import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../dashboard/dashboard_screen.dart';
import '../history/transaction_history_screen.dart';
import '../pos/pos_screen.dart';
import '../products/products_screen.dart';
import '../settings/settings_screen.dart';
import '../shift/shift_screen.dart';
import '../tokens/tokens_screen.dart';
import '../users/users_screen.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _ShellTab {
  const _ShellTab(this.label, this.icon, this.page);

  final String label;
  final IconData icon;
  final Widget page;
}

class _AppShellState extends ConsumerState<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final isOwner = (auth.user?['role_id'] as int? ?? 3) == 2;

    // Menu mengikuti fitur yang benar-benar aktif (feature gating).
    final features = ref.watch(activeFeaturesProvider);
    final shiftEnabled = features.maybeWhen(
      data: (set) => set.contains('CASHIER_SHIFT'),
      orElse: () => false,
    );
    final productsEnabled = features.maybeWhen(
      data: (set) => set.contains('PRODUCTS'),
      orElse: () => false,
    );
    final usersEnabled = features.maybeWhen(
      data: (set) => set.contains('USER_MANAGEMENT'),
      orElse: () => false,
    );

    final tabs = <_ShellTab>[
      if (isOwner) const _ShellTab('Dashboard', Icons.dashboard_outlined, DashboardScreen()),
      const _ShellTab('Kasir', Icons.point_of_sale_outlined, PosScreen()),
      if (productsEnabled) const _ShellTab('Produk', Icons.inventory_2_outlined, ProductsScreen()),
      const _ShellTab('Penjualan', Icons.receipt_long_outlined, TransactionHistoryScreen()),
      if (shiftEnabled) const _ShellTab('Shift', Icons.schedule_outlined, ShiftScreen()),
      if (isOwner && usersEnabled) const _ShellTab('Pengguna', Icons.group_outlined, UsersScreen()),
      if (isOwner) const _ShellTab('Token', Icons.toll_outlined, TokensScreen()),
      const _ShellTab('Pengaturan', Icons.settings_outlined, SettingsScreen()),
    ];

    // Jaga indeks tetap valid saat jumlah tab berubah (mis. fitur dinonaktifkan).
    final index = _index.clamp(0, tabs.length - 1);

    return Scaffold(
      body: IndexedStack(index: index, children: tabs.map((t) => t.page).toList()),
      bottomNavigationBar: _ScrollableBottomNav(
        tabs: tabs,
        index: index,
        onSelected: (i) {
          setState(() => _index = i);
          if (tabs[i].label == 'Penjualan') {
            ref.read(historyRefreshProvider.notifier).state++;
          } else if (tabs[i].label == 'Dashboard') {
            ref.read(dashboardRefreshProvider.notifier).state++;
          }
        },
      ),
      floatingActionButton: index == 0
          ? FloatingActionButton.small(
              backgroundColor: AppColors.midnight,
              foregroundColor: AppColors.cloudWhite,
              tooltip: 'Menu akun',
              onPressed: () => _showAccountSheet(context, isOwner),
              child: const Icon(Icons.person_outline),
            )
          : null,
    );
  }

  void _showAccountSheet(BuildContext context, bool isOwner) {
    final auth = ref.read(authControllerProvider);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.cloudWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                (auth.user?['name'] as String?) ?? 'Pengguna',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.midnight),
              ),
              Text(
                '${auth.user?['email'] ?? ''} · ${isOwner ? 'Owner' : 'Kasir'}',
                style: const TextStyle(fontSize: 12, color: AppColors.slate),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 16, color: AppColors.slate),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Versi ${AppConfig.appVersion} (build ${AppConfig.buildNumber})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.midnight,
                        ),
                      ),
                    ),
                    Text(
                      'Server: tersambung',
                      style: const TextStyle(fontSize: 11, color: AppColors.slate),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(context);
                  await ref.read(syncServiceProvider).syncNow();
                  ref.invalidate(pendingSyncCountProvider);
                  ref.invalidate(billingProvider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Sinkronisasi manual dijalankan.')),
                    );
                  }
                },
                icon: const Icon(Icons.sync),
                label: const Text('Sinkronkan sekarang'),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: () async {
                  Navigator.pop(context);
                  await ref.read(authControllerProvider.notifier).logout();
                },
                icon: const Icon(Icons.logout),
                label: const Text('Keluar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Footer menu yang bisa digeser horizontal.
///
/// `NavigationBar` Material menata destinasi dengan lebar sama dan mulai
/// bertabrakan saat lebih dari 5 item. Bar kustom ini memberi tiap item lebar
/// tetap (ikon + label) dan menggeser baris saat tidak muat, sehingga ikon dan
/// label tetap rapi. Label selalu tampil — termasuk "Pengaturan".
class _ScrollableBottomNav extends StatelessWidget {
  const _ScrollableBottomNav({
    required this.tabs,
    required this.index,
    required this.onSelected,
  });

  final List<_ShellTab> tabs;
  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.cloudWhite,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              for (var i = 0; i < tabs.length; i++)
                _NavItem(
                  tab: tabs[i],
                  selected: i == index,
                  onTap: () => onSelected(i),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.tab, required this.selected, required this.onTap});

  final _ShellTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.midnight : AppColors.slate;

    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 74,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(tab.icon, size: 22, color: color),
              const SizedBox(height: 3),
              Text(
                tab.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: color,
                ),
              ),
              Container(
                margin: const EdgeInsets.only(top: 4),
                height: 3,
                width: 18,
                decoration: BoxDecoration(
                  color: selected ? AppColors.midnight : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}