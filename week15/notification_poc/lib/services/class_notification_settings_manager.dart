import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// 알림 설정 데이터 모델
class NotificationSettings {
  final int timeBeforeMinutes;
  final bool isRepeatEnabled;
  final int repeatCount;

  NotificationSettings({
    required this.timeBeforeMinutes,
    required this.isRepeatEnabled,
    required this.repeatCount,
  });

  /// JSON Map을 모델로 변환합니다.
  /// 필드 타입이나 값의 조합이 하나라도 조건에 맞지 않으면 전체를 기본값으로 반환합니다.
  factory NotificationSettings.fromJson(Map<String, dynamic> json, NotificationSettings defaultValue) {
    try {
      // 1. 데이터 타입 및 값 추출
      final dynamic rawTime = json['timeBeforeMinutes'];
      final dynamic rawRepeatEnabled = json['isRepeatEnabled'];
      final dynamic rawRepeatCount = json['repeatCount'];

      // 타입 검증: 하나라도 타입이 다르면 전체 기본값 반환
      if (rawTime is! int || rawRepeatEnabled is! bool || rawRepeatCount is! int) {
        return defaultValue;
      }

      final int time = rawTime;
      final bool repeatEnabled = rawRepeatEnabled;
      final int count = rawRepeatCount;

      // 2. 논리적 유효성 검사 (조건 미달 시 전체 기본값 반환)
      
      // [조건 1] 첫 알림 시점은 양의 정수여야 함
      if (time <= 0) return defaultValue;

      // [조건 2] 반복 설정에 따른 횟수 검사
      if (repeatEnabled) {
        // 반복이 켜져 있으면 추가 횟수는 1~3회여야 함
        if (count < 1 || count > 3) return defaultValue;
      } else {
        // 반복이 꺼져 있으면 추가 횟수는 0이어야 함
        if (count != 0) return defaultValue;
      }

      return NotificationSettings(
        timeBeforeMinutes: time,
        isRepeatEnabled: repeatEnabled,
        repeatCount: count,
      );
    } catch (e) {
      // 파싱 에러 등 예상치 못한 오류 시 기본값 반환
      return defaultValue;
    }
  }

  /// 모델을 JSON Map으로 변환합니다.
  Map<String, dynamic> toJson() {
    return {
      'timeBeforeMinutes': timeBeforeMinutes,
      'isRepeatEnabled': isRepeatEnabled,
      'repeatCount': repeatCount,
    };
  }

  @override
  String toString() {
    return 'NotificationSettings(time: $timeBeforeMinutes min before, repeat: $isRepeatEnabled, count: $repeatCount)';
  }
}

/// UID별로 JSON화된 알림 설정을 관리하는 클래스입니다.
class ClassNotificationSettingsManager {
  final SharedPreferences _prefs;

  // 기본값 상수
  static const int _defaultTimeBeforeMinutes = 10;
  static const bool _defaultRepeatEnabled = false;
  static const int _defaultRepeatCount = 0;

  ClassNotificationSettingsManager(this._prefs);

  /// 기본 설정 객체를 생성합니다.
  NotificationSettings _getDefaultSettings() {
    return NotificationSettings(
      timeBeforeMinutes: _defaultTimeBeforeMinutes,
      isRepeatEnabled: _defaultRepeatEnabled,
      repeatCount: _defaultRepeatCount,
    );
  }

  /// 특정 사용자의 설정 저장 키를 생성합니다.
  String _getStorageKey(String uid) => 'notification_settings_$uid';

  /// 특정 사용자의 알림 설정 정보를 저장합니다.
  /// [timeBeforeMinutes]: 알림 시점 (0 이하이면 저장하지 않고 false 반환)
  /// [isRepeatEnabled]: 반복 알림 여부
  /// [repeatCount]: 반복 횟수 (켜져 있을 시 1~3회, 꺼져 있을 시 0회)
  /// 반환값: 저장 성공 여부
  Future<bool> saveSettings({
    required String uid,
    required int timeBeforeMinutes,
    required bool isRepeatEnabled,
    required int repeatCount,
  }) async {
    // 1. 저장 시점에 첫 알림 시점이 0 이하이면 저장하지 않고 false 반환
    if (timeBeforeMinutes <= 0) {
      return false;
    }

    // 2. 저장 시에도 데이터 무결성 규칙을 준수 (반복 설정에 따른 횟수 조정)
    int validRepeatCount = 0;
    if (isRepeatEnabled) {
      validRepeatCount = repeatCount.clamp(1, 3);
    }

    final settings = NotificationSettings(
      timeBeforeMinutes: timeBeforeMinutes,
      isRepeatEnabled: isRepeatEnabled,
      repeatCount: validRepeatCount,
    );

    final String jsonString = jsonEncode(settings.toJson());
    return await _prefs.setString(_getStorageKey(uid), jsonString);
  }

  /// 특정 사용자의 알림 설정 정보를 불러옵니다.
  /// 값이 없거나 형식이 잘못된 경우(조건 위반 포함) 기본값을 반환합니다.
  NotificationSettings getSettings(String uid) {
    final String? jsonString = _prefs.getString(_getStorageKey(uid));
    final defaultValue = _getDefaultSettings();

    if (jsonString == null || jsonString.isEmpty) {
      return defaultValue;
    }

    try {
      final Map<String, dynamic> jsonMap = jsonDecode(jsonString) as Map<String, dynamic>;
      // fromJson 내부에서 엄격한 유효성 검사를 수행하여 조건 미달 시 defaultValue 반환
      return NotificationSettings.fromJson(jsonMap, defaultValue);
    } catch (e) {
      return defaultValue;
    }
  }
}
