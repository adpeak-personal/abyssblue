import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../models.dart';

/// 공유 카드의 비율. 스토리는 9:16, 피드는 1:1.
enum CardRatio {
  story(9 / 16, '스토리'),
  square(1, '피드');

  const CardRatio(this.value, this.label);
  final double value;
  final String label;
}

/// 글씨 배치.
///
/// 어떤 게 좋은지는 실제 사진을 얹어 봐야 안다. 그래서 하나로 정하지 않고
/// 골라 볼 수 있게 뒀다. 정해지면 나머지를 지우면 된다.
enum CardStyle {
  centered('가운데'),
  editorial('큰 숫자'),
  topBottom('위아래'),
  panel('패널'),
  minimal('미니멀');

  const CardStyle(this.label);
  final String label;
}

/// 다이브 로그를 사진 위에 얹은 공유 카드.
///
/// 사진이 없으면 바다색 그라데이션을 깔아 준다 — 사진을 고르기 전에도
/// 어떤 모양인지 보여야 고를 마음이 든다.
class LogCard extends StatelessWidget {
  const LogCard({
    super.key,
    required this.log,
    this.background,
    this.ratio = CardRatio.story,
    this.style = CardStyle.centered,
  });

  final DiveLog log;

  /// 고른 사진. null 이면 그라데이션 배경
  final ImageProvider? background;
  final CardRatio ratio;
  final CardStyle style;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: ratio.value,
      child: LayoutBuilder(
        builder: (context, box) {
          // 어디서 그려도 글자 비율이 같도록 가로폭 기준으로 잰다
          final u = box.maxWidth / 100;
          return ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [_background(), _scrim(), _content(u)],
            ),
          );
        },
      ),
    );
  }

  Widget _background() {
    if (background != null) return Image(image: background!, fit: BoxFit.cover);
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

  /// 사진이 밝으면 흰 글씨가 묻힌다 — 글씨가 놓인 쪽을 어둡게 깔아 띄운다.
  /// 패널은 상자 자체가 대비를 만들어 주므로 옅게만 깐다.
  Widget _scrim() {
    switch (style) {
      case CardStyle.topBottom:
        return const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.25, 0.6, 1],
              colors: [
                Color(0xB3000000),
                Colors.transparent,
                Colors.transparent,
                Color(0xCC000000),
              ],
            ),
          ),
        );
      case CardStyle.panel:
        return const ColoredBox(color: Color(0x1A000000));
      case CardStyle.centered:
      case CardStyle.editorial:
      case CardStyle.minimal:
        return const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.35, 1],
              colors: [Colors.transparent, Color(0xCC000000)],
            ),
          ),
        );
    }
  }

  Widget _content(double u) {
    switch (style) {
      case CardStyle.centered:
        return _centered(u);
      case CardStyle.editorial:
        return _editorial(u);
      case CardStyle.topBottom:
        return _topBottom(u);
      case CardStyle.panel:
        return _panel(u);
      case CardStyle.minimal:
        return _minimal(u);
    }
  }

  // ── 1. 가운데 ─────────────────────────────────────────────
  // 포인트 이름이 먼저 읽히고 숫자 넷이 한 줄에 놓인다. 무난하다.
  Widget _centered(double u) => Padding(
        padding: EdgeInsets.fromLTRB(7 * u, 0, 7 * u, 9 * u),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _place(u, size: 8),
            SizedBox(height: 4.5 * u),
            _statRow(u),
            SizedBox(height: 4 * u),
            _footer(u),
          ],
        ),
      );

  // ── 2. 큰 숫자 ────────────────────────────────────────────
  // 잡지 표지처럼 왼쪽에 붙이고 수심을 크게. 숫자가 주인공이다.
  Widget _editorial(double u) => Padding(
        padding: EdgeInsets.fromLTRB(8 * u, 0, 8 * u, 9 * u),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              log.pointName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white70,
                fontSize: 4.2 * u,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4 * u,
              ),
            ),
            SizedBox(height: 1 * u),
            Text(
              _depth(log.maxDepth),
              style: TextStyle(
                color: Colors.white,
                fontSize: 24 * u,
                fontWeight: FontWeight.w800,
                height: 0.95,
                letterSpacing: -1.2 * u,
              ),
            ),
            SizedBox(height: 2.5 * u),
            Text(
              _oneLine(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.white70, fontSize: 3.2 * u),
            ),
            SizedBox(height: 2 * u),
            _footer(u, align: TextAlign.left),
          ],
        ),
      );

  // ── 3. 위아래 ─────────────────────────────────────────────
  // 사진을 가장 넓게 보여준다. 위에 어디·언제, 아래에 숫자.
  Widget _topBottom(double u) => Padding(
        padding: EdgeInsets.fromLTRB(7 * u, 7 * u, 7 * u, 9 * u),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              log.pointName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white,
                fontSize: 5.5 * u,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 0.8 * u),
            Text(
              'DIVE #${log.diveNo} · ${log.dateDots}',
              style: TextStyle(color: Colors.white70, fontSize: 2.9 * u),
            ),
            const Spacer(),
            _statRow(u, valueSize: 6.6),
          ],
        ),
      );

  // ── 4. 패널 ───────────────────────────────────────────────
  // 반투명 상자를 깔아 어떤 사진 위에서도 읽히게 한다. 제일 안전하다.
  Widget _panel(double u) => Padding(
        padding: EdgeInsets.fromLTRB(5 * u, 0, 5 * u, 6 * u),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(
              padding: EdgeInsets.all(5 * u),
              decoration: BoxDecoration(
                color: const Color(0xD90B2A33),
                borderRadius: BorderRadius.circular(4 * u),
              ),
              child: Column(
                children: [
                  _place(u, size: 6),
                  SizedBox(height: 3.5 * u),
                  _statRow(u, valueSize: 5.4, labelSize: 2.5),
                  SizedBox(height: 3 * u),
                  _footer(u),
                ],
              ),
            ),
          ],
        ),
      );

  // ── 5. 미니멀 ─────────────────────────────────────────────
  // 숫자 하나와 장소만. 사진이 좋을 때 제일 보기 좋다.
  Widget _minimal(double u) => Padding(
        padding: EdgeInsets.fromLTRB(7 * u, 0, 7 * u, 10 * u),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              _depth(log.maxDepth),
              style: TextStyle(
                color: Colors.white,
                fontSize: 20 * u,
                fontWeight: FontWeight.w300,
                height: 1,
                letterSpacing: -0.5 * u,
              ),
            ),
            SizedBox(height: 2.5 * u),
            Container(width: 12 * u, height: 1, color: Colors.white38),
            SizedBox(height: 2.5 * u),
            _place(u, size: 4.6, weight: FontWeight.w500),
            SizedBox(height: 1.2 * u),
            _footer(u),
          ],
        ),
      );

  // ── 조각들 ────────────────────────────────────────────────

  Widget _place(double u, {double size = 8, FontWeight weight = FontWeight.w800}) => Text(
        log.pointName,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * u,
          fontWeight: weight,
          height: 1.15,
          letterSpacing: -0.3 * u,
        ),
      );

  /// 최대 수심이 맨 왼쪽 — 다이빙에서 가장 먼저 말하게 되는 값이다
  Widget _statRow(double u, {double valueSize = 6, double labelSize = 2.7}) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stat(u, _depth(log.maxDepth), '최대수심', valueSize, labelSize),
          _divider(u),
          _stat(u, '${log.bottomTime}분', '시간', valueSize, labelSize),
          _divider(u),
          _stat(u, '${_trim(log.waterTemp)}°C', '수온', valueSize, labelSize),
          _divider(u),
          _stat(u, '${_trim(log.visibility)}m', '시야', valueSize, labelSize),
        ],
      );

  /// 큰 숫자 배치에서 쓰는 한 줄 요약
  String _oneLine() =>
      '최대수심 · ${log.bottomTime}분 · ${_trim(log.waterTemp)}°C · 시야 ${_trim(log.visibility)}m';

  Widget _divider(double u) => Container(width: 1, height: 7 * u, color: Colors.white24);

  /// 네 칸이 폭을 똑같이 나눠 쓴다 — 값 길이가 달라도 간격이 흔들리지 않는다
  Widget _stat(double u, String value, String label, double valueSize, double labelSize) =>
      Expanded(
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: valueSize * u,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
            ),
            SizedBox(height: 0.8 * u),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(color: Colors.white60, fontSize: labelSize * u),
            ),
          ],
        ),
      );

  Widget _footer(double u, {TextAlign align = TextAlign.center}) => SizedBox(
        width: double.infinity,
        child: Text(
          'DIVE #${log.diveNo} · ${log.dateDots}',
          textAlign: align,
          style: TextStyle(
            color: Colors.white60,
            fontSize: 2.9 * u,
            letterSpacing: 0.3 * u,
          ),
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
