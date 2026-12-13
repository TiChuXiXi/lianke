import 'dart:math';

typedef Json = Map<String, dynamic>;
String uid() => DateTime.now().microsecondsSinceEpoch.toString();
String pad(int n) => n.toString().padLeft(2, '0');
String clockText(int seconds) => '${pad(seconds ~/ 60)}:${pad(seconds % 60)}';
String span(int n) =>
    n < 60 ? '$n 秒' : '${n ~/ 60} 分${n % 60 == 0 ? "" : " ${n % 60} 秒"}';
String keyOf(DateTime t) => "${t.year}-${pad(t.month)}-${pad(t.day)}";
DateTime dayOf(DateTime t, [int shift = 0]) =>
    DateTime(t.year, t.month, t.day + shift);
const weekdays = ['一', '二', '三', '四', '五', '六', '日'];
const poses = ['俯卧撑', '哑铃弯举', '仰卧起坐', '平板支撑', '深蹲', '开合跳', '弓步蹲', '臀桥', '哑铃推举'];
const feelings = ['轻松', '刚好', '有挑战', '很吃力'];
int _integer(dynamic value, int lower, int upper) {
  if (value is! int || value < lower || value > upper) {
    throw const FormatException('数值超出范围');
  }
  return value;
}

String _name(String s) {
  if (s.trim().isEmpty || s.length > 120) throw const FormatException('名称无效');
  return s;
}

List<T> _read<T>(
  dynamic list,
  T Function(Json) convert, {
  int min = 1,
  int max = 100,
}) {
  if (list is! List || list.length < min || list.length > max) {
    throw const FormatException('列表长度无效');
  }
  return list.map((e) => convert(e)).toList();
}

class Series {
  int goal, pace, rest;
  bool timed;
  Series(this.goal, {this.timed = false, this.pace = 3, this.rest = 30});
  bool get manual => !timed && pace == 0;
  String get label => timed ? span(goal) : '$goal 次';
  int get seconds => timed ? goal : goal * (manual ? 3 : pace);
  Json get json => {'goal': goal, 'timed': timed, 'pace': pace, 'rest': rest};
  factory Series.read(Json d) => Series(
    _integer(d['goal'], 1, 3600),
    timed: d['timed'],
    pace: _integer(d['pace'], 0, 30),
    rest: _integer(d['rest'], 0, 3600),
  );
  Series copy() => Series.read(json);
}

class Move {
  String name, note;
  int pose, gap;
  List<Series> sets;
  Move(this.name, this.pose, this.sets, {this.gap = 60, this.note = ''});
  factory Move.preset(int n) {
    final timed = [3, 5].contains(n);
    return Move(
      n == 9 ? '' : poses[n],
      n,
      List.generate(
        3,
        (i) => Series(
          timed
              ? 30
              : n == 0
              ? 10
              : 12,
          timed: timed,
          rest: i == 0 ? 30 : 45,
        ),
      ),
    );
  }
  String get targets {
    final distinct = sets.map((s) => s.label).toSet();
    if (distinct.length == 1) return '${sets.length} 组 × ${distinct.first}';
    if (sets.every((s) => s.timed == sets.first.timed)) {
      return '${sets.length} 组 · ${sets.map((s) => s.goal).join(" / ")} ${sets.first.timed ? "秒" : "次"}';
    }
    return '${sets.length} 组 · ${sets.map((s) => s.label).join(" / ")}';
  }

  String get rests {
    if (sets.length == 1) return '单组';
    final times = sets.take(sets.length - 1).map((s) => s.rest).toList();
    if (times.toSet().length == 1) {
      return times.first == 0 ? '连续完成' : '组休 ${span(times.first)}';
    }
    return '组休 ${times.join(" / ")} 秒';
  }

  Json get json => {
    'name': name,
    'pose': pose,
    'sets': sets.map((s) => s.json).toList(),
    'gap': gap,
    'note': note,
  };
  factory Move.read(Json d) => Move(
    _name(d['name']),
    _integer(d['pose'], 0, 9),
    _read(d['sets'], Series.read, max: 50),
    gap: _integer(d['gap'], 0, 3600),
    note: d['note'],
  );
  Move copy() => Move.read(json);
}

class Program {
  String name, id;
  List<Move> moves;
  List<int> days;
  int cover;
  Program(this.name, this.moves, {String? id, this.cover = 0, List<int>? days})
    : id = id ?? uid(),
      days = days ?? [];
  int get count => moves.fold(0, (v, m) => v + m.sets.length);
  int get seconds {
    var sec = 0;
    for (final m in moves) {
      for (final s in m.sets) {
        sec += s.seconds + (s == m.sets.last ? 0 : s.rest);
      }
      if (m != moves.last) sec += m.gap;
    }
    return sec;
  }

  String get duration =>
      seconds < 60 ? '约 $seconds 秒' : '约 ${(seconds / 60).ceil()} 分钟';
  String get schedule => days.isEmpty
      ? '自由训练'
      : days.length == 7
      ? '每天'
      : '每周${days.map((d) => weekdays[d - 1]).join("、")}';
  Json get json => {
    'name': name,
    'id': id,
    'moves': moves.map((m) => m.json).toList(),
    'days': days,
    'cover': cover,
  };
  factory Program.read(Json d) => Program(
    _name(d['name']),
    _read(d['moves'], Move.read, max: 50),
    id: _name(d['id']),
    days: (d['days'] as List).map((v) => _integer(v, 1, 7)).toSet().toList()
      ..sort(),
    cover: _integer(d['cover'], 0, 2),
  );
  Program copy() => Program.read(json);
}

List<Program> starterPlans() => [
  Program('全身力量', [for (int i = 0; i < 4; i++) Move.preset(i)], id: 'power'),
  Program(
    '核心强化',
    [
      for (final i in [2, 7, 3]) Move.preset(i),
    ],
    id: 'core',
    cover: 1,
  ),
  Program(
    '活力燃脂',
    [
      for (final i in [5, 4, 6, 0]) Move.preset(i)..sets.removeLast(),
    ],
    id: 'burn',
    cover: 2,
  ),
];

enum Stage { ready, work, rest, change }

class Phase {
  final Stage stage;
  final int move, group, index, seconds;
  const Phase(this.stage, this.move, this.group, this.index, this.seconds);
  bool get exercise => stage == Stage.work;
  bool get breakTime => stage == Stage.rest || stage == Stage.change;
}

List<Phase> sequence(Program p, int prep) {
  final phases = <Phase>[];
  int index = 0;
  if (prep > 0) phases.add(Phase(Stage.ready, 0, 0, 0, prep));
  for (int i = 0; i < p.moves.length; i++) {
    final m = p.moves[i];
    for (int j = 0; j < m.sets.length; j++) {
      final s = m.sets[j];
      phases.add(Phase(Stage.work, i, j, index, s.manual ? 0 : s.seconds));
      index++;
      if (j < m.sets.length - 1 && s.rest > 0) {
        phases.add(Phase(Stage.rest, i, j + 1, index, s.rest));
      }
    }
    if (i < p.moves.length - 1 && m.gap > 0) {
      phases.add(Phase(Stage.change, i + 1, 0, index, m.gap));
    }
  }
  return phases;
}

class Session {
  final Program plan;
  final DateTime start;
  final int prep;
  late final List<Phase> steps = sequence(plan, prep);
  late final List<int?> actual = List.filled(plan.count, null);
  int pos = 0, elapsed = 0, total = 0, extra = 0;
  bool paused = false;
  Session(this.plan, this.prep, {DateTime? start})
    : start = start ?? DateTime.now();
  bool get done => pos >= steps.length;
  Phase get phase => steps[min(pos, steps.length - 1)];
  Move get move => plan.moves[phase.move];
  Series get set => move.sets[phase.group];
  bool get manual => phase.exercise && set.manual;
  int get length => phase.seconds * 1000 + extra;
  int get left => max(length - elapsed, 0);
  int get remaining => (left / 1000).ceil();
  int get rep =>
      set.pace == 0 ? 0 : min(set.goal, elapsed ~/ (set.pace * 1000) + 1);
  int get completed => actual.where((v) => (v ?? 0) > 0).length;
  void advance({int? result}) {
    if (done) return;
    if (phase.exercise) actual[phase.index] = result ?? set.goal;
    elapsed = 0;
    extra = 0;
    pos++;
  }

  void tick(int millis) {
    if (paused || done || millis <= 0) return;
    while (millis > 0 && !done) {
      final delta = manual ? millis : min(millis, left);
      if (phase.stage != Stage.ready) total += delta;
      elapsed += delta;
      millis -= delta;
      if (manual || left > 0) break;
      advance();
    }
  }

  void extend() {
    if (!done && phase.breakTime && extra < 3600000) extra += 15000;
  }

  Json get json => {
    'plan': plan.json,
    'prep': prep,
    'start': start.toIso8601String(),
    'pos': pos,
    'elapsed': elapsed,
    'total': total,
    'extra': extra,
    'actual': actual,
  };
  factory Session.read(Json d) {
    final s = Session(
      Program.read(d['plan']),
      _integer(d['prep'], 0, 60),
      start: DateTime.parse(d['start']),
    );
    s.pos = _integer(d['pos'], 0, s.steps.length);
    s.elapsed = _integer(d['elapsed'], 0, 1 << 45);
    s.total = _integer(d['total'], 0, 1 << 45);
    s.extra = _integer(d['extra'], 0, 3600000);
    s.actual.setAll(0, (d['actual'] as List).cast<int?>());
    s.paused = true;
    return s;
  }
}

class Record {
  String id, note;
  DateTime date;
  Program plan;
  int seconds, feeling;
  List<int> actual;
  Record(
    this.plan,
    this.actual,
    this.date,
    this.seconds,
    this.note,
    this.feeling, {
    String? id,
  }) : id = id ?? uid();
  int get count => actual.where((v) => v > 0).length;
  int get met => targets.indexed.where((e) => actual[e.$1] >= e.$2.goal).length;
  // Match by the movement and local group. Reordering the plan must not
  // cause a previous result to be shown for the wrong exercise.
  int? previousSet(Program current, int index, int group) {
    final move = current.moves[index];
    bool same(Move m) => m.name == move.name && m.pose == move.pose;
    var occurrence = current.moves.take(index).where(same).length;
    int offset = 0;
    for (final m in plan.moves) {
      if (same(m) && occurrence-- == 0) {
        if (group >= m.sets.length ||
            m.sets[group].timed != move.sets[group].timed) {
          return null;
        }
        return actual[offset + group];
      }
      offset += m.sets.length;
    }
    return null;
  }

  List<Series> get targets => plan.moves.expand((m) => m.sets).toList();
  int volume(bool timed) => targets.indexed.fold(
    0,
    (n, e) => n + (e.$2.timed == timed ? actual[e.$1] : 0),
  );
  Json get json => {
    'id': id,
    'date': date.toIso8601String(),
    'plan': plan.json,
    'actual': actual,
    'seconds': seconds,
    'note': note,
    'feeling': feeling,
  };
  factory Record.read(Json d) {
    final p = Program.read(d['plan']);
    final a = (d['actual'] as List).map((v) => _integer(v, 0, 99999)).toList();
    if (a.length != p.count || !a.any((v) => v > 0)) {
      throw const FormatException();
    }
    return Record(
      p,
      a,
      DateTime.parse(d['date']),
      _integer(d['seconds'], 0, 1 << 40),
      d['note'],
      _integer(d['feeling'], -1, 3),
      id: _name(d['id']),
    );
  }
}

class Journal {
  List<Program> plans = starterPlans();
  List<Record> logs = [];
  String selected = 'power', pickedOn = '';
  int prep = 5;
  bool sound = true, vibrate = true, beat = false;
  int goal = 3;
  Program? active(DateTime date) {
    if (plans.isEmpty) return null;
    final chosen = plans.where((p) => p.id == selected).firstOrNull;
    if (keyOf(date) == pickedOn && chosen != null) return chosen;
    final scheduled = plans.where((p) => p.days.contains(date.weekday));
    return scheduled.firstOrNull ?? chosen ?? plans.first;
  }

  void choose(Program p) {
    selected = p.id;
    pickedOn = keyOf(DateTime.now());
  }

  Iterable<Record> on(DateTime day) =>
      logs.where((r) => keyOf(r.date) == keyOf(day));
  Record? lastFor(Program plan) =>
      logs.where((r) => r.plan.id == plan.id).firstOrNull;
  int weekCount(DateTime now) => List.generate(
    7,
    (i) => dayOf(now, 1 - now.weekday + i),
  ).where((day) => on(day).isNotEmpty).length;
  Json get json => {
    'format': 1,
    'plans': plans.map((p) => p.json).toList(),
    'logs': logs.map((r) => r.json).toList(),
    'selected': selected,
    'pickedOn': pickedOn,
    'prep': prep,
    'sound': sound,
    'vibrate': vibrate,
    'beat': beat,
    'goal': goal,
  };
  factory Journal.read(Json d) {
    if (d['format'] != 1) throw const FormatException();
    final j = Journal()
      ..plans = _read(d['plans'], Program.read, min: 0, max: 10000)
      ..logs = _read(d['logs'], Record.read, min: 0, max: 100000)
      ..selected = d['selected']
      ..pickedOn = d['pickedOn']
      ..prep = _integer(d['prep'], 0, 60)
      ..goal = _integer(d['goal'], 1, 7)
      ..sound = d['sound']
      ..vibrate = d['vibrate']
      ..beat = d['beat'];
    if (j.plans.map((p) => p.id).toSet().length != j.plans.length) {
      throw const FormatException();
    }
    return j;
  }
  Journal();
}
