part of 'main.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> with WidgetsBindingObserver {
  int tab = 0;
  DateTime today = DateTime.now();
  Timer? midnight;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    midnight = Timer.periodic(const Duration(seconds: 30), (_) {
      if (keyOf(today) != keyOf(DateTime.now())) refresh();
    });
  }

  @override
  void dispose() {
    midnight?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  void refresh() {
    if (mounted) setState(() => today = DateTime.now());
  }

  void select(int value) {
    setState(() => tab = value);
    refresh();
  }

  void pick(Program p) {
    book.choose(p);
    persist();
    select(0);
  }

  Future<void> edit([Program? p]) async {
    final result = await go<Program>(context, PlanPage(plan: p?.copy()));
    if (!mounted || result == null) return;
    final i = book.plans.indexWhere((v) => v.id == result.id);
    if (i < 0) {
      book.plans.insert(0, result);
    } else {
      book.plans[i] = result;
    }
    pick(result);
    toast('计划已保存');
  }

  Future<void> editMove(Program p, int i) async {
    final result = await go<Move>(
      context,
      MovePage(initial: p.moves[i].copy(), last: i == p.moves.length - 1),
    );
    if (result != null && mounted) {
      p.moves[i] = result;
      refresh();
      persist();
      toast(draft == null ? '已更新 ${result.name}' : '调整将在下次训练生效');
    }
  }

  Future<void> choosePlan() async {
    final id = await sheet<String>(
      context,
      '切换计划',
      (ctx) => Column(
        children: [
          for (final p in book.plans)
            item(
              Icons.layers_outlined,
              p.name,
              () => Navigator.pop(ctx, p.id),
              sub: '${p.moves.length} 个动作 · ${p.count} 组 · ${p.duration}',
              trailing: p == book.active(today)
                  ? const Icon(Icons.check_circle_rounded, color: blue)
                  : null,
            ),
          gap(12),
          primary(
            '新建计划',
            () => Navigator.pop(ctx, ''),
            icon: Icons.add_rounded,
          ),
        ],
      ),
    );
    if (!mounted || id == null) return;
    if (id.isEmpty) {
      edit();
    } else {
      pick(book.plans.firstWhere((p) => p.id == id));
    }
  }

  Future<void> start(Program? plan) async {
    if (draft != null && plan != null) {
      final resume = await sheet<int>(
        context,
        '还有训练未结束',
        (ctx) => Column(
          children: [
            item(
              Icons.play_circle_fill_rounded,
              '继续「${draft!.plan.name}」',
              () => Navigator.pop(ctx, 1),
              sub: '已完成 ${draft!.completed} / ${draft!.plan.count} 组',
              color: blue,
            ),
            item(
              Icons.restart_alt_rounded,
              '放弃进度，开始新训练',
              () => Navigator.pop(ctx, 2),
              color: red,
            ),
          ],
        ),
      );
      if (resume == null || !mounted) return;
      if (resume == 2) {
        if (!await confirm(
              context,
              '放弃上次训练？',
              '尚未打卡的进度会被清除。',
              '放弃并开始',
              danger: true,
            ) ||
            !mounted) {
          return;
        }
        draft = null;
      }
    }
    draft ??= Session(plan!.copy(), book.prep);
    persist(true);
    final saved = await go<bool>(context, Player(draft!));
    if (!mounted) return;
    if (saved == true) {
      select(2);
      toast('已打卡，训练记录已保存');
    } else {
      refresh();
    }
  }

  Future<void> manage(Program p) async {
    final v = await sheet<int>(
      context,
      p.name,
      (ctx) => Column(
        children: [
          item(Icons.edit_outlined, '编辑计划', () => Navigator.pop(ctx, 0)),
          item(Icons.copy_rounded, '复制计划', () => Navigator.pop(ctx, 1)),
          item(
            Icons.delete_outline_rounded,
            '删除计划',
            () => Navigator.pop(ctx, 2),
            color: red,
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (v == 0) {
      edit(p);
    }
    if (v == 1) {
      final q = p.copy()
        ..name = '${p.name} 副本'
        ..id = uid()
        ..days = [];
      edit(q);
    }
    if (v == 2 &&
        await confirm(
          context,
          '删除「${p.name}」？',
          '已保存的训练记录会保留。',
          '删除',
          danger: true,
        )) {
      book.plans.remove(p);
      persist();
      refresh();
    }
  }

  void showDay(DateTime d) async {
    final plans = book.plans.where((p) => p.days.contains(d.weekday)).toList();
    final logs = book.on(d).toList();
    final chosen = await sheet<Object>(
      context,
      '${d.month} 月 ${d.day} 日  周${weekdays[d.weekday - 1]}',
      (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (logs.isNotEmpty)
            for (final r in logs)
              item(
                Icons.task_alt_rounded,
                r.plan.name,
                () => Navigator.pop(ctx, r),
                sub: '完成 ${r.count} 组 · ${span(r.seconds)}',
                color: teal,
              ),
          if (logs.isEmpty && dayOf(d).isBefore(dayOf(today)))
            txt('这天没有训练记录', 15, muted),
          if (!dayOf(d).isBefore(dayOf(today))) ...[
            if (plans.isEmpty)
              txt('这天没有固定安排，可自由选择训练。', 14, muted, FontWeight.w400, 2),
            for (final p in plans)
              item(
                Icons.calendar_today_outlined,
                p.name,
                () => Navigator.pop(ctx, p),
                sub: p.schedule,
              ),
          ],
          gap(18),
          primary('管理每周计划', () => Navigator.pop(ctx, 1), color: ice, fg: blue),
        ],
      ),
    );
    if (!mounted) return;
    if (chosen is Program) edit(chosen);
    if (chosen == 1) select(1);
    if (chosen is Record) {
      await detail(context, chosen);
      refresh();
    }
  }

  Widget week() => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: List.generate(7, (i) {
      final d = dayOf(today, 1 - today.weekday + i);
      final done = book.on(d).isNotEmpty;
      final now = d.weekday == today.weekday;
      final planned = book.plans.any((p) => p.days.contains(d.weekday));
      return Expanded(
        child: Semantics(
          label: '${d.month}月${d.day}日${done ? "已打卡" : ""}',
          child: tap(
            () => showDay(d),
            Column(
              children: [
                txt(weekdays[i], 12, now ? blue : muted, b),
                gap(6),
                Container(
                  height: 36,
                  width: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: now
                        ? blue
                        : done
                        ? lime
                        : Colors.transparent,
                  ),
                  child: txt(
                    '${d.day}',
                    17,
                    now ? white : ink,
                    now ? heavy : b,
                  ),
                ),
                gap(3),
                Container(
                  width: 5,
                  height: 5,
                  decoration: panel(
                    done
                        ? teal
                        : planned
                        ? blue
                        : Colors.transparent,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }),
  );
  Widget hero(Program p) => LayoutBuilder(
    builder: (ctx, c) {
      final w = c.maxWidth, h = w * .566;
      final checked = book.on(today).any((r) => r.plan.id == p.id);
      return SizedBox(
        height: h,
        child: Poster(
          p.cover,
          child: Padding(
            padding: EdgeInsets.fromLTRB(w * .057, h * .072, 0, h * .095),
            child: Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: w * .405,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tap(
                      choosePlan,
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 5,
                          horizontal: 10,
                        ),
                        decoration: panel(white.withValues(alpha: .18), 25),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            txt(checked ? '今日已练' : '今日计划', 12, white, b),
                            space(5),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 17,
                              color: white,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(flex: 2),
                    SizedBox(
                      height: h * .205,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: txt(
                          p.name,
                          w * (p.name.characters.length > 5 ? 0.061 : 0.082),
                          white,
                          heavy,
                        ),
                      ),
                    ),
                    gap(4),
                    SizedBox(
                      width: w * .354,
                      child: fit(
                        Row(
                          children: [
                            const Icon(
                              Icons.timer_outlined,
                              size: 16,
                              color: white,
                            ),
                            space(4),
                            txt(p.duration, 14, white, b),
                            space(7),
                            txt('·', 14, white, b),
                            space(7),
                            txt('${p.count} 组', 14, white, b),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(flex: 4),
                    SizedBox(
                      width: w * .39,
                      child: primary(
                        checked ? '再练一次' : '开始训练',
                        () => start(p),
                        icon: Icons.play_arrow_rounded,
                        color: lime,
                        fg: ink,
                        h: h * .228,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
  Widget rowMove(Program p, int i) {
    final m = p.moves[i];
    return tap(
      () => editMove(p, i),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Pose(m.pose, w: 72, h: 56, fill: const Color(0xfff1f4fe)),
            space(13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  txt(m.name, 16, ink, b),
                  gap(5),
                  txt(m.targets, 13, muted, FontWeight.w500, 2),
                ],
              ),
            ),
            space(4),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * .25,
              ),
              child: txt(m.rests, 12, muted, FontWeight.w500, 2),
            ),
            space(2),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: Color(0xffa1aabd),
            ),
          ],
        ),
      ),
    );
  }

  Widget training() {
    final p = book.active(today);
    final previous = p == null ? null : book.lastFor(p);
    return ListView(
      key: const PageStorageKey('training'),
      padding: const EdgeInsets.fromLTRB(side, 10, side, 22),
      children: [
        Row(
          children: [
            CustomPaint(size: const Size(38, 28), painter: BrandMark()),
            space(7),
            Transform(
              transform: Matrix4.skewX(-.10),
              child: txt('练刻', 25, ink, heavy),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: tap(
                    () => select(2),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.local_fire_department_rounded,
                            size: 21,
                            color: Color(0xffff7437),
                          ),
                          space(4),
                          txt(
                            '本周 ${book.weekCount(today)}/${book.goal} 天',
                            13,
                            ink,
                            b,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            space(7),
            iconBtn(Icons.tune_rounded, settings, '设置', fill: white, size: 22),
          ],
        ),
        gap(17),
        week(),
        gap(10),
        if (draft != null) ...[
          tap(
            () => start(null),
            box(
              Row(
                children: [
                  const Icon(
                    Icons.pause_circle_filled_rounded,
                    color: lime,
                    size: 30,
                  ),
                  space(10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        txt(draft!.plan.name, 16, white, b),
                        txt(
                          '已完成 ${draft!.completed} / ${draft!.plan.count} 组',
                          13,
                          white70,
                        ),
                      ],
                    ),
                  ),
                  txt(draft!.done ? '核对打卡' : '继续训练', 14, lime, b),
                  const Icon(Icons.chevron_right_rounded, color: lime),
                ],
              ),
              color: ink,
            ),
          ),
          gap(14),
        ],
        if (p == null)
          emptyState(
            Icons.playlist_add_rounded,
            '创建你的第一个计划',
            '先挑选动作，再逐组设置目标。',
            action: primary('新建计划', edit, icon: Icons.add_rounded),
          )
        else ...[
          hero(p),
          if (previous != null) ...[
            gap(12),
            tap(
              () async {
                await detail(context, previous);
                refresh();
              },
              box(
                Row(
                  children: [
                    const Icon(Icons.history_rounded, color: blue, size: 21),
                    space(8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          fit(
                            txt(
                              '上次训练   ${previous.date.month} 月 ${previous.date.day} 日',
                              13,
                              muted,
                              b,
                            ),
                          ),
                          gap(4),
                          fit(
                            txt(
                              '完成 ${previous.count} 组   ·   达标 ${previous.met}/${previous.plan.count} 组',
                              15,
                              ink,
                              b,
                            ),
                          ),
                        ],
                      ),
                    ),
                    space(12),
                    SizedBox.square(
                      dimension: 42,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned.fill(
                            child: CircularProgressIndicator(
                              value: previous.met / previous.plan.count,
                              backgroundColor: ice,
                              color: blue,
                              strokeWidth: 4,
                              strokeCap: StrokeCap.round,
                            ),
                          ),
                          txt(
                            '${(100 * previous.met / previous.plan.count).floor()}%',
                            12,
                            blue,
                            b,
                          ),
                        ],
                      ),
                    ),
                    space(6),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: muted,
                      size: 19,
                    ),
                  ],
                ),
                pad: 13,
                r: 17,
              ),
            ),
          ],
          gap(12),
          heading(
            '训练动作',
            action: actionLabel(Icons.edit_outlined, '调整计划', () => edit(p)),
          ),
          gap(4),
          box(
            Column(
              children: [
                for (int i = 0; i < p.moves.length; i++) ...[
                  if (i > 0) lineBreak(96),
                  rowMove(p, i),
                ],
              ],
            ),
            pad: 2,
          ),
        ],
      ],
    );
  }

  Widget library() => ListView(
    key: const PageStorageKey('plans'),
    padding: const EdgeInsets.fromLTRB(side, 16, side, 24),
    children: [
      Row(
        children: [
          Expanded(child: txt('我的计划', 26, ink, heavy)),
          actionLabel(Icons.add_circle_outline_rounded, '新建计划', edit),
        ],
      ),
      gap(14),
      if (book.plans.isEmpty)
        emptyState(
          Icons.calendar_today_outlined,
          '还没有计划',
          '从动作库中选几个喜欢的动作。',
          action: primary('新建计划', edit),
        )
      else ...[
        for (final p in book.plans) ...[
          box(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tap(
                  () => edit(p),
                  AspectRatio(
                    aspectRatio: 2.12,
                    child: Poster(
                      p.cover,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: .426,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                fit(txt(p.schedule, 13, white, b)),
                                gap(6),
                                txt(
                                  p.name,
                                  p.name.characters.length > 5 ? 17 : 22,
                                  white,
                                  heavy,
                                  2,
                                ),
                                gap(9),
                                fit(
                                  txt(
                                    '${p.moves.length} 动作 · ${p.count} 组 · ${p.duration}',
                                    13,
                                    white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 5, 10, 6),
                  child: Row(
                    children: [
                      actionLabel(
                        Icons.edit_outlined,
                        '编辑',
                        () => edit(p),
                        color: ink,
                      ),
                      iconBtn(
                        Icons.more_horiz_rounded,
                        () => manage(p),
                        '更多操作',
                      ),
                      const Spacer(),
                      if (book.active(today) == p)
                        chip('今日计划', icon: Icons.check_rounded)
                      else
                        actionLabel(
                          Icons.calendar_today_outlined,
                          '今天练',
                          () => pick(p),
                        ),
                      space(9),
                      iconBtn(
                        Icons.play_arrow_rounded,
                        () => start(p),
                        '开始训练',
                        color: white,
                        fill: blue,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            pad: 0,
            r: 25,
          ),
          gap(16),
        ],
        txt(
          '在计划里选择训练日。当天有多个安排时，首页会优先显示排在最前的计划，也可以手动切换。',
          13,
          muted,
          FontWeight.w400,
          null,
        ),
      ],
    ],
  );
  Future<void> settings() async {
    await go(context, const SettingsPage());
    refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (failure != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: inset,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                txt(failure!, 16, ink, b, null),
                gap(12),
                primary('从备份恢复', () async {
                  if (await importData(context)) {
                    failure = null;
                    refresh();
                  }
                }),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: switch (tab) {
              0 => training(),
              1 => library(),
              _ => History(settings: settings),
            },
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: white,
          border: Border(top: BorderSide(color: line)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 68,
            child: Row(
              children: List.generate(3, (i) {
                final active = tab == i;
                final color = active ? blue : muted;
                final icon = [
                  Icons.fitness_center_rounded,
                  active ? Icons.layers_rounded : Icons.layers_outlined,
                  active
                      ? Icons.insert_chart_rounded
                      : Icons.insert_chart_outlined_rounded,
                ][i];
                return Expanded(
                  child: Semantics(
                    selected: active,
                    child: tap(
                      () => select(i),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeOut,
                            width: active ? 54 : 40,
                            height: 30,
                            decoration: panel(
                              active ? ice : Colors.transparent,
                              18,
                            ),
                            child: Icon(icon, size: 23, color: color),
                          ),
                          gap(2),
                          txt(
                            ['训练', '计划', '记录'][i],
                            12,
                            color,
                            active ? heavy : b,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

const white70 = Color(0xffb8c4de);
