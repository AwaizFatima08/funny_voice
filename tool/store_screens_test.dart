// Renders the real app UI in its key states and frames each render as a captioned
// 1080x1920 Play screenshot. Copy to tool/store_screens_test.dart and fill in the TODOs.
//
//   flutter test tool/store_screens_test.dart
//
// Writes store-assets/raw/<name>.png (the bare render, 1080 px wide) and
// store-assets/screenshots/<name>.png (captioned, 1080x1920).
// ignore_for_file: avoid_print, directives_ordering, avoid_multiple_declarations_per_line, cascade_invocations, prefer_const_declarations
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:funnyvoice/ads/ad_service.dart';
import 'package:funnyvoice/app.dart';
import 'package:funnyvoice/audio/effects.dart';
import 'package:funnyvoice/core/clock.dart';
import 'package:funnyvoice/features/voice/voice_controller.dart';
import 'package:funnyvoice/features/voice/voice_io.dart';
import 'package:funnyvoice/ui/art.dart';

import '../test/voice_controller_test.dart' show FakeFiles, FakePlayer, FakeRecorder;

/// A typical phone: 411x890 logical pixels, rendered 1080 px wide.
const logical = Size(411, 890);
const ratio = 1080 / 411;

/// Brand colours for the caption page (GiggleColors).
const brand = Color(0xFF1A1036);
const brandLight = Color(0xFF7C4DFF);

final boundary = GlobalKey();

/// Real fonts: without this, flutter test draws every letter as a box (the Ahem test font).
Future<void> loadFonts() async {
  final sdk = Platform.environment['FLUTTER_ROOT'] ?? '/mnt/storage/projects/flutter';
  final dir = '$sdk/bin/cache/artifacts/material_fonts';
  ByteData read(String f) => ByteData.sublistView(File('$dir/$f').readAsBytesSync());
  final roboto = FontLoader('Roboto');
  for (final w in ['Regular', 'Medium', 'Bold', 'Black', 'Light']) {
    roboto.addFont(Future.value(read('Roboto-$w.ttf')));
  }
  await roboto.load();
  // Emoji in the status line ("🤖 Playing Robot"); phones have their own emoji font.
  final emoji = File('${Platform.environment['HOME']}/.local/share/fonts/NotoColorEmoji.ttf');
  if (emoji.existsSync()) {
    await (FontLoader(
      'NotoColorEmoji',
    )..addFont(Future.value(ByteData.sublistView(emoji.readAsBytesSync())))).load();
  }
  await (FontLoader(
    'MaterialIcons',
  )..addFont(Future.value(read('MaterialIcons-Regular.otf')))).load();
}

/// Pumps [app] at phone size inside the boundary that [shoot] captures.
Future<void> pumpApp(WidgetTester tester, Widget app) async {
  tester.view.physicalSize = logical * ratio;
  tester.view.devicePixelRatio = ratio;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RepaintBoundary(key: boundary, child: app));
  await tester.pumpAndSettle();
}

/// Saves the current screen as store-assets/raw/[name].png, then frames it with [caption].
Future<void> shoot(WidgetTester tester, String name, String caption, {bool settle = true}) async {
  if (settle) await tester.pumpAndSettle();
  final ro = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final shot = await ro.toImage(pixelRatio: ratio);
    await _savePng(shot, 'store-assets/raw/$name.png');
    await _savePng(await _frame(shot, caption), 'store-assets/screenshots/$name.png');
  });
}

Future<void> _savePng(ui.Image img, String path) async {
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
  print('wrote $path');
}

/// 1080x1920: caption at the top, the render in a rounded phone frame running off the bottom.
Future<ui.Image> _frame(ui.Image shot, String caption) async {
  const w = 1080.0, h = 1920.0;
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.drawRect(
    const Rect.fromLTWH(0, 0, w, h),
    Paint()..shader = ui.Gradient.linear(Offset.zero, const Offset(w, h), [brandLight, brand]),
  );
  final text = TextPainter(
    text: TextSpan(
      text: caption,
      style: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 72,
        fontWeight: FontWeight.bold,
        color: Colors.white,
        height: 1.15,
      ),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
    maxLines: 2,
  )..layout(maxWidth: w - 140);
  text.paint(c, Offset((w - text.width) / 2, 120));
  const top = 360.0;
  final fw = w * 0.78;
  final fh = fw * shot.height / shot.width;
  final frame = Rect.fromLTWH((w - fw) / 2, top, fw, fh);
  c.drawRRect(
    RRect.fromRectAndRadius(frame.inflate(18), const Radius.circular(64)),
    Paint()..color = const Color(0xFF111111),
  );
  c.save();
  c.clipRRect(RRect.fromRectAndRadius(frame, const Radius.circular(48)));
  c.drawImageRect(
    shot,
    Rect.fromLTWH(0, 0, shot.width.toDouble(), shot.height.toDouble()),
    frame,
    Paint()..filterQuality = FilterQuality.high,
  );
  c.restore();
  return rec.endRecording().toImage(w.toInt(), h.toInt());
}

class StageClock implements Clock {
  DateTime t = DateTime(2026);
  @override
  DateTime now() => t;
}

final stageClock = StageClock();

/// The real app with fake mic, player and files (no ads: the banner is a platform view).
Future<ProviderContainer> pumpGiggle(WidgetTester tester) async {
  final recorder = FakeRecorder()..seconds = 3;
  final c = ProviderContainer(
    overrides: [
      recorderProvider.overrideWithValue(recorder),
      playerProvider.overrideWithValue(FakePlayer()),
      filesProvider.overrideWithValue(FakeFiles(recorder)),
      adServiceProvider.overrideWithValue(const NoAdService()),
      rendererProvider.overrideWithValue((wav, e) async => wav),
      clockProvider.overrideWithValue(stageClock),
    ],
  );
  addTearDown(c.dispose);
  await pumpApp(tester, UncontrolledProviderScope(container: c, child: const GiggleVoiceApp()));
  // Decode the character art for real before the shot (tests do not decode images on their own).
  final ctx = tester.element(find.byType(Scaffold));
  await tester.runAsync(() async {
    for (final p in [heroArt, ...VoiceEffect.values.map((e) => e.image!)]) {
      await precacheImage(AssetImage(p), ctx);
    }
  });
  await tester.pump();
  return c;
}

void main() {
  setUpAll(loadFonts);

  testWidgets('01-home', (tester) async {
    await pumpGiggle(tester);
    await shoot(tester, '01-home', 'Talk & hear yourself funny');
  });

  testWidgets('02-recording', (tester) async {
    final c = await pumpGiggle(tester);
    await tester.runAsync(() => c.read(voiceProvider.notifier).startRecording());
    stageClock.t = stageClock.t.add(const Duration(seconds: 4));
    // The recording ticker was started in the real zone, so let real time pass for it to fire.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 450)));
    await tester.pump();
    // Let the button colour and status-text animations finish.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await shoot(tester, '02-recording', 'Just tap and talk', settle: false);
    await tester.runAsync(() => c.read(voiceProvider.notifier).stopRecording());
  });

  testWidgets('03-robot', (tester) async {
    final c = await pumpGiggle(tester);
    final v = c.read(voiceProvider.notifier);
    await tester.runAsync(() async {
      await v.startRecording();
      await v.stopRecording();
      await v.select(VoiceEffect.robot);
    });
    await tester.pump();
    await shoot(tester, '03-robot', '13 hilarious voices');
  });

  testWidgets('04-ghost', (tester) async {
    final c = await pumpGiggle(tester);
    final v = c.read(voiceProvider.notifier);
    await tester.runAsync(() async {
      await v.startRecording();
      await v.stopRecording();
      await v.select(VoiceEffect.ghost);
    });
    await tester.drag(find.byType(GridView), const Offset(0, -400));
    await tester.pump();
    await shoot(tester, '04-ghost', 'Robot, ghost, alien & more');
  });
}
