import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class VirtualStudentQrScreen extends StatefulWidget {
  const VirtualStudentQrScreen({super.key});

  @override
  State<VirtualStudentQrScreen> createState() => _VirtualStudentQrScreenState();
}

class _VirtualStudentQrScreenState extends State<VirtualStudentQrScreen> {
  late String _demoSessionId;
  int _remainingSeconds = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _generateNewSession();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _generateNewSession() {
    final random = Random.secure();
    final first = random.nextInt(9000) + 1000;
    final second = random.nextInt(9000) + 1000;
    _demoSessionId = '$first-$second';
    _remainingSeconds = 30;
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          if (_remainingSeconds > 1) {
            _remainingSeconds--;
          } else {
            _generateNewSession();
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const brandDark = Color(0xFF15283B);

    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FD),
      appBar: AppBar(
        title: const Text(
          '가상 학생증 QR',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: brandDark,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 32),
          child: Center(
            child: Column(
              children: [
                Container(
                  constraints: const BoxConstraints(maxWidth: 296),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: QrImageView(
                    data: Uri.https('daechul-student-qr-demo.web.app', '/', {'id': _demoSessionId}).toString(),
                    version: QrVersions.auto,
                    size: 248,
                    gapless: true,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  '다른 기기의 카메라로 QR을 스캔하세요.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: brandDark, fontSize: 16),
                ),
                const SizedBox(height: 24),
                Column(
                  children: [
                    const Text(
                      '다음 갱신까지',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.black54,
                      ),
                    ),
                    Text(
                      '$_remainingSeconds초',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: _remainingSeconds <= 10
                            ? Colors.red.shade900
                            : brandDark,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
