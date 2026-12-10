import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/brand_logo.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _merchantName = TextEditingController();
  final _name = TextEditingController();
  bool _isRegister = false;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    // Tampilkan pesan sekali-pakai (mis. "Sesi berakhir") saat layar login
    // muncul akibat sesi yang diakhiri server.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notice = ref.read(authControllerProvider).notice;
      if (notice != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(notice)));
        ref.read(authControllerProvider.notifier).consumeNotice();
      }
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _merchantName.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = ref.read(authControllerProvider.notifier);

    final ok = _isRegister
        ? await auth.register(
            merchantName: _merchantName.text.trim(),
            name: _name.text.trim(),
            email: _email.text.trim(),
            password: _password.text,
          )
        : await auth.login(email: _email.text.trim(), password: _password.text);

    if (!ok && mounted) {
      final error = ref.read(authControllerProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Gagal masuk.')),
      );
    }
  }

  Future<void> _showForgotPassword() async {
    final notifier = ref.read(authControllerProvider.notifier);
    final emailCtrl = TextEditingController(text: _email.text.trim());

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Lupa Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan email akun Anda. Kami akan mengirim tautan reset password ke email tersebut.',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final email = emailCtrl.text.trim();
              if (!email.contains('@')) return;
              Navigator.of(ctx).pop();
              final sent = await notifier.forgotPassword(email);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    sent
                        ? 'Jika email terdaftar, tautan reset telah dikirim. Cek kotak masuk Anda.'
                        : 'Gagal mengirim. Periksa koneksi lalu coba lagi.',
                  ),
                ),
              );
            },
            child: const Text('Kirim'),
          ),
        ],
      ),
    );

    emailCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.midnight,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Brand(),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.cloudWhite,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _isRegister ? 'Daftar Merchant' : 'Masuk',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.midnight,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _isRegister
                                ? 'Buat akun owner dan outlet pertama Anda.'
                                : 'Kelola kasir, stok, dan token dalam satu aplikasi.',
                            style: const TextStyle(fontSize: 13, color: AppColors.slate),
                          ),
                          const SizedBox(height: 20),
                          if (_isRegister) ...[
                            TextFormField(
                              controller: _merchantName,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(labelText: 'Nama Merchant'),
                              validator: (v) =>
                                  (v == null || v.trim().length < 2) ? 'Nama merchant wajib diisi' : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _name,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(labelText: 'Nama Anda'),
                              validator: (v) =>
                                  (v == null || v.trim().length < 2) ? 'Nama wajib diisi' : null,
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextFormField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(labelText: 'Email'),
                            validator: (v) =>
                                (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _password,
                            obscureText: _obscure,
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: 'Password',
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscure ? Icons.visibility_off : Icons.visibility,
                                  color: AppColors.slate,
                                ),
                                onPressed: () => setState(() => _obscure = !_obscure),
                              ),
                            ),
                            validator: (v) =>
                                (v == null || v.length < 8) ? 'Minimal 8 karakter' : null,
                          ),
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: auth.loading ? null : _submit,
                            child: auth.loading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.midnight,
                                    ),
                                  )
                                : Text(_isRegister ? 'Daftar Sekarang' : 'Masuk'),
                          ),
                          if (!_isRegister)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: auth.loading ? null : _showForgotPassword,
                                child: const Text(
                                  'Lupa password?',
                                  style: TextStyle(color: AppColors.cyanDark),
                                ),
                              ),
                            )
                          else
                            const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => setState(() => _isRegister = !_isRegister),
                            child: Text(
                              _isRegister
                                  ? 'Sudah punya akun? Masuk'
                                  : 'Belum punya akun? Daftar merchant',
                              style: const TextStyle(color: AppColors.cyanDark),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'v${AppConfig.appVersion} (${AppConfig.buildNumber})',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.cloudWhite.withValues(alpha: 0.55),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        BrandLogo.full(height: 150, onDark: true),
        const SizedBox(height: 14),
        Text(
          'Solusi Niaga & Qasir',
          style: TextStyle(
            color: AppColors.cloudWhite.withValues(alpha: 0.75),
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}
