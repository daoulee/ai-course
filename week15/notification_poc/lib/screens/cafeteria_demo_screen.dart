import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class CafeteriaDemoScreen extends StatefulWidget {
  const CafeteriaDemoScreen({super.key});

  @override
  State<CafeteriaDemoScreen> createState() => _CafeteriaDemoScreenState();
}

class _CafeteriaDemoScreenState extends State<CafeteriaDemoScreen> {
  String _selectedType = '학생식당'; 
  String _selectedDay = '월'; 

  final List<String> _days = ['월', '화', '수', '목', '금'];
  final List<String> _types = ['학생식당', '교직원식당'];

  final Map<String, Map<String, List<String>>> _menuData = {
    '학생식당': {
      '월': ['제육볶음', '콩나물국', '계란말이'],
      '화': ['돈까스', '크림스프', '샐러드'],
      '수': ['비빔밥', '된장찌개', '약고추장'],
      '목': ['카레라이스', '미역국', '단무지'],
      '금': ['치킨마요덮밥', '우동', '깍두기'],
    },
    '교직원식당': {
      '월': ['한우불고기', '된장찌개', '쌈채소'],
      '화': ['연어스테이크', '가스파초', '구운채소'],
      '수': ['해물탕', '두부조림', '겉절이'],
      '목': ['갈비찜', '미역국', '잡채'],
      '금': ['수육', '새우젓', '무말랭이'],
    },
  };

  @override
  Widget build(BuildContext context) {
    final currentMenu = _menuData[_selectedType]?[_selectedDay] ?? ['준비 중인 메뉴입니다.'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('식당 안내'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '예시 식단 · 실제 제공 메뉴 아님',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            
            const Text('식당 선택', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: _types.map((type) {
                final isSelected = _selectedType == type;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedType = type),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF007FB5) : Colors.grey[200],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          type,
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

            const Text('요일 선택', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: _days.map((day) {
                final isSelected = _selectedDay == day;
                return GestureDetector(
                  onTap: () => setState(() => _selectedDay = day),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: isSelected ? const Color(0xFF007FB5) : Colors.grey[200],
                        child: Text(
                          day,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.black87,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(day, style: TextStyle(color: isSelected ? const Color(0xFF007FB5) : Colors.grey)),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 32),

            const Text('오늘의 메뉴', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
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
                children: currentMenu.map((item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.utensils, size: 18, color: Color(0xFF007FB5)),
                      const SizedBox(width: 12),
                      Text(
                        item,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                )).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
