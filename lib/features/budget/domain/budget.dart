import '../../../core/utils/formatters.dart';

/// Colour band of the budget indicator: green under 50%, blue from 50%,
/// amber from 70%, deep orange from 90%, red once the budget is crossed.
enum BudgetLevel { onTrack, caution, warning, critical, over }

/// How a month's spending compares with the monthly budget.
class BudgetStatus {
  const BudgetStatus({required this.budget, required this.spent});

  /// Percent stages that each raise one alert per month (and show on the
  /// card). 100 = budget crossed.
  static const thresholds = [30, 50, 70, 80, 90, 100];
  static const overThreshold = 100;

  final double budget;
  final double spent;

  double get fraction => budget <= 0 ? 0 : spent / budget;

  /// Whole percent used; the tiny epsilon keeps 115.0 from showing as 114
  /// after floating-point division.
  int get percent => budget <= 0 ? 0 : (spent * 100 / budget + 1e-9).floor();
  double get remaining => budget - spent;
  double get overBy => spent - budget;

  /// Highest stage reached (30, 50, 70, 80, 90 or 100), or 0 below 30%.
  int get stage => budget <= 0 ? 0 : thresholds.lastWhere((t) => percent >= t, orElse: () => 0);

  BudgetLevel get level => switch (percent) {
        _ when budget <= 0 => BudgetLevel.onTrack,
        >= 100 => BudgetLevel.over,
        >= 90 => BudgetLevel.critical,
        >= 70 => BudgetLevel.warning,
        >= 50 => BudgetLevel.caution,
        _ => BudgetLevel.onTrack,
      };

  /// The stage to alert for now, or null when no new stage has been reached
  /// this month. [alreadyAlerted] is the highest stage already sent (0 =
  /// none). When several stages are passed at once (e.g. 20% → 75%), only the
  /// highest one is sent.
  int? alertDue(int alreadyAlerted) {
    final s = stage;
    return s == 0 || s <= alreadyAlerted ? null : s;
  }

  /// Days left in the month of [monthStart], counting today; 0 when [now] is
  /// not in that month.
  static int daysLeft(DateTime monthStart, DateTime now) {
    if (now.year != monthStart.year || now.month != monthStart.month) return 0;
    final lastDay = DateTime(monthStart.year, monthStart.month + 1, 0).day;
    return lastDay - now.day + 1;
  }

  /// Spending allowed per remaining day to stay within budget.
  double? perDay(int daysLeft) => daysLeft <= 0 || remaining <= 0 ? null : remaining / daysLeft;

  String _days(int n) => '$n day${n == 1 ? '' : 's'}';

  /// One-line advice for the card and the end of each alert, based on the
  /// stage. [daysLeft] > 0 only for the current month.
  String advice({required String currency, required int daysLeft}) {
    String m(double v) => Fmt.money(v, currency: currency);
    final daily = perDay(daysLeft);
    final keepUnder = daily == null ? '' : ' Keep spending under ${m(daily)}/day for the remaining ${_days(daysLeft)}.';
    return switch (stage) {
      >= 100 => 'Pause non-essential spending and check your top categories for this month.',
      >= 90 => 'Almost at your limit — spend only on essentials until the month ends.$keepUnder',
      >= 80 => "Slow down: avoid impulse buys and pause subscriptions you don't use.$keepUnder",
      >= 70 => 'Cut back on dining out and shopping, and postpone big purchases.$keepUnder',
      >= 50 => 'Half your budget is gone — review non-essential spends.$keepUnder',
      >= 30 => 'On track so far — keep an eye on everyday spends.$keepUnder',
      _ => 'Well within budget.$keepUnder',
    };
  }

  /// Notification for the current stage, with advice on reducing spending.
  ({String title, String body}) message({required String currency, required String monthLabel, int daysLeft = 0}) {
    String m(double v) => Fmt.money(v, currency: currency);
    final tip = advice(currency: currency, daysLeft: daysLeft);
    final left = daysLeft > 0 ? ' with ${_days(daysLeft)} to go' : '';
    return switch (stage) {
      >= 100 => (
          title: 'Monthly budget crossed',
          body: 'You have spent ${m(spent)} of your ${m(budget)} budget for $monthLabel — ${m(overBy)} over. $tip',
        ),
      >= 90 => (
          title: '90% of your budget used — almost at the limit',
          body: 'Only ${m(remaining)} left of ${m(budget)} for $monthLabel$left. $tip',
        ),
      >= 80 => (
          title: '80% of your budget used — slow down',
          body: '${m(remaining)} left of ${m(budget)} for $monthLabel$left. $tip',
        ),
      >= 70 => (
          title: '70% of your monthly budget used',
          body: 'You have spent ${m(spent)} of ${m(budget)} for $monthLabel$left. $tip',
        ),
      >= 50 => (
          title: 'Half your monthly budget is used',
          body: 'You have spent ${m(spent)} of ${m(budget)} for $monthLabel$left. $tip',
        ),
      _ => (
          title: '$percent% of your monthly budget used',
          body: 'You have spent ${m(spent)} of ${m(budget)} for $monthLabel$left. $tip',
        ),
    };
  }
}
