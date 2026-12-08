import 'package:flutter/material.dart';
import '../models/lesson.dart';
import '../notification_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'notification_id_store.dart';

/// 수업의 일정에 맞춰 로컬 알림을 관리하는 서비스입니다.
class LessonNotificationService {
  final NotificationService _notificationService;
  final NotificationIdStore _idStore;

  LessonNotificationService({
    required NotificationService notificationService,
    required NotificationIdStore idStore,
  })  : _notificationService = notificationService,
        _idStore = idStore;

  /// 특정 수업에 대한 알림을 예약합니다.
  /// 
  /// [성공] 알림이 예약되면 void를 반환합니다.
  /// [실패] 권한 문제나 예약 실패 시 구체적인 Exception을 던집니다.
  Future<void> scheduleLessonNotification(Lesson lesson) async {
    // 1. 알림 ID 가져오기 (이미 있으면 기존 ID 사용, 없으면 생성)
    final int notificationId = await _idStore.getOrCreateNotificationId(lesson.id);

    // 2. 다음 예약 시간 계산 (수업 시작 10분 전)
    final DateTime nextOccurrence = _calculateNextOccurrence(lesson);
    DateTime scheduledTime = DateTime(
      nextOccurrence.year,
      nextOccurrence.month,
      nextOccurrence.day,
      nextOccurrence.hour,
      nextOccurrence.minute,
    ).subtract(const Duration(minutes: 10));

    // 만약 10분 전으로 뺐을 때 현재보다 과거가 된다면, 다음 주 동일 시각으로 조정 (요일 경계 보존)
    if (!scheduledTime.isAfter(DateTime.now())) {
      scheduledTime = scheduledTime.add(const Duration(days: 7));
    }

    // 3. 알림 예약 실행 (주간 반복 적용)
    await _notificationService.scheduleNotification(
      id: notificationId,
      scheduledTime: scheduledTime,
      title: '출석 확인 알림',
      body: '${lesson.name} ${lesson.startHour.toString().padLeft(2, '0')}:${lesson.startMinute.toString().padLeft(2, '0')} - 출석을 확인해 주세요',
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  /// 모든 수업에 대해 알림을 재설정합니다. (앱 재시작 시 사용)
  Future<void> rescheduleAllNotifications(List<Lesson> lessons) async {
    for (final lesson in lessons) {
      try {
        await scheduleLessonNotification(lesson);
      } catch (e) {
        // 개별 수업 예약 실패가 전체 프로세스를 중단시키지 않도록 로그만 남깁니다.
        debugPrint('Failed to reschedule notification for lesson ${lesson.id}: $e');
      }
    }
  }


  Future<List<String>> refreshReminders(List<Lesson> lessons) async {
    final failedIds = <String>[];
    for (final lesson in lessons) {
      try {
        await scheduleLessonNotification(lesson);
      } catch (error) {
        failedIds.add(lesson.id);
      }
    }
    return failedIds;
  }


  /// 수업의 알림을 취소합니다.
  /// 취소에 성공했을 때만 매핑을 삭제하며, 실패 시 매핑은 유지합니다.
  Future<void> cancelLessonNotification(String lessonId) async {
    final id = await _idStore.getNotificationId(lessonId);
    if (id == null) return;

    try {
      await _notificationService.cancelNotification(id);
      await _idStore.removeNotificationIdMapping(lessonId);
    } catch (e) {
      debugPrint('Failed to cancel notification for lesson $lessonId: $e');
      rethrow;
    }
  }
DateTime _calculateNextOccurrence(Lesson lesson) {

    final now = DateTime.now();
    
    // 1. 일단 오늘 날짜의 해당 시각으로 설정
    DateTime scheduledDate = DateTime(
      now.year,
      now.month,
      now.day,
      lesson.startHour,
      lesson.startMinute,
    );

    // 2. 요일 차이 계산 (DateTime.monday = 1, ..., DateTime.sunday = 7)
    // Lesson.dayOfWeek (1:월 ... 7:일) 와 동일하다고 가정
    int daysUntil = lesson.dayOfWeek - now.weekday;
    
    // 만약 계산된 요일이 오늘보다 이전이거나, 오늘인데 시간이 이미 지났다면 다음 주로 넘김
    if (daysUntil < 0 || (daysUntil == 0 && scheduledDate.isBefore(now))) {
      daysUntil += 7;
    }
    
    scheduledDate = scheduledDate.add(Duration(days: daysUntil));

    // 3. 최종 검증 (매우 드문 edge case: 날짜 계산 후 시간이 과거가 된 경우)
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 7));
    }

    return scheduledDate;
  }
}
