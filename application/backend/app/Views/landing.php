<?php
declare(strict_types=1);

/**
 * Landing / onboarding SNDQ — pendaftaran merchant + unduh APK.
 *
 * Alur: formulir mendaftar mengirim POST /api/v1/auth/register (sama dengan
 * alur register aplikasi mobile; AuthService membuat merchant + owner + outlet
 * + device lalu mencatat ke tbl_merchants). Setelah sukses, kartu sukses
 * menampilkan kode merchant dan tombol CTA "Download APK".
 */
$apkUrl = '/apk/sndq.apk';
?>
<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>SNDQ — Solusi Niaga &amp; Qasir</title>
<meta name="description" content="SNDQ — Sistem Nota, Data &amp; Qasir untuk UMKM kuliner.">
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
    line-height: 1.5;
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
  .brand .name {
    color: #fff;
    font-weight: 800;
    font-size: 20px;
    letter-spacing: 0.02em;
  }
  .brand .tag {
    color: #B8C2E0;
    font-size: 13px;
    font-weight: 500;
  }

  main { max-width: 1120px; margin: 0 auto; padding: 56px 24px 72px; }

  .hero { display: grid; grid-template-columns: 1.1fr 0.9fr; gap: 40px; align-items: start; }

  .hero-copy h1 {
    font-size: 40px;
    font-weight: 800;
    line-height: 1.15;
    color: var(--navy);
    margin-bottom: 16px;
  }
  .hero-copy .lead {
    font-size: 18px;
    color: var(--text-secondary);
    margin-bottom: 28px;
    max-width: 46ch;
  }
  .value-list { list-style: none; display: grid; gap: 14px; }
  .value-list li {
    display: flex;
    gap: 12px;
    align-items: flex-start;
    font-size: 15px;
    color: var(--text-secondary);
  }
  .value-list .mark {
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
  .value-list strong { color: var(--text-primary); font-weight: 600; }

  .card {
    background: var(--surface);
    border: 1px solid var(--border);
    border-radius: 12px;
    padding: 28px;
    box-shadow: 0 1px 2px rgba(11, 23, 73, 0.04);
  }
  .card h2 { font-size: 20px; font-weight: 700; color: var(--navy); margin-bottom: 6px; }
  .card .sub { font-size: 14px; color: var(--text-secondary); margin-bottom: 22px; }

  label {
    display: block;
    font-size: 13px;
    font-weight: 600;
    color: var(--text-primary);
    margin-bottom: 6px;
  }
  .field { margin-bottom: 16px; }
  input {
    width: 100%;
    font: inherit;
    font-size: 15px;
    padding: 12px 14px;
    border: 1px solid var(--border);
    border-radius: 8px;
    background: var(--surface);
    color: var(--text-primary);
    transition: border-color 150ms ease-out, box-shadow 150ms ease-out;
  }
  input::placeholder { color: var(--text-muted); }
  input:focus {
    outline: none;
    border-color: var(--navy);
    box-shadow: 0 0 0 3px rgba(11, 23, 73, 0.10);
  }
  .hint { font-size: 12px; color: var(--text-muted); margin-top: 4px; }

  .btn {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
    width: 100%;
    font: inherit;
    font-weight: 700;
    font-size: 15px;
    min-height: 48px;
    padding: 12px 20px;
    border: none;
    border-radius: 10px;
    cursor: pointer;
    text-decoration: none;
    transition: background 150ms ease-out;
  }
  .btn-primary { background: var(--crimson); color: #fff; }
  .btn-primary:hover { background: var(--crimson-hover); }
  .btn:disabled { opacity: 0.6; cursor: not-allowed; }

  .alert {
    display: none;
    font-size: 13px;
    padding: 12px 14px;
    border-radius: 8px;
    margin-bottom: 18px;
  }
  .alert.error { background: var(--pale-red); color: var(--crimson); }
  .alert.visible { display: block; }

  .success-mark {
    width: 48px; height: 48px;
    border-radius: 50%;
    background: var(--pale-navy);
    color: var(--success);
    font-size: 24px;
    font-weight: 700;
    display: grid; place-items: center;
    margin-bottom: 16px;
  }
  .success-copy { font-size: 15px; color: var(--text-secondary); margin-bottom: 8px; }
  .code-box {
    display: inline-block;
    background: var(--pale-navy);
    color: var(--navy);
    font-weight: 800;
    font-size: 22px;
    letter-spacing: 0.12em;
    padding: 8px 16px;
    border-radius: 8px;
    margin: 8px 0 16px;
  }
  .next-steps { font-size: 14px; color: var(--text-secondary); margin-bottom: 22px; }
  .next-steps li { margin-left: 18px; margin-bottom: 4px; }
  .btn-outline {
    background: var(--surface);
    color: var(--navy);
    border: 1px solid var(--border);
    margin-top: 12px;
  }
  .btn-outline:hover { background: var(--pale-navy); }

  footer {
    max-width: 1120px;
    margin: 0 auto;
    padding: 0 24px 32px;
    font-size: 13px;
    color: var(--text-muted);
    text-align: center;
  }

  @media (max-width: 820px) {
    .hero { grid-template-columns: 1fr; gap: 32px; }
    .hero-copy h1 { font-size: 30px; }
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
      <a href="/" class="active">Beranda</a>
      <a href="/panduan">Panduan Pengguna</a>
    </nav>
  </div>
</header>

<main>
  <div class="hero">
    <div class="hero-copy">
      <h1>SNDQ — Solusi Niaga &amp; Qasir</h1>
      <p class="lead">Sistem Nota, Data &amp; Qasir untuk UMKM kuliner. Daftar sekali, kelola kasir, dan pantau penjualan dari satu aplikasi.</p>
      <ul class="value-list">
        <li><span class="mark">1</span><span><strong>Kasir cepat</strong> — catat pesanan dan cetak struk tanpa ribet.</span></li>
        <li><span class="mark">2</span><span><strong>Data tersinkron</strong> — penjualan tercatat otomatis, walau sedang offline.</span></li>
        <li><span class="mark">3</span><span><strong>Token transaksi hemat</strong> — Anda hanya aktifkan fitur yang dipakai.</span></li>
      </ul>
    </div>

    <!-- Kartu pendaftaran -->
    <div class="card" id="register-card">
      <h2>Daftarkan Usaha Anda</h2>
      <p class="sub">Lengkapi data berikut, lalu unduh aplikasinya.</p>

      <div class="alert" id="alert" role="alert"></div>

      <form id="register-form" novalidate>
        <div class="field">
          <label for="merchant_name">Nama Usaha</label>
          <input type="text" id="merchant_name" name="merchant_name" placeholder="mis. Kedai Kopi Nusantara" autocomplete="organization" required>
        </div>
        <div class="field">
          <label for="name">Nama Pemilik</label>
          <input type="text" id="name" name="name" placeholder="Nama Anda" autocomplete="name" required>
        </div>
        <div class="field">
          <label for="email">Email</label>
          <input type="email" id="email" name="email" placeholder="nama@email.com" autocomplete="email" required>
        </div>
        <div class="field">
          <label for="password">Password</label>
          <input type="password" id="password" name="password" placeholder="Minimal 8 karakter" autocomplete="new-password" minlength="8" required>
          <div class="hint">Password untuk masuk ke aplikasi kasir.</div>
        </div>
        <div class="field">
          <label for="phone">No. WhatsApp / HP <span style="color:var(--text-muted);font-weight:400">(opsional)</span></label>
          <input type="tel" id="phone" name="phone" placeholder="08xx xxxx xxxx" autocomplete="tel">
        </div>

        <button type="submit" class="btn btn-primary" id="submit-btn">Daftar Sekarang</button>
      </form>
    </div>

    <!-- Kartu sukses -->
    <div class="card" id="success-card" hidden>
      <div class="success-mark">&#10003;</div>
      <h2>Pendaftaran berhasil</h2>
      <p class="success-copy">Kode usaha Anda:</p>
      <div class="code-box" id="merchant-code"></div>
      <ol class="next-steps">
        <li>Unduh dan pasang aplikasi kasir SNDQ.</li>
        <li>Masuk dengan email dan password yang baru Anda daftarkan.</li>
      </ol>
      <a class="btn btn-primary" id="download-btn" href="<?= esc($apkUrl) ?>" download>Download APK</a>
      <button class="btn btn-outline" id="register-another" type="button">Daftarkan usaha lain</button>
    </div>
  </div>
</main>

<footer>
  SNDQ — Solusi Niaga &amp; Qasir. &copy; <?= date('Y') ?>
</footer>

<script>
(function () {
  'use strict';

  var API_URL = '/api/v1/auth/register';
  var STORAGE_KEY = 'sndq_onboarding';

  var registerCard = document.getElementById('register-card');
  var successCard = document.getElementById('success-card');
  var form = document.getElementById('register-form');
  var alertBox = document.getElementById('alert');
  var submitBtn = document.getElementById('submit-btn');
  var merchantCodeEl = document.getElementById('merchant-code');
  var downloadBtn = document.getElementById('download-btn');
  var registerAnother = document.getElementById('register-another');

  function showAlert(message) {
    alertBox.textContent = message;
    alertBox.classList.add('visible');
  }
  function hideAlert() {
    alertBox.classList.remove('visible');
  }

  function showSuccess(data) {
    var merchant = (data && data.merchant) || {};
    merchantCodeEl.textContent = merchant.code || '—';
    registerCard.hidden = true;
    successCard.hidden = false;
    window.scrollTo({ top: 0, behavior: 'smooth' });
  }

  function restore() {
    try {
      var saved = JSON.parse(localStorage.getItem(STORAGE_KEY) || 'null');
      if (saved && saved.merchantCode) {
        merchantCodeEl.textContent = saved.merchantCode;
        registerCard.hidden = true;
        successCard.hidden = false;
      }
    } catch (e) { /* abaikan data korup */ }
  }

  form.addEventListener('submit', function (ev) {
    ev.preventDefault();
    hideAlert();

    var payload = {
      merchant_name: document.getElementById('merchant_name').value.trim(),
      name: document.getElementById('name').value.trim(),
      email: document.getElementById('email').value.trim(),
      password: document.getElementById('password').value,
      phone: document.getElementById('phone').value.trim() || null
    };

    if (!payload.merchant_name || !payload.name || !payload.email || !payload.password) {
      showAlert('Lengkapi semua field wajib terlebih dahulu.');
      return;
    }
    if (payload.password.length < 8) {
      showAlert('Password minimal 8 karakter.');
      return;
    }

    submitBtn.disabled = true;
    submitBtn.textContent = 'Mendaftarkan…';

    fetch(API_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload)
    })
      .then(function (res) {
        return res.json().then(function (body) {
          return { ok: res.ok, body: body };
        });
      })
      .then(function (result) {
        if (result.ok && result.body && result.body.status === 'success') {
          var code = result.body.data && result.body.data.merchant
            ? result.body.data.merchant.code : null;
          try {
            localStorage.setItem(STORAGE_KEY, JSON.stringify({ merchantCode: code }));
          } catch (e) { /* localStorage penuh — abaikan */ }
          showSuccess(result.body.data);
        } else {
          var msg = (result.body && result.body.message) || 'Gagal mendaftar. Coba lagi.';
          showAlert(msg);
        }
      })
      .catch(function () {
        showAlert('Tidak dapat terhubung ke server. Periksa koneksi Anda lalu coba lagi.');
      })
      .finally(function () {
        submitBtn.disabled = false;
        submitBtn.textContent = 'Daftar Sekarang';
      });
  });

  registerAnother.addEventListener('click', function () {
    try { localStorage.removeItem(STORAGE_KEY); } catch (e) { /* abaikan */ }
    form.reset();
    hideAlert();
    successCard.hidden = true;
    registerCard.hidden = false;
  });

  restore();
})();
</script>
</body>
</html>