import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';


/// 알림 권한 관련 예외 클래스
class NotificationPermissionException implements Exception {
  final String message;
  NotificationPermissionException(this.message);
  @override
  String toString() => 'NotificationPermissionException: $message';
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  /// 앱 초기화: timezone 데이터 초기화 및 플랫폼별 설정
  Future<void> initialize() async {
    tz.initializeTimeZones();
    final timeZoneName = (await FlutterTimezone.getLocalTimezone()).identifier;
    tz.setLocalLocation(tz.getLocation(timeZoneName));

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const InitializationSettings initializationSettings =
        InitializationSettings(android: androidSettings, iOS: iosSettings);

    await _notificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (details) {
        // 알림 클릭 시 동작
      },
    );
  }

  /// [상태 확인] 알림 권한 상태 확인 (Android 13+ / iOS)
  Future<bool> isNotificationPermissionGranted() async {
    if (Platform.isAndroid) {
      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      return await androidImplementation?.areNotificationsEnabled() ?? false;
    } else if (Platform.isIOS) {
      final iosImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();
      // 22.3.3 실제 API: checkPermissions() 사용 및 isEnabled 확인
      final options = await iosImplementation?.checkPermissions();
      return options?.isEnabled ?? false;
    }
    return false;
  }

  /// [요청] 알림 권한 요청 (Android 13+ / iOS)
  Future<bool> requestNotificationPermission() async {
    if (Platform.isAndroid) {
      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      return await androidImplementation?.requestNotificationsPermission() ?? false;
    } else if (Platform.isIOS) {
      final iosImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();
      return await iosImplementation?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      ) ?? false;
    }
    return false;
  }

  /// [상태 확인] 정확한 알람 권한 상태 확인 (Android 전용)
  Future<bool> isExactAlarmPermissionGranted() async {
    if (Platform.isAndroid) {
      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidImplementation == null) return false;
      
      final bool? canSchedule = await androidImplementation.canScheduleExactNotifications();
      return canSchedule ?? false;
    }
    // iOS는 해당 개념이 없으므로 false 반환 (UI에서 처리)
    return false;
  }

  /// [요청] 정확한 알람 권한 요청 (Android 전용)
  Future<bool> requestExactAlarmPermission() async {
    if (Platform.isAndroid) {
      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      return await androidImplementation?.requestExactAlarmsPermission() ?? false;
    }
    return false;
  }

  /// 알림 예약 기능
  Future<void> scheduleNotification({
    required int id,
    required DateTime scheduledTime,
    required String title,
    required String body,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    // 1. 예약 직전 권한 검증 및 요청
    bool isNotiGranted = await isNotificationPermissionGranted();
    if (!isNotiGranted) {
      isNotiGranted = await requestNotificationPermission();
    }
    
    bool isExactGranted = true;
    if (Platform.isAndroid) {
      isExactGranted = await isExactAlarmPermissionGranted();
    }

    if (!isNotiGranted) {
      throw NotificationPermissionException("알림 권한이 허용되지 않았습니다.");
    }
    if (!isExactGranted) {
      throw NotificationPermissionException("정확한 알람 권한이 허용되지 않았습니다.");
    }

    // 2. 플랫폼별 알림 상세 설정
    NotificationDetails platformDetails;
    if (Platform.isAndroid) {
      platformDetails = const NotificationDetails(
        android: AndroidNotificationDetails(
          'poc_channel_id',
          'PoC Notifications',
          channelDescription: 'Channel for PoC testing',
          importance: Importance.max,
          priority: Priority.high,
        ),
      );
    } else if (Platform.isIOS) {
      platformDetails = const NotificationDetails(
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );
    } else {
      throw Exception("Unsupported platform");
    }

    // 3. 예약 실행 (중복 호출 제거 및 반복 설정 적용 가능하도록 수정)
    await _notificationsPlugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(scheduledTime, tz.local),
      notificationDetails: platformDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: matchDateTimeComponents,
    );
  }
  /// 예약된 알림 취소 기능
  Future<void> cancelNotification(int id) async {
    await _notificationsPlugin.cancel(id: id);
  }

}
