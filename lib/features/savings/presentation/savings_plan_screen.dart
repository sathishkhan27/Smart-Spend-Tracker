import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_range.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/category_icon.dart';
import '../../../core/widgets/common.dart';
import '../../dashboard/presentation/widgets/charts.dart';
import '../../dashboard/presentation/widgets/period_selector.dart';
import '../data/savings_providers.dart';
import '../domain/spending_plan.dart';

/// Savings plan: for a month, last month vs this month vs a plan for next
/// month with per-category targets and tips, plus how the month is doing
/// against its own plan; for a year, every month against its plan.
class SavingsPlanScreen extends ConsumerStatefulWidget {
  const SavingsPlanScreen({super.key, this.period});

  final DateRangePeriod? period;

  @override
  ConsumerState<SavingsPlanScreen> createState() => _SavingsPlanScreenState();
}

class _SavingsPlanScreenState extends ConsumerState<SavingsPlanScreen> {
  late DateRangePeriod _period = _normalize(widget.period ?? _thisMonth());

  static DateRangePeriod _thisMonth() {
    final n = AppClock.now();
    return DateRangePeriod.month(n.year, n.month);
  }

  /// Months and years only; a custom range keeps its first month.
  static DateRangePeriod _normalize(DateRangePeriod p) =>
      p.type == PeriodType.custom ? DateRangePeriod.month(p.start.year, p.start.month) : p;

  void _set(DateRangePeriod p) => setState(() => _period = _normalize(p));

  @override
  Widget build(BuildContext context) {
    final currency = ref.watch(activeWorkspaceProvider).value?.currency ?? 'INR';
    final budget = ref.watch(profileProvider).value?.monthlyBudget;
    final data = ref.watch(savingsMonthsProvider(_period));

    return Scaffold(
      appBar: AppBar(title: const Text('Savings plan')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(savingsMonthsProvider(_period).future),
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 40), children: [
          PeriodSelector(period: _period, onChanged: _set, allowCustom: false, compact: true),
          const SizedBox(height: 14),
          ...data.when(
            loading: () => const [Shimmer(child: Column(children: [Skeleton(height: 150, radius: 20), SizedBox(height: 14), Skeleton(height: 220, radius: 20), SizedBox(height: 14), SkeletonTile(), SkeletonTile()]))],
            error: (e, _) => [ErrorView(e, onRetry: () => ref.invalidate(savingsMonthsProvider(_period)))],
            data: (months) => _period.type == PeriodType.yearly
                ? _yearView(context, trackYear(_period.start.year, months, budget: budget), currency)
                : _monthView(context, MonthSavingsView.build(_period.start, months, budget: budget), currency, budget),
          ),
        ]),
      ),
    );
  }

  // ---------------------------------------------------------------- month

  List<Widget> _monthView(BuildContext context, MonthSavingsView v, String currency, double? budget) {
    String m(double x) => Fmt.money(x, currency: currency);
    final plan = v.nextPlan;
    final thisLabel = Fmt.month(v.month), nextLabel = Fmt.month(plan.month);
    if (plan.isEmpty) {
      return [
        const EmptyState(
          icon: Icons.savings_outlined,
          title: 'Not enough spending yet',
          message: 'A plan needs spending in this month or the month before it. Pick a month with transactions.',
        ),
      ];
    }
    final saving = plan.savingVsCurrent;
    final top = plan.items.take(5).toList();
    return [
      // Plan headline.
      AppCard(
        gradient: AppColors.heroGradient,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Your plan for $nextLabel', style: context.text.labelLarge?.copyWith(color: Colors.white70)),
          const SizedBox(height: 6),
          Text('Spend up to ${m(plan.targetTotal)}',
              style: context.text.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(
            saving > 0
                ? 'Save ${m(saving)} (${plan.savingPercent.toStringAsFixed(0)}%) compared with $thisLabel${v.projected ? ' at its current pace' : ''}.'
                : 'Keeps you at about the same level as $thisLabel.',
            style: context.text.bodyMedium?.copyWith(color: Colors.white),
          ),
          if (plan.budgetLimited && budget != null) ...[
            const SizedBox(height: 6),
            Text('Trimmed to fit your ${m(budget)} monthly budget.', style: context.text.labelMedium?.copyWith(color: Colors.white70)),
          ],
        ]),
      ),
      const SizedBox(height: 8),
      SectionHeader('Compare and plan',
          subtitle: '${Fmt.monthShort(DateTime(v.month.year, v.month.month - 1))} · ${Fmt.monthShort(v.month)}${v.projected ? ' (projected)' : ''} · ${Fmt.monthShort(plan.month)} plan'),
      AppCard(
        child: _GroupedBars(
          legends: [
            (Fmt.monthShort(DateTime(v.month.year, v.month.month - 1)), _prevColor(context)),
            ('${Fmt.monthShort(v.month)}${v.projected ? '*' : ''}', expenseColor(context)),
            ('${Fmt.monthShort(plan.month)} plan', AppColors.income),
          ],
          groups: [
            ('Total', [plan.previousTotal, plan.currentTotal, plan.targetTotal]),
            for (final i in top) (_short(i.category.name), [i.previous, i.current, i.target]),
          ],
          currency: currency,
        ),
      ),
      if (v.projected)
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 4),
          child: Text('* $thisLabel is still running: its spending so far (${m(v.currentTotal)}) is projected to a full month.',
              style: context.text.labelSmall?.copyWith(color: context.secondaryText)),
        ),
      const SizedBox(height: 8),
      SectionHeader('Category targets for $nextLabel', subtitle: 'Fixed costs stay; flexible spending gets a cut'),
      AppCard(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(children: [for (final i in plan.items) _PlanRow(i, currency)]),
      ),
      if (v.track != null) ...[
        const SizedBox(height: 8),
        SectionHeader('How $thisLabel ${v.track!.inProgress ? 'is going' : 'went'} vs its plan'),
        _TrackCard(v.track!, currency, monthStart: v.month),
      ],
      const SizedBox(height: 14),
      Text(
        'How the plan is made: each category starts from the average of the last two months (never above the latest month). '
        'Rent, EMI, bills, insurance, investments, medical and education stay as they are. Flexible spending is cut by 10% — '
        '20% if it is rising, 5% if you are already cutting back${budget != null ? ', and trimmed further to fit your budget' : ''}.',
        style: context.text.bodySmall?.copyWith(color: context.secondaryText, height: 1.4),
      ),
    ];
  }

  // ----------------------------------------------------------------- year

  List<Widget> _yearView(BuildContext context, List<(DateTime, PlanTrack?)> months, String currency) {
    String m(double x) => Fmt.money(x, currency: currency);
    final tracked = [for (final (d, t) in months) if (t != null) (d, t)];
    if (tracked.isEmpty) {
      return [
        const EmptyState(
          icon: Icons.savings_outlined,
          title: 'Nothing to track yet',
          message: 'A month is tracked against a plan built from its two previous months. Spending history will fill this in.',
        ),
      ];
    }
    final planned = tracked.fold<double>(0, (s, e) => s + e.$2.target);
    final actual = tracked.fold<double>(0, (s, e) => s + e.$2.actual);
    final onPlan = tracked.where((e) => e.$2.onPlan && !e.$2.inProgress).length;
    final finished = tracked.where((e) => !e.$2.inProgress).length;
    final diff = planned - actual;
    final good = diff >= 0;
    return [
      AppCard(
        gradient: AppColors.heroGradient,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${_period.start.year} so far', style: context.text.labelLarge?.copyWith(color: Colors.white70)),
          const SizedBox(height: 6),
          Text(good ? 'Saved ${m(diff)} vs plan' : 'Over plan by ${m(-diff)}',
              style: context.text.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('Planned ${m(planned)} · Spent ${m(actual)} · On plan in $onPlan of $finished finished month${finished == 1 ? '' : 's'}',
              style: context.text.bodyMedium?.copyWith(color: Colors.white)),
        ]),
      ),
      const SizedBox(height: 8),
      const SectionHeader('Plan vs actual by month'),
      AppCard(
        child: _GroupedBars(
          legends: [('Plan', AppColors.income), ('Actual', expenseColor(context))],
          groups: [
            for (final (d, t) in months) (Fmt.monthShort(d), [t?.target ?? 0, t?.actual ?? 0]),
          ],
          currency: currency,
          compact: true,
        ),
      ),
      const SizedBox(height: 8),
      const SectionHeader('Month by month', subtitle: 'Tap a month for its plan'),
      AppCard(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(children: [
          for (final (d, t) in months.reversed)
            ListTile(
              onTap: () => _set(DateRangePeriod.month(d.year, d.month)),
              title: Text(Fmt.month(d), style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
              subtitle: Text(
                t == null ? 'No plan (not enough earlier spending)' : 'Plan ${m(t.target)} · Spent ${m(t.actual)}${t.inProgress ? ' so far' : ''}',
                style: context.text.labelSmall?.copyWith(color: context.secondaryText),
              ),
              trailing: t == null
                  ? null
                  : _DiffChip(t.difference, currency, pending: t.inProgress && t.onPlan),
            ),
        ]),
      ),
    ];
  }

  static Color _prevColor(BuildContext c) => c.isDark ? Colors.white38 : AppColors.textSecondary.withValues(alpha: 0.6);

  static String _short(String name) {
    final w = name.split(RegExp(r'[\s&/]+')).first;
    return w.length > 9 ? '${w.substring(0, 8)}…' : w;
  }
}

/// One category: last month → this month → plan, saving and a tip.
class _PlanRow extends StatelessWidget {
  const _PlanRow(this.item, this.currency);
  final CategoryPlan item;
  final String currency;

  @override
  Widget build(BuildContext context) {
    String m(double x) => Fmt.money(x, currency: currency);
    final save = item.savingVsCurrent;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CategoryAvatar(item.category, size: 34),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(item.category.name, style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
              Text(m(item.target), style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 2),
            Row(children: [
              Expanded(
                child: Text('${m(item.previous)} → ${m(item.current)}${item.rising ? '  ▲ rising' : ''}',
                    style: context.text.labelSmall?.copyWith(color: item.rising ? AppColors.expense : context.secondaryText)),
              ),
              if (item.fixed)
                Text('Fixed', style: context.text.labelSmall?.copyWith(color: context.secondaryText, fontWeight: FontWeight.w700))
              else if (save > 0)
                Text('Save ${m(save)} · −${item.cutPercent}%',
                    style: context.text.labelSmall?.copyWith(color: AppColors.income, fontWeight: FontWeight.w700)),
            ]),
            if (item.tip != null) ...[
              const SizedBox(height: 4),
              Text(item.tip!, style: context.text.labelSmall?.copyWith(height: 1.35)),
            ],
          ]),
        ),
      ]),
    );
  }
}

/// A month against its plan: planned, spent, bar and verdict.
class _TrackCard extends StatelessWidget {
  const _TrackCard(this.track, this.currency, {required this.monthStart});
  final PlanTrack track;
  final String currency;
  final DateTime monthStart;

  @override
  Widget build(BuildContext context) {
    String m(double x) => Fmt.money(x, currency: currency);
    final t = track;
    final color = t.onPlan ? (t.usedFraction >= 0.9 ? AppColors.warning : AppColors.income) : AppColors.expense;
    final projected = t.inProgress ? t.projected(AppClock.now()) : null;
    final String verdict;
    if (!t.inProgress) {
      verdict = t.onPlan ? 'Well done — ${m(t.difference)} under the plan.' : 'Went ${m(-t.difference)} over the plan. Next month\'s targets account for it.';
    } else if (!t.onPlan) {
      verdict = 'Already ${m(-t.difference)} over the plan — keep the rest of the month to essentials.';
    } else if (projected != null && projected > t.target) {
      verdict = 'At this pace the month ends near ${m(projected)}, ${m(projected - t.target)} over the plan. Slow down to stay on track.';
    } else {
      verdict = 'On track: ${m(t.difference)} left in the plan for this month.';
    }
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('Planned ${m(t.target)}', style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
          Text('Spent ${m(t.actual)}${t.inProgress ? ' so far' : ''}', style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w700, color: color)),
        ]),
        const SizedBox(height: 10),
        ProgressBar(value: t.usedFraction.clamp(0, 1).toDouble(), color: color, height: 8),
        const SizedBox(height: 10),
        Text(verdict, style: context.text.labelMedium?.copyWith(height: 1.35)),
      ]),
    );
  }
}

/// "+₹X" under plan (green) or "−₹X" over (red); "on track" while a month is running.
class _DiffChip extends StatelessWidget {
  const _DiffChip(this.difference, this.currency, {this.pending = false});
  final double difference;
  final String currency;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final good = difference >= 0;
    final c = good ? AppColors.income : AppColors.expense;
    final text = pending ? 'On track' : '${good ? 'Saved' : 'Over'} ${Fmt.money(difference.abs(), currency: currency)}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
      child: Text(text, style: context.text.labelSmall?.copyWith(color: c, fontWeight: FontWeight.w700)),
    );
  }
}

/// Grouped bar chart: one group per label, one rod per legend entry.
class _GroupedBars extends StatelessWidget {
  const _GroupedBars({required this.legends, required this.groups, required this.currency, this.compact = false});
  final List<(String, Color)> legends;
  final List<(String, List<double>)> groups;
  final String currency;

  /// Thinner rods for many groups (12 months).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final maxY = groups.fold<double>(0, (mx, g) => g.$2.fold(mx, (a, v) => v > a ? v : a));
    final rodW = compact ? 6.0 : (legends.length > 2 ? 9.0 : 12.0);
    return Column(children: [
      Wrap(spacing: 16, runSpacing: 6, children: [for (final (l, c) in legends) LegendDot(c, l)]),
      const SizedBox(height: 16),
      SizedBox(
        height: 200,
        child: BarChart(
          BarChartData(
            maxY: maxY == 0 ? 1 : maxY * 1.15,
            alignment: BarChartAlignment.spaceAround,
            gridData: FlGridData(
              drawVerticalLine: false,
              horizontalInterval: maxY == 0 ? 1 : maxY / 3,
              getDrawingHorizontalLine: (_) => FlLine(color: context.theme.dividerColor, strokeWidth: 1),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 44,
                  interval: maxY == 0 ? 1 : maxY / 3,
                  getTitlesWidget: (v, meta) => v == meta.max
                      ? const SizedBox()
                      : Text(Fmt.compact(v, currency: currency), style: TextStyle(fontSize: 10, color: context.secondaryText)),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 26,
                  getTitlesWidget: (v, _) => Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(groups[v.toInt()].$1, style: TextStyle(fontSize: 10, color: context.secondaryText)),
                  ),
                ),
              ),
            ),
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => AppColors.navy,
                getTooltipItem: (group, _, rod, rodIndex) => BarTooltipItem(
                  '${groups[group.x].$1} • ${legends[rodIndex].$1}\n${Fmt.money(rod.toY, currency: currency)}',
                  const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
                ),
              ),
            ),
            barGroups: [
              for (var i = 0; i < groups.length; i++)
                BarChartGroupData(x: i, barsSpace: 2, barRods: [
                  for (var j = 0; j < legends.length; j++)
                    BarChartRodData(
                      toY: j < groups[i].$2.length ? groups[i].$2[j] : 0,
                      color: legends[j].$2,
                      width: rodW,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                ]),
            ],
          ),
          duration: const Duration(milliseconds: 500),
        ),
      ),
    ]);
  }
}
