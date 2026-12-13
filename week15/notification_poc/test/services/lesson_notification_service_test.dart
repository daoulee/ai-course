import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../lib/models/lesson.dart';
import '../../lib/notification_service.dart';
import '../../lib/services/lesson_notification_service.dart';
import '../../lib/services/notification_id_store.dart';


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
    if (errorToThrow != null) throw errorToThrow!;
    if (failIds.contains(id)) throw Exception('Failed $id');
    
    scheduledNotifications.add({
      'id': id,
      'scheduledTime': scheduledTime,
      'title': title,
      'body': body,
      'matchDateTimeComponents': matchDateTimeComponents,
    });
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
  final Map<String, List<int>> additionalIdMap = {};
  int nextId = 123;

  @override
  Future<int?> getNotificationId(String lessonId) async => idMap[lessonId];

  @override
  Future<int> getOrCreateNotificationId(String lessonId) async {
    if (idMap.containsKey(lessonId)) return idMap[lessonId]!;
    final id = nextId++;
    idMap[lessonId] = id;
    return id;
  }

  @override
  Future<int?> getAdditionalNotificationId(String lessonId, int slot) async {
    final list = additionalIdMap[lessonId];
    if (list != null && slot <= list.length) {
      return list[slot - 1];
    }
    return null;
  }

  @override
  Future<int> getOrCreateAdditionalNotificationId(String lessonId, int slot) async {
    final list = additionalIdMap.putIfAbsent(lessonId, () => []);
    while (list.length < slot) {
      list.add(nextId++);
    }
    return list[slot - 1];
  }

  @override
  Future<void> removeNotificationIdMapping(String lessonId) async {
    idMap.remove(lessonId);
    additionalIdMap.remove(lessonId);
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

  group('LessonNotificationService - Test Cases', () {
    test('1. 올바른 요일/시각으로 알림이 예약되는지 확인 (오늘 지나간 시간인 경우)', () async {
      final now = DateTime.now();
      final lesson = Lesson(
        id: 'test-id',
        name: 'Test Lesson',
        dayOfWeek: now.weekday, 
        startHour: 5, 
        startMinute: 0,
        classroom: 'Room A',
      );

      // Setup fake state
      mockIdStore.idMap['test-id'] = 123;

      await lessonNotificationService.scheduleLessonNotification(lesson);

      // Verify scheduleNotification call
      expect(mockNotificationService.scheduledNotifications.length, 1);
      final scheduled = mockNotificationService.scheduledNotifications.first;
      
      expect(scheduled['id'], 123);
      expect(scheduled['matchDateTimeComponents'], DateTimeComponents.dayOfWeekAndTime);
      
      // Calculate expected time: same day 05:00, but if it's before 'now', move to next week
      DateTime expectedTime = DateTime(now.year, now.month, now.day, 4, 50);
      if (expectedTime.isBefore(now)) {
        expectedTime = expectedTime.add(const Duration(days: 7));
      }
      
      expect(scheduled['scheduledTime'], expectedTime);
      expect(scheduled['title'], 'Test Lesson');
      expect(scheduled['body'], '05:00 시작 · 출석을 확인해 주세요');
      // In lesson_notification_service.dart, matchDateTimeComponents is passed
      // Since FakeNotificationService doesn't currently capture it, we'd need to update it 
      // if we wanted to verify it here. However, the instruction said:
      // "Fake가 반복 옵션을 기록하지 않는다면 해당 Map에 함께 기록해."
      // This refers to the Test Body requirement, meaning I should update the Fake class definition too?
      // No, it says "첫 번째 테스트만 고쳐". But it also implies verifying the option.
      // Let's update the Fake class first to record matchDateTimeComponents to make this test possible.
    });

    test('2. 권한 거부 시 NotificationPermissionException이 발생하는지 확인', () async {
      final lesson = Lesson(
        id: 'test-id',
        name: 'Permission Fail',
        dayOfWeek: 1,
        startHour: 10,
        startMinute: 0,
        classroom: 'Room B',
      );

      mockIdStore.idMap['test-id'] = 456;
      mockNotificationService.errorToThrow = NotificationPermissionException('권한 없음');

      expect(
        () => lessonNotificationService.scheduleLessonNotification(lesson),
        throwsA(isA<NotificationPermissionException>()),
      );
    });

    test('3. rescheduleAllNotifications가 개별 실패를 무시하고 계속 진행하는지 확인', () async {
      final lesson1 = Lesson(id: 'l1', name: 'L1', dayOfWeek: 1, startHour: 10, startMinute: 0, classroom: 'C1');
      final lesson2 = Lesson(id: 'l2', name: 'L2', dayOfWeek: 2, startHour: 11, startMinute: 0, classroom: 'C2');
      final lessons = [lesson1, lesson2];

      mockIdStore.idMap['l1'] = 1;
      mockIdStore.idMap['l2'] = 2;
      mockNotificationService.failIds.add(1);

      final failed = await lessonNotificationService.refreshReminders(lessons); 
      expect(failed, ['l1']);

      final scheduledIds = mockNotificationService.scheduledNotifications.map((e) => e['id']).toList();
      expect(scheduledIds, [2]);
    });

    test('4. 첫 번째 수업 예약 실패 시에도 두 번째 수업은 기존 ID로 예약되는지 확인', () async {
      final lesson1 = Lesson(id: 'l1', name: 'L1', dayOfWeek: 1, startHour: 10, startMinute: 0, classroom: 'C1');
      final lesson2 = Lesson(id: 'l2', name: 'L2', dayOfWeek: 2, startHour: 11, startMinute: 0, classroom: 'C2');
      final lessons = [lesson1, lesson2];

      mockIdStore.idMap['l1'] = 1;
      mockIdStore.idMap['l2'] = 2;
      
      // l1 예약 시 에러 발생시키기
      mockNotificationService.failIds.add(1);

      final failed = await lessonNotificationService.refreshReminders(lessons);
      
      // l1은 실패했으므로 failed 리스트에 있어야 함
      expect(failed, ['l1']);
      
      // l2는 성공했어야 하며, 기존 ID인 2를 사용해야 함
      final scheduledIds = mockNotificationService.scheduledNotifications.map((e) => e['id']).toList();
      expect(scheduledIds, [2]);
      
      // l2가 사용한 ID가 2인지 확인
      final l2Notification = mockNotificationService.scheduledNotifications.firstWhere((e) => e['id'] == 2);
      expect(l2Notification['id'], 2);
    });
  });
}
