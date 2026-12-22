import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';

/// Profil pengguna: nama tampilan, foto, dan ubah password.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameController = TextEditingController();
  bool _loaded = false;
  bool _saving = false;
  bool _uploading = false;
  String? _photoUrl;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final me = await ref.read(apiClientProvider).get('/auth/me');
      if (!mounted) return;
      setState(() {
        _nameController.text = (me['name'] as String?) ?? '';
        _photoUrl = me['user_image'] as String?;
        _loaded = true;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loaded = true);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _saveName() async {
    final name = _nameController.text.trim();
    if (name.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama minimal 2 karakter.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(apiClientProvider).patch('/auth/me', data: {'name': name});
      await ref.read(authControllerProvider.notifier).refreshBilling();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama tampilan diperbarui.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 800,
    );
    if (picked == null) return;

    setState(() => _uploading = true);
    try {
      final dir = await getTemporaryDirectory();
      final target = p.join(dir.path, 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg');
      final compressed = await FlutterImageCompress.compressAndGetFile(
        picked.path,
        target,
        quality: 80,
        minWidth: 400,
        minHeight: 400,
      );
      final file = File(compressed?.path ?? picked.path);

      final form = FormData.fromMap({
        'photo': await MultipartFile.fromFile(file.path, filename: p.basename(file.path)),
      });
      // Jangan set contentType manual: untuk `FormData`, Dio 5 otomatis
      // mengisi `multipart/form-data; boundary=...`. Override tanpa boundary
      // membuat CI4 gagal mem-parse file (`getFile('photo')` -> null).
      final res = await ref.read(apiClientProvider).raw.post<Map<String, dynamic>>(
            '/auth/me/photo',
            data: form,
          );

      if (!mounted) return;
      setState(() => _photoUrl = res.data?['user_image'] as String?);
      await ref.read(authControllerProvider.notifier).refreshBilling();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto profil diperbarui.')),
      );
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiException.fromDio(e).message)),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _changePassword() async {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool obscure = true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Ubah Password'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: currentController,
                  obscureText: obscure,
                  decoration: const InputDecoration(labelText: 'Password lama'),
                  validator: (v) => (v == null || v.isEmpty) ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: newController,
                  obscureText: obscure,
                  decoration: const InputDecoration(labelText: 'Password baru'),
                  validator: (v) =>
                      (v == null || v.length < 8) ? 'Minimal 8 karakter' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: confirmController,
                  obscureText: obscure,
                  decoration: const InputDecoration(labelText: 'Ulangi password baru'),
                  validator: (v) =>
                      v != newController.text ? 'Konfirmasi tidak sama' : null,
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  value: obscure,
                  onChanged: (v) => setDialogState(() => obscure = v ?? true),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Sembunyikan password', style: TextStyle(fontSize: 11.5)),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (saved != true) return;

    try {
      await ref.read(apiClientProvider).post('/auth/me/password', data: {
        'current_password': currentController.text,
        'new_password': newController.text,
      });
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Password diubah'),
          content: const Text(
            'Password berhasil diperbarui. Sesi di perangkat lain telah dicabut — '
            'silakan login ulang di perangkat tersebut.',
          ),
          actions: [
            FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Mengerti')),
          ],
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final email = (auth.user?['email'] as String?) ?? '';
    final role = (auth.user?['role_id'] as int?) == 2 ? 'Owner' : 'Kasir';

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Pengguna')),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Avatar
                Center(
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 44,
                        backgroundColor: AppColors.surfaceMuted,
                        backgroundImage: _photoUrl == null
                            ? null
                            : NetworkImage(_absoluteUrl(_photoUrl!)),
                        child: _photoUrl == null
                            ? const Icon(Icons.person, size: 40, color: AppColors.slate)
                            : null,
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Material(
                          color: AppColors.mint,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _uploading ? null : _pickPhoto,
                            child: Padding(
                              padding: const EdgeInsets.all(7),
                              child: _uploading
                                  ? const SizedBox(
                                      height: 14,
                                      width: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.onAccent,
                                      ),
                                    )
                                  : const Icon(Icons.camera_alt, size: 15, color: AppColors.onAccent),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    '$email · $role',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.slate),
                  ),
                ),
                const SizedBox(height: 20),

                // Nama tampilan
                const Text(
                  'Nama Tampilan',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.midnight),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(hintText: 'Nama Anda'),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: _saving ? null : _saveName,
                  icon: _saving
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.midnight),
                        )
                      : const Icon(Icons.save_outlined, size: 18),
                  label: Text(_saving ? 'Menyimpan…' : 'Simpan Nama'),
                ),
                const SizedBox(height: 20),

                // Keamanan
                const Text(
                  'Keamanan',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.midnight),
                ),
                const SizedBox(height: 6),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.lock_outline, color: AppColors.midnight),
                    title: const Text('Ubah Password', style: TextStyle(fontSize: 13)),
                    subtitle: const Text(
                      'Sesi lain akan logout otomatis',
                      style: TextStyle(fontSize: 10.5),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: _changePassword,
                  ),
                ),
              ],
            ),
    );
  }

  /// URL foto bisa relatif (`/sanadiq/api/...`) — jadikan absolut.
  static String _absoluteUrl(String path) {
    if (path.startsWith('http')) return path;
    final base = Uri.parse(AppConfig.apiBaseUrl);
    return '${base.origin}$path';
  }
}
