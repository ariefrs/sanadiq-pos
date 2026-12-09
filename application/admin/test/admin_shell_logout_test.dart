// Uji tombol keluar pada layar sempit dengan nama & email panjang.
//
// Membuktikan: tombol keluar di sidebar terlihat utuh & dapat diklik, dan bilah
// atas tidak meluber keluar layar. Dipakai karena tombol keluar lama di bilah
// atas tertutup pada layar sempit.
//
// Sesi diisi lewat `shared_preferences` palsu sehingga `AuthController` asli
// (bukan objek palsu) yang memulihkan login.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sndq_admin/features/shell/admin_shell.dart';

const _logoutKey = ValueKey('sidebar-logout');
const _name = 'Super Admin Uji Panjang Sekali';
const _email = 'pexita.bekasi.kitchen.owner@example.domain.com';

void main() {
  Widget app() => ProviderScope(
        child: MaterialApp.router(
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => AdminShell(
                  currentPath: '/dashboard',
                  child: const Scaffold(body: Text('isi')),
                ),
              ),
            ],
          ),
        ),
      );

  Future<void> mount(WidgetTester tester, Size size) async {
    // Sesi tersimpan seperti hasil login sungguhan.
    SharedPreferences.setMockInitialValues({
      'sndq_admin_token': 'token-uji',
      'sndq_admin_user': jsonEncode({'name': _name, 'email': _email}),
    });
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(app());
    // Pemulihan sesi bersifat asinkron; tunggu hingga selesai.
    await tester.pumpAndSettle();
  }

  /// Tidak ada widget yang meluber (RenderFlex overflow) di seluruh layar.
  void expectNoOverflow(WidgetTester tester) {
    final problem = tester.takeException();
    expect(problem, isNull);
  }

  testWidgets('ponsel 360px: tombol keluar terlihat & menampilkan dialog', (tester) async {
    await mount(tester, const Size(360, 740));

    final btn = tester.widget<InkWell>(find.byKey(_logoutKey));
    expect(btn.onTap, isNotNull);

    final rect = tester.getRect(find.byKey(_logoutKey));
    expect(rect.left, greaterThanOrEqualTo(0));
    expect(rect.right, lessThanOrEqualTo(360));
    expect(rect.bottom, lessThanOrEqualTo(740));

    await tester.tap(find.byKey(_logoutKey));
    await tester.pumpAndSettle();
    expect(find.text('Yakin ingin keluar dari panel admin?'), findsOneWidget);
    expectNoOverflow(tester);
  });

  testWidgets('ponsel terkecil 320px: tidak meluber & tombol keluar tetap bisa diklik', (tester) async {
    await mount(tester, const Size(320, 640));

    await tester.tap(find.byKey(_logoutKey));
    await tester.pumpAndSettle();
    expect(find.text('Yakin ingin keluar dari panel admin?'), findsOneWidget);
    expectNoOverflow(tester);
  });

  testWidgets('desktop 1280px: nama & email admin tampil', (tester) async {
    await mount(tester, const Size(1280, 800));
    expect(find.text(_name), findsOneWidget);
    expect(find.text(_email), findsOneWidget);
    expectNoOverflow(tester);
  });

  testWidgets('setelah konfirmasi Keluar: sesi terhapus', (tester) async {
    await mount(tester, const Size(360, 740));

    await tester.tap(find.byKey(_logoutKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar').last);
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('sndq_admin_token'), isNull);
    expect(prefs.getString('sndq_admin_user'), isNull);
  });
}
