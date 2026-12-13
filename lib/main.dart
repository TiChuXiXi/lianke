import 'dart:async';
import 'dart:ui' as ui;
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'model.dart';

part 'widgets.dart';
part 'home.dart';
part 'editor.dart';
part 'player.dart';
part 'journal.dart';

const bridge = MethodChannel('lianke/device');
final messenger = GlobalKey<ScaffoldMessengerState>();
Journal book = Journal();
Session? draft;
String? failure;
void toast(String text) {
  final state = messenger.currentState;
  state?.clearSnackBars();
  state?.showSnackBar(
    SnackBar(
      content: Text(text),
      duration: const Duration(milliseconds: 2200),
      behavior: SnackBarBehavior.floating,
      backgroundColor: ink,
    ),
  );
}

Future<void> device(String method, [Object? data]) async {
  try {
    await bridge.invokeMethod(method, data);
  } on PlatformException catch (_) {}
}

Future<bool> persist([bool progress = false]) async {
  try {
    await bridge.invokeMethod('write', {
      'key': progress ? 'draft' : 'journal',
      'data': progress
          ? (draft == null ? null : jsonEncode(draft!.json))
          : jsonEncode(book.json),
    });
    return true;
  } catch (_) {
    toast('保存失败，请检查手机的可用空间');
    return false;
  }
}

Future<void> loadData() async {
  final j = await bridge.invokeMethod<String>('read', {'key': 'journal'});
  if (j != null) book = Journal.read(jsonDecode(j));
  final d = await bridge.invokeMethod<String>('read', {'key': 'draft'});
  if (d != null) {
    draft = Session.read(jsonDecode(d));
    if (book.logs.any((r) => r.id == draft!.start.toIso8601String())) {
      draft = null;
    }
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  try {
    await loadData();
  } catch (_) {
    failure = '读取本地数据失败。请退出重试，或从备份恢复。';
  }
  runApp(const LianKe());
}

class LianKe extends StatelessWidget {
  const LianKe({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '练刻',
    debugShowCheckedModeBanner: false,
    scaffoldMessengerKey: messenger,
    locale: const Locale('zh', 'CN'),
    supportedLocales: const [Locale('zh', 'CN')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: blue,
        primary: blue,
        surface: white,
        onSurface: ink,
      ),
      scaffoldBackgroundColor: bg,
      dividerColor: line,
      splashFactory: InkRipple.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: ink,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: bg,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 14,
          horizontal: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        counterStyle: const TextStyle(color: muted),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: blue,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
    ),
    builder: (context, child) =>
        MediaQuery.withClampedTextScaling(maxScaleFactor: 1.25, child: child!),
    home: const Dashboard(),
  );
}
