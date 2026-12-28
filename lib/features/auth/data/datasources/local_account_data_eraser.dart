import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hive/hive.dart';

import '../../../../core/storage/hive_boxes.dart';
import '../../../../core/storage/secure_hive.dart';
import '../../domain/services/account_data_eraser.dart';

/// Empties every Hive box that holds user data and cancels scheduled
/// notifications. Boxes stay open (and encrypted), so the app keeps working
/// for the next account that signs in on this phone.
class HiveLocalAccountDataEraser implements LocalAccountDataEraser {
  HiveLocalAccountDataEraser({
    FlutterLocalNotificationsPlugin? notifications,
    Iterable<String>? boxNames,
    Future<void> Function()? clearHomeWidget,
  }) : _notifications = notifications ?? FlutterLocalNotificationsPlugin(),
       _boxNames = boxNames ?? userDataBoxes,
       _clearHomeWidget = clearHomeWidget;

  final FlutterLocalNotificationsPlugin _notifications;
  final Iterable<String> _boxNames;

  /// Blanks the home-screen widget, which otherwise keeps showing the
  /// deleted user's amounts.
  final Future<void> Function()? _clearHomeWidget;

  /// Every box in [HiveBoxes] except the migration bookkeeping box.
  static const userDataBoxes = [
    HiveBoxes.expenses,
    HiveBoxes.budgets,
    HiveBoxes.recurringExpenses,
    HiveBoxes.aiEmbeddings,
    HiveBoxes.aiDisclaimer,
    HiveBoxes.notifications,
    HiveBoxes.notificationState,
    HiveBoxes.notificationSettings,
    HiveBoxes.settings,
    HiveBoxes.exchangeRates,
    HiveBoxes.customCategories,
    HiveBoxes.savingsGoals,
    HiveBoxes.capturedTransactions,
    HiveBoxes.spendingEvents,
  ];

  @override
  Future<void> eraseAll() async {
    for (final name in _boxNames) {
      if (Hive.isBoxOpen(name)) {
        await SecureHive.clearOpenBox(name);
      } else if (await Hive.boxExists(name)) {
        await Hive.deleteBoxFromDisk(name);
      }
    }
    try {
      await _notifications.cancelAll();
    } catch (_) {
      // No plugin in tests or notifications never set up: nothing scheduled.
    }
    try {
      await _clearHomeWidget?.call();
    } catch (_) {
      // No widget placed or the plugin is unavailable: nothing to blank.
    }
  }
}
