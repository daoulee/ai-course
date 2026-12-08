import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notification_poc/models/student_profile.dart';
import 'package:notification_poc/screens/student_auth_gate.dart';
import 'package:notification_poc/services/student_auth_service.dart';

/// Mock implementation of StudentAuthService for testing purposes.
class MockStudentAuthService implements StudentAuthService {
  StudentProfile? mockProfile;
  bool signOutCalled = false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<StudentProfile?> fetchCurrentUserProfile() async {
    return mockProfile;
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

void main() {
  late MockStudentAuthService mockAuthService;

  setUp(() {
    mockAuthService = MockStudentAuthService();
  });

  testWidgets('프로필이 없으면 로그인 화면이 표시된다', (WidgetTester tester) async {
    mockAuthService.mockProfile = null;

    await tester.pumpWidget(
      MaterialApp(
        home: StudentAuthGate(
          authService: mockAuthService,
          builder: (context, profile, onLogout) => const Text('Home'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // 기존 '학생 로그인' 텍스트 대신, 로그인 화면의 식별 가능한 요소(학번 입력 필드 라벨)를 검증
    expect(find.text('학번'), findsOneWidget);
  });

  testWidgets('프로필이 있으면 builder가 제공하는 홈 화면이 표시된다', (WidgetTester tester) async {
    final profile = StudentProfile(
      uid: 'test-uid',
      studentId: '12345',
      name: '테스트 학생',
      department: '테스트 학과',
    );
    mockAuthService.mockProfile = profile;

    await tester.pumpWidget(
      MaterialApp(
        home: StudentAuthGate(
          authService: mockAuthService,
          builder: (context, p, onLogout) => Text('Welcome ${p.name}'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Welcome 테스트 학생'), findsOneWidget);
  });

  testWidgets('로그아웃 시 로그인 화면이 표시된다', (WidgetTester tester) async {
    final profile = StudentProfile(
      uid: 'test-uid',
      studentId: '12345',
      name: '테스트 학생',
      department: '테스트 학과',
    );
    mockAuthService.mockProfile = profile;

    await tester.pumpWidget(
      MaterialApp(
        home: StudentAuthGate(
          authService: mockAuthService,
          builder: (context, p, onLogout) => TextButton(
            onPressed: onLogout,
            child: const Text('Logout Button'),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('Logout Button'));
    await tester.pumpAndSettle();

    expect(mockAuthService.signOutCalled, isTrue);
    // 기존 '학생 로그인' 텍스트 대신, 로그인 화면의 식별 가능한 요소(학번 입력 필드 라벨)를 검증
    expect(find.text('학번'), findsOneWidget);
  });
}
