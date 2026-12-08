import 'package:flutter_test/flutter_test.dart';
import 'package:notification_poc/models/lesson.dart';
import 'package:notification_poc/utils/schedule_overlap.dart';

void main() {
  group('calculateDailyPlacements 단위 테스트', () {
    // 테스트용 가상 데이터 정의 (모든 Lesson에 classroom 포함)
    final lessonA = Lesson(id: 'A', name: 'A', dayOfWeek: 1, startHour: 9, startMinute: 0, endHour: 10, endMinute: 0, classroom: 'Room 1');
    final lessonB = Lesson(id: 'B', name: 'B', dayOfWeek: 1, startHour: 9, startMinute: 30, endHour: 10, endMinute: 30, classroom: 'Room 1');
    final lessonC = Lesson(id: 'C', name: 'C', dayOfWeek: 1, startHour: 10, startMinute: 0, endHour: 11, endMinute: 0, classroom: 'Room 1');
    final lessonD = Lesson(id: 'D', name: 'D', dayOfWeek: 1, startHour: 12, startMinute: 0, endHour: 13, endMinute: 0, classroom: 'Room 1');
    final lessonE = Lesson(id: 'E', name: 'E', dayOfWeek: 1, startHour: 14, startMinute: 0, endHour: null, endMinute: null, classroom: 'Room 1');

    test('겹침 그룹화 및 열 배정 검증 (A, B, C, D 시나리오)', () {
      final input = [lessonA, lessonB, lessonC, lessonD];
      final result = calculateDailyPlacements(lessons: input, targetDayOfWeek: 1);

      // 1. A, B, C는 겹침 그룹 (0번 그룹), D는 새 그룹 (1번 그룹)
      // 2. 그룹 0의 최대 겹침은 2개이므로 columnCount는 2
      // 3. 그룹 1의 최대 겹침은 1개이므로 columnCount는 1

      // A 검증 (Group 0, Col 0)
      final resA = result.placedLessons.firstWhere((p) => p.lesson.id == 'A');
      expect(resA.groupIndex, 0);
      expect(resA.columnIndex, 0);
      expect(resA.columnCount, 2);

      // B 검증 (Group 0, Col 1)
      final resB = result.placedLessons.firstWhere((p) => p.lesson.id == 'B');
      expect(resB.groupIndex, 0);
      expect(resB.columnIndex, 1);
      expect(resB.columnCount, 2);

      // C 검증 (Group 0, Col 0 - A가 끝났으므로 재사용)
      final resC = result.placedLessons.firstWhere((p) => p.lesson.id == 'C');
      expect(resC.groupIndex, 0);
      expect(resC.columnIndex, 0);
      expect(resC.columnCount, 2);

      // D 검증 (Group 1, Col 0)
      final resD = result.placedLessons.firstWhere((p) => p.lesson.id == 'D');
      expect(resD.groupIndex, 1);
      expect(resD.columnIndex, 0);
      expect(resD.columnCount, 1);
    });

    test('종료 시각이 없는 수업은 unassignedLessons로 분리된다', () {
      final input = [lessonA, lessonE];
      final result = calculateDailyPlacements(lessons: input, targetDayOfWeek: 1);

      expect(result.placedLessons.length, 1);
      expect(result.unassignedLessons.length, 1);
      expect(result.unassignedLessons.first.id, 'E');
    });

    test('데이터 유효성 오류 검증 (잘못된 요일 및 불완전한 종료 시각)', () {
      // 1. 다른 요일이 섞인 경우
      expect(
        () => calculateDailyPlacements(
          lessons: [lessonA, Lesson(id: 'Other', name: 'Other', dayOfWeek: 2, startHour: 10, startMinute: 0, endHour: 11, endMinute: 0, classroom: 'Room 2')],
          targetDayOfWeek: 1,
        ),
        throwsA(isA<ArgumentError>()),
      );

      // 2. 종료 시각이 불완전한 경우 (endHour는 있고 endMinute만 null인 경우)
      // Lesson 생성자에서 허용하도록 설계된 경우를 테스트
      final incompleteLesson = Lesson(
        id: 'Err',
        name: 'Err',
        dayOfWeek: 1,
        startHour: 10,
        startMinute: 0,
        endHour: 11,
        endMinute: null,
        classroom: 'Room 1',
      );
      expect(
        () => calculateDailyPlacements(lessons: [incompleteLesson], targetDayOfWeek: 1),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('입력 리스트의 원본 순서가 변경되지 않는다', () {
      final input = [lessonB, lessonA, lessonD];
      final inputCopy = List<Lesson>.from(input);
      
      calculateDailyPlacements(lessons: input, targetDayOfWeek: 1);

      // 입력받은 리스트 자체가 정렬되거나 변경되지 않았는지 확인
      expect(input.length, inputCopy.length);
      for (int i = 0; i < input.length; i++) {
        expect(input[i].id, inputCopy[i].id);
      }
    });
  });
}
