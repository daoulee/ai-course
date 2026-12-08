import 'package:flutter_test/flutter_test.dart';
import 'package:notification_poc/utils/schedule_position.dart';

void main() {
  group('calculateLessonPosition Unit Tests', () {
    const double hHeight = 60.0; // 1시간당 60px

    test('요일 인덱스 및 세로 위치 계산 검증 (월요일 09:30)', () {
      final result = calculateLessonPosition(
        dayOfWeek: 1,
        startHour: 9,
        startMinute: 30,
        endHour: 10,
        endMinute: 0,
        hourHeight: hHeight,
      );

      expect(result['dayIndex'], 0);
      // 9:30은 570분 지점이므로 (570/60)*60 = 570.0
      expect(result['top'], closeTo(570.0, 0.001));
    });

    test('종료 시각이 있는 수업의 실제 시간차 높이 검증', () {
      final result = calculateLessonPosition(
        dayOfWeek: 1,
        startHour: 10,
        startMinute: 0,
        endHour: 12,
        endMinute: 30,
        hourHeight: hHeight,
      );

      // 2시간 30분 = 2.5시간 -> 2.5 * 60 = 150.0
      expect(result['height'], closeTo(150.0, 0.001));
    });

    test('종료 미정 수업 및 23:59 경계 캡핑 검증', () {
      // 1. 종료 미정 수업: 최소 높이(1시간) 적용 확인
      final undefinedResult = calculateLessonPosition(
        dayOfWeek: 1,
        startHour: 14,
        startMinute: 0,
        endHour: null,
        endMinute: null,
        hourHeight: hHeight,
      );
      expect(undefinedResult['isEndUndefined'], true);
      expect(undefinedResult['height'], 60.0);

      // 2. 23:59 경계 수업: 23:50 시작, 23:59 종료
      final boundaryResult = calculateLessonPosition(
        dayOfWeek: 1,
        startHour: 23,
        startMinute: 50,
        endHour: 23,
        endMinute: 59,
        hourHeight: hHeight,
      );
      expect(boundaryResult['height'], closeTo(9.0, 0.001));

      // 3. 종료 미정 수업이 24시를 넘어가는 경우 캡핑 확인 (23:30 시작)
      final overflowResult = calculateLessonPosition(
        dayOfWeek: 1,
        startHour: 23,
        startMinute: 30,
        endHour: null,
        endMinute: null,
        hourHeight: hHeight,
      );
      // 23:30부터 24:00까지는 30분(0.5시간)이므로 30.0px이어야 함
      expect(overflowResult['height'], 30.0);
    });

    test('종료 미정 수업이 23:59에 시작할 때의 경계값 검증', () {
      final result = calculateLessonPosition(
        dayOfWeek: 1,
        startHour: 23,
        startMinute: 59,
        endHour: null,
        endMinute: null,
        hourHeight: hHeight,
      );

      // 23:59는 자정(1440분)으로부터 1분 전이므로 top은 1439.0
      expect(result['top'], closeTo(1439.0, 0.001));
      // 종료 미정이므로 최소 높이인 1시간(60.0)이 할당되지만, 
      // 24시 경계를 넘지 않도록 1분 분량(1.0)이 되어야 함
      expect(result['height'], closeTo(1.0, 0.001));
      expect(result['isEndUndefined'], true);
    });

    test('종료 시각 중 하나만 null인 경우(endHour: null, endMinute: 30) 에러 발생', () {
      expect(
        () => calculateLessonPosition(
          dayOfWeek: 1,
          startHour: 10,
          startMinute: 0,
          endHour: null,
          endMinute: 30,
          hourHeight: hHeight,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('hourHeight가 음수인 경우 에러 발생', () {
      expect(
        () => calculateLessonPosition(
          dayOfWeek: 1,
          startHour: 10,
          startMinute: 0,
          endHour: 11,
          endMinute: 0,
          hourHeight: -1.0,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    group('Error Cases (ArgumentError)', () {
      test('종료 시각 중 하나만 null인 경우 에러 발생', () {
        expect(
          () => calculateLessonPosition(
            dayOfWeek: 1, startHour: 10, startMinute: 0,
            endHour: 11, endMinute: null,
            hourHeight: hHeight,
          ),
          throwsA(isA<ArgumentError>()),
        );
      });

      test('잘못된 요일·시각 값 검증', () {
        expect(
          () => calculateLessonPosition(dayOfWeek: 8, startHour: 10, startMinute: 0, endHour: 11, endMinute: 0, hourHeight: hHeight),
          throwsA(isA<ArgumentError>()),
        );
        expect(
          () => calculateLessonPosition(dayOfWeek: 1, startHour: 25, startMinute: 0, endHour: 26, endMinute: 0, hourHeight: hHeight),
          throwsA(isA<ArgumentError>()),
        );
      });

      test('종료 시각이 시작보다 빠르거나 같은 경우 에러 발생', () {
        expect(
          () => calculateLessonPosition(dayOfWeek: 1, startHour: 10, startMinute: 0, endHour: 10, endMinute: 0, hourHeight: hHeight),
          throwsA(isA<ArgumentError>()),
        );
        expect(
          () => calculateLessonPosition(dayOfWeek: 1, startHour: 10, startMinute: 0, endHour: 9, endMinute: 59, hourHeight: hHeight),
          throwsA(isA<ArgumentError>()),
        );
      });

      test('hourHeight가 0, NaN, Infinity인 경우 에러 발생', () {
        expect(
          () => calculateLessonPosition(dayOfWeek: 1, startHour: 10, startMinute: 0, endHour: 11, endMinute: 0, hourHeight: 0.0),
          throwsA(isA<ArgumentError>()),
        );
        expect(
          () => calculateLessonPosition(dayOfWeek: 1, startHour: 10, startMinute: 0, endHour: 11, endMinute: 0, hourHeight: double.nan),
          throwsA(isA<ArgumentError>()),
        );
        expect(
          () => calculateLessonPosition(dayOfWeek: 1, startHour: 10, startMinute: 0, endHour: 11, endMinute: 0, hourHeight: double.infinity),
          throwsA(isA<ArgumentError>()),
        );
      });
    });
  });
}
