import 'package:notification_poc/services/firestore_lesson_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notification_poc/screens/all_lessons_screen.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:notification_poc/models/lesson.dart';
import 'package:notification_poc/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Mockito 없이 직접 구현한 FakeStorageService
// 모든 추상 메서드를 구현하여 컴파일 에러를 방지합니다.
class FakeStorageService extends StorageService {
  List<Lesson> lessons = [];
  final SharedPreferences prefs;
  bool failDelete = false;

  // StorageService는 SharedPreferences를 인자로 받으므로 이를 super로 전달합니다.
  FakeStorageService(this.prefs) : super(prefs);

  @override
  Future<List<Lesson>> getLessons() async {
    return lessons;
  }

  @override
  Future<void> saveLessons(List<Lesson> lessons) async {
    this.lessons = lessons;
  }

  @override
  Future<void> deleteLessonById(String id) async {
    if (failDelete) {
      throw Exception('삭제 실패 재현');
    }
    lessons.removeWhere((l) => l.id == id);
  }
}

void main() {
  late FakeStorageService fakeStorage;
  late SharedPreferences prefs;

  setUp(() async {
    // SharedPreferences 초기화 (테스트용)
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    fakeStorage = FakeStorageService(prefs);
  });

  // 테스트용 더미 데이터
  final List<Lesson> dummyLessons = [
    Lesson(id: '1', name: '월요일 1교시', dayOfWeek: 1, startHour: 9, startMinute: 0, classroom: 'A1'),
    Lesson(id: '2', name: '월요일 2교시', dayOfWeek: 1, startHour: 10, startMinute: 30, classroom: 'A2'),
    Lesson(id: '3', name: '화요일 수업', dayOfWeek: 2, startHour: 14, startMinute: 0, classroom: 'B1'),
    Lesson(id: '4', name: '목요일 늦은 수업', dayOfWeek: 4, startHour: 16, startMinute: 0, classroom: 'C1'),
    Lesson(id: '5', name: '월요일 0시 수업', dayOfWeek: 1, startHour: 0, startMinute: 0, classroom: 'D1'), // 정렬 테스트용
  ];

  group('AllLessonsScreen 요일 선택 기능 테스트', () {
    testWidgets('1. 시간표 모드에서 선택한 요일의 수업만 표시된다.', (WidgetTester tester) async {
      fakeStorage.lessons = dummyLessons;

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: AllLessonsScreen(
            storageService: LocalLessonRepository(fakeStorage),
            showAppBar: false, // 시간표 모드
          ),
        ),
      ));

      await tester.pumpAndSettle();

      // 월요일(1) 칩을 클릭하여 해당 요일로 이동
      await tester.tap(find.descendant(of: find.byType(ChoiceChip), matching: find.text('월')));
      await tester.pumpAndSettle();

      // 월요일 수업들은 존재해야 함
      expect(find.text('월요일 1교시'), findsOneWidget);
      expect(find.text('월요일 2교시'), findsOneWidget);
      expect(find.text('월요일 0시 수업'), findsOneWidget);
      
      // 화요일 수업은 나타나지 않아야 함
      expect(find.text('화요일 수업'), findsNothing);
    });

    testWidgets('2. 같은 요일의 수업이 시작 시각 순서로 표시된다.', (WidgetTester tester) async {
      fakeStorage.lessons = dummyLessons;

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: AllLessonsScreen(
            storageService: LocalLessonRepository(fakeStorage),
            showAppBar: false,
          ),
        ),
      ));

      await tester.pumpAndSettle();

      // 월요일(1) 선택
      await tester.tap(find.descendant(of: find.byType(ChoiceChip), matching: find.text('월')));
      await tester.pumpAndSettle();

      // 정렬 검증: 월요일 수업들이 시간순으로 나열되어 있는지 확인
      // 시간순: 00:00(월요일 0시 수업) -> 09:00(월요일 1교시) -> 10:30(월요일 2교시)
      
      // ListView 내의 아이템 텍스트 순서를 확인하기 위해 
      // ListTile들이 담긴 컨텐츠를 찾아 인덱스를 확인합니다.
      final listFinder = find.byType(ListView);
      expect(listFinder, findsOneWidget);

      // 단순히 존재여부뿐만 아니라 정렬 상태를 확인하기 위해 
      // ListView의 자식 요소들(ListTile)을 찾습니다.
      final tiles = tester.widgetList<ListTile>(find.byType(ListTile));
      final tileNames = tiles.map((tile) => (tile.title as Text).data).toList();

      expect(tileNames, containsAll(['월요일 0시 수업', '월요일 1교시', '월요일 2교시']));
      
      // 인덱스를 통한 순서 검증
      expect(tileNames.indexOf('월요일 0시 수업'), lessThan(tileNames.indexOf('월요일 1교시')));
      expect(tileNames.indexOf('월요일 1교시'), lessThan(tileNames.indexOf('월요일 2교시')));
    });

    testWidgets('3. 수업이 없는 요일에도 요일 선택 버튼과 빈 목록 안내가 보인다.', (WidgetTester tester) async {
      fakeStorage.lessons = dummyLessons;

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: AllLessonsScreen(
            storageService: LocalLessonRepository(fakeStorage),
            showAppBar: false,
          ),
        ),
      ));

      await tester.pumpAndSettle();

      // 수업이 없는 토요일(6) 탭
      await tester.tap(find.text('토'));
      await tester.pumpAndSettle();

      // 요일 선택 버튼(ChoiceChip)은 여전히 있어야 함
      expect(find.text('토'), findsOneWidget);
      // 빈 목록 안내 메시지 확인
      expect(find.text('등록된 수업이 없습니다.'), findsOneWidget);
    });

    testWidgets('4. 관리 모드(showAppBar: true)에서 모든 수업이 표시되고 요일 선택기가 숨겨진다.', (WidgetTester tester) async {
      fakeStorage.lessons = dummyLessons;

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: AllLessonsScreen(
            storageService: LocalLessonRepository(fakeStorage),
            showAppBar: true, // 관리 모드
          ),
        ),
      ));

      await tester.pumpAndSettle();

      // 1. dummyLessons의 모든 수업(5개)이 표시되는지 확인
      for (final lesson in dummyLessons) {
        expect(find.text(lesson.name), findsOneWidget);
      }

      // 2. 요일 선택기(ChoiceChip)가 표시되지 않는지 확인
      expect(find.byType(ChoiceChip), findsNothing);
    });

    testWidgets('5. 삭제 실패 시 수업이 남아있고 에러 SnackBar가 보인다.', (WidgetTester tester) async {
      final lesson = Lesson(id: '99', name: '삭제 실패 테스트 수업', dayOfWeek: 1, startHour: 13, startMinute: 0, classroom: 'Z9');
      fakeStorage.lessons = [lesson];
      fakeStorage.failDelete = true;
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: AllLessonsScreen(storageService: LocalLessonRepository(fakeStorage), showAppBar: true))));
      await tester.pumpAndSettle();
      expect(find.text('삭제 실패 테스트 수업'), findsOneWidget);
      await tester.tap(find.byIcon(LucideIcons.trash2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('삭제'));
      await tester.pumpAndSettle();
      expect(find.text('삭제 실패 테스트 수업'), findsOneWidget);
      expect(find.textContaining('삭제 실패 재현'), findsOneWidget);
    });

    testWidgets('6. 수업 삭제 시 onCancelLessonNotification이 호출되고 목록에서 제거된다.', (WidgetTester tester) async {
      // 1. 준비: ID '99'인 수업과 콜백 함수
      final targetId = '99';
      final targetLesson = Lesson(id: targetId, name: '삭제 대상 수업', dayOfWeek: 1, startHour: 10, startMinute: 0, classroom: 'A1');
      fakeStorage.lessons = [targetLesson];
      
      String? calledLessonId;
      int callCount = 0;
      final onCancelLessonNotification = (String id) async {
        callCount++;
        calledLessonId = id;
      };

      // 2. 위젯 렌더링
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: AllLessonsScreen(
            storageService: LocalLessonRepository(fakeStorage),
            showAppBar: true,
            onCancelLessonNotification: onCancelLessonNotification,
          ),
        ),
      ));
      await tester.pumpAndSettle();

      // 3. 삭제 프로세스 수행
      expect(find.text('삭제 대상 수업'), findsOneWidget);
      await tester.tap(find.byIcon(LucideIcons.trash2));
      await tester.pumpAndSettle();

      // 확인 다이얼로그에서 '삭제' 클릭
      final confirmButton = find.text('삭제');
      expect(confirmButton, findsOneWidget);
      await tester.tap(confirmButton);
      await tester.pumpAndSettle();

      // 4. 검증
      // 4-1. 콜백이 정확한 ID로 1회 호출되었는지
      expect(callCount, 1);
      expect(calledLessonId, targetId);

      // 4-2. 목록에서 수업이 사라졌는지
      expect(find.text('삭제 대상 수업'), findsNothing);
    });

  });
}
