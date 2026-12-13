part of 'main.dart';

Widget score(Record r) => box(
  Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(child: txt(r.plan.name, 21, white, heavy)),
          space(6),
          chip(
            r.met == r.plan.count ? '全部达标' : '达标 ${r.met}/${r.plan.count} 组',
            color: ink,
            fill: lime,
            icon: Icons.done_rounded,
          ),
        ],
      ),
      gap(20),
      Row(
        children: [
          stat('完成组数', '${r.count}/${r.plan.count}'),
          stat('训练用时', clockText(r.seconds)),
          stat('累计次数', '${r.volume(false)}'),
        ],
      ),
      if (r.volume(true) > 0) ...[
        gap(15),
        txt('计时动作累计  ${span(r.volume(true))}', 13, white70, b),
      ],
    ],
  ),
  color: night,
  pad: 20,
);
Widget stat(String label, String value) => Expanded(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      fit(txt(value, 26, white, heavy)),
      gap(4),
      txt(label, 13, white70),
    ],
  ),
);
Widget breakdown(Record r, {void Function(int)? adjust}) {
  int offset = 0;
  final rows = <Widget>[];
  for (final m in r.plan.moves) {
    final base = offset;
    offset += m.sets.length;
    rows.add(
      box(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Pose(m.pose, w: 58, h: 46),
                space(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      txt(m.name, 16, ink, b),
                      gap(4),
                      txt('目标  ${m.targets}', 13, muted, FontWeight.w500, null),
                    ],
                  ),
                ),
              ],
            ),
            gap(12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, s) in m.sets.indexed)
                  tap(
                    adjust == null ? null : () => adjust(i + base),
                    Container(
                      decoration: panel(
                        r.actual[i + base] >= s.goal
                            ? const Color(0xffe3f8f1)
                            : bg,
                        13,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          txt('第 ${i + 1} 组', 11, muted),
                          gap(3),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              txt(
                                '${r.actual[i + base]} ${s.timed ? '秒' : '次'}',
                                15,
                                r.actual[i + base] >= s.goal ? teal : ink,
                                b,
                              ),
                              if (adjust != null) ...[
                                space(4),
                                const Icon(
                                  Icons.edit_rounded,
                                  color: muted,
                                  size: 13,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            if (m.note.isNotEmpty) ...[
              gap(10),
              txt(m.note, 13, muted, FontWeight.w400, null),
            ],
          ],
        ),
        pad: 14,
      ),
    );
    rows.add(gap(10));
  }
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
}

String dateLabel(Record r) =>
    '${r.date.month} 月 ${r.date.day} 日  ${pad(r.date.hour)}:${pad(r.date.minute)}';
Future<void> detail(BuildContext c, Record r) async {
  await go(
    c,
    Builder(
      builder: (ctx) => Scaffold(
        appBar: AppBar(
          title: Text(dateLabel(r)),
          actions: [
            iconBtn(Icons.delete_outline, () async {
              if (!await confirm(
                    ctx,
                    '删除这条打卡？',
                    '删除后，统计数据也会更新。',
                    '删除',
                    danger: true,
                  ) ||
                  !ctx.mounted) {
                return;
              }
              final i = book.logs.indexOf(r);
              if (i < 0) return;
              book.logs.removeAt(i);
              if (!await persist()) {
                book.logs.insert(i, r);
                return;
              }
              if (ctx.mounted) Navigator.pop(ctx);
            }, '删除记录'),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: inset,
            children: [
              score(r),
              gap(14),
              if (r.feeling >= 0 || r.note.isNotEmpty)
                box(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (r.feeling >= 0)
                        chip(feelings[r.feeling], icon: Icons.mood_rounded),
                      if (r.note.isNotEmpty) ...[
                        gap(8),
                        txt(r.note, 15, ink, FontWeight.w400, null),
                      ],
                    ],
                  ),
                ),
              heading('逐组记录'),
              breakdown(r),
            ],
          ),
        ),
      ),
    ),
  );
}

class History extends StatefulWidget {
  final VoidCallback settings;
  const History({super.key, required this.settings});
  @override
  State<History> createState() => _HistoryState();
}

class _HistoryState extends State<History> {
  DateTime month = DateTime.now();
  int? selected;
  void switchMonth(int delta) => setState(() {
    month = DateTime(month.year, month.month + delta);
    selected = null;
  });
  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final start = DateTime(month.year, month.month);
    final current = month.year == today.year && month.month == today.month;
    final days = DateTime(month.year, month.month + 1, 0).day;
    final logs = book.logs
        .where((r) => r.date.year == month.year && r.date.month == month.month)
        .toList();
    final done = logs.map((r) => r.date.day).toSet();
    final seconds = logs.fold(0, (t, r) => t + r.seconds);
    final shown = logs
        .where((r) => selected == null || r.date.day == selected)
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(side, 16, side, 24),
      children: [
        Row(
          children: [
            Expanded(child: txt('训练记录', 26, ink, heavy)),
            iconBtn(Icons.tune_rounded, widget.settings, '设置', fill: white),
          ],
        ),
        gap(15),
        box(
          Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: txt(
                      '${month.year} 年 ${month.month} 月',
                      19,
                      white,
                      heavy,
                    ),
                  ),
                  iconBtn(
                    Icons.chevron_left_rounded,
                    () => switchMonth(-1),
                    '上个月',
                    color: white,
                  ),
                  iconBtn(
                    Icons.chevron_right_rounded,
                    current ? null : () => switchMonth(1),
                    '下个月',
                    color: current ? muted : white,
                  ),
                ],
              ),
              gap(12),
              Row(
                children: [
                  stat('打卡天数', '${done.length} 天'),
                  stat('完成组数', '${logs.fold(0, (n, r) => n + r.count)} 组'),
                  stat(
                    seconds > 0 && seconds < 60 ? '训练秒数' : '训练分钟',
                    '${seconds > 0 && seconds < 60 ? seconds : seconds ~/ 60}',
                  ),
                ],
              ),
              gap(20),
              Row(
                children: [
                  for (final d in weekdays)
                    Expanded(child: Center(child: txt(d, 13, white70))),
                ],
              ),
              gap(7),
              GridView.count(
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.1,
                children: [
                  for (int i = 1; i < start.weekday; i++)
                    const SizedBox.shrink(),
                  for (int i = 1; i <= days; i++)
                    tap(
                      () => setState(() => selected = selected == i ? null : i),
                      Center(
                        child: Container(
                          width: 33,
                          height: 33,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected == i
                                ? blue
                                : done.contains(i)
                                ? lime
                                : Colors.transparent,
                            border: current && i == today.day
                                ? Border.all(color: lime, width: 1.5)
                                : null,
                          ),
                          child: txt(
                            '$i',
                            14,
                            selected == i
                                ? white
                                : done.contains(i)
                                ? night
                                : current && i > today.day
                                ? muted
                                : white,
                            b,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              gap(13),
              Row(
                children: [
                  Container(height: 9, width: 9, decoration: panel(lime)),
                  space(7),
                  txt('已打卡', 12, white70),
                  const Spacer(),
                  tap(
                    () => setState(() {
                      month = today;
                      selected = null;
                    }),
                    Padding(
                      padding: const EdgeInsets.all(5),
                      child: txt(
                        current
                            ? '本周 ${book.weekCount(today)} / ${book.goal} 天'
                            : '回到本月',
                        13,
                        lime,
                        b,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          color: night,
          pad: 16,
        ),
        gap(12),
        heading(
          selected == null ? '本月明细' : '${month.month} 月 $selected 日',
          action: selected == null
              ? txt('${logs.length} 次训练', 14, muted)
              : actionLabel(
                  Icons.close_rounded,
                  '取消筛选',
                  () => setState(() => selected = null),
                ),
        ),
        if (shown.isEmpty)
          emptyState(
            Icons.calendar_month_outlined,
            selected == null ? '这个月还没有打卡' : '这天没有打卡',
            '训练后确认实际完成量，就会出现在这里。',
          ),
        for (final r in shown) ...[
          tap(
            () async {
              await detail(context, r);
              if (mounted) setState(() {});
            },
            box(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      txt(dateLabel(r), 13, muted),
                      const Spacer(),
                      if (r.feeling >= 0) chip(feelings[r.feeling]),
                    ],
                  ),
                  gap(8),
                  Row(
                    children: [
                      Expanded(child: txt(r.plan.name, 18, ink, b)),
                      const Icon(Icons.chevron_right_rounded, color: muted),
                    ],
                  ),
                  gap(7),
                  txt(
                    '${span(r.seconds)}   ·   完成 ${r.count} 组   ·   达标 ${r.met}/${r.plan.count} 组',
                    13,
                    muted,
                    FontWeight.w500,
                    2,
                  ),
                  if (r.note.isNotEmpty) ...[
                    gap(8),
                    txt(r.note, 14, ink, FontWeight.w400, 2),
                  ],
                ],
              ),
            ),
          ),
          gap(10),
        ],
      ],
    );
  }
}

Future<bool> importData(BuildContext c) async {
  if (draft != null) {
    toast('请先结束或放弃当前训练');
    return false;
  }
  try {
    final json = await bridge.invokeMethod<String>('import');
    if (json == null || !c.mounted) return false;
    final incoming = Journal.read(jsonDecode(json));
    if (!await confirm(
      c,
      '恢复备份？',
      '将用备份中的 ${incoming.plans.length} 套计划、${incoming.logs.length} 条记录和设置替换本机数据，不能撤销。',
      '替换并恢复',
      danger: true,
    )) {
      return false;
    }
    final old = book;
    book = incoming;
    if (!await persist()) {
      book = old;
      return false;
    }
    await persist(true);
    toast('备份已恢复');
    return true;
  } catch (_) {
    toast('读取失败，请选择由练刻导出的 JSON 备份');
    return false;
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  Future<void> export() async {
    try {
      final success = await bridge.invokeMethod<String>(
        'export',
        jsonEncode(book.json),
      );
      if (success != null) toast('备份已导出');
    } catch (_) {
      toast('导出未成功，请检查存储位置');
    }
  }

  void change(VoidCallback f) {
    setState(f);
    persist();
  }

  Widget toggle(
    IconData icon,
    String name,
    String subtitle,
    bool value,
    ValueChanged<bool> set,
  ) => item(
    icon,
    name,
    () => change(() => set(!value)),
    sub: subtitle,
    trailing: Switch(value: value, onChanged: (v) => change(() => set(v))),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('训练设置')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(side, 4, side, 30),
        children: [
          heading('训练偏好'),
          box(
            Column(
              children: [
                item(
                  Icons.calendar_today_rounded,
                  '每周目标',
                  () async {
                    final n = await number(
                      context,
                      '每周打卡目标',
                      book.goal,
                      min: 1,
                      max: 7,
                      unit: '天',
                      step: 1,
                      presets: [1, 2, 3, 4, 5, 6, 7],
                    );
                    if (n != null && mounted) change(() => book.goal = n);
                  },
                  trailing: chip('${book.goal} 天'),
                ),
                lineBreak(),
                item(
                  Icons.timer_outlined,
                  '开始前倒计时',
                  () async {
                    final n = await number(
                      context,
                      '准备时间',
                      book.prep,
                      max: 60,
                      step: 1,
                      presets: [0, 3, 5, 10, 15, 30],
                    );
                    if (n != null && mounted) change(() => book.prep = n);
                  },
                  trailing: chip(book.prep == 0 ? '关闭' : '${book.prep} 秒'),
                ),
                lineBreak(),
                toggle(
                  Icons.volume_up_outlined,
                  '提示音',
                  '阶段切换和最后 3 秒提示',
                  book.sound,
                  (v) => book.sound = v,
                ),
                lineBreak(),
                toggle(
                  Icons.graphic_eq_rounded,
                  '节奏提示',
                  '开启提示音后，自动计次时每次响一声',
                  book.beat,
                  (v) => book.beat = v,
                ),
                lineBreak(),
                toggle(
                  Icons.vibration_rounded,
                  '振动提醒',
                  '阶段切换时振动',
                  book.vibrate,
                  (v) => book.vibrate = v,
                ),
              ],
            ),
            pad: 12,
          ),
          gap(10),
          txt(
            '训练时保持亮屏。锁屏或切到后台会自动暂停，返回后点继续。计划时长包含休息，手动计次按每次 3 秒估算。',
            13,
            muted,
            FontWeight.w400,
            null,
          ),
          gap(12),
          heading('本地数据'),
          box(
            Column(
              children: [
                item(
                  Icons.file_upload_outlined,
                  '导出备份',
                  export,
                  sub: '包含计划、已打卡记录和训练设置',
                ),
                lineBreak(),
                item(Icons.file_download_outlined, '从备份恢复', () async {
                  if (await importData(context) && mounted) setState(() {});
                }, sub: '选择练刻导出的 JSON 文件'),
              ],
            ),
            pad: 12,
          ),
          gap(12),
          txt('数据仅保存在这台设备。卸载前请导出备份，并妥善保管文件。', 13, muted, FontWeight.w400, null),
          gap(26),
          Center(child: txt('练刻   1.0.0', 13, muted, b)),
        ],
      ),
    ),
  );
}
