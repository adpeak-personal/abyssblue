import 'package:flutter/material.dart';

import 'screens/card_preview.dart';

void main() => runApp(const AbyssblueApp());

class AbyssblueApp extends StatelessWidget {
  const AbyssblueApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '어비스 블루',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0E7490),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      // 지금은 공유 카드 디자인을 보는 화면 하나다.
      // 로그인·로그북 목록이 붙으면 거기서 로그를 넘겨받는다.
      home: const CardPreviewScreen(),
    );
  }
}
