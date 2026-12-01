import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../models.dart';

/// 공유 카드의 비율.
///
/// 스토리는 9:16, 피드는 1:1 이 기본이다. 같은 디자인을 비율만 바꿔 쓴다.
enum CardRatio {
  // 버튼에 그대로 들어가는 글씨다 — 길면 좁은 화면에서 잘린다
  story(9 / 16, '스토리'),
  square(1, '피드');

  const CardRatio(this.value, this.label);
  final double value;
  final String label;
}

/// 다이브 로그를 사진 위에 얹은 공유 카드.
///
/// 사진이 없으면 바다색 그라데이션을 깔아 준다 — 사진을 고르기 전에도
/// 어떤 모양인지 보여야 고를 마음이 든다.
///
/// 글씨를 아래쪽에 모으는 이유: 인스타 스토리는 위쪽에 프로필과 닫기 버튼이,
/// 아래쪽에 입력창이 겹친다. 가운데 아래가 제일 안전하다.
class LogCard extends StatelessWidget {
  const LogCard({
    super.key,
    required this.log,
    this.background,
    this.ratio = CardRatio.story,
  });

  final DiveLog log;

  /// 고른 사진. null 이면 그라데이션 배경
  final ImageProvider? background;
  final CardRatio ratio;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: ratio.value,
      child: LayoutBuilder(
        builder: (context, box) {
          // 어디서 그려도(미리보기든 내보내기든) 글자 비율이 같도록 가로폭 기준으로 잰다
          final u = box.maxWidth / 100;
          return ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                _background(),
                _scrim(),
                Padding(
                  padding: EdgeInsets.fromLTRB(7 * u, 0, 7 * u, 9 * u),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _place(u),
                      SizedBox(height: 4.5 * u),
                      _stats(u),
                      SizedBox(height: 4 * u),
                      _footer(u),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _background() {
    if (background != null) {
      return Image(image: background!, fit: BoxFit.cover);
    }
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0E7490), Color(0xFF083344)],
        ),
      ),
    );
  }

  /// 사진이 밝으면 흰 글씨가 묻힌다 — 아래쪽을 어둡게 깔아 글씨를 띄운다
  Widget _scrim() => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.35, 1],
            colors: [Colors.transparent, Color(0xCC000000)],
          ),
        ),
      );

  /// 어디서 했는지가 먼저다 — 숫자는 아래 네 칸에서 한꺼번에 읽힌다
  Widget _place(double u) => Text(
        log.pointName,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white,
          fontSize: 8 * u,
          fontWeight: FontWeight.w800,
          height: 1.15,
          letterSpacing: -0.3 * u,
        ),
      );

  /// 최대 수심이 맨 왼쪽 — 다이빙에서 가장 먼저 말하게 되는 값이다
  Widget _stats(double u) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stat(u, _depth(log.maxDepth), '최대수심'),
          _divider(u),
          _stat(u, '${log.bottomTime}분', '시간'),
          _divider(u),
          _stat(u, '${_trim(log.waterTemp)}°C', '수온'),
          _divider(u),
          _stat(u, '${_trim(log.visibility)}m', '시야'),
        ],
      );

  Widget _divider(double u) => Container(
        width: 1,
        height: 7 * u,
        color: Colors.white24,
      );

  /// 네 칸이 폭을 똑같이 나눠 쓴다 — 값 길이가 달라도 간격이 흔들리지 않는다
  Widget _stat(double u, String value, String label) => Expanded(
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 6 * u,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
            ),
            SizedBox(height: 0.8 * u),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(color: Colors.white60, fontSize: 2.7 * u),
            ),
          ],
        ),
      );

  Widget _footer(double u) => Text(
        'DIVE #${log.diveNo} · ${log.dateDots}',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white60,
          fontSize: 2.9 * u,
          letterSpacing: 0.3 * u,
        ),
      );

  /// 24.0 → 24, 24.5 → 24.5 (소수점 0 은 군더더기다)
  static String _trim(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

  static String _depth(double v) => '${_trim(v)}m';
}

/// 위젯을 PNG 로 뽑는다.
///
/// 화면에 보이는 크기와 상관없이 [pixelWidth] 기준으로 그린다 — 미리보기는
/// 작게 보여주고 내보낼 때만 크게 뽑기 위해서다.
Future<Uint8List> captureCard(GlobalKey boundaryKey, {double pixelWidth = 1080}) async {
  final boundary = boundaryKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: pixelWidth / boundary.size.width);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}
