import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';

class _NavItem {
  const _NavItem(this.route, this.label, this.icon, this.selectedIcon);
  final String route;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const _navItems = <_NavItem>[
  _NavItem('/dashboard', 'Dashboard', Icons.dashboard_outlined, Icons.dashboard),
  _NavItem('/merchants', 'Merchants', Icons.storefront_outlined, Icons.storefront),
  _NavItem('/packages', 'Top-Up Packages', Icons.card_giftcard_outlined, Icons.card_giftcard),
  _NavItem('/invoices', 'Top-Up Invoices', Icons.receipt_long_outlined, Icons.receipt_long),
  _NavItem('/sync-logs', 'Sync & Order Logs', Icons.sync_outlined, Icons.sync),
  _NavItem('/notifications', 'Notifications', Icons.notifications_outlined, Icons.notifications),
];

/// Cangkang utama admin: sidebar navigasi + topbar + area konten.
class AdminShell extends ConsumerWidget {
  const AdminShell({super.key, required this.child, required this.currentPath});

  final Widget child;
  final String currentPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final collapsed = ref.watch(sidebarCollapsedProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;

    final sidebarBg = dark ? AppColors.inverseSurface : AppColors.surfaceContainerLowest;

    return Scaffold(
      body: Row(
        children: [
          // Sidebar
          Container(
            width: collapsed ? 72 : 248,
            color: sidebarBg,
            child: Column(
              children: [
                _SidebarHeader(collapsed: collapsed),
                const Divider(height: 1),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    children: [
                      _SectionLabel(visible: !collapsed),
                      for (final item in _navItems)
                        _NavTile(
                          item: item,
                          collapsed: collapsed,
                          active: currentPath == item.route,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Area utama
          Expanded(
            child: Column(
              children: [
                _TopBar(adminName: auth.name ?? 'Super Admin', adminEmail: auth.email),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarHeader extends ConsumerWidget {
  const _SidebarHeader({required this.collapsed});
  final bool collapsed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final textColor = dark ? AppColors.inverseOnSurface : AppColors.onSurface;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: collapsed ? 12 : 16, vertical: 14),
      child: collapsed
          ? Center(
              child: Tooltip(
                message: AppConfig.appName,
                child: Image.asset('assets/images/sndq_mark.png', width: 40, height: 40),
              ),
            )
          : Row(
              children: [
                Image.asset('assets/images/sndq_logo.png', width: 40, height: 42, fit: BoxFit.contain),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppConfig.appName,
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: textColor,
                        ),
                      ),
                      Text(
                        AppConfig.tagline,
                        style: TextStyle(fontFamily: 'Inter', fontSize: 10, color: textColor.withValues(alpha: 0.6)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Collapse sidebar',
                  icon: Icon(Icons.menu_open, size: 20, color: textColor.withValues(alpha: 0.7)),
                  onPressed: () => ref.read(sidebarCollapsedProvider.notifier).state = true,
                ),
              ],
            ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.visible});
  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      child: Text(
        'MENU',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
          color: (dark ? AppColors.inverseOnSurface : AppColors.onSurfaceVariant).withValues(alpha: 0.55),
        ),
      ),
    );
  }
}

class _NavTile extends ConsumerWidget {
  const _NavTile({required this.item, required this.collapsed, required this.active});

  final _NavItem item;
  final bool collapsed;
  final bool active;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final activeBg = dark ? AppColors.midnightSoft : AppColors.surfaceMuted;
    final activeFg = dark ? AppColors.inverseOnSurface : AppColors.onSurface;
    final idleFg = dark ? AppColors.inverseOnSurface.withValues(alpha: 0.72) : AppColors.onSurfaceVariant;

    final tile = InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () {
        context.go(item.route);
        if (collapsed) {
          // tetap collapsed; tidak mengubah state
        }
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 12, vertical: 10),
        decoration: BoxDecoration(
          color: active ? activeBg : null,
          borderRadius: BorderRadius.circular(10),
        ),
        child: collapsed
            ? Center(
                child: Tooltip(
                  message: item.label,
                  child: Icon(
                    active ? item.selectedIcon : item.icon,
                    size: 22,
                    color: active ? activeFg : idleFg,
                  ),
                ),
              )
            : Row(
                children: [
                  Icon(active ? item.selectedIcon : item.icon, size: 20, color: active ? activeFg : idleFg),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.label,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13.5,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                        color: active ? activeFg : idleFg,
                      ),
                    ),
                  ),
                  if (active)
                    Container(width: 4, height: 4, decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle)),
                ],
              ),
      ),
    );

    return Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: tile);
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar({required this.adminName, this.adminEmail});
  final String adminName;
  final String? adminEmail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final collapsed = ref.watch(sidebarCollapsedProvider);
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: dark ? AppColors.midnightSoft : AppColors.surfaceContainerLowest,
        border: Border(bottom: BorderSide(color: theme.dividerColor)),
      ),
      child: Row(
        children: [
          // Toggle collapse (saat collapsed) + judul bagian.
          if (collapsed)
            IconButton(
              tooltip: 'Expand sidebar',
              icon: Icon(Icons.menu, color: Theme.of(context).colorScheme.onSurface),
              onPressed: () => ref.read(sidebarCollapsedProvider.notifier).state = false,
            ),
          const Spacer(),
          IconButton(
            tooltip: isDark ? 'Mode terang' : 'Mode gelap',
            icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            onPressed: () => ref.read(themeModeProvider.notifier).state =
                isDark ? ThemeMode.light : ThemeMode.dark,
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Notifikasi',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.go('/notifications'),
          ),
          const SizedBox(width: 8),
          const _AdminAvatar(),
          const SizedBox(width: 10),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(adminName, style: theme.textTheme.titleSmall),
              if (adminEmail != null)
                Text(adminEmail!, style: theme.textTheme.labelSmall),
            ],
          ),
          const SizedBox(width: 12),
          PopupMenuButton<String>(
            icon: const Icon(Icons.expand_more, size: 20),
            tooltip: 'Menu akun',
            onSelected: (v) {
              if (v == 'logout') ref.read(authControllerProvider.notifier).logout();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'logout', child: Text('Keluar (Logout)')),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdminAvatar extends StatelessWidget {
  const _AdminAvatar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(
        color: AppColors.accent,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.shield_outlined, color: Colors.white, size: 20),
    );
  }
}