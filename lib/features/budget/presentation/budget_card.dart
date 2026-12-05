import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_range.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../domain/budget.dart';

extension BudgetLevelX on BudgetLevel {
  Color get color => switch (this) {
        BudgetLevel.onTrack => AppColors.income,
        BudgetLevel.caution => AppColors.blue,
        BudgetLevel.warning => AppColors.warning,
        BudgetLevel.critical => const Color(0xFFEB6834),
        BudgetLevel.over => AppColors.expense,
      };

  IconData get icon => switch (this) {
        BudgetLevel.onTrack => Icons.account_balance_wallet_rounded,
        BudgetLevel.caution => Icons.info_outline_rounded,
        BudgetLevel.warning || BudgetLevel.critical => Icons.warning_amber_rounded,
        BudgetLevel.over => Icons.error_outline_rounded,
      };
}

/// Monthly budget progress for one month: that month's spending against the
/// budget, the stage reached (30/50/70/80/90/100%) and advice on cutting back.
/// Shown only for monthly periods.
///
/// [onTap] opens the budget page from the home page; null where the card is
/// already on that page.
class BudgetCard extends ConsumerWidget {
  const BudgetCard({super.key, required this.period, required this.spent, required this.currency, this.onTap});

  final DateRangePeriod period;
  final double spent;
  final String currency;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (period.type != PeriodType.monthly) return const SizedBox.shrink();
    final budget = ref.watch(profileProvider).value?.monthlyBudget;
    if (budget == null || budget <= 0) {
      if (onTap == null) return const SizedBox.shrink();
      return AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        onTap: onTap,
        child: Row(children: [
          const Icon(Icons.account_balance_wallet_outlined, color: AppColors.blue, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text('Set a monthly budget', style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
          Text('Get alerts', style: context.text.labelMedium?.copyWith(color: context.secondaryText)),
          const Icon(Icons.chevron_right_rounded, size: 20),
        ]),
      );
    }
    final s = BudgetStatus(budget: budget, spent: spent);
    final c = s.level.color;
    final now = AppClock.now();
    final daysLeft = BudgetStatus.daysLeft(period.start, now);
    final isPast = !period.end.isAfter(now);
    String m(double v) => Fmt.money(v, currency: currency);

    // Current month: advice for the stage reached. Past month: a summary.
    // Future month: nothing to advise yet.
    final String? note = daysLeft > 0
        ? s.advice(currency: currency, daysLeft: daysLeft)
        : isPast
            ? (s.level == BudgetLevel.over
                ? 'Went ${m(s.overBy)} over budget in ${Fmt.month(period.start)}.'
                : 'Used ${s.percent}% of the budget in ${Fmt.month(period.start)}.')
            : null;

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      onTap: onTap,
      borderColor: s.level.index >= BudgetLevel.warning.index ? c.withValues(alpha: 0.7) : null,
      color: s.level.index >= BudgetLevel.critical.index ? Color.alphaBlend(c.withValues(alpha: context.isDark ? 0.14 : 0.06), context.cardColor) : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(s.level.icon, color: c, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.level == BudgetLevel.over ? 'Over budget' : 'Budget',
                  style: context.text.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: s.level == BudgetLevel.over ? c : null)),
              Text(Fmt.month(period.start), style: context.text.labelSmall?.copyWith(color: context.secondaryText)),
            ]),
          ),
          if (s.stage > 0)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
              child: Text(s.stage >= 100 ? 'Crossed' : '${s.stage}%+ reached',
                  style: context.text.labelSmall?.copyWith(fontWeight: FontWeight.w700, color: c)),
            ),
          Text('${s.percent}% used', style: context.text.labelLarge?.copyWith(fontWeight: FontWeight.w700, color: c)),
          if (onTap != null) const Icon(Icons.chevron_right_rounded, size: 20),
        ]),
        const SizedBox(height: 10),
        _StagedBar(fraction: s.fraction, color: c, reachedStage: s.stage),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: Text('Spent ${m(spent)} of ${m(budget)}',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.labelMedium?.copyWith(color: context.secondaryText)),
          ),
          Text(s.level == BudgetLevel.over ? 'Over by ${m(s.overBy)}' : '${m(s.remaining)} left',
              style: context.text.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: s.level == BudgetLevel.onTrack ? null : c)),
        ]),
        if (note != null) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: c.withValues(alpha: context.isDark ? 0.16 : 0.08), borderRadius: BorderRadius.circular(10)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.tips_and_updates_outlined, size: 16, color: c),
              const SizedBox(width: 8),
              Expanded(child: Text(note, style: context.text.labelMedium?.copyWith(height: 1.35))),
            ]),
          ),
        ],
      ]),
    );
  }
}

/// Progress bar with small ticks at each alert stage (30/50/70/80/90%);
/// ticks already passed take the bar's colour.
class _StagedBar extends StatelessWidget {
  const _StagedBar({required this.fraction, required this.color, required this.reachedStage});
  final double fraction;
  final Color color;
  final int reachedStage;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => SizedBox(
          height: 14,
          child: Stack(alignment: Alignment.centerLeft, children: [
            ProgressBar(value: fraction.clamp(0, 1).toDouble(), color: color, height: 8),
            for (final t in BudgetStatus.thresholds.where((t) => t < 100))
              Positioned(
                left: box.maxWidth * t / 100 - 1,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 2,
                  decoration: BoxDecoration(
                    color: t <= reachedStage ? color : (context.isDark ? Colors.white30 : AppColors.textSecondary.withValues(alpha: 0.45)),
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ),
          ]),
        ),
      );
}
