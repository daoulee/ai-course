import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../lib/models/lesson.dart';
import '../../lib/notification_service.dart';
import '../../lib/services/lesson_notification_service.dart';
import '../../lib/services/notification_id_store.dart';

// Note: Since FakeNotificationService and FakeNotificationIdStore are not exported 
// from the service files, they are redefined here to match the requirements 
// and the existing test implementation structure.

class FakeNotificationService extends Fake implements NotificationService {
  final List<Map<String, dynamic>> scheduledNotifications = [];
  Exception? errorToThrow;
  final Set<int> failIds = {};

  @override
  Future<void> scheduleNotification({
    required int id,
    required DateTime scheduledTime,
    required String title,
    required String body,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    scheduledNotifications.add({
      'id': id,
      'scheduledTime': scheduledTime,
      'title': title,
      'body': body,
      'matchDateTimeComponents': matchDateTimeComponents,
    });
    if (errorToThrow != null) throw errorToThrow!;
    if (failIds.contains(id)) throw Exception('Failed $id');
  }

  @override
  Future<void> cancelNotification(int id) async {}

  @override
  Future<bool> isNotificationPermissionGranted() async => true;

  @override
  Future<bool> requestNotificationPermission() async => true;

  @override
  Future<bool> isExactAlarmPermissionGranted() async => true;

  @override
  Future<bool> requestExactAlarmPermission() async => true;

  @override
  Future<void> initialize() async {}
}

class FakeNotificationIdStore extends Fake implements NotificationIdStore {
  final Map<String, int> idMap = {};
  int nextId = 123;

  @override
  Future<int> getOrCreateNotificationId(String lessonId) async {
    if (idMap.containsKey(lessonId)) return idMap[lessonId]!;
    final id = nextId++;
    idMap[lessonId] = id;
    return id;
  }

  @override
  Future<void> removeNotificationIdMapping(String lessonId) async {
    idMap.remove(lessonId);
  }
}

void main() {
  late FakeNotificationService mockNotificationService;
  late FakeNotificationIdStore mockIdStore;
  late LessonNotificationService lessonNotificationService;

  setUp(() {
    mockNotificationService = FakeNotificationService();
    mockIdStore = FakeNotificationIdStore();
    lessonNotificationService = LessonNotificationService(
      notificationService: mockNotificationService,
      idStore: mockIdStore,
    );
  });

  group('LessonReminderMidnight - Test Cases', () {
    test('이틀 뒤 00:05 수업 예약 시 전날 23:55에 알림 예약 확인', () async {
      final now = DateTime.now();
      
      // Target: 2 days later at 00:05
      final targetDate = now.add(const Duration(days: 2));
      final targetTime = DateTime(targetDate.year, targetDate.month, targetDate.day, 0, 5);
      
      // The expected reminder is 10 minutes before: 23:55 of the previous day
      final expectedReminderTime = targetTime.subtract(const Duration(minutes: 10));

      final lesson = Lesson(
        id: 'midnight-test-id',
        name: 'Midnight Lesson',
        dayOfWeek: targetTime.weekday,
        startHour: 0,
        startMinute: 5,
        classroom: 'Late Night Room',
      );

      // Setup fake state
      mockIdStore.idMap['midnight-test-id'] = 999;

      await lessonNotificationService.scheduleLessonNotification(lesson);

      // Verify
      expect(mockNotificationService.scheduledNotifications.length, 1);
      final scheduled = mockNotificationService.scheduledNotifications.first;

      expect(scheduled['id'], 999);
      expect(scheduled['scheduledTime'], expectedReminderTime);
      expect(scheduled['title'], 'Midnight Lesson');
      expect(scheduled['body'], '00:05 시작 · 출석을 확인해 주세요');
      expect(scheduled['matchDateTimeComponents'], DateTimeComponents.dayOfWeekAndTime);
    });
  });
}
