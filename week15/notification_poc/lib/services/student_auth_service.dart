import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:notification_poc/models/student_profile.dart';

/// 프로필 저장 실패 및 삭제 실패 시 발생하는 커스텀 예외
class ProfileStorageException implements Exception {
  final String message;
  ProfileStorageException(this.message);
  @override
  String toString() => 'ProfileStorageException: $message';
}

class StudentAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _domain = '@students.invalid';

  User? get currentUser => _auth.currentUser;

  /// Logs in a student using their student ID and password.
  /// After successful Firebase Auth, it verifies the profile in Firestore from the server.
  /// If verification fails (missing doc, mismatched ID, or bad data), it signs out.
  Future<StudentProfile?> loginWithStudentId(String studentId, String password) async {
    if (!_isNumeric(studentId)) {
      return null;
    }

    final email = '$studentId$_domain';

    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user == null) {
        await signOut();
        return null;
      }

      // Verify student info in Firestore from the server
      final docSnapshot = await _firestore
          .collection('students')
          .doc(user.uid)
          .get(const GetOptions(source: Source.server));

      if (!docSnapshot.exists) {
        await signOut();
        return null;
      }

      final data = docSnapshot.data();
      if (data == null) {
        await signOut();
        return null;
      }

      // Use the new StudentProfile.fromFirestore which takes (uid, data)
      final profile = StudentProfile.fromFirestore(user.uid, data);

      // Ensure the studentId matches the one used for login
      if (profile.studentId != studentId) {
        await signOut();
        return null;
      }

      return profile;
    } catch (e) {
      // On any error (auth failure, mismatch in profile validation, etc.), terminate session.
      await signOut();
      return null;
    }
  }

  /// Fetches the current authenticated user's profile from Firestore from the server.
  /// Validates that the profile's studentId matches the current user's email prefix.
  Future<StudentProfile?> fetchCurrentUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    try {
      // Get data from server to ensure accuracy
      final docSnapshot = await _firestore
          .collection('students')
          .doc(user.uid)
          .get(const GetOptions(source: Source.server));

      if (docSnapshot.exists && docSnapshot.data() != null) {
        final profile = StudentProfile.fromFirestore(user.uid, docSnapshot.data()!);
        
        // Verify that the profile's studentId corresponds to the current user's email
        final expectedEmail = '${profile.studentId}$_domain';
        if (user.email != expectedEmail) {
          await signOut();
          return null;
        }
        
        return profile;
      } else {
        await signOut();
      }
    } catch (_) {
      // On error, we treat it as an unverified state
      await signOut();
    }
    return null;
  }

  /// Signs out the current user.
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {
      // Silently handle sign-out errors
    }
  }

  /// New Sign-up method with strict cleanup requirement.
  /// 
  /// [Requirement]
  /// - If profile save fails, do NOT re-login.
  /// - Attempt deletion ONLY if current auth UID matches the newly created account's UID.
  /// - Return false if deletion succeeds.
  /// - Throw ProfileStorageException if UID mismatch or deletion fails.
  /// - Do NOT log sensitive data (password/original exception).
  Future<bool> signUpWithStrictCleanup({
    required String name,
    required String studentId,
    required String department,
    required String password,
  }) async {
    if (_auth.currentUser != null) return false;
    if (!_isNumeric(studentId)) return false;

    final email = '$studentId$_domain';
    User? createdUser;

    try {
      // 1. Create Firebase Auth account
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      createdUser = userCredential.user;

      if (createdUser == null) return false;

      // 2. Attempt to save profile to Firestore
      try {
        await _firestore.collection('students').doc(createdUser.uid).set({
          'name': name,
          'studentId': studentId,
          'department': department,
        });
        return true; // Success
      } catch (firestoreError) {
        // 3. Profile save failed.
        // Check if current UID matches the created User's UID
        final currentUid = _auth.currentUser?.uid;
        final newUid = createdUser.uid;

        if (currentUid == newUid) {
          try {
            // Attempt deletion without re-logging in
            await createdUser.delete();
            return false; // Deletion succeeded
          } catch (deletionError) {
            // Deletion failed
            throw ProfileStorageException('Failed to clean up account after profile storage failure.');
          }
        } else {
          // UID mismatch
          throw ProfileStorageException('Account integrity check failed during sign-up.');
        }
      }
    } catch (e) {
      // Handle Auth creation error or re-throw ProfileStorageException
      if (e is ProfileStorageException) {
        rethrow;
      }
      // For general Auth errors, we return false without logging sensitive details.
      return false;
    }
  }

  /// Activates an invited account by updating the password.
  /// 
  /// [Requirement]
  /// - If a session is already active, return false.
  /// - Verifies the current credentials and profile using loginWithStudentId.
  /// - Updates password ONLY if the verified profile's UID matches the authenticated user's UID.
  /// - Returns true if password update succeeds, false otherwise.
  /// - Always signs out in the finally block to clean up the temporary session.
  Future<bool> activateInvitedAccount(
    String studentId,
    String temporaryPassword,
    String newPassword,
  ) async {
    if (_auth.currentUser != null) return false;

    try {
      final profile = await loginWithStudentId(studentId, temporaryPassword);
      if (profile == null) return false;

      final authenticatedUser = _auth.currentUser;
      if (authenticatedUser != null && authenticatedUser.uid == profile.uid) {
        await authenticatedUser.updatePassword(newPassword);
        return true;
      }
      return false;
    } catch (_) {
      return false;
    } finally {
      await signOut();
    }
  }

  bool _isNumeric(String str) {
    return str.isNotEmpty && RegExp(r'^[0-9]+$').hasMatch(str);
  }
}

