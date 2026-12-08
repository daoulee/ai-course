import 'package:flutter/material.dart';
import 'package:notification_poc/models/lesson.dart';
import 'package:notification_poc/utils/schedule_overlap.dart';

class WeeklyScheduleGrid extends StatelessWidget {
  final double hourHeight;
  final List<LessonPlacement> placements;
  final ScrollController? verticalController;

  const WeeklyScheduleGrid({
    super.key,
    this.hourHeight = 60.0,
    this.placements = const [],
    this.verticalController,
  });

  static const double timeAxisWidth = 42.0;
  static const List<String> weekdays = ['월', '화', '수', '목', '금'];

  @override
  Widget build(BuildContext context) {
    final weekdayPlacements = placements.where((placement) {
      final lesson = placement.lesson;
      return lesson.dayOfWeek >= DateTime.monday &&
          lesson.dayOfWeek <= DateTime.friday &&
          lesson.endHour != null &&
          lesson.endMinute != null;
    }).toList();

    if (weekdayPlacements.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('시간표에 표시할 수업이 없습니다.'),
      );
    }

    // 시작 시각은 내림하고 종료 시각은 올림하여 표시 범위를 구합니다.
    int startHour = weekdayPlacements.first.lesson.startHour;
    int endHour = startHour;
    for (final placement in weekdayPlacements) {
      final lesson = placement.lesson;
      final int roundedEnd = lesson.endHour! + (lesson.endMinute == 0 ? 0 : 1);
      if (lesson.startHour < startHour) startHour = lesson.startHour;
      if (roundedEnd > endHour) endHour = roundedEnd;
    }

    final int hourCount = endHour - startHour;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxHeight <= 0 || !constraints.maxHeight.isFinite) {
          return const Center(
            child: Text(
              '유효한 높이가 제공되지 않았습니다.',
              style: TextStyle(color: Colors.red),
            ),
          );
        }

        final double timeWidth = constraints.maxWidth < timeAxisWidth
            ? constraints.maxWidth
            : timeAxisWidth;
        final double dayWidth = (constraints.maxWidth - timeWidth) / weekdays.length;

        return Container(
          color: Colors.white,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(timeWidth),
              Flexible(
                child: SingleChildScrollView(
                  controller: verticalController,
                  primary: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: constraints.maxWidth,
                        height: hourCount * hourHeight,
                        child: Stack(
                          children: [
                            _buildGridLines(timeWidth, hourCount),
                            _buildTimeAxis(timeWidth, startHour, hourCount),
                            ..._buildLessonCards(
                              context, weekdayPlacements, timeWidth, dayWidth, startHour,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: timeWidth,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: _buildHourLabel(endHour),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 수업이 겹치면 같은 요일 열 안에서 너비를 나눠 배치합니다.
  List<Widget> _buildLessonCards(
    BuildContext context,
    List<LessonPlacement> placements,
    double timeWidth,
    double dayWidth,
    int startHour,
  ) {
    return placements.map((placement) {
      final lesson = placement.lesson;
      final double width = dayWidth / placement.columnCount;
      final double left = timeWidth +
          (lesson.dayOfWeek - 1) * dayWidth + placement.columnIndex * width;
      final int startMinutes = lesson.startHour * 60 + lesson.startMinute;
      final int endMinutes = lesson.endHour! * 60 + lesson.endMinute!;
      final double top = (startMinutes - startHour * 60) / 60 * hourHeight;
      final double height = (endMinutes - startMinutes) / 60 * hourHeight;

      return Positioned(
        left: left,
        top: top,
        width: width,
        height: height,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _showLessonDetails(context, lesson),
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: Colors.blue[100],
              borderRadius: BorderRadius.circular(2),
              border: Border.all(color: Colors.blue, width: 0.5),
            ),
            child: ClipRect(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final textScaler = MediaQuery.textScalerOf(context);
                  final double twoLines =
                      (textScaler.scale(11) + textScaler.scale(10)) * 1.2;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(
                        child: Text(
                          lesson.name,
                          style: const TextStyle(
                            fontSize: 11,
                            height: 1.2,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF15283B),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (constraints.maxHeight >= twoLines)
                        Text(
                          lesson.classroom,
                          style: TextStyle(fontSize: 10, height: 1.2, color: Colors.blue[800]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
    }).toList();
  }

  /// 수업 상세 정보를 보여주는 다이얼로그
  void _showLessonDetails(BuildContext context, Lesson lesson) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(lesson.name),
        content: Text(
          '시간: ${lesson.startHour.toString().padLeft(2, '0')}:${lesson.startMinute.toString().padLeft(2, '0')} ~ '
          '${lesson.endHour!.toString().padLeft(2, '0')}:${lesson.endMinute!.toString().padLeft(2, '0')}\n'
          '강의실: ${lesson.classroom}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('닫기'),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(double timeWidth) {
    return Container(
      height: 34,
      color: const Color(0xFFF8F9FA),
      child: Row(
        children: [
          SizedBox(width: timeWidth),
          for (final day in weekdays)
            Expanded(
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(right: BorderSide(color: Colors.grey[300]!)),
                ),
                child: Text(
                  day,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: Color(0xFF15283B),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHourLabel(int hour) {
    return Text(
      '${hour.toString().padLeft(2, '0')}:00',
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 10, color: Color(0xFF536173)),
    );
  }

  Widget _buildTimeAxis(double timeWidth, int startHour, int hourCount) {
    return Positioned(
      left: 0,
      top: 0,
      bottom: 0,
      width: timeWidth,
      child: Container(
        color: const Color(0xFFF8F9FA),
        child: Column(
          children: List.generate(
            hourCount,
            (index) => Container(
              height: hourHeight,
              alignment: Alignment.topCenter,
              padding: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(color: Colors.grey[300]!),
                  bottom: BorderSide(color: Colors.grey[200]!),
                ),
              ),
              child: _buildHourLabel(startHour + index),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGridLines(double timeWidth, int hourCount) {
    return Container(
      margin: EdgeInsets.only(left: timeWidth),
      child: Stack(
        children: [
          Row(
            children: List.generate(
              weekdays.length,
              (index) => Expanded(
                child: Container(
                  height: double.infinity,
                  decoration: BoxDecoration(
                    border: Border(right: BorderSide(color: Colors.grey[200]!)),
                  ),
                ),
              ),
            ),
          ),
          Column(
            children: List.generate(
              hourCount,
              (index) => Container(
                height: hourHeight,
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
