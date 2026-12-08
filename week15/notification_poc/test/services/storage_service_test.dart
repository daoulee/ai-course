import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:notification_poc/models/lesson.dart';
import 'package:notification_poc/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('StorageService Migration Tests', () {
    late StorageService service;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      service = StorageService(prefs);
    });

    testWidgets('기존 수업과 종료 시각이 있는 새 수업을 저장하고 복원한다', (WidgetTester tester) async {
      // 1. 초기 상태 설정: 종료 시각 필드가 없는 레거시 데이터 준비
      final legacyData = [
        {
          'id': 'legacy-id-1',
          'name': '옛날 수업',
          'dayOfWeek': 1,
          'startHour': 9,
          'startMinute': 0,
          'classroom': 'Old Room',
        }
      ];

      // SharedPreferences에 레거시 데이터 주입
      await prefs.setString('lessons_data', jsonEncode(legacyData));

      // 2. 기존 데이터 읽기 및 마이그레이션 확인
      final initialLessons = await service.getLessons();
      expect(initialLessons.length, 1);
      expect(initialLessons.first.name, '옛날 수업');
      expect(initialLessons.first.endHour, isNull);
      expect(initialLessons.first.endMinute, isNull);

      // 3. 종료 시각이 포함된 새 수업 추가
      final newLesson = Lesson(
        id: 'new-id-2',
        name: '새로운 수업',
        dayOfWeek: 2,
        startHour: 13,
        startMinute: 0,
        classroom: 'New Room',
        endHour: 14,
        endMinute: 30,
      );

      final updatedList = [...initialLessons, newLesson];
      await service.saveLessons(updatedList);

      // 4. 저장 후 다시 읽어 데이터 무결성 검증
      final finalLessons = await service.getLessons();
      expect(finalLessons.length, 2);

      // 기존 수업 검증 (필드 유지 및 종료시각 null 확인)
      final oldLesson = finalLessons.firstWhere((l) => l.id == 'legacy-id-1');
      expect(oldLesson.name, '옛날 수업');
      expect(oldLesson.dayOfWeek, 1);
      expect(oldLesson.startHour, 9);
      expect(oldLesson.startMinute, 0);
      expect(oldLesson.classroom, 'Old Room');
      expect(oldLesson.endHour, isNull);
      expect(oldLesson.endMinute, isNull);

      // 새 수업 검증 (종료 시각 일치 확인)
      final newLessonFetched = finalLessons.firstWhere((l) => l.id == 'new-id-2');
      expect(newLessonFetched.name, '새로운 수업');
      expect(newLessonFetched.endHour, 14);
      expect(newLessonFetched.endMinute, 30);
    });
  });
}
