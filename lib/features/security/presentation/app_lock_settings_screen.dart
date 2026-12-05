import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../data/app_lock_service.dart';
import '../domain/app_lock.dart';

/// Profile → App lock: turn the fingerprint / screen-lock gate on or off and
/// choose when it locks again. Saved on this phone only.
class AppLockSettingsScreen extends ConsumerStatefulWidget {
  const AppLockSettingsScreen({super.key});

  @override
  ConsumerState<AppLockSettingsScreen> createState() => _AppLockSettingsScreenState();
}

class _AppLockSettingsScreenState extends ConsumerState<AppLockSettingsScreen> {
  bool? _available;
  List<BiometricType> _biometrics = const [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final service = ref.read(appLockServiceProvider);
    final available = await service.isAvailable();
    final bio = available ? await service.biometrics() : const <BiometricType>[];
    if (mounted) {
      setState(() {
        _available = available;
        _biometrics = bio;
      });
    }
  }

  /// Turning the lock on or off needs a successful check first, so nobody
  /// else holding the phone can switch it off.
  Future<void> _toggle(AppLockSettings s, bool on) async {
    if (_available != true) {
      showSnack(context, 'Set up a fingerprint or screen lock in your phone settings first.', error: true);
      return;
    }
    setState(() => _busy = true);
    final ok = await ref.read(appLockServiceProvider).authenticate(on ? 'Confirm to turn on app lock' : 'Confirm to turn off app lock');
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      showSnack(context, 'Not confirmed — app lock unchanged.', error: true);
      return;
    }
    await ref.read(appLockSettingsProvider.notifier).save(s.copyWith(enabled: on));
    if (mounted) showSnack(context, on ? 'App lock is on' : 'App lock is off');
  }

  String get _method {
    if (_biometrics.contains(BiometricType.face)) return 'Face unlock or your screen lock';
    if (_biometrics.isNotEmpty) return 'Fingerprint or your screen lock';
    return 'Your phone PIN, pattern or password';
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appLockSettingsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('App lock')),
      body: s == null || _available == null
          ? const SkeletonCards(count: 2, height: 72, padding: EdgeInsets.all(20))
          : ListView(padding: const EdgeInsets.all(20), children: [
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: SwitchListTile(
                  value: s.enabled,
                  onChanged: _busy ? null : (v) => _toggle(s, v),
                  secondary: const Icon(Icons.fingerprint_rounded),
                  title: const Text('Lock Smart Spend', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(_available! ? 'Unlock with: $_method' : 'No fingerprint or screen lock set up on this phone'),
                ),
              ),
              if (s.enabled) ...[
                const SizedBox(height: 16),
                Text('Lock again', style: context.text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: RadioGroup<Duration>(
                    groupValue: s.lockAfter,
                    onChanged: (d) => d == null ? null : ref.read(appLockSettingsProvider.notifier).save(s.copyWith(lockAfter: d)),
                    child: Column(children: [
                      for (final d in AppLockSettings.lockAfterOptions)
                        RadioListTile<Duration>(value: d, title: Text(AppLockSettings.label(d)), subtitle: d == Duration.zero ? const Text('Every time you leave the app') : null),
                    ]),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                'The app asks for your fingerprint, face or screen lock when it opens and when you return to it. '
                'This setting is saved on this phone only. Notifications still arrive while the app is locked.',
                style: context.text.bodySmall?.copyWith(color: context.secondaryText, height: 1.4),
              ),
            ]),
    );
  }
}
