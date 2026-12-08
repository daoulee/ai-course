import 'package:notification_poc/models/lesson.dart';
import 'package:notification_poc/utils/lesson_comparator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Lesson Comparator Tests', () {
    // Helper to create a basic lesson
    Lesson createLesson(String id, {
      String name = 'Lesson',
      int day = 1,
      int h = 9,
      int m = 0,
      String room = 'Room A',
      int? eh,
      int? em,
    }) {
      return Lesson(
        id: id,
        name: name,
        dayOfWeek: day,
        startHour: h,
        startMinute: m,
        classroom: room,
        endHour: eh,
        endMinute: em,
      );
    }

    test('빈 목록과 한쪽에만 있는 수업', () {
      final List<Lesson> local = [createLesson('L1')];
      final List<Lesson> server = [];

      final result = compareLessons(local, server);

      expect(result.localOnly.length, 1);
      expect(result.localOnly[0].id, 'L1');
      expect(result.serverOnly.isEmpty, true);
      expect(result.identical.isEmpty, true);
      expect(result.conflicts.isEmpty, true);
    });

    test('같은 ID, 같은 데이터', () {
      final l1 = createLesson('L1', name: 'Same');
      final s1 = createLesson('L1', name: 'Same');
      final List<Lesson> local = [l1];
      final List<Lesson> server = [s1];

      final result = compareLessons(local, server);

      expect(result.identical.length, 1);
      expect(result.identical[0].id, 'L1');
      expect(result.localOnly.isEmpty, true);
      expect(result.serverOnly.isEmpty, true);
      expect(result.conflicts.isEmpty, true);
    });

    test('같은 ID, 다른 요일이나 시각 (충돌)', () {
      final l1 = createLesson('L1', day: 1, h: 9);
      final s1 = createLesson('L1', day: 2, h: 10); // Different day & hour
      final List<Lesson> local = [l1];
      final List<Lesson> server = [s1];

      final result = compareLessons(local, server);

      expect(result.conflicts.length, 1);
      expect(result.conflicts[0].local.id, 'L1');
      expect(result.conflicts[0].server.id, 'L1');
      expect(result.conflicts[0].local.dayOfWeek, 1);
      expect(result.conflicts[0].local.startHour, 9);
      expect(result.conflicts[0].server.dayOfWeek, 2);
      expect(result.conflicts[0].server.startHour, 10);
      expect(result.identical.isEmpty, true);
    });

    test('각 목록의 중복 ID (에러 발생)', () {
      // Local duplicate
      final List<Lesson> localDuplicate = [createLesson('L1'), createLesson('L1')];
      final List<Lesson> serverEmpty = [];
      expect(() => compareLessons(localDuplicate, serverEmpty), throwsArgumentError);

      // Server duplicate
      final List<Lesson> localEmpty = [];
      final List<Lesson> serverDuplicate = [createLesson('S1'), createLesson('S1')];
      expect(() => compareLessons(localEmpty, serverDuplicate), throwsArgumentError);
    });

    test('입력 목록이 변경되지 않는지 확인 (불변성)', () {
      final l1 = createLesson('L1');
      final l2 = createLesson('L2');
      final List<Lesson> local = [l1, l2];
      final List<Lesson> server = [createLesson('S1')];

      final localCopy = List<Lesson>.from(local);
      final serverCopy = List<Lesson>.from(server);

      compareLessons(local, server);

      expect(local.length, 2);
      expect(local[0].id, 'L1');
      expect(local[1].id, 'L2');
      expect(local, equals(localCopy));

      expect(server.length, 1);
      expect(server[0].id, 'S1');
      expect(server, equals(serverCopy));
    });

    // New Requirements

    test('양쪽 모두 빈 목록', () {
      final List<Lesson> local = [];
      final List<Lesson> server = [];

      final result = compareLessons(local, server);

      expect(result.localOnly.isEmpty, true);
      expect(result.serverOnly.isEmpty, true);
      expect(result.identical.isEmpty, true);
      expect(result.conflicts.isEmpty, true);
    });

    test('서버에만 수업이 있는 경우', () {
      final List<Lesson> local = [];
      final List<Lesson> server = [createLesson('S1'), createLesson('S2')];

      final result = compareLessons(local, server);

      expect(result.localOnly.isEmpty, true);
      expect(result.serverOnly.length, 2);
      expect(result.serverOnly[0].id, 'S1');
      expect(result.serverOnly[1].id, 'S2');
      expect(result.identical.isEmpty, true);
      expect(result.conflicts.isEmpty, true);
    });

    test('종료 시각만 다른 충돌', () {
      final l1 = createLesson('L1', h: 9, m: 0, eh: 10, em: 0);
      final s1 = createLesson('L1', h: 9, m: 0, eh: 11, em: 0); // Different end time
      final List<Lesson> local = [l1];
      final List<Lesson> server = [s1];

      final result = compareLessons(local, server);

      expect(result.conflicts.length, 1);
      expect(result.conflicts[0].local.id, 'L1');
      expect(result.conflicts[0].server.id, 'L1');
      expect(result.conflicts[0].local.endHour, 10);
      expect(result.conflicts[0].local.endMinute, 0);
      expect(result.conflicts[0].server.endHour, 11);
      expect(result.conflicts[0].server.endMinute, 0);
      expect(result.identical.isEmpty, true);
    });
  });
}
