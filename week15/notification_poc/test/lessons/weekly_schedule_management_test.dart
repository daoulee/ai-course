import 'package:notification_poc/services/firestore_lesson_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:notification_poc/models/lesson.dart';
import 'package:notification_poc/screens/weekly_schedule_screen.dart';
import 'package:notification_poc/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('WeeklyScheduleScreen 관리 화면 연동 및 삭제 검증', () {
    late FakeStorageService fakeStorage;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      fakeStorage = FakeStorageService(prefs);
    });

    testWidgets('수업 관리 화면에서 수업 삭제 후 격자에 반영되는지 확인', (WidgetTester tester) async {
      final lesson1 = Lesson(
        id: 'del-1', name: '삭제 대상', dayOfWeek: 1,
        startHour: 9, startMinute: 0, endHour: 10, endMinute: 0, classroom: 'Room 1'
      );
      final lesson2 = Lesson(
        id: 'keep-1', name: '유지 대상', dayOfWeek: 1,
        startHour: 11, startMinute: 0, endHour: 12, endMinute: 0, classroom: 'Room 2'
      );
      fakeStorage.lessons = [lesson1, lesson2];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WeeklyScheduleScreen(storageService: LocalLessonRepository(fakeStorage)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final lessonBars = find.byWidgetPredicate(
        (widget) => widget is Positioned && widget.child is GestureDetector,
      );
      expect(lessonBars, findsNWidgets(2));

      await tester.tap(find.text('수업 관리'));
      await tester.pumpAndSettle();

      final targetLessonTile = find.ancestor(
        of: find.text('삭제 대상'),
        matching: find.byType(ListTile),
      );
      final deleteIcon = find.descendant(
        of: targetLessonTile,
        matching: find.byIcon(LucideIcons.trash2),
      );
      await tester.tap(deleteIcon);
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('삭제'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(lessonBars, findsOneWidget);
      expect(fakeStorage.lessons.length, 1);
      expect(fakeStorage.lessons.first.id, 'keep-1');
    });
  });
}

/// 테스트용 가상 저장소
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
