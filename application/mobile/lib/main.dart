import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/update/app_update_dialog.dart';
import 'core/update/app_update_info.dart';
import 'core/update/app_update_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);

  runApp(const ProviderScope(child: SanadiqPosApp()));

  _scheduleStartupUpdateCheck();
}

/// Cek pembaruan berjalan paralel dengan durasi splash. `Future.wait` membuat
/// timeout HTTP 8 detik tak tampak: pengguna menunggu ~2 detik apa pun, dan
/// manifest yang lambat berubah jadi "tidak ada pembaruan" tanpa memperpanjang
/// startup. Dialog memakai context root navigator agar tetap muncul walau
/// `_Splash` sudah berganti layar oleh resolusi auth (unknown -> login/shell).
void _scheduleStartupUpdateCheck() {
  Future.wait<dynamic>([
    AppUpdateService.check(),
    Future<void>.delayed(const Duration(seconds: 2)),
  ]).then((results) async {
    final update = results[0] as ({AppUpdateInfo info, int installed})?;
    if (update == null) return;
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    await showAppUpdateDialog(
      context,
      update.info,
      installedVersionCode: update.installed,
    );
  });
}