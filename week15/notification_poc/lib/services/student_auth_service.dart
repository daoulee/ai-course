import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:notification_poc/models/student_profile.dart';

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

  bool _isNumeric(String str) {
    return str.isNotEmpty && RegExp(r'^[0-9]+$').hasMatch(str);
  }
}

