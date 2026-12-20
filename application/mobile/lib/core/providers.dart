import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/network/dio_client.dart';
import '../core/storage/secure_store.dart';
import '../core/sync/sync_service.dart';
import '../core/utils/order_number_generator.dart';
import '../features/auth/auth_controller.dart';

final secureStoreProvider = Provider<SecureStore>((ref) => SecureStore());

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(store: ref.watch(secureStoreProvider));
});

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final orderNumberGeneratorProvider = Provider<OrderNumberGenerator>((ref) {
  return OrderNumberGenerator(ref.watch(databaseProvider));
});

final syncServiceProvider = Provider<SyncService>((ref) {
  final service = SyncService(
    db: ref.watch(databaseProvider),
    api: ref.watch(apiClientProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(
    api: ref.watch(apiClientProvider),
    store: ref.watch(secureStoreProvider),
    db: ref.watch(databaseProvider),
    sync: ref.watch(syncServiceProvider),
  );
});

/// Ringkasan billing merchant (saldo token + status).
final billingProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.isAuthenticated) return const {};
  final api = ref.watch(apiClientProvider);
  return api.get('/merchants/me/billing');
});

/// Katalog produk lokal (offline-first).
final productsProvider =
    FutureProvider.autoDispose.family<List<LocalProduct>, ({String query, int? categoryId})>(
  (ref, args) async {
    final db = ref.watch(databaseProvider);
    return db.searchProducts(query: args.query, categoryId: args.categoryId);
  },
);

final categoriesProvider = FutureProvider.autoDispose<List<LocalCategory>>((ref) async {
  return ref.watch(databaseProvider).allCategories();
});

final pendingSyncCountProvider = FutureProvider.autoDispose<int>((ref) async {
  return ref.watch(databaseProvider).countUnsyncedOrders();
});

/// Fitur modular yang aktif untuk merchant.
///
/// Sumber utama server (`/settings/catalog`); bila offline, pakai cache lokal
/// yang diisi saat login. Dipakai untuk menyembunyikan menu yang belum dibeli.
final activeFeaturesProvider = FutureProvider<Set<String>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.isAuthenticated) return <String>{};

  final api = ref.watch(apiClientProvider);
  final db = ref.watch(databaseProvider);

  try {
    final res = await api.get('/settings/catalog');
    final rows = (res['data'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();
    final enabled = rows
        .where((f) => (f['is_enabled'] as int? ?? 0) == 1)
        .map((f) => f['feature_key'] as String)
        .toSet();

    // Segarkan cache lokal agar konsisten saat offline.
    await db.replaceSettings(
      rows
          .map(
            (f) => LocalSettingsCompanion.insert(
              featureKey: f['feature_key'] as String,
              name: (f['name'] as String?) ?? f['feature_key'] as String,
              isEnabled: Value((f['is_enabled'] as int? ?? 0) == 1),
              feePerOrder: Value((f['fee_per_order'] as num?)?.toInt() ?? 0),
            ),
          )
          .toList(),
    );
    return enabled;
  } catch (_) {
    final cached = await db.select(db.localSettings).get();
    return cached.where((s) => s.isEnabled).map((s) => s.featureKey).toSet();
  }
});

/// Helper: apakah fitur tertentu aktif.
final hasFeatureProvider = Provider.family<bool, String>((ref, featureKey) {
  final features = ref.watch(activeFeaturesProvider);
  return features.maybeWhen(
    data: (set) => set.contains(featureKey),
    orElse: () => false,
  );
});

/// Apakah onboarding sudah pernah diselesaikan (flag di SQLite lokal).
final onboardingDoneProvider = FutureProvider<bool>((ref) async {
  try {
    final value = await ref
        .watch(databaseProvider)
        .getMeta('onboarding_done')
        .timeout(const Duration(seconds: 8));
    return value == '1';
  } catch (_) {
    // DB lokal gagal terbuka atau melambat (mis. isolate drift tak kunjung
    // siap di sebagian perangkat): anggap belum onboarding agar layar splash
    // tidak menggantung tanpa akhir — pengguna tetap bisa masuk ke onboarding.
    return false;
  }
});

/// Helper: decode user JSON dari secure storage.
Map<String, dynamic>? decodeUser(String? json) {
  if (json == null || json.isEmpty) return null;
  try {
    return jsonDecode(json) as Map<String, dynamic>;
  } catch (_) {
    return null;
  }
}
