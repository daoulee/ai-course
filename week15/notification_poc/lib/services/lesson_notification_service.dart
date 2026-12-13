import 'package:flutter/material.dart';
import '../models/lesson.dart';
import '../notification_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'notification_id_store.dart';
import '../utils/notification_time_calculator.dart';
import 'class_notification_settings_manager.dart';

/// 수업의 일정에 맞춰 로컬 알림을 관리하는 서비스입니다.
class LessonNotificationService {
  final NotificationService _notificationService;
  final NotificationIdStore _idStore;
  final ClassNotificationSettingsManager? _settingsManager;
  final String? _accountUid;

  LessonNotificationService({
    required NotificationService notificationService,
    required NotificationIdStore idStore,
    ClassNotificationSettingsManager? settingsManager,
    String? accountUid,
  })  : _notificationService = notificationService,
        _idStore = idStore,
        _settingsManager = settingsManager,
        _accountUid = accountUid;

  /// 특정 수업에 대한 알림을 예약합니다.
  Future<void> scheduleLessonNotification(Lesson lesson) async {
    // 1. 사용자 설정 로드
    final settings = _getSettings();

    // 2. 수업 시작 시각 구성 (다음 발생 시각 기준)
    final DateTime lessonStartTime = _getLessonStartTime(lesson);

    // 3. NotificationTimeCalculator를 이용해 예약할 시각 목록 계산
    final List<Map<String, dynamic>> notificationTasks = NotificationTimeCalculator.calculateWeeklyNotificationTimesWithSlots(
      lessonStartTime: lessonStartTime,
      timeBeforeMinutes: settings.timeBeforeMinutes,
      isRepeatEnabled: settings.isRepeatEnabled,
      repeatCount: settings.repeatCount,
    );

    // 4. 알림 예약 실행
    for (final taskInfo in notificationTasks) {
      final DateTime scheduledTime = taskInfo['time'];
      final int slot = taskInfo['slot'];
      
      // 수업 시작 시각과 같거나 그 이후인 추가 알림은 예약하지 마.

      final int notificationId = (slot == 0)
          ? await _idStore.getOrCreateNotificationId(lesson.id)
          : await _idStore.getOrCreateAdditionalNotificationId(lesson.id, slot);

      await _notificationService.scheduleNotification(
        id: notificationId,
        scheduledTime: scheduledTime,
        title: lesson.name,
        body: '${lesson.startHour.toString().padLeft(2, '0')}:${lesson.startMinute.toString().padLeft(2, '0')} 시작 · 출석을 확인해 주세요',
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }

  /// 모든 수업에 대해 알림을 재설정합니다. (앱 재시작 시 사용)
  Future<void> rescheduleAllNotifications(List<Lesson> lessons) async {
    final failedLessons = await refreshReminders(lessons);
    if (failedLessons.isNotEmpty) {
      debugPrint('Failed to reschedule notifications for lessons: $failedLessons');
    }
  }

  /// 기존 방식과의 호환성을 위해 유지 (내부적으로 scheduleLessonNotification 활용 권장)
  /// 호출자에게 예약 실패 시 exception을 전달합니다.
  Future<List<String>> refreshReminders(List<Lesson> lessons) async {
    final failedIds = <String>[];
    for (final lesson in lessons) {
      try {
        // 1. 기존 ID 정보 로드
        final int? mainId = await _idStore.getNotificationId(lesson.id);
        final List<int?> slotIds = await Future.wait(
          List.generate(3, (i) => _idStore.getAdditionalNotificationId(lesson.id, i + 1)),
        );

         // 2. 새로운 알림 시간 계산
        final settings = _getSettings();
        final lessonStartTime = _getLessonStartTime(lesson);
        final notificationTasks = NotificationTimeCalculator.calculateWeeklyNotificationTimesWithSlots(
          lessonStartTime: lessonStartTime,
          timeBeforeMinutes: settings.timeBeforeMinutes,
          isRepeatEnabled: settings.isRepeatEnabled,
          repeatCount: settings.repeatCount,
        );

        // 3. 새로운 작업 리스트 생성 (기존 ID 재사용)
        final List<_NotificationTask> tasks = [];
        for (final taskInfo in notificationTasks) {
          final scheduledTime = taskInfo['time'];
          final int slot = taskInfo['slot'];

          // 수업 시작 시각과 같거나 그 이후인 추가 알림은 예약하지 마.

          int? targetId;
          if (slot == 0) {
            targetId = mainId ?? await _idStore.getOrCreateNotificationId(lesson.id);
          } else if (slot >= 1 && slot <= 3) {
            targetId = slotIds[slot - 1] ?? await _idStore.getOrCreateAdditionalNotificationId(lesson.id, slot);
          }

          if (targetId != null) {
            tasks.add(_NotificationTask(id: targetId, time: scheduledTime, index: slot));
          }
        }

        // 4. 불필요해진 슬롯 취소
        final Set<int> activeTaskIds = tasks.map((e) => e.id).toSet();
        if (mainId != null && !activeTaskIds.contains(mainId)) {
          await _notificationService.cancelNotification(mainId);
        }
        for (int i = 0; i < slotIds.length; i++) {
          final slotId = slotIds[i];
          if (slotId != null && !activeTaskIds.contains(slotId)) {
            await _notificationService.cancelNotification(slotId);
          }
        }

        // 5. 새로운 시간으로 알림 재등록
        for (final task in tasks) {
          await _notificationService.scheduleNotification(
            id: task.id,
            scheduledTime: task.time,
            title: lesson.name,
            body: '${lesson.startHour.toString().padLeft(2, '0')}:${lesson.startMinute.toString().padLeft(2, '0')} 시작 · 출석을 확인해 주세요',
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          );
        }
      } catch (error) {
        debugPrint('Failed to refresh reminders for lesson ${lesson.id}: $error');
        failedIds.add(lesson.id);
      }
    }
    return failedIds;
  }

  /// 수업의 알림을 취소합니다.
  Future<void> cancelLessonNotification(String lessonId) async {
    final int? mainId = await _idStore.getNotificationId(lessonId);
    
    final List<int> idsToCancel = [];
    if (mainId != null) {
      idsToCancel.add(mainId);
    }

    for (int slot = 1; slot <= 3; slot++) {
      final int? slotId = await _idStore.getAdditionalNotificationId(lessonId, slot);
      if (slotId != null) {
        idsToCancel.add(slotId);
      }
    }

    if (idsToCancel.isEmpty) return;

    try {
      for (final id in idsToCancel) {
        await _notificationService.cancelNotification(id);
      }
      await _idStore.removeNotificationIdMapping(lessonId);
    } catch (e) {
      debugPrint('Failed to cancel notification for lesson $lessonId: $e');
      rethrow;
    }
  }

  DateTime _calculateNextOccurrence(Lesson lesson) {
    final now = DateTime.now();
    DateTime scheduledDate = DateTime(
      now.year,
      now.month,
      now.day,
      lesson.startHour,
      lesson.startMinute,
    );

    int daysUntil = lesson.dayOfWeek - now.weekday;
    if (daysUntil < 0 || (daysUntil == 0 && scheduledDate.isBefore(now))) {
      daysUntil += 7;
    }
    
    scheduledDate = scheduledDate.add(Duration(days: daysUntil));

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 7));
    }

    return scheduledDate;
  }

  NotificationSettings _getSettings() {
    return (_accountUid != null && _settingsManager != null)
        ? _settingsManager!.getSettings(_accountUid!)
        : NotificationSettings(timeBeforeMinutes: 10, isRepeatEnabled: false, repeatCount: 0);
  }

  DateTime _getLessonStartTime(Lesson lesson) {
    final nextOccurrence = _calculateNextOccurrence(lesson);
    return DateTime(
      nextOccurrence.year,
      nextOccurrence.month,
      nextOccurrence.day,
      lesson.startHour,
      lesson.startMinute,
    );
  }

  List<DateTime> _getNotificationTimes(DateTime lessonStartTime, NotificationSettings settings) {
    return NotificationTimeCalculator.calculateNotificationTimes(
      lessonStartTime: lessonStartTime,
      timeBeforeMinutes: settings.timeBeforeMinutes,
      isRepeatEnabled: settings.isRepeatEnabled,
      repeatCount: settings.repeatCount,
    );
  }
}

class _NotificationTask {
  final int id;
  final DateTime time;
  final int index;

  _NotificationTask({required this.id, required this.time, required this.index});
}

