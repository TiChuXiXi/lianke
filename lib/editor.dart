part of 'main.dart';

Future<int?> posePicker(BuildContext context) => sheet<int>(
  context,
  '选择动作',
  (ctx) => Column(
    children: [
      primary(
        '自定义动作',
        () => Navigator.pop(ctx, 9),
        icon: Icons.add_rounded,
        color: ice,
        fg: blue,
        h: 48,
      ),
      gap(14),
      GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 12,
        childAspectRatio: .92,
        children: [
          for (int i = 0; i < 9; i++)
            tap(
              () => Navigator.pop(ctx, i),
              Column(
                children: [
                  Expanded(child: FittedBox(child: Pose(i, w: 101, h: 90))),
                  gap(6),
                  txt(poses[i], 14, ink, b),
                ],
              ),
            ),
        ],
      ),
    ],
  ),
);

class PlanPage extends StatefulWidget {
  final Program? plan;
  const PlanPage({super.key, this.plan});
  @override
  State<PlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends State<PlanPage> {
  late final p = widget.plan ?? Program('', []);
  late final String initial;
  @override
  void initState() {
    super.initState();
    initial = jsonEncode(p.json);
  }

  Future<void> back() async {
    if (initial == jsonEncode(p.json) ||
        await confirm(context, '退出编辑？', '未保存的计划调整将丢失。', '退出', danger: true)) {
      if (mounted) Navigator.pop(context);
    }
  }

  void save() {
    if (p.name.trim().isEmpty) {
      toast('请先填写计划名称');
      return;
    }
    if (p.moves.isEmpty) {
      toast('请至少添加一个动作');
      return;
    }
    p.name = p.name.trim();
    p.days.sort();
    Navigator.pop(context, p);
  }

  Future<void> add() async {
    if (p.moves.length >= 50) {
      toast('每个计划最多 50 个动作');
      return;
    }
    final choice = await posePicker(context);
    if (choice == null || !mounted) return;
    final m = await go<Move>(
      context,
      MovePage(initial: Move.preset(choice), last: true, adding: true),
    );
    if (m != null && mounted) setState(() => p.moves.add(m));
  }

  Future<void> modify(int i) async {
    final result = await go<Move>(
      context,
      MovePage(initial: p.moves[i].copy(), last: i == p.moves.length - 1),
    );
    if (result != null && mounted) setState(() => p.moves[i] = result);
  }

  Future<void> remove(int i) async {
    final m = p.moves[i];
    if (await confirm(
          context,
          '移除「${m.name}」？',
          '将从当前计划中移除此动作。',
          '移除',
          danger: true,
        ) &&
        mounted) {
      setState(() => p.moves.remove(m));
    }
  }

  Widget moveCard(int i) {
    final m = p.moves[i];
    return Container(
      key: ObjectKey(m),
      decoration: panel(),
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          Row(
            children: [
              ReorderableDragStartListener(
                index: i,
                child: const Padding(
                  padding: EdgeInsets.fromLTRB(8, 22, 6, 22),
                  child: Icon(
                    Icons.drag_indicator_rounded,
                    color: muted,
                    size: 20,
                  ),
                ),
              ),
              Expanded(
                child: tap(
                  () => modify(i),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    child: Row(
                      children: [
                        Pose(m.pose, w: 55, h: 53),
                        space(11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              txt(m.name, 16, ink, b),
                              gap(4),
                              txt(m.targets, 13, muted, FontWeight.w500, 2),
                              gap(2),
                              txt(m.rests, 12, muted, FontWeight.w500, 2),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              iconBtn(
                Icons.close_rounded,
                () => remove(i),
                '移除动作',
                color: muted,
                size: 19,
              ),
            ],
          ),
          if (i < p.moves.length - 1) ...[
            lineBreak(14),
            tap(
              () async {
                final v = await number(context, '完成${m.name}后休息', m.gap);
                if (v != null && mounted) setState(() => m.gap = v);
              },
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.hourglass_bottom_rounded,
                      color: blue,
                      size: 16,
                    ),
                    space(6),
                    txt('换动作休息', 13, muted),
                    const Spacer(),
                    txt(m.gap == 0 ? '不休息' : span(m.gap), 14, blue, b),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: blue,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) back();
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text(widget.plan == null ? '新建计划' : '编辑计划'),
        leading: iconBtn(Icons.arrow_back_rounded, back, '返回'),
        actions: [TextButton(onPressed: save, child: const Text('保存'))],
      ),
      bottomNavigationBar: bottom(
        primary('保存计划', save, icon: Icons.check_rounded),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(side, 8, side, 24),
          children: [
            box(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  txt('计划名称', 15, ink, b),
                  gap(10),
                  TextFormField(
                    initialValue: p.name,
                    onChanged: (t) => p.name = t,
                    maxLength: 20,
                    textInputAction: TextInputAction.done,
                    style: style(18, ink, b),
                    decoration: const InputDecoration(
                      hintText: '例如  周末全身训练',
                      counterText: '',
                    ),
                  ),
                  gap(18),
                  Row(
                    children: [
                      txt('训练日', 15, ink, b),
                      const Spacer(),
                      txt(
                        p.days.isEmpty ? '不固定' : '已选 ${p.days.length} 天',
                        13,
                        muted,
                      ),
                    ],
                  ),
                  gap(10),
                  Row(
                    children: List.generate(7, (i) {
                      final active = p.days.contains(i + 1);
                      return Expanded(
                        child: tap(
                          () => setState(() {
                            active ? p.days.remove(i + 1) : p.days.add(i + 1);
                          }),
                          Container(
                            height: 42,
                            alignment: Alignment.center,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: panel(active ? blue : bg, 12),
                            child: txt(
                              weekdays[i],
                              14,
                              active ? white : ink,
                              b,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  gap(14),
                  Row(
                    children: [
                      txt('封面', 15, ink, b),
                      space(8),
                      for (int i = 0; i < 3; i++)
                        Expanded(
                          child: tap(
                            () => setState(() => p.cover = i),
                            Container(
                              height: 46,
                              margin: const EdgeInsets.only(left: 6),
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: p.cover == i
                                      ? ink
                                      : Colors.transparent,
                                  width: 2,
                                ),
                                borderRadius: radius(11),
                              ),
                              child: ClipRRect(
                                borderRadius: radius(7),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.asset(
                                      coverAsset(i),
                                      fit: BoxFit.cover,
                                      alignment: Alignment.topCenter,
                                      cacheWidth: 300,
                                    ),
                                    if (p.cover == i)
                                      const Align(
                                        alignment: Alignment.centerLeft,
                                        child: Icon(
                                          Icons.check_circle_rounded,
                                          size: 16,
                                          color: white,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            gap(12),
            heading(
              '动作顺序',
              action: actionLabel(
                Icons.add_circle_outline_rounded,
                '添加动作',
                add,
              ),
            ),
            if (p.moves.isEmpty)
              emptyState(
                Icons.playlist_add_rounded,
                '安排第一个动作',
                '可以从动作库选，也可以自己命名。',
                action: primary('选择动作', add),
              )
            else ...[
              txt('${p.count} 组 · ${p.duration}   拖动左侧手柄调整顺序', 13, muted),
              gap(12),
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: p.moves.length,
                onReorderItem: (from, to) => setState(() {
                  final m = p.moves.removeAt(from);
                  p.moves.insert(to, m);
                }),
                itemBuilder: (_, i) => moveCard(i),
              ),
              primary(
                '添加动作',
                add,
                icon: Icons.add_rounded,
                color: ice,
                fg: blue,
                h: 48,
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class MovePage extends StatefulWidget {
  final Move initial;
  final bool last, adding;
  const MovePage({
    super.key,
    required this.initial,
    required this.last,
    this.adding = false,
  });
  @override
  State<MovePage> createState() => _MovePageState();
}

class _MovePageState extends State<MovePage> {
  late final m = widget.initial;
  late final String initial;
  @override
  void initState() {
    super.initState();
    initial = jsonEncode(m.json);
  }

  Future<void> back() async {
    if (initial == jsonEncode(m.json) ||
        await confirm(context, '退出编辑？', '未保存的动作调整将丢失。', '退出', danger: true)) {
      if (mounted) Navigator.pop(context);
    }
  }

  void save() {
    if (m.name.trim().isEmpty) {
      toast('请填写动作名称');
      return;
    }
    m.name = m.name.trim();
    m.note = m.note.trim();
    Navigator.pop(context, m);
  }

  void add() {
    if (m.sets.length >= 50) {
      toast('每个动作最多 50 组');
      return;
    }
    setState(() => m.sets.add(m.sets.last.copy()));
  }

  Future<void> groupCount() async {
    final n = await number(
      context,
      '训练组数',
      m.sets.length,
      unit: '组',
      step: 1,
      min: 1,
      max: 50,
      presets: [1, 2, 3, 4, 5, 6, 8],
    );
    if (n == null || !mounted) return;
    if (n < m.sets.length &&
        !await confirm(
          context,
          '减少到 $n 组？',
          '后面 ${m.sets.length - n} 组的设置将移除。',
          '确定',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() {
      while (m.sets.length < n) {
        m.sets.add(m.sets.last.copy());
      }
      m.sets.length = n;
    });
  }

  Future<void> replicate() async {
    if (await confirm(context, '同步第一组的设置？', '后续每组将使用第一组的目标、节奏和组间休息。', '全部应用') &&
        mounted) {
      setState(
        () => m.sets = List.generate(m.sets.length, (_) => m.sets.first.copy()),
      );
    }
  }

  Future<void> target(Series s, int i) async {
    final picked = await sheet<Series>(context, '第 ${i + 1} 组目标', (ctx) {
      final t = s.copy();
      return StatefulBuilder(
        builder: (ctx, update) {
          return Column(
            children: [
              Row(
                children: [
                  for (final timed in [false, true])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: primary(
                          timed ? '按时间' : '按次数',
                          () => update(() {
                            if (timed != t.timed) {
                              t.timed = timed;
                              t.goal = timed ? 30 : 12;
                            }
                          }),
                          color: t.timed == timed ? blue : bg,
                          fg: t.timed == timed ? white : muted,
                          h: 46,
                        ),
                      ),
                    ),
                ],
              ),
              gap(14),
              item(
                Icons.flag_outlined,
                t.timed ? '保持时长' : '目标次数',
                () async {
                  final v = await number(
                    ctx,
                    t.timed ? '目标时长' : '目标次数',
                    t.goal,
                    min: 1,
                    max: t.timed ? 3600 : 999,
                    unit: t.timed ? '秒' : '次',
                    step: t.timed ? 5 : 1,
                    presets: t.timed
                        ? [15, 20, 30, 45, 60, 90]
                        : [6, 8, 10, 12, 15, 20],
                  );
                  if (v != null && ctx.mounted) update(() => t.goal = v);
                },
                trailing: trailing(t.label),
              ),
              if (!t.timed) ...[
                lineBreak(),
                item(
                  Icons.timer_outlined,
                  '推进方式',
                  () async {
                    final v = await number(
                      ctx,
                      '每次用时，填 0 手动完成',
                      t.pace,
                      max: 30,
                      unit: '秒',
                      step: 1,
                      presets: [0, 1, 2, 3, 4, 5],
                    );
                    if (v != null && ctx.mounted) update(() => t.pace = v);
                  },
                  trailing: trailing(t.manual ? '手动确认' : '${t.pace} 秒 / 次'),
                ),
              ],
              gap(12),
              box(
                Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: blue,
                      size: 19,
                    ),
                    space(9),
                    Expanded(
                      child: txt(
                        t.manual
                            ? '正计时，点「完成本组」后再推进。'
                            : '倒计时 ${span(t.seconds)} 后自动推进，训练中可以暂停。',
                        14,
                        ink,
                        FontWeight.w400,
                        3,
                      ),
                    ),
                  ],
                ),
                color: ice,
              ),
              gap(20),
              primary('确认目标', () => Navigator.pop(ctx, t)),
            ],
          );
        },
      );
    });
    if (mounted && picked != null) setState(() => m.sets[i] = picked);
  }

  Widget trailing(String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      txt(label, 15, blue, b),
      const Icon(Icons.chevron_right_rounded, color: blue, size: 20),
    ],
  );
  Widget cell(int i) {
    final s = m.sets[i], end = i == m.sets.length - 1;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Center(child: txt('${i + 1}', 16, ink, heavy)),
          ),
          space(5),
          Expanded(
            flex: 6,
            child: tap(
              () => target(s, i),
              Container(
                height: 65,
                decoration: panel(ice, 14),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    fit(txt(s.label, 16, blue, b)),
                    gap(2),
                    fit(
                      txt(
                        s.timed
                            ? '倒计时'
                            : s.manual
                            ? '手动确认'
                            : '${s.pace} 秒 / 次',
                        12,
                        muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          space(8),
          Expanded(
            flex: 5,
            child: end
                ? Center(child: txt('末组', 14, muted))
                : tap(
                    () async {
                      final v = await number(
                        context,
                        '第 ${i + 1} 组后休息',
                        s.rest,
                      );
                      if (v != null && mounted) setState(() => s.rest = v);
                    },
                    Container(
                      height: 65,
                      alignment: Alignment.center,
                      decoration: panel(bg, 14),
                      child: fit(
                        txt(s.rest == 0 ? '不休息' : span(s.rest), 15, ink, b),
                      ),
                    ),
                  ),
          ),
          iconBtn(
            Icons.remove_circle_outline_rounded,
            m.sets.length == 1
                ? null
                : () => setState(() => m.sets.removeAt(i)),
            '删除第 ${i + 1} 组',
            size: 19,
            color: muted,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) back();
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text(widget.adding ? '添加动作' : '编辑动作'),
        leading: iconBtn(Icons.arrow_back_rounded, back, '返回'),
        actions: [TextButton(onPressed: save, child: const Text('完成'))],
      ),
      bottomNavigationBar: bottom(
        primary(
          widget.adding ? '加入计划' : '保存动作',
          save,
          icon: Icons.done_rounded,
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(side, 8, side, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            box(
              Column(
                children: [
                  Row(
                    children: [
                      tap(() async {
                        final i = await posePicker(context);
                        if (mounted && i != null) setState(() => m.pose = i);
                      }, Pose(m.pose, w: 71, h: 68)),
                      space(12),
                      Expanded(
                        child: TextFormField(
                          initialValue: m.name,
                          maxLength: 20,
                          textInputAction: TextInputAction.done,
                          onChanged: (t) => m.name = t,
                          style: style(18, ink, b),
                          decoration: const InputDecoration(
                            hintText: '动作名称',
                            counterText: '',
                          ),
                        ),
                      ),
                    ],
                  ),
                  gap(12),
                  TextFormField(
                    initialValue: m.note,
                    maxLength: 64,
                    textInputAction: TextInputAction.done,
                    onChanged: (t) => m.note = t,
                    style: style(14),
                    decoration: const InputDecoration(
                      hintText: '动作备注，如每只哑铃 5 kg（选填）',
                      counterText: '',
                    ),
                  ),
                  gap(6),
                  item(
                    Icons.layers_outlined,
                    '训练组数',
                    groupCount,
                    trailing: trailing('${m.sets.length} 组'),
                  ),
                ],
              ),
            ),
            gap(10),
            heading(
              '逐组设置',
              action: m.sets.length < 2
                  ? null
                  : actionLabel(Icons.copy_all_rounded, '第一组应用到全部', replicate),
            ),
            box(
              Column(
                children: [
                  gap(5),
                  Row(
                    children: [
                      SizedBox(
                        width: 39,
                        child: Center(child: txt('组', 12, muted, b)),
                      ),
                      Expanded(
                        flex: 6,
                        child: Center(child: txt('目标 / 节奏', 12, muted, b)),
                      ),
                      space(8),
                      Expanded(
                        flex: 5,
                        child: Center(child: txt('组后休息', 12, muted, b)),
                      ),
                      space(44),
                    ],
                  ),
                  for (int i = 0; i < m.sets.length; i++) cell(i),
                  TextButton.icon(
                    onPressed: add,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('增加一组'),
                  ),
                ],
              ),
              pad: 10,
            ),
            gap(12),
            if (!widget.last)
              box(
                item(
                  Icons.hourglass_bottom_rounded,
                  '换动作休息',
                  () async {
                    final v = await number(context, '换动作休息', m.gap);
                    if (mounted && v != null) setState(() => m.gap = v);
                  },
                  sub: '最后一组结束后生效',
                  trailing: trailing(m.gap == 0 ? '不休息' : span(m.gap)),
                ),
                pad: 10,
              ),
            gap(12),
            txt(
              '点蓝色目标可切换计时或计次。组后休息设为 0 秒时，下一组会直接开始。',
              13,
              muted,
              FontWeight.w400,
              null,
            ),
          ],
        ),
      ),
    ),
  );
}
