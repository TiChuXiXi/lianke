part of 'main.dart';

const ink = Color(0xff111931),
    muted = Color(0xff657088),
    blue = Color(0xff2a49fa),
    lime = Color(0xffd2ff48),
    bg = Color(0xfff4f6fb),
    line = Color(0xffe9edf5),
    white = Colors.white,
    ice = Color(0xffeaf0ff),
    red = Color(0xffc93646),
    teal = Color(0xff007467);
const side = 20.0;
const inset = EdgeInsets.symmetric(horizontal: side);
const b = FontWeight.w700, heavy = FontWeight.w900;
TextStyle style(
  double size, [
  Color color = ink,
  FontWeight weight = FontWeight.w500,
]) => TextStyle(
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: 1.3,
  fontFeatures: const [FontFeature.tabularFigures()],
);
Widget txt(
  String text, [
  double size = 15,
  Color color = ink,
  FontWeight weight = FontWeight.w500,
  int? lines = 1,
]) => Text(
  text,
  style: style(size, color, weight),
  maxLines: lines,
  overflow: lines == null ? null : TextOverflow.ellipsis,
);
Widget gap(double h) => SizedBox(height: h);
Widget space(double w) => SizedBox(width: w);
BorderRadius radius(double r) => BorderRadius.circular(r);
BoxDecoration panel([Color color = white, double r = 22]) =>
    BoxDecoration(color: color, borderRadius: radius(r));
Widget box(
  Widget child, {
  double pad = 16,
  Color color = white,
  double r = 22,
}) => Container(
  padding: EdgeInsets.all(pad),
  decoration: panel(color, r),
  child: child,
);
Widget tap(VoidCallback? action, Widget child, {double r = 16}) => Material(
  type: MaterialType.transparency,
  child: InkWell(onTap: action, borderRadius: radius(r), child: child),
);
Widget lineBreak([double indent = 0]) =>
    Divider(height: 1, thickness: 1, color: line, indent: indent);
Widget iconBtn(
  IconData icon,
  VoidCallback? onTap,
  String label, {
  Color color = ink,
  Color? fill,
  double size = 23,
}) => IconButton(
  onPressed: onTap,
  style: IconButton.styleFrom(
    backgroundColor: fill,
    foregroundColor: color,
    minimumSize: const Size(43, 43),
  ),
  icon: Icon(icon, size: size),
  tooltip: label,
);
Widget primary(
  String text,
  VoidCallback? action, {
  IconData? icon,
  Color color = blue,
  Color fg = white,
  double h = 55,
}) => SizedBox(
  width: double.infinity,
  height: h,
  child: FilledButton(
    onPressed: action,
    style: FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 9),
      backgroundColor: color,
      foregroundColor: fg,
      shape: RoundedRectangleBorder(borderRadius: radius(18)),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[Icon(icon, size: 23), space(6)],
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 17, fontWeight: b),
          ),
        ),
      ],
    ),
  ),
);
Widget bottom(Widget child, {Color color = white}) => ColoredBox(
  color: color,
  child: SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
      child: child,
    ),
  ),
);
Widget heading(String title, {Widget? action}) => SizedBox(
  height: 48,
  child: Row(
    children: [
      Expanded(child: txt(title, 19, ink, heavy)),
      ?action,
    ],
  ),
);
Widget actionLabel(
  IconData icon,
  String text,
  VoidCallback action, {
  Color color = blue,
}) => tap(
  action,
  Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: color),
        space(4),
        txt(text, 14, color, b),
      ],
    ),
  ),
);
Widget chip(
  String text, {
  Color color = blue,
  Color fill = ice,
  IconData? icon,
}) => Container(
  decoration: panel(fill, 10),
  padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 9),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (icon != null) ...[Icon(icon, size: 15, color: color), space(4)],
      txt(text, 12, color, b),
    ],
  ),
);
Widget item(
  IconData icon,
  String title,
  VoidCallback action, {
  String? sub,
  Color color = ink,
  Widget? trailing,
}) => tap(
  action,
  Padding(
    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 5),
    child: Row(
      children: [
        Icon(icon, color: color, size: 22),
        space(12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              txt(title, 16, color, b),
              if (sub != null) ...[
                gap(4),
                txt(sub, 13, muted, FontWeight.w400, null),
              ],
            ],
          ),
        ),
        space(4),
        trailing ?? const Icon(Icons.chevron_right_rounded, color: muted),
      ],
    ),
  ),
);
Widget emptyState(IconData icon, String title, String sub, {Widget? action}) =>
    box(
      Center(
        child: Column(
          children: [
            gap(16),
            CircleAvatar(
              radius: 28,
              backgroundColor: ice,
              child: Icon(icon, color: blue, size: 29),
            ),
            gap(13),
            txt(title, 18, ink, b),
            gap(6),
            Text(sub, textAlign: TextAlign.center, style: style(14, muted)),
            gap(15),
            ?action,
            gap(8),
          ],
        ),
      ),
    );
Widget fit(Widget child) => FittedBox(
  fit: BoxFit.scaleDown,
  alignment: Alignment.centerLeft,
  child: child,
);

Future<T?> go<T>(BuildContext c, Widget page) =>
    Navigator.of(c).push<T>(MaterialPageRoute(builder: (_) => page));
Future<T?> sheet<T>(
  BuildContext c,
  String title,
  Widget Function(BuildContext) builder,
) => showModalBottomSheet<T>(
  context: c,
  useSafeArea: true,
  isScrollControlled: true,
  backgroundColor: white,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(width: 36, height: 4, decoration: panel(line)),
            ),
            gap(9),
            Row(
              children: [
                Expanded(child: txt(title, 20, ink, heavy)),
                iconBtn(
                  Icons.close_rounded,
                  () => Navigator.pop(context),
                  '关闭',
                  size: 21,
                ),
              ],
            ),
            gap(12),
            builder(context),
          ],
        ),
      ),
    ),
  ),
);
Future<bool> confirm(
  BuildContext c,
  String title,
  String body,
  String ok, {
  bool danger = false,
}) async =>
    (await showDialog<bool>(
      context: c,
      builder: (ctx) => AlertDialog(
        title: txt(title, 20, ink, b, 2),
        content: txt(body, 15, muted, FontWeight.w400, null),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: txt(ok, 15, danger ? red : blue, b),
          ),
        ],
      ),
    )) ==
    true;
Future<int?> number(
  BuildContext c,
  String title,
  int value, {
  int min = 0,
  int max = 3600,
  String unit = '秒',
  int step = 5,
  List<int>? presets,
}) async {
  final controller = TextEditingController(text: '$value')
    ..selection = TextSelection(baseOffset: 0, extentOffset: '$value'.length);
  ModalRoute<dynamic>? route;
  final res = await sheet<int>(
    c,
    title,
    (ctx) => StatefulBuilder(
      builder: (ctx, update) {
        route ??= ModalRoute.of(ctx);
        final n = int.tryParse(controller.text) ?? -1;
        final valid = n >= min && n <= max;
        void set(int x) => update(() {
          controller.text = '${x.clamp(min, max)}';
          controller.selection = TextSelection(
            baseOffset: 0,
            extentOffset: controller.text.length,
          );
        });
        void save() {
          if (valid) Navigator.pop(ctx, n);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                iconBtn(
                  Icons.remove_rounded,
                  () => set(n - step),
                  '减少',
                  color: blue,
                  fill: ice,
                ),
                space(10),
                Expanded(
                  child: TextField(
                    controller: controller,
                    style: style(25, ink, b),
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      suffixText: unit,
                      hintText: '$min–$max',
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(5),
                    ],
                    onChanged: (_) => update(() {}),
                    onSubmitted: (_) => save(),
                    onTap: () => controller.selection = TextSelection(
                      baseOffset: 0,
                      extentOffset: controller.text.length,
                    ),
                  ),
                ),
                space(10),
                iconBtn(
                  Icons.add_rounded,
                  () => set(n + step),
                  '增加',
                  color: blue,
                  fill: ice,
                ),
              ],
            ),
            gap(12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final v in presets ?? [0, 15, 30, 45, 60, 90])
                  if (v >= min && v <= max)
                    tap(
                      () => set(v),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 11,
                          horizontal: 13,
                        ),
                        decoration: panel(v == n ? blue : bg, 12),
                        child: txt('$v', 15, v == n ? white : ink, b),
                      ),
                    ),
              ],
            ),
            gap(12),
            Center(
              child: txt('可输入 $min 到 $max $unit', 13, valid ? muted : red),
            ),
            gap(14),
            primary('确定', valid ? save : null),
          ],
        );
      },
    ),
  );
  // The route can keep the field mounted until the exit transition ends.
  if (route == null) {
    controller.dispose();
  } else {
    route!.completed.whenComplete(controller.dispose);
  }
  return res;
}

class BrandMark extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 80, size.height / 54);
    final brush = Paint()..color = blue;
    void shape(List<double> a) {
      final path = Path()..moveTo(a[0], a[1]);
      for (int i = 2; i < a.length; i += 2) {
        path.lineTo(a[i], a[i + 1]);
      }
      canvas.drawPath(path..close(), brush);
    }

    shape([0, 37, 21, 7, 33, 7, 12, 37]);
    shape([18, 37, 44, 0, 60, 0, 42, 24, 57, 24, 27, 54, 35, 37]);
    shape([51, 18, 60, 6, 80, 6, 71, 18]);
    shape([53, 37, 62, 24, 75, 24, 66, 37]);
  }

  @override
  bool shouldRepaint(BrandMark old) => false;
}

Future<ui.Image> _poses() async {
  final data = await rootBundle.load('assets/poses.png');
  final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
  final img = await codec.getNextFrame();
  codec.dispose();
  return img.image;
}

final _art = _poses();

class _PosePainter extends CustomPainter {
  final ui.Image image;
  final int index;
  _PosePainter(this.image, this.index);
  static const cuts = [
    Rect.fromLTWH(12, 191, 397, 154),
    Rect.fromLTWH(546, 6, 180, 396),
    Rect.fromLTWH(875, 110, 365, 249),
    Rect.fromLTWH(12, 550, 396, 174),
    Rect.fromLTWH(500, 452, 298, 340),
    Rect.fromLTWH(912, 422, 270, 389),
    Rect.fromLTWH(42, 857, 337, 373),
    Rect.fromLTWH(430, 990, 396, 185),
    Rect.fromLTWH(952, 841, 191, 411),
  ];
  @override
  void paint(Canvas canvas, Size size) {
    final cut = cuts[index];
    final s = image.width / 1254;
    final src = Rect.fromLTWH(
      cut.left * s,
      cut.top * s,
      cut.width * s,
      cut.height * s,
    );
    final dest = Alignment.center.inscribe(
      applyBoxFit(BoxFit.contain, src.size, size).destination,
      Offset.zero & size,
    );
    canvas.drawImageRect(
      image,
      src,
      dest,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..blendMode = BlendMode.multiply,
    );
  }

  @override
  bool shouldRepaint(_PosePainter old) =>
      old.index != index || old.image != image;
}

class Pose extends StatelessWidget {
  final int index;
  final double w, h;
  final Color fill;
  const Pose(this.index, {super.key, this.w = 74, this.h = 60, this.fill = bg});
  @override
  Widget build(BuildContext context) => Container(
    width: w,
    height: h,
    padding: EdgeInsets.symmetric(vertical: 4, horizontal: w * .05),
    decoration: panel(fill, 15),
    child: index == 9
        ? const Icon(Icons.fitness_center_rounded, color: blue)
        : FutureBuilder(
            future: _art,
            builder: (ctx, s) => s.hasData
                ? CustomPaint(painter: _PosePainter(s.data!, index))
                : const SizedBox.shrink(),
          ),
  );
}

String coverAsset(int i) => 'assets/${['power', 'core', 'burn'][i]}.png';

class Poster extends StatelessWidget {
  final int cover;
  final Widget child;
  const Poster(this.cover, {super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      coverAsset(cover),
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
      excludeFromSemantics: true,
      cacheWidth: 1152,
    );
    return ClipRRect(
      borderRadius: radius(25),
      child: ColoredBox(
        color: [blue, teal, const Color(0xff6127cd)][cover],
        child: Stack(fit: StackFit.expand, children: [image, child]),
      ),
    );
  }
}
