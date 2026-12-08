import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';


enum ScanStatus { idle, scanning, permissionDenied, bluetoothOff }

class BeaconDetectionTestScreen extends StatefulWidget {
  const BeaconDetectionTestScreen({super.key});

  @override
  State<BeaconDetectionTestScreen> createState() => _BeaconDetectionTestScreenState();
}

class _BeaconDetectionTestScreenState extends State<BeaconDetectionTestScreen> {
  ScanStatus _status = ScanStatus.idle;
  bool _isScanning = false;
  StreamSubscription<BluetoothAdapterState>? _adapterStateSubscription;
  StreamSubscription<List<ScanResult>>? _scanResultSubscription;
  List<ScanResult> _scanResults = [];

  // iBeacon 관련 상태
  final TextEditingController _uuidController = TextEditingController();
  String? _uuidErrorMessage;
  bool _isBeaconDetectionActive = false;
  List<String> _detectedBeacons = [];
  String _locationPermissionStatus = '알 수 없음';
  final MethodChannel _beaconChannel = const MethodChannel('com.daelim.poc/beacon');
  StreamSubscription<dynamic>? _beaconChannelSubscription;

  @override
  void initState() {
    super.initState();
    _setupBeaconChannel();
    // Listen to Bluetooth adapter state
    _adapterStateSubscription = FlutterBluePlus.adapterState.listen((BluetoothAdapterState state) {
      if (mounted) {
        setState(() {
          if (state != BluetoothAdapterState.on) {
            _status = ScanStatus.bluetoothOff;
            _isScanning = false;
          } else if (_isScanning) {
            _status = ScanStatus.scanning;
          } else if (_status != ScanStatus.permissionDenied && _status != ScanStatus.bluetoothOff) {
            _status = ScanStatus.idle;
          }
        });
      }
    });
  }

void _setupBeaconChannel() {
    _beaconChannel.setMethodCallHandler((call) async {
      if (!mounted) return;

      if (call.method == 'onBeaconsDetected') {
        if (_isBeaconDetectionActive) {
          setState(() {
            _detectedBeacons = List<String>.from(call.arguments);
          });
        }
      } else if (call.method == 'onPermissionStatusChanged') {
        if (_isBeaconDetectionActive) {
          setState(() {
            _locationPermissionStatus = call.arguments.toString();
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _adapterStateSubscription?.cancel();
    _scanResultSubscription?.cancel();
    _beaconChannel.setMethodCallHandler(null); // 채널 핸들러 해제
    _stopNativeBeaconDetection(); // dispose에서는 UI 갱신 없는 네이티브 중지만 호출
    _stopScan();
    _uuidController.dispose();
    super.dispose();
  }

  Future<void> _stopBeaconDetection() async {
    _isBeaconDetectionActive = false;
    
    // 1. 즉시 UI 결과 비우기 (iOS 응답 대기 전)
    if (mounted) {
      setState(() {
        _detectedBeacons.clear();
      });
    }

    // 2. 네이티브 감지 중지 명령 전송
    await _stopNativeBeaconDetection();
  }

  Future<void> _stopNativeBeaconDetection() async {
    try {
      await _beaconChannel.invokeMethod('stopDetection');
    } catch (e) {
      debugPrint('Error stopping beacon detection: $e');
    }
  }

  Future<void> _startBeaconDetection() async {
    final inputUuid = _uuidController.text.trim();
    setState(() {
      _isBeaconDetectionActive = true;
      _detectedBeacons.clear();
    });
    try {
      await _beaconChannel.invokeMethod('startDetection', {'uuid': inputUuid});
    } catch (e) {
      debugPrint('Error starting beacon detection: $e');
      if (mounted) {
        setState(() => _isBeaconDetectionActive = false);
      }
    }
  }

  bool _validateUUID(String uuid) {
    final trimmedUuid = uuid.trim();
    // 표준 UUID 형식 (8-4-4-4-12 16진수) 정규식
    final uuidRegex = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    return uuidRegex.hasMatch(trimmedUuid);
  }

  Future<void> _validateAndCheckUUID() async {
    final inputUuid = _uuidController.text.trim();
    if (inputUuid.isEmpty) {
      setState(() {
        _uuidErrorMessage = 'UUID를 입력해주세요.';
      });
      return;
    }
    if (!_validateUUID(inputUuid)) {
      setState(() {
        _uuidErrorMessage = '유효한 UUID 형식이 아닙니다. (8-4-4-4-12 형식)';
      });
      return;
    }
    setState(() {
      _uuidErrorMessage = null;
    });
  }

  Future<void> _startScan() async {
    // Check permissions only when starting scan
    final permissionResult = await Permission.bluetooth.request();
    if (!mounted) return;
    if (!permissionResult.isGranted) {
      setState(() => _status = ScanStatus.permissionDenied);
      return;
    }

    final state = await FlutterBluePlus.adapterState.first;
    if (!mounted) return;
    if (state != BluetoothAdapterState.on) {
      setState(() => _status = ScanStatus.bluetoothOff);
      return;
    }

    setState(() {
      _isScanning = true;
      _status = ScanStatus.scanning;
      _scanResults = [];
    });

    // Subscribe to scan results
    _scanResultSubscription?.cancel();
    _scanResultSubscription = FlutterBluePlus.onScanResults.listen((results) {
      if (mounted) {
        setState(() {
          _scanResults = results;
        });
      }
    });

    try {
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 15));
      await FlutterBluePlus.isScanning.where((scanning) => !scanning).first;
    } catch (e) {
      debugPrint('Scan error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isScanning = false;
          _status = ScanStatus.idle;
        });
      }
    }
  }

  Future<void> _stopScan() async {
    await FlutterBluePlus.stopScan();
    if (mounted) {
      setState(() {
        _isScanning = false;
        _status = ScanStatus.idle;
      });
    }
  }

  String _getStatusText() {
    switch (_status) {
      case ScanStatus.idle:
        return '대기 중';
      case ScanStatus.scanning:
        return '스캔 중...';
      case ScanStatus.permissionDenied:
        return '권한 거부됨';
      case ScanStatus.bluetoothOff:
        return '블루투스가 꺼져 있음';
    }
  }

  Color _getStatusColor() {
    switch (_status) {
      case ScanStatus.idle:
        return Colors.grey;
      case ScanStatus.scanning:
        return Colors.green;
      case ScanStatus.permissionDenied:
        return Colors.red;
      case ScanStatus.bluetoothOff:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('비콘 감지 테스트'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  controller: _uuidController,
                  decoration: InputDecoration(
                    labelText: 'iBeacon 테스트 UUID',
                    hintText: 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx',
                    errorText: _uuidErrorMessage,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () async {
                      await _validateAndCheckUUID();
                      if (_uuidErrorMessage == null) {
                        await _startBeaconDetection();
                      }
                    },
                    child: const Text('iBeacon 감지 시작'),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: _stopBeaconDetection,
                    child: const Text('iBeacon 감지 중지'),
                  ),
                ),
                const SizedBox(height: 16),
                // iBeacon 결과 표시 영역
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blueGrey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('iBeacon 감지 정보', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text('권한 상태: $_locationPermissionStatus'),
                      const SizedBox(height: 8),
                      const Text('감지된 UUID:', style: TextStyle(fontWeight: FontWeight.bold)),
                      if (_detectedBeacons.isEmpty)
                        const Text('감지된 비콘 없음', style: TextStyle(color: Colors.grey, fontSize: 13))
                      else
                        ..._detectedBeacons.map((uuid) => Text('• $uuid', style: const TextStyle(fontSize: 13))),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Column(
                    children: [
                      Text(
                        _getStatusText(),
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: _getStatusColor(),
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (!_isScanning)
                        ElevatedButton.icon(
                          onPressed: _startScan,
                          icon: const Icon(Icons.search),
                          label: const Text('스캔 시작'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                        )
                      else
                        ElevatedButton.icon(
                          onPressed: _stopScan,
                          icon: const Icon(Icons.stop),
                          label: const Text('스캔 중지'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            flex: 2,
            child: _buildScanResultsList(),
          ),
        ],
      ),
    );
  }

  Widget _buildScanResultsList() {
    if (_scanResults.isEmpty) {
      return const Center(
        child: Text('감지된 신호 없음'),
      );
    }

    return ListView.builder(
      itemCount: _scanResults.length,
      itemBuilder: (context, index) {
        final result = _scanResults[index];
        final advertisementData = result.advertisementData;
        final serviceUuids = advertisementData.serviceUuids.isEmpty
            ? 'N/A'
            : advertisementData.serviceUuids.join(', ');
        final hasManufacturerData = advertisementData.manufacturerData.isNotEmpty;

        return ListTile(
          leading: const Icon(Icons.bluetooth),
          title: Text('Device: ${result.device.remoteId.str}'),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Service UUIDs: $serviceUuids'),
              Text('Manufacturer Data: ${hasManufacturerData ? "Yes" : "No"}'),
            ],
          ),
        );
      },
    );
  }
}
