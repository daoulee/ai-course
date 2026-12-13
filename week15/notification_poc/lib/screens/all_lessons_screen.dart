import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/lesson.dart';
import '../services/firestore_lesson_repository.dart';

/// 모든 요일의 수업을 조회하고 관리하는 화면
class AllLessonsScreen extends StatefulWidget {
  final ILessonRepository storageService;
  final bool showAppBar;

  final Future<void> Function(String)? onCancelLessonNotification;

  const AllLessonsScreen({
    super.key,
    required this.storageService,
    this.showAppBar = true,
    this.onCancelLessonNotification,
  });

  @override
  State<AllLessonsScreen> createState() => _AllLessonsScreenState();
}

class _AllLessonsScreenState extends State<AllLessonsScreen> {
  List<Lesson> _lessons = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _isDeleting = false;
  int _selectedDay = DateTime.now().weekday;

  // 요일 숫자를 문자열로 변환하는 맵
  final Map<int, String> _dayMap = {
    1: '월',
    2: '화',
    3: '수',
    4: '목',
    5: '금',
    6: '토',
    7: '일',
  };

  @override
  void initState() {
    super.initState();
    // 초기 로딩 시 예외가 발생해도 화면이 죽지 않도록 호출
    _init();
  }

  Future<void> _init() async {
    await _fetchLessons();
  }

  /// 저장소로부터 전체 수업 목록을 불러옵니다.
  /// [true] 반환: 데이터 로딩 및 상태 업데이트 성공
  /// [false] 반환: 데이터 로딩 중 예외 발생 (에러 메시지 설정됨)
  Future<bool> _fetchLessons() async {
    if (!mounted) return false;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final lessons = await widget.storageService.getLessons();
      if (mounted) {
        setState(() {
          _lessons = lessons;
          _isLoading = false;
        });
        return true;
      }
      return false;
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
      return false;
    }
  }

  /// 수업 삭제 프로세스
  Future<void> _deleteLesson(String id) async {
    if (_isDeleting) return;

    setState(() => _isDeleting = true);

    try {
      // 1. 실제 데이터 삭제 시도
      await widget.storageService.deleteLesson(id);
      
      // 2. 알림 취소 콜백 호출 시도
      bool cancelNotificationSuccess = widget.onCancelLessonNotification != null;
      if (widget.onCancelLessonNotification != null) {
        try {
          await widget.onCancelLessonNotification!(id);
        } catch (e) {
          cancelNotificationSuccess = false;
        }
      }

      // 3. 삭제 성공 후 목록 재조회 시도 및 결과 확인
      final success = await _fetchLessons();
      
      if (mounted) {
        if (success) {
          // 재조회까지 성공한 경우
          if (cancelNotificationSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("삭제되었습니다.")),
            );
          } else {
            // 알림 취소는 실패했지만 데이터는 삭제됨
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("수업은 삭제되었으나 알림 취소에 실패했습니다.")),
            );
          }
        } else {
          // 삭제는 되었으나 재조회(getLessons)에서 에러가 난 경우
          // (이미 _fetchLessons 내부에서 _errorMessage를 설정함)
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("삭제는 완료되었으나 목록을 불러오지 못했습니다.")),
          );
        }
      }
    } catch (e) {
      // 3. 삭제 자체(Storage 단계)가 실패한 경우
      // 이 경우 알림 취소는 호출되지 않음
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("삭제 실패: $e")),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDeleting = false);
      }
    }
  }

  void _confirmDelete(Lesson lesson) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("수업 삭제"),
        content: Text("${lesson.name} 수업을 삭제하시겠습니까?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("취소"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // 다이얼로그 닫기
              _deleteLesson(lesson.id);
            },
            child: const Text("삭제", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(
              title: const Text("전체 수업 관리"),
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              elevation: 0,
            )
          : null,
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(LucideIcons.alertCircle, color: Colors.red, size: 48),
              const SizedBox(height: 16),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _fetchLessons, 
                child: const Text("다시 시도"),
              ),
            ],
          ),
        ),
      );
    }

    final List<Lesson> filteredLessons;
    if (widget.showAppBar) {
      filteredLessons = _lessons;
    } else {
      final List<Lesson> dayLessons = _lessons
          .where((l) => l.dayOfWeek == _selectedDay)
          .toList();
      dayLessons.sort((a, b) {
        final aTime = DateTime(2000, 1, 1, a.startHour, a.startMinute);
        final bTime = DateTime(2000, 1, 1, b.startHour, b.startMinute);
        return aTime.compareTo(bTime);
      });
      filteredLessons = dayLessons;
    }

    return Column(
      children: [
        if (!widget.showAppBar) _buildDaySelector(),
        Expanded(
          child: _buildLessonList(filteredLessons),
        ),
      ],
    );
  }

  Widget _buildDaySelector() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      color: Colors.grey.shade100,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(7, (index) {
            final day = index + 1;
            final isSelected = _selectedDay == day;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                label: Text(_dayMap[day]!),
                selected: isSelected,
                onSelected: (selected) {
                  if (selected) {
                    setState(() => _selectedDay = day);
                  }
                },
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildLessonList(List<Lesson> lessons) {
    if (lessons.isEmpty) {
      return const Center(child: Text("등록된 수업이 없습니다."));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: lessons.length,
      itemBuilder: (context, index) {
        final lesson = lessons[index];
        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: ListTile(
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF007FB5).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  _dayMap[lesson.dayOfWeek] ?? "${lesson.dayOfWeek}",
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF007FB5)),
                ),
              ),
            ),
            title: Text(lesson.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text("${lesson.startHour.toString().padLeft(2, '0')}:${lesson.startMinute.toString().padLeft(2, '0')} | ${lesson.classroom}"),
            trailing: IconButton(
              icon: const Icon(LucideIcons.trash2, size: 20, color: Colors.redAccent),
              onPressed: () => _confirmDelete(lesson),
            ),
          ),
        );
      },
    );
  }
}
