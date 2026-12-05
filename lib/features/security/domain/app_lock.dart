/// App lock settings for this phone (not synced: each device decides).
class AppLockSettings {
  const AppLockSettings({this.enabled = false, this.lockAfter = Duration.zero});

  final bool enabled;

  /// How long the app may be in the background before it locks again.
  final Duration lockAfter;

  /// Choices offered in settings.
  static const lockAfterOptions = [Duration.zero, Duration(minutes: 1), Duration(minutes: 5)];

  AppLockSettings copyWith({bool? enabled, Duration? lockAfter}) =>
      AppLockSettings(enabled: enabled ?? this.enabled, lockAfter: lockAfter ?? this.lockAfter);

  static String label(Duration d) => d == Duration.zero
      ? 'Immediately'
      : d.inMinutes == 1
          ? 'After 1 minute'
          : 'After ${d.inMinutes} minutes';

  /// Lock when coming back after being in the background since
  /// [backgroundedAt] for at least [lockAfter].
  bool shouldLockOnResume({required DateTime? backgroundedAt, required DateTime now}) =>
      enabled && backgroundedAt != null && now.difference(backgroundedAt) >= lockAfter;
}
