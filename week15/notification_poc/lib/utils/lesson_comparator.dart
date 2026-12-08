import 'package:notification_poc/models/lesson.dart';

/// 충돌 발생 시 로컬과 서버의 수업을 쌍으로 묶기 위한 클래스
class LessonConflict {
  final Lesson local;
  final Lesson server;

  LessonConflict({required this.local, required this.server});
}

/// 비교 결과 데이터를 담는 클래스
class LessonComparisonResult {
  final List<Lesson> localOnly;
  final List<Lesson> serverOnly;
  final List<Lesson> identical;
  final List<LessonConflict> conflicts;

  LessonComparisonResult({
    required this.localOnly,
    required this.serverOnly,
    required this.identical,
    required this.conflicts,
  });
}

/// 두 수업 목록을 비교하여 차이점을 분류하는 순수 함수
/// 
/// [중복 ID 체크] 양쪽 리스트 중 어느 한 곳이라도 동일한 ID를 가진 수업이 두 개 이상 존재하면 `ArgumentError`를 발생시킵니다.
/// [불변성] 입력받은 리스트는 절대 수정하지 않습니다.
LessonComparisonResult compareLessons(List<Lesson> localLessons, List<Lesson> serverLessons) {
  final Map<String, Lesson> localMap = {};
  final Map<String, Lesson> serverMap = {};

  // 1. 로컬 리스트 처리 및 중복 체크
  for (final lesson in localLessons) {
    if (localMap.containsKey(lesson.id)) {
      throw ArgumentError('Duplicate lesson ID found in local list: ${lesson.id}');
    }
    localMap[lesson.id] = lesson;
  }

  // 2. 서버 리스트 처리 및 중복 체크
  for (final lesson in serverLessons) {
    if (serverMap.containsKey(lesson.id)) {
      throw ArgumentError('Duplicate lesson ID found in server list: ${lesson.id}');
    }
    serverMap[lesson.id] = lesson;
  }

  final List<Lesson> localOnly = [];
  final List<Lesson> serverOnly = [];
  final List<Lesson> identical = [];
  final List<LessonConflict> conflicts = [];

  // 3. 로컬 기준 비교
  for (final lesson in localLessons) {
    final serverMatch = serverMap[lesson.id];
    if (serverMatch == null) {
      localOnly.add(lesson);
    } else {
      if (_areLessonsEqual(lesson, serverMatch)) {
        identical.add(lesson);
      } else {
        conflicts.add(LessonConflict(local: lesson, server: serverMatch));
      }
    }
  }

  // 4. 서버 기준 비교 (서버에만 있는 것 찾기)
  for (final lesson in serverLessons) {
    if (!localMap.containsKey(lesson.id)) {
      serverOnly.add(lesson);
    }
  }

  return LessonComparisonResult(
    localOnly: localOnly,
    serverOnly: serverOnly,
    identical: identical,
    conflicts: conflicts,
  );
}

/// 두 Lesson 객체의 데이터가 완전히 일치하는지 확인하는 내부 함수
bool _areLessonsEqual(Lesson a, Lesson b) {
  return a.id == b.id &&
      a.name == b.name &&
      a.dayOfWeek == b.dayOfWeek &&
      a.startHour == b.startHour &&
      a.startMinute == b.startMinute &&
      a.classroom == b.classroom &&
      a.endHour == b.endHour &&
      a.endMinute == b.endMinute;
}
