/// 수업의 정보를 격자(Grid) 좌표로 변환하는 순수 함수입니다.
/// [hourHeight]는 1시간(60분)당 차지할 픽셀 높이입니다.
Map<String, dynamic> calculateLessonPosition({
  required int dayOfWeek,      // 1-7
  required int startHour,
  required int startMinute,
  int? endHour,
  int? endMinute,
  required double hourHeight,
}) {
  // 1. 기본 매개변수 검증
  if (dayOfWeek < 1 || dayOfWeek > 7) {
    throw ArgumentError('Invalid dayOfWeek');
  }
  if (hourHeight <= 0 || !hourHeight.isFinite) {
    throw ArgumentError('hourHeight must be > 0 and finite');
  }
  if (startHour < 0 || startHour > 23 || startMinute < 0 || startMinute > 59) {
    throw ArgumentError('Invalid start time');
  }

  // 2. 종료 시각의 논리적 무결성 검사
  final bool isBothNull = endHour == null && endMinute == null;
  final bool isOneNull = (endHour == null && endMinute != null) || (endHour != null && endMinute == null);

  if (isOneNull) {
    throw ArgumentError('Both endHour and endMinute must be provided together or both be null.');
  }

  double height;
  bool isEndUndefined = isBothNull;

  if (isBothNull) {
    // 종료 시각이 미정인 경우: 표시용 최소 높이(1시간 분량) 할당
    // 주의: 이는 UI 표시를 위한 계산일 뿐이며, 실제 데이터를 변경하거나 종료 시각을 생성하지 않습니다.
    height = hourHeight;
  } else {
    // 종료 시각이 있는 경우 (둘 다 null이 아님을 위에서 검증됨)
    final int h = endHour!;
    final int m = endMinute!;

    if (h < 0 || h > 23 || m < 0 || m > 59) {
      throw ArgumentError('Invalid end time');
    }

    final int startTotalMinutes = startHour * 60 + startMinute;
    final int endTotalMinutes = h * 60 + m;

    if (endTotalMinutes <= startTotalMinutes) {
      throw ArgumentError('End time must be after start time');
    }

    // 분 단위 차이를 높이로 환산
    height = ((endTotalMinutes - startTotalMinutes) / 60) * hourHeight;
  }

  // 3. 좌표 및 높이 계산
  final int dayIndex = dayOfWeek - 1; // 0-6
  final double topPosition = (startHour * 60 + startMinute) / 60 * hourHeight;

  // 4. 표시 영역 제한 (24시 격자 끝을 넘지 않도록 높이 캡핑)
  final double maxAllowedHeight = (1440 - (startHour * 60 + startMinute)) / 60 * hourHeight;
  if (height > maxAllowedHeight) {
    height = maxAllowedHeight;
  }

  return {
    'dayIndex': dayIndex,        // 0 ~ 6
    'top': topPosition,          // 자정으로부터의 세로 위치 (pixel)
    'height': height,            // 카드 높이 (pixel)
    'isEndUndefined': isEndUndefined, // 종료 시각 미정 여부
  };
}
