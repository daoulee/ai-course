class StudentProfile {
  final String uid;
  final String studentId;
  final String name;
  final String department;

  const StudentProfile({
    required this.uid,
    required this.studentId,
    required this.name,
    required this.department,
  });

  factory StudentProfile.fromFirestore(String uid, Map<String, dynamic> data) {
    final studentId = data['studentId'];
    final name = data['name'];
    final department = data['department'];

    // Check if uid is not empty
    if (uid.trim().isEmpty) {
      throw FormatException('uid cannot be empty.');
    }

    // Check if other fields are present and are Strings
    if (studentId is! String ||
        name is! String ||
        department is! String) {
      throw FormatException('Fields (studentId, name, department) must be non-null Strings.');
    }

    // Check if strings are not empty after trimming
    if (studentId.trim().isEmpty ||
        name.trim().isEmpty ||
        department.trim().isEmpty) {
      throw FormatException('Fields cannot be empty or whitespace.');
    }

    // Check if studentId contains only digits
    final digitRegex = RegExp(r'^\d+$');
    if (!digitRegex.hasMatch(studentId)) {
      throw FormatException('studentId must contain only digits.');
    }

    return StudentProfile(
      uid: uid,
      studentId: studentId,
      name: name,
      department: department,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentProfile &&
          runtimeType == other.runtimeType &&
          uid == other.uid &&
          studentId == other.studentId &&
          name == other.name &&
          department == other.department;

  @override
  int get hashCode =>
      uid.hashCode ^
      studentId.hashCode ^
      name.hashCode ^
      department.hashCode;
}
