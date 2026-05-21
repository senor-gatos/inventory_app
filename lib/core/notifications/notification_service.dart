import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../core/database/app_database.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();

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
    const android = AndroidNotificationDetails(
      'low_stock',
      'Low Stock Alerts',
      channelDescription: 'Alerts when inventory items run low',
      importance: Importance.high,
      priority: Priority.high,
    );
    const ios = DarwinNotificationDetails();
    await _plugin.show(
      product.id,
      'Running Low',
      '${product.name} — only ${product.quantity} ${product.unit} left',
      const NotificationDetails(android: android, iOS: ios),
    );
  }
}
