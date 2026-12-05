import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../data/savings_providers.dart';
import '../domain/spending_plan.dart';

extension PlanStatusX on PlanStatus {
  String get label => switch (this) {
        PlanStatus.onTrack => 'On track',
        PlanStatus.offPace => 'Off pace',
        PlanStatus.over => 'Over plan',
      };

  Color get color => switch (this) {
        PlanStatus.onTrack => AppColors.income,
        PlanStatus.offPace => AppColors.warning,
        PlanStatus.over => AppColors.expense,
      };

  IconData get icon => switch (this) {
        PlanStatus.onTrack => Icons.check_circle_rounded,
        PlanStatus.offPace => Icons.speed_rounded,
        PlanStatus.over => Icons.error_rounded,
      };
}

/// Small coloured chip with this month's savings-plan status (On track /
/// Off pace / Over plan). Hidden while loading or when there is no plan.
class SavingsStatusChip extends ConsumerWidget {
  const SavingsStatusChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(currentPlanTrackProvider);
    if (track == null) return const SizedBox.shrink();
    final s = track.status(AppClock.now());
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: s.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(s.icon, size: 13, color: s.color),
        const SizedBox(width: 4),
        Text(s.label, style: context.text.labelSmall?.copyWith(color: s.color, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

/// Home-page strip: this month's savings-plan status with one line of
/// detail. Hidden while loading or when there is no plan yet.
class SavingsPlanStrip extends ConsumerWidget {
  const SavingsPlanStrip({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(currentPlanTrackProvider);
    if (track == null) return const SizedBox.shrink();
    final now = AppClock.now();
    final s = track.status(now);
    final currency = ref.watch(activeWorkspaceProvider).value?.currency ?? 'INR';
    String m(double v) => Fmt.money(v, currency: currency);
    final daily = track.perDayToStay(now);
    final detail = switch (s) {
      PlanStatus.over => '${m(-track.difference)} over this month\'s ${m(track.target)} plan',
      PlanStatus.offPace => 'Heading for ${m(track.projected(now))} vs a ${m(track.target)} plan${daily == null ? '' : ' · keep under ${m(daily)}/day'}',
      PlanStatus.onTrack => '${m(track.difference)} left of the ${m(track.target)} plan${daily == null ? '' : ' · ${m(daily)}/day'}',
    };
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onTap: onTap,
      borderColor: s == PlanStatus.onTrack ? null : s.color.withValues(alpha: 0.6),
      child: Row(children: [
        Icon(Icons.savings_outlined, color: s.color, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('Savings plan', style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              const SavingsStatusChip(),
            ]),
            const SizedBox(height: 2),
            Text(detail, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.text.labelSmall?.copyWith(color: context.secondaryText)),
          ]),
        ),
        const Icon(Icons.chevron_right_rounded, size: 20),
      ]),
    );
  }
}
