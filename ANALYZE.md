## 1. Analisis Keamanan & Struktur Folder CodeIgniter 4 di Hostinger

• Risiko Utama (public_html vs folder public/): Fitur Git Deployment bawaan di hPanel Hostinger secara default melakukan deploy isi repositori langsung ke dalam public_html. Pada CodeIgniter 4, folder yang boleh diakses publik hanyalah folder public/, sementara app/, writable/, dan file .env wajib berada di luar jangkauan web. Jika seluruh proyek ditaruh di public_html tanpa penyesuaian, file .env (berisi kredensial database dan secret key) berisiko terbaca publik.
• Solusi Terbaik: 1. Gunakan SSH (port 65002 di Hostinger) untuk melakukan git clone secara manual ke folder di luar public_html (misalnya /home/u123456789/sanadiq-api), lalu arahkan symlink atau ubah index.php di dalam public_html agar menunjuk ke folder app/ dan system/ di luar. 2. Jika tetap menggunakan fitur Auto-Deployment Git di hPanel ke public_html, wajib tambahkan file .htaccess di root public_html untuk memblokir akses langsung ke .env, app/, writable/, vendor/, dan .git/.

## 2. Analisis Alur Pengembangan WSL → GitHub → Hostinger (SSH Keys)

• Kelebihan: Mengembangkan di lingkungan Linux (WSL) membuat lingkungan lokal Anda identik dengan server Linux Hostinger (termasuk case-sensitivity nama file dan ekstensi PHP seperti intl, mbstring, dan curl).
• Hal yang Perlu Diperhatikan:
• File .env dan vendor/: Pastikan .env dan writable/ masuk ke dalam .gitignore agar konfigurasi lokal WSL tidak menimpa konfigurasi production di Hostinger saat git pull.
• Eksekusi composer install: Pada shared hosting (Premium Web Hosting), RAM dibatasi (sekitar 1 GB – 2 GB). Menjalankan composer update langsung di server sering kali gagal (out of memory). Biasakan menjalankan composer install --no-dev --optimize-autoloader di WSL, pastikan composer.lock ikut di-push, dan di server cukup jalankan composer install --no-dev (atau deploy folder vendor yang sudah teroptimasi jika perlu).
• Hak Akses Folder (chmod): Setelah git pull pertama kali, pastikan folder writable/ beserta subfoldernya (cache, logs, session) memiliki izin tulis yang sesuai agar CI4 tidak mengalami error 500.

## 3. Analisis Kapasitas Shared Hosting vs. Batch Sync 30 Menit

Paket Hostinger Premium merupakan shared hosting dengan batasan resource seperti 1 CPU Core, 1–2 GB RAM, serta batas proses aktif (Entry Processes / NPROC).
• Keuntungan Offline-First: Aplikasi POS tidak mengirim request HTTP setiap kali kasir menekan tombol bayar. Ini sangat menghemat CPU/Entry Processes hosting Anda karena beban server hanya terjadi saat sinkronisasi.
• Potensi Risiko Thundering Herd (Lonjakan Bersamaan): Jika ratusan merchant binaan Pexita menyalakan aplikasi pada jam buka toko yang sama (misalnya pukul 08.00 WIB) dan semuanya menjalankan timer 30 menit secara serentak (08.30, 09.00, 09.30), server Hostinger akan menerima lonjakan payload besar secara bersamaan dan berisiko memicu error 503 Resource Limit Reached.
• Solusi Wajib di Sisi APK & API: 1. Tambahkan Random Jitter: Jangan kunci interval tepat 30 menit untuk semua perangkat. Tambahkan variasi acak (jitter) misalnya 30 menit ± 1–5 menit per perangkat agar waktu sinkronisasi antar merchant tersebar merata. 2. Desain API Idempotent & Batch: Kirim transaksi dalam bentuk array batch (maksimal 50–100 transaksi per request) menggunakan UUID v4 yang di-generate di perangkat Android sebagai transaction_uuid. Di sisi CI4, gunakan INSERT IGNORE atau ON DUPLICATE KEY UPDATE berdasarkan transaction_uuid tersebut. Tujuannya: jika koneksi internet merchant terputus di tengah proses sync dan APK mengulang pengiriman 30 menit kemudian, data transaksi tidak akan tercatat ganda (double). 3. Pisahkan Sinkronisasi Master Data vs. Transaksi: Transaksi kasir dikirim (push) tiap 30 menit, sedangkan pembaruan katalog menu/harga dari pusat (pull) cukup dilakukan sekali saat kasir membuka shift (opening) atau saat ditekan manual.

## 4. Kapan Harus Migrasi dari Shared Hosting ke VPS?

Alur ini sangat sehat untuk 1 hingga ±150 merchant aktif yang melakukan sinkronisasi berkala. Anda sebaiknya mulai memindahkan backend API CI4 dan database MySQL ke VPS apabila muncul tanda-tanda berikut:
• Grafik Resource Usage di hPanel sering menyentuh batas CPU atau Entry Processes pada jam sibuk kuliner (jam makan siang 11.30–13.30 dan makan malam 18.00–20.30).
• Ukuran database mendekati batas 3 GB per database di paket Web Hosting.
• Pexita membutuhkan fitur real-time seperti notifikasi pesanan dapur (kitchen display), monitoring omzet live per detik, atau integrasi webhook pembayaran instan yang tidak cocok menunggu siklus 30 menit.
