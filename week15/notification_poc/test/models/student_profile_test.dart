import 'package:flutter_test/flutter_test.dart';
import 'package:notification_poc/models/student_profile.dart';

void main() {
  group('StudentProfile.fromFirestore', () {
    const testUid = 'test-uid-123';
    const validData = {
      'studentId': '20231234',
      'name': '홍길동',
      'department': '컴퓨터공학과',
    };

    test('정상적인 데이터를 입력하면 StudentProfile 객체가 올바르게 생성된다', () {
      final profile = StudentProfile.fromFirestore(testUid, validData);

      expect(profile.uid, testUid);
      expect(profile.studentId, '20231234');
      expect(profile.name, '홍길동');
      expect(profile.department, '컴퓨터공학과');
    });

    test('uid가 비어있으면 FormatException을 던진다', () {
      expect(
        () => StudentProfile.fromFirestore('', validData),
        throwsA(isA<FormatException>().having((e) => e.message, 'message', 'uid cannot be empty.')),
      );
      expect(
        () => StudentProfile.fromFirestore('   ', validData),
        throwsA(isA<FormatException>().having((e) => e.message, 'message', 'uid cannot be empty.')),
      );
    });

    test('필수 필드가 누락되면 FormatException을 던진다', () {
      final incompleteData = {
        'name': '홍길동',
        // studentId 누락
        'department': '컴퓨터공학과',
      };
      expect(
        () => StudentProfile.fromFirestore(testUid, incompleteData),
        throwsA(isA<FormatException>().having((e) => e.message, 'message', 'Fields (studentId, name, department) must be non-null Strings.')),
      );
    });

    test('필드 타입이 String이 아니면 FormatException을 던진다', () {
      final invalidTypeData = {
        'studentId': 20231234, // int type
        'name': '홍길동',
        'department': '컴퓨터공학과',
      };
      expect(
        () => StudentProfile.fromFirestore(testUid, invalidTypeData),
        throwsA(isA<FormatException>().having((e) => e.message, 'message', 'Fields (studentId, name, department) must be non-null Strings.')),
      );
    });

    test('필드 값이 빈 문자열이거나 공백이면 FormatException을 던진다', () {
      final emptyStringData = {
        'studentId': '20231234',
        'name': '',
        'department': '컴퓨터공학과',
      };
      expect(
        () => StudentProfile.fromFirestore(testUid, emptyStringData),
        throwsA(isA<FormatException>().having((e) => e.message, 'message', 'Fields cannot be empty or whitespace.')),
      );
    });

    test('studentId가 숫자가 아니면 FormatException을 던진다', () {
      final nonDigitIdData = {
        'studentId': '2023ABC4',
        'name': '홍길동',
        'department': '컴퓨터공학과',
      };
      expect(
        () => StudentProfile.fromFirestore(testUid, nonDigitIdData),
        throwsA(isA<FormatException>().having((e) => e.message, 'message', 'studentId must contain only digits.')),
      );
    });
  });
}
