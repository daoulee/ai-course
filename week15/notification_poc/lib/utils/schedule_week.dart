import 'package:notification_poc/models/lesson.dart';
import 'package:notification_poc/utils/schedule_overlap.dart';

/// 모든 요일에 대해 수업 배치 목록을 계산합니다.
/// [lessons]는 전체 수업 리스트이며, 이 함수는 원본을 수정하지 않습니다.
List<LessonPlacement> computeAllPlacements({
  required List<Lesson> lessons,
}) {
  // 1. 입력 데이터의 요일 범위 유효성 검사
  for (final lesson in lessons) {
    if (lesson.dayOfWeek < 1 || lesson.dayOfWeek > 7) {
      throw ArgumentError('Invalid dayOfWeek detected in lesson: ${lesson.id}');
    }
  }

  final List<LessonPlacement> allPlacements = [];

  // 2. 월요일(1)부터 일요일(7)까지 순회하며 배치 계산
  for (int day = 1; day <= 7; day++) {
    // 해당 요일의 수업만 필터링
    final dayLessons = lessons.where((l) => l.dayOfWeek == day).toList();

    if (dayLessons.isNotEmpty) {
      // calculateDailyPlacements는 내부적으로 종료 미정 수업을
      // unassignedLessons로 분리하여 반환하므로,
      // placedLessons만 모으면 자동으로 종료 미정 수업이 제외됨
      final result = calculateDailyPlacements(
        lessons: dayLessons,
        targetDayOfWeek: day,
      );

      allPlacements.addAll(result.placedLessons);
    }
  }

  return allPlacements;
}
