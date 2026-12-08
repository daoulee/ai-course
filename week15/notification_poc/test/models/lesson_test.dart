import 'package:flutter_test/flutter_test.dart';
import 'package:notification_poc/models/lesson.dart';

void main() {
  group('Lesson Model Tests', () {
    // 1. 기존 데이터(종료 시각 없음) 호환성 테스트
    test('기존 형식의 데이터(종료 시각 없음)는 오류 없이 읽히고 종료 시각은 null이어야 한다', () {
      final legacyJson = '''
      {
        "id": "legacy-1",
        "name": "Legacy Lesson",
        "dayOfWeek": 1,
        "startHour": 9,
        "startMinute": 0,
        "classroom": "Room A"
      }
      ''';

      final lesson = Lesson.fromJson(legacyJson);

      expect(lesson.id, 'legacy-1');
      expect(lesson.endHour, isNull);
      expect(lesson.endMinute, isNull);
    });

    // 2. 종료 시각이 있는 수업을 JSON으로 저장한 뒤 복원하면 값이 유지된다.
    test('종료 시각이 포함된 데이터는 저장 후 복원 시 값이 유지되어야 한다', () {
      final lesson = Lesson(
        id: 'new-1',
        name: 'New Lesson',
        dayOfWeek: 2,
        startHour: 10,
        startMinute: 30,
        classroom: 'Room B',
        endHour: 12,
        endMinute: 0,
      );

      final jsonString = lesson.toJson();
      final restoredLesson = Lesson.fromJson(jsonString);

      expect(restoredLesson.endHour, 12);
      expect(restoredLesson.endMinute, 0);
      expect(restoredLesson.name, 'New Lesson');
    });

    // 3. 종료 시각이 하나만 있거나 범위를 벗어나면 유효하지 않다.
    group('isValid() - End Time Validation', () {
      test('종료 시각이 하나만 있으면 유효하지 않다', () {
        final lessonWithOnlyHour = Lesson(
          id: 't',
          name: 't',
          dayOfWeek: 1,
          startHour: 10,
          startMinute: 0,
          classroom: 't',
          endHour: 11,
          endMinute: null,
        );
        expect(lessonWithOnlyHour.isValid(), isFalse);

        final lessonWithOnlyMinute = Lesson(
          id: 't',
          name: 't',
          dayOfWeek: 1,
          startHour: 10,
          startMinute: 0,
          classroom: 't',
          endHour: null,
          endMinute: 30,
        );
        expect(lessonWithOnlyMinute.isValid(), isFalse);
      });

      test('종료 시각 범위(0-23, 0-59)를 벗어나면 유효하지 않다', () {
        final badHour = Lesson(
          id: 't',
          name: 't',
          dayOfWeek: 1,
          startHour: 10,
          startMinute: 0,
          classroom: 't',
          endHour: 25,
          endMinute: 0,
        );
        expect(badHour.isValid(), isFalse);

        final badMinute = Lesson(
          id: 't',
          name: 't',
          dayOfWeek: 1,
          startHour: 10,
          startMinute: 0,
          classroom: 't',
          endHour: 11,
          endMinute: 61,
        );
        expect(badMinute.isValid(), isFalse);
      });

      test('종료 시각이 시작 시각과 같거나 더 빠르면 유효하지 않다', () {
        // 시작과 동일한 경우
        final sameTime = Lesson(
          id: 't',
          name: 't',
          dayOfWeek: 1,
          startHour: 10,
          startMinute: 0,
          classroom: 't',
          endHour: 10,
          endMinute: 0,
        );
        expect(sameTime.isValid(), isFalse);

        // 시작보다 빠른 경우
        final earlierTime = Lesson(
          id: 't',
          name: 't',
          dayOfWeek: 1,
          startHour: 10,
          startMinute: 0,
          classroom: 't',
          endHour: 9,
          endMinute: 59,
        );
        expect(earlierTime.isValid(), isFalse);
      });

      test('종료 시각이 시작 시각보다 늦으면 유효하다', () {
        final laterTime = Lesson(
          id: 't',
          name: 't',
          dayOfWeek: 1,
          startHour: 10,
          startMinute: 0,
          classroom: 't',
          endHour: 11,
          endMinute: 30,
        );
        expect(laterTime.isValid(), isTrue);
      });
    });
  });
}
