import 'package:notification_poc/models/lesson.dart';

/// 수업의 배치 정보를 담는 클래스
class LessonPlacement {
  final Lesson lesson;
  final int groupIndex;     // 그룹 내에서의 고유 인덱스
  final int columnIndex;    // 그룹 내에서 할당된 열 번호 (0 ~ columnCount-1)
  final int columnCount;    // 해당 그룹이 차지하는 총 열 개수

  LessonPlacement({
    required this.lesson,
    required this.groupIndex,
    required this.columnIndex,
    required this.columnCount,
  });
}

/// 계산 결과(배치된 수업 및 미정 수업)를 담는 클래스
class PlacementResult {
  final List<LessonPlacement> placedLessons;
  final List<Lesson> unassignedLessons;

  PlacementResult({
    required this.placedLessons,
    required this.unassignedLessons,
  });
}

/// 하루치 수업의 겹침 배치를 계산하는 함수
PlacementResult calculateDailyPlacements({
  required List<Lesson> lessons,
  required int targetDayOfWeek,
}) {
  // 1. 입력 매개변수 기본 검증
  if (targetDayOfWeek < 1 || targetDayOfWeek > 7) {
    throw ArgumentError('targetDayOfWeek must be between 1 and 7.');
  }

  final List<Lesson> validLessons = [];
  final List<Lesson> unassignedLessons = [];

  // 2. 데이터 유효성 검사 및 분류
  for (final lesson in lessons) {
    if (lesson.dayOfWeek != targetDayOfWeek) {
      throw ArgumentError('Mixing different days is not allowed.');
    }

    // 시작 시각 유효성 검사
    if (lesson.startHour < 0 || lesson.startHour > 23 || 
        lesson.startMinute < 0 || lesson.startMinute > 59) {
      throw ArgumentError('Invalid start time for lesson: ${lesson.id}');
    }

    final bool isEndHourNull = lesson.endHour == null;
    final bool isEndMinuteNull = lesson.endMinute == null;

    if (isEndHourNull && isEndMinuteNull) {
      unassignedLessons.add(lesson);
    } else if (isEndHourNull || isEndMinuteNull) {
      throw ArgumentError('Both endHour and endMinute must be provided together.');
    } else {
      if (lesson.endHour! < 0 || lesson.endHour! > 23 || 
          lesson.endMinute! < 0 || lesson.endMinute! > 59) {
        throw ArgumentError('Invalid end time for lesson: ${lesson.id}');
      }
      if (lesson.endHour! * 60 + lesson.endMinute! <= lesson.startHour * 60 + lesson.startMinute) {
        throw ArgumentError('End time must be after start time for lesson: ${lesson.id}');
      }
      validLessons.add(lesson);
    }
  }

  // 3. 정렬 (결정론적 결과 보장)
  validLessons.sort((a, b) {
    if (a.startHour != b.startHour) return a.startHour.compareTo(b.startHour);
    if (a.startMinute != b.startMinute) return a.startMinute.compareTo(b.startMinute);
    final aEnd = a.endHour! * 60 + a.endMinute!;
    final bEnd = b.endHour! * 60 + b.endMinute!;
    if (aEnd != bEnd) return aEnd.compareTo(bEnd);
    return a.id.compareTo(b.id);
  });

  // 4. 충돌 그룹 식별
  final List<List<Lesson>> groups = [];
  if (validLessons.isNotEmpty) {
    final List<List<Lesson>> tempGroups = [];
    final List<Lesson> currentGroup = [validLessons.first];
    int currentGroupEnd = validLessons.first.endHour! * 60 + validLessons.first.endMinute!;

    for (int i = 1; i < validLessons.length; i++) {
      final lesson = validLessons[i];
      final int startTotal = lesson.startHour * 60 + lesson.startMinute;

      if (startTotal < currentGroupEnd) {
        currentGroup.add(lesson);
        final int lessonEnd = lesson.endHour! * 60 + lesson.endMinute!;
        if (lessonEnd > currentGroupEnd) {
          currentGroupEnd = lessonEnd;
        }
      } else {
        tempGroups.add(List<Lesson>.from(currentGroup));
        currentGroup.clear();
        currentGroup.add(lesson);
        currentGroupEnd = lesson.endHour! * 60 + lesson.endMinute!;
      }
    }
    tempGroups.add(List<Lesson>.from(currentGroup));
    groups.addAll(tempGroups);
  }

  // 5. 그룹 내 열 할당 및 columnCount 결정
  final List<LessonPlacement> finalPlacements = [];

  for (int gIdx = 0; gIdx < groups.length; gIdx++) {
    final group = groups[gIdx];
    final List<int> groupEndTimes = [];

    // [Pass 1] 그룹 내 최대 열 개수(columnCount) 계산
    for (final lesson in group) {
      final int startTotal = lesson.startHour * 60 + lesson.startMinute;
      int assignedCol = -1;

      for (int col = 0; col < groupEndTimes.length; col++) {
        if (startTotal >= groupEndTimes[col]) {
          assignedCol = col;
          break;
        }
      }

      if (assignedCol == -1) {
        assignedCol = groupEndTimes.length;
        groupEndTimes.add(lesson.endHour! * 60 + lesson.endMinute!);
      } else {
        groupEndTimes[assignedCol] = lesson.endHour! * 60 + lesson.endMinute!;
      }
    }

    final int maxColsInGroup = groupEndTimes.length;

    // [Pass 2] 실제 배치 데이터 생성
    final List<int> reUseEndTimes = [];
    for (final lesson in group) {
      final int startTotal = lesson.startHour * 60 + lesson.startMinute;
      int colIdx = -1;

      for (int c = 0; c < reUseEndTimes.length; c++) {
        if (startTotal >= reUseEndTimes[c]) {
          colIdx = c;
          break;
        }
      }

      if (colIdx == -1) {
        colIdx = reUseEndTimes.length;
        reUseEndTimes.add(lesson.endHour! * 60 + lesson.endMinute!);
      } else {
        reUseEndTimes[colIdx] = lesson.endHour! * 60 + lesson.endMinute!;
      }

      finalPlacements.add(LessonPlacement(
        lesson: lesson,
        groupIndex: gIdx,
        columnIndex: colIdx,
        columnCount: maxColsInGroup,
      ));
    }
  }

  return PlacementResult(
    placedLessons: finalPlacements,
    unassignedLessons: unassignedLessons,
  );
}
