part of 'main.dart';

const night = Color(0xff10172e),
    slate = Color(0xff202c49),
    mint = Color(0xff77e6fd);

class Player extends StatefulWidget {
  final Session run;
  const Player(this.run, {super.key});
  @override
  State<Player> createState() => _PlayerState();
}

class _PlayerState extends State<Player> with WidgetsBindingObserver {
  late final s = widget.run;
  late final previous = book.lastFor(s.plan);
  final watch = Stopwatch();
  Timer? timer;
  int last = 0, checkpoint = 0;
  bool reviewing = false, dialog = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    device('awake', true);
    if (!s.paused) watch.start();
    timer = Timer.periodic(const Duration(milliseconds: 80), (_) => pulse());
    if (s.done) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) review();
      });
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    watch.stop();
    WidgetsBinding.instance.removeObserver(this);
    device('awake', false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && !s.paused && !s.done) pause();
  }

  void cue({bool finish = false}) {
    if (book.sound) device('tone', finish ? 2 : 1);
    if (book.vibrate) device('buzz');
  }

  void pulse() {
    if (!mounted || s.paused || s.done) return;
    final now = watch.elapsedMilliseconds;
    final oldPos = s.pos, sec = s.remaining, rep = s.rep;
    s.tick(now - last);
    last = now;
    if (s.pos != oldPos) {
      cue(finish: s.done);
      if (s.done) watch.stop();
    } else if (book.sound &&
        ((!s.manual && sec != s.remaining && s.remaining <= 3) ||
            (book.beat &&
                s.phase.exercise &&
                !s.set.timed &&
                !s.manual &&
                rep != s.rep))) {
      device('tone', 0);
    }
    if (s.pos != oldPos || now - checkpoint >= 4000) {
      checkpoint = now;
      persist(true);
    }
    setState(() {});
    if (s.done) review();
  }

  void pause() {
    s.paused = true;
    watch.stop();
    setState(() {});
    persist(true);
  }

  void play() {
    s.paused = false;
    watch.start();
    setState(() {});
  }

  Future<void> advance({bool skip = false}) async {
    if (dialog || s.done) return;
    final running = !s.paused;
    pause();
    dialog = true;
    int? result;
    if (s.phase.exercise) {
      if (skip) {
        if (!await confirm(context, '跳过本组？', '本组将记为 0，结束后仍可更正。', '跳过')) {
          dialog = false;
          return;
        }
        result = 0;
      } else {
        final proposed = s.set.timed
            ? math.max(1, s.elapsed ~/ 1000)
            : s.set.goal;
        result = await number(
          context,
          '这组实际完成多少',
          proposed,
          min: 0,
          max: 99999,
          unit: s.set.timed ? '秒' : '次',
          step: 1,
          presets: {0, proposed, s.set.goal}.toList(),
        );
        if (result == null) {
          dialog = false;
          return;
        }
      }
    }
    if (!mounted) return;
    dialog = false;
    s.advance(result: result);
    if (!s.done &&
        running &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      play();
    }
    persist(true);
    cue(finish: s.done);
    setState(() {});
    if (s.done) review();
  }

  Future<void> menu() async {
    if (dialog || reviewing) return;
    pause();
    dialog = true;
    final cmd = await sheet<int>(
      context,
      '训练已暂停',
      (ctx) => Column(
        children: [
          if (!s.done)
            item(
              Icons.play_circle_fill_rounded,
              '继续训练',
              () => Navigator.pop(ctx, 0),
              color: blue,
            ),
          item(Icons.save_outlined, '保留进度，返回首页', () => Navigator.pop(ctx, 1)),
          item(
            Icons.task_alt_rounded,
            '结束并核对打卡',
            () => Navigator.pop(ctx, 2),
            sub: '完成 ${s.completed} / ${s.plan.count} 组，可修正实际完成量',
          ),
          item(
            Icons.delete_outline_rounded,
            '放弃本次训练',
            () => Navigator.pop(ctx, 3),
            color: red,
          ),
        ],
      ),
    );
    if (!mounted) return;
    dialog = false;
    if (cmd == 0) play();
    if (cmd == 1) {
      Navigator.pop(context, false);
    }
    if (cmd == 2) review();
    if (cmd == 3) discard();
  }

  Future<void> discard() async {
    if (!await confirm(
          context,
          '放弃本次训练？',
          '本次进度会被清除，不会计入打卡。',
          '确认放弃',
          danger: true,
        ) ||
        !mounted) {
      return;
    }
    draft = null;
    persist(true);
    Navigator.pop(context, false);
  }

  Future<void> review() async {
    if (reviewing || !mounted) return;
    reviewing = true;
    pause();
    device('awake', false);
    final result = await go<bool>(context, Review(s));
    if (!mounted) return;
    reviewing = false;
    if (result == true) {
      Navigator.pop(context, true);
      return;
    }
    device('awake', true);
    setState(() {});
  }

  String get stage => switch (s.phase.stage) {
    Stage.ready => '准备开始',
    Stage.work => '正在训练',
    Stage.rest => '组间休息',
    Stage.change => '换动作休息',
  };
  Widget dial(double d, Color color) {
    final manual = s.manual;
    final counted = s.phase.exercise && !s.set.timed && !manual;
    final value = manual
        ? (s.elapsed % 60000) / 60000
        : s.left / math.max(1, s.length);
    return SizedBox.square(
      dimension: d,
      child: CustomPaint(
        painter: DialPainter(value, color),
        child: Center(
          child: FractionallySizedBox(
            widthFactor: .71,
            heightFactor: .65,
            child: FittedBox(
              fit: BoxFit.contain,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  txt(s.paused ? '已暂停' : stage, 18, color, b),
                  gap(6),
                  Text(
                    clockText(manual ? s.elapsed ~/ 1000 : s.remaining),
                    style: style(
                      71,
                      white,
                      heavy,
                    ).copyWith(letterSpacing: -2, height: 1.15),
                  ),
                  gap(9),
                  txt(
                    counted
                        ? '第 ${s.rep} / ${s.set.goal} 次'
                        : manual
                        ? '目标 ${s.set.goal} 次'
                        : s.phase.exercise
                        ? '目标 ${s.set.label}'
                        : s.phase.breakTime
                        ? '放松呼吸'
                        : '就位',
                    17,
                    white,
                    b,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget next() {
    final ph = s.phase;
    final last = previous?.previousSet(s.plan, ph.move, ph.group);
    final reference = last == null
        ? ''
        : '上次 $last ${s.set.timed ? '秒' : '次'}  ·  ';
    final upNext = !ph.exercise;
    final following = s.pos + 1 < s.steps.length ? s.steps[s.pos + 1] : null;
    final upcoming = upNext ? ph : following;
    final movement = upcoming == null ? null : s.plan.moves[upcoming.move];
    String label;
    if (upNext) {
      label = '接下来  ${s.move.name} · ${s.set.label}';
    } else if (upcoming == null) {
      label = '最后一组，完成后核对打卡';
    } else {
      label = upcoming.breakTime
          ? '休息 ${span(upcoming.seconds)}  ·  ${movement!.name}'
          : '接下来  ${movement!.name} · ${movement.sets[upcoming.group].label}';
    }
    return box(
      Row(
        children: [
          Pose(
            (upNext ? s.move : movement ?? s.move).pose,
            w: 61,
            h: 48,
            fill: white,
          ),
          space(13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                txt(label, 15, white, b, 2),
                gap(4),
                txt(
                  s.move.note.isNotEmpty
                      ? s.move.note
                      : s.manual
                      ? '做完后点「完成本组」'
                      : s.phase.exercise && !s.set.timed
                      ? '$reference节奏  ${s.set.pace} 秒 / 次'
                      : '$reference倒计时结束后自动推进',
                  13,
                  white70,
                  FontWeight.w500,
                  2,
                ),
              ],
            ),
          ),
        ],
      ),
      pad: 12,
      color: slate,
      r: 19,
    );
  }

  Widget controls() {
    final rest = s.phase.breakTime;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 5,
              child: primary(
                s.paused ? '继续' : '暂停',
                s.paused ? play : pause,
                icon: s.paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                color: lime,
                fg: night,
                h: 64,
              ),
            ),
            space(12),
            Expanded(
              flex: 4,
              child: primary(
                rest
                    ? '跳过休息'
                    : s.phase.exercise
                    ? '完成本组'
                    : '立即开始',
                advance,
                color: slate,
                h: 64,
              ),
            ),
          ],
        ),
        gap(5),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton.icon(
              onPressed: menu,
              icon: const Icon(Icons.stop_circle_outlined, color: white70),
              label: txt('结束训练', 14, white70, b),
            ),
            if (rest)
              TextButton.icon(
                onPressed: () {
                  setState(() => s.extend());
                  persist(true);
                },
                icon: const Icon(Icons.more_time_rounded, color: mint),
                label: txt('休息 +15 秒', 14, mint, b),
              )
            else if (s.phase.exercise)
              TextButton(
                onPressed: () => advance(skip: true),
                child: txt('跳过本组', 14, white70, b),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ph = s.phase;
    final color = s.paused
        ? white70
        : ph.breakTime
        ? mint
        : lime;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) menu();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
        ),
        child: Scaffold(
          backgroundColor: night,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 515),
                child: Padding(
                  padding: inset,
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final d = math.min(
                        c.maxWidth * .92,
                        math.max(175.0, c.maxHeight - 442),
                      );
                      return SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: c.maxHeight),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              Row(
                                children: [
                                  iconBtn(
                                    Icons.keyboard_arrow_down_rounded,
                                    menu,
                                    '退出训练',
                                    color: white,
                                    fill: slate,
                                  ),
                                  space(10),
                                  Expanded(
                                    child: Center(
                                      child: txt(s.plan.name, 17, white, b),
                                    ),
                                  ),
                                  space(10),
                                  iconBtn(
                                    book.sound
                                        ? Icons.volume_up_rounded
                                        : Icons.volume_off_rounded,
                                    () {
                                      setState(() => book.sound = !book.sound);
                                      persist();
                                    },
                                    '训练声音',
                                    color: white,
                                    fill: slate,
                                  ),
                                ],
                              ),
                              if (s.done) ...[
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 95,
                                  color: lime,
                                ),
                                txt('已到计划终点', 26, white, heavy),
                                primary('核对并打卡', review, color: lime, fg: ink),
                                TextButton(
                                  onPressed: discard,
                                  child: txt('放弃本次训练', 15, white70),
                                ),
                              ] else ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          txt(
                                            '动作 ${ph.move + 1}/${s.plan.moves.length}',
                                            13,
                                            white70,
                                            b,
                                          ),
                                          const Spacer(),
                                          txt(
                                            '总用时  ${clockText(s.total ~/ 1000)}',
                                            13,
                                            white70,
                                            b,
                                          ),
                                        ],
                                      ),
                                      gap(9),
                                      Row(
                                        children: List.generate(
                                          s.plan.moves.length,
                                          (i) => Expanded(
                                            flex: s.plan.moves[i].sets.length,
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 2,
                                                  ),
                                              child: ClipRRect(
                                                borderRadius: radius(10),
                                                child: LinearProgressIndicator(
                                                  value: i < ph.move
                                                      ? 1
                                                      : i > ph.move
                                                      ? 0
                                                      : (ph.group +
                                                                (ph.exercise &&
                                                                        !s.manual
                                                                    ? s.elapsed /
                                                                          math.max(
                                                                            1,
                                                                            s.length,
                                                                          )
                                                                    : 0)) /
                                                            s.move.sets.length,
                                                  color: color,
                                                  backgroundColor: slate,
                                                  minHeight: 5,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  children: [
                                    fit(txt(s.move.name, 31, white, heavy)),
                                    gap(6),
                                    txt(
                                      '第 ${ph.group + 1} / ${s.move.sets.length} 组',
                                      16,
                                      white70,
                                      b,
                                    ),
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 9,
                                  ),
                                  child: dial(d, color),
                                ),
                                next(),
                                gap(5),
                                controls(),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DialPainter extends CustomPainter {
  final double value;
  final Color color;
  DialPainter(this.value, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero), r = size.width / 2 - 10;
    final brush = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..color = slate;
    canvas.drawCircle(center, r, brush);
    final t = 2 * math.pi * value - math.pi / 2;
    brush.color = color;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      -math.pi / 2,
      value * math.pi * 2,
      false,
      brush,
    );
    final knob = center + Offset(math.cos(t) * r, math.sin(t) * r);
    canvas.drawCircle(knob, 9, Paint()..color = color);
    canvas.drawCircle(knob, 4, Paint()..color = night);
    for (int i = 0; i < 60; i++) {
      final a = i * math.pi / 30 - math.pi / 2;
      final u = Offset(math.cos(a), math.sin(a));
      brush
        ..strokeWidth = i % 5 == 0 ? 2.5 : 1.3
        ..color = i % 5 == 0 ? white70 : const Color(0xff394464);
      canvas.drawLine(
        center + u * (r - 16),
        center + u * (r - (i % 5 == 0 ? 23 : 19)),
        brush,
      );
    }
  }

  @override
  bool shouldRepaint(DialPainter old) =>
      old.value != value || old.color != color;
}

class Review extends StatefulWidget {
  final Session run;
  const Review(this.run, {super.key});
  @override
  State<Review> createState() => _ReviewState();
}

class _ReviewState extends State<Review> {
  late final s = widget.run;
  late final Record entry;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    final actual = s.actual.map((n) => n ?? 0).toList();
    if (!s.done && s.phase.exercise && s.set.timed) {
      actual[s.phase.index] = s.elapsed ~/ 1000;
    }
    entry = Record(
      s.plan,
      actual,
      DateTime.now(),
      s.total ~/ 1000,
      '',
      -1,
      id: s.start.toIso8601String(),
    );
  }

  Future<void> save() async {
    if (busy) return;
    if (entry.count == 0) {
      toast('至少完成一组后才能打卡，可点下方数字补录');
      return;
    }
    setState(() => busy = true);
    book.logs.insert(0, entry);
    if (!await persist()) {
      book.logs.remove(entry);
      if (mounted) setState(() => busy = false);
      return;
    }
    draft = null;
    await persist(true);
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> adjust(int i) async {
    final timed = entry.targets[i].timed;
    final n = await number(
      context,
      '实际完成量',
      entry.actual[i],
      max: 99999,
      step: timed ? 5 : 1,
      unit: timed ? '秒' : '次',
      presets: {0, entry.targets[i].goal, entry.actual[i]}.toList(),
    );
    if (mounted && n != null) setState(() => entry.actual[i] = n);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('核对本次训练')),
      bottomNavigationBar: bottom(
        primary(
          busy ? '保存中…' : '确认打卡',
          busy ? null : save,
          icon: Icons.check_circle_outline_rounded,
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(side, 4, side, 24),
          children: [
            score(entry),
            gap(18),
            txt('逐组核对', 19, ink, heavy),
            gap(6),
            txt(
              '自动结束的组按目标预填。点数字修改实际完成量，填 0 表示未做。',
              14,
              muted,
              FontWeight.w400,
              null,
            ),
            gap(14),
            breakdown(entry, adjust: adjust),
            gap(16),
            heading('今天感觉怎么样？'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (int i = 0; i < feelings.length; i++)
                  tap(
                    () => setState(
                      () => entry.feeling = i == entry.feeling ? -1 : i,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: panel(entry.feeling == i ? ink : white, 16),
                      child: txt(
                        feelings[i],
                        14,
                        entry.feeling == i ? white : ink,
                        b,
                      ),
                    ),
                  ),
              ],
            ),
            gap(14),
            TextField(
              maxLength: 300,
              maxLines: 3,
              onChanged: (t) => entry.note = t.trim(),
              decoration: const InputDecoration(
                fillColor: white,
                hintText: '记下今天的状态或下次想调整的地方…',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
