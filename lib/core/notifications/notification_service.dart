import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../core/database/app_database.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static const _androidLowStock = AndroidNotificationDetails(
    'low_stock',
    'Low Stock Alerts',
    channelDescription: 'Alerts when inventory items run low',
    importance: Importance.high,
    priority: Priority.high,
  );

  static const _androidExpiry = AndroidNotificationDetails(
    'expiry',
    'Expiry Alerts',
    channelDescription: 'Alerts when items are approaching their expiration date',
    importance: Importance.high,
    priority: Priority.high,
  );

  static const _ios = DarwinNotificationDetails();

  static Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );
  }

  static Future<void> showLowStockAlert(Product product) async {
    await _plugin.show(
      product.id,
      'Running Low',
      '${product.name} — only ${product.quantity} ${product.unit} left',
      const NotificationDetails(android: _androidLowStock, iOS: _ios),
    );
  }

  /// Notification ID is offset by 10 000 to avoid colliding with low-stock IDs.
  static Future<void> showExpiryAlert(
      Product product, DateTime expiry, DateTime now) async {
    final days = expiry.difference(DateTime(now.year, now.month, now.day)).inDays;
    final body = days < 0
        ? '${product.name} expired ${-days} day(s) ago'
        : days == 0
            ? '${product.name} expires today!'
            : '${product.name} expires in $days day(s)';

    await _plugin.show(
      product.id + 10000,
      'Expiry Alert',
      body,
      const NotificationDetails(android: _androidExpiry, iOS: _ios),
    );
  }
}
