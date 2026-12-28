SCREENSHOT UNTUK PANDUAN — folder docs/images/

STATUS: 6 dari 14 sudah tertangkap otomatis (via build web + Chromium headless).
Yang belum, silakan ambil dari perangkat/emulator lalu letakkan di folder ini.

SUDAH ADA (tertangkap otomatis):
  01-onboarding.png        Layar onboarding (tur 2 langkah)
  02-masuk.png             Layar Masuk (email + password)
  03-daftar-merchant.png   Layar Daftar Merchant
  05-menu-akun.png         Menu akun (bottom sheet: sinkronkan sekarang, keluar)
  06-kasir.png             Layar Kasir (katalog produk tidak aktif -> Tambah Item Manual)
  14-pengaturan.png        Layar Pengaturan (profil, merchant, printer, template struk)

BELUM ADA (perlu tangkapan dari perangkat/emulator):
  07-keranjang.png         Keranjang dengan total belanja
  08-pembayaran.png        Layar pembayaran (pilih metode)
  09-struk.png             Dialog cetak struk setelah pembayaran
  10-dashboard.png         Dashboard Analitik Bisnis (owner)
  11-topup.png             Layar Top Up Token (paket + slider nominal)
  12-topup-invoice.png     Instruksi pembayaran top-up
  13-bukti-transfer.png    Formulir unggah bukti transfer
  15-printer.png           Pemindaian printer Bluetooth

CATATAN: dashboard & top-up butuh data dari server; di lingkungan headless
(browser tanpa GPU) request-nya gagal, jadi tangkap dari HP/emulator asli.

Setelah file diletakkan, buka docs/panduan-pengguna.html — placeholder
"[SCREENSHOT DIPERLUKAN]" akan tergantikan gambar.
