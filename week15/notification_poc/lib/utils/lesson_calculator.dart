import '../models/lesson.dart';

/// 다음 수업의 정보와 그 수업이 실제로 발생하는 시각을 함께 담는 클래스
class NextLessonResult {
  final Lesson lesson;
  final DateTime occurrenceTime;

  NextLessonResult({
    required this.lesson,
    required this.occurrenceTime,
  });
}

class LessonCalculator {
  /// [now] 기준 가장 가까운 미래의 수업을 반환합니다.
  /// 
  /// [Timezone Policy]
  /// 모든 계산은 입력받은 [now]의 로컬 시간대를 기준으로 수행합니다.
  static NextLessonResult? findNextLesson(DateTime now, List<Lesson> lessons) {
    if (lessons.isEmpty) return null;

    final DateTime baseTime = now.toLocal();
    final List<_LessonOccurrence> occurrences = [];

    for (var lesson in lessons) {
      // 1. 현재 요일과 수업 요일의 차이 계산 (0~6)
      int dayDiff = (lesson.dayOfWeek - baseTime.weekday + 7) % 7;

      // 2. 달력 날짜 계산 방식을 사용하여 발생 시각 구성
      // Lesson 객체의 startHour, startMinute를 사용하여 시각을 구성합니다.
      DateTime occurrence = DateTime(
        baseTime.year,
        baseTime.month,
        baseTime.day + dayDiff,
        lesson.startHour,
        lesson.startMinute,
      );

      // 3. 만약 계산된 시각이 기준 시각(now)보다 과거라면 (이미 지난 경우)
      // 다음 주 동일 요일로 구성합니다.
      if (occurrence.isBefore(baseTime)) {
        occurrence = DateTime(
          occurrence.year,
          occurrence.month,
          occurrence.day + 7,
          lesson.startHour,
          lesson.startMinute,
        );
      }

      occurrences.add(_LessonOccurrence(occurrence, lesson));
    }

    // 4. 모든 후보 중 가장 이른 발생 시각 순으로 정렬
    occurrences.sort((a, b) => a.time.compareTo(b.time));

    // 5. 가장 첫 번째(가장 가까운 미래) 항목 반환
    final top = occurrences.first;
    return NextLessonResult(
      lesson: top.lesson,
      occurrenceTime: top.time,
    );
  }
}

class _LessonOccurrence {
  final DateTime time;
  final Lesson lesson;

  _LessonOccurrence(this.time, this.lesson);
}
