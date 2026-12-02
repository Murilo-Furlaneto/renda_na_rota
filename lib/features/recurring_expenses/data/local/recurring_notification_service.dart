import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:renda_na_rota/features/recurring_expenses/domain/recurring_expense.dart';

class RecurringNotificationService {
  RecurringNotificationService._();

  static final instance = RecurringNotificationService._();
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } on Object {
      tz.setLocalLocation(tz.getLocation('UTC'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    await initialize();
    if (Platform.isAndroid) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          true;
    }
    if (Platform.isIOS) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, badge: true, sound: true) ??
          true;
    }
    return true;
  }

  Future<bool> notificationsEnabled() async {
    await initialize();
    if (Platform.isAndroid) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.areNotificationsEnabled() ??
          false;
    }
    if (Platform.isIOS) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.checkPermissions()
              .then((status) => status?.isEnabled ?? false) ??
          false;
    }
    return true;
  }

  Future<void> openNotificationSettings() async {
    await initialize();
    if (Platform.isAndroid) {
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.openAppNotificationSettings();
    } else if (Platform.isIOS) {
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.openAppNotificationSettings();
    }
  }

  Future<void> schedule(RecurringExpense expense) async {
    await initialize();
    if (!expense.notify || expense.status != RecurringExpenseStatus.active) {
      await cancel(expense.id);
      return;
    }
    final id = _notificationId(expense.id);
    await _plugin.cancel(id: id);
    final permitted = await requestPermission();
    if (!permitted) return;
    final scheduleTime = expense.dueAt.isAfter(DateTime.now())
        ? expense.dueAt
        : DateTime.now().add(const Duration(minutes: 1));
    await _plugin.zonedSchedule(
      id: id,
      title: 'Conta vencendo: ${expense.description}',
      body: 'Toque para conferir sua despesa recorrente.',
      scheduledDate: tz.TZDateTime.from(scheduleTime, tz.local),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'recurring_expenses',
          'Despesas recorrentes',
          channelDescription: 'Lembretes de contas cadastradas no app.',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: expense.id,
    );
  }

  Future<void> cancel(String id) async {
    await initialize();
    await _plugin.cancel(id: _notificationId(id));
  }

  int _notificationId(String value) =>
      value.runes.fold(0, (hash, rune) => (hash * 31 + rune) & 0x7fffffff);
}
