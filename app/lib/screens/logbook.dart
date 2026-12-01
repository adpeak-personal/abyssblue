import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import 'card_preview.dart';
import 'log_form.dart';

/// 내 로그북 목록.
///
/// 로그를 누르면 공유 카드로 간다 — 이 앱의 쓰임새가 "기록하고 자랑하기" 라서
/// 목록에서 카드까지 한 번에 닿게 둔다.
class LogbookScreen extends StatefulWidget {
  const LogbookScreen({
    super.key,
    required this.api,
    required this.me,
    required this.onLogout,
  });

  final Api api;
  final Me me;
  final VoidCallback onLogout;

  @override
  State<LogbookScreen> createState() => _LogbookScreenState();
}

class _LogbookScreenState extends State<LogbookScreen> {
  late Future<List<DiveLog>> _logs;

  @override
  void initState() {
    super.initState();
    _logs = widget.api.myLogs(widget.me.id);
  }

  Future<void> _reload() async {
    final next = widget.api.myLogs(widget.me.id);
    setState(() => _logs = next);
    await next;
  }

  /// 방금 쓴 로그는 바로 카드로 보내 준다 — 쓰자마자 자랑하는 흐름이다.
  Future<void> _write() async {
    final created = await Navigator.of(context).push<DiveLog>(
      MaterialPageRoute(builder: (_) => LogFormScreen(api: widget.api)),
    );
    if (created == null || !mounted) return;
    await _reload();
    if (!mounted) return;
    await _openCard(created);
  }

  Future<void> _openCard(DiveLog log) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => CardPreviewScreen(log: log)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('나의 로그북'),
        actions: [
          IconButton(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
            tooltip: '로그아웃',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _write,
        icon: const Icon(Icons.add),
        label: const Text('로그 작성'),
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: FutureBuilder<List<DiveLog>>(
          future: _logs,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) return _message('로그를 불러오지 못했어요.\n아래로 당기면 다시 시도합니다.');
            final logs = snap.data ?? const <DiveLog>[];
            if (logs.isEmpty) return _message('아직 기록한 다이빙이 없어요.');

            return ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: logs.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) => _row(logs[i]),
            );
          },
        ),
      ),
    );
  }

  /// 당겨서 새로고침이 먹으려면 비어 있어도 스크롤이 가능해야 한다
  Widget _message(String text) => ListView(
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.3),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
          ),
        ],
      );

  Widget _row(DiveLog log) => ListTile(
        onTap: () => _openCard(log),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF0E7490).withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('DIVE', style: TextStyle(fontSize: 9, color: Colors.white54)),
              Text(
                '${log.diveNo}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, height: 1),
              ),
            ],
          ),
        ),
        title: Text(
          log.pointName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${log.dateDots} · 최대 ${_n(log.maxDepth)}m · ${log.bottomTime}분 · ${_n(log.waterTemp)}°C',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right, size: 20),
      );

  static String _n(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);
}
