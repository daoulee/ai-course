import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notification_poc/screens/weekly_schedule_grid.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notification_poc/models/lesson.dart';
import 'package:notification_poc/screens/weekly_schedule_grid.dart';
import 'package:notification_poc/utils/schedule_overlap.dart';

void main() {
  group('WeeklyScheduleGrid 상세 검증 테스트', () {
    testWidgets('가로/세로 스크롤 및 데이터 표시 정확도 검증', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 375,
                height: 600,
                child: WeeklyScheduleGrid(hourHeight: 60.0),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('00:00'), findsOneWidget);

      final verticalScrollFinder = find.byWidgetPredicate(
        (widget) => widget is SingleChildScrollView && widget.scrollDirection == Axis.vertical
      );
      await tester.drag(verticalScrollFinder, const Offset(0, -1000));
      await tester.pumpAndSettle();

      final textFinder24 = find.text('24:00');
      final textRect24 = tester.getRect(textFinder24);
      final scrollRectVertical = tester.getRect(verticalScrollFinder);

      expect(textRect24.top, greaterThanOrEqualTo(scrollRectVertical.top));
      expect(textRect24.bottom, lessThanOrEqualTo(scrollRectVertical.bottom));

      final horizontalScrollFinder = find.byWidgetPredicate(
        (widget) => widget is SingleChildScrollView && widget.scrollDirection == Axis.horizontal
      );
      await tester.drag(horizontalScrollFinder, const Offset(-500, 0));
      await tester.pumpAndSettle();

      for (final dayText in ['토', '일']) {
        final dayFinder = find.text(dayText);
        final dayRect = tester.getRect(dayFinder);
        final horizRect = tester.getRect(horizontalScrollFinder);

        expect(dayRect.left, greaterThanOrEqualTo(horizRect.left));
        expect(dayRect.right, lessThanOrEqualTo(horizRect.right));
      }

      expect(tester.takeException(), isNull);
    });

  testWidgets('짧은 수업 및 긴 이름 수업 레이아웃 및 상세 정보 검증', (WidgetTester tester) async {
    final shortLesson = Lesson(
      id: 'S1', name: '짧은', dayOfWeek: 1, 
      startHour: 9, startMinute: 0, endHour: 9, endMinute: 15, classroom: 'Room 1'
    );
    final longNameLesson = Lesson(
      id: 'L1', name: '매우 긴 수업 이름이 들어간 경우 말줄임 테스트', dayOfWeek: 2,
      startHour: 10, startMinute: 0, endHour: 11, endMinute: 0, classroom: 'Room 2'
    );

    final placements = [
      LessonPlacement(lesson: shortLesson, groupIndex: 0, columnIndex: 0, columnCount: 1),
      LessonPlacement(lesson: longNameLesson, groupIndex: 1, columnIndex: 0, columnCount: 1),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 375,
              height: 600,
              child: WeeklyScheduleGrid(
                hourHeight: 60.0,
                placements: placements,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. 짧은 수업 검증: 시간은 안 보여야 함 (height < requiredHeightForTwoLines)
    expect(find.text('짧은'), findsOneWidget);
    expect(find.text('09:00'), findsNothing); 

    // 2. 긴 이름 수업 검증: 이름은 보이고 시간도 보여야 함
    expect(find.textContaining('매우 긴 수업 이름이'), findsOneWidget);
    expect(find.text('10:00'), findsOneWidget);

    // 3. 클릭 시 상세 정보 다이얼로그 확인
    await tester.tap(find.text('짧은'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Room 1'), findsOneWidget);

    await tester.tap(find.text('닫기'));
    await tester.pumpAndSettle();
  });
  });
}


