import 'package:flutter/material.dart';
import '../widgets/student_photo_picker.dart';

class StudentIdCard extends StatelessWidget {
  final String name;
  final String department;
  final String studentId;
  final String? accountUid;

  const StudentIdCard({
    super.key,
    required this.name,
    required this.department,
    required this.studentId,
    this.accountUid,
  });

  @override
  Widget build(BuildContext context) {
    // 대림대학교 브랜드 컬러 (짙은 남색)
    const Color dlyBlue = Color(0xFF002D5A);
    // 경고 문구용 컬러


    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          color: Colors.white,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Header & Warning Section (Compact)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                decoration: const BoxDecoration(color: dlyBlue),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '대림대학교',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'STUDENT ID',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '가상 학생증 · 실제 인증 불가',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              // 2. Content Section (Reduced padding for compactness)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // Photo Section
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: dlyBlue.withValues(alpha: 0.2), width: 2),
                        ),
                        child: CircleAvatar(
                          radius: 35,
                          backgroundColor: Colors.grey[200],
                          child: StudentPhotoPicker(accountUid: accountUid),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Info Grid/List
                    _buildInfoGroup(
                      label: 'NAME',
                      value: name.isEmpty ? '정보 없음' : name,
                      accentColor: dlyBlue,
                    ),
                    const SizedBox(height: 12),
                    _buildInfoGroup(
                      label: 'DEPARTMENT',
                      value: department.isEmpty ? '정보 없음' : department,
                      accentColor: dlyBlue,
                    ),
                    const SizedBox(height: 12),
                    _buildInfoGroup(
                      label: 'STUDENT ID',
                      value: studentId.isEmpty || studentId == '00000000' ? '정보 없음' : studentId,
                      accentColor: dlyBlue,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoGroup({
    required String label,
    required String value,
    required Color accentColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: accentColor.withValues(alpha: 0.6),
            fontSize: 10,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(
              color: Color(0xFF2C2C2C),
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
