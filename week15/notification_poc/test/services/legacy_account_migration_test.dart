import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:notification_poc/services/legacy_account_migration.dart';

void main() {
  group('LegacyAccountMigration Tests', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    test('Should copy lessons_data to target key if target is empty', () async {
      const String legacyKey = 'lessons_data';
      const String targetUid = 'test_user';
      const String targetKey = 'lessons_data_test_user';
      const String testData = '[{"id":"1","name":"Test Lesson"}]';

      await prefs.setString(legacyKey, testData);

      await LegacyAccountMigration.migrateLessonsToAccount(prefs, targetUid);

      expect(prefs.getString(targetKey), testData);
      expect(prefs.getString(legacyKey), testData); // Original preserved
    });

    test('Should NOT overwrite if target key already exists', () async {
      const String legacyKey = 'lessons_data';
      const String targetUid = 'test_user';
      const String targetKey = 'lessons_data_test_user';
      const String legacyData = '[{"id":"old"}]';
      const String existingTargetData = '[{"id":"existing"}]';

      await prefs.setString(legacyKey, legacyData);
      await prefs.setString(targetKey, existingTargetData);

      await LegacyAccountMigration.migrateLessonsToAccount(prefs, targetUid);

      expect(prefs.getString(targetKey), existingTargetData);
      expect(prefs.getString(legacyKey), legacyData);
    });

    test('Should do nothing if legacy data does not exist', () async {
      const String targetUid = 'test_user';
      const String targetKey = 'lessons_data_test_user';

      await LegacyAccountMigration.migrateLessonsToAccount(prefs, targetUid);

      expect(prefs.containsKey(targetKey), isFalse);
    });

    test('Should throw ArgumentError if targetUid is empty or whitespace', () async {
      expect(
        () => LegacyAccountMigration.migrateLessonsToAccount(prefs, ''),
        throwsArgumentError,
      );
      expect(
        () => LegacyAccountMigration.migrateLessonsToAccount(prefs, '   '),
        throwsArgumentError,
      );
    });
  });
}
