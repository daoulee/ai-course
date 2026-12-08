import 'dart:io';
import 'package:flutter/material.dart';
import '../notification_service.dart';


class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> with WidgetsBindingObserver {
  final NotificationService _notificationService = NotificationService();
  
  bool _isInitialized = false;
  String? _initError;
  bool _isNotiGranted = false;
  bool _isExactGranted = false;
  
  int _minutesFromNow = 1;
  final List<String> _logs = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initApp();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isInitialized && _initError == null) {
      _checkPermissions();
    }
  }

  Future<void> _initApp() async {
    try {
      await _notificationService.initialize();
      if (mounted) {
        setState(() {
          _isInitialized = true;
          _initError = null;
        });
        await _checkPermissions();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitialized = false;
          _initError = e.toString();
        });
        _addLog('초기화 실패: $e');
      }
    }
  }

  Future<void> _checkPermissions() async {
    try {
      final noti = await _notificationService.isNotificationPermissionGranted();
      final exact = await _notificationService.isExactAlarmPermissionGranted();
      if (mounted) {
        setState(() {
          _isNotiGranted = noti;
          _isExactGranted = exact;
        });
        _addLog('권한 상태 업데이트: 알림=$_isNotiGranted, 정확한알람=$_isExactGranted');
      }
    } catch (e) {
      _addLog('권한 확인 중 오류: $e');
    }
  }

  void _addLog(String message) {
    if (mounted) {
      setState(() {
        _logs.insert(0, '[${DateTime.now().toString().split('.').first}] $message');
      });
    }
  }

  Future<void> _requestPermissions() async {
    _addLog('권한 요청 프로세스 시작...');
    try {
      final notiSuccess = await _notificationService.requestNotificationPermission();
      if (!notiSuccess) {
        _addLog('알림 권한 요청 실패 또는 거부됨');
      }

      // iOS에서는 정확한 알람 권한 요청이 불필요하므로 Android에서만 수행
      if (Platform.isAndroid) {
        final exactSuccess = await _notificationService.requestExactAlarmPermission();
        if (!exactSuccess) {
          _addLog('정확한 알람 권한 요청 실패 또는 거부됨');
        }
      }
      await _checkPermissions();
    } catch (e) {
      _addLog('권한 요청 중 오류 발생: $e');
    }
  }

  Future<void> _scheduleTest(int id, String label, String body) async {
    try {
      final scheduledTime = DateTime.now().add(Duration(minutes: _minutesFromNow));
      
      _addLog('$label (T$id) 예약 시도 (${_minutesFromNow}분 후)...');
      
      await _notificationService.scheduleNotification(
        id: id,
        scheduledTime: scheduledTime,
        title: '[PoC-T$id] Alert',
        body: body,
      );
      
      _addLog('$label (T$id) 예약 성공! (예약시각: ${scheduledTime.toString().split('.').first})');
    } on NotificationPermissionException catch (e) {
      _addLog('예약 실패: ${e.message}');
    } catch (e) {
      _addLog('예상치 못한 오류: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_initError != null) {
      return MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Text('초기화 실패: $_initError', style: const TextStyle(color: Colors.red)),
            ),
          ),
        ),
      );
    }

    if (!_isInitialized) {
      return MaterialApp(
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Initializing Service...'),
              ],
            ),
          ),
        ),
      );
    }

    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('대출'),
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        ),
        body: Column(
          children: [
            _buildPermissionSection(),
            _buildTimerConfigSection(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text('테스트 시나리오 실행', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  const Text('※ 버튼은 "예약" 기능만 수행합니다.\n강제 중지, 재부팅 등은 사용자가 직접 수행해야 합니다.', 
                    style: TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _buildTestButton(1, 'T1 (FG)', 'Scenario T1: Foreground'),
                      _buildTestButton(2, 'T2 (BG)', 'Scenario T2: Background'),
                      _buildTestButton(3, 'T3 (Removed)', 'Scenario T3: Recently Removed'),
                      _buildTestButton(4, 'T4 (Killed)', 'Scenario T4: Process Killed'),
                      _buildTestButton(5, 'T5-1 (FS-1)', 'Scenario T5-1: Force Stopped 1'),
                      _buildTestButton(5, 'T5-2 (FS-2)', 'Scenario T5-2: Force Stopped 2'),
                      _buildTestButton(6, 'T6 (Reboot)', 'Scenario T6: Device Reboot'),
                    ],
                  ),
                  const Divider(height: 32, thickness: 1),
                  const Text('실행 로그', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  _buildLogArea(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.grey[200],
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('권한 상태', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          Row(
            children: [
              Text('알림 권한: ', style: TextStyle(color: _isNotiGranted ? Colors.blue : Colors.red, fontWeight: FontWeight.bold)),
              Text(_isNotiGranted ? "✅ 허용" : "❌ 거부"),
            ],
          ),
          // Android 전용 권한 UI 처리
          if (Platform.isAndroid)
            Row(
              children: [
                Text('정확한 알람 권한: ', style: TextStyle(color: _isExactGranted ? Colors.blue : Colors.red, fontWeight: FontWeight.bold)),
                Text(_isExactGranted ? "✅ 허용" : "❌ 거부"),
              ],
            )
          else
            const Text('정확한 알람 권한: 해당 없음 (iOS)', style: TextStyle(fontSize: 12, color: Colors.grey)),
          
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _requestPermissions,
            style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 40)),
            child: const Text('권한 요청 / 상태 갱신'),
          ),
        ],
      ),
    );
  }

  Widget _buildTimerConfigSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.blue[50],
      width: double.infinity,
      child: Row(
        children: [
          const Text('예약 간격: ', style: TextStyle(fontWeight: FontWeight.bold)),
          Expanded(
            child: Slider(
              value: _minutesFromNow.toDouble(),
              min: 1,
              max: 10,
              divisions: 9,
              label: '$_minutesFromNow min',
              onChanged: (val) => setState(() => _minutesFromNow = val.toInt()),
            ),
          ),
          Text('$_minutesFromNow 분 후'),
        ],
      ),
    );
  }

  Widget _buildLogArea() {
    return Container(
      height: 180,
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(4),
      ),
      child: ListView.builder(
        itemCount: _logs.length,
        itemBuilder: (context, index) {
          return Text(
            _logs[index],
            style: const TextStyle(color: Colors.greenAccent, fontFamily: 'monospace', fontSize: 11),
          );
        },
      ),
    );
  }

  Widget _buildTestButton(int id, String label, String body) {
    return SizedBox(
      width: 140,
      child: ElevatedButton(
        onPressed: () => _scheduleTest(id, label, body),
        child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
      ),
    );
  }
}
