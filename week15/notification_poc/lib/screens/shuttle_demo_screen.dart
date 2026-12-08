import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ShuttleDemoScreen extends StatefulWidget {
  const ShuttleDemoScreen({super.key});

  @override
  State<ShuttleDemoScreen> createState() => _ShuttleDemoScreenState();
}

class _ShuttleDemoScreenState extends State<ShuttleDemoScreen> {
  String _selectedStation = '안양역';

  final Map<String, Map<String, dynamic>> _shuttleData = {
    '안양역': {
      'boardingLocation': '안양역 1번 출구 앞',
      'toSchool': ['07:30', '08:00', '08:30', '09:00'],
      'toStation': ['17:00', '18:00', '19:00', '20:00'],
    },
    '범계역': {
      'boardingLocation': null,
      'toSchool': ['07:50', '08:20', '08:50', '09:20'],
      'toStation': ['17:30', '18:30', '19:30', '20:30'],
    },
  };

  final String _officialLink = 'https://example.com/shuttle';

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$text 복사되었습니다.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final info = _shuttleData[_selectedStation]!;
    final location = info['boardingLocation'] ?? '공식 안내에서 확인';

    return Scaffold(
      appBar: AppBar(
        title: const Text('셔틀 버스 안내'),
        actions: [
          IconButton(
            icon: const Icon(Icons.copy),
            onPressed: () => _copyToClipboard(_officialLink),
            tooltip: '공식 링크 복사',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              color: Colors.amber.shade100,
              padding: const EdgeInsets.all(12),
              child: const Text(
                '※ 본 정보는 예시 데이터입니다. 실제 운행 정보는 공식 홈페이지를 확인하세요.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.black87,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('정류장 선택', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    children: ['안양역', '범계역'].map((station) {
                      final isSelected = _selectedStation == station;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedStation = station),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF007FB5) : Colors.grey[200],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Center(
                              child: Text(
                                station,
                                style: TextStyle(
                                  color: isSelected ? Colors.white : Colors.black87,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  const Text('승차 위치', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      location,
                      style: const TextStyle(fontSize: 15, color: Colors.blue),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildTimeSection('학교행', info['toSchool']),
                  const SizedBox(height: 24),
                  _buildTimeSection('역행', info['toStation']),
                  const SizedBox(height: 32),
                  Center(
                    child: OutlinedButton.icon(
                      onPressed: () => _copyToClipboard(_officialLink),
                      icon: const Icon(Icons.link),
                      label: const Text('공식 홈페이지 주소 복사'),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeSection(String title, List<String> times) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: times.map((time) => Chip(
            label: Text(time),
            backgroundColor: Colors.blue.shade100,
          )).toList(),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ShuttleDemoScreen extends StatefulWidget {
  const ShuttleDemoScreen({super.key});

  @override
  State<ShuttleDemoScreen> createState() => _ShuttleDemoScreenState();
}

class _ShuttleDemoScreenState extends State<ShuttleDemoScreen> {
  String _selectedStation = '안양역';

  final Map<String, Map<String, dynamic>> _shuttleData = {
    '안양역': {
      'boardingLocation': '안양역 1번 출구 앞',
      'toSchool': ['07:30', '08:00', '08:30', '09:00'],
      'toStation': ['17:00', '18:00', '19:00', '20:00'],
    },
    '범계역': {
      'boardingLocation': null,
      'toSchool': ['07:50', '08:20', '08:50', '09:20'],
      'toStation': ['17:30', '18:30', '19:30', '20:30'],
    },
  };

  final String _officialLink = 'https://example.com/shuttle';

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$text 복사되었습니다.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final info = _shuttleData[_selectedStation]!;
    final location = info['boardingLocation'] ?? '공식 안내에서 확인';

    return Scaffold(
      appBar: AppBar(
        title: const Text('셔틀 버스 안내'),
        actions: [
          IconButton(
            icon: const Icon(Icons.copy),
            onPressed: () => _copyToClipboard(_officialLink),
            tooltip: '공식 링크 복사',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              color: Colors.amber.shade100,
              padding: const EdgeInsets.all(12),
              child: const Text(
                '※ 본 정보는 예시 데이터입니다. 실제 운행 정보는 공식 홈페이지를 확인하세요.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.black87,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('정류장 선택', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    children: ['안양역', '범계역'].map((station) {
                      final isSelected = _selectedStation == station;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedStation = station),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF007FB5) : Colors.grey[200],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Center(
                              child: Text(
                                station,
                                style: TextStyle(
                                  color: isSelected ? Colors.white : Colors.black87,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  const Text('승차 위치', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      location,
                      style: const TextStyle(fontSize: 15, color: Colors.blue),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildTimeSection('학교행', info['toSchool']),
                  const SizedBox(height: 24),
                  _buildTimeSection('역행', info['toStation']),
                  const SizedBox(height: 32),
                  Center(
                    child: OutlinedButton.icon(
                      onPressed: () => _copyToClipboard(_officialLink),
                      icon: const Icon(Icons.link),
                      label: const Text('공식 홈페이지 주소 복사'),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeSection(String title, List<String> times) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: times.map((time) => Chip(
            label: Text(time),
            backgroundColor: Colors.blue.shade100,
          )).toList(),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

class ShuttleDemoScreen extends StatefulWidget {
  const ShuttleDemoScreen({super.key});

  @override
  State<ShuttleDemoScreen> createState() => _ShuttleDemoScreenState();
}

class _ShuttleDemoScreenState extends State<ShuttleDemoScreen> {
  // 가상 노선 데이터
  final List<Map<String, dynamic>> _routes = [
    {
      'name': '캠퍼스 순환 노선',
      'desc': '교내 주요 건물 및 기숙사 순환',
      'schedule': ['08:00', '09:00', '10:00', '11:00', '13:00', '14:00', '15:00', '16:00', '17:00', '18:00']
    },
    {
      'name': '시내 중심 노선',
      'desc': '대학교 정문 - 시청 - 주요 역',
      'schedule': ['07:30', '09:30', '11:30', '13:30', '15:30', '17:30', '19:30']
    },
    {
      'name': '신촌 광역 노선',
      'desc': '대학교 - 신촌역 - 홍대입구역',
      'schedule': ['08:10', '10:10', '12:10', '14:10', '16:10', '18:10', '20:10']
    },
  ];

  int? _selectedRouteIndex;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('통학버스 안내 (가상)'),
      ),
      body: Column(
        children: [
          // 가상 데이터 명시 문구
          Container(
            width: double.infinity,
            color: Colors.amber.shade100,
            padding: const EdgeInsets.all(12),
            child: const Text(
              '※ 본 정보는 테스트를 위한 가상 데이터이며, 실제 운행 정보와 다를 수 있습니다.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _routes.length,
              itemBuilder: (context, index) {
                final route = _routes[index];
                final isSelected = _selectedRouteIndex == index;

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: isSelected ? Colors.blue.shade50 : null,
                  child: ListTile(
                    title: Text(
                      route['name'],
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? Colors.blue.shade900 : Colors.black,
                      ),
                    ),
                    subtitle: Text(route['desc']),
                    trailing: Icon(
                      isSelected ? Icons.check_circle : Icons.circle_outlined,
                      color: isSelected ? Colors.blue : Colors.grey,
                    ),
                    onTap: () {
                      setState(() {
                        _selectedRouteIndex = index;
                      });
                    },
                  ),
                );
              },
            ),
          ),
          if (_selectedRouteIndex != null)
            Container(
              padding: const EdgeInsets.all(16),
              constraints: const BoxConstraints(maxHeight: 300),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_routes[_selectedRouteIndex!]['name']} 시간표',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: GridView.builder(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        childAspectRatio: 2.5,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                      ),
                      itemCount: _routes[_selectedRouteIndex!]['schedule'].length,
                      itemBuilder: (context, i) {
                        return Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.blue.shade100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _routes[_selectedRouteIndex!]['schedule'][i],
                            style: const TextStyle(fontSize: 14),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
