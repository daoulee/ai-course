class NotificationTimeCalculator {
  /// 수업 시작 시각, 사용자 설정(시간 전 분, 반복 여부, 반복 횟수)을 기반으로
  /// 유효한 알림 시각 목록을 반환합니다.
  ///
  /// [lessonStartTime] 수업 시작 시각
  /// [timeBeforeMinutes] 첫 알림을 수업 시작 몇 분 전에 보낼지
  /// [isRepeatEnabled] 반복 알림 사용 여부
  /// [repeatCount] 추가로 보낼 알림 횟수
  /// [now] 현재 시각 (테스트를 위해 제공 가능, 기본값은 DateTime.now())
  static List<DateTime> calculateNotificationTimes({
    required DateTime lessonStartTime,
    required int timeBeforeMinutes,
    required bool isRepeatEnabled,
    required int repeatCount,
    DateTime? now,
  }) {
    final currentTime = now ?? DateTime.now();
    final notificationTimes = <DateTime>[];

    // 1. 첫 번째 알림 시각 계산 (수업 시작 n분 전)
    final firstNotification = lessonStartTime.subtract(Duration(minutes: timeBeforeMinutes));

    // 조건: 현재 시각보다 뒤이고 수업 시작 시각보다 앞일 때만 포함
    if (firstNotification.isAfter(currentTime) && firstNotification.isBefore(lessonStartTime)) {
      notificationTimes.add(firstNotification);
    }

    // 2. 반복 알림 계산 (첫 알림 이후 2분 간격으로 repeatCount만큼)
    if (isRepeatEnabled && repeatCount > 0) {
      for (int i = 1; i <= repeatCount; i++) {
        // 첫 알림으로부터 i * 2분 후
        final nextNotification = firstNotification.add(Duration(minutes: i * 2));

        // 조건: 현재 시각보다 뒤이고 수업 시작 시각보다 앞일 때만 포함
        if (nextNotification.isAfter(currentTime) && nextNotification.isBefore(lessonStartTime)) {
          notificationTimes.add(nextNotification);
        }
      }
    }

    // 시간 순 정렬
    notificationTimes.sort();
    return notificationTimes;
  }

  /// 수업 시작 시각, 사용자 설정(시간 전 분, 반복 여부, 반복 횟수)을 기반으로
  /// 유효한 알림 시각 목록을 슬롯 정보와 함께 반환합니다.
  ///
  /// [lessonStartTime] 수업 시작 시각
  /// [timeBeforeMinutes] 첫 알림을 수업 시작 몇 분 전에 보낼지
  /// [isRepeatEnabled] 반복 알림 사용 여부
  /// [repeatCount] 추가로 보낼 알림 횟수
  /// [now] 현재 시각 (테스트를 위해 제공 가능, 기본값은 DateTime.now())
  static List<Map<String, dynamic>> calculateNotificationTimesWithSlots({
    required DateTime lessonStartTime,
    required int timeBeforeMinutes,
    required bool isRepeatEnabled,
    required int repeatCount,
    DateTime? now,
  }) {
    final currentTime = now ?? DateTime.now();
    final List<Map<String, dynamic>> results = [];

    // 1. 첫 번째 알림 시각 계산
    final firstNotification = lessonStartTime.subtract(Duration(minutes: timeBeforeMinutes));

    // 유효한지 확인 (현재 시각보다 미래이고 수업 시작 전)
    if (firstNotification.isAfter(currentTime) && firstNotification.isBefore(lessonStartTime)) {
      results.add({'time': firstNotification, 'slot': 0});
    }

    // 2. 반복 알림 계산
    if (isRepeatEnabled && repeatCount > 0) {
      for (int i = 1; i <= repeatCount; i++) {
        final nextNotification = firstNotification.add(Duration(minutes: i * 2));

        if (nextNotification.isAfter(currentTime) && nextNotification.isBefore(lessonStartTime)) {
          results.add({'time': nextNotification, 'slot': i});
        }
      }
    }

    return results;
  }

  /// 주간 반복을 고려하여 알림 시각을 계산합니다.
  /// 1. 모든 가능한 슬롯(0 ~ repeatCount)에 대해 후보 시각을 생성합니다.
  /// 2. 수업 시작 시각과 같거나 그 이후인 후보는 제외합니다.
  /// 3. 유효한 후보가 now와 같거나 이미 지났다면 그 슬롯만 다음 주 같은 요일·시각으로 옮깁니다.
  static List<Map<String, dynamic>> calculateWeeklyNotificationTimesWithSlots({
    required DateTime lessonStartTime,
    required int timeBeforeMinutes,
    required bool isRepeatEnabled,
    required int repeatCount,
    DateTime? now,
  }) {
    final currentTime = now ?? DateTime.now();

    // 1. 모든 가능한 슬롯 후보 생성
    final List<Map<String, dynamic>> baseCandidates = [];
    final firstNotification = lessonStartTime.subtract(Duration(minutes: timeBeforeMinutes));
    
    // 기본 슬롯 0
    baseCandidates.add({'time': firstNotification, 'slot': 0});

    // 반복 슬롯들
    if (isRepeatEnabled) {
      for (int i = 1; i <= repeatCount; i++) {
        baseCandidates.add({
          'time': firstNotification.add(Duration(minutes: i * 2)),
          'slot': i,
        });
      }
    }

    final List<Map<String, dynamic>> results = [];

    for (final candidate in baseCandidates) {
      final DateTime candidateTime = candidate['time'];
      final int slot = candidate['slot'];

      // 2. 수업 시작 시각과 같거나 그 이후인 후보는 제외
      if (!candidateTime.isBefore(lessonStartTime)) {
        continue;
      }

      // 3. 유효한 후보 처리
      DateTime finalTime = candidateTime;

      // 후보 시각이 현재 시각(currentTime)보다 작거나 같다면 다음 주로 미룸
      if (!candidateTime.isAfter(currentTime)) {
        finalTime = candidateTime.add(const Duration(days: 7));
      }

      results.add({
        'time': finalTime,
        'slot': slot,
      });
    }

    // 결과물은 시간 순으로 정렬하여 반환
    results.sort((a, b) => a['time'].compareTo(b['time']));
    return results;
  }
}
