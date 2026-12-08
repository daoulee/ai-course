import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class CafeteriaOfficialScreen extends StatelessWidget {
  const CafeteriaOfficialScreen({super.key});

  static const String _officialUrl =
      'https://apps.apple.com/kr/app/id1467713738';

  final Color _primaryColor = const Color(0xFF007FB5);

  Future<void> _openUrl(BuildContext context) async {
    final Uri url = Uri.parse(_officialUrl);
    try {
      final bool launched =
          await launchUrl(url, mode: LaunchMode.externalApplication);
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
        content: const Text('야미 다운로드 페이지를 열 수 없습니다. 주소를 복사하여 사용해 주세요.'),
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
        title: const Text('학식 안내'),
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
                Icons.restaurant,
                size: 80,
                color: Color(0xFF007FB5),
              ),
              const SizedBox(height: 32),
              const Text(
                '야미에서 학식 메뉴 확인',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF152337)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Text(
                '학생회관·전산관 식당 메뉴는 야미에서 확인할 수 있어요.',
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
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: const Text('야미 앱 다운로드',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
