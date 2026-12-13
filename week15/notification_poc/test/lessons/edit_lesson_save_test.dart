import 'package:notification_poc/services/firestore_lesson_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notification_poc/models/lesson.dart';
import 'package:notification_poc/screens/edit_lesson_screen.dart';
import 'package:notification_poc/services/storage_service.dart';
import 'package:notification_poc/services/lesson_notification_service.dart';
import 'package:notification_poc/notification_service.dart';
import 'package:notification_poc/services/notification_id_store.dart';

import 'package:shared_preferences/shared_preferences.dart';

/// Mockito 대신 사용하는 FakeStorageService
class FakeNotificationService extends Fake implements NotificationService {}
class FakeNotificationIdStore extends Fake implements NotificationIdStore {}
class FakeLessonNotificationService extends Fake implements LessonNotificationService {
  @override
  Future<void> scheduleLessonNotification(Lesson lesson) async {}
}


class FakeStorageService extends StorageService {
  List<Lesson> lessons = [];
  final SharedPreferences prefs;

  FakeStorageService(this.prefs) : super(prefs);

  @override
  Future<List<Lesson>> getLessons() async => lessons;

  @override
  Future<void> saveLessons(List<Lesson> lessons) async {
    this.lessons = lessons;
  }

  @override
  Future<void> deleteLessonById(String id) async {
    lessons.removeWhere((l) => l.id == id);
  }
}

void main() {
  group('EditLessonScreen Save Flow Tests', () {
    late FakeStorageService fakeStorage;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      fakeStorage = FakeStorageService(prefs);
    });

    testWidgets('유효한 종료 시각을 선택하면 저장 후 홈으로 돌아오고 데이터가 정확히 저장된다', (WidgetTester tester) async {
      // 1. 초기 상태 설정 (빈 저장소)
      fakeStorage.lessons = [];

      // 2. 테스트용 Dummy Home 빌드
      await tester.pumpWidget(MaterialApp(
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          );
        },
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => EditLessonScreen(
                      storageService: LocalLessonRepository(fakeStorage), notificationService: FakeLessonNotificationService(), notificationServiceInstance: FakeNotificationService(), idStore: FakeNotificationIdStore(),
                    ),
                  ),
                );
              },
              child: const Text('등록 화면 열기'),
            ),
          ),
        ),
      ));

      // 3. '등록 화면 열기' 버튼 클릭하여 EditLessonScreen으로 이동
      await tester.tap(find.text('등록 화면 열기'));
      await tester.pumpAndSettle();

      // 4. 필수 입력값 채우기 (수업명, 강의실)
      await tester.enterText(find.byType(TextFormField).at(0), '성공 테스트 수업');
      await tester.enterText(find.byType(TextFormField).at(1), 'B202');

      // 5. 시작 시간 설정 (10:00)
      await tester.tap(find.textContaining('시작 시간:'));
      await tester.pumpAndSettle();
      
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await tester.pumpAndSettle();

      final startFields = find.descendant(
        of: find.byType(TimePickerDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(startFields.at(0), '10');
      await tester.enterText(startFields.at(1), '00');
      
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      // 6. 종료 시간 설정 (11:30)
      await tester.tap(find.textContaining('종료 시간 선택'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await tester.pumpAndSettle();

      final endFields = find.descendant(
        of: find.byType(TimePickerDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(endFields.at(0), '11');
      await tester.enterText(endFields.at(1), '30');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      // 7. 저장하기 버튼 클릭
      await tester.tap(find.text('저장하기'));
      await tester.pumpAndSettle();

      // 8. 검증: 저장 성공 후 화면이 닫혔는지 확인 (EditLessonScreen이 사라짐)
      expect(find.byType(EditLessonScreen), findsNothing);

      // 9. 검증: 저장소에 데이터가 정확히 1개 있고 값이 일치하는지 확인
      expect(fakeStorage.lessons.length, 1);
      final savedLesson = fakeStorage.lessons.first;
      expect(savedLesson.name, '성공 테스트 수업');
      expect(savedLesson.classroom, 'B202');
      expect(savedLesson.startHour, 10);
      expect(savedLesson.startMinute, 0);
      expect(savedLesson.endHour, 11);
      expect(savedLesson.endMinute, 30);
    });
  });
}
