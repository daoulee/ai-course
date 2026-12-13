import 'package:notification_poc/services/firestore_lesson_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notification_poc/models/lesson.dart';
import 'package:notification_poc/screens/weekly_schedule_screen.dart';
import 'package:notification_poc/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mocking을 위한 FakeStorageService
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
  group('WeeklyScheduleScreen 통합 기능 테스트', () {
    late FakeStorageService fakeStorage;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      fakeStorage = FakeStorageService(prefs);
    });

    testWidgets('종료 미정 수업 여부에 따른 안내 문구 표시 테스트', (WidgetTester tester) async {
      // Case 1: 종료 미정 수업이 있는 경우
      final lessonNoEnd = Lesson(
        id: 'L3', name: '수업 C', dayOfWeek: 1, startHour: 14, startMinute: 0,
        endHour: null, endMinute: null, classroom: 'Room 3'
      );
      fakeStorage.lessons = [lessonNoEnd];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WeeklyScheduleScreen(storageService: LocalLessonRepository(fakeStorage)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 안내 문구가 보이는지 확인
      expect(find.text('종료 미정 수업은 수업 목록에서 확인할 수 있어요'), findsOneWidget);
      expect(find.text('시간표에 표시할 수업이 없습니다.'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsNothing);

      // Case 2를 위한 기존 위젯 트리 제거 및 State 재생성 유도
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

      // Case 2: 모든 수업의 종료 시각이 있는 경우 (독립된 화면 생성으로 검사)
      fakeStorage.lessons = [
        Lesson(
          id: 'L1', name: '수업 A', dayOfWeek: 1, startHour: 9, startMinute: 0, endHour: 10, endMinute: 0, classroom: 'Room 1'
        )
      ];
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WeeklyScheduleScreen(storageService: LocalLessonRepository(fakeStorage)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 안내 문구가 사라졌는지 확인
      expect(find.text('종료 미정 수업은 수업 목록에서 확인할 수 있어요'), findsNothing);
    });

  testWidgets('격자에는 종료 시각이 있는 수업만 표시되고, 목록에는 모든 수업이 표시된다', (WidgetTester tester) async {
      final lesson1 = Lesson(
        id: 'L1', name: '수업 A', dayOfWeek: 1,
        startHour: 9, startMinute: 0, endHour: 10, endMinute: 0, classroom: 'Room 1'
      );
      final lesson2 = Lesson(
        id: 'L2', name: '수업 B', dayOfWeek: 1,
        startHour: 10, startMinute: 0, endHour: 11, endMinute: 0, classroom: 'Room 2'
      );
      final lessonNoEnd = Lesson(
        id: 'L3', name: '수업 C', dayOfWeek: 1, startHour: 14, startMinute: 0,
        endHour: null, endMinute: null, classroom: 'Room 3'
      );

      fakeStorage.lessons = [lesson1, lesson2, lessonNoEnd];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WeeklyScheduleScreen(storageService: LocalLessonRepository(fakeStorage)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 격자 검증: Positioned 내부의 GestureDetector 개수로 확인
      final lessonBars = find.byWidgetPredicate(
        (widget) => widget is Positioned && widget.child is GestureDetector,
      );
      expect(lessonBars, findsNWidgets(2));

      // BottomSheet 내부에 수업 이름이 있는지 확인
      await tester.tap(find.text('수업 목록 보기'));
      await tester.pumpAndSettle();

      // 리스트(BottomSheet)에는 모든 수업이 포함되어야 함
      // Note: 기존 테스트 코드에서 '월'을 찾는 부분이 있었는데, 
      // BottomSheet가 뜨는 방식에 따라 다를 수 있으므로 명확히 하기 위해 BottomSheet 존재 확인 후 descendant 사용
      final bottomSheet = find.byType(BottomSheet);
      expect(bottomSheet, findsOneWidget);
      await tester.tap(find.descendant(of: bottomSheet, matching: find.text('월')));
      await tester.pumpAndSettle();
      
      expect(find.descendant(of: bottomSheet, matching: find.text('수업 A')), findsOneWidget);
      expect(find.descendant(of: bottomSheet, matching: find.text('수업 B')), findsOneWidget);
      expect(find.descendant(of: bottomSheet, matching: find.text('수업 C')), findsOneWidget);
    });
  });
}
