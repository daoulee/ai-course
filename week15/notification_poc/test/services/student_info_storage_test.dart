import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:notification_poc/services/student_info_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StudentInfoStorage Tests', () {
    late StudentInfoStorage storage;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      storage = StudentInfoStorage(prefs);
    });

    test('초기 상태는 빈 값을 반환해야 한다', () {
      final info = storage.getStudentInfo();
      expect(info['name'], '');
      expect(info['dept'], '');
      expect(info['id'], '');
    });

    test('학생 정보를 저장하고 정확하게 읽어와야 한다', () async {
      await storage.saveStudentInfo(
        name: '홍길동',
        dept: '컴퓨터공학',
        id: '20241234',
      );
      final loadedInfo = storage.getStudentInfo();

      expect(loadedInfo['name'], '홍길동');
      expect(loadedInfo['dept'], '컴퓨터공학');
      expect(loadedInfo['id'], '20241234');
    });

    test('정보 업데이트 시 기존 데이터가 덮어씌워져야 한다', () async {
      await storage.saveStudentInfo(name: 'A', dept: 'B', id: '1');
      await storage.saveStudentInfo(name: 'C', dept: 'D', id: '2');

      final info = storage.getStudentInfo();
      expect(info['name'], 'C');
      expect(info['dept'], 'D');
      expect(info['id'], '2');
    });
  });
}
