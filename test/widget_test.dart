import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:lianke/main.dart';
import 'package:lianke/model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final writes = <String, String?>{};
  setUp(() {
    book = Journal();
    draft = null;
    writes.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(bridge, (call) async {
          if (call.method == 'write') {
            writes[call.arguments['key']] = call.arguments['data'];
          }
          if (call.method == 'read') {
            return writes[call.arguments['key']];
          }
          return null;
        });
  });
  Future<void> start(
    WidgetTester t, {
    double width = 390,
    double height = 845,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = Size(width, height);
    addTearDown(() {
      t.view.resetPhysicalSize();
      t.view.resetDevicePixelRatio();
    });
    await t.pumpWidget(const LianKe());
    await t.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester t, String label) async {
    final f = find.text(label).first;
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  testWidgets('首页，逐组设置，修改第 2 组休息，恢复持久化记录', (t) async {
    await start(t);
    expect(find.text('开始训练'), findsOneWidget);
    await tapText(t, '俯卧撑');
    await tapText(t, '45 秒');
    await tapText(t, '60');
    await tapText(t, '确定');
    await tapText(t, '保存动作');
    expect(book.plans.first.moves.first.sets[1].rest, 60);
    book = Journal();
    await loadData();
    expect(book.plans.first.moves.first.sets[0].rest, 30);
    expect(book.plans.first.moves.first.sets[1].rest, 60);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('小屏查看三个页签以及设置，长计划名和多组目标', (t) async {
    book.plans[0].name = '这是一条比较长的计划名称';
    book.plans[0].moves[0].sets.last.goal = 100;
    await start(t, width: 320, height: 640);
    await tapText(t, '计划');
    await tapText(t, '编辑');
    expect(find.text('保存计划'), findsOneWidget);
    await tapText(t, '保存计划');
    await tapText(t, '记录');
    await t.tap(find.byTooltip('设置'));
    await t.pumpAndSettle();
    expect(find.text('训练偏好'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('自动推进，核对，确认打卡，然后重载历史', (t) async {
    book.prep = 0;
    book.plans.first.moves = [
      Move('俯卧撑', 0, [Series(1, pace: 1, rest: 1), Series(2, timed: true)]),
    ];
    await start(t);
    await t.tap(find.text('开始训练'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 450));
    expect(find.text('暂停'), findsOneWidget);
    // Pass deterministic elapsed time to the same engine used by the timer.
    draft!.tick(4000);
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(find.text('结束训练'));
    await t.pumpAndSettle();
    await tapText(t, '结束并核对打卡');
    expect(find.text('全部达标'), findsOneWidget);
    await tapText(t, '确认打卡');
    expect(book.logs.single.count, 2);
    expect(draft, isNull);
    book = Journal();
    await loadData();
    expect(book.logs.single.actual, [1, 2]);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('新建自定义计划，在训练日中加入自定义动作', (t) async {
    await start(t);
    await tapText(t, '计划');
    await tapText(t, '新建计划');
    await t.enterText(find.byType(TextFormField).first, '周一训练');
    await tapText(t, '一');
    await tapText(t, '选择动作');
    await tapText(t, '自定义动作');
    await t.enterText(find.byType(TextFormField).first, '肩部动作');
    await tapText(t, '加入计划');
    await tapText(t, '保存计划');
    final plan = book.plans.first;
    expect(plan.days, [1]);
    expect(plan.name, '周一训练');
    expect(plan.moves.single.name, '肩部动作');
    await t.pumpWidget(const SizedBox());
  });
}
