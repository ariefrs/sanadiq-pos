import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'network/dio_client.dart';
import 'network/admin_repository.dart';
import 'models/admin_models.dart';
import '../features/auth/auth_controller.dart';

/// Mode tema (light/dark) — tombol toggle variants di topbar.
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.light);

/// Sidebar ter-collapse (ikon saja) atau diperluas.
final sidebarCollapsedProvider = StateProvider<bool>((ref) => false);

/// Waktu timeout sesi: menandai 401 untuk redirect ke login.
final unauthorizedSignalProvider = StateProvider<int>((ref) => 0);

/// Sumber kebenaran tunggal untuk token JWT (dimutasi oleh AuthController,
/// dibaca interceptor Dio).
final tokenHolderProvider = Provider<TokenHolder>((ref) => TokenHolder());

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    holder: ref.watch(tokenHolderProvider),
    onUnauthorized: () {
      // Tunda ke microtask agar tidak menyentuh ref saat provider dispose.
      Future.microtask(() {
        ref.read(unauthorizedSignalProvider.notifier).state++;
      });
    },
  ),
);

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>(
  (ref) => AuthController(
    api: ref.watch(apiClientProvider),
    holder: ref.watch(tokenHolderProvider),
  ),
);

// ---------------------------------------------------------------------------
// Data panel admin
// ---------------------------------------------------------------------------

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(ref.watch(apiClientProvider)),
);

final dashboardProvider = FutureProvider<DashboardData>(
  (ref) => ref.watch(adminRepositoryProvider).dashboard(),
);

final merchantsProvider = FutureProvider.family<List<Merchant>, String>(
  (ref, status) => ref.watch(adminRepositoryProvider).merchants(status: status),
);

final merchantLogsProvider = FutureProvider.family<List<LogEntry>, int>(
  (ref, id) => ref.watch(adminRepositoryProvider).merchantLogs(id),
);

final packagesProvider = FutureProvider<List<TopupPackage>>(
  (ref) => ref.watch(adminRepositoryProvider).packages(),
);

final invoicesProvider = FutureProvider.family<List<TopupInvoice>, String>(
  (ref, status) => ref.watch(adminRepositoryProvider).invoices(status: status),
);

final syncLogsProvider = FutureProvider.family<List<SyncLog>, String>(
  (ref, status) => ref.watch(adminRepositoryProvider).syncLogs(status: status),
);

final notificationsProvider = FutureProvider.family<List<NotificationItem>, String>(
  (ref, type) => ref.watch(adminRepositoryProvider).notifications(type: type),
);
