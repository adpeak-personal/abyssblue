import 'package:flutter/material.dart';

import 'api.dart';
import 'models.dart';
import 'screens/login.dart';
import 'screens/logbook.dart';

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
        // 앱 전체에 같은 글꼴을 쓴다 — 카드를 이미지로 뽑을 때 기기마다
        // 모양이 달라지면 안 되고, 플러터 웹은 한글이 아예 깨진다.
        fontFamily: 'NotoSansKR',
      ),
      home: const _Root(),
    );
  }
}

/// 토큰이 아직 쓸 수 있으면 바로 로그북으로, 아니면 로그인으로.
///
/// 앱을 열 때마다 로그인을 다시 시키면 쓸 수 없다 — 다이빙 직후 젖은 손으로
/// 여는 앱이다. 토큰은 보안 저장소에 남겨 둔다.
class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  final _api = Api();
  Me? _me;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final me = await _api.me();
    if (mounted) {
      setState(() {
        _me = me;
        _checking = false;
      });
    }
  }

  Future<void> _logout() async {
    await _api.logout();
    if (mounted) setState(() => _me = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final me = _me;
    if (me == null) {
      return LoginScreen(api: _api, onDone: (m) => setState(() => _me = m));
    }
    return LogbookScreen(api: _api, me: me, onLogout: _logout);
  }
}
