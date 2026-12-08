import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:notification_poc/services/notification_id_store.dart';
import 'dart:convert';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NotificationIdStore Advanced Tests', () {
    Future<void> clearPrefs() async {
      SharedPreferences.setMockInitialValues({});
    }

    test('Concurrent Allocation: Multiple accounts assigning IDs simultaneously should not collide', () async {
      await clearPrefs();
      final prefs = await SharedPreferences.getInstance();
      
      final storeA = NotificationIdStore(prefs, accountUid: 'acc_a');
      final storeB = NotificationIdStore(prefs, accountUid: 'acc_b');
      final storeC = NotificationIdStore(prefs, accountUid: 'acc_c');

      // Simulate concurrent requests using Future.wait
      final results = await Future.wait([
        storeA.getOrCreateNotificationId('lesson_a'),
        storeB.getOrCreateNotificationId('lesson_b'),
        storeC.getOrCreateNotificationId('lesson_c'),
        storeA.getOrCreateNotificationId('lesson_d'),
      ]);

      // Check for duplicates
      final uniqueResults = results.toSet();
      expect(uniqueResults.length, equals(results.length), reason: 'IDs must be unique even under concurrent requests');
      
      // Check if they are incrementing (since they started from 0)
      expect(results.contains(1), isTrue);
      expect(results.contains(4), isTrue);
    });

    test('Upgrade Scenario: Transition from legacy mapping-only to global counter', () async {
      await clearPrefs();
      final prefs = await SharedPreferences.getInstance();
      
      // 1. Simulate legacy state: Account A has mappings, but NO global counter exists
      const legacyLessonId = 'legacy_lesson';
      const legacyId = 50;
      await prefs.setString('noti_map_acc_a', json.encode({legacyLessonId: legacyId}));
      
      // Verify global counter is indeed null/0 initially
      expect(prefs.getInt('noti_global_max_id'), isNull);

      // 2. Initialize new store (Upgraded environment)
      final store = NotificationIdStore(prefs, accountUid: 'acc_a');

      // 3. Request new ID
      // The logic should detect that 50 is the highest existing ID and start from 51
      final newId = await store.getOrCreateNotificationId('new_lesson');
      
      expect(newId, greaterThan(legacyId), reason: 'New ID must be greater than existing legacy IDs to prevent collision');
      expect(newId, equals(51));
      
      // 4. Ensure global counter is now set
      expect(prefs.getInt('noti_global_max_id'), equals(51));
    });

    test('Removal Safety: Deleting mapping should not reuse the ID (Global Counter preservation)', () async {
      await clearPrefs();
      final prefs = await SharedPreferences.getInstance();
      final store = NotificationIdStore(prefs);
      const lessonId = 'temporary_lesson';

      final id1 = await store.getOrCreateNotificationId(lessonId);
      expect(id1, equals(1));

      // Remove the mapping
      await store.removeNotificationIdMapping(lessonId);

      // Assign a new ID
      final id2 = await store.getOrCreateNotificationId('another_lesson');

      // id2 should be 2, not 1, because the global counter was not decremented
      expect(id2, equals(2), reason: 'ID should not be reused immediately after deletion to ensure safety');
      expect(id2, isNot(equals(id1)));
    });
  });
    test('Cross-account Isolation: New account should get a unique ID even if another account has legacy IDs', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      
      // 1. Initial state: Account A has a legacy mapping with ID 1
      await prefs.setString('noti_map_acc_a', json.encode({'old': 1}));
      
      // 2. Initialize store for account B
      final storeB = NotificationIdStore(prefs, accountUid: 'acc_b');
      
      // 3. Get a new ID for acc_b
      final newIdB = await storeB.getOrCreateNotificationId('new_lesson_b');
      
      // 4. Verify: newIdB should be 2 (since 1 was the max ID in the system) and definitely not 1
      expect(newIdB, isNot(equals(1)), reason: 'Account B should not receive an ID already used by Account A');
      expect(newIdB, equals(2), reason: 'New ID should be incremented from the highest legacy ID found');
    });

}
