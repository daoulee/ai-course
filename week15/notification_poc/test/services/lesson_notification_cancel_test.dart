import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:notification_poc/notification_service.dart';
import 'package:notification_poc/services/notification_id_store.dart';
import 'package:notification_poc/services/lesson_notification_service.dart';

class FakeNotifications implements NotificationService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  int? cancelled;
  bool fail = false;
  @override
  Future<void> cancelNotification(int id) async {
    if (fail) throw Exception('cancel failed');
    cancelled = id;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late NotificationIdStore ids;
  late FakeNotifications notifications;
  late LessonNotificationService service;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    ids = NotificationIdStore(await SharedPreferences.getInstance(), accountUid: 'test');
    notifications = FakeNotifications();
    service = LessonNotificationService(notificationService: notifications, idStore: ids);
  });
  test('없는 ID는 취소하지 않는다', () async {
    await service.cancelLessonNotification('missing');
    expect(notifications.cancelled, isNull);
    expect(await ids.getNotificationId('missing'), isNull);
  });
  test('취소 성공 후 매핑 삭제', () async {
    final id = await ids.getOrCreateNotificationId('lesson');
    await service.cancelLessonNotification('lesson');
    expect(notifications.cancelled, id);
    expect(await ids.getNotificationId('lesson'), isNull);
  });
  test('취소 실패 시 매핑 유지', () async {
    final id = await ids.getOrCreateNotificationId('lesson');
    notifications.fail = true;
    await expectLater(service.cancelLessonNotification('lesson'), throwsException);
    expect(await ids.getNotificationId('lesson'), id);
  });
}
