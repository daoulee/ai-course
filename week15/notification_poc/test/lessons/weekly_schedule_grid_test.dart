import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notification_poc/models/lesson.dart';
import 'package:notification_poc/screens/weekly_schedule_grid.dart';
import 'package:notification_poc/utils/schedule_week.dart';

void main() {
  group('WeeklyScheduleGrid 상세 검증 테스트', () {
    testWidgets('세로 화면에서 월~금과 오전 수업의 표시 범위를 확인한다', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final lessons = [
        Lesson(
          id: 'morning',
          name: '일반 수업',
          classroom: 'Room 1',
          dayOfWeek: DateTime.friday,
          startHour: 9,
          startMinute: 20,
          endHour: 11,
          endMinute: 10,
        ),
      ];

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: WeeklyScheduleGrid(placements: computeAllPlacements(lessons: lessons)),
        ),
      ));

      for (final day in ['월', '화', '수', '목', '금']) {
        expect(find.text(day).hitTestable(), findsOneWidget);
      }
      expect(find.text('토'), findsNothing);
      expect(find.text('08:00'), findsNothing);
      expect(find.text('09:00').hitTestable(), findsOneWidget);
      expect(find.text('12:00').hitTestable(), findsOneWidget);
      expect(find.text('13:00'), findsNothing);
      expect(find.text('Room 1'), findsOneWidget);

      final card = tester.widget<Positioned>(find.byWidgetPredicate(
        (widget) => widget is Positioned && widget.child is GestureDetector,
      ));
      expect(card.top, closeTo(20, 0.1));
      expect(card.height, closeTo(110, 0.1));

      final scrollView = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView),
      );
      expect(scrollView.scrollDirection, Axis.vertical);
      expect(tester.takeException(), isNull);
    });

    testWidgets('야간 수업까지 포함하고 필요하면 세로로 스크롤한다', (tester) async {
      final lessons = [
        Lesson(
          id: 'day',
          name: '오전 수업',
          classroom: 'Room 1',
          dayOfWeek: DateTime.monday,
          startHour: 9,
          startMinute: 30,
          endHour: 10,
          endMinute: 30,
        ),
        Lesson(
          id: 'night',
          name: '야간 수업',
          classroom: 'Room 2',
          dayOfWeek: DateTime.friday,
          startHour: 22,
          startMinute: 45,
          endHour: 23,
          endMinute: 20,
        ),
      ];

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: WeeklyScheduleGrid(placements: computeAllPlacements(lessons: lessons)),
        ),
      ));

      final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
      expect(scrollable.position.pixels, 0);
      expect(find.text('09:00').hitTestable(), findsOneWidget);
      expect(find.text('24:00'), findsOneWidget);

      await tester.ensureVisible(find.text('24:00'));
      await tester.pumpAndSettle();

      expect(find.text('야간 수업').hitTestable(), findsOneWidget);
      expect(find.text('24:00').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('표시할 수업이 없으면 안내만 표시한다', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: WeeklyScheduleGrid()),
      ));

      expect(find.text('시간표에 표시할 수업이 없습니다.'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsNothing);
      expect(find.text('00:00'), findsNothing);
    });

    testWidgets('짧은 수업은 수업명을 표시하고 상세에서 강의실을 확인한다', (tester) async {
      final lessons = [
        Lesson(
          id: 'short',
          name: '짧은 수업',
          classroom: 'Room 1',
          dayOfWeek: DateTime.monday,
          startHour: 9,
          startMinute: 0,
          endHour: 9,
          endMinute: 15,
        ),
      ];

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: WeeklyScheduleGrid(placements: computeAllPlacements(lessons: lessons)),
        ),
      ));

      expect(find.text('짧은 수업'), findsOneWidget);
      expect(find.text('Room 1'), findsNothing);
      await tester.tap(find.text('짧은 수업'));
      await tester.pumpAndSettle();
      expect(find.textContaining('강의실: Room 1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}


