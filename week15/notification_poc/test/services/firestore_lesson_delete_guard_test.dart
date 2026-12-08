import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:notification_poc/services/firestore_lesson_repository.dart';

/// 수동 Fake 구현: 외부 라이브러리 없이 noSuchMethod를 사용하여 동작을 모방합니다.

class FakeUser implements User {
  @override
  final String uid;

  FakeUser(this.uid);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeFirebaseAuth implements FirebaseAuth {
  User? _currentUser;

  FakeFirebaseAuth({User? currentUser}) : _currentUser = currentUser;

  @override
  User? get currentUser => _currentUser;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeFirestore implements FirebaseFirestore {
  int collectionCallCount = 0;

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) {
    collectionCallCount++;
    throw Exception('Firestore collection called');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}


class RecordingDocument implements DocumentReference<Map<String, dynamic>> {
  final List<String> calls;
  RecordingDocument(this.calls);

  @override
  Future<void> delete() async {
    calls.add("delete");
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) {
    calls.add("collection:$path");
    return RecordingCollection(calls);
  }

}

class RecordingCollection implements CollectionReference<Map<String, dynamic>> {
  final List<String> calls;
  RecordingCollection(this.calls);

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    calls.add("doc:$path");
    return RecordingDocument(calls);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}











class RecordingFirestore implements FirebaseFirestore {
  final List<String> calls;
  RecordingFirestore(this.calls);
  @override CollectionReference<Map<String, dynamic>> collection(String path) { calls.add("collection:$path"); return RecordingCollection(calls); }
  @override dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  late FirestoreLessonRepository repository;
  late FakeFirestore fakeFirestore;
  late FakeFirebaseAuth fakeAuth;
  final String accountUid = 'test-account-123';

  setUp(() {
    fakeFirestore = FakeFirestore();
    fakeAuth = FakeFirebaseAuth();
  });

  group('FirestoreLessonRepository - deleteLesson Guard Tests (Manual Fakes)', () {
    
    test('should throw exception when user is not logged in', () async {
      // Arrange
      fakeAuth = FakeFirebaseAuth(currentUser: null);
      repository = FirestoreLessonRepository(
        firestore: fakeFirestore,
        auth: fakeAuth,
        accountUid: accountUid,
      );

      // Act & Assert
      await expectLater(
        repository.deleteLesson('valid-id'),
        throwsA(isA<Exception>().having((e) => e.toString(), 'message', contains('인증 오류'))),
      );

      // Verify
      expect(fakeFirestore.collectionCallCount, 0);
    });

    test('should throw exception when UID does not match accountUid', () async {
      // Arrange
      fakeAuth = FakeFirebaseAuth(currentUser: FakeUser('wrong-uid'));
      repository = FirestoreLessonRepository(
        firestore: fakeFirestore,
        auth: fakeAuth,
        accountUid: accountUid,
      );

      // Act & Assert
      await expectLater(
        repository.deleteLesson('valid-id'),
        throwsA(isA<Exception>().having((e) => e.toString(), 'message', contains('인증 오류'))),
      );

      // Verify
      expect(fakeFirestore.collectionCallCount, 0);
    });

    test('should throw exception when lessonId is empty', () async {
      // Arrange
      fakeAuth = FakeFirebaseAuth(currentUser: FakeUser(accountUid));
      repository = FirestoreLessonRepository(
        firestore: fakeFirestore,
        auth: fakeAuth,
        accountUid: accountUid,
      );

      // Act & Assert
      await expectLater(
        repository.deleteLesson(''),
        throwsA(isA<Exception>().having((e) => e.toString(), 'message', contains('유효하지 않은 수업 ID'))),
      );

      // Verify
      expect(fakeFirestore.collectionCallCount, 0);
    });

    test('should throw exception when lessonId is only whitespace', () async {
      // Arrange
      fakeAuth = FakeFirebaseAuth(currentUser: FakeUser(accountUid));
      repository = FirestoreLessonRepository(
        firestore: fakeFirestore,
        auth: fakeAuth,
        accountUid: accountUid,
      );

      // Act & Assert
      await expectLater(
        repository.deleteLesson('   '),
        throwsA(isA<Exception>().having((e) => e.toString(), 'message', contains('유효하지 않은 수업 ID'))),
      );

      // Verify
      expect(fakeFirestore.collectionCallCount, 0);
    });

    test('should throw exception when lessonId contains a slash', () async {
      // Arrange
      fakeAuth = FakeFirebaseAuth(currentUser: FakeUser(accountUid));
      repository = FirestoreLessonRepository(
        firestore: fakeFirestore,
        auth: fakeAuth,
        accountUid: accountUid,
      );

      // Act & Assert
      await expectLater(
        repository.deleteLesson('lesson/id'),
        throwsA(isA<Exception>().having((e) => e.toString(), 'message', contains('유효하지 않은 수업 ID'))),
      );

      // Verify
      expect(fakeFirestore.collectionCallCount, 0);
    });
  });
    test('should propagate exception from FakeFirestore.collection and call it once', () async {
      // Arrange
      fakeAuth = FakeFirebaseAuth(currentUser: FakeUser(accountUid));
      repository = FirestoreLessonRepository(
        firestore: fakeFirestore,
        auth: fakeAuth,
        accountUid: accountUid,
      );

      // Act & Assert
      await expectLater(
        repository.deleteLesson('valid-id'),
        throwsA(isA<Exception>().having((e) => e.toString(), 'message', contains('Firestore collection called'))),
      );

      // Verify
      expect(fakeFirestore.collectionCallCount, 1);
    });


  test("valid deletion uses account and lesson path", () async {
    final calls = <String>[];
    final store = FirestoreLessonRepository(
      firestore: RecordingFirestore(calls),
      auth: FakeFirebaseAuth(currentUser: FakeUser("account-a")),
      accountUid: "account-a",
    );
    await store.deleteLesson("lesson-a");
    expect(calls, ["collection:students", "doc:account-a", "collection:lessons", "doc:lesson-a", "delete"]);
  });

}
