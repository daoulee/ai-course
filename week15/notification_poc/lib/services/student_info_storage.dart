import 'package:shared_preferences/shared_preferences.dart';

/// 학생 정보를 로컬에 저장하고 관리하는 서비스
class StudentInfoStorage {
  static const String _keyStudentName = 'student_name';
  static const String _keyStudentDept = 'student_dept';
  static const String _keyStudentId = 'student_id';

  final SharedPreferences _prefs;

  StudentInfoStorage(this._prefs);

  /// 학생 정보를 저장합니다.
  Future<void> saveStudentInfo({
    required String name,
    required String dept,
    required String id,
  }) async {
    await _prefs.setString(_keyStudentName, name);
    await _prefs.setString(_keyStudentDept, dept);
    await _prefs.setString(_keyStudentId, id);
  }

  /// 저장된 학생 정보를 가져옵니다.
  /// 값이 없는 경우 빈 문자열을 반환합니다.
  Map<String, String> getStudentInfo() {
    return {
      'name': _prefs.getString(_keyStudentName) ?? '',
      'dept': _prefs.getString(_keyStudentDept) ?? '',
      'id': _prefs.getString(_keyStudentId) ?? '',
    };
  }
}
