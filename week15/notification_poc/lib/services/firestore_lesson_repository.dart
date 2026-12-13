import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/lesson.dart';
import 'storage_service.dart';

/// 추상 인터페이스를 정의하여 UI가 로컬/서버 저장소에 의존하지 않게 합니다.
abstract class ILessonRepository {
  Future<List<Lesson>> getLessons();
  Future<void> saveLesson(Lesson lesson);
  Future<void> deleteLesson(String lessonId);
}

/// 로컬 구현 (SharedPreferences 사용)
class LocalLessonRepository implements ILessonRepository {
  final StorageService _storageService;

  LocalLessonRepository(this._storageService);

  @override
  Future<List<Lesson>> getLessons() async => _storageService.getLessons();

  @override
  Future<void> saveLesson(Lesson lesson) async {
    final currentLessons = [...await _storageService.getLessons()];
    final index = currentLessons.indexWhere((l) => l.id == lesson.id);
    if (index != -1) {
      currentLessons[index] = lesson;
    } else {
      currentLessons.add(lesson);
    }
    await _storageService.saveLessons(currentLessons);
  }

  @override
  Future<void> deleteLesson(String lessonId) async =>
      _storageService.deleteLessonById(lessonId);
}

/// 서버 구현 (Firestore 사용)
class FirestoreLessonRepository implements ILessonRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final String accountUid;

  FirestoreLessonRepository({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
    required this.accountUid,
  })  : _firestore = firestore,
        _auth = auth;

  void _verifyAuth() {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null || currentUid != accountUid) {
      throw Exception('인증 오류: 계정 UID가 일치하지 않거나 로그인되지 않았습니다.');
    }
  }

  @override
  Future<List<Lesson>> getLessons() async {
    _verifyAuth();
    try {
      final snapshot = await _firestore
          .collection('students')
          .doc(accountUid)
          .collection('lessons')
          .get(const GetOptions(source: Source.server));

      return snapshot.docs.map((doc) {
        final data = doc.data();
        if (data['id'] != doc.id) {
          throw FormatException('문서 ID와 데이터 내 ID가 일치하지 않습니다: ${doc.id}');
        }
        return Lesson.fromMap(data);
      }).toList();
    } on FirebaseException catch (e) {
      throw Exception('Firestore 읽기 실패: ${e.message}');
    } catch (e) {
      throw Exception('수업 목록 복원 중 오류 발생: $e');
    }
  }

  @override
  Future<void> saveLesson(Lesson lesson) async {
    _verifyAuth();
    try {
      await _firestore.runTransaction((transaction) async {
        final docRef = _firestore
            .collection('students')
            .doc(accountUid)
            .collection('lessons')
            .doc(lesson.id);

        transaction.set(docRef, lesson.toMap());
      });
    } on FirebaseException catch (e) {
      throw Exception('Firestore 저장 실패: ${e.message}');
    } catch (e) {
      throw Exception('수업 저장 중 오류 발생: $e');
    }
  }

  @override
  Future<void> deleteLesson(String lessonId) async {
    _verifyAuth();
    if (lessonId.isEmpty || lessonId.trim().isEmpty || lessonId.contains('/')) {
      throw Exception('유효하지 않은 수업 ID입니다.');
    }

    try {
      await _firestore
          .collection('students')
          .doc(accountUid)
          .collection('lessons')
          .doc(lessonId)
          .delete();
    } on FirebaseException catch (e) {
      throw Exception('Firestore 삭제 실패: ${e.message}');
    } catch (e) {
      throw Exception('수업 삭제 중 오류 발생: $e');
    }
  }
}
