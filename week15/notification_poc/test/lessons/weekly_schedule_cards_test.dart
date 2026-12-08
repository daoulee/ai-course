import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notification_poc/models/lesson.dart';
import 'package:notification_poc/screens/weekly_schedule_grid.dart';
import 'package:notification_poc/utils/schedule_overlap.dart';

void main() {
  group('WeeklyScheduleGrid 정밀 레이아웃 및 상호작용 테스트', () {
    testWidgets('겹치는 수업의 위치, 너비, 높이 및 상세 정보 검증', (WidgetTester tester) async {
      final lessonA = Lesson(
        id: 'A',
        name: '수업 A',
        dayOfWeek: 1,
        startHour: 0,
        startMinute: 15,
        endHour: 1,
        endMinute: 15,
        classroom: '강의실 A',
      );
      final lessonB = Lesson(
        id: 'B',
        name: '수업 B',
        dayOfWeek: 1,
        startHour: 0,
        startMinute: 30,
        endHour: 1,
        endMinute: 0,
        classroom: '강의실 B',
      );

      final placements = [
        LessonPlacement(
          lesson: lessonA,
          groupIndex: 0,
          columnIndex: 0,
          columnCount: 2,
        ),
        LessonPlacement(
          lesson: lessonB,
          groupIndex: 0,
          columnIndex: 1,
          columnCount: 2,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WeeklyScheduleGrid(
              placements: placements,
              hourHeight: 60.0,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final barFinder = find.byWidgetPredicate(
        (widget) => widget is Positioned && widget.child is GestureDetector,
      );
      expect(barFinder, findsNWidgets(2));

      final rectA = tester.getRect(barFinder.at(0));
      final rectB = tester.getRect(barFinder.at(1));

      final gridWidth = tester.getSize(find.byType(WeeklyScheduleGrid)).width;
      final cardWidth = (gridWidth - WeeklyScheduleGrid.timeAxisWidth) / 5 / 2;
      expect(rectA.width, closeTo(cardWidth, 0.1));
      expect(rectA.height, closeTo(60.0, 0.1));
      expect(rectB.width, closeTo(cardWidth, 0.1));
      expect(rectB.height, closeTo(30.0, 0.1));
      expect(rectB.left, closeTo(rectA.right, 0.1));
      expect(rectB.top, closeTo(rectA.top + 15.0, 0.1));

      await tester.tap(barFinder.at(0));
      await tester.pumpAndSettle();

      expect(find.descendant(of: find.byType(AlertDialog), matching: find.text('수업 A')), findsOneWidget);
      expect(find.textContaining('00:15 ~ 01:15'), findsOneWidget);
      expect(find.textContaining('강의실: 강의실 A'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
