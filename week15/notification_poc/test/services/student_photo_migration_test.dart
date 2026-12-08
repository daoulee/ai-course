import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:notification_poc/services/student_photo_storage.dart';

/// PathProvider를 모킹하기 위한 클래스
class FakePathProviderPlatform extends PathProviderPlatform {
  final Directory tempDir;
  FakePathProviderPlatform(this.tempDir);

  @override
  Future<String?> getApplicationDocumentsPath() async {
    return tempDir.path;
  }
}

void main() {
  late Directory testRoot;
  late Directory appDocDir;
  late Directory photoDir;
  late StudentPhotoStorage storage;
  const String legacyUid = ''; // base key
  const String targetUid = 'test_user_123';

  setUp(() async {
    // 1. 임시 루트 디렉토리 생성 (매 테스트마다 깨끗하게 시작)
    testRoot = Directory(p.join(Directory.systemTemp.path, 'student_photo_test_${DateTime.now().millisecondsSinceEpoch}'));
    await testRoot.create(recursive: true);
    
    appDocDir = Directory(p.join(testRoot.path, 'app_docs'));
    await appDocDir.create();
    
    photoDir = Directory(p.join(appDocDir.path, 'student_photos'));
    await photoDir.create(recursive: true);

    // 2. PathProvider 모킹
    PathProviderPlatform.instance = FakePathProviderPlatform(appDocDir);

    // 3. SharedPreferences 모킹
    SharedPreferences.setMockInitialValues({});

    // 4. Storage 인스턴스 생성 (대상 UID 지정)
    storage = StudentPhotoStorage(accountUid: targetUid);
  });

  tearDown(() async {
    // 임시 파일 삭제
    if (await testRoot.exists()) {
      await testRoot.delete(recursive: true);
    }
  });

  group('StudentPhotoStorage Migration Tests', () {
    test('migratePhotoToAccount should copy photo to new account and preserve original', () async {
      // 준비: 레거시 파일 생성 (SharedPreferences에 레거시 경로 저장)
      final File legacyFile = File(p.join(photoDir.path, 'legacy_photo.jpg'));
      await legacyFile.writeAsBytes([0xFF, 0xD8, 0xFF]); // Fake JPEG header
      final String legacyPath = legacyFile.path;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('student_photo_path', legacyPath);

      // 실행: 마이그레이션
      await storage.migratePhotoToAccount(targetUid);

      // 검증 1: 원본 보존 여부
      expect(await legacyFile.exists(), isTrue, reason: 'Original file should remain untouched');

      // 검증 2: 새로운 경로가 SharedPreferences에 저장되었는지
      final String? migratedPath = prefs.getString('student_photo_path_$targetUid');
      expect(migratedPath, isNotNull);
      expect(migratedPath, isNot(legacyPath));

      // 검증 3: 물리적으로 파일이 복사되었는지
      final File migratedFile = File(migratedPath!);
      expect(await migratedFile.exists(), isTrue);
      expect(await migratedFile.readAsBytes(), equals([0xFF, 0xD8, 0xFF]));
      
      // 검증 4: 파일명이 고유한지 (UUID 적용 여부)
      expect(p.basename(migratedPath), isNot(p.basename(legacyPath)));
    });

    test('migratePhotoToAccount should NOT overwrite if target photo already exists', () async {
      // 준비: 레거시 파일 및 이미 존재하는 타겟 파일
      final File legacyFile = File(p.join(photoDir.path, 'legacy.jpg'));
      await legacyFile.writeAsBytes([0x11]);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('student_photo_path', legacyFile.path);

      final String existingTargetPath = p.join(photoDir.path, 'already_exists.jpg');
      final File existingFile = File(existingTargetPath);
      await existingFile.writeAsBytes([0x22]);

      await prefs.setString('student_photo_path_$targetUid', existingTargetPath);

      // 실행
      await storage.migratePhotoToAccount(targetUid);

      // 검증: 타겟 경로가 변경되지 않았는지
      expect(prefs.getString('student_photo_path_$targetUid'), existingTargetPath);
      expect(await existingFile.readAsBytes(), equals([0x22]));
    });

    test('migratePhotoToAccount should ignore files outside managed directory', () async {
      // 준비: 관리 폴더(student_photos) 밖의 경로를 레거시에 심기
      final Directory outsideDir = Directory(p.join(testRoot.path, 'outside_dir'));
      await outsideDir.create();
      final File outsideFile = File(p.join(outsideDir.path, 'danger.jpg'));
      await outsideFile.writeAsBytes([0x33]);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('student_photo_path', outsideFile.path);

      // 실행
      await storage.migratePhotoToAccount(targetUid);

      // 검증: 타겟 데이터가 생성되지 않아야 함
      expect(prefs.getString('student_photo_path_$targetUid'), isNull);
    });

    test('migratePhotoToAccount should not migrate if legacy path is missing', () async {
      // 준비: 레거시 경로가 없음 (SharedPreferences 비어있음)
      
      // 실행
      await storage.migratePhotoToAccount(targetUid);

      // 검증
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('student_photo_path_$targetUid'), isFalse);
    });

    test('UID isolation: different UIDs should not see each other\'s photos', () async {
      // 준비: User A의 사진 저장
      const String userA = 'user_a';
      final File fileA = File(p.join(photoDir.path, 'a.jpg'));
      await fileA.writeAsBytes([0xAA]);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('student_photo_path_$userA', fileA.path);

      // 실행: User B의 스토리지로 조회 시도
      final storageB = StudentPhotoStorage(accountUid: 'user_b');
      final pathB = await storageB.getStoredPhotoPath();

      // 검증: User B는 아무것도 보이지 않아야 함
      expect(pathB, isNull);
    });
  });
}


