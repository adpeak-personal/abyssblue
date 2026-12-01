import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models.dart';
import '../share/log_card.dart';

/// 공유 카드 미리보기 · 디자인을 보면서 고치는 화면.
///
/// 로그인·목록이 붙기 전에도 디자인을 볼 수 있어야 해서 샘플 로그를 쓴다.
/// 나중에 로그북 목록에서 로그를 넘겨받도록 바꾼다.
class CardPreviewScreen extends StatefulWidget {
  const CardPreviewScreen({super.key, this.log});

  final DiveLog? log;

  @override
  State<CardPreviewScreen> createState() => _CardPreviewScreenState();
}

const _sample = DiveLog(
  id: 0,
  diveNo: 87,
  date: '2026-11-28',
  pointName: '울릉도 어디쯤',
  maxDepth: 22.5,
  avgDepth: 13.2,
  bottomTime: 38,
  waterTemp: 15,
  visibility: 12,
  suit: '5mm 웻슈트',
  weight: 6,
  tankStart: 200,
  tankEnd: 65,
  sightings: ['돌돔', '문어'],
  memo: '',
  rating: 4,
  isPublic: true,
);

class _CardPreviewScreenState extends State<CardPreviewScreen> {
  final _cardKey = GlobalKey();
  CardRatio _ratio = CardRatio.story;
  CardStyle _style = CardStyle.centered;
  Uint8List? _photo;
  bool _busy = false;

  DiveLog get _log => widget.log ?? _sample;

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (mounted) setState(() => _photo = bytes);
  }

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final png = await captureCard(_cardKey);
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: Text('${(png.length / 1024).round()}KB 짜리 PNG 가 만들어졌어요'),
          content: SizedBox(width: 260, child: Image.memory(png)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('닫기'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: const Text('공유 카드'),
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: RepaintBoundary(
                    key: _cardKey,
                    child: LogCard(
                      log: _log,
                      ratio: _ratio,
                      style: _style,
                      background: _photo == null ? null : MemoryImage(_photo!),
                    ),
                  ),
                ),
              ),
            ),
            _controls(),
          ],
        ),
      ),
    );
  }

  /// 배치 고르기.
  ///
  /// 가로 ListView 안에 칩을 넣었더니 글씨가 잘렸다. Wrap 은 자식 크기를
  /// 그대로 재서 넣으므로 라벨 길이에 상관없이 멀쩡하다.
  Widget _stylePicker() => Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          for (final st in CardStyle.values)
            ChoiceChip(
              label: Text(st.label),
              selected: st == _style,
              showCheckmark: false,
              onSelected: (_) => setState(() => _style = st),
            ),
        ],
      );

  /// 비율 고르기.
  ///
  /// SegmentedButton 을 쓰다 글씨가 "스토/리" 로 접혀서 버튼 둘로 바꿨다.
  /// 폭을 반반 나눠 쓰므로 글씨가 길어져도 접히지 않는다.
  Widget _ratioPicker() => Row(
        children: [
          for (final r in CardRatio.values) ...[
            Expanded(
              child: r == _ratio
                  ? FilledButton(
                      onPressed: null,
                      style: FilledButton.styleFrom(
                        disabledBackgroundColor: Theme.of(context).colorScheme.primary,
                        disabledForegroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text(r.label),
                    )
                  : OutlinedButton(
                      onPressed: () => setState(() => _ratio = r),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: Colors.white24),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text(r.label),
                    ),
            ),
            if (r != CardRatio.values.last) const SizedBox(width: 8),
          ],
        ],
      );

  Widget _controls() => Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        color: const Color(0xFF1E293B),
        child: Column(
          children: [
            _stylePicker(),
            const SizedBox(height: 10),
            _ratioPicker(),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickPhoto,
                    icon: const Icon(Icons.photo_outlined),
                    label: Text(_photo == null ? '사진 고르기' : '사진 바꾸기'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white24),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                if (_photo != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () => setState(() => _photo = null),
                    icon: const Icon(Icons.close, color: Colors.white54),
                    tooltip: '사진 없이 보기',
                  ),
                ],
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _export,
                    icon: const Icon(Icons.download_outlined),
                    label: Text(_busy ? '만드는 중…' : '이미지 만들기'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}
