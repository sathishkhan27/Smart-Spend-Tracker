import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/failures.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_range.dart';
import '../../../core/utils/formatters.dart';
import '../../notifications/data/notification_repository.dart';
import '../../notifications/data/notification_service.dart';
import '../../notifications/domain/notification_kind.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../workspace/domain/workspace.dart';
import '../domain/money_tips.dart';
import '../domain/spending_plan.dart';
import 'savings_providers.dart';

/// Checks the current month against its savings plan after a sync and sends
/// one notification per stage per month: plan ready, off pace, plan crossed
/// (see [SavingsAlert]). What was sent is kept on the profile
/// (`savingsAlerts`), so the user's other phones don't repeat it. Also
/// schedules the day's money-tip notifications from the same data.
class SavingsAlerter {
  SavingsAlerter({required this.db, required this.transactions, required this.local, required this.inbox});

  final FirebaseFirestore db;
  final TransactionRepository transactions;
  final NotificationService local;
  final NotificationRepository inbox;

  Future<void> check({
    required String uid,
    required String workspaceId,
    required Map<String, int> alerted,
    required Map<String, bool> prefs,
    double? budget,
    String currency = 'INR',
    DateTime? now,
  }) async {
    try {
      final savingsOn = prefs[NotificationPrefKeys.savingsPlan] ?? true;
      final tipsOn = prefs[NotificationPrefKeys.moneyTips] ?? true;
      if (!tipsOn) await local.cancelMoneyTips();
      if (!savingsOn && !tipsOn) return;
      final n = now ?? AppClock.now();
      final month = DateTime(n.year, n.month);
      final key = Fmt.monthKey(month);
      // This month, last month, and the two months each plan is built from.
      final txs = await transactions.getRange(workspaceId, DateTime(n.year, n.month - 3), DateTime(n.year, n.month + 1), limit: 6000);
      final months = aggregateByMonth(txs, currency: currency);
      final track = trackMonth(month, months, budget: budget, now: n);
      final route = Routes.savingsPlanFor(DateRangePeriod.month(month.year, month.month));

      // Daily money tips for the rest of today and tomorrow morning, rebuilt
      // from the latest numbers on every check.
      if (tipsOn) {
        final snapshot = spendingSnapshot(now: n, transactions: txs, months: months, track: track, budget: budget, currency: currency);
        await local.scheduleMoneyTips([
          for (final t in MoneyTips.upcoming(snapshot)) (at: t.at, title: t.title, body: t.body, route: route),
        ]);
      }

      if (!savingsOn || track == null) return;
      final alert = SavingsAlert.due(
        track,
        alreadySent: alerted[key] ?? 0,
        currency: currency,
        now: n,
        lastMonth: trackMonth(DateTime(n.year, n.month - 1), months, budget: budget, now: n),
      );
      if (alert == null) return;
      // Record first so a sync running at the same time doesn't alert twice.
      await db.collection('users').doc(uid).set({
        'savingsAlerts': {key: alert.stage},
      }, SetOptions(merge: true));
      await local.show(kind: NotificationKind.savings, title: alert.title, body: alert.body, route: route, tag: 'savings', id: 1003);
      await inbox.add(uid, title: alert.title, body: alert.body, type: NotificationKind.savings.type, route: route);
    } catch (e, s) {
      ErrorHandler.log(e, s, 'savings.check');
    }
  }
}
