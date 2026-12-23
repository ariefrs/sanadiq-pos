# Rules: Frontend (Flutter — Android, iOS, PWA)

## 1. Offline-First & Local Storage
- Gunakan **Drift (SQLite)** sebagai penyimpanan lokal utama untuk katalog produk, kategori, pengaturan fitur aktif, dan antrean transaksi (`local_orders`).
- Simpan JWT, refresh token, dan *Signed Feature License Token* di `flutter_secure_storage`.
- Saat kasir membuat order baru:
  - Generate `client_uuid` (`{MC}-{OUT_2}-{UUID_V4}`) dan `order_no` (`{MC}-ORD-{YYMMDDHHMMSS}-{OUT_2}-{DEV_2}-{SEQ_4}`) menggunakan `last_sequence` lokal perangkat yang di-increment secara atomik.
  - Simpan dengan `sync_status = 0`.
  - Kasir tetap dapat menyelesaikan order meskipun offline atau saldo token server sedang habis.

## 2. Background Sync Engine
- Gunakan `connectivity_plus` dan *periodic timer/worker* setiap **30 menit** (serta pemicu otomatis saat jaringan berubah dari offline ke online) untuk memanggil `POST /api/v1/sync/orders`.
- Kirim batch order dengan `sync_status = 0`, lalu tandai `sync_status = 1` hanya untuk `client_uuid` yang dikembalikan dalam array `synced_uuids` oleh server.

## 3. UI/UX & Accessibility (WCAG)
- Terapkan palet warna **Pexita Navy & Crimson** (sumber kanonik: `design/`):
  - Primary (Deep Navy): `#0B1749` — AppBar, navigasi aktif, teks utama. Teks di atasnya WAJIB `#FFFFFF`.
  - Accent / CTA (Crimson Red): `#960807` — khusus tombol aksi utama (**Bayar / Checkout**) dan badge keranjang. Teks di atasnya WAJIB `#FFFFFF`.
  - Canvas Background: `#F6F7FB` — latar utama.
  - Surface Card: `#FFFFFF`.
  - Border: `#DCE1EE`.
  - Success: `#15803D` | Warning: `#D97706`.
- **Kontras (WCAG AA):** DILARANG menumpuk teks `#960807` langsung di atas `#0B1749` (atau sebaliknya) — rasio kontrasnya hanya ~1.89:1. Selalu pakai teks `#FFFFFF` di atas `#0B1749` maupun `#960807`.
- Ukuran area sentuh (*hit-target*) tombol POS minimal `48x48 dp`.
- Gunakan layout adaptif: *Bottom Navigation* untuk Mobile Portrait, dan *Split-Screen* (Katalog kiri, Keranjang kanan) untuk Tablet/Desktop Landscape.
