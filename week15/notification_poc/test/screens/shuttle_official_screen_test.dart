import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:notification_poc/screens/shuttle_official_screen.dart';

// Mock for url_launcher
class MockUrlLauncher extends UrlLauncherPlatform with Fake {
  bool shouldReturnSuccess = true;
  int launchCount = 0;
  String? lastUrl;
  LaunchOptions? lastOptions;

  @override
  Future<bool> canLaunchUrl(Uri url) async => true;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    launchCount++;
    lastUrl = url;
    lastOptions = options;
    return shouldReturnSuccess;
  }
}

void main() {
  late MockUrlLauncher mockLauncher;
  const String shuttleUrl = 'https://www.daelim.ac.kr/cms/FrCon/index.do?MENU_ID=460';

  setUp(() {
    mockLauncher = MockUrlLauncher();
    UrlLauncherPlatform.instance = mockLauncher;
  });

  group('ShuttleOfficialScreen Tests', () {
    testWidgets('공식 출발 시각을 방향별로 표시한다', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MaterialApp(home: ShuttleOfficialScreen()));

      expect(find.textContaining('예시 데이터'), findsNothing);
      expect(find.text('안양역 → 학교'), findsOneWidget);
      expect(find.textContaining('08:10~11:00'), findsOneWidget);
      expect(find.text('학교 → 안양역'), findsOneWidget);
      expect(find.textContaining('21:00, 21:30, 22:00, 22:30'), findsOneWidget);
      expect(find.text('범계역 → 학교'), findsOneWidget);
      expect(find.textContaining('08:15, 08:30, 09:00'), findsOneWidget);
      expect(find.text('학교 → 범계역'), findsOneWidget);
      expect(find.textContaining('08:45, 09:15, 09:45, 10:15'), findsOneWidget);

      final operatingDays = find.textContaining('공휴일과 방학 기간 운휴');
      await tester.ensureVisible(operatingDays);
      await tester.pumpAndSettle();
      expect(operatingDays.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('공식 페이지 열기 버튼 클릭 시 올바른 URL과 설정으로 브라우저를 열어야 한다', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: ShuttleOfficialScreen()));

      final openButton = find.text('공식 페이지 열기');
      expect(openButton, findsOneWidget);
      await tester.tap(openButton);
      await tester.pumpAndSettle();

      expect(mockLauncher.launchCount, 1);
      expect(mockLauncher.lastUrl, shuttleUrl);
      expect(mockLauncher.lastOptions?.mode, PreferredLaunchMode.externalApplication);
      expect(find.text('페이지를 열 수 없습니다'), findsNothing);
    });

    testWidgets('브라우저 열기 실패 시 다이얼로그가 나타나고 주소 복사가 동작해야 한다', (WidgetTester tester) async {
      // 1. 실패 설정
      mockLauncher.shouldReturnSuccess = false;

      // Clipboard Mocking
      String? lastCopiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            final String text = (methodCall.arguments as Map)['text'] as String;
            lastCopiedText = text;
            // 성공 케이스 검증: 전달된 text가 정확한지 확인
            if (text != shuttleUrl) {
              throw PlatformException(code: 'copy_failed', message: 'Wrong URL');
            }
            return null;
          }
          return null;
        },
      );

      await tester.pumpWidget(const MaterialApp(home: ShuttleOfficialScreen()));

      // 2. '공식 페이지 열기' 클릭
      final openButton = find.text('공식 페이지 열기');
      expect(openButton, findsOneWidget);
      await tester.tap(openButton);
      await tester.pumpAndSettle(); // 다이얼로그 애니메이션 대기

      // 3. 에러 다이얼로그 확인
      expect(find.text('페이지를 열 수 없습니다'), findsOneWidget);
      expect(find.text('브라우저를 통해 접속할 수 없습니다. 주소를 복사하여 사용해 주세요.'), findsOneWidget);

      // 4. '주소 복사' 버튼 클릭
      final copyButton = find.text('주소 복사');
      expect(copyButton, findsOneWidget);
      await tester.tap(copyButton);
      await tester.pumpAndSettle(); // 다이얼로그 닫힘 및 스낵바 애니메이션 대기

      // 5. 검증: 클립보드에 올바른 URL이 들어갔는지 & 스낵바 확인
      expect(lastCopiedText, shuttleUrl);
      expect(find.text('주소가 클립보드에 복사되었습니다.'), findsOneWidget);

      // 6. 다이얼로그는 사라졌는지 확인
      expect(find.text('페이지를 열 수 없습니다'), findsNothing);
    });

    testWidgets('주소 복사하기 버튼을 직접 누르면 즉시 스낵바가 표시되어야 한다', (WidgetTester tester) async {
      String? lastCopiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            final String text = (methodCall.arguments as Map)['text'] as String;
            lastCopiedText = text;
            // 성공 케이스 검증
            if (text != shuttleUrl) {
              throw PlatformException(code: 'copy_failed', message: 'Wrong URL');
            }
            return null;
          }
          return null;
        },
      );

      await tester.pumpWidget(const MaterialApp(home: ShuttleOfficialScreen()));

      final copyButton = find.text('주소 복사하기');
      expect(copyButton, findsOneWidget);

      await tester.tap(copyButton);
      await tester.pumpAndSettle();

      expect(lastCopiedText, shuttleUrl);
      expect(find.text('주소가 클립보드에 복사되었습니다.'), findsOneWidget);
    });

    testWidgets('복사 실패 시 에러 메시지 스낵바가 표시되어야 한다', (WidgetTester tester) async {
      // Clipboard.setData가 실패하도록 설정 (실패 케이스)
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            throw PlatformException(code: 'clipboard_error', message: 'Failed to copy');
          }
          return null;
        },
      );

      await tester.pumpWidget(const MaterialApp(home: ShuttleOfficialScreen()));

      final copyButton = find.text('주소 복사하기');
      await tester.tap(copyButton);
      await tester.pumpAndSettle();

      expect(find.text('주소 복사에 실패했습니다.'), findsOneWidget);
    });
  });
}
