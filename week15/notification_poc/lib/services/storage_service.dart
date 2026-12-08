import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/lesson.dart';


/// 동기화 비교를 위한 결과 그룹
class SyncComparisonResult {
  final List<Lesson> localOnly;
  final List<Lesson> serverOnly;
  final List<Lesson> identical;
  final List<Lesson> conflict;

  SyncComparisonResult({
    required this.localOnly,
    required this.serverOnly,
    required this.identical,
    required this.conflict,
  });
}

/// 로컬과 서버의 수업 목록을 비교하는 순수 함수
/// [localLessons]와 [serverLessons]를 비교하여 차이를 반환합니다.
/// 한쪽 목록 내에 중복된 ID가 있으면 Exception을 던집니다.
SyncComparisonResult compareLessons(List<Lesson> localLessons, List<Lesson> serverLessons) {
  final localMap = <String, Lesson>{};
  final serverMap = <String, Lesson>{};

  for (var lesson in localLessons) {
    if (localMap.containsKey(lesson.id)) {
      throw Exception("로컬 목록에 중복된 ID가 있습니다: ${lesson.id}");
    }
    localMap[lesson.id] = lesson;
  }

  for (var lesson in serverLessons) {
    if (serverMap.containsKey(lesson.id)) {
      throw Exception("서버 목록에 중복된 ID가 있습니다: ${lesson.id}");
    }
    serverMap[lesson.id] = lesson;
  }

  final localOnly = <Lesson>[];
  final serverOnly = <Lesson>[];
  final identical = <Lesson>[];
  final conflict = <Lesson>[];

  // Local 기반 비교
  for (var lesson in localLessons) {
    final serverMatch = serverMap[lesson.id];
    if (serverMatch == null) {
      localOnly.add(lesson);
    } else if (_isLessonEqual(lesson, serverMatch)) {
      identical.add(lesson);
    } else {
      conflict.add(lesson);
    }
  }

  // Server 기반 비교 (Local에 없는 것만 찾기)
  for (var lesson in serverLessons) {
    if (!localMap.containsKey(lesson.id)) {
      serverOnly.add(lesson);
    }
  }

  return SyncComparisonResult(
    localOnly: localOnly,
    serverOnly: serverOnly,
    identical: identical,
    conflict: conflict,
  );
}

bool _isLessonEqual(Lesson a, Lesson b) {
  return a.id == b.id &&
      a.name == b.name &&
      a.dayOfWeek == b.dayOfWeek &&
      a.startHour == b.startHour &&
      a.startMinute == b.startMinute &&
      a.classroom == b.classroom &&
      a.endHour == b.endHour &&
      a.endMinute == b.endMinute;
}

/// 수업 데이터를 로컬에 저장하고 관리하는 서비스
class StorageService {
  static const String _keyLessons = 'lessons_data';
  final SharedPreferences _prefs;
  final String? accountUid;

  StorageService(this._prefs, {this.accountUid});
  /// accountUid에 따른 저장 키를 반환합니다.
  /// accountUid가 null이면 공용 키를, 비어 있거나 공백뿐이면 ArgumentError를 던집니다.
  String get _storageKey {
    if (accountUid == null) return _keyLessons;
    if (accountUid!.trim().isEmpty) {
      throw ArgumentError("accountUid cannot be empty or whitespace when provided.");
    }
    return 'lessons_data_$accountUid';
  }





  /// 저장된 모든 수업 목록을 불러옵니다.
  /// 데이터가 아예 없는 경우(최초 실행 등) 빈 목록을 반환합니다.
  /// 데이터가 존재하지만 형식이 잘못되었거나, ID가 없거나, 
  /// ID가 중복되어 있는 등 무결성이 깨진 경우 FormatException을 던집니다.
  Future<List<Lesson>> getLessons() async {
    final String? lessonsJson = _prefs.getString(_storageKey);
    
    if (lessonsJson == null) {
      return [];
    }

    try {
      final List<dynamic> decoded = json.decode(lessonsJson);
      final List<Lesson> loadedLessons = [];
      final Set<String> seenIds = {};

      for (var item in decoded) {
        final lesson = Lesson.fromMap(item as Map<String, dynamic>);
        
        // 중복 ID 검증
        if (seenIds.contains(lesson.id)) {
          throw FormatException("Duplicate ID detected: ${lesson.id}");
        }
        
        // 데이터 유효성 검증
        if (!lesson.isValid()) {
          throw FormatException("Invalid lesson data detected during loading: ${lesson.id}");
        }

        seenIds.add(lesson.id);
        loadedLessons.add(lesson);
      }

      return loadedLessons;
    } catch (e) {
      // 데이터 구조 문제, ID 누락, 중복 ID, 유효성 실패 등을 모두 호출자에게 전달
      throw FormatException("데이터 복원 중 오류 발생: $e");
    }
  }

  /// 수업 목록 전체를 저장합니다.
  /// 저장 전 데이터의 무결성(ID 존재 여부, ID 중복, 값 유효성)을 검사합니다.
  /// 저장 실패 시 예외를 던집니다.
  Future<void> saveLessons(List<Lesson> lessons) async {
    final String key = _storageKey;
    try {
      // 1. 저장 전 데이터 무결성 검증
      final Set<String> seenIds = {};
      for (var lesson in lessons) {
        // ID 유효성 검증 (빈 문자열 또는 공백 체크)
        if (lesson.id.trim().isEmpty) {
          throw Exception("저장하려는 데이터 중 ID가 유효하지 않은 항목이 포함되어 있습니다.");
        }

        // 중복 ID 검증
        if (seenIds.contains(lesson.id)) {
          throw Exception("저장하려는 데이터에 중복된 ID가 포함되어 있습니다: ${lesson.id}");
        }

        // 일반 데이터 유효성 검증
        if (!lesson.isValid()) {
          throw Exception("저장하려는 데이터 중 유효하지 않은 항목이 포함되어 있습니다: ${lesson.name}");
        }

        seenIds.add(lesson.id);
      }

      // 2. 직렬화 및 저장
      final String encoded = json.encode(lessons.map((l) => l.toMap()).toList());
      final bool success = await _prefs.setString(key, encoded);
      
      if (!success) {
        throw Exception("디스크 쓰기 실패: 데이터를 저장할 수 없습니다.");
      }
    } catch (e) {
      // 모든 저장 실패(검증 실패 포함)를 호출자에게 전달
      throw Exception("저장 프로세스 중 오류 발생: $e");
    }
  }

  /// 고유 ID를 기준으로 수업 하나를 삭제합니다.
  /// 삭제할 수업이 존재하지 않으면 실패를 알리는 예외를 던집니다.
  Future<void> deleteLessonById(String id) async {
    try {
      final lessons = await getLessons();
      
      // 일치하는 ID를 가진 항목의 인덱스 찾기
      final index = lessons.indexWhere((l) => l.id == id);

      if (index == -1) {
        throw Exception("삭제하려는 수업을 찾을 수 없습니다 (ID: $id).");
      }

      // 해당 항목만 제거
      lessons.removeAt(index);
      
      // 변경된 목록 다시 저장
      await saveLessons(lessons);
    } catch (e) {
      // 삭제 실패(검색 실패 포함)를 호출자에게 전달
      throw Exception("삭제 프로세스 중 오류 발생: $e");
    }
  }
}
