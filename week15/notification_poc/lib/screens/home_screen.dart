import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/lesson.dart';
import '../models/student_profile.dart';
import '../notification_service.dart';

import '../services/firestore_lesson_repository.dart';
import '../utils/lesson_calculator.dart';
import 'all_lessons_screen.dart';
import 'package:notification_poc/screens/weekly_schedule_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/student_info_storage.dart';
import '../screens/settings/notification_settings_screen.dart';
import '../services/class_notification_settings_manager.dart';
import 'student_info_edit_screen.dart';
import 'virtual_student_qr_screen.dart';
import '../widgets/student_id_card.dart';
import 'attendance_demo_screen.dart';
import 'cafeteria_official_screen.dart';
import 'shuttle_official_screen.dart';

/// 홈 화면: 다음 수업 요약, 오늘 수업 리스트 및 전체 수업 관리
class HomeScreen extends StatefulWidget {
  final ILessonRepository storageService;
  final Future<void> Function() onNavigateToEdit;
  final VoidCallback onNavigateToPoc;
  final StudentProfile? authenticatedProfile;
  final VoidCallback? onLogout;
  final Future<void> Function(String)? onCancelLessonNotification;
  final Future<void> Function()? onNotificationSettingsSaved;

  const HomeScreen({
    super.key,
    required this.storageService,
    required this.onNavigateToEdit,
    required this.onNavigateToPoc,
    this.authenticatedProfile,
    this.onLogout,
    this.onCancelLessonNotification,
    this.onNotificationSettingsSaved,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _currentTab = 1; // 1: Home
  String _notificationStatusText = '알림 권한 확인 중…';
  List<Lesson> _allLessons = [];
  List<Lesson> _todayLessons = [];
  NextLessonResult? _nextLessonResult;
  bool _isLoading = true;
  String? _errorMessage;
  // 학생 정보 상태 필드
  late StudentInfoStorage _studentInfoStorage;
  String _studentName = '';
  String _studentDept = '';
  String _studentId = '';

  // 알림 설정 매니저
  late ClassNotificationSettingsManager _settingsManager;

  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initStudentInfoStorage(); // 학생 정보 저장소 초기화 추가
    _startAutoRefresh();
    _loadLessons();
  }

  Future<void> _initStudentInfoStorage() async {
    final prefs = await SharedPreferences.getInstance();
    _studentInfoStorage = StudentInfoStorage(prefs);
    _settingsManager = ClassNotificationSettingsManager(prefs);
    _loadStudentInfo(); // 학생 정보 로드
  }

  void _loadStudentInfo() {
    final info = _studentInfoStorage.getStudentInfo();
    setState(() {
      _studentName = info['name'] ?? '';
      _studentDept = info['dept'] ?? '';
      _studentId = info['id'] ?? '';
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadLessons();
      if (_currentTab == 3) _checkNotificationPermission();
    }
  }

  void _startAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) _loadLessons();
    });
  }

  Future<void> _loadLessons() async {
    if (!mounted) return;

    if (_allLessons.isEmpty) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final lessons = await widget.storageService.getLessons();
      if (mounted) {
        setState(() {
          _allLessons = lessons;
          _processData();
          _isLoading = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _processData() {
    final now = DateTime.now();
    final currentDay = now.weekday;
    _nextLessonResult = LessonCalculator.findNextLesson(now, _allLessons);
    _todayLessons = _allLessons
        .where((l) => l.dayOfWeek == currentDay)
        .toList()
      ..sort((a, b) {
        final aTime = DateTime(now.year, now.month, now.day, a.startHour, a.startMinute);
        final bTime = DateTime(now.year, now.month, now.day, b.startHour, b.startMinute);
        return aTime.compareTo(bTime);
      });
  }

  // --- UI Components ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Image.asset(
              'assets/images/previews/preview_white.png',
              width: 32,
              height: 32,
              errorBuilder: (_, __, ___) => const Icon(LucideIcons.graduationCap, color: Color(0xFF007FB5)),
            ),
            const SizedBox(width: 10),
            const Text('대출', style: TextStyle(color: Color(0xFF152337), fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.qrCode, color: Color(0xFF007FB5)),
            tooltip: '전자출결',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AttendanceDemoScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(LucideIcons.settings, color: Color(0xFF007FB5)),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                builder: (context) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        leading: const Icon(LucideIcons.bell),
                        title: const Text('알림 테스트'),
                        onTap: () {
                          Navigator.pop(context);
                          widget.onNavigateToPoc();
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF007FB5),
        unselectedItemColor: Colors.grey.shade500,
        showUnselectedLabels: true,
        currentIndex: _currentTab,
        elevation: 0,
        onTap: (index) {
          if (index != 0 && _currentTab == 0) {
            _loadLessons();
          }
          setState(() {
            _currentTab = index;
          });
          if (index == 3) _checkNotificationPermission();
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(LucideIcons.calendar),
            label: '시간표',
          ),
          BottomNavigationBarItem(
            icon: Icon(LucideIcons.home),
            label: '홈',
          ),
          BottomNavigationBarItem(
            icon: Icon(LucideIcons.user),
            label: '학생 정보',
          ),
          BottomNavigationBarItem(
            icon: Icon(LucideIcons.settings),
            label: '설정',
          ),
        ],
      ),
      body: _buildCurrentTabContent(),
    );
  }

  Widget _buildCurrentTabContent() {
    switch (_currentTab) {
      case 1:
        return _buildBody();
      case 0:
        return WeeklyScheduleScreen(
          storageService: widget.storageService,
          onCancelLessonNotification: widget.onCancelLessonNotification,
        );
      case 2:
        return _buildStudentInfoView();
      case 3:
        return _buildSettingsView();
      default:
        return _buildBody();
    }
  }

  Future<void> _checkNotificationPermission() async {
    try {
      final isGranted =
          await NotificationService().isNotificationPermissionGranted();
      if (!mounted) return;
      setState(() {
        _notificationStatusText = isGranted ? '알림 허용됨' : '알림 꺼짐';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _notificationStatusText = '알림 권한 확인 실패';
      });
    }
  }

  Widget _buildSettingsView() {
    final profile = widget.authenticatedProfile;
    final onLogout = widget.onLogout;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          leading: const Icon(LucideIcons.user),
          title: Text(profile?.name ?? '로그인 정보 없음'),
          subtitle: profile == null ? null : Text(profile.department),
        ),
        ListTile(
          leading: const Icon(Icons.notifications_outlined),
          title: const Text('수업 알림'),
          subtitle: InkWell(
            onTap: () async {
              if (profile == null) return;
              final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (context) => NotificationSettingsScreen(
                    profile: profile,
                    settingsManager: _settingsManager,
                  ),
                ),
              );
              if (mounted) {
                if (result == true && widget.onNotificationSettingsSaved != null) {
                  await widget.onNotificationSettingsSaved!();
                }
                _checkNotificationPermission();
              }
            },
            child: Text(_notificationStatusText, style: const TextStyle(color: Color(0xFF007FB5))),
          ),
        ),
        if (onLogout != null)
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('로그아웃'),
            onTap: onLogout,
          ),
      ],
    );
  }

  Widget _buildStudentInfoView() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SizedBox(height: 8),
        StudentIdCard(
          name: widget.authenticatedProfile?.name ?? _studentName,
          department: widget.authenticatedProfile?.department ?? _studentDept,
          studentId: widget.authenticatedProfile?.studentId ?? _studentId,
          accountUid: widget.authenticatedProfile?.uid,
        ),
        if (widget.authenticatedProfile == null)
          GestureDetector(
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const StudentInfoEditScreen()),
              );
              if (mounted) _loadStudentInfo();
            },
            child: _buildStudentCard(LucideIcons.user, "학생 정보 수정", _studentName.isNotEmpty ? _studentName : "정보 연동 전"),
          ),
        GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const VirtualStudentQrScreen()),
          ),
          child: _buildStudentCard(LucideIcons.qrCode, "학생증 QR"),
        ),
        if (widget.onLogout != null)
          TextButton(
            onPressed: widget.onLogout,
            child: const Text("로그아웃"),
          ),
      ],
    );
  }

  Widget _buildStudentCard(IconData icon, String title, [String? subtitle]) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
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
          child: Icon(icon, color: const Color(0xFF007FB5), size: 24),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: subtitle == null
            ? null
            : Text(subtitle, style: const TextStyle(color: Colors.grey)),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_errorMessage != null) return _buildErrorView();
    if (_allLessons.isEmpty) return _buildEmptyView();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_nextLessonResult != null) _buildNextLessonCard(),
        const SizedBox(height: 24),
        _buildSectionHeader(
          LucideIcons.calendar, 
          "오늘의 수업",
          trailing: TextButton(
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => AllLessonsScreen(storageService: widget.storageService, onCancelLessonNotification: widget.onCancelLessonNotification)),
              );
              _loadLessons();
            },
            child: const Text("전체 수업 보기", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF007FB5))),
          ),
        ),
        const SizedBox(height: 8),
        if (_todayLessons.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text("오늘 예정된 수업이 없습니다.", style: TextStyle(color: Colors.grey)),
          )
        else
          ..._todayLessons.map((l) => _buildLessonCard(l)),
        const SizedBox(height: 16),
        _buildAddLessonButton(),
        const SizedBox(height: 24),
        _buildSchoolLifeSection(),
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _buildSchoolLifeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(LucideIcons.graduationCap, "학교생활"),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildInfoCard(
                LucideIcons.utensils,
                "학식 안내",
                subtitle: "야미에서 메뉴 확인",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const CafeteriaOfficialScreen()),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildInfoCard(
                LucideIcons.bus,
                "셔틀버스 안내",
                subtitle: "공식 운행 안내 보기",
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ShuttleOfficialScreen()),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInfoCard(IconData icon, String title, {String? subtitle, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: const Color(0xFF007FB5), size: 24),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF152337)),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNextLessonCard() {
    final result = _nextLessonResult!;
    final lesson = result.lesson;
    final time = result.occurrenceTime;

    final List<String> dayNames = ['', '월', '화', '수', '목', '금', '토', '일'];
    final String dayStr = dayNames[time.weekday];
    
    String dateLabel = "다음 수업";
    // 날짜와 요일, 시각을 정확히 조합하여 표시
    // (기존 로직은 유지하되 dateLabel만 변경)

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Left side: Lesson Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(dateLabel, style: const TextStyle(color: Color(0xFF152337), fontSize: 14)),
                  const SizedBox(height: 8),
                  Text(
                    lesson.name,
                    style: const TextStyle(color: Color(0xFF152337), fontSize: 22, fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  // Date/Time Row
                  Row(
                    children: [
                      const Icon(LucideIcons.clock, color: Color(0xFF152337), size: 16),
                      const SizedBox(width: 4),
                      Text(
                        "${time.month}/${time.day.toString().padLeft(2, '0')} ($dayStr) ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}",
                        style: const TextStyle(color: Color(0xFF152337), fontSize: 15),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Classroom Row (New Line)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(LucideIcons.mapPin, color: Color(0xFF152337), size: 16),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          lesson.classroom,
                          style: const TextStyle(color: Color(0xFF152337), fontSize: 15),
                          softWrap: true, // Allows wrapping
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Vertical Divider
            VerticalDivider(width: 1, thickness: 1, color: Colors.grey[200]),
            // Right side: Profile Info
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircleAvatar(
                    radius: 20,
                    backgroundColor: Color(0xFFF0F0F0),
                    child: Icon(LucideIcons.user, color: Color(0xFF152337), size: 24),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    "교수 정보 없음",
                    style: TextStyle(color: Color(0xFF152337), fontSize: 11),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(IconData icon, String title, {Widget? trailing}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: Colors.black54),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black54)),
          ],
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _buildLessonCard(Lesson lesson) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
      child: ListTile(
        leading: Container(
          width: 40, height: 40,
          decoration: BoxDecoration(color: const Color(0xFF007FB5).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
          child: Center(child: Text("${lesson.dayOfWeek}", style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF007FB5)))),
        ),
        title: Text(lesson.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text("${lesson.startHour.toString().padLeft(2, '0')}:${lesson.startMinute.toString().padLeft(2, '0')} | ${lesson.classroom}"),
        trailing: IconButton(
          icon: const Icon(LucideIcons.trash2, size: 18, color: Colors.redAccent),
          onPressed: () => _confirmDelete(lesson),
        ),
      ),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.calendarOff, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text("등록된 수업이 없습니다.", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black54)),
          const SizedBox(height: 8),
          const Text("아래 버튼을 눌러 수업을 추가하세요.", style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 24),
          _buildAddLessonButton(),
        ],
      ),
    );
  }

  Widget _buildAddLessonButton() {
    return ElevatedButton.icon(
      onPressed: () async {
        await widget.onNavigateToEdit();
        _loadLessons();
      },
      icon: const Icon(LucideIcons.plusCircle, color: Color(0xFF007FB5)),
      label: const Text("수업 등록", style: TextStyle(color: Color(0xFF007FB5))),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFE4F1F8),
        minimumSize: const Size(double.infinity, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }


  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(LucideIcons.alertCircle, color: Colors.red, size: 48),
            const SizedBox(height: 16),
            Text("오류 발생: $_errorMessage", textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: _loadLessons, child: const Text("다시 시도")),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(Lesson lesson) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("수업 삭제"),
        content: Text("${lesson.name} 수업을 삭제하시겠습니까?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("취소")),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _handleDelete(lesson.id);
            },
            child: const Text("삭제", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _handleDelete(String id) async {
    try {
      await widget.storageService.deleteLesson(id);
      
      // 저장소 삭제 성공 후 로직
      bool cancelFailed = widget.onCancelLessonNotification == null;
      if (widget.onCancelLessonNotification != null) {
        try {
          await widget.onCancelLessonNotification!(id);
        } catch (e) {
          cancelFailed = true;
        }
      }

      await _loadLessons();

      if (mounted) {
        if (cancelFailed) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("수업은 삭제되었으나 알림 취소에 실패했습니다.")),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("삭제 실패: $e")));
      }
    }
  }
}