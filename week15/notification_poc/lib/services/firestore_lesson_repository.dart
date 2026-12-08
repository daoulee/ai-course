import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/lesson.dart';

/// Firestore를 통해 수업 데이터를 관리하는 저장소입니다.
/// 사용자의 UID를 기반으로 `students/{uid}/lessons/{lessonId}` 경로의 문서를 관리합니다.
class FirestoreLessonRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final String accountUid;

  FirestoreLessonRepository({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
    required this.accountUid,
  })  : _firestore = firestore,
        _auth = auth;

  /// 현재 인증된 사용자의 UID가 repository의 accountUid와 일치하는지 확인합니다.
  void _verifyAuth() {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null || currentUid != accountUid) {
      throw Exception('인증 오류: 계정 UID가 일치하지 않거나 로그인되지 않았습니다.');
    }
  }

  /// Firestore 서버에서 모든 수업 목록을 가져옵니다.
  Future<List<Lesson>> fetchAllLessonsFromServer() async {
    _verifyAuth();
    try {
      final snapshot = await _firestore
          .collection('students')
          .doc(accountUid)
          .collection('lessons')
          .get(const GetOptions(source: Source.server));

      return snapshot.docs.map((doc) {
        final data = doc.data();
        // 문서 ID와 데이터 내부의 id가 일치하는지 검증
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

  /// 새로운 수업을 Firestore에 추가합니다.
  /// 이미 해당 ID의 문서가 존재하면 트랜잭션을 통해 충돌 오류를 발생시킵니다.
  Future<void> createLesson({required Lesson lesson}) async {
    _verifyAuth();

    try {
      await _firestore.runTransaction((transaction) async {
        final docRef = _firestore
            .collection('students')
            .doc(accountUid)
            .collection('lessons')
            .doc(lesson.id);

        final snapshot = await transaction.get(docRef);

        if (snapshot.exists) {
          throw Exception('이미 존재하는 수업 ID입니다: ${lesson.id}');
        }

        transaction.set(docRef, lesson.toMap());
      });
    } on FirebaseException catch (e) {
      throw Exception('Firestore 트랜잭션 실패: ${e.message}');
    } catch (e) {
      throw Exception('수업 생성 중 오류 발생: $e');
    }
  }

  /// 특정 수업을 Firestore에서 삭제합니다.
  Future<void> deleteLesson(String lessonId) async {
    _verifyAuth();

    // 입력값 검증: 빈 문자열, 공백만 있는 경우, 또는 슬래시가 포함된 경우 거부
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
