import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/storage_service.dart';
import 'screens/home_screen.dart';
import 'screens/edit_lesson_screen.dart';
import 'screens/notification_poc_screen.dart';
import 'screens/student_app_entry.dart';

void main() {
  // Flutter 엔진 초기화
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '대출',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF007FB5)),
        useMaterial3: true,
        splashFactory: defaultTargetPlatform == TargetPlatform.iOS 
            ? NoSplash.splashFactory 
            : null,
      ),
      // RootWrapper가 앱의 초기화 상태 및 화면 전환을 담당함
      home: const StudentAppEntry(),
    );
  }
}

/*
/// 앱 초기화 상태를 관리하고 스플래시 유지 및 화면 전환을 담당하는 Wrapper
class RootWrapper extends StatefulWidget {
  const RootWrapper({super.key});

  @override
  State<RootWrapper> createState() => _RootWrapperState();
}

class _RootWrapperState extends State<RootWrapper>
  late StorageService _storageService;
  late NotificationService _notificationService;
  late LessonNotificationService _lessonNotificationService;
  late NotificationIdStore _idStore;
  bool _isInitialized = false;
  bool _isTransitioning = false; // 애니메이션 진행 중 터치 방지용
  String? _errorMessage;

  // AnimationController를 활용한 커스텀 페이드 전환
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // 초기화 시도마다 고유 ID를 부여하여 Race Condition 방지
  int _currentSessionId = 0;

  late StorageService _storageService;
  late NotificationService _notificationService;
  late LessonNotificationService _lessonNotificationService;
  late NotificationIdStore _idStore;
  bool _isInitialized = false;
  bool _isTransitioning = false; // 애니메이션 진행 중 터치 방지용
  String? _errorMessage;

  // AnimationController를 활용한 커스텀 페이드 전환
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // 초기화 시도마다 고유 ID를 부여하여 Race Condition 방지
  int _currentSessionId = 0;

    with SingleTickerProviderStateMixin {
  late StorageService _storageService;
  bool _isInitialized = false;
  bool _isTransitioning = false; // 애니메이션 진행 중 터치 방지용
  String? _errorMessage;

  // AnimationController를 활용한 커스텀 페이드 전환
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // 초기화 시도마다 고유 ID를 부여하여 Race Condition 방지
  int _currentSessionId = 0;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    // 0.0(투명)에서 1.0(불투명)으로 변화하는 애니메이션
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
         // 2. 초기화 작업과 1초 대기를 병렬로 실행하고 둘 다 완료될 때까지 기다림
         final results = await Future.wait([
           _performInitWork(),
           Future.delayed(const Duration(seconds: 1)),
         ]);

         // 3. 결과물(StorageService, NotificationService 등) 추출
         final storageService = results[0] as StorageService;
         final notificationService = results[1] as NotificationService;
         final prefs = await SharedPreferences.getInstance();
         
         // NotificationIdStore 생성
         final idStore = NotificationIdStore(prefs);
         final lessonNotificationService = LessonNotificationService(
           notificationService: notificationService,
           idStore: idStore,
         );

         // 4. 현재 세션이 여전히 유효하고 위젯이 마운트되어 있다면 전환 애니메이션 실행
         if (mounted && _currentSessionId == sessionId) {
           _storageService = storageService;
           _notificationService = notificationService;
           _idStore = idStore;
           _lessonNotificationService = lessonNotificationService;
           await _runTransition(sessionId);
           
           // [추가] 앱 시작 시 모든 수업의 알림 재등록 (재시작 대응)
           final lessons = await _storageService.getLessons();
           await _lessonNotificationService.rescheduleAllNotifications(lessons);
         }
       } catch (e) {

    );
    _startInitialization();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  /// 앱 시작 시 실행되는 초기화 프로세스
  Future<void> _startInitialization() async {
    if (!mounted) return;

    // 재시도 시 상태 및 에러 초기화
         // 2. 초기화 작업과 1초 대기를 병렬로 실행하고 둘 다 완료될 때까지 기다림
         final results = await Future.wait([
           _performInitWork(),
           Future.delayed(const Duration(seconds: 1)),
         ]);

         // 3. 결과물(StorageService, NotificationService 등) 추출
         final storageService = results[0] as StorageService;
         final notificationService = results[1] as NotificationService;
         final prefs = await SharedPreferences.getInstance();
         
         // NotificationIdStore 생성 (accountUid가 필요하면 여기서 주입)
         final idStore = NotificationIdStore(prefs);
         final lessonNotificationService = LessonNotificationService(
           notificationService: notificationService,
           idStore: idStore,
         );

         // 4. 현재 세션이 여전히 유효하고 위젯이 마운트되어 있다면 전환 애니메이션 실행
         if (mounted && _currentSessionId == sessionId) {
           _storageService = storageService;
           _notificationService = notificationService;
           _idStore = idStore;
           _lessonNotificationService = lessonNotificationService;
           await _runTransition(sessionId);
           
           // [추가] 앱 시작 시 모든 수업의 알림 재등록 (재시작 대응)
           final lessons = await _storageService.getLessons();
           await _lessonNotificationService.rescheduleAllNotifications(lessons);
         }
       } catch (e) {

    setState(() {
      _isInitialized = false;
      _isTransitioning = false;
      _errorMessage = null;
      // 시작부터 스플래시가 보이도록 value를 1.0으로 설정
      _fadeController.value = 1.0;
    });

    // 현재 시도에 대한 고유 ID 생성 및 세션 갱신
    final int sessionId = ++_currentSessionId;

    // 1. Flutter 첫 프레임이 그려진 직후부터 1초 대기를 시작함
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        // 2. 초기화 작업과 1초 대기를 병렬로 실행하고 둘 다 완료될 때까지 기다림
        final results = await Future.wait([
          _performInitWork(),
          Future.delayed(const Duration(seconds: 1)),
        ]);

        // 3. 결과물(StorageService) 추출
        final service = results[0] as StorageService;

        // 4. 현재 세션이 여전히 유효하고 위젯이 마운트되어 있다면 전환 애니메이션 실행
        if (mounted && _currentSessionId == sessionId) {
          _storageService = service;
          await _runTransition(sessionId);
        }
      } catch (e) {
        // 5. 오류 발생 시 세션 검증 후 에러 상태로 전환
        if (mounted && _currentSessionId == sessionId) {
          setState(() {
            _errorMessage = e.toString();
          });
        }
      }
    });
  }

  /// 스플래시 페이드아웃 -> 홈 페이드인 순차 애니메이션
  Future<void> _runTransition(int sessionId) async {
    if (!mounted || _isTransitioning) return;

    setState(() {
      _isTransitioning = true;
    });
         onNavigateToEdit: () async {
           await Navigator.of(context).push(
             MaterialPageRoute(
               builder: (context) => EditLessonScreen(
                 storageService: _storageService,
                 notificationService: _lessonNotificationService,
                 notificationServiceInstance: _notificationService,
                 idStore: _idStore,
               ),
             ),
           );
         },


    try {
      // [단계 1] SplashScreen 페이드아웃 (1.0 -> 0.0)
      // 이미 value가 1.0이므로 reverse()를 호출하면 바로 페이드아웃 시작
      await _fadeController.reverse().orCancel;

      // 애니메이션 도중 세션이 바뀌었거나 unmounted 되었는지 확인
      if (!mounted || _currentSessionId != sessionId) return;

      // [단계 2] 상태 교체: SplashScreen 제거 및 HomeScreen 준비
      // 이 setState 이후 build 시점에 SplashScreen 대신 HomeScreen이 그려짐
      setState(() {
        _isInitialized = true;
      });

      // [단계 3] HomeScreen 페이드인
      // HomeScreen이 0.0(투명) 상태로 그려진 직후 forward() 호출
      // WidgetsBinding을 통해 다음 프레임에 실행하여 Home이 완전히 붙은 후 애니메이션 시작
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (mounted && _currentSessionId == sessionId) {
          try {
            await _fadeController.forward().orCancel;
          } catch (e) {
            debugPrint('Home fade-in interrupted: $e');
          } finally {
            if (mounted && _currentSessionId == sessionId) {
              setState(() {
                _isTransitioning = false;
              });
            }
          }
        }
      });
      
    } on FlutterError catch (e) {
      debugPrint('Animation Error: $e');
    } catch (e) {
      // TickerCanceled 또는 기타 예외 처리
      debugPrint('Transition interrupted: $e');
      if (mounted && _currentSessionId == sessionId) {
        setState(() {
          _isTransitioning = false;
        });
      }
    }
  }

  /// 실제 데이터 초기화 작업 (상태 변경을 직접 수행하지 않고 객체만 반환)
  Future<StorageService> _performInitWork() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  @override
  Widget build(BuildContext context) {
    // 전환 중(애니메이션 중)에는 모든 터치 이벤트를 흡수하여 차단
    return IgnorePointer(
      ignoring: _isTransitioning,
      child: Container(
        // 화면 전환(SplashScreen -> HomeScreen) 시 발생하는 공백 구간에 
        // 검은색 대신 흰색이 보이도록 배경을 고정합니다.
        color: Colors.white,
        child: _buildCurrentState(),
      ),
    );
  }


  Widget _buildCurrentState() {
    // 1. 에러 발생 시 에러 화면
    if (_errorMessage != null) {
      return ErrorApp(
        key: const ValueKey('error_state'),
        message: _errorMessage!,
        onRetry: _startInitialization,
      );
    }

    // 2. 초기화 중일 때 스플래시 화면
    if (!_isInitialized) {
      return FadeTransition(
        key: const ValueKey('splash_state'),
        opacity: _fadeController,
        child: const SplashScreen(),
      );
    }

    // 3. 초기화 완료 시 홈 화면 (페이드인 애니메이션 적용)
    return FadeTransition(
      key: const ValueKey('home_state'),
      opacity: _fadeAnimation,
      child: HomeScreen(
        storageService: _storageService,
        onNavigateToEdit: () async {
         onNavigateToEdit: () async {
           await Navigator.of(context).push(
             MaterialPageRoute(
               builder: (context) => EditLessonScreen(
                 storageService: _storageService,
                 notificationService: _lessonNotificationService,
                 notificationServiceInstance: _notificationService,
                 idStore: _idStore,
               ),
             ),
           );
         },

          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => EditLessonScreen(storageService: _storageService),
            ),
          );
        },
        onNavigateToPoc: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const MyHomePage(),
            ),
          );
        },
      ),
    );
  }
}
*/

/// 스플래시 화면 위젯
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/previews/preview_white.png',
              width: 120,
              height: 120,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(Icons.school, size: 100, color: Colors.deepPurple);
              },
            ),
            const SizedBox(height: 24),
            const Text(
              '대출',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                letterSpacing: 2.0,
              ),
            ),
            const SizedBox(height: 40),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

/// 에러 화면 위젯
class ErrorApp extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ErrorApp({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 16),
              Text(
                "초기화 실패: $message",
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red, fontSize: 18),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: onRetry,
                child: const Text("다시 시도"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
