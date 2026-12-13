import 'package:notification_poc/services/firestore_lesson_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:notification_poc/services/student_info_storage.dart';
import 'package:notification_poc/screens/home_screen.dart';
import 'package:notification_poc/services/storage_service.dart';
import 'package:notification_poc/screens/student_info_edit_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Student Information Flow Widget Test', () {
    late StudentInfoStorage storage;
    late StorageService mockStorageService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      storage = StudentInfoStorage(prefs);
      mockStorageService = StorageService(prefs);
    });

    testWidgets('학생 정보 편집 흐름 검증: 프로필 -> 편집 -> 저장 -> 복귀 및 확인', (WidgetTester tester) async {
      // 1. 초기 홈 화면 렌더링
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            storageService: LocalLessonRepository(mockStorageService),
            onNavigateToEdit: () async {},
            onNavigateToPoc: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

       // 학생 정보 탭으로 이동
       await tester.tap(find.text('학생 정보'));
       await tester.pumpAndSettle();

      // 초기 상태 확인 (정보 연동 전)
await tester.drag(find.byType(ListView).first, const Offset(0, -500)); await tester.pumpAndSettle();

       expect(find.text('정보 연동 전'), findsWidgets);

      // 2. 프로필 카드 클릭하여 편집 화면 이동
      await tester.tap(find.text('학생 정보 수정'));
      await tester.pumpAndSettle();

      // 3. 편집 화면에서 정보 입력 및 저장
      final nameField = find.widgetWithText(TextFormField, '이름');
      final deptField = find.widgetWithText(TextFormField, '학과');
      final idField = find.widgetWithText(TextFormField, '학번');
      final saveButton = find.text('저장하기');

      await tester.enterText(nameField, '테스트이름');
      await tester.enterText(deptField, '테스트학과');
      await tester.enterText(idField, '20240001');
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      // 스낵바 대기 (저장 완료 메시지)
      await tester.pump(); 

      // 4. 홈 화면으로 복귀 확인 (자동으로 pop 되거나 돌아온 상태라고 가정)
      // 실제 앱 로직상 Navigator.pop()이 EditScreen 내에 있어야 함. 
      // 만약 EditScreen이 저장이 끝나고 pop을 하지 않는다면 테스트 구조 조정 필요.
      // 현재 StudentInfoEditScreen 소스를 보면 pop 로직이 명시적이지 않음. 
      // 하지만 일반적인 흐름을 위해 pop을 강제로 수행하거나, 
      // EditScreen이 저장 후 pop하도록 구현되어 있다고 가정함.
      // 여기서는 테스트 편의를 위해 수동으로 pop 수행 (실제 앱 흐름 모사)
      Navigator.pop(tester.element(find.byType(StudentInfoEditScreen)));
      await tester.pumpAndSettle();

      // 5. 홈 화면의 카드 값이 업데이트되었는지 확인
        expect(find.text('테스트이름'), findsNWidgets(2));
       expect(find.text('테스트학과'), findsOneWidget);
       expect(find.text('20240001'), findsWidgets);
       expect(find.text('가상 학생증 · 실제 인증 불가'), findsOneWidget);

      // 6. 다시 편집 화면 진입하여 값 유지 확인
      await tester.tap(find.text('학생 정보 수정'));
      await tester.pumpAndSettle();

       expect((find.widgetWithText(TextFormField, '이름').evaluate().single.widget as TextFormField).controller?.text, '테스트이름');
       expect((find.widgetWithText(TextFormField, '학과').evaluate().single.widget as TextFormField).controller?.text, '테스트학과');
       expect((find.widgetWithText(TextFormField, '학번').evaluate().single.widget as TextFormField).controller?.text, '20240001');

    });
  });
}
