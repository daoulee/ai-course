import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notification_poc/models/student_profile.dart';
import 'package:notification_poc/screens/student_auth_gate.dart';
import 'package:notification_poc/screens/student_login_screen.dart';
import 'package:notification_poc/services/student_auth_service.dart';

class MockStudentAuthService implements StudentAuthService {
  StudentProfile? mockProfile;
  bool signOutCalled = false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<StudentProfile?> fetchCurrentUserProfile() async {
    return null;
  }

  @override
  Future<StudentProfile?> loginWithStudentId(String studentId, String password) async {
    return mockProfile;
  }

  @override
  Future<void> signOut() async {
    signOutCalled = true;
  }
}

class TestAuthWrapper extends StatefulWidget {
  final StudentAuthService authService;
  final Widget Function(BuildContext, StudentProfile, VoidCallback) builder;

  const TestAuthWrapper({
    super.key,
    required this.authService,
    required this.builder,
  });

  @override
  State<TestAuthWrapper> createState() => _TestAuthWrapperState();
}

class _TestAuthWrapperState extends State<TestAuthWrapper> {
  StudentProfile? _profile;

  Future<bool> _handleLogin(String studentId, String password) async {
    final result = await widget.authService.loginWithStudentId(studentId, password);
    if (result != null) {
      setState(() {
        _profile = result;
      });
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (_profile == null) {
      return StudentLoginScreen(onLogin: _handleLogin);
    }
    return widget.builder(context, _profile!, () {});
  }
}

void main() {
  late MockStudentAuthService mockAuthService;

  setUp(() {
    mockAuthService = MockStudentAuthService();
  });

  testWidgets('학번과 비밀번호 입력 후 로그인 시 프로필 이름이 표시되어야 한다', (WidgetTester tester) async {
    final profile = StudentProfile(
      uid: 'test-uid',
      studentId: '20241234',
      name: '홍길동',
      department: '컴퓨터공학과',
    );
    mockAuthService.mockProfile = profile;

    await tester.pumpWidget(
      MaterialApp(
        home: TestAuthWrapper(
          authService: mockAuthService,
          builder: (context, p, logout) => Text(p.name),
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '20241234');
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    
    // 버튼이 화면 밖에 있을 수 있으므로 스크롤하여 노출시킴
    final loginButton = find.byType(ElevatedButton);
    await tester.ensureVisible(loginButton);
    await tester.pumpAndSettle();

    await tester.tap(loginButton);
    await tester.pumpAndSettle();

    expect(find.text('홍길동'), findsOneWidget);
  });
}

