import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class ShuttleOfficialScreen extends StatelessWidget {
  const ShuttleOfficialScreen({super.key});

  static const String _officialUrl =
      'https://www.daelim.ac.kr/cms/FrCon/index.do?MENU_ID=460';

  final Color _primaryColor = const Color(0xFF007FB5);

  Future<void> _openUrl(BuildContext context) async {
    final Uri url = Uri.parse(_officialUrl);
    try {
      final bool launched = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!launched) {
        throw 'Could not launch $url';
      }
    } catch (e) {
      if (context.mounted) {
        final bool? shouldCopy = await _showErrorDialog(context);
        if (shouldCopy == true && context.mounted) {
          await _copyToClipboard(context);
        }
      }
    }
  }

  Future<bool?> _showErrorDialog(BuildContext context) async {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('페이지를 열 수 없습니다'),
        content: const Text('브라우저를 통해 접속할 수 없습니다. 주소를 복사하여 사용해 주세요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('주소 복사'),
          ),
        ],
      ),
    );
  }

  Future<void> _copyToClipboard(BuildContext context) async {
    try {
      await Clipboard.setData(ClipboardData(text: _officialUrl));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('주소가 클립보드에 복사되었습니다.'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('주소 복사에 실패했습니다.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('학교 공식 통학버스 안내'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF152337),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              const Icon(
                Icons.bus_alert,
                size: 80,
                color: Color(0xFF007FB5),
              ),
              const SizedBox(height: 32),
              const Text(
                '공식 통학버스 안내 페이지',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF152337)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Text(
                '운행 변경 공지는 학교 공식 페이지에서 확인하세요.',
                style: TextStyle(fontSize: 15, color: Colors.black54),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              ElevatedButton(
                onPressed: () => _openUrl(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryColor,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: const Text('공식 페이지 열기', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _copyToClipboard(context),
                icon: const Icon(Icons.copy, size: 20),
                label: const Text('주소 복사하기'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  side: BorderSide(color: _primaryColor.withOpacity(0.5)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 40),

              const Text(
                '통학버스 출발 시간',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF007FB5)),
              ),
              const SizedBox(height: 4),
              const Text(
                '학교 홈페이지 기준 · 2026.08.19 갱신',
                style: TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 16),
              _buildRoute(
                '안양역 → 학교',
                '08:10~11:00 · 약 10분 간격 순환',
              ),
              _buildRoute(
                '학교 → 안양역',
                '13:00~14:00 · 약 10~15분 간격 순환\n'
                '15:30~19:00 · 약 10분 간격 순환\n'
                '야간 정시 출발\n'
                '19:00, 19:30, 20:00, 20:30\n'
                '21:00, 21:30, 22:00, 22:30',
              ),
              _buildRoute(
                '범계역 → 학교',
                '오전  08:15, 08:30, 09:00, 09:30, 10:00, 10:30\n'
                '오후  15:45, 16:15, 16:45, 17:15, 17:45, 18:15',
              ),
              _buildRoute(
                '학교 → 범계역',
                '오전  08:45, 09:15, 09:45, 10:15\n'
                '오후  15:30, 16:00, 16:30, 17:00, 17:30, 18:00',
              ),

              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.warning_amber_rounded, color: Colors.amber.shade800, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          '안내 사항',
                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.amber.shade900),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '월~금 운행 · 공휴일과 방학 기간 운휴\n'
                      '도로와 기상 상황에 따라 도착 시간이 달라질 수 있습니다.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: Colors.black87),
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

  Widget _buildRoute(String route, String times) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(route, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          Text(times, style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.5)),
          const Divider(),
        ],
      ),
    );
  }
}
