import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:notification_poc/services/storage_service.dart';
import 'package:notification_poc/models/lesson.dart';

void main() {
  group('StorageService Account Isolation Tests', () {
    late SharedPreferences prefs;
    late StorageService storageService;
    const String commonKey = 'lessons_data';

    setUp(() async {
      // Clear SharedPreferences before each test
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      storageService = StorageService(prefs);
    });

    test('Public data remains untouched when using accountUid', () async {
      // 1. Setup common data
      final commonLesson = Lesson(id: 'common1', name: 'Common Lesson', dayOfWeek: 1, startHour: 9, startMinute: 0, classroom: "Room");
      await storageService.saveLessons([commonLesson]);
      
      // Verify common data is actually there
      expect(prefs.getString(commonKey), isNotNull);
      expect(prefs.getString(commonKey), contains('common1'));

      // 2. Use specific account
      final accountService = StorageService(prefs, accountUid: 'user_A');
      final userALesson = Lesson(id: 'userA1', name: 'User A Lesson', dayOfWeek: 1, startHour: 9, startMinute: 0, classroom: "Room");
      await accountService.saveLessons([userALesson]);

      // 3. Verify isolation
      // User A data should be in its own key
      expect(prefs.getString('lessons_data_user_A'), contains('userA1'));
      // Common data should still only have the common lesson
      final commonLessons = await storageService.getLessons();
      expect(commonLessons.length, 1);
      expect(commonLessons.first.id, 'common1');
    });

    test('Different UIDs are strictly isolated from each other', () async {
      final serviceA = StorageService(prefs, accountUid: 'A');
      final serviceB = StorageService(prefs, accountUid: 'B');

      final lessonA = Lesson(id: 'a1', name: 'Lesson A', dayOfWeek: 1, startHour: 9, startMinute: 0, classroom: "Room");
      final lessonB = Lesson(id: 'b1', name: 'Lesson B', dayOfWeek: 1, startHour: 9, startMinute: 0, classroom: "Room");

      await serviceA.saveLessons([lessonA]);
      await serviceB.saveLessons([lessonB]);

      // Check A
      final lessonsA = await serviceA.getLessons();
      expect(lessonsA.length, 1);
      expect(lessonsA.first.id, 'a1');

      // Check B
      final lessonsB = await serviceB.getLessons();
      expect(lessonsB.length, 1);
      expect(lessonsB.first.id, 'b1');

      // Verify no leakage in raw prefs
      expect(prefs.getString('lessons_data_A'), contains('a1'));
      expect(prefs.getString('lessons_data_B'), contains('b1'));
      expect(prefs.getString(commonKey), isNull);
    });

    test('Providing an empty or whitespace accountUid throws ArgumentError', () async {
      final emptyService = StorageService(prefs, accountUid: '');
      final spaceService = StorageService(prefs, accountUid: '   ');

      expect(() => emptyService.getLessons(), throwsArgumentError);
      expect(() => spaceService.saveLessons([]), throwsArgumentError);
    });

    test('Null accountUid uses common key', () async {
      final serviceNull = StorageService(prefs, accountUid: null);
      final lesson = Lesson(id: 'null1', name: 'Null Test', dayOfWeek: 1, startHour: 9, startMinute: 0, classroom: "Room");
      
      await serviceNull.saveLessons([lesson]);
      
      expect(prefs.getString(commonKey), contains('null1'));
      
      final lessons = await serviceNull.getLessons();
      expect(lessons.length, 1);
      expect(lessons.first.id, 'null1');
    });
  });
}
