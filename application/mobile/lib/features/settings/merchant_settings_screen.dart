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

/// Pengaturan merchant: nama, logo, dan detail alamat/kontak.
class MerchantSettingsScreen extends ConsumerStatefulWidget {
  const MerchantSettingsScreen({super.key});

  @override
  ConsumerState<MerchantSettingsScreen> createState() => _MerchantSettingsScreenState();
}

class _MerchantSettingsScreenState extends ConsumerState<MerchantSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController();
  final _province = TextEditingController();
  final _zip = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _website = TextEditingController();
  final _npwp = TextEditingController();

  bool _loaded = false;
  bool _saving = false;
  bool _uploading = false;
  String? _logo;
  String? _code;
  String _timezone = 'Asia/Jakarta';
  List<(String, String)> _timezoneOptionsWithCustom = _timezoneOptions;

  /// Zona yang ditawarkan — tiga zona Indonesia + zona umum sekitarnya.
  static const _timezoneOptions = <(String, String)>[
    ('Asia/Jakarta', 'WIB — Jakarta (UTC+7)'),
    ('Asia/Makassar', 'WITA — Makassar (UTC+8)'),
    ('Asia/Jayapura', 'WIT — Jayapura (UTC+9)'),
    ('Asia/Pontianak', 'Pontianak (UTC+7)'),
    ('Asia/Singapore', 'Singapura (UTC+8)'),
    ('Asia/Kuala_Lumpur', 'Kuala Lumpur (UTC+8)'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [
      _name, _description, _address, _city, _province,
      _zip, _phone, _email, _website, _npwp,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await ref.read(apiClientProvider).get('/merchants/me');
      if (!mounted) return;
      setState(() {
        _name.text = (data['name'] as String?) ?? '';
        _description.text = (data['description'] as String?) ?? '';
        _address.text = (data['address'] as String?) ?? '';
        _city.text = (data['city'] as String?) ?? '';
        _province.text = (data['province'] as String?) ?? '';
        _zip.text = (data['zip_code'] as String?) ?? '';
        _phone.text = (data['phone'] as String?) ?? '';
        _email.text = (data['email'] as String?) ?? '';
        _website.text = (data['website'] as String?) ?? '';
        _npwp.text = (data['npwp'] as String?) ?? '';
        _timezone = (data['timezone'] as String?) ?? 'Asia/Jakarta';
        // Nilai zona dari server yang tidak ada di daftar tetap ditampilkan
        // agar pengguna tidak "kehilangan" setelan lamanya secara diam-diam.
        if (!_timezoneOptions.any((o) => o.$1 == _timezone)) {
          _timezoneOptionsWithCustom = [..._timezoneOptions, (_timezone, _timezone)];
        }
        _logo = data['logo'] as String?;
        _code = data['code'] as String?;
        _loaded = true;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loaded = true);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);
    try {
      await ref.read(apiClientProvider).patch('/merchants/me', data: {
        'name': _name.text.trim(),
        'description': _description.text.trim(),
        'address': _address.text.trim(),
        'city': _city.text.trim(),
        'province': _province.text.trim(),
        'zip_code': _zip.text.trim(),
        'phone': _phone.text.trim(),
        'email': _email.text.trim(),
        'website': _website.text.trim(),
        'npwp': _npwp.text.trim(),
        'timezone': _timezone,
      });
      await ref.read(authControllerProvider.notifier).refreshBilling();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengaturan merchant disimpan.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickLogo() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 800,
    );
    if (picked == null) return;

    setState(() => _uploading = true);
    try {
      final dir = await getTemporaryDirectory();
      final target = p.join(dir.path, 'logo_${DateTime.now().millisecondsSinceEpoch}.jpg');
      final compressed = await FlutterImageCompress.compressAndGetFile(
        picked.path,
        target,
        quality: 85,
        minWidth: 300,
        minHeight: 300,
      );
      final file = File(compressed?.path ?? picked.path);

      final form = FormData.fromMap({
        'logo': await MultipartFile.fromFile(file.path, filename: p.basename(file.path)),
      });
      // Jangan set contentType manual: untuk `FormData`, Dio 5 otomatis
      // mengisi `multipart/form-data; boundary=...`. Override tanpa boundary
      // membuat CI4 gagal mem-parse file (`getFile('logo')` -> null).
      final res = await ref.read(apiClientProvider).raw.post<Map<String, dynamic>>(
            '/merchants/me/logo',
            data: form,
          );

      if (!mounted) return;
      setState(() => _logo = res.data?['logo'] as String?);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Logo merchant diperbarui.')),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan Merchant')),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Logo
                  Center(
                    child: Stack(
                      children: [
                        Container(
                          height: 88,
                          width: 88,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(18),
                            image: _logo == null
                                ? null
                                : DecorationImage(
                                    image: NetworkImage(_absoluteUrl(_logo!)),
                                    fit: BoxFit.cover,
                                  ),
                          ),
                          child: _logo == null
                              ? const Icon(Icons.storefront, size: 38, color: AppColors.slate)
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
                              onTap: _uploading ? null : _pickLogo,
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
                                    : const Icon(Icons.upload, size: 15, color: AppColors.onAccent),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_code != null) ...[
                    const SizedBox(height: 8),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.midnight,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Kode: $_code',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.cloudWhite,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),

                  const _SectionLabel('Identitas'),
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(labelText: 'Nama merchant'),
                    validator: (v) =>
                        (v == null || v.trim().length < 2) ? 'Nama wajib diisi' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _description,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Deskripsi singkat'),
                  ),
                  const SizedBox(height: 16),

                  const _SectionLabel('Alamat'),
                  TextFormField(
                    controller: _address,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Alamat lengkap'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _city,
                          decoration: const InputDecoration(labelText: 'Kota'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: _province,
                          decoration: const InputDecoration(labelText: 'Provinsi'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _zip,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Kode pos'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _timezoneOptionsWithCustom.any((o) => o.$1 == _timezone)
                        ? _timezone
                        : null,
                    items: [
                      for (final (value, label) in _timezoneOptionsWithCustom)
                        DropdownMenuItem(value: value, child: Text(label, style: const TextStyle(fontSize: 13))),
                    ],
                    onChanged: (v) => setState(() => _timezone = v ?? 'Asia/Jakarta'),
                    decoration: const InputDecoration(
                      labelText: 'Zona waktu gerai',
                      prefixIcon: Icon(Icons.schedule, size: 20),
                      helperText: 'Dasar perhitungan "Hari ini" dan jam di Dashboard',
                      helperMaxLines: 2,
                    ),
                  ),
                  const SizedBox(height: 16),

                  const _SectionLabel('Kontak'),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Telepon'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _website,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(labelText: 'Website'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _npwp,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'NPWP gerai',
                      hintText: '00.000.000.0-000.000',
                      helperText: 'Tampil di struk bila "Tampilkan NPWP" diaktifkan',
                    ),
                  ),
                  const SizedBox(height: 20),

                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.midnight,
                            ),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_saving ? 'Menyimpan…' : 'Simpan Pengaturan'),
                  ),
                ],
              ),
            ),
    );
  }

  static String _absoluteUrl(String path) {
    if (path.startsWith('http')) return path;
    final base = Uri.parse(AppConfig.apiBaseUrl);
    return '${base.origin}$path';
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          color: AppColors.slate,
        ),
      ),
    );
  }
}
