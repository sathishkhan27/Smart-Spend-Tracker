import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'bootstrap.dart';
import 'core/di/providers.dart';
import 'features/festival/data/festival_providers.dart';
import 'features/security/data/app_lock_service.dart';

Future<void> main() async {
  final boot = await Bootstrap.init();
  // Known before the first frame, so startup shows no extra cover.
  await AppLockSettingsNotifier.preload();
  // Cached festival calendar and settings: the right greeting from frame one, offline too.
  await FestivalStore.preload();
  runApp(ProviderScope(
    overrides: [
      localStoreProvider.overrideWithValue(boot.localStore),
      notificationServiceProvider.overrideWithValue(boot.notifications),
    ],
    child: boot.firebaseReady ? const SmartSpendApp() : FirebaseSetupRequiredApp(error: boot.error),
  ));
}
