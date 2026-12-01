import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

/// 서버 주소.
///
/// 기본은 테스트 도메인이다. 운영 도메인으로 옮길 때 여기와 함께
/// 서버의 CORS_ORIGIN, nginx server_name, 소셜 리다이렉트 URI 도 같이 바꾼다.
///
/// 빌드할 때 바꿀 수 있게 열어 뒀다. 브라우저로 미리 볼 때는 다른 출처라
/// CORS 에 막히는데(실제 폰에서는 없는 문제다), 그때 로컬 서버로 돌린다:
///
///   flutter build web --dart-define=API_BASE=http://localhost:5030/api
const apiBase = String.fromEnvironment(
  'API_BASE',
  defaultValue: 'https://site-test001.shop/api',
);

/// 서버가 돌려준 에러 메시지를 그대로 들고 온다 — 화면에 보여주려고.
class ApiException implements Exception {
  ApiException(this.message, this.status);
  final String message;
  final int status;
  @override
  String toString() => message;
}

class Api {
  Api({http.Client? client, FlutterSecureStorage? storage})
      : _http = client ?? http.Client(),
        _store = storage ?? const FlutterSecureStorage();

  final http.Client _http;
  final FlutterSecureStorage _store;

  /// 웹의 쿠키와 달리 앱은 토큰을 직접 들고 다닌다 (Authorization: Bearer).
  /// 기기에 남는 값이라 일반 저장소가 아니라 보안 저장소에 둔다.
  static const _tokenKey = 'abyss_token';

  String? _token;

  Future<String?> loadToken() async => _token ??= await _store.read(key: _tokenKey);

  Future<void> _saveToken(String token) async {
    _token = token;
    await _store.write(key: _tokenKey, value: token);
  }

  Future<void> logout() async {
    _token = null;
    await _store.delete(key: _tokenKey);
  }

  Map<String, String> _headers({bool json = false}) => {
        if (json) 'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  /// 서버는 실패할 때 {"message": "..."} 를 준다. 그 문구를 그대로 쓴다 —
  /// 앱에서 다시 쓰면 서버와 말이 달라진다.
  dynamic _decode(http.Response res) {
    final body = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    final message = body is Map && body['message'] is String
        ? body['message'] as String
        : '요청을 처리할 수 없습니다. (${res.statusCode})';
    throw ApiException(message, res.statusCode);
  }

  Future<Me> login(String email, String password) async {
    final res = await _http.post(
      Uri.parse('$apiBase/auth/login'),
      headers: _headers(json: true),
      body: jsonEncode({'email': email, 'password': password}),
    );
    final body = _decode(res) as Map<String, dynamic>;
    final token = body['token'] as String?;
    if (token == null) throw ApiException('토큰을 받지 못했습니다.', res.statusCode);
    await _saveToken(token);
    return Me.fromJson(body['user'] as Map<String, dynamic>);
  }

  /// 저장된 토큰이 아직 쓸 수 있는지 확인한다. 만료됐으면 null.
  Future<Me?> me() async {
    if (await loadToken() == null) return null;
    final res = await _http.get(Uri.parse('$apiBase/auth/me'), headers: _headers());
    if (res.statusCode != 200) return null;
    final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return Me.fromJson(body['user'] as Map<String, dynamic>);
  }

  Future<List<DiveLog>> myLogs(int userId) async {
    final res = await _http.get(
      Uri.parse('$apiBase/logs?userId=$userId'),
      headers: _headers(),
    );
    final body = _decode(res) as List;
    return body.map((e) => DiveLog.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<DiveLog> log(int id) async {
    final res = await _http.get(Uri.parse('$apiBase/logs/$id'), headers: _headers());
    return DiveLog.fromJson(_decode(res) as Map<String, dynamic>);
  }

  /// 로그 작성. 본문은 backend 의 createLogSchema 를 그대로 따른다 —
  /// 서버가 유일한 검증자라 앱에서 한 번 더 깎지 않는다.
  Future<DiveLog> createLog(Map<String, dynamic> body) async {
    final res = await _http.post(
      Uri.parse('$apiBase/logs'),
      headers: _headers(json: true),
      body: jsonEncode(body),
    );
    return DiveLog.fromJson(_decode(res) as Map<String, dynamic>);
  }
}
