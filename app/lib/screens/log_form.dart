import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api.dart';

/// backend 의 createLogSchema 가 받는 값들. 한쪽만 고치면 400 이 난다.
const _suits = ['3mm 웻슈트', '5mm 웻슈트', '7mm 반건식', '드라이슈트'];
const _tanks = ['알루미늄 11L', '스틸 12L', '나이트록스 32%'];
const _entries = ['보트', '비치'];
const _currents = ['없음', '약함', '보통', '강함'];
const _weathers = ['맑음', '흐림', '비'];
const _waves = ['잔잔', '약간', '높음'];

/// 로그 작성 화면.
///
/// 물에서 나온 직후에 쓰는 화면이라 필수는 위에, 나머지는 아래에 둔다.
/// 검증은 서버의 createLogSchema 가 정본이고 여기서는 형식만 막는다 —
/// 두 벌로 나뉘면 서로 어긋난다.
class LogFormScreen extends StatefulWidget {
  const LogFormScreen({super.key, required this.api});

  final Api api;

  @override
  State<LogFormScreen> createState() => _LogFormScreenState();
}

class _LogFormScreenState extends State<LogFormScreen> {
  final _form = GlobalKey<FormState>();

  DateTime _date = DateTime.now();
  TimeOfDay? _time;

  final _point = TextEditingController();
  final _buddy = TextEditingController();
  final _maxDepth = TextEditingController();
  final _avgDepth = TextEditingController();
  final _bottomTime = TextEditingController();
  final _waterTemp = TextEditingController();
  final _visibility = TextEditingController();
  final _weight = TextEditingController();
  final _tankStart = TextEditingController(text: '200');
  final _tankEnd = TextEditingController(text: '50');
  final _sighting = TextEditingController();
  final _memo = TextEditingController();

  /// 본 것은 보통 여러 개라 한 번 추가해도 그 칸에 그대로 머문다
  final _sightingFocus = FocusNode();

  String _suit = _suits.first;
  String? _tank;
  String? _entry;
  String? _current;
  String? _weather;
  String? _wave;

  final _sightings = <String>[];
  int _rating = 5;
  bool _isPublic = true;

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [
      _point,
      _buddy,
      _maxDepth,
      _avgDepth,
      _bottomTime,
      _waterTemp,
      _visibility,
      _weight,
      _tankStart,
      _tankEnd,
      _sighting,
      _memo,
    ]) {
      c.dispose();
    }
    _sightingFocus.dispose();
    super.dispose();
  }

  static String _two(int v) => v.toString().padLeft(2, '0');

  String get _dateText => '${_date.year}-${_two(_date.month)}-${_two(_date.day)}';

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1990),
      // 미래 로그는 쓸 일이 없다
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 10, minute: 0),
    );
    if (picked != null) setState(() => _time = picked);
  }

  void _addSighting() {
    final v = _sighting.text.trim();
    _sightingFocus.requestFocus();
    if (v.isEmpty || _sightings.contains(v)) return;
    setState(() {
      _sightings.add(v);
      _sighting.clear();
    });
  }

  /// 빈 칸은 키 자체를 빼야 한다 — 서버의 optional 은 null 을 받지 않는다.
  Map<String, dynamic> _body() {
    double dec(TextEditingController c) => double.parse(c.text.trim());
    int whole(TextEditingController c) => int.parse(c.text.trim());

    return {
      'date': _dateText,
      'pointName': _point.text.trim(),
      'maxDepth': dec(_maxDepth),
      'avgDepth': dec(_avgDepth),
      'bottomTime': whole(_bottomTime),
      'waterTemp': dec(_waterTemp),
      'visibility': dec(_visibility),
      'suit': _suit,
      'weight': dec(_weight),
      'tankStart': whole(_tankStart),
      'tankEnd': whole(_tankEnd),
      'rating': _rating,
      'isPublic': _isPublic,
      'sightings': _sightings,
      'memo': _memo.text.trim(),
      if (_buddy.text.trim().isNotEmpty) 'buddy': _buddy.text.trim(),
      if (_time != null) 'diveTime': '${_two(_time!.hour)}:${_two(_time!.minute)}',
      if (_entry != null) 'entryType': _entry,
      if (_current != null) 'current': _current,
      if (_weather != null) 'weather': _weather,
      if (_wave != null) 'waves': _wave,
      if (_tank != null) 'tank': _tank,
    };
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final log = await widget.api.createLog(_body());
      if (mounted) Navigator.of(context).pop(log);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = '저장하지 못했어요. 연결을 확인해 주세요.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('로그 작성'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('저장'),
          ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            if (_error != null) _errorBox(_error!),

            _section('언제, 어디서'),
            Row(
              children: [
                Expanded(child: _tap('날짜', _dateText, _pickDate)),
                const SizedBox(width: 12),
                Expanded(
                  child: _tap(
                    '입수 시각',
                    _time == null
                        ? '선택 안 함'
                        : '${_two(_time!.hour)}:${_two(_time!.minute)}',
                    _pickTime,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // 등록된 포인트든 아니든 이름은 자유롭게 적는다. 등록된 곳과 이름이
            // 같으면 서버가 알아서 연결해 준다.
            _text(_point, '포인트', hint: '예) 문섬 새끼섬', mandatory: true),
            const SizedBox(height: 12),
            _text(_buddy, '버디', hint: '선택'),

            _section('프로필'),
            Row(
              children: [
                Expanded(child: _number(_maxDepth, '최대 수심', 'm', mandatory: true)),
                const SizedBox(width: 12),
                Expanded(child: _number(_avgDepth, '평균 수심', 'm', mandatory: true)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _number(_bottomTime, '다이빙 시간', '분',
                      whole: true, mandatory: true),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _number(_waterTemp, '수온', '°C',
                      signed: true, mandatory: true),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _number(_visibility, '시야', 'm', mandatory: true),

            _section('장비'),
            _pick('슈트', _suit, _suits, (v) => setState(() => _suit = v!),
                mandatory: true),
            const SizedBox(height: 12),
            _pick('탱크', _tank, _tanks, (v) => setState(() => _tank = v)),
            const SizedBox(height: 12),
            _number(_weight, '웨이트', 'kg', mandatory: true),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _number(_tankStart, '시작 압력', 'bar',
                      whole: true, mandatory: true),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _number(_tankEnd, '종료 압력', 'bar',
                      whole: true, mandatory: true),
                ),
              ],
            ),

            _section('환경'),
            _pick('입수', _entry, _entries, (v) => setState(() => _entry = v)),
            const SizedBox(height: 12),
            _pick('조류', _current, _currents, (v) => setState(() => _current = v)),
            const SizedBox(height: 12),
            _pick('날씨', _weather, _weathers, (v) => setState(() => _weather = v)),
            const SizedBox(height: 12),
            _pick('파도', _wave, _waves, (v) => setState(() => _wave = v)),

            _section('기록'),
            _sightingField(),
            const SizedBox(height: 12),
            TextFormField(
              controller: _memo,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: '메모',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            _stars(),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _isPublic,
              onChanged: (v) => setState(() => _isPublic = v),
              title: const Text('공개'),
              subtitle: const Text('포인트 상세의 최근 로그에 보입니다'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorBox(String message) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(message, style: const TextStyle(color: Color(0xFFFCA5A5))),
      );

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 24, 0, 12),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
            color: Colors.white.withValues(alpha: 0.5),
          ),
        ),
      );

  Widget _tap(String label, String value, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
          child: Text(value),
        ),
      );

  Widget _text(
    TextEditingController c,
    String label, {
    String? hint,
    bool mandatory = false,
  }) =>
      TextFormField(
        controller: c,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
        validator: mandatory
            ? (v) => (v == null || v.trim().isEmpty) ? '$label 을(를) 적어 주세요.' : null
            : null,
      );

  Widget _number(
    TextEditingController c,
    String label,
    String unit, {
    bool whole = false,
    bool signed = false,
    bool mandatory = false,
  }) =>
      TextFormField(
        controller: c,
        keyboardType: TextInputType.numberWithOptions(
          decimal: !whole,
          signed: signed,
        ),
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            RegExp(whole ? r'[-\d]' : r'[-\d.]'),
          ),
        ],
        decoration: InputDecoration(
          labelText: label,
          suffixText: unit,
          border: const OutlineInputBorder(),
        ),
        validator: (v) {
          final s = v?.trim() ?? '';
          if (s.isEmpty) return mandatory ? '$label 을(를) 적어 주세요.' : null;
          final n = whole ? int.tryParse(s)?.toDouble() : double.tryParse(s);
          if (n == null) return '숫자로 적어 주세요.';
          if (!signed && n < 0) return '0 보다 커야 합니다.';
          return null;
        },
      );

  Widget _pick(
    String label,
    String? value,
    List<String> options,
    ValueChanged<String?> onChanged, {
    bool mandatory = false,
  }) =>
      DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        items: [
          if (!mandatory)
            const DropdownMenuItem<String>(value: null, child: Text('선택 안 함')),
          for (final o in options) DropdownMenuItem(value: o, child: Text(o)),
        ],
        onChanged: onChanged,
      );

  Widget _sightingField() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: _sighting,
            focusNode: _sightingFocus,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _addSighting(),
            decoration: InputDecoration(
              labelText: '본 것',
              hintText: '예) 돌돔',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                onPressed: _addSighting,
                icon: const Icon(Icons.add),
                tooltip: '추가',
              ),
            ),
          ),
          if (_sightings.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in _sightings)
                    InputChip(
                      label: Text(s),
                      onDeleted: () => setState(() => _sightings.remove(s)),
                    ),
                ],
              ),
            ),
        ],
      );

  Widget _stars() => Row(
        children: [
          Text('만족도', style: TextStyle(color: Colors.white.withValues(alpha: 0.7))),
          const Spacer(),
          for (var i = 1; i <= 5; i++)
            IconButton(
              onPressed: () => setState(() => _rating = i),
              padding: const EdgeInsets.symmetric(horizontal: 2),
              constraints: const BoxConstraints(),
              icon: Icon(
                i <= _rating ? Icons.star : Icons.star_border,
                color: i <= _rating ? const Color(0xFFFBBF24) : Colors.white24,
              ),
            ),
        ],
      );
}
