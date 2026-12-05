import 'dart:math' as math;

import '../../../core/utils/formatters.dart';
import '../../transactions/domain/category.dart';

/// Fixed costs the plan keeps as they are; everything else is flexible.
const _fixed = {
  'rent',
  'house_maintenance',
  'electricity',
  'gas',
  'water_bill',
  'mobile_recharge',
  'internet',
  'healthcare',
  'medicines',
  'education',
  'loan_emi',
  'credit_card_payment',
  'insurance',
  'investments',
  'bank_charges',
};

/// Fixed costs (rent, EMI, bills…) are paid about once a month, so they're
/// never projected forward like day-to-day spending.
bool isFixedCategory(String categoryId) => _fixed.contains(categoryId);

/// Projects a running month's spending per category to a full month:
/// flexible spending at the current daily pace, fixed costs as paid.
Map<String, double> projectSpend(Map<String, double> soFar, DateTime month, DateTime now) {
  final scale = projectMonth(1, month, now);
  if (scale == 1) return soFar;
  return {for (final e in soFar.entries) e.key: isFixedCategory(e.key) ? e.value : e.value * scale};
}

/// Practical ways to cut each flexible category.
const _tips = {
  'food_dining': 'Cook at home a couple more days a week and limit food delivery.',
  'groceries': 'Plan weekly meals, shop with a list and buy staples in bulk.',
  'tea_coffee': 'Brew at home more often and keep café visits to a few a week.',
  'non_veg': 'Buy meat and fish on offer days in larger packs and freeze portions.',
  'vegetables': 'Buy seasonal produce at local markets and plan meals to cut waste.',
  'home_appliances': 'Postpone non-urgent appliance purchases and wait for sales.',
  'electronics': 'Delay gadget upgrades and compare prices before buying.',
  'shopping': 'Wait 48 hours before non-essential purchases and unsubscribe from sale alerts.',
  'transportation': 'Club errands, and use public transport or pooling where you can.',
  'fuel': 'Combine trips and keep tyres inflated to use less fuel.',
  'entertainment': 'Pick one paid outing a week and look for free events.',
  'subscription': "Cancel subscriptions you didn't use this month.",
  'travel': 'Book travel early and compare fares before paying.',
  'hotel': 'Choose stays with free cancellation and compare prices.',
  'atm_withdrawal': 'Withdraw a fixed weekly cash amount instead of topping up often.',
  'personal_transfer': 'Set a monthly limit for transfers to friends and family.',
  'others': 'Categorise "Others" spends so you can see where this money goes.',
};

/// Practical way to cut spending in [categoryId], if there is one.
String? planTipFor(String categoryId) => _tips[categoryId];

/// One category's plan for a month.
class CategoryPlan {
  const CategoryPlan({
    required this.category,
    required this.previous,
    required this.current,
    required this.baseline,
    required this.target,
    required this.fixed,
    required this.cutPercent,
  });

  final CategoryDef category;

  /// Spending two months and one month before the planned month.
  final double previous;
  final double current;

  /// What the category would cost without changes (see [SpendingPlan.build]).
  final double baseline;
  final double target;

  /// Fixed cost: kept as is.
  final bool fixed;

  /// Cut applied to the baseline, in percent (0 for fixed costs).
  final int cutPercent;

  double get saving => math.max(0, baseline - target);

  /// Saving compared with [current], the latest full month.
  double get savingVsCurrent => current - target;

  String? get tip => fixed || saving <= 0 ? null : _tips[category.id] ?? 'Look for one or two spends here you can skip.';

  /// Spending rose more than 10% month on month.
  bool get rising => previous > 0 && current > previous * 1.1;
}

/// Spending plan for one month, built from the two months before it.
class SpendingPlan {
  const SpendingPlan({required this.month, required this.items, required this.budgetLimited});

  /// First day of the planned month.
  final DateTime month;

  /// Largest target first.
  final List<CategoryPlan> items;

  /// Flexible targets were trimmed further to fit the monthly budget.
  final bool budgetLimited;

  double get previousTotal => items.fold(0, (s, i) => s + i.previous);
  double get currentTotal => items.fold(0, (s, i) => s + i.current);
  double get baselineTotal => items.fold(0, (s, i) => s + i.baseline);
  double get targetTotal => items.fold(0, (s, i) => s + i.target);

  /// Planned saving against the latest full month.
  double get savingVsCurrent => currentTotal - targetTotal;
  double get savingPercent => currentTotal <= 0 ? 0 : savingVsCurrent / currentTotal * 100;

  bool get isEmpty => items.isEmpty;

  /// Builds the plan for [month] from spending per category in the month
  /// before it ([current]) and the one before that ([previous]).
  ///
  /// * Fixed costs (rent, EMI, bills, insurance, investments, medical,
  ///   education) keep their latest amount.
  /// * Flexible spending starts from the average of the two months, never
  ///   above the latest month, and is cut by 10% — 20% if it is rising, 5% if
  ///   it is already falling.
  /// * With a monthly [budget], flexible targets are trimmed further (to at
  ///   most half their baseline) so the total fits.
  /// Targets are rounded to whole tens.
  static SpendingPlan build({
    required DateTime month,
    required Map<String, double> previous,
    required Map<String, double> current,
    double? budget,
  }) {
    final ids = {...previous.keys, ...current.keys}.where((id) => !Categories.byId(id).isIncome);
    var items = <CategoryPlan>[];
    for (final id in ids) {
      final p = previous[id] ?? 0, c = current[id] ?? 0;
      if (p <= 0 && c <= 0) continue;
      final cat = Categories.byId(id);
      final fixed = _fixed.contains(cat.id);
      if (fixed) {
        final base = c > 0 ? c : p;
        items.add(CategoryPlan(category: cat, previous: p, current: c, baseline: base, target: _round(base), fixed: true, cutPercent: 0));
        continue;
      }
      final avg = p > 0 && c > 0 ? (p + c) / 2 : (c > 0 ? c : p);
      final base = c > 0 ? math.min(avg, c) : avg;
      final cut = p > 0 && c > p * 1.1
          ? 20
          : p > 0 && c < p * 0.9
              ? 5
              : 10;
      items.add(CategoryPlan(category: cat, previous: p, current: c, baseline: base, target: _round(base * (100 - cut) / 100), fixed: false, cutPercent: cut));
    }

    var limited = false;
    final total = items.fold<double>(0, (s, i) => s + i.target);
    if (budget != null && budget > 0 && total > budget) {
      final flexible = items.where((i) => !i.fixed).fold<double>(0, (s, i) => s + i.target);
      if (flexible > 0) {
        final factor = math.max(0.0, (flexible - (total - budget)) / flexible);
        items = [
          for (final i in items)
            if (i.fixed)
              i
            else
              () {
                final t = _round(math.max(i.baseline * 0.5, i.target * factor));
                return CategoryPlan(
                  category: i.category,
                  previous: i.previous,
                  current: i.current,
                  baseline: i.baseline,
                  target: t,
                  fixed: false,
                  cutPercent: i.baseline <= 0 ? 0 : ((1 - t / i.baseline) * 100).round(),
                );
              }(),
        ];
        limited = true;
      }
    }
    items.sort((a, b) => b.target.compareTo(a.target));
    return SpendingPlan(month: DateTime(month.year, month.month), items: items, budgetLimited: limited);
  }

  static double _round(double v) => (v / 10).round() * 10.0;
}

/// How a month did against the plan built from the two months before it.
class PlanTrack {
  const PlanTrack({required this.plan, required this.actual, this.inProgress = false, this.actualByCategory = const {}});

  final SpendingPlan plan;

  /// Money out in the planned month (so far, when [inProgress]).
  final double actual;
  final bool inProgress;

  /// [actual] by category, used to project a running month.
  final Map<String, double> actualByCategory;

  double get target => plan.targetTotal;

  /// Positive = under the plan (saved), negative = over it.
  double get difference => target - actual;
  bool get onPlan => actual <= target;
  double get usedFraction => target <= 0 ? 0 : actual / target;
}

/// Projects a month still in progress to a full month at the current pace.
double projectMonth(double spentSoFar, DateTime month, DateTime now) {
  if (now.year != month.year || now.month != month.month) return spentSoFar;
  final days = DateTime(month.year, month.month + 1, 0).day;
  return spentSoFar / now.day * days;
}

/// Where the current month stands against its savings plan.
enum PlanStatus { onTrack, offPace, over }

extension PlanTrackStatus on PlanTrack {
  /// Spending projected to a full month: flexible spending at the current
  /// daily pace, fixed costs as paid (the actual for a finished month).
  double projected(DateTime now) {
    if (!inProgress) return actual;
    if (actualByCategory.isEmpty) return projectMonth(actual, plan.month, now);
    return projectSpend(actualByCategory, plan.month, now).values.fold(0, (s, v) => s + v);
  }

  /// Over the plan already; off pace when, from day 5 on, the month is
  /// projected to end above it; otherwise on track.
  PlanStatus status(DateTime now) {
    if (actual > target) return PlanStatus.over;
    if (inProgress && now.day >= 5 && projected(now) > target) return PlanStatus.offPace;
    return PlanStatus.onTrack;
  }

  /// Days left in the planned month, counting today (0 once it's over).
  int daysLeft(DateTime now) {
    if (!inProgress) return 0;
    return DateTime(plan.month.year, plan.month.month + 1, 0).day - now.day + 1;
  }

  /// Daily spend that keeps the rest of the month within the plan.
  double? perDayToStay(DateTime now) {
    final d = daysLeft(now);
    final left = target - actual;
    return d <= 0 || left <= 0 ? null : left / d;
  }
}

/// Savings-plan notification stages, each sent once per month (stored on the
/// profile as `savingsAlerts`: yyyy-MM → highest stage sent).
abstract final class SavingsAlert {
  static const ready = 1, offPace = 2, over = 3;

  /// The alert to send for [track] (the current month), or null when nothing
  /// new has happened since stage [alreadySent]. [lastMonth] adds how the
  /// previous month did to the "plan ready" message.
  static ({int stage, String title, String body})? due(
    PlanTrack track, {
    required int alreadySent,
    required String currency,
    required DateTime now,
    PlanTrack? lastMonth,
  }) {
    String m(double v) => Fmt.money(v, currency: currency);
    final month = Fmt.month(track.plan.month);
    final daily = track.perDayToStay(now);
    final days = track.daysLeft(now);
    final keepUnder = daily == null ? '' : ' Keep spending under ${m(daily)}/day for the remaining $days day${days == 1 ? '' : 's'}.';
    final stage = switch (track.status(now)) {
      PlanStatus.over => over,
      PlanStatus.offPace => offPace,
      PlanStatus.onTrack => ready,
    };
    if (stage <= alreadySent) return null;
    return switch (stage) {
      over => (
          stage: over,
          title: "You've crossed this month's savings plan",
          body: '${m(track.actual)} spent in $month against a plan of ${m(track.target)} — ${m(-track.difference)} over. '
              "Pause non-essential spending; next month's plan will account for it.",
        ),
      offPace => (
          stage: offPace,
          title: "You're spending faster than your plan",
          body: '${m(track.actual)} spent so far. At this pace $month ends near ${m(track.projected(now))}, '
              '${m(track.projected(now) - track.target)} over the ${m(track.target)} plan.$keepUnder',
        ),
      _ => (
          stage: ready,
          title: 'Your $month savings plan is ready',
          body: [
            if (lastMonth != null && !lastMonth.inProgress)
              lastMonth.onPlan
                  ? '${Fmt.month(lastMonth.plan.month)}: saved ${m(lastMonth.difference)} vs plan.'
                  : '${Fmt.month(lastMonth.plan.month)}: went ${m(-lastMonth.difference)} over plan.',
            'Spend up to ${m(track.target)} this month.$keepUnder',
          ].join(' '),
        ),
    };
  }
}
