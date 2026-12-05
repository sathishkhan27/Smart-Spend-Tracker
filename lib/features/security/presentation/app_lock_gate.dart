import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/brand_backdrop.dart';
import '../../auth/presentation/splash_screen.dart';
import '../data/app_lock_service.dart';

/// Covers the whole app with a lock screen when app lock is on: when the app
/// starts, and when it comes back after being in the background for the
/// chosen time. Unlocks with fingerprint / face, or the phone's PIN, pattern
/// or password.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate> with WidgetsBindingObserver {
  /// null until the settings are loaded (shows a plain cover meanwhile, so
  /// content never flashes before the lock appears).
  bool? _locked;
  bool _authenticating = false;
  bool _failed = false;
  DateTime? _backgroundedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final s = ref.read(appLockSettingsProvider);
    if (s != null) _applyStart(s.enabled);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _applyStart(bool enabled) {
    _locked = enabled;
    if (enabled) WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The system prompt itself pauses / resumes the app: ignore that.
    if (_authenticating) return;
    final settings = ref.read(appLockSettingsProvider);
    if (settings == null || !settings.enabled) return;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _backgroundedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final lock = settings.shouldLockOnResume(backgroundedAt: _backgroundedAt, now: DateTime.now());
      _backgroundedAt = null;
      if (lock && _locked != true) {
        setState(() {
          _locked = true;
          _failed = false;
        });
      }
      if (_locked == true) _unlock();
    }
  }

  Future<void> _unlock() async {
    if (_authenticating || _locked != true || !mounted) return;
    final service = ref.read(appLockServiceProvider);
    // The phone no longer has any screen lock: don't lock the user out.
    if (!await service.isAvailable()) {
      final s = ref.read(appLockSettingsProvider);
      if (s != null) await ref.read(appLockSettingsProvider.notifier).save(s.copyWith(enabled: false));
      if (mounted) setState(() => _locked = false);
      return;
    }
    setState(() {
      _authenticating = true;
      _failed = false;
    });
    final ok = await service.authenticate('Unlock Smart Spend');
    if (!mounted) return;
    setState(() {
      _authenticating = false;
      _locked = !ok;
      _failed = !ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Settings arrive asynchronously on first launch.
    ref.listen(appLockSettingsProvider, (prev, next) {
      if (prev == null && next != null && _locked == null) setState(() => _applyStart(next.enabled));
      // Turned off in settings while unlocked: nothing to do; turned on: stays unlocked until next time.
    });
    if (_locked == null && ref.read(appLockSettingsProvider) != null) {
      _applyStart(ref.read(appLockSettingsProvider)!.enabled);
    }
    final covered = _locked != false;
    return Stack(children: [
      // Kept mounted underneath so the app state survives locking.
      Offstage(offstage: covered, child: TickerMode(enabled: !covered, child: widget.child)),
      if (covered) Positioned.fill(child: _LockScreen(loading: _locked == null, busy: _authenticating, failed: _failed, onUnlock: _unlock)),
    ]);
  }
}

class _LockScreen extends StatelessWidget {
  const _LockScreen({required this.loading, required this.busy, required this.failed, required this.onUnlock});
  final bool loading;
  final bool busy;
  final bool failed;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    // Plain navy while settings load: same colour as the system splash.
    if (loading) return const ColoredBox(color: AppColors.navy, child: SizedBox.expand());
    return Material(
      color: AppColors.navy,
      child: LayoutBuilder(builder: (context, box) {
        // Logo in the same spot and size as on the splash, so nothing jumps.
        final endY = box.maxHeight * SplashScreen.logoCenter;
        const size = SplashScreen.logoSize;
        return Stack(fit: StackFit.expand, children: [
          const BrandBackdrop(),
          Positioned(
            left: box.maxWidth / 2 - size / 2,
            top: endY - size / 2,
            width: size,
            height: size,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size * 0.24),
                boxShadow: [BoxShadow(color: AppColors.blue.withValues(alpha: 0.55), blurRadius: 60, spreadRadius: 6)],
              ),
              child: const AppLogo(size: size, shadow: false),
            ),
          ),
          Positioned(
            left: 32,
            right: 32,
            top: endY + 84,
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.lock_rounded, color: AppColors.mint, size: 18),
                const SizedBox(width: 8),
                Text('Smart Spend is locked',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
              ]),
              const SizedBox(height: 8),
              Text(
                failed ? 'Not unlocked. Try again with your fingerprint or screen lock.' : 'Use your fingerprint, face or screen lock to open.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.75), height: 1.35),
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: busy ? null : onUnlock,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.navy,
                  disabledBackgroundColor: Colors.white.withValues(alpha: 0.6),
                  minimumSize: const Size(220, 52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                icon: const Icon(Icons.fingerprint_rounded, size: 24),
                label: Text(busy ? 'Waiting…' : 'Unlock', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              ),
            ]),
          ),
        ]);
      }),
    );
  }
}
