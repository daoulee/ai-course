import 'package:flutter/material.dart';

class AttendanceQuestionDemoScreen extends StatefulWidget {
  const AttendanceQuestionDemoScreen({super.key});

  @override
  State<AttendanceQuestionDemoScreen> createState() => _AttendanceQuestionDemoScreenState();
}

class _AttendanceQuestionDemoScreenState extends State<AttendanceQuestionDemoScreen> {
  String _selectedSemester = '2026년 1학기';
  String _selectedSubject = 'AI 활용 프로그래밍';
  final TextEditingController _questionController = TextEditingController();

  final List<String> _semesters = ['2026년 1학기', '2025년 2학기', '2025년 1학기'];
  final List<String> _subjects = ['AI 활용 프로그래밍', '데이터 구조론', '운영체제 실습', '알고리즘'];

  void _showDemoMessage() {
    if (_questionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('질문을 입력해주세요.')),
      );
      return;
    }

    // 실제 전송 없이 시연 메시지만 표시
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('시연입니다. 질문은 전송되지 않았습니다.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('출결 문의하기'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '가상 시연 · 실제 데이터 전송 안 됨',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            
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

            // 질문 입력
            const Text('문의 내용', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _questionController,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: '질문을 입력해 주세요.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),

            // 전송 버튼
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _showDemoMessage,
                child: const Text('질문 보내기'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
