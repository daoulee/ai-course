import 'package:flutter/material.dart';
import 'package:notification_poc/models/lesson.dart';

class DailyLessonList extends StatelessWidget {
  final List<Lesson> allLessons;
  final int selectedDayOfWeek;

  const DailyLessonList({
    super.key,
    required this.allLessons,
    required this.selectedDayOfWeek,
  });

  @override
  Widget build(BuildContext context) {
    // 1. 선택된 요일에 해당하는 수업만 필터링 및 시작 시각 순 정렬
    final dayLessons = allLessons.where((lesson) {
      return lesson.dayOfWeek == selectedDayOfWeek;
    }).toList();

    dayLessons.sort((a, b) {
      if (a.startHour != b.startHour) return a.startHour.compareTo(b.startHour);
      return a.startMinute.compareTo(b.startMinute);
    });

    return Container(
      width: double.infinity,
      // 호출하는 쪽에서 유한한 높이를 제공하므로 내부 스크롤이 가능함
      child: dayLessons.isEmpty
          ? _buildEmptyState()
          : ListView.separated(
              itemCount: dayLessons.length,
              separatorBuilder: (context, index) => const Divider(height: 24),
              itemBuilder: (context, index) {
                return _buildLessonItem(dayLessons[index]);
              },
            ),
    );
  }

  // 수업이 없는 경우의 안내 위젯
  Widget _buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32.0),
        child: Text(
          '등록된 수업이 없습니다.',
          style: TextStyle(color: Colors.grey, fontSize: 14),
        ),
      ),
    );
  }

  // 개별 수업 아이템 위젯
  Widget _buildLessonItem(Lesson lesson) {
    final String startTime =
        '${lesson.startHour.toString().padLeft(2, '0')}:${lesson.startMinute.toString().padLeft(2, '0')}';

    // 종료 시각 처리
    final String endTime;
    if (lesson.endHour == null || lesson.endMinute == null) {
      endTime = '종료 미정';
    } else {
      endTime = '${lesson.endHour!.toString().padLeft(2, '0')}:${lesson.endMinute!.toString().padLeft(2, '0')}';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          lesson.name,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$startTime ~ $endTime | 강의실: ${lesson.classroom}',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[700],
          ),
        ),
      ],
    );
  }
}
