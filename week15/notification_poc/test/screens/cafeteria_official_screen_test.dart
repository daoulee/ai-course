import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:notification_poc/screens/cafeteria_official_screen.dart';

// Mock for url_launcher
class MockUrlLauncher extends UrlLauncherPlatform with Fake {
  bool shouldReturnSuccess = true;
  int launchCount = 0;
  String? lastUrl;
  LaunchOptions? lastOptions;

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
  const String cafeteriaUrl = 'https://apps.apple.com/kr/app/id1467713738';
  const String downloadButtonLabel = '야미 앱 다운로드';

  setUp(() {
    mockLauncher = MockUrlLauncher();
    UrlLauncherPlatform.instance = mockLauncher;
  });

  group('CafeteriaOfficialScreen Tests', () {
    testWidgets('다운로드 버튼을 누르면 야미 앱 주소가 열려야 한다', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: CafeteriaOfficialScreen()));

      final openButton = find.text(downloadButtonLabel);
      expect(openButton, findsOneWidget);
      await tester.tap(openButton);
      await tester.pumpAndSettle();

      expect(mockLauncher.launchCount, 1);
      expect(mockLauncher.lastUrl, cafeteriaUrl);
      expect(mockLauncher.lastOptions?.mode, PreferredLaunchMode.externalApplication);
      expect(find.text('페이지를 열 수 없습니다'), findsNothing);
    });

    testWidgets('다운로드 페이지 열기 실패 시 야미 앱 주소를 복사할 수 있다', (WidgetTester tester) async {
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
            if (text != cafeteriaUrl) {
              throw PlatformException(code: 'copy_failed', message: 'Wrong URL');
            }
            return null;
          }
          return null;
        },
      );

      await tester.pumpWidget(const MaterialApp(home: CafeteriaOfficialScreen()));

      // 2. 다운로드 버튼 클릭
      final openButton = find.text(downloadButtonLabel);
      expect(openButton, findsOneWidget);
      await tester.tap(openButton);
      await tester.pumpAndSettle(); // 다이얼로그 애니메이션 대기

      // 3. 에러 다이얼로그 확인
      expect(find.text('페이지를 열 수 없습니다'), findsOneWidget);
      expect(find.text('야미 다운로드 페이지를 열 수 없습니다. 주소를 복사하여 사용해 주세요.'), findsOneWidget);

      // 4. '주소 복사' 버튼 클릭
      final copyButton = find.text('주소 복사');
      expect(copyButton, findsOneWidget);
      await tester.tap(copyButton);
      await tester.pumpAndSettle(); // 다이얼로그 닫힘 및 스낵바 애니메이션 대기

      // 5. 검증: 클립보드에 올바른 URL이 들어갔는지 & 스낵바 확인
      expect(lastCopiedText, cafeteriaUrl);
      expect(find.text('주소가 클립보드에 복사되었습니다.'), findsOneWidget);

      // 6. 다이얼로그는 사라졌는지 확인
      expect(find.text('페이지를 열 수 없습니다'), findsNothing);
    });

    testWidgets('다이얼로그를 취소하면 주소가 복사되지 않는다', (WidgetTester tester) async {
      mockLauncher.shouldReturnSuccess = false;
      int copyCount = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            copyCount++;
          }
          return null;
        },
      );

      await tester.pumpWidget(const MaterialApp(home: CafeteriaOfficialScreen()));

      await tester.tap(find.text(downloadButtonLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();

      expect(copyCount, 0);
      expect(find.text('페이지를 열 수 없습니다'), findsNothing);
    });

    testWidgets('복사 실패 시 에러 메시지 스낵바가 표시되어야 한다', (WidgetTester tester) async {
      mockLauncher.shouldReturnSuccess = false;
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

      await tester.pumpWidget(const MaterialApp(home: CafeteriaOfficialScreen()));

      await tester.tap(find.text(downloadButtonLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text('주소 복사'));
      await tester.pumpAndSettle();

      expect(find.text('주소 복사에 실패했습니다.'), findsOneWidget);
    });
  });
}
