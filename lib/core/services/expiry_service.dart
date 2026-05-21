import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import '../notifications/notification_service.dart';

const _kAlertDaysKey = 'expiry_alert_days';
const _kAlertDaysDefault = 14;

// ── Alert-days setting ────────────────────────────────────────────────────────

class ExpiryAlertDaysNotifier extends StateNotifier<int> {
  ExpiryAlertDaysNotifier() : super(_kAlertDaysDefault) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getInt(_kAlertDaysKey) ?? _kAlertDaysDefault;
  }

  Future<void> set(int days) async {
    state = days;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kAlertDaysKey, days);
  }
}

final expiryAlertDaysProvider =
    StateNotifierProvider<ExpiryAlertDaysNotifier, int>(
  (ref) => ExpiryAlertDaysNotifier(),
);

// ── Expiry check (run on app launch) ─────────────────────────────────────────

class ExpiryService {
  /// Reads all products with an expiration date and fires a notification
  /// for each one expiring within [alertDays] days.
  static Future<void> checkAndNotify(
      AppDatabase db, int alertDays) async {
    final all = await db.productsDao.getAll();
    final now = DateTime.now();
    final cutoff = now.add(Duration(days: alertDays));

    for (final product in all) {
      final exp = product.expirationDate;
      if (exp == null) continue;
      if (exp.isAfter(cutoff)) continue; // not close enough yet
      await NotificationService.showExpiryAlert(product, exp, now);
    }
  }

  /// Returns how many days until [expiry] from today (negative = already expired).
  static int daysUntil(DateTime expiry) {
    final today = DateTime(
        DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final exp = DateTime(expiry.year, expiry.month, expiry.day);
    return exp.difference(today).inDays;
  }
}
