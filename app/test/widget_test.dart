import 'package:abyssblue/models.dart';
import 'package:abyssblue/share/log_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _log = DiveLog(
  id: 1,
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
  sightings: [],
  memo: '',
  rating: 4,
  isPublic: true,
);

/// 카드는 AspectRatio 라 크기를 정해 줘야 그려진다
Future<void> _pump(WidgetTester tester, DiveLog log) => tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(width: 360, child: LogCard(log: log)),
        ),
      ),
    );

void main() {
  testWidgets('로그 값이 카드에 그대로 나온다', (tester) async {
    await _pump(tester, _log);

    // 포인트 이름이 맨 위, 숫자 넷이 한 줄, 맨 아래 번호·날짜
    expect(find.text('울릉도 어디쯤'), findsOneWidget);

    expect(find.text('22.5m'), findsOneWidget);
    expect(find.text('최대수심'), findsOneWidget);
    expect(find.text('38분'), findsOneWidget);
    expect(find.text('15°C'), findsOneWidget);
    expect(find.text('12m'), findsOneWidget);

    expect(find.text('DIVE #87 · 2026.11.28'), findsOneWidget);
    // 닉네임은 카드에 넣지 않는다
    expect(find.textContaining('블루매니저'), findsNothing);
  });

  testWidgets('소수점 0 은 떼고 보여준다', (tester) async {
    // 24.0m 이 아니라 24m 로 — 숫자가 크게 들어가는 자리라 군더더기가 눈에 띈다
    await _pump(tester, _log.copyWithDepth(24));

    expect(find.text('24m'), findsOneWidget);
    expect(find.text('24.0m'), findsNothing);
  });
}

extension on DiveLog {
  DiveLog copyWithDepth(double depth) => DiveLog(
        id: id,
        diveNo: diveNo,
        date: date,
        pointName: pointName,
        maxDepth: depth,
        avgDepth: avgDepth,
        bottomTime: bottomTime,
        waterTemp: waterTemp,
        visibility: visibility,
        suit: suit,
        weight: weight,
        tankStart: tankStart,
        tankEnd: tankEnd,
        sightings: sightings,
        memo: memo,
        rating: rating,
        isPublic: isPublic,
      );
}
