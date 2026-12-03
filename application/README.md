# Sanadiq POS — Aplikasi Point of Sale SaaS (Offline-First)

**Sanadiq POS** adalah sistem kasir (_Point of Sale_) berbasis SaaS multi-tenant yang dirancang dengan arsitektur **offline-first**. Aplikasi ini memastikan operasional kasir tetap berjalan lancar tanpa gangguan meskipun koneksi internet terputus, dan melakukan sinkronisasi data otomatis ke server pusat saat perangkat kembali online.

---

## 🛠 Tech Stack & Arsitektur

- **Backend / Cloud API:** CodeIgniter 4 (RESTful API, Multi-tenant SaaS Architecture, JWT/Token Authentication)
- **Database Server:** MySQL / MariaDB
- **Client App (Kasir):** Flutter (Android, iOS, Windows/Desktop)
- **Local Storage (Offline-First):** SQLite / Drift / Isar / Hive (penyimpanan lokal & antrean sinkronisasi)
- **Arsitektur Data:** _Local-first persistence_ dengan mekanisme _background sync queue_ dan _conflict resolution_ berbasis timestamp / UUID.

---

## ✨ Fitur Utama

- **Transaksi Offline Penuh:** Pembuatan pesanan, perhitungan pajak/diskon, pencetakan struk (Bluetooth/USB thermal printer), dan manajemen shift kasir tetap berjalan 100% tanpa internet.
- **Sinkronisasi Otomatis (_Background Sync_):** Data transaksi, perubahan stok, dan pelanggan yang dibuat saat offline disimpan di antrean lokal dan otomatis dikirim ke API CodeIgniter 4 saat koneksi pulih.
- **Multi-Outlet & Multi-Tenant (SaaS):** Isolasi data per tenant/bisnis dengan dukungan manajemen banyak cabang dan hak akses pengguna (_Role-Based Access Control_).
- **Manajemen Inventaris & Katalog:** Sinkronisasi produk, varian, harga, serta pembaruan stok secara berkala dari server ke perangkat kasir.

---

## 📁 Struktur Direktori Proyek

```text
projects/event/saas/application/
├── backend/                  # Aplikasi Backend CodeIgniter 4 (API & Admin Panel)
│   ├── app/
│   │   ├── Controllers/Api/  # Endpoint REST API & Sync Controller
│   │   ├── Models/           # Model database & isolasi multi-tenant
│   │   ├── Filters/          # Auth JWT & Tenant Middleware
│   │   └── Database/         # Migrations & Seeders
│   ├── public/
│   └── .env
├── mobile/                   # Aplikasi Kasir Flutter (Offline-First)
│   ├── lib/
│   │   ├── core/             # Konfigurasi API client, network checker, & sync engine
│   │   ├── data/
│   │   │   ├── local/        # Skema database lokal (SQLite/Drift) & DAO
│   │   │   ├── remote/       # API service ke CodeIgniter 4
│   │   │   └── repositories/ # Implementasi offline-first repository
│   │   └── presentation/     # UI POS, kasir, laporan shift, & pengaturan
│   └── pubspec.yaml
└── README.md
```

---

## 🔄 Alur Kerja Offline-First & Sinkronisasi

1. **Read (Baca Data):** Aplikasi Flutter selalu membaca data produk, kategori, dan pelanggan langsung dari **database lokal** untuk performa instan.
2. **Write (Transaksi Baru):** Setiap transaksi kasir disimpan ke database lokal dengan status `sync_status = pending` dan identitas unik **UUID v4** (untuk mencegah duplikasi saat sinkronisasi).
3. **Push Sync (Kirim ke Server):** Layanan _sync engine_ memantau status jaringan. Saat online, data berstatus `pending` dikirim secara _batch_ ke endpoint `/api/v1/sync/push` di CodeIgniter 4.
4. **Pull Sync (Tarik Pembaruan):** Perangkat menarik pembaruan master data (harga baru, produk baru, penyesuaian stok) dari `/api/v1/sync/pull` berdasarkan parameter `last_synced_at`.

---

## 🚀 Panduan Instalasi & Pengembangan

### 1. Backend (CodeIgniter 4)

```bash
cd backend
composer install
cp env .env
```

Sesuaikan konfigurasi database dan kunci enkripsi pada file `.env`, lalu jalankan migrasi:

```bash
php spark migrate
php spark db:seed InitialSeeder
php spark serve
```

### 2. Aplikasi Kasir (Flutter)

```bash
cd mobile
flutter pub get
```

Atur _base URL_ API CodeIgniter 4 pada file konfigurasi environment Flutter Anda, lalu jalankan aplikasi:

```bash
flutter run
```

---

## 🔐 Konvensi Pengembangan

- **Primary Key Terdistribusi:** Gunakan **UUID v4** untuk entitas yang dibuat di sisi klien (transaksi, detail pesanan, log kas) agar aman dari bentrokan ID saat sinkronisasi multi-perangkat.
- **Idempotensi API:** Endpoint sinkronisasi di CodeIgniter 4 wajib bersifat _idempotent_ sehingga pengiriman ulang _payload_ yang sama tidak menggandakan transaksi atau memotong stok dua kali.
- **Soft Deletes:** Gunakan kolom `deleted_at` di server maupun lokal agar penghapusan data dapat tersinkronisasi ke seluruh perangkat kasir.
