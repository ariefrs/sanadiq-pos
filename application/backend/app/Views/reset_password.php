<?php
/**
 * @var string $token
 */
$token    = $token ?? '';
$hasToken = $token !== '';
?>
<!doctype html>
<html lang="id">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Reset Password — SNDQ</title>
<link rel="icon" type="image/png" sizes="64x64" href="/assets/img/favicon.png">
<link rel="shortcut icon" href="/favicon.ico">
<link rel="apple-touch-icon" href="/assets/img/favicon.png">
<style>
  :root{--navy:#0B1749;--crimson:#960807;--canvas:#F6F7FB;--ink:#101828;--muted:#667085;--line:#E4E7EC;}
  *{box-sizing:border-box;}
  body{margin:0;font-family:'Plus Jakarta Sans',system-ui,-apple-system,'Segoe UI',Roboto,sans-serif;background:var(--canvas);color:var(--ink);min-height:100vh;display:flex;flex-direction:column;}
  header.top{background:var(--navy);color:#fff;padding:16px 24px;display:flex;align-items:center;gap:12px;}
  header.top img{height:38px;width:auto;}
  header.top .brand{display:flex;flex-direction:column;line-height:1.1;}
  header.top .brand b{font-size:20px;letter-spacing:.5px;}
  header.top .brand small{font-size:12px;color:#C8D0E8;font-weight:500;}
  main{flex:1;display:flex;align-items:center;justify-content:center;padding:40px 20px;}
  .card{width:100%;max-width:420px;background:#fff;border:1px solid var(--line);border-radius:18px;box-shadow:0 16px 40px -24px rgba(11,23,73,.35);padding:32px;}
  .card h1{margin:0 0 6px;font-size:22px;color:var(--navy);}
  .card p.sub{margin:0 0 22px;color:var(--muted);font-size:14px;line-height:1.5;}
  label{display:block;font-size:13px;font-weight:600;margin-bottom:6px;color:var(--navy);}
  input[type=password]{width:100%;padding:12px 14px;border:1px solid var(--line);border-radius:10px;font-size:15px;background:#fff;outline:none;margin-bottom:14px;}
  input:focus{border-color:var(--navy);box-shadow:0 0 0 3px rgba(11,23,73,.12);}
  .btn{margin-top:6px;width:100%;padding:13px;border:none;border-radius:10px;background:var(--crimson);color:#fff;font-size:15px;font-weight:700;cursor:pointer;text-decoration:none;display:inline-block;text-align:center;}
  .btn:disabled{opacity:.6;cursor:not-allowed;}
  .alert{display:none;margin-bottom:16px;padding:12px 14px;border-radius:10px;font-size:14px;line-height:1.45;}
  .alert.visible{display:block;}
  .alert.err{background:#FEF3F2;color:#B42318;border:1px solid #FDA29B;}
  .alert.ok{background:#ECFDF3;color:#027A48;border:1px solid #ABEFC6;}
  .foot{margin-top:18px;text-align:center;font-size:13px;color:var(--muted);}
  .foot a{color:var(--navy);font-weight:600;text-decoration:none;}
  .hidden{display:none;}
</style>
</head>
<body>
<header class="top">
  <img src="/assets/img/sndq-mark-white.png" alt="SNDQ">
  <div class="brand"><b>SNDQ</b><small>Solusi Niaga &amp; Qasir</small></div>
</header>
<main>
  <div class="card">
    <h1>Reset Password</h1>
    <p class="sub">Buat password baru untuk akun Anda. Minimal 8 karakter.</p>
    <div class="alert" id="alert" role="alert"></div>

    <form id="reset-form" class="<?= $hasToken ? '' : 'hidden' ?>" novalidate>
      <label for="password">Password Baru</label>
      <input type="password" id="password" name="password" placeholder="Minimal 8 karakter" autocomplete="new-password" minlength="8" required>
      <label for="confirm">Konfirmasi Password</label>
      <input type="password" id="confirm" name="confirm" placeholder="Ulangi password baru" autocomplete="new-password" minlength="8" required>
      <button type="submit" class="btn" id="submit-btn">Simpan Password Baru</button>
    </form>

    <a class="btn hidden" id="to-login" href="/" >Kembali ke beranda</a>
    <div class="foot"><a href="/lupa-password">Minta tautan baru</a></div>
  </div>
</main>
<script>
(function () {
  'use strict';
  var API   = '/api/v1/auth/reset-password';
  var TOKEN = <?= json_encode($token) ?>;
  var form  = document.getElementById('reset-form');
  var alertBox = document.getElementById('alert');
  var btn   = document.getElementById('submit-btn');
  var toLogin = document.getElementById('to-login');

  function show(kind, msg) {
    alertBox.className = 'alert visible ' + kind;
    alertBox.textContent = msg;
  }

  if (TOKEN === '') {
    show('err', 'Tautan tidak valid. Silakan minta tautan reset baru.');
    return;
  }

  form.addEventListener('submit', function (ev) {
    ev.preventDefault();
    var pw  = document.getElementById('password').value;
    var pw2 = document.getElementById('confirm').value;

    if (pw.length < 8) { show('err', 'Password minimal 8 karakter.'); return; }
    if (pw !== pw2)    { show('err', 'Konfirmasi password tidak cocok.'); return; }

    btn.disabled = true; btn.textContent = 'Menyimpan…';

    fetch(API, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ token: TOKEN, password: pw })
    })
      .then(function (res) { return res.json().then(function (b) { return { ok: res.ok, body: b }; }); })
      .then(function (r) {
        if (r.ok && r.body && r.body.status === 'success') {
          show('ok', r.body.message || 'Password berhasil diubah. Silakan login.');
          form.classList.add('hidden');
          toLogin.classList.remove('hidden');
        } else {
          show('err', (r.body && r.body.message) || 'Gagal mereset password.');
        }
      })
      .catch(function () { show('err', 'Tidak dapat terhubung ke server. Periksa koneksi Anda.'); })
      .finally(function () { btn.disabled = false; btn.textContent = 'Simpan Password Baru'; });
  });
})();
</script>
</body>
</html>
