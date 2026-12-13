import 'package:notification_poc/services/firestore_lesson_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notification_poc/models/lesson.dart';
import 'package:notification_poc/screens/all_lessons_screen.dart';
import 'package:notification_poc/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class FakeStorageService extends StorageService {
  List<Lesson> _lessons = [];
  final SharedPreferences prefs;

  FakeStorageService(this.prefs) : super(prefs);

  @override
  Future<List<Lesson>> getLessons() async {
    return _lessons;
  }

  @override
  Future<void> saveLessons(List<Lesson> lessons) async {
    _lessons = lessons;
  }

  @override
  Future<void> deleteLessonById(String id) async {
    _lessons.removeWhere((lesson) => lesson.id == id);
  }

  // Helper for testing
  List<Lesson> get lessons => _lessons;
  set lessons(List<Lesson> value) => _lessons = value;
}

void main() {
  late FakeStorageService fakeStorage;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    fakeStorage = FakeStorageService(prefs);
  });

  testWidgets('수업 삭제 후 알림 취소 콜백이 실패하더라도 수업은 삭제되고 SnackBar가 표시되어야 한다.', (WidgetTester tester) async {
    final lessonId = '99';
    final lesson = Lesson(
      id: lessonId,
      name: '취소 실패 테스트 수업',
      dayOfWeek: 1,
      startHour: 10,
      startMinute: 0,
      classroom: 'TestRoom',
    );
    fakeStorage.lessons = [lesson];

    final onCancelLessonNotification = (String id) async {
      throw Exception('Notification cancellation failed');
    };

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AllLessonsScreen(
            storageService: LocalLessonRepository(fakeStorage),
            showAppBar: true,
            onCancelLessonNotification: onCancelLessonNotification,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('취소 실패 테스트 수업'), findsOneWidget);
    
    await tester.tap(find.byIcon(LucideIcons.trash2));
    await tester.pumpAndSettle();

    final confirmButton = find.text('삭제');
    expect(confirmButton, findsOneWidget);
    await tester.tap(confirmButton);
    await tester.pumpAndSettle();

    expect(fakeStorage.lessons.any((l) => l.id == lessonId), isFalse);
    expect(find.text('취소 실패 테스트 수업'), findsNothing);
    expect(find.text('수업은 삭제되었으나 알림 취소에 실패했습니다.'), findsOneWidget);
  });
}
