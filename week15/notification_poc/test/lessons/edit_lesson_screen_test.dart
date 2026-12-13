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

class MockNotificationService extends Fake implements NotificationService {}
class MockNotificationIdStore extends Fake implements NotificationIdStore {}
class MockLessonNotificationService extends Fake implements LessonNotificationService {
  int callCount = 0;
  String? lastLessonId;
  bool shouldFail = false;

  @override
  Future<void> scheduleLessonNotification(Lesson lesson) async {
    callCount++;
    lastLessonId = lesson.id;
    if (shouldFail) {
      throw Exception('Failed to schedule notification');
    }
  }
}

/// Mockito 대신 사용하는 FakeStorageService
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
  late FakeStorageService fakeStorage;
  late SharedPreferences prefs;
  late MockNotificationService mockNotificationService;
  late MockNotificationIdStore mockIdStore;
  late MockLessonNotificationService mockLessonNotificationService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    fakeStorage = FakeStorageService(prefs);
    mockNotificationService = MockNotificationService();
    mockIdStore = MockNotificationIdStore();
    mockLessonNotificationService = MockLessonNotificationService();
  });

  group('EditLessonScreen Widget Tests', () {
    testWidgets('종료 시각을 선택하지 않으면 저장되지 않고 안내가 표시된다.', (WidgetTester tester) async {
      // 1. 초기 상태 설정 (빈 저장소)
      fakeStorage.lessons = [];

      // 2. EditLessonScreen 빌드
      await tester.pumpWidget(MaterialApp(
        home: EditLessonScreen(
          storageService: LocalLessonRepository(fakeStorage),
          notificationService: mockLessonNotificationService,
          notificationServiceInstance: mockNotificationService,
          idStore: mockIdStore,
        ),
      ));

      // 3. 필수 입력값 채우기 (수업명, 강의실, 요일, 시작 시간)
      await tester.enterText(find.byType(TextFormField).at(0), '테스트 수업'); // 이름
      await tester.enterText(find.byType(TextFormField).at(1), 'A101'); // 강의실

      // 4. 종료 시간은 선택하지 않은 상태로 유지 (이미 null)

      // 5. 저장하기 버튼 탭
      await tester.tap(find.text('저장하기'));
      await tester.pumpAndSettle();

      // 6. 검증: SnackBar 메시지 확인
      expect(find.text('종료 시각을 선택해주세요.'), findsOneWidget);

      // 7. 검증: 저장소에 데이터가 추가되지 않았는지 확인
      expect(fakeStorage.lessons.length, 0);
    });

    testWidgets('시작 시각과 같은 종료 시각을 선택하면 저장이 차단된다', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: EditLessonScreen(
          storageService: LocalLessonRepository(fakeStorage),
          notificationService: mockLessonNotificationService,
          notificationServiceInstance: mockNotificationService,
          idStore: mockIdStore,
        ),
      ));

      await tester.enterText(find.byType(TextFormField).at(0), '테스트 수업');
      await tester.enterText(find.byType(TextFormField).at(1), 'A101');

      await tester.tap(find.text('종료 시간 선택'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('저장하기'));
      await tester.pumpAndSettle();

      expect(
        find.text('종료 시각은 시작 시각보다 늦어야 합니다.'),
        findsOneWidget,
      );
      expect(fakeStorage.lessons, isEmpty);
    });
  });
    testWidgets('알림 예약 실패 시 안내가 표시되고, 재예약을 통해 성공할 수 있다.', (tester) async {
      // 1. 초기 상태 설정
      fakeStorage.lessons = [];

      // 2. EditLessonScreen 빌드
      await tester.pumpWidget(MaterialApp(
        home: EditLessonScreen(
          storageService: LocalLessonRepository(fakeStorage),
          notificationService: mockLessonNotificationService,
          notificationServiceInstance: mockNotificationService,
          idStore: mockIdStore,
        ),
      ));

      // 3. 유효한 수업 정보 입력
      await tester.enterText(find.byType(TextFormField).at(0), '알림 실패 테스트');
      await tester.enterText(find.byType(TextFormField).at(1), 'C303');
      
      // 종료 시간을 시작 시간(09:00 가정)보다 늦게 설정 (예: 10:00)
      // 종료 시간을 시작 시간(09:00 가정)보다 늦게 설정 (10:00)
      await tester.tap(find.text('종료 시간 선택'));
      await tester.pumpAndSettle();

      // 시간 다이얼로그에서 10시를 직접 조작 (TextField 입력 방식)
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(TimePickerDialog), matching: find.byType(TextField)).at(0)); 
      await tester.enterText(find.descendant(of: find.byType(TimePickerDialog), matching: find.byType(TextField)).at(0), '10');
      await tester.tap(find.descendant(of: find.byType(TimePickerDialog), matching: find.byType(TextField)).at(1));
      await tester.enterText(find.descendant(of: find.byType(TimePickerDialog), matching: find.byType(TextField)).at(1), '00');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      // 종료 시간이 10:00로 잘 반영되었는지 확인
      expect(find.textContaining('10:00'), findsOneWidget);

      // 4. 알림 예약 실패 설정
      mockLessonNotificationService.shouldFail = true;

      // 5. 저장 시도
      await tester.tap(find.text('저장하기'));
      await tester.pumpAndSettle();

      // 6. 실패 직후 중간 검증
      // 알림 예약 실패 시에도 수업 자체는 저장되어 있어야 함
      expect(fakeStorage.lessons.length, 1);
      expect(mockLessonNotificationService.callCount, 1);
      final firstAttemptId = mockLessonNotificationService.lastLessonId;
      expect(firstAttemptId, fakeStorage.lessons.first.id);

      // 7. 알림 예약 성공 설정 (재예약 준비)
      mockLessonNotificationService.shouldFail = false;
      
      // 8. '알림 재예약하기' 버튼 탭
      final retryButton = find.text('알림 재예약하기');
      if (retryButton.evaluate().isNotEmpty) {
        await tester.tap(retryButton);
        await tester.pumpAndSettle();
      } else {
        // 만약 버튼 텍스트가 다를 경우를 대비한 fallback (실패 시 디버깅 용이하게)
        throw Exception('버튼 "알림 재예약하기"를 찾을 수 없습니다.');
      }

      // 9. 최종 검증
      expect(mockLessonNotificationService.callCount, 2); // 실패 1회 + 성공 1회
      
      // 두 번째 호출의 ID와 저장된 ID가 동일한지 확인
      final secondAttemptId = mockLessonNotificationService.lastLessonId;
      expect(secondAttemptId, firstAttemptId);
      expect(secondAttemptId, fakeStorage.lessons.first.id);
    });

}
