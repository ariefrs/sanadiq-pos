import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';

/// Daftar kasir milik merchant (owner-only, fitur USER_MANAGEMENT).
final cashiersProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.get('/users');
  return (res['data'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();
});

/// Daftar outlet aktif merchant (untuk pemilihan saat menambah kasir).
final userOutletsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.get('/outlets');
  return (res['data'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();
});

class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  bool _saving = false;

  Future<void> _addCashier() async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController();
    final email = TextEditingController();
    final password = TextEditingController();

    // Muat outlet dulu; pemilihan hanya ditampilkan bila merchant >1 outlet.
    List<Map<String, dynamic>> outlets = const [];
    try {
      outlets = await ref.read(userOutletsProvider.future);
    } catch (_) {
      // offline: biarkan kosong, backend otomatis menugaskan outlet.
    }

    if (!mounted) {
      name.dispose();
      email.dispose();
      password.dispose();
      return;
    }

    final multiOutlet = outlets.length > 1;
    final selectedOutletIds = <int>[];

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Tambah Kasir'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: name,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Nama kasir'),
                    validator: (v) => (v == null || v.trim().length < 2) ? 'Nama wajib diisi' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (v) => (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: password,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password (min. 8 karakter)'),
                    validator: (v) => (v == null || v.length < 8) ? 'Minimal 8 karakter' : null,
                  ),
                  if (multiOutlet) ...[
                    const SizedBox(height: 12),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Outlet yang ditugaskan',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final o in outlets)
                            FilterChip(
                              label: Text((o['nama_outlet'] as String?) ?? '-'),
                              selected: selectedOutletIds.contains(o['id']),
                              onSelected: (sel) => setDialogState(() {
                                final id = o['id'] as int;
                                if (sel && !selectedOutletIds.contains(id)) {
                                  selectedOutletIds.add(id);
                                } else {
                                  selectedOutletIds.remove(id);
                                }
                              }),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        selectedOutletIds.isEmpty
                            ? 'Pilih minimal satu outlet.'
                            : '${selectedOutletIds.length} outlet dipilih.',
                        style: const TextStyle(fontSize: 11, color: AppColors.slate),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Akun kasir hanya bisa mencatat transaksi. Biaya fitur 3 token/order sukses.',
                      style: TextStyle(fontSize: 11, color: AppColors.slate),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            FilledButton(
              onPressed: () {
                if (!(formKey.currentState?.validate() ?? false)) return;
                if (multiOutlet && selectedOutletIds.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Pilih minimal satu outlet.')),
                  );
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Tambah'),
            ),
          ],
        ),
      ),
    );

    if (ok != true) {
      name.dispose();
      email.dispose();
      password.dispose();
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(apiClientProvider).post('/users', data: {
        'name': name.text.trim(),
        'email': email.text.trim(),
        'password': password.text,
        // 1 outlet: backend otomatis menugaskan; >1: kirim pilihan owner.
        if (multiOutlet && selectedOutletIds.isNotEmpty) 'outlet_ids': selectedOutletIds,
      });
      ref.invalidate(cashiersProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kasir ditambahkan.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
      name.dispose();
      email.dispose();
      password.dispose();
    }
  }

  Future<void> _deactivate(Map<String, dynamic> user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nonaktifkan kasir?'),
        content: Text(
          '"${user['name']}" tidak akan bisa masuk lagi. Riwayat transaksinya tetap tersimpan.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Nonaktifkan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(apiClientProvider).delete('/users/${user['id']}');
      ref.invalidate(cashiersProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kasir dinonaktifkan.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  String _initial(String name) {
    final t = name.trim();
    return t.isEmpty ? '?' : t.substring(0, 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final cashiers = ref.watch(cashiersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengguna'),
        actions: [
          IconButton(
            tooltip: 'Tambah kasir',
            onPressed: _saving ? null : _addCashier,
            icon: const Icon(Icons.person_add_alt_1_outlined),
          ),
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () {
              ref.invalidate(cashiersProvider);
              ref.invalidate(userOutletsProvider);
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: cashiers.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('$e', textAlign: TextAlign.center),
          ),
        ),
        data: (list) {
          if (list.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.group_outlined, size: 48, color: AppColors.outline),
                    const SizedBox(height: 12),
                    const Text(
                      'Belum ada akun kasir',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tambahkan kasir agar mereka bisa mencatat transaksi.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppColors.slate),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _saving ? null : _addCashier,
                      icon: const Icon(Icons.person_add_alt_1_outlined),
                      label: const Text('Tambah Kasir'),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final user = list[index];
              final outlets = ((user['outlets'] as String?) ?? '').trim();
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.surfaceMuted,
                    child: Text(
                      _initial((user['name'] as String?) ?? '?'),
                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.midnight),
                    ),
                  ),
                  title: Text(
                    (user['name'] as String?) ?? '-',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    outlets.isEmpty
                        ? (user['email'] as String?) ?? ''
                        : '${user['email'] ?? ''} · $outlets',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  trailing: IconButton(
                    tooltip: 'Nonaktifkan',
                    onPressed: () => _deactivate(user),
                    icon: const Icon(Icons.person_off_outlined, color: AppColors.error),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}