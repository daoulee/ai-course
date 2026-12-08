import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'dart:io';

import 'package:notification_poc/firebase_ios_options.dart';
import 'package:notification_poc/firebase_android_options.dart';
import 'package:notification_poc/screens/student_auth_gate.dart';
import 'package:notification_poc/screens/authenticated_student_home.dart';

enum InitializationState { loading, success, failure, unsupportedPlatform }

class StudentAppEntry extends StatefulWidget {
  const StudentAppEntry({super.key});

  @override
  State<StudentAppEntry> createState() => _StudentAppEntryState();
}

class _StudentAppEntryState extends State<StudentAppEntry> {
  InitializationState _state = InitializationState.loading;

  @override
  void initState() {
    super.initState();
    _initializeFirebase();
  }

  Future<void> _initializeFirebase() async {
    setState(() {
      _state = InitializationState.loading;
    });

    if (!Platform.isIOS && !Platform.isAndroid) {
      setState(() {
        _state = InitializationState.unsupportedPlatform;
      });
      return;
    }

    try {
      // Perform Firebase init and 1s delay concurrently
      await Future.wait([
        Firebase.initializeApp(
          options: Platform.isIOS ? iosFirebaseOptions : androidFirebaseOptions,
        ),
        Future.delayed(const Duration(seconds: 1)),
      ]);

      if (mounted) {
        setState(() {
          _state = InitializationState.success;
        });
      }
    } catch (e) {
      debugPrint('Firebase initialization failed: $e');
      if (mounted) {
        setState(() {
          _state = InitializationState.failure;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (_state) {
      case InitializationState.loading:
        return Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/previews/preview_white.png',
                  height: 120,
                ),
                const SizedBox(height: 24),
                  const Text(
                    '대출',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                const SizedBox(height: 48),
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                ),
              ],
            ),
          ),
        );
      case InitializationState.success:
        return StudentAuthGate(
          builder: (context, profile, logout) => AuthenticatedStudentHome(
            profile: profile,
            onLogout: logout,
          ),
        );
      case InitializationState.failure:
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 48),
                const SizedBox(height: 16),
                const Text('Firebase 초기화에 실패했습니다. 다시 시도해 주세요.'),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _initializeFirebase,
                  child: const Text('다시 시도'),
                ),
              ],
            ),
          ),
        );
      case InitializationState.unsupportedPlatform:
                return const Scaffold(
                  body: Center(
                    child: Text('이 앱은 iOS와 Android에서 사용할 수 있습니다.'),
                  ),
                );
    }
  }
}
