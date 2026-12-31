import 'dart:async';

import 'package:context_app/features/visit/domain/services/photo_reminder.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class NotificationPhotoReminder implements PhotoReminder {
  static const int _id = 1;
  static const String _channelId = 'photo_review';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final StreamController<void> _opened = StreamController.broadcast();
  Future<void>? _initialized;

  @override
  Stream<void> get onOpened async* {
    await _initialize();
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) yield null;
    yield* _opened.stream;
  }

  Future<void> _initialize() => _initialized ??= _plugin.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
      // 權限等使用者自己打開提醒時才問。
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
    onDidReceiveNotificationResponse: (_) => _opened.add(null),
  );

  @override
  Future<bool> requestPermission() async {
    await _initialize();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<void> schedule(
    DateTime at, {
    required String title,
    required String body,
  }) async {
    await _initialize();
    await _plugin.zonedSchedule(
      _id,
      title,
      body,
      // 只排一次、時間點已經算好，用 UTC 表示同一刻就好，不必載時區資料。
      tz.TZDateTime.from(at, tz.UTC),
      NotificationDetails(
        android: AndroidNotificationDetails(_channelId, title),
        iOS: const DarwinNotificationDetails(),
      ),
      // 晚幾分鐘沒關係，不為了準點去要「精確鬧鐘」的權限。
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> cancel() async {
    await _initialize();
    await _plugin.cancel(_id);
  }
}
