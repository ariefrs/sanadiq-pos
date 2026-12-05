import 'package:sanadiq_pos/core/theme/app_colors.dart';
import 'package:sanadiq_pos/core/widgets/brand_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Golden test untuk memastikan aset logo benar-benar ter-render
/// (bukan kotak kosong) di atas latar gelap maupun terang.
///
/// Catatan: `Image.asset` di-decode secara asinkron. Tanpa `runAsync` +
/// precache, frame pertama bisa tertangkap sebelum gambar siap sehingga
/// golden berisi kotak kosong.
Future<void> _pumpWithImage(WidgetTester tester, Widget child) async {
  await tester.runAsync(() async {
    await tester.pumpWidget(child);
    final context = tester.element(find.byType(Scaffold));
    await precacheImage(const AssetImage('assets/images/sndq_logo_white.png'), context);
    await precacheImage(const AssetImage('assets/images/sndq_mark.png'), context);
    await precacheImage(const AssetImage('assets/images/sndq_mark_white.png'), context);
    await Future<void>.delayed(const Duration(milliseconds: 200));
  });
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('logo tampil di latar midnight', (tester) async {
    await _pumpWithImage(
      tester,
      MaterialApp(
        home: Scaffold(
          backgroundColor: AppColors.midnight,
          body: Center(child: BrandLogo.full(height: 150, onDark: true)),
        ),
      ),
    );

    await expectLater(
      find.byType(BrandLogo),
      matchesGoldenFile('goldens/logo_on_dark.png'),
    );
  });

  testWidgets('logo tampil di latar terang', (tester) async {
    await _pumpWithImage(
      tester,
      MaterialApp(
        home: Scaffold(
          backgroundColor: AppColors.cloudWhite,
          body: Center(child: BrandLogo.full(height: 150)),
        ),
      ),
    );

    await expectLater(
      find.byType(BrandLogo),
      matchesGoldenFile('goldens/logo_on_light.png'),
    );
  });

  testWidgets('mark logo untuk header', (tester) async {
    await _pumpWithImage(
      tester,
      MaterialApp(
        home: Scaffold(
          backgroundColor: AppColors.midnight,
          body: Center(child: BrandLogo.mark(size: 40, onDark: true)),
        ),
      ),
    );

    await expectLater(
      find.byType(BrandLogo),
      matchesGoldenFile('goldens/logo_mark.png'),
    );
  });
}
