import 'dart:math' as math;

import '../../../core/utils/formatters.dart';
import 'spending_plan.dart';

/// Times of day for the money-tip notifications.
enum TipSlot {
  morning(9, 0),
  midday(13, 0),
  evening(19, 30),
  night(21, 30);

  const TipSlot(this.hour, this.minute);
  final int hour;
  final int minute;

  DateTime on(DateTime day) => DateTime(day.year, day.month, day.day, hour, minute);
}

/// The numbers the tips are built from (local, no extra reads).
class SpendingSnapshot {
  const SpendingSnapshot({
    required this.now,
    required this.spentToday,
    required this.spentThisMonth,
    required this.lastMonthTotal,
    this.dailyLimit,
    this.overPlanBy = 0,
    this.topCategoryId,
    this.topCategoryName,
    this.topCategoryAmount = 0,
    this.noSpendStreak = 0,
    this.currency = 'INR',
  });

  final DateTime now;
  final double spentToday;
  final double spentThisMonth;
  final double lastMonthTotal;

  /// Spending per day that keeps this month on plan / within budget; null
  /// when there's nothing left (or nothing to base it on).
  final double? dailyLimit;

  /// How far this month is over its plan or budget (0 when not over).
  final double overPlanBy;

  /// Biggest flexible spend this month, for targeted advice.
  final String? topCategoryId;
  final String? topCategoryName;
  final double topCategoryAmount;

  /// Days in a row before today with no spending.
  final int noSpendStreak;
  final String currency;
}

class MoneyTip {
  const MoneyTip(this.slot, this.at, this.title, this.body);
  final TipSlot slot;
  final DateTime at;
  final String title;
  final String body;
}

/// Builds the day's motivation / saving notifications from real numbers:
/// morning — today's spending limit; midday — progress so far; evening —
/// advice on the biggest category; night — the day's result and a nudge to
/// save what's left. Falls back to general saving tips when there's little
/// data. Only times still ahead are returned, plus tomorrow morning so the
/// tips keep coming even if the app isn't opened.
abstract final class MoneyTips {
  static const _general = [
    ('Try the 50/30/20 rule', 'Aim for 50% on needs, 30% on wants and 20% to savings. Start with whatever you can — even 5% builds the habit.'),
    ('Pay yourself first', 'Set up an auto-transfer or SIP on salary day, so saving happens before spending.'),
    ('Use the 48-hour rule', "Wait two days before any non-essential purchase. Most impulse buys don't survive the wait."),
    ('Check your subscriptions', "Cancel any app or OTT plan you didn't use this month — it's money saved every month."),
    ('Small amounts add up', 'Saving just ₹100 a day is ₹36,500 a year. Move a little to savings today.'),
    ('Cook one more meal at home', 'Swapping one delivery order a week for a home-cooked meal saves over ₹1,500 a month.'),
    ('Avoid late fees', 'Pay card bills and EMIs on time — late fees and interest quietly eat your savings.'),
    ('Build an emergency fund', 'Keep 3–6 months of expenses aside so surprises never push you into debt.'),
    ('Compare before you buy', 'A quick price check across apps often saves 10–20% on bigger purchases.'),
    ('Plan a no-spend day', 'Pick one day this week to spend nothing on extras. It resets habits and boosts savings.'),
  ];

  static (String, String) _generalTip(DateTime day, int offset) {
    final i = (day.difference(DateTime(day.year)).inDays + offset) % _general.length;
    return _general[i];
  }

  /// Tips for the rest of today (slots after [SpendingSnapshot.now] + a
  /// small margin) and tomorrow morning.
  static List<MoneyTip> upcoming(SpendingSnapshot s) {
    final now = s.now;
    final today = DateTime(now.year, now.month, now.day);
    final tips = <MoneyTip>[
      for (final slot in TipSlot.values)
        if (slot.on(today).isAfter(now.add(const Duration(minutes: 5)))) _tip(slot, slot.on(today), s),
    ];
    final tomorrow = today.add(const Duration(days: 1));
    tips.add(_tip(TipSlot.morning, TipSlot.morning.on(tomorrow), s, nextDay: true));
    return tips;
  }

  static MoneyTip _tip(TipSlot slot, DateTime at, SpendingSnapshot s, {bool nextDay = false}) {
    String m(double v) => Fmt.money(v, currency: s.currency);
    final limit = s.dailyLimit;
    final spent = nextDay ? 0.0 : s.spentToday;
    final (title, body) = switch (slot) {
      TipSlot.morning => s.overPlanBy > 0
          ? ("Let's make today a no-spend day", "You're ${m(s.overPlanBy)} over this month's plan. Skipping non-essentials today helps you catch up.")
          : limit != null
              ? (
                  "Today's spending limit: ${m(limit)}",
                  'Spend up to ${m(limit)} today to stay on track this month. '
                      '${s.noSpendStreak >= 2 && !nextDay ? "You're on a ${s.noSpendStreak}-day no-spend streak — keep it going!" : 'Every rupee you don\'t spend is a rupee saved.'}',
                )
              : _generalTip(at, 0),
      TipSlot.midday => spent <= 0
          ? ('No spending so far today', 'Keep it going — packing lunch or skipping the delivery app today adds straight to your savings.')
          : limit != null && spent < limit
              ? ('${m(limit - spent)} left for today', "You've spent ${m(spent)} of today's ${m(limit)}. Stay under it and move the rest to savings tonight.")
              : limit != null
                  ? ("Today's limit reached", '${m(spent)} spent today (limit ${m(limit)}). Hold off on extra spends until tomorrow.')
                  : ('${m(spent)} spent so far today', 'Pause before the next purchase — do you need it today?'),
      TipSlot.evening => s.topCategoryName != null && s.topCategoryAmount > 0
          ? (
              'Watch your ${s.topCategoryName} spending',
              '${m(s.topCategoryAmount)} on ${s.topCategoryName} this month — your biggest flexible spend. '
                  '${planTipFor(s.topCategoryId ?? '') ?? 'Look for one spend here you can skip this week.'}',
            )
          : _generalTip(at, 3),
      TipSlot.night => limit != null && spent < limit
          ? (
              spent <= 0 ? 'A no-spend day — well done!' : 'Nice! ${m(limit - spent)} under today\'s limit',
              'Move ${m(limit - spent)} to savings tonight — doing that daily adds up to about ${m((limit - spent) * 30)} a month.',
            )
          : limit != null
              ? ('${m(spent - limit)} over today\'s limit', 'Plan a lighter day tomorrow to balance it out. You can still finish the month on track.')
              : spent <= 0
                  ? ('A no-spend day — well done!', 'Consider saving what you would have spent today.')
                  : ('Today you spent ${m(spent)}', _generalTip(at, 6).$2),
    };
    return MoneyTip(slot, at, title, body);
  }

  /// Daily limit for the rest of the month: what's left of the plan (or the
  /// budget), else 10% below last month's daily average.
  static double? dailyLimit({
    required DateTime now,
    required double spentThisMonth,
    required double lastMonthTotal,
    double? planTarget,
    double? budget,
  }) {
    final daysLeft = DateTime(now.year, now.month + 1, 0).day - now.day + 1;
    final cap = planTarget ?? budget;
    if (cap != null && cap > 0) {
      final left = cap - spentThisMonth;
      return left <= 0 ? null : left / daysLeft;
    }
    if (lastMonthTotal <= 0) return null;
    final lastMonthDays = DateTime(now.year, now.month, 0).day;
    return math.max(0, lastMonthTotal / lastMonthDays * 0.9);
  }
}
