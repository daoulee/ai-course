import 'dart:convert';
import 'package:uuid/uuid.dart';

/// 수업 정보를 나타내는 모델 클래스
class Lesson {
  /// 수업의 고유 식별자 (UUID)
  final String id;
  /// 수업명
  final String name;
  /// 요일 (1: 월, 2: 화, 3: 수, 4: 목, 5: 금, 6: 토, 7: 일)
  final int dayOfWeek;
  /// 시작 시각 (시)
  final int startHour;
  /// 시작 시각 (분)
  final int startMinute;
  /// 강의실 명칭
  final String classroom;
  /// 종료 시각 (시)
  final int? endHour;
  /// 종료 시각 (분)
  final int? endMinute;

  /// 모든 필드를 명시적으로 받는 생성자
  Lesson({
    required this.id,
    required this.name,
    required this.dayOfWeek,
    required this.startHour,
    required this.startMinute,
    required this.classroom,
    this.endHour,
    this.endMinute,
  });

  /// [새 수업 생성용] 고유 ID를 자동으로 생성하여 인스턴스를 만드는 팩토리 생성자
  /// 사용 시점: 사용자가 UI를 통해 새로운 수업 정보를 입력하고 저장 버튼을 눌렀을 때
  factory Lesson.newLesson({
    required String name,
    required int dayOfWeek,
    required int startHour,
    required int startMinute,
    required String classroom,
    int? endHour,
    int? endMinute,
  }) {
    return Lesson(
      id: const Uuid().v4(),
      name: name,
      dayOfWeek: dayOfWeek,
      startHour: startHour,
      startMinute: startMinute,
      classroom: classroom,
      endHour: endHour,
      endMinute: endMinute,
    );
  }

  /// [데이터 복원용] 저장된 Map으로부터 객체를 생성하는 팩토리 생성자
  /// 검증 사항: ID의 존재 여부/타입, 수업 정보의 유효 범위
  /// 오류 시: FormatException을 발생시켜 데이터 오염 방지 및 마이그레이션 필요성 알림
  factory Lesson.fromMap(Map<String, dynamic> map) {
    // 1. ID 검증 (존재 여부, 타입, 공백 여부)
    final dynamic rawId = map['id'];
    if (rawId == null || rawId is! String || rawId.trim().isEmpty) {
      throw FormatException("Invalid or missing ID. Migration required.");
    }

    // 2. 수업 정보 데이터 추출
    final String name = map['name'] as String? ?? "";
    final int dayOfWeek = map['dayOfWeek'] as int? ?? 0;
    final int startHour = map['startHour'] as int? ?? -1;
    final int startMinute = map['startMinute'] as int? ?? -1;
    final String classroom = map['classroom'] as String? ?? "";
    final int? endHour = map['endHour'] as int?;
    final int? endMinute = map['endMinute'] as int?;

    // 3. 복원된 데이터의 유효성 검증
    final lesson = Lesson(
      id: rawId,
      name: name,
      dayOfWeek: dayOfWeek,
      startHour: startHour,
      startMinute: startMinute,
      classroom: classroom,
      endHour: endHour,
      endMinute: endMinute,
    );

    if (!lesson.isValid()) {
      throw FormatException("Invalid lesson data content. Migration required.");
    }

    return lesson;
  }

  /// Map 형태로 변환 (JSON 직렬화용)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'dayOfWeek': dayOfWeek,
      'startHour': startHour,
      'startMinute': startMinute,
      'classroom': classroom,
      'endHour': endHour,
      'endMinute': endMinute,
    };
  }

  /// JSON 문자열로 변환
  String toJson() => json.encode(toMap());

  /// JSON 문자열로부터 객체 생성
  factory Lesson.fromJson(String source) => Lesson.fromMap(json.decode(source));

  /// [데이터 검증] 필수 값의 유효성을 검사함
  /// 수행 시점: 
  /// 1. 새 수업 입력 시 (UI 레이어에서 저장 전 호출)
  /// 2. 복원된 데이터의 정합성 재확인 시
  bool isValid() {
    if (name.trim().isEmpty) return false;
    if (classroom.trim().isEmpty) return false;
    if (dayOfWeek < 1 || dayOfWeek > 7) return false;
    if (startHour < 0 || startHour > 23) return false;
    if (startMinute < 0 || startMinute > 59) return false;

    final hour = endHour;
    final minute = endMinute;

    if (hour != null || minute != null) {
      if (hour == null || minute == null) return false;
      if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return false;

      final startTotalMinutes = startHour * 60 + startMinute;
      final endTotalMinutes = hour * 60 + minute;
      if (endTotalMinutes <= startTotalMinutes) return false;
    }

    return true;
  }
}
