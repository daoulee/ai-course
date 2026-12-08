import 'package:flutter_test/flutter_test.dart';
import 'package:notification_poc/models/lesson.dart';
import 'package:notification_poc/utils/lesson_calculator.dart';

void main() {
  // 테스트용 Lesson 생성 함수
  Lesson createLesson(int day, int hour, int min, String name) {
    return Lesson.newLesson(
      name: name,
      dayOfWeek: day,
      startHour: hour,
      startMinute: min,
      classroom: 'Test Room',
    );
  }

  group('LessonCalculator.findNextLesson 정밀 검증', () {
    test('Scenario 1: 정렬되지 않은 오늘 수업 중 가장 빠른 수업 찾기', () {
      final now = DateTime(2026, 11, 6, 10, 0); // 금요일 10:00
      final lessons = [
        createLesson(5, 15, 0, '늦은 수업'), 
        createLesson(5, 9, 0, '지나간 수업'),  
        createLesson(5, 13, 30, '점심 수업'), 
      ];
      final result = LessonCalculator.findNextLesson(now, lessons);
      expect(result?.lesson.name, '점심 수업');
      expect(result?.occurrenceTime, DateTime(2026, 11, 6, 13, 30));
    });

    test('Scenario 2: 같은 시각대(Hour)에서 분(Minute) 단위 비교', () {
      final now = DateTime(2026, 11, 6, 10, 0); 
      final lessons = [
        createLesson(5, 11, 45, '11:45 수업'),
        createLesson(5, 11, 15, '11:15 수업'),
      ];
      final result = LessonCalculator.findNextLesson(now, lessons);
      expect(result?.lesson.name, '11:15 수업');
      expect(result?.occurrenceTime, DateTime(2026, 11, 6, 11, 15));
    });

    test('Scenario 3: 일요일에서 월요일로 넘어가는 경계 테스트', () {
      // 일요일 23:50
      final now = DateTime(2026, 11, 8, 23, 50); 
      final lessons = [
        createLesson(1, 9, 0, '월요일 아침 수업'), // 내일 월요일 09:00
      ];
      final result = LessonCalculator.findNextLesson(now, lessons);
      expect(result?.lesson.name, '월요일 아침 수업');
      expect(result?.occurrenceTime, DateTime(2026, 11, 9, 9, 0));
    });

    test('Scenario 4: 연말에서 새해로 넘어가는 경계 테스트', () {
      // 2026년 12월 31일 목요일 23:50
      final now = DateTime(2026, 12, 31, 23, 50); 
      final lessons = [
        createLesson(5, 10, 0, '금요일 수업'), // 내일 금요일
      ];
      final result = LessonCalculator.findNextLesson(now, lessons);
      expect(result?.occurrenceTime, DateTime(2027, 1, 1, 10, 0));
    });

    test('Scenario 5: 수업이 하나뿐이고 오늘 이미 지나 다음 주 같은 요일 찾기', () {
      // 금요일 23:00
      final now = DateTime(2026, 11, 6, 23, 0); 
      final lessons = [
        createLesson(5, 10, 0, '금요일 오전 수업'), 
      ];
      final result = LessonCalculator.findNextLesson(now, lessons);
      expect(result?.lesson.name, '금요일 오전 수업');
      expect(result?.occurrenceTime, DateTime(2026, 11, 13, 10, 0));
    });

    test('Scenario 6: 정밀도 검증 (정각 포함 vs 30초 후 제외)', () {
      // 1. 정각인 경우 (포함되어야 함)
      final exactNow = DateTime(2026, 11, 6, 10, 0, 0, 0);
      final lessons = [createLesson(5, 10, 0, '정각 수업')];
      var result = LessonCalculator.findNextLesson(exactNow, lessons);
      expect(result?.occurrenceTime, DateTime(2026, 11, 6, 10, 0, 0, 0));

      // 2. 30초가 지난 경우 (과거로 간주하여 다음 주로 넘어가야 함)
      final lateNow = DateTime(2026, 11, 6, 10, 0, 30, 0);
      result = LessonCalculator.findNextLesson(lateNow, lessons);
      expect(result?.occurrenceTime, DateTime(2026, 11, 13, 10, 0, 0));
    });

    test('Scenario 7: 수업이 없을 때 null 반환', () {
      final now = DateTime.now();
      final result = LessonCalculator.findNextLesson(now, []);
      expect(result, isNull);
    });
  });
}
