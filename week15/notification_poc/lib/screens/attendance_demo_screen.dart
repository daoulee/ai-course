import 'package:flutter/material.dart';
import 'attendance_records_demo_screen.dart';
import 'attendance_question_demo_screen.dart';
import 'beacon_detection_test_screen.dart';

class AttendanceDemoScreen extends StatefulWidget {
  const AttendanceDemoScreen({super.key});

  @override
  State<AttendanceDemoScreen> createState() => _AttendanceDemoScreenState();
}

class _AttendanceDemoScreenState extends State<AttendanceDemoScreen> {
  String _statusText = '상태: 대기 중';

  void _completeDemo() {
    setState(() {
      _statusText = '시연 완료';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('전자출결'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '가상 출결 · 실제 출석 반영 안 됨',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              '예시 강의 목록:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const ListTile(
              leading: Icon(Icons.book),
              title: Text('AI 활용 프로그래밍'),
              subtitle: Text('10:00 - 12:00'),
            ),
            const ListTile(
              leading: Icon(Icons.book),
              title: Text('데이터 구조론'),
              subtitle: Text('13:00 - 15:00'),
            ),
            const ListTile(
              leading: Icon(Icons.book),
              title: Text('운영체제 실습'),
              subtitle: Text('15:30 - 17:30'),
            ),
            const SizedBox(height: 30),
            Center(
              child: Column(
                children: [
                  Text(
                    _statusText,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _completeDemo,
                    child: const Text('출석 체크'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const AttendanceRecordsDemoScreen(),
                            ),
                          );
                        },
                        child: const Text('출결 조회'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const AttendanceQuestionDemoScreen(),
                            ),
                          );
                        },
                        child: const Text('질문하기'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const BeaconDetectionTestScreen(),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueGrey,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('비콘 감지 테스트'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
