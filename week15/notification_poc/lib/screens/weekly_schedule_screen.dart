import 'package:flutter/material.dart';
import 'package:notification_poc/models/lesson.dart';
import 'package:notification_poc/services/storage_service.dart';
import 'package:notification_poc/screens/all_lessons_screen.dart';
import 'package:notification_poc/screens/daily_lesson_list.dart';
import 'package:notification_poc/screens/weekly_schedule_grid.dart';
import 'package:notification_poc/utils/schedule_overlap.dart';
import 'package:notification_poc/utils/schedule_week.dart';

enum ScheduleLoadState { loading, success, empty, error }

class WeeklyScheduleScreen extends StatefulWidget {
  final StorageService storageService;
  final Future<void> Function(String)? onCancelLessonNotification;

  const WeeklyScheduleScreen({
    super.key,
    required this.storageService,
    this.onCancelLessonNotification,
  });

  @override
  State<WeeklyScheduleScreen> createState() => _WeeklyScheduleScreenState();
}

class _WeeklyScheduleScreenState extends State<WeeklyScheduleScreen> {
  ScheduleLoadState _loadState = ScheduleLoadState.loading;
  List<Lesson> _lessons = [];
  List<LessonPlacement> _placements = [];
  late ScrollController _verticalScrollController;

  @override
  void initState() {
    super.initState();
    _verticalScrollController = ScrollController(initialScrollOffset: 480.0);
    _loadLessons();
  }

  @override
  void dispose() {
    _verticalScrollController.dispose();
    super.dispose();
  }

  /// 수업 데이터를 불러오고 배치 목록을 계산합니다.
  Future<void> _loadLessons() async {
    setState(() => _loadState = ScheduleLoadState.loading);

    try {
      final lessons = await widget.storageService.getLessons();
      final placements = computeAllPlacements(lessons: lessons);

      if (!mounted) return;

      if (lessons.isEmpty) {
        setState(() {
          _lessons = [];
          _placements = [];
          _loadState = ScheduleLoadState.empty;
        });
      } else {
        setState(() {
          _lessons = lessons;
          _placements = placements;
          _loadState = ScheduleLoadState.success;
        });
      }
    } catch (e) {
      debugPrint('Error during lesson loading or placement calculation: $e');
      if (mounted) {
        setState(() => _loadState = ScheduleLoadState.error);
      }
    }
  }

  /// 수업 관리 화면(AllLessonsScreen)으로 이동하는 메서드
  Future<void> _navigateToManagement() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AllLessonsScreen(
          storageService: widget.storageService,
          onCancelLessonNotification: widget.onCancelLessonNotification,
        ),
      ),
    );

    if (!mounted) return;
    await _loadLessons();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      child: _buildBody(),
    );
  }

  Widget _buildBody() {
    switch (_loadState) {
      case ScheduleLoadState.loading:
        return const Center(child: CircularProgressIndicator());
      
      case ScheduleLoadState.error:
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 16),
              const Text('데이터를 불러오는 중 오류가 발생했습니다.'),
              TextButton(
                onPressed: _loadLessons,
                child: const Text('다시 시도'),
              ),
            ],
          ),
        );

      case ScheduleLoadState.empty:
        return const Center(
          child: Text('등록된 수업이 없습니다.'),
        );

      case ScheduleLoadState.success:
        return Column(
          children: [
            // 1. 격자 영역 (Expanded를 통해 나머지 공간을 차지)
            Expanded(
              child: WeeklyScheduleGrid(
                placements: _placements,
                verticalController: _verticalScrollController,
              ),
            ),

                  // 2. 하단 액션 버튼 영역 (세로 배치로 넘침 방지)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_lessons.any((l) => l.endHour == null || l.endMinute == null))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Text(
                          '종료 미정 수업은 수업 목록에서 확인할 수 있어요',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.grey[600],
                                fontStyle: FontStyle.italic,
                              ),
                        ),
                      ),
                    // 수업 목록 보기 버튼 (Primary Action)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _showDailyListSelector(context),
                        icon: const Icon(Icons.list, color: Colors.white),
                        label: const Text(
                          '수업 목록 보기',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF008FC4),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // 수업 관리 화면 이동 버튼 (Secondary Action)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _navigateToManagement,
                        icon: const Icon(Icons.edit, color: Color(0xFF15283B)),
                        label: const Text(
                          '수업 관리',
                          style: TextStyle(
                            color: Color(0xFF15283B),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF15283B), width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
    }
  }

  /// 요일 선택 및 DailyLessonList 표시 다이얼로그
  void _showDailyListSelector(BuildContext context) {
    // 선택된 요일 상태를 다이얼로그 생명주기에 맞춰 관리
    int selectedDay = DateTime.now().weekday;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.7,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text(
                    '요일별 수업 목록',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: List.generate(7, (index) {
                        final int day = index + 1;
                        final bool isSelected = selectedDay == day;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            label: Text(['월', '화', '수', '목', '금', '토', '일'][index]),
                            selected: isSelected,
                            onSelected: (bool selected) {
                              if (selected) {
                                setModalState(() => selectedDay = day);
                              }
                            },
                          ),
                        );
                      }),
                    ),
                  ),
                  const Divider(height: 32),
                  Expanded(
                    child: DailyLessonList(
                      allLessons: _lessons,
                      selectedDayOfWeek: selectedDay,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
