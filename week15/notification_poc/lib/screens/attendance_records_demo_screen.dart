import 'package:flutter/material.dart';

class AttendanceRecordsDemoScreen extends StatefulWidget {
  const AttendanceRecordsDemoScreen({super.key});

  @override
  State<AttendanceRecordsDemoScreen> createState() => _AttendanceRecordsDemoScreenState();
}

class _AttendanceRecordsDemoScreenState extends State<AttendanceRecordsDemoScreen> {
  String _selectedSemester = '2026년 1학기';
  String _selectedSubject = 'AI 활용 프로그래밍';

  final List<String> _semesters = ['2026년 1학기', '2025년 2학기', '2025년 1학기'];
  final List<String> _subjects = ['AI 활용 프로그래밍', '데이터 구조론', '운영체제 실습', '알고리즘'];

  // 가상의 출결 데이터
  final List<Map<String, String>> _mockRecords = [
    {'date': '2026-03-02', 'status': '출석'},
    {'date': '2026-03-04', 'status': '출석'},
    {'date': '2026-03-09', 'status': '지각'},
    {'date': '2026-03-11', 'status': '출석'},
    {'date': '2026-03-16', 'status': '결석'},
    {'date': '2026-03-18', 'status': '출석'},
    {'date': '2026-03-23', 'status': '출석'},
    {'date': '2026-03-25', 'status': '출석'},
    {'date': '2026-03-30', 'status': '지각'},
    {'date': '2026-04-01', 'status': '출석'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('출결 기록 조회'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '가상 출결 · 실제 기록 아님',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            
            // 학기 선택
            const Text('학기 선택', style: TextStyle(fontWeight: FontWeight.bold)),
            DropdownButton<String>(
              value: _selectedSemester,
              isExpanded: true,
              items: _semesters.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (newValue) {
                setState(() {
                  _selectedSemester = newValue!;
                });
              },
            ),
            const SizedBox(height: 16),

            // 과목 선택
            const Text('과목 선택', style: TextStyle(fontWeight: FontWeight.bold)),
            DropdownButton<String>(
              value: _selectedSubject,
              isExpanded: true,
              items: _subjects.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (newValue) {
                setState(() {
                  _selectedSubject = newValue!;
                });
              },
            ),
            const SizedBox(height: 24),
            
            const Divider(),
            const Text(
              '출결 내역',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            // 기록 목록
            ListView.builder(
              shrinkWrap: true, // SingleChildScrollView 내부에서 사용하기 위해 필수
              physics: const NeverScrollableScrollPhysics(), // 스크롤은 외부 SingleChildScrollView가 담당
              itemCount: _mockRecords.length,
              itemBuilder: (context, index) {
                final record = _mockRecords[index];
                Color statusColor = Colors.green;
                if (record['status'] == '지각') statusColor = Colors.orange;
                if (record['status'] == '결석') statusColor = Colors.red;

                return ListTile(
                  leading: const Icon(Icons.calendar_today),
                  title: Text(record['date']!),
                  trailing: Text(
                    record['status']!,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
