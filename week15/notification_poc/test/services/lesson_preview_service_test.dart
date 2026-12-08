import 'package:flutter_test/flutter_test.dart';
import 'package:notification_poc/models/lesson.dart';
import 'package:notification_poc/services/lesson_preview_service.dart';

/// Manual Fakes for testing
class FakeLessonStorageAdapter implements LessonStorageAdapter {
  List<Lesson> lessons = [];
  Object? error;

  @override
  Future<List<Lesson>> getLessons() async {
    if (error != null) throw error!;
    return lessons;
  }
}

class FakeLessonServerAdapter implements LessonServerAdapter {
  List<Lesson> lessons = [];
  Object? error;

  @override
  Future<List<Lesson>> fetchAllLessonsFromServer() async {
    if (error != null) throw error!;
    return lessons;
  }
}

void main() {
  late FakeLessonStorageAdapter fakeStorage;
  late FakeLessonServerAdapter fakeServer;
  late LessonPreviewService previewService;

  setUp(() {
    fakeStorage = FakeLessonStorageAdapter();
    fakeServer = FakeLessonServerAdapter();
    previewService = LessonPreviewService(
      localStorage: fakeStorage,
      serverRepo: fakeServer,
    );
  });

  group('LessonPreviewService Tests', () {
    final l1 = Lesson(id: 'L1', name: 'Lesson 1', dayOfWeek: 1, startHour: 9, startMinute: 0, classroom: 'R1', endHour: 10, endMinute: 0);
    final l2 = Lesson(id: 'L2', name: 'Lesson 2', dayOfWeek: 2, startHour: 10, startMinute: 0, classroom: 'R2', endHour: 11, endMinute: 0);
    final s1 = Lesson(id: 'L1', name: 'Lesson 1 Modified', dayOfWeek: 2, startHour: 10, startMinute: 0, classroom: 'R1', endHour: 11, endMinute: 0);

    test('정상 비교: 로컬과 서버 데이터가 일치하는 경우', () async {
      fakeStorage.lessons = [l1];
      fakeServer.lessons = [l1];

      final result = await previewService.previewCompare();

      expect(result.identical.length, 1);
      expect(result.identical[0].id, 'L1');
      expect(result.localOnly.isEmpty, true);
      expect(result.serverOnly.isEmpty, true);
      expect(result.conflicts.isEmpty, true);
    });

    test('정상 비교: 서로 다른 수업이 있는 경우 (충돌 및 차이)', () async {
      final s2 = Lesson(id: 'S2', name: 'Server Only', dayOfWeek: 3, startHour: 12, startMinute: 0, classroom: 'R3', endHour: 13, endMinute: 0);
      
      fakeStorage.lessons = [l1, l2];
      fakeServer.lessons = [s1, s2];

      final result = await previewService.previewCompare();

      expect(result.conflicts.length, 1);
      expect(result.conflicts[0].local.id, 'L1');
      expect(result.conflicts[0].server.id, 'L1');
      expect(result.localOnly.length, 1);
      expect(result.localOnly[0].id, 'L2');
      expect(result.serverOnly.length, 1);
      expect(result.serverOnly[0].id, 'S2');
      expect(result.identical.isEmpty, true);
    });

    test('로컬 읽기 실패 시 예외를 전달한다', () async {
      fakeStorage.error = Exception('LocalStorage Error');
      fakeServer.lessons = [l1];

      expect(() => previewService.previewCompare(), throwsA(isA<Exception>().having((e) => e.toString(), 'message', contains('LocalStorage Error'))));
    });

    test('서버 읽기 실패 시 예외를 전달한다', () async {
      fakeStorage.lessons = [l1];
      fakeServer.error = Exception('Firestore Error');

      expect(() => previewService.previewCompare(), throwsA(isA<Exception>().having((e) => e.toString(), 'message', contains('Firestore Error'))));
    });

    test('중복 ID 오류(compareLessons 내부 발생) 시 예외를 전달한다', () async {
      fakeStorage.lessons = [l1, l1];
      fakeServer.lessons = [];

      expect(() => previewService.previewCompare(), throwsA(isA<ArgumentError>()));
    });
  });
}
