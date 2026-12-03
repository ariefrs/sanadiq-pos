# Workflow 02: Scaffold & Build Frontend (Flutter)

1. Inisialisasi proyek Flutter dengan arsitektur *Feature-First Clean Architecture*:
   - `lib/core/` (`theme/app_colors.dart`, `network/dio_client.dart`, `database/app_database.dart`, `sync/sync_service.dart`, `utils/order_number_generator.dart`)
   - `lib/features/` (`auth`, `dashboard`, `pos`, `shift_closing`, `products`, `inventories`, `outlets`, `tokens`, `reports`)
2. Konfigurasikan tema aplikasi di `app_colors.dart` mengikuti palet **Pexita Navy & Crimson** (`#0B1749` primary, `#960807` accent, `#F6F7FB` canvas) sesuai `design/` dan aturan kontras WCAG di `.agents/rules/frontend-flutter.md`.
3. Definisikan tabel lokal Drift (`local_products`, `local_categories`, `local_orders`, `local_order_details`, `local_merchant_settings`).
4. Implementasikan `SyncService` dengan interval periodik 30 menit dan listener konektivitas untuk sinkronisasi batch ke backend.
5. Bangun antarmuka POS responsif (Mobile & Tablet Split-Screen) beserta manajemen Shift Kasir (`tbl_closings`).
6. Build dan uji kompilasi target Android, iOS, dan Web (PWA).
