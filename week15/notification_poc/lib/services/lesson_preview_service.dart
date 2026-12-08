import 'package:notification_poc/models/lesson.dart';
import 'package:notification_poc/utils/lesson_comparator.dart';

/// 로컬과 서버의 수업 목록을 비교하여 미리보기 결과를 제공하는 서비스입니다.
class LessonPreviewService {
  /// 테스트를 위해 추상화된 인터페이스를 사용합니다.
  final LessonStorageAdapter localStorage;
  final LessonServerAdapter serverRepo;

  LessonPreviewService({
    required this.localStorage,
    required this.serverRepo,
  });

  /// 로컬 스토리지와 서버(Firestore)의 수업 목록을 가져와 비교합니다.
  /// 
  /// [returns] [LessonComparisonResult] 비교된 결과.
  /// [throws] 
  /// - 로컬 읽기 실패 시 발생한 예외를 그대로 전달합니다.
  /// - 서버 읽기 실패 시 발생한 예외를 그대로 전달합니다.
  /// - 어느 한 쪽 목록 내에 중복된 ID가 있으면 [ArgumentError]를 전달합니다.
  Future<LessonComparisonResult> previewCompare() async {
    final localLessons = await localStorage.getLessons();
    final serverLessons = await serverRepo.fetchAllLessonsFromServer();

    return compareLessons(localLessons, serverLessons);
  }
}

/// 실제 구현체와의 연결을 위한 인터페이스
abstract class LessonStorageAdapter {
  Future<List<Lesson>> getLessons();
}

abstract class LessonServerAdapter {
  Future<List<Lesson>> fetchAllLessonsFromServer();
}
