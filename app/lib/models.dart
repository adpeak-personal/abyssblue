/// 서버가 내려주는 다이브 로그.
///
/// 필드 이름과 모양은 backend/src/types.ts 의 DiveLog 와 맞춘다.
/// 한쪽만 고치면 앱이 조용히 빈 값을 보여준다.
class DiveLog {
  const DiveLog({
    required this.id,
    required this.diveNo,
    required this.date,
    required this.pointName,
    required this.maxDepth,
    required this.avgDepth,
    required this.bottomTime,
    required this.waterTemp,
    required this.visibility,
    required this.suit,
    required this.weight,
    required this.tankStart,
    required this.tankEnd,
    required this.sightings,
    required this.memo,
    required this.rating,
    required this.isPublic,
    this.pointId,
    this.buddy,
    this.diveTime,
    this.entryType,
    this.current,
    this.weather,
    this.waves,
    this.tank,
  });

  final int id;
  final int diveNo;

  /// yyyy-MM-dd
  final String date;

  /// 등록된 포인트면 id, 손으로 적은 곳이면 null
  final int? pointId;
  final String pointName;

  final double maxDepth;
  final double avgDepth;

  /// 분
  final int bottomTime;
  final double waterTemp;

  /// m
  final double visibility;

  final String suit;
  final double weight;

  /// bar
  final int tankStart;
  final int tankEnd;

  final List<String> sightings;
  final String memo;
  final int rating;
  final bool isPublic;

  final String? buddy;

  /// HH:mm
  final String? diveTime;
  final String? entryType;
  final String? current;
  final String? weather;
  final String? waves;
  final String? tank;

  /// 서버는 숫자를 int 로도 double 로도 보낸다 (24 와 24.5). 둘 다 받는다.
  static double _d(Object? v) => v == null ? 0 : (v as num).toDouble();
  static int _i(Object? v) => v == null ? 0 : (v as num).toInt();

  factory DiveLog.fromJson(Map<String, dynamic> j) => DiveLog(
        id: _i(j['id']),
        diveNo: _i(j['diveNo']),
        date: j['date'] as String? ?? '',
        pointId: j['pointId'] == null ? null : _i(j['pointId']),
        pointName: j['pointName'] as String? ?? '',
        maxDepth: _d(j['maxDepth']),
        avgDepth: _d(j['avgDepth']),
        bottomTime: _i(j['bottomTime']),
        waterTemp: _d(j['waterTemp']),
        visibility: _d(j['visibility']),
        suit: j['suit'] as String? ?? '',
        weight: _d(j['weight']),
        tankStart: _i(j['tankStart']),
        tankEnd: _i(j['tankEnd']),
        sightings: (j['sightings'] as List?)?.cast<String>() ?? const [],
        memo: j['memo'] as String? ?? '',
        rating: _i(j['rating']),
        isPublic: j['isPublic'] as bool? ?? true,
        buddy: j['buddy'] as String?,
        diveTime: j['diveTime'] as String?,
        entryType: j['entryType'] as String?,
        current: j['current'] as String?,
        weather: j['weather'] as String?,
        waves: j['waves'] as String?,
        tank: j['tank'] as String?,
      );

  /// 2026-11-28 → 2026.11.28
  String get dateDots => date.replaceAll('-', '.');
}

/// 로그인한 사람
class Me {
  const Me({required this.id, required this.nickname, required this.level});

  final int id;
  final String nickname;
  final String level;

  factory Me.fromJson(Map<String, dynamic> j) => Me(
        id: (j['id'] as num).toInt(),
        nickname: j['nickname'] as String? ?? '',
        level: j['level'] as String? ?? '',
      );
}
