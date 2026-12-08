import 'package:shared_preferences/shared_preferences.dart';

class LegacyAccountMigration {
  /// 기존 기기의 lessons_data를 지정된 대상 UID의 저장소로 복사합니다.
  /// 대상 UID용 데이터가 이미 존재하는 경우에는 덮어쓰지 않습니다.
  static Future<void> migrateLessonsToAccount(
    SharedPreferences prefs,
    String targetUid,
  ) async {
    if (targetUid.trim().isEmpty) {
      throw ArgumentError("targetUid cannot be empty or whitespace.");
    }

    const String legacyKey = 'lessons_data';
    final String targetKey = 'lessons_data_$targetUid';

    // 1. 대상 키에 이미 데이터가 있는지 확인 (이미 있으면 덮어쓰지 않음)
    if (prefs.containsKey(targetKey)) {
      return;
    }

    // 2. 기존 레거시 데이터 가져오기
    final String? legacyJson = prefs.getString(legacyKey);
    if (legacyJson == null) {
      return;
    }

    // 3. 데이터 복사 (기존 키는 제거하지 않음)
    final bool success = await prefs.setString(targetKey, legacyJson);
    if (!success) {
      throw Exception("Failed to migrate lessons data.");
    }
  }
}
