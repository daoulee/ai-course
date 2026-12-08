import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

class StudentPhotoStorage {
  static const String _photoPathKeyBase = 'student_photo_path';
  static const String _subDirName = 'student_photos';
  final ImagePicker _picker = ImagePicker();
  final _uuid = const Uuid();
  final String? accountUid;

  StudentPhotoStorage({this.accountUid});

  String get _storageKey {
    if (accountUid == null) return _photoPathKeyBase;
    if (accountUid!.trim().isEmpty) {
      throw ArgumentError("accountUid cannot be empty or whitespace when provided.");
    }
    return '${_photoPathKeyBase}_$accountUid';
  }

  /// 전용 하위 디렉터리 경로를 가져옵니다.
  Future<Directory> _getStudentPhotoDirectory() async {
    final Directory appDocDir = await getApplicationDocumentsDirectory();
    final Directory photoDir = Directory(p.join(appDocDir.path, _subDirName));
    if (!await photoDir.exists()) {
      await photoDir.create(recursive: true);
    }
    return photoDir;
  }

  /// 갤러리에서 사진을 선택하고 전용 디렉터리에 고유한 이름으로 복사한 뒤 경로를 저장합니다.
  Future<String?> pickAndSavePhoto() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
      
      if (pickedFile == null) {
        return null;
      }

      final Directory photoDir = await _getStudentPhotoDirectory();
      // 파일명 충돌 방지를 위해 UUID를 포함한 고유 파일명 생성
      final String extension = p.extension(pickedFile.path);
      final String uniqueFileName = '${_uuid.v4()}$extension';
      final String targetPath = p.join(photoDir.path, uniqueFileName);

      final File fileCopy = await File(pickedFile.path).copy(targetPath);

      if (await fileCopy.exists()) {
        final String absolutePath = fileCopy.path;
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final bool success = await prefs.setString(_storageKey, absolutePath);
        if (!success) {
          throw Exception('디스크 쓰기 실패: 경로를 저장할 수 없습니다.');
        }
        return absolutePath;
      } else {
        throw Exception('파일 복사에 실패했습니다.');
      }
    } catch (e) {
      rethrow;
    }
  }

  /// 저장된 사진의 경로를 가져옵니다. 파일이 존재하지 않으면 null을 반환합니다.
  Future<String?> getStoredPhotoPath() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? path = prefs.getString(_storageKey);

      if (path != null) {
        final File file = File(p.canonicalize(path));
        // 보안 및 무결성: 파일이 실제 존재하는지, 그리고 우리가 관리하는 디렉터리 내부인지 확인
        if (await file.exists()) {
          final Directory photoDir = await _getStudentPhotoDirectory();
          final String normalizedPath = p.canonicalize(path);
          final String normalizedPhotoDir = p.canonicalize(photoDir.path);

          if (p.isWithin(normalizedPhotoDir, normalizedPath)) {
            return normalizedPath;
          } else {
            // 관리 범위를 벗어난 경로는 무시하고 초기화
            await prefs.remove(_storageKey);
          }
        } else {
          await prefs.remove(_storageKey);
        }
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  /// 저장된 사진 경로를 삭제합니다. 전용 디렉터리 내부의 파일만 삭제합니다.
  Future<void> deleteStoredPhoto() async {
    try {
      final String? path = await getStoredPhotoPath();
      if (path != null) {
        final File file = File(path);
        // getStoredPhotoPath에서 이미 경로 유효성(디렉터리 범위)을 검증하므로 안전함
        if (await file.exists()) {
          await file.delete();
        }
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.remove(_storageKey);
      }
    } catch (e) {
      rethrow;
    }
  }

  /// 기존(레거시) 계정의 사진을 새로운 계정으로 복사합니다.
  /// 대상 accountUid가 유효해야 하며, 이미 대상 데이터가 있다면 수행하지 않습니다.
  Future<void> migratePhotoToAccount(String targetUid) async {
    if (targetUid.trim().isEmpty) {
      throw ArgumentError("targetUid cannot be empty or whitespace.");
    }

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String legacyKey = _photoPathKeyBase;
    final String targetKey = '${_photoPathKeyBase}_$targetUid';

    // 1. 대상 키가 이미 존재하면 아무 작업도 하지 않음
    if (prefs.containsKey(targetKey)) {
      return;
    }

    // 2. 기존 레거시 사진 경로 가져오기
    final String? legacyPath = prefs.getString(legacyKey);
    if (legacyPath == null) {
      return;
    }

    final File legacyFile = File(p.canonicalize(legacyPath));
    final Directory photoDir = await _getStudentPhotoDirectory();
    final String normalizedLegacyPath = p.canonicalize(legacyPath);
    final String normalizedPhotoDir = p.canonicalize(photoDir.path);

    // 3. 기존 사진이 관리 디렉터리 내부에 존재하는지 확인
    if (await legacyFile.exists() && p.isWithin(normalizedPhotoDir, normalizedLegacyPath)) {
      // 4. 새 고유 파일로 물리적 복사
      final String extension = p.extension(legacyPath);
      final String uniqueFileName = '${_uuid.v4()}$extension';
      final String targetPath = p.join(photoDir.path, uniqueFileName);

      final File newFile = await legacyFile.copy(targetPath);

      if (await newFile.exists()) {
        // 5. 대상 경로 저장
        final bool success = await prefs.setString(targetKey, newFile.path);
        if (!success) {
          throw Exception('디스크 쓰기 실패: 대상 경로를 저장할 수 없습니다.');
        }
      }
    }
  }
}
