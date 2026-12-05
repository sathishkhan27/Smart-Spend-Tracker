import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/errors/failures.dart';
import '../domain/app_lock.dart';

/// Fingerprint / face / phone screen-lock checks (local_auth).
class AppLockService {
  AppLockService([LocalAuthentication? auth]) : _auth = auth ?? LocalAuthentication();
  final LocalAuthentication _auth;

  /// The phone has a fingerprint, face or screen lock (PIN / pattern /
  /// password) the app can use.
  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  /// Enrolled biometrics, e.g. fingerprint or face (empty = screen lock only).
  Future<List<BiometricType>> biometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } catch (_) {
      return const [];
    }
  }

  /// Shows the system prompt. Fingerprint or face first, with the phone's
  /// PIN / pattern / password as a fallback. Returns true when unlocked.
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(localizedReason: reason, persistAcrossBackgrounding: true);
    } on PlatformException catch (e, s) {
      ErrorHandler.log(e, s, 'appLock.authenticate');
      return false;
    } catch (e, s) {
      ErrorHandler.log(e, s, 'appLock.authenticate');
      return false;
    }
  }
}

/// Settings saved on this phone only.
class AppLockSettingsNotifier extends Notifier<AppLockSettings?> {
  static const _enabledKey = 'app_lock_enabled';
  static const _afterKey = 'app_lock_after_seconds';

  /// Read before runApp (see main.dart) so the first frame already knows
  /// whether to show the lock — no cover flashes on startup.
  static AppLockSettings? _preloaded;

  static Future<void> preload() async {
    try {
      final p = await SharedPreferences.getInstance();
      _preloaded = AppLockSettings(enabled: p.getBool(_enabledKey) ?? false, lockAfter: Duration(seconds: p.getInt(_afterKey) ?? 0));
    } catch (_) {
      _preloaded = const AppLockSettings();
    }
  }

  /// The preloaded settings; otherwise null until loaded from storage.
  @override
  AppLockSettings? build() {
    final pre = _preloaded;
    if (pre != null) return pre;
    _load();
    return null;
  }

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      state = AppLockSettings(enabled: p.getBool(_enabledKey) ?? false, lockAfter: Duration(seconds: p.getInt(_afterKey) ?? 0));
    } catch (_) {
      state = const AppLockSettings();
    }
  }

  Future<void> save(AppLockSettings s) async {
    state = s;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_enabledKey, s.enabled);
      await p.setInt(_afterKey, s.lockAfter.inSeconds);
    } catch (e, st) {
      ErrorHandler.log(e, st, 'appLock.save');
    }
  }
}

final appLockServiceProvider = Provider((_) => AppLockService());
final appLockSettingsProvider = NotifierProvider<AppLockSettingsNotifier, AppLockSettings?>(AppLockSettingsNotifier.new);
