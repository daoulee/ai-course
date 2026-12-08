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

  // 규격 상수
  static const double timeAxisWidth = 48.0;
  static const double dayColumnWidth = 66.0;
  static const double totalWidth = timeAxisWidth + (dayColumnWidth * 7);
  static const int totalHours = 24;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 1. 부모 높이 유효성 검사
        if (constraints.maxHeight <= 0 || !constraints.maxHeight.isFinite) {
          return const Center(
            child: Text(
              '유효한 높이가 제공되지 않았습니다.',
              style: TextStyle(color: Colors.red),
            ),
          );
        }

        // 2. 격자 콘텐츠의 총 높이 (24시간 분량)
        final double gridContentHeight = totalHours * hourHeight;

        return Container(
          color: Colors.white,
          // 가로 스크롤을 담당하는 컨테이너
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: totalWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // [A] 요일 머리글 영역 (가로 스크롤에 포함됨)
                  _buildHeader(),

                  // [B] 세로 스크롤 영역 (시간축 + 격자 + 24:00 표시)
                  Expanded(
                    child: SingleChildScrollView(
                      controller: verticalController,
                      scrollDirection: Axis.vertical,
                      child: Column(
                        children: [
                          // 격자 본문 (Stack을 사용하여 레이어 구성)
                          SizedBox(
                            height: gridContentHeight,
                            child: Stack(
                              children: [
                                _buildGridLines(), // 배경 격자선
                                _buildTimeAxis(),  // 왼쪽 시간축
                                ..._buildLessonCards(context, placements),
                              ],
                            ),
                          ),
                          
                          // 24:00 표시 영역 (격자 바로 아래, 세로 스크롤에 포함됨)
                          Container(
                            height: 20,
                            width: double.infinity,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              '24:00',
                              style: TextStyle(
                                fontSize: 10, 
                                color: Colors.grey[400],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// 수업 막대 레이어: 할당된 위치에 파란색 막대를 배치합니다.
  List<Widget> _buildLessonCards(BuildContext context, List<LessonPlacement> placements) {
    return placements.map((placement) {
      final lesson = placement.lesson;

      // 1. 좌표 및 너비 계산 (할당된 열 내에 정확히 배치)
      final double left = (lesson.dayOfWeek - 1) * dayColumnWidth +
          timeAxisWidth +
          (placement.columnIndex * (dayColumnWidth / placement.columnCount));

      final double top = (lesson.startHour * 60 + lesson.startMinute) / 60 * hourHeight;

      // 종료 시각이 없는 수업은 전달되지 않는다고 가정하므로 ! 사용
      final int durationMinutes = (lesson.endHour! * 60 + lesson.endMinute!) -
          (lesson.startHour * 60 + lesson.startMinute);
      final double height = (durationMinutes / 60) * hourHeight;

      return Positioned(
        left: left,
        top: top,
        width: dayColumnWidth / placement.columnCount,
        height: height,
        child: GestureDetector(
          onTap: () => _showLessonDetails(context, lesson),
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: Colors.blue[100],
              borderRadius: BorderRadius.circular(2),
              border: Border.all(color: Colors.blue, width: 0.5),
            ),
            child: ClipRect( // overflow 방지
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // 텍스트 2줄과 패딩을 고려했을 때 실질적인 높이 판단
                  // fontSize 10 + 8 = 18, padding 4 -> 약 22 이상일 때 두 줄 가능
                  // 글자 크기가 커질 경우를 대비해 constraints.maxHeight를 사용
                  final double availableHeight = constraints.maxHeight;
                  
                  // TextPainter를 사용하여 텍스트가 차지하는 높이를 계산 (Font size & Line height 고려)
                  // 여기서는 단순화를 위해 임계값을 사용하되, 요구사항에 맞춰 조정
                  // 요구사항: "글자 배율을 반영한 실제 공간에 두 줄이 들어갈 때만 시작 시각을 표시"
                  
                  // 1단계: 수업명 표시 (무조건)
                  // 2단계: 만약 (수업명 높이 + 시간 높이 + 패딩) <= availableHeight 이면 시간 표시
                  
                  // 간편 구현을 위해 height 기반으로 판단하되, 
                  // 실제로는 MediaQuery.textScaleFactor를 고려해야 함.
                  final double textScale = MediaQuery.of(context).textScaleFactor;
                  final double fontSizeName = 10.0 * textScale;
                  final double fontSizeTime = 8.0 * textScale;
                  final double lineSpacing = 2.0; // 대략적인 간격
                  final double requiredHeightForTwoLines = (fontSizeName + fontSizeTime + lineSpacing) + 4.0; // +4는 패딩

                  final bool canShowTwoLines = availableHeight >= requiredHeightForTwoLines;

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Text(
                        lesson.name,
                        style: TextStyle(
                          fontSize: fontSizeName,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF15283B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (canShowTwoLines)
                        Text(
                          '${lesson.startHour.toString().padLeft(2, '0')}:${lesson.startMinute.toString().padLeft(2, '0')}',
                          style: TextStyle(
                            fontSize: fontSizeTime,
                            color: Colors.blue[800],
                          ),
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

  /// 요일 머리글 위젯
  Widget _buildHeader() {
    return Container(
      height: 40,
      color: const Color(0xFFF8F9FA),
      child: Row(
        children: [
          // 시간축 영역과 일치시키기 위한 빈 공간
          const SizedBox(width: timeAxisWidth),
          // 월~일 요일 표시
          for (int i = 0; i < 7; i++)
            Container(
              width: dayColumnWidth,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(color: Colors.grey[300]!),
                ),
              ),
              child: Text(
                ['월', '화', '수', '목', '금', '토', '일'][i],
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Color(0xFF15283B),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 왼쪽 시간축 위젯 (00:00 ~ 23:00)
  Widget _buildTimeAxis() {
    return Positioned(
      left: 0,
      top: 0,
      bottom: 0,
      width: timeAxisWidth,
      child: Container(
        color: const Color(0xFFF8F9FA),
        child: ListView.builder(
          physics: const NeverScrollableScrollPhysics(), // 격자와 동기화를 위해 스크롤 금지
          itemCount: totalHours,
          itemBuilder: (context, index) {
            final String timeLabel = index.toString().padLeft(2, '0') + ':00';
            return Container(
              height: hourHeight,
              alignment: Alignment.topCenter,
              padding: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(color: Colors.grey[300]!),
                  bottom: BorderSide(color: Colors.grey[200]!),
                ),
              ),
              child: Text(
                timeLabel,
                style: TextStyle(
                  fontSize: 10, 
                  color: const Color(0xFF15283B).withOpacity(0.6),
                  fontWeight: FontWeight.w500,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// 배경 격자선 위젯
  Widget _buildGridLines() {
    return Container(
      // 시간축 영역을 제외한 나머지 영역에만 격자 표시
      margin: const EdgeInsets.only(left: timeAxisWidth),
      child: Stack(
        children: [
          // 세로 격자선 (요일 구분)
          Row(
            children: List.generate(
              7,
              (index) => Container(
                width: dayColumnWidth,
                height: double.infinity,
                decoration: BoxDecoration(
                  border: Border(
                    right: BorderSide(color: Colors.grey[200]!),
                  ),
                ),
              ),
            ),
          ),
          // 가로 격자선 (시간 구분 - 24개의 라인)
          Column(
            children: List.generate(
              totalHours,
              (index) => Container(
                height: hourHeight,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.grey[200]!),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
