import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_range.dart';
import '../../../core/utils/formatters.dart';
import '../../dashboard/domain/period_aggregate.dart';
import '../../dashboard/presentation/dashboard_providers.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/category.dart';
import '../domain/money_tips.dart';
import '../domain/spending_plan.dart';

/// Per-month figures (yyyy-MM → aggregate) covering what the savings plan
/// needs for [period]: for a month, it and the two months before; for a year,
/// November of the year before through December (up to this month).
/// Loaded with one date-scoped query.
final savingsMonthsProvider = FutureProvider.family<Map<String, PeriodAggregate>, DateRangePeriod>((ref, period) async {
  final wid = ref.watch(activeWorkspaceIdProvider);
  if (wid == null) return const {};
  final currency = ref.watch(activeWorkspaceProvider).value?.currency ?? 'INR';
  final start = DateTime(period.start.year, period.start.month - 2);
  final now = AppClock.now();
  final thisMonthEnd = DateTime(now.year, now.month + 1);
  final end = period.end.isAfter(thisMonthEnd) ? thisMonthEnd : period.end;
  if (!end.isAfter(start)) return const {};
  final txs = await ref.watch(transactionRepositoryProvider).getRange(wid, start, end, limit: 6000);
  return aggregateByMonth(txs, currency: currency);
});

/// Splits transactions by local month (yyyy-MM) and aggregates each month.
Map<String, PeriodAggregate> aggregateByMonth(Iterable<FinancialTransaction> txs, {String currency = 'INR'}) {
  final byMonth = <String, List<FinancialTransaction>>{};
  for (final t in txs) {
    byMonth.putIfAbsent(Fmt.monthKey(AppClock.toLocal(t.transactionDate)), () => []).add(t);
  }
  return {for (final e in byMonth.entries) e.key: FinancialCalculator.aggregate(e.value, currency: currency)};
}

/// Month view of the savings plan for month [month]: last month, this month
/// and the plan for next month, plus how [month] is doing against its own
/// plan.
class MonthSavingsView {
  MonthSavingsView({required this.month, required this.previous, required this.current, required this.projected, required this.nextPlan, this.track});

  final DateTime month;

  /// Money out by category in the month before [month], and in [month]
  /// (so far, when [projected]).
  final Map<String, double> previous;
  final Map<String, double> current;

  /// [month] is still in progress; [nextPlan] used its spending projected to
  /// a full month.
  final bool projected;
  final SpendingPlan nextPlan;
  final PlanTrack? track;

  double get previousTotal => previous.values.fold(0, (s, v) => s + v);
  double get currentTotal => current.values.fold(0, (s, v) => s + v);

  static MonthSavingsView build(DateTime month, Map<String, PeriodAggregate> months, {double? budget, DateTime? now}) {
    final n = now ?? AppClock.now();
    Map<String, double> spend(DateTime m) => months[Fmt.monthKey(DateTime(m.year, m.month))]?.spentByCategory ?? const {};
    final m = DateTime(month.year, month.month);
    final prev = spend(DateTime(m.year, m.month - 1));
    final cur = spend(m);
    final inProgress = n.year == m.year && n.month == m.month;
    // Rent / EMI / bills count as paid; only day-to-day spending is projected.
    final curFull = inProgress ? projectSpend(cur, m, n) : cur;
    final next = SpendingPlan.build(month: DateTime(m.year, m.month + 1), previous: prev, current: curFull, budget: budget);
    return MonthSavingsView(
      month: m,
      previous: prev,
      current: cur,
      projected: inProgress,
      nextPlan: next,
      track: trackMonth(m, months, budget: budget, now: n),
    );
  }
}

/// [month] against the plan built from its two previous months; null when
/// those months have no spending to plan from.
PlanTrack? trackMonth(DateTime month, Map<String, PeriodAggregate> months, {double? budget, DateTime? now}) {
  final n = now ?? AppClock.now();
  Map<String, double> spend(DateTime m) => months[Fmt.monthKey(DateTime(m.year, m.month))]?.spentByCategory ?? const {};
  final plan = SpendingPlan.build(
    month: month,
    previous: spend(DateTime(month.year, month.month - 2)),
    current: spend(DateTime(month.year, month.month - 1)),
    budget: budget,
  );
  if (plan.isEmpty) return null;
  final byCategory = spend(month);
  final actual = byCategory.values.fold<double>(0, (s, v) => s + v);
  return PlanTrack(plan: plan, actual: actual, actualByCategory: byCategory, inProgress: n.year == month.year && n.month == month.month);
}

/// Year view: each month of [year] up to this month against its plan.
List<(DateTime, PlanTrack?)> trackYear(int year, Map<String, PeriodAggregate> months, {double? budget, DateTime? now}) {
  final n = now ?? AppClock.now();
  final last = year < n.year ? 12 : (year == n.year ? n.month : 0);
  return [for (var mo = 1; mo <= last; mo++) (DateTime(year, mo), trackMonth(DateTime(year, mo), months, budget: budget, now: n))];
}

/// This month against its savings plan, from the live month listeners the
/// dashboard uses (this month and the two before it); null while loading or
/// when there is no plan yet.
final currentPlanTrackProvider = Provider<PlanTrack?>((ref) {
  final now = AppClock.now();
  final months = <String, PeriodAggregate>{};
  for (var back = 0; back <= 2; back++) {
    final m = DateRangePeriod.month(now.year, now.month - back);
    final agg = ref.watch(periodAggregateProvider(m)).value;
    if (agg == null) return null;
    months[Fmt.monthKey(m.start)] = agg;
  }
  return trackMonth(DateTime(now.year, now.month), months, budget: ref.watch(profileProvider).value?.monthlyBudget, now: now);
});

/// Today's numbers for the money tips, from data already loaded for the
/// savings check. Day-to-day (flexible) spending only for "today" and the
/// daily limit: rent / EMI / bills paid today shouldn't read as overspending,
/// and fixed costs still due shouldn't inflate the allowance.
SpendingSnapshot spendingSnapshot({
  required DateTime now,
  required Iterable<FinancialTransaction> transactions,
  required Map<String, PeriodAggregate> months,
  PlanTrack? track,
  double? budget,
  String currency = 'INR',
}) {
  final month = DateTime(now.year, now.month);
  final thisMonth = months[Fmt.monthKey(month)];
  final lastMonth = months[Fmt.monthKey(DateTime(now.year, now.month - 1))];
  double flexible(Map<String, double>? byCat) =>
      (byCat ?? const {}).entries.where((e) => !isFixedCategory(e.key)).fold(0.0, (s, e) => s + e.value);

  final todayKey = Fmt.dayKey(now);
  final spentToday = transactions
      .where((t) => !t.isInflow && t.countsTowardTotals && t.currency == currency && !isFixedCategory(t.categoryId))
      .where((t) => Fmt.dayKey(AppClock.toLocal(t.transactionDate)) == todayKey)
      .fold(0.0, (s, t) => s + t.amount);
  final flexSpent = flexible(thisMonth?.spentByCategory);
  final daysLeft = DateTime(now.year, now.month + 1, 0).day - now.day + 1;

  double? limit;
  var over = 0.0;
  if (track != null) {
    final flexTarget = track.plan.items.where((i) => !i.fixed).fold(0.0, (s, i) => s + i.target);
    final left = flexTarget - flexSpent;
    limit = left > 0 ? left / daysLeft : null;
    if (track.actual > track.target) over = track.actual - track.target;
  } else {
    limit = MoneyTips.dailyLimit(
      now: now,
      spentThisMonth: budget != null ? (thisMonth?.outflow ?? 0) : flexSpent,
      lastMonthTotal: flexible(lastMonth?.spentByCategory),
      budget: budget,
    );
    if (budget != null && (thisMonth?.outflow ?? 0) > budget) over = (thisMonth?.outflow ?? 0) - budget;
  }

  final flexCats = (thisMonth?.spentByCategory ?? const <String, double>{}).entries.where((e) => !isFixedCategory(e.key)).toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  final top = flexCats.isEmpty ? null : flexCats.first;

  var streak = 0;
  for (var d = 1; d <= 30; d++) {
    final day = DateTime(now.year, now.month, now.day - d);
    final agg = months[Fmt.monthKey(day)];
    if (agg == null) break;
    if ((agg.byDay[Fmt.dayKey(day)]?.outflow ?? 0) > 0) break;
    streak++;
  }

  return SpendingSnapshot(
    now: now,
    spentToday: spentToday,
    spentThisMonth: thisMonth?.outflow ?? 0,
    lastMonthTotal: lastMonth?.outflow ?? 0,
    dailyLimit: limit,
    overPlanBy: over,
    topCategoryId: top?.key,
    topCategoryName: top == null ? null : Categories.byId(top.key).name,
    topCategoryAmount: top?.value ?? 0,
    noSpendStreak: streak,
    currency: currency,
  );
}
