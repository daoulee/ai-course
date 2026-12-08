import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/lesson.dart';
import '../services/storage_service.dart';
import '../services/lesson_notification_service.dart';
import '../notification_service.dart';
import '../services/notification_id_store.dart';

class EditLessonScreen extends StatefulWidget {
  final StorageService storageService;
  final LessonNotificationService notificationService;
  final NotificationService notificationServiceInstance;
  final NotificationIdStore idStore;

  const EditLessonScreen({
    super.key,
    required this.storageService,
    required this.notificationService,
    required this.notificationServiceInstance,
    required this.idStore,
  });

  @override
  State<EditLessonScreen> createState() => _EditLessonScreenState();
}

class _EditLessonScreenState extends State<EditLessonScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _classroomController = TextEditingController();
  final List<String> _dayNames = ['월', '화', '수', '목', '금', '토', '일'];
  int _selectedDayIndex = 0;
  TimeOfDay _selectedTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay? _endTime;
  bool _isSaving = false;
  bool _isSaved = false;
  Lesson? _savedLesson;

  @override
  void dispose() {
    _nameController.dispose();
    _classroomController.dispose();
    super.dispose();
  }

  Future<void> _saveLesson() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSaving) return;

    if (_endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('종료 시각을 선택해주세요.')),
      );
      return;
    }

    final startTotalMinutes = _selectedTime.hour * 60 + _selectedTime.minute;
    final endTotalMinutes = _endTime!.hour * 60 + _endTime!.minute;

    if (endTotalMinutes <= startTotalMinutes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('종료 시각은 시작 시각보다 늦어야 합니다.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      if (!_isSaved) {
        final name = _nameController.text.trim();
        final classroom = _classroomController.text.trim();
        final dayOfWeek = _selectedDayIndex + 1;

        final newLesson = Lesson.newLesson(
          name: name,
          dayOfWeek: dayOfWeek,
          startHour: _selectedTime.hour,
          startMinute: _selectedTime.minute,
          classroom: classroom,
          endHour: _endTime!.hour,
          endMinute: _endTime!.minute,
        );

        if (!newLesson.isValid()) {
          throw Exception("입력된 값이 유효하지 않습니다.");
        }

        final currentLessons = await widget.storageService.getLessons();
        final updatedLessons = [...currentLessons, newLesson];
        await widget.storageService.saveLessons(updatedLessons);
        
        if (mounted) {
          setState(() {
            _isSaved = true;
            _savedLesson = newLesson;
          });
        }
      }

      if (_savedLesson != null) {
        try {
          await widget.notificationService.scheduleLessonNotification(_savedLesson!);
          if (mounted) {
            Navigator.pop(context);
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("수업은 저장되었으나 알림 예약에 실패했습니다: $e")),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("저장 실패: $e")),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && mounted) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _selectEndTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _endTime ?? _selectedTime,
    );
    if (picked != null && mounted) {
      setState(() => _endTime = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('수업 등록'),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft), // 뒤로 가기 아이콘 변경
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isSaving
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16.0),
                children: [
                  TextFormField(
                    controller: _nameController,
                    enabled: !_isSaved,
                    decoration: const InputDecoration(labelText: '수업명'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return '수업명을 입력해주세요.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    initialValue: _selectedDayIndex,
                    decoration: const InputDecoration(labelText: '요일'),
                    items: List.generate(_dayNames.length, (index) {
                      return DropdownMenuItem(
                        value: index,
                        child: Text(_dayNames[index]),
                      );
                    }),
                    onChanged: _isSaved ? null : (value) {
                      if (value != null) setState(() => _selectedDayIndex = value);
                    },
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    leading: const Icon(LucideIcons.clock), // 시간 선택 아이콘 변경
                    title: Text("시작 시간: ${_selectedTime.format(context)}"),
                    onTap: _isSaved ? null : () => _selectTime(context),
                  ),
                  ListTile(
                    leading: const Icon(LucideIcons.clock),
                    title: Text(
                      _endTime != null
                          ? "종료 시간: ${_endTime!.format(context)}"
                          : "종료 시간 선택",
                      style: TextStyle(
                        color: _endTime != null ? Colors.black87 : Colors.grey,
                      ),
                    ),
                    onTap: _isSaved ? null : () => _selectEndTime(context),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _classroomController,
                    enabled: !_isSaved,
                    decoration: const InputDecoration(labelText: '강의실'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return '강의실을 입력해주세요.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _saveLesson,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    child: Text(_isSaved ? '알림 재예약하기' : '저장하기'),
                  ),
                ],
              ),
            ),
    );
  }
}
