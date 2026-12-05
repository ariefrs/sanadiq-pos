<?php
declare(strict_types=1);

/**
 * Panduan Pengguna SNDQ — cara memulai dan memakai aplikasi kasir.
 * Bergaya sama dengan halaman beranda/pendaftaran (brand SNDQ).
 */
?>
<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Panduan Pengguna — SNDQ</title>
<meta name="description" content="Panduan memulai dan memakai SNDQ — Solusi Niaga & Qasir untuk UMKM kuliner.">
<link rel="icon" type="image/png" sizes="64x64" href="/assets/img/favicon.png">
<link rel="shortcut icon" href="/favicon.ico">
<link rel="apple-touch-icon" href="/assets/img/favicon.png">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
<style>
  :root {
    --navy: #0B1749;
    --navy-hover: #14266B;
    --crimson: #960807;
    --crimson-hover: #B00A09;
    --canvas: #F6F7FB;
    --surface: #FFFFFF;
    --border: #DCE1EE;
    --text-primary: #0B1749;
    --text-secondary: #475569;
    --text-muted: #94A3B8;
    --pale-navy: #E8ECF7;
    --pale-red: #FCEAEA;
    --success: #15803D;
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  html { scroll-behavior: smooth; }
  body {
    font-family: 'Plus Jakarta Sans', system-ui, -apple-system, sans-serif;
    background: var(--canvas);
    color: var(--text-primary);
    line-height: 1.6;
    -webkit-font-smoothing: antialiased;
  }

  header { background: var(--navy); padding: 16px 24px; }
  .header-inner {
    max-width: 1120px;
    margin: 0 auto;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 24px;
    flex-wrap: wrap;
  }
  .brand { display: flex; align-items: center; gap: 12px; text-decoration: none; }
  .brand img { height: 40px; width: auto; }
  .brand .name {
    color: #fff;
    font-weight: 800;
    font-size: 20px;
    letter-spacing: 0.02em;
  }
  .brand .tag { color: #B8C2E0; font-size: 13px; font-weight: 500; }
  .nav { display: flex; align-items: center; gap: 6px; }
  .nav a {
    color: #DDE4F5;
    text-decoration: none;
    font-size: 14px;
    font-weight: 600;
    padding: 8px 14px;
    border-radius: 8px;
    transition: background 150ms ease-out, color 150ms ease-out;
  }
  .nav a:hover { color: #fff; background: rgba(255,255,255,0.08); }
  .nav a.active { color: #fff; background: rgba(255,255,255,0.14); }

  main { max-width: 1120px; margin: 0 auto; padding: 56px 24px 72px; }

  .page-head { max-width: 60ch; margin-bottom: 40px; }
  .page-head h1 { font-size: 34px; font-weight: 800; line-height: 1.2; color: var(--navy); margin-bottom: 12px; }
  .page-head .lead { font-size: 17px; color: var(--text-secondary); }

  section { margin-bottom: 44px; }
  section > h2 {
    font-size: 22px;
    font-weight: 700;
    color: var(--navy);
    margin-bottom: 16px;
  }

  .steps { display: grid; grid-template-columns: repeat(3, 1fr); gap: 20px; }
  .step {
    background: var(--surface);
    border: 1px solid var(--border);
    border-radius: 12px;
    padding: 24px;
    box-shadow: 0 1px 2px rgba(11, 23, 73, 0.04);
  }
  .step .num {
    width: 34px; height: 34px;
    border-radius: 8px;
    background: var(--pale-navy);
    color: var(--navy);
    font-weight: 800;
    font-size: 16px;
    display: grid; place-items: center;
    margin-bottom: 14px;
  }
  .step h3 { font-size: 16px; font-weight: 700; color: var(--navy); margin-bottom: 8px; }
  .step p { font-size: 14px; color: var(--text-secondary); }
  .step a { color: var(--crimson); font-weight: 600; text-decoration: none; }
  .step a:hover { text-decoration: underline; }

  .feature-list { list-style: none; display: grid; gap: 14px; }
  .feature-list li {
    display: flex;
    gap: 12px;
    align-items: flex-start;
    font-size: 15px;
    color: var(--text-secondary);
  }
  .feature-list .mark {
    flex: 0 0 auto;
    width: 22px; height: 22px;
    border-radius: 6px;
    background: var(--pale-navy);
    color: var(--navy);
    font-weight: 700;
    font-size: 13px;
    display: grid; place-items: center;
    margin-top: 1px;
  }
  .feature-list strong { color: var(--text-primary); font-weight: 600; }

  .card {
    background: var(--surface);
    border: 1px solid var(--border);
    border-radius: 12px;
    padding: 24px 28px;
    box-shadow: 0 1px 2px rgba(11, 23, 73, 0.04);
  }
  .card p { font-size: 15px; color: var(--text-secondary); max-width: 70ch; }
  .card a:not(.btn) { color: var(--crimson); font-weight: 600; text-decoration: none; }
  .card a:not(.btn):hover { text-decoration: underline; }

  details.faq {
    background: var(--surface);
    border: 1px solid var(--border);
    border-radius: 10px;
    margin-bottom: 10px;
    overflow: hidden;
  }
  details.faq summary {
    cursor: pointer;
    padding: 16px 20px;
    font-size: 15px;
    font-weight: 600;
    color: var(--text-primary);
    list-style: none;
  }
  details.faq summary::after { content: "+"; float: right; color: var(--text-muted); font-weight: 700; }
  details.faq[open] summary::after { content: "–"; }
  details.faq .answer { padding: 0 20px 18px; font-size: 14px; color: var(--text-secondary); }
  details.faq .answer a { color: var(--crimson); font-weight: 600; text-decoration: none; }
  details.faq .answer a:hover { text-decoration: underline; }

  .btn {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
    font: inherit;
    font-weight: 700;
    font-size: 15px;
    min-height: 48px;
    padding: 12px 22px;
    border: none;
    border-radius: 10px;
    cursor: pointer;
    text-decoration: none;
    background: var(--crimson);
    color: #fff;
    transition: background 150ms ease-out;
  }
  .btn:hover { background: var(--crimson-hover); }

  footer {
    max-width: 1120px;
    margin: 0 auto;
    padding: 0 24px 32px;
    font-size: 13px;
    color: var(--text-muted);
    text-align: center;
  }

  @media (max-width: 820px) {
    .steps { grid-template-columns: 1fr; }
    .page-head h1 { font-size: 28px; }
    main { padding: 36px 16px 56px; }
  }
</style>
</head>
<body>
<header>
  <div class="header-inner">
    <a class="brand" href="/">
      <img src="/assets/img/sndq-mark-white.png" alt="Logo SNDQ">
      <div>
        <div class="name">SNDQ</div>
        <div class="tag">Solusi Niaga &amp; Qasir</div>
      </div>
    </a>
    <nav class="nav">
      <a href="/">Beranda</a>
      <a href="/panduan" class="active">Panduan Pengguna</a>
    </nav>
  </div>
</header>

<main>
  <div class="page-head">
    <h1>Panduan Pengguna</h1>
    <p class="lead">Cara memulai dan memakai SNDQ untuk usaha Anda — dari pendaftaran sampai mencatat penjualan.</p>
  </div>

  <section>
    <h2>Mulai dalam 3 langkah</h2>
    <div class="steps">
      <div class="step">
        <div class="num">1</div>
        <h3>Daftarkan usaha</h3>
        <p>Isi formulir di <a href="/">halaman beranda</a>: nama usaha, nama pemilik, email, dan password. Simpan <strong>kode usaha</strong> yang muncul setelah pendaftaran.</p>
      </div>
      <div class="step">
        <div class="num">2</div>
        <h3>Unduh &amp; pasang aplikasi</h3>
        <p>Klik tombol <a href="/apk/sndq.apk">Download APK</a>, lalu pasang di perangkat Android Anda dan izinkan pemasangan dari sumber yang tidak dikenal.</p>
      </div>
      <div class="step">
        <div class="num">3</div>
        <h3>Masuk &amp; mulai jualan</h3>
        <p>Buka aplikasi, masuk dengan email dan password yang terdaftar, lalu kelola produk dan catat transaksi kasir Anda.</p>
      </div>
    </div>
  </section>

  <section>
    <h2>Fitur utama</h2>
    <ul class="feature-list">
      <li><span class="mark">1</span><span><strong>Kasir cepat</strong> — catat pesanan dan cetak struk tanpa ribet.</span></li>
      <li><span class="mark">2</span><span><strong>Data tersinkron</strong> — penjualan tercatat otomatis, walau sedang offline.</span></li>
      <li><span class="mark">3</span><span><strong>Token transaksi hemat</strong> — Anda hanya aktifkan fitur yang dipakai.</span></li>
    </ul>
  </section>

  <section>
    <h2>Lupa password?</h2>
    <div class="card">
      <p>Jika Anda lupa password, minta tautan reset di <a href="/lupa-password">halaman lupa password</a>. Tautan akan dikirim ke email Anda, lalu Anda bisa membuat password baru.</p>
    </div>
  </section>

  <section>
    <h2>Pertanyaan umum</h2>
    <details class="faq">
      <summary>Apakah SNDQ bisa dipakai saat offline?</summary>
      <div class="answer">Ya. Transaksi yang dicatat saat tidak ada koneksi akan tersinkron otomatis begitu perangkat kembali terhubung.</div>
    </details>
    <details class="faq">
      <summary>Bagaimana cara mengunduh aplikasinya?</summary>
      <div class="answer">Unduh dari <a href="/apk/sndq.apk">sini</a>, kemudian pasang di perangkat Android Anda.</div>
    </details>
    <details class="faq">
      <summary>Apa yang dimaksud token transaksi?</summary>
      <div class="answer">Token adalah kuota transaksi untuk fitur yang Anda aktifkan. Anda bisa mengisinya melalui paket yang tersedia di aplikasi.</div>
    </details>
    <details class="faq">
      <summary>Bagaimana cara mengubah password saya?</summary>
      <div class="answer">Gunakan tombol "Lupa password?" di layar masuk aplikasi, atau kunjungi <a href="/lupa-password">halaman lupa password</a>.</div>
    </details>
  </section>

  <section>
    <h2>Butuh bantuan?</h2>
    <div class="card">
      <p>Hubungi kami di <a href="mailto:admin@sndq.pexita.org">admin@sndq.pexita.org</a> untuk pertanyaan atau kendala seputar SNDQ.</p>
      <p style="margin-top:18px;"><a class="btn" href="/apk/sndq.apk">Download APK</a></p>
    </div>
  </section>
</main>

<footer>
  SNDQ — Solusi Niaga &amp; Qasir. &copy; <?= date('Y') ?>
</footer>
</body>
</html>