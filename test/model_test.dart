import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:lianke/model.dart';

void main() {
  test('上次训练对照跟随动作顺序，识别重复动作，不混用计次与秒数', () {
    final plan = Program('对照', [
      Move('A', 0, [Series(10)]),
      Move('A', 0, [Series(8)]),
      Move('B', 3, [Series(30, timed: true)]),
    ]);
    final record = Record(plan, [9, 7, 26], DateTime(2026), 80, '', 1);
    final now = plan.copy();
    now.moves.insert(0, now.moves.removeLast());
    expect(record.previousSet(now, 0, 0), 26);
    expect(record.previousSet(now, 1, 0), 9);
    expect(record.previousSet(now, 2, 0), 7);
    now.moves[0].sets.first.timed = false;
    expect(record.previousSet(now, 0, 0), isNull);
  });
  Program sample() => Program('节奏测试', [
    Move('动作一', 0, [
      Series(2, pace: 2, rest: 3),
      Series(4, timed: true, rest: 1),
      Series(2, pace: 0),
    ], gap: 5),
    Move('动作二', 3, [Series(3, timed: true, rest: 11)], gap: 10),
  ]);
  test('逐组休息，末组仅取动作间隔，最后动作没有尾随休息', () {
    final s = Session(sample(), 2);
    expect(s.steps.map((p) => p.seconds), [2, 4, 3, 4, 1, 0, 5, 3]);
    expect(s.plan.seconds, 26);
    s.tick(2550);
    expect(s.total, 550);
    expect(s.phase.stage, Stage.work);
    expect(s.rep, 1);
    s.tick(1500);
    expect(s.rep, 2);
    s.tick(2000);
    expect(s.phase.stage, Stage.rest);
    expect(s.actual, [2, null, null, null]);
    s.extend();
    expect(s.left, 17950);
    s.tick(17950);
    expect(s.set.timed, true);
    expect(s.phase.group, 1);
    s.tick(5000);
    expect(s.manual, true);
    s.tick(60000);
    expect(s.manual, true);
    expect(s.elapsed, 60000);
    s.advance(result: 1);
    expect(s.phase.stage, Stage.change);
    s.tick(12000);
    expect(s.done, true);
    expect(s.total, 95000);
    expect(s.actual, [2, 4, 1, 3]);
  });
  test('暂停不计时，序列化后原进度、延长的休息以及实际次数可恢复', () {
    final s = Session(sample(), 0);
    s.tick(4001);
    s.extend();
    s.paused = true;
    s.tick(5000);
    final t = Session.read(jsonDecode(jsonEncode(s.json)));
    expect(t.paused, true);
    expect(t.actual.first, 2);
    expect(t.left, 17999);
    expect(t.total, 4001);
    t.tick(60000);
    expect(t.total, 4001);
    t.paused = false;
    t.tick(18000);
    expect(t.elapsed, 1);
  });
  test('零休息和多步跨越，提前结束和跳过不冒充达标', () {
    final p = sample()..moves.first.gap = 0;
    for (final s in p.moves.first.sets) {
      s.rest = 0;
    }
    final t = Session(p, 0);
    expect(t.steps.length, 4);
    t.tick(8000);
    expect(t.manual, true);
    t.advance(result: 0);
    t.tick(3000);
    expect(t.done, true);
    expect(t.completed, 3);
    final log = Record(
      p,
      t.actual.cast<int>(),
      DateTime(2026, 12, 13),
      11,
      '',
      0,
    );
    expect(log.volume(true), 7);
    expect(log.volume(false), 2);
    expect(log.met, 3);
  });
  test('计划副本独立，多次训练只算一个打卡日，按周统计跨年日期', () {
    final j = Journal();
    final p = sample();
    j.plans.add(p);
    final r = Record(
      p.copy(),
      [1, 4, 0, 5],
      DateTime(2026, 12, 31),
      65,
      '有进步',
      2,
    );
    j.logs.addAll([
      r,
      r,
      Record(p.copy(), [2, 0, 0, 0], DateTime(2027, 1, 1), 5, '', 1),
    ]);
    p.moves.first.sets.first.goal = 8;
    final copy = Journal.read(jsonDecode(jsonEncode(j.json)));
    expect(copy.logs.first.met, 2);
    expect(copy.logs.first.plan.moves.first.sets.first.goal, 2);
    expect(copy.weekCount(DateTime(2027, 1, 3)), 2);
    expect(copy.weekCount(DateTime(2027, 1, 4)), 0);
  });
  test('预约和手动选定计划有正确优先级；拒绝损坏的备份', () {
    final j = Journal();
    j.plans.last.days = [1, 2, 3, 4, 5, 6, 7];
    final now = DateTime.now();
    expect(j.active(now), j.plans.last);
    j.choose(j.plans.first);
    expect(j.active(now), j.plans.first);
    expect(j.active(dayOf(now, 1)), j.plans.last);
    final data = j.json;
    data['plans'][0]['moves'][0]['sets'][0]['goal'] = -3;
    expect(() => Journal.read(data), throwsFormatException);
  });
}
