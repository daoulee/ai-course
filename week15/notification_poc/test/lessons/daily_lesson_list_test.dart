import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notification_poc/models/lesson.dart';
import 'package:notification_poc/screens/daily_lesson_list.dart';

void main() {
  group('DailyLessonList 정밀 검증 테스트', () {
    final lessonMon1 = Lesson(id: '1', name: '월요 1', dayOfWeek: 1, startHour: 9, startMinute: 0, endHour: 10, endMinute: 0, classroom: 'A');
    final lessonMon2 = Lesson(id: '2', name: '월요 2', dayOfWeek: 1, startHour: 10, startMinute: 0, endHour: 11, endMinute: 0, classroom: 'B');
    final lessonTue1 = Lesson(id: '3', name: '화요 1', dayOfWeek: 2, startHour: 9, startMinute: 0, endHour: 10, endMinute: 0, classroom: 'C');

    testWidgets('요일 필터링, 정렬 및 원본 데이터 무결성 검증', (WidgetTester tester) async {
      final input = [lessonTue1, lessonMon2, lessonMon1];
      final inputCopy = List<Lesson>.from(input);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              height: 500,
              width: 375,
              child: DailyLessonList(allLessons: input, selectedDayOfWeek: 1),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('화요 1'), findsNothing);
      expect(find.text('월요 1'), findsOneWidget);
      expect(find.text('월요 2'), findsOneWidget);

      final lesson1 = tester.getTopLeft(find.text('월요 1'));
      final lesson2 = tester.getTopLeft(find.text('월요 2'));
      expect(lesson1.dy, lessThan(lesson2.dy));

      expect(input.map((e) => e.id).toList(), ['3', '2', '1']);
      expect(inputCopy.map((e) => e.id).toList(), ['3', '2', '1']);
    });

    testWidgets('수업이 없는 요일 선택 시 빈 상태 메시지 확인', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              height: 500,
              width: 375,
              child: DailyLessonList(allLessons: [lessonMon1], selectedDayOfWeek: 2),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('등록된 수업이 없습니다.'), findsOneWidget);
    });

    testWidgets('종료 시각 미정 수업 대량 생성 시 스크롤 및 마지막 수업 영역 검증', (WidgetTester tester) async {
      final manyLessons = List.generate(24, (i) => Lesson(
        id: 'idx_$i',
        name: '수업 $i',
        dayOfWeek: 1,
        startHour: i,
        startMinute: 0,
        endHour: null,
        endMinute: null,
        classroom: 'Room',
      ));

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              height: 300,
              width: 375,
              child: DailyLessonList(allLessons: manyLessons, selectedDayOfWeek: 1),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.textContaining('종료 미정'), findsWidgets);
      final lastLessonFinder = find.text('수업 23');
      expect(lastLessonFinder, findsNothing);

      final scrollableFinder = find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        lastLessonFinder,
        500,
        duration: const Duration(milliseconds: 200),
        scrollable: scrollableFinder,
      );
      await tester.pumpAndSettle();

      expect(lastLessonFinder, findsOneWidget);
      final lastRect = tester.getRect(lastLessonFinder);
      final viewportRect = tester.getRect(find.byType(ListView));
      expect(lastRect.top, greaterThanOrEqualTo(viewportRect.top));
      expect(lastRect.bottom, lessThanOrEqualTo(viewportRect.bottom));
    });
  });
}
