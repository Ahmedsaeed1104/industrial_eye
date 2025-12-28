import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:industrial_eye/features/settings/settings_screen.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;

  NotificationService._internal() {
    _initNotifications();
  }
  static ValueNotifier<bool> hasNewNotification = ValueNotifier(false);
  late FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin;
  bool _isInitialized = false;

  static bool _isPaused = false;
  static bool get isPaused => _isPaused;
  static void pauseNotifications() => _isPaused = true;
  static void resumeNotifications() => _isPaused = false;

  final Map<String, DateTime> _lastNotificationTime = {};

  Duration get _notificationCooldown => Duration(
    seconds: DetectionSettingsService.instance.notificationInterval.value,
  );

  Future<void> _initNotifications() async {
    try {
      _flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

      tz.initializeTimeZones();

      const AndroidInitializationSettings androidInitializationSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const DarwinInitializationSettings iosInitializationSettings =
          DarwinInitializationSettings(
            requestAlertPermission: true,
            requestBadgePermission: true,
            requestSoundPermission: true,
          );

      final InitializationSettings initializationSettings =
          InitializationSettings(
            android: androidInitializationSettings,
            iOS: iosInitializationSettings,
          );

      await _flutterLocalNotificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: _onNotificationTap,
      );

      _isInitialized = true;
      debugPrint('Notification service initialized');
    } catch (e) {
      debugPrint('Failed to initialize notifications: $e');
    }
  }

  void _onNotificationTap(NotificationResponse response) {
    debugPrint('Notification tapped: ${response.payload}');
  }

  Future<void> showAnomalyNotification({
    required String title,
    required String body,
    required String sensorType,
  }) async {
    if (!_isInitialized) {
      debugPrint('Notification service not initialized');
      return;
    }

    if (_isPaused) {
      debugPrint('Notifications paused - skipping notification');
      return;
    }

    final now = DateTime.now();
    final lastTime = _lastNotificationTime[sensorType];

    if (lastTime != null && now.difference(lastTime) < _notificationCooldown) {
      return;
    }

    _lastNotificationTime[sensorType] = now;

    hasNewNotification.value = true;

    Future.delayed(const Duration(seconds: 5), () {
      hasNewNotification.value = false;
    });

    try {
      const AndroidNotificationDetails androidPlatformChannelSpecifics =
          AndroidNotificationDetails(
            'anomaly_detection_channel',
            'Anomaly Detection Alerts',
            channelDescription: 'Alerts for abnormal sensor readings',
            importance: Importance.max,
            priority: Priority.high,
            ticker: 'ticker',
            colorized: true,
            color: Colors.red,
            enableLights: true,
            enableVibration: true,
            playSound: true,
            styleInformation: BigTextStyleInformation(''),
            largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
            autoCancel: true,
            ongoing: false,
            showWhen: true,
          );

      const DarwinNotificationDetails iosPlatformChannelSpecifics =
          DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            sound: 'default',
            badgeNumber: 1,
            threadIdentifier: 'anomaly-detection',
          );

      const NotificationDetails platformChannelSpecifics = NotificationDetails(
        android: androidPlatformChannelSpecifics,
        iOS: iosPlatformChannelSpecifics,
      );

      final notificationId = DateTime.now().millisecondsSinceEpoch % 1000000;

      await _flutterLocalNotificationsPlugin.show(
        notificationId,
        title,
        body,
        platformChannelSpecifics,
        payload: 'anomaly_$sensorType',
      );

      debugPrint('Notification shown: $title (ID: $notificationId)');
    } catch (e) {
      debugPrint('Error showing notification: $e');

      Future.delayed(const Duration(seconds: 3), () {
        hasNewNotification.value = false;
      });
    }
  }

  Future<void> showScheduledNotification({
    required String title,
    required String body,
    required Duration delay,
  }) async {
    if (!_isInitialized) return;

    try {
      const AndroidNotificationDetails androidPlatformChannelSpecifics =
          AndroidNotificationDetails(
            'scheduled_alerts_channel',
            'Scheduled Alerts',
            channelDescription: 'Scheduled maintenance alerts',
            importance: Importance.high,
            priority: Priority.high,
          );

      const DarwinNotificationDetails iosPlatformChannelSpecifics =
          DarwinNotificationDetails();

      const NotificationDetails platformChannelSpecifics = NotificationDetails(
        android: androidPlatformChannelSpecifics,
        iOS: iosPlatformChannelSpecifics,
      );

      await _flutterLocalNotificationsPlugin.zonedSchedule(
        1,
        title,
        body,
        tz.TZDateTime.now(tz.local).add(delay),
        platformChannelSpecifics,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: 'scheduled_alert',
      );
    } catch (e) {
      debugPrint('Error scheduling notification: $e');
    }
  }

  Future<void> cancelAllNotifications() async {
    if (!_isInitialized) return;
    await _flutterLocalNotificationsPlugin.cancelAll();
  }

  Future<void> cancelNotification(int id) async {
    if (!_isInitialized) return;
    await _flutterLocalNotificationsPlugin.cancel(id);
  }

  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    if (!_isInitialized) return [];
    return await _flutterLocalNotificationsPlugin.pendingNotificationRequests();
  }

  Future<void> requestNotificationPermissions() async {
    if (!_isInitialized) {
      await _initNotifications();
    }

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }
}
