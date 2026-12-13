import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/student_profile.dart';
import '../services/firestore_lesson_repository.dart';
import 'home_screen.dart';
import 'edit_lesson_screen.dart';
import 'notification_poc_screen.dart';
import '../services/legacy_account_migration.dart';
import '../services/student_photo_storage.dart';
import '../notification_service.dart';
import '../services/notification_id_store.dart';
import '../services/lesson_notification_service.dart';
import '../services/class_notification_settings_manager.dart';


class AuthenticatedStudentHome extends StatefulWidget {
  final StudentProfile profile;
  final VoidCallback onLogout;

  const AuthenticatedStudentHome({
    super.key,
    required this.profile,
    required this.onLogout,
  });

  @override
  State<AuthenticatedStudentHome> createState() => _AuthenticatedStudentHomeState();
}

class _AuthenticatedStudentHomeState extends State<AuthenticatedStudentHome> {
  ILessonRepository? _storageService;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializeStorage();
  }

  Future<void> _initializeStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;

      // Migration logic for specific test account
      if (widget.profile.uid == 'Zsqt3J7aVRhUADQUs5jIfPqalLX2') {
        final migrationKey = 'legacy_migration_complete_${widget.profile.uid}';
        final bool isMigrated = prefs.getBool(migrationKey) ?? false;

        if (!isMigrated) {
          await LegacyAccountMigration.migrateLessonsToAccount(prefs, widget.profile.uid);
          await StudentPhotoStorage(accountUid: widget.profile.uid).migratePhotoToAccount(widget.profile.uid);
          
          // 마이그레이션 성공 후 플래그 저장
          await prefs.setBool(migrationKey, true);
        }
      }

      final storage = FirestoreLessonRepository(
        firestore: FirebaseFirestore.instance,
        auth: FirebaseAuth.instance,
        accountUid: widget.profile.uid,
      );
      final reminderWarning = await _refreshExistingReminders(storage, prefs);
      if (!mounted) return;
      setState(() {
        _storageService = storage;
        _isLoading = false;
        _errorMessage = null;
      });
      if (reminderWarning != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              SnackBar(content: Text(reminderWarning)),
            );
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<String?> _refreshExistingReminders(ILessonRepository storage, SharedPreferences prefs) async {
    try {
      final lessons = await storage.getLessons();
      if (lessons.isEmpty) return null;
      final notifications = NotificationService();
      await notifications.initialize();
      if (!await notifications.isNotificationPermissionGranted()) {
        return '알림 권한이 꺼져 있어 기존 수업 알림을 갱신하지 못했습니다.';
      }
      if (defaultTargetPlatform == TargetPlatform.android && !await notifications.isExactAlarmPermissionGranted()) {
        return '정확한 알람 권한이 없어 기존 수업 알림을 갱신하지 못했습니다.';
      }
      final ids = NotificationIdStore(prefs, accountUid: widget.profile.uid);
      final service = LessonNotificationService(
        notificationService: notifications, 
        idStore: ids,
        settingsManager: ClassNotificationSettingsManager(prefs),
        accountUid: widget.profile.uid,
      );

      final failed = await service.refreshReminders(lessons);
      return failed.isEmpty ? null : '일부 수업의 알림을 갱신하지 못했습니다.';
    } catch (_) {
      return '기존 수업 알림을 갱신하지 못했습니다.';
    }
  }



  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 16),
              Text('오류 발생: $_errorMessage', textAlign: TextAlign.center),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _initializeStorage,
                child: const Text('다시 시도'),
              ),
            ],
          ),
        ),
      );
    }

    final storage = _storageService!;

    return HomeScreen(
      storageService: storage,
      authenticatedProfile: widget.profile,
      onLogout: widget.onLogout,
      onCancelLessonNotification: (lessonId) async {
        final prefs = await SharedPreferences.getInstance();
        final notificationService = NotificationService();
        await notificationService.initialize();
        final idStore = NotificationIdStore(prefs, accountUid: widget.profile.uid);
        await LessonNotificationService(
          notificationService: notificationService,
          idStore: idStore,
          settingsManager: ClassNotificationSettingsManager(prefs),
          accountUid: widget.profile.uid,
        ).cancelLessonNotification(lessonId);
      },
      onNotificationSettingsSaved: () async {
        final prefs = await SharedPreferences.getInstance();
        final warning = await _refreshExistingReminders(storage, prefs);
        if (warning != null && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(warning)),
          );
        }
      },
      onNavigateToEdit: () async {
        try {
          final prefs = await SharedPreferences.getInstance();
          final notificationService = NotificationService();
          await notificationService.initialize();
          
          if (!mounted) return;

          final idStore = NotificationIdStore(prefs, accountUid: widget.profile.uid);
          final lessonNotificationService = LessonNotificationService(
            notificationService: notificationService,
            idStore: idStore,
            settingsManager: ClassNotificationSettingsManager(prefs),
            accountUid: widget.profile.uid,
          );

          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => EditLessonScreen(
                storageService: storage,
                notificationService: lessonNotificationService,
                notificationServiceInstance: notificationService,
                idStore: idStore,
                // 만약 LessonNotificationService가 필요하다면 여기에 추가 (현재 구조상 맞춤)
                // lessonNotificationService: lessonNotificationService, 
              ),
            ),
          );
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('초기화 실패: $e')),
            );
          }
        }
      },
      onNavigateToPoc: () {
        Navigator.of(context).push(MaterialPageRoute(builder: (context) => const MyHomePage()));
      },
    );
  }
}
