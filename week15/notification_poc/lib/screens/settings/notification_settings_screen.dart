import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:notification_poc/services/class_notification_settings_manager.dart';
import 'package:notification_poc/models/student_profile.dart';
import 'package:notification_poc/utils/notification_time_calculator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationSettingsScreen extends StatefulWidget {
  final StudentProfile? profile;
  final ClassNotificationSettingsManager settingsManager;

  const NotificationSettingsScreen({
    super.key,
    required this.profile,
    required this.settingsManager,
  });

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  int _timeBeforeMinutes = 10;
  bool _isRepeatEnabled = false;
  int _repeatCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    if (widget.profile == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final settings = widget.settingsManager.getSettings(widget.profile!.uid);
      if (mounted) {
        setState(() {
          _timeBeforeMinutes = settings.timeBeforeMinutes;
          _isRepeatEnabled = settings.isRepeatEnabled;
          _repeatCount = settings.repeatCount;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveSettings() async {
    if (widget.profile == null) return;

    final success = await widget.settingsManager.saveSettings(
      uid: widget.profile!.uid,
      timeBeforeMinutes: _timeBeforeMinutes,
      isRepeatEnabled: _isRepeatEnabled,
      repeatCount: _repeatCount,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('설정이 저장되었습니다.')),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('설정 저장에 실패했습니다.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // Preview mock data
    final now = DateTime(2026, 12, 13, 18, 0);
    final fixedLessonStartTime = DateTime(2026, 12, 13, 19, 15);
    final notificationTimes = NotificationTimeCalculator.calculateNotificationTimes(
      lessonStartTime: fixedLessonStartTime,
      timeBeforeMinutes: _timeBeforeMinutes,
      isRepeatEnabled: _isRepeatEnabled,
      repeatCount: _repeatCount,
      now: now,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('수업 알림 설정'),
        actions: [
          TextButton(
            onPressed: _saveSettings,
            child: const Text('저장', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            '알림 시점 설정',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          ListTile(
            title: const Text('첫 알림 시점'),
            subtitle: Text('수업 시작 $_timeBeforeMinutes분 전'),
            trailing: DropdownButton<int>(
              value: _timeBeforeMinutes,
              items: [5, 10, 15, 20, 30].map((int value) {
                return DropdownMenuItem<int>(
                  value: value,
                  child: Text('${value}분 전'),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _timeBeforeMinutes = val);
                }
              },
            ),
          ),
          const Divider(height: 32),
          SwitchListTile(
            title: const Text('반복 알림 사용'),
            value: _isRepeatEnabled,
            onChanged: (val) {
              setState(() {
                _isRepeatEnabled = val;
                if (_isRepeatEnabled) {
                  if (_repeatCount == 0) _repeatCount = 1;
                } else {
                  _repeatCount = 0;
                }
              });
            },
          ),
          if (_isRepeatEnabled) ...[
            const SizedBox(height: 8),
            const Text(
              '반복 알림 설정',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            ListTile(
              title: const Text('반복 횟수'),
              subtitle: Text('총 $_repeatCount회 추가 알림'),
              trailing: DropdownButton<int>(
                value: _repeatCount,
                items: [1, 2, 3].map((int value) {
                  return DropdownMenuItem<int>(
                    value: value,
                    child: Text('$value회'),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _repeatCount = val);
                  }
                },
              ),
            ),
            const Divider(height: 32),
          ],
          const Text(
            '알림 미리보기',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(LucideIcons.bell, size: 18, color: Colors.blue),
                    const SizedBox(width: 8),
                    Text(
                      '수업 알림',
                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[800]),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '곧 수업이 시작됩니다!',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.black87),
                ),
                const SizedBox(height: 4),
                Text(
                  '수업 시작 $_timeBeforeMinutes분 전입니다. 준비해 주세요.',
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
                if (notificationTimes.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${notificationTimes.map((time) {
                      final diff = fixedLessonStartTime.difference(time).inMinutes;
                      return '${diff}분 전';
                    }).join(' · ')} · 총 ${notificationTimes.length}회',
                    style: TextStyle(fontSize: 12, color: Colors.blue[600]),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
