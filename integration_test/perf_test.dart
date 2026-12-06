// Times the App page's frames on a phone or emulator, in profile mode:
//
//   flutter drive --profile --driver=test_driver/perf_driver.dart \
//     --target=integration_test/perf_test.dart
//
// Each scenario is run without a picture of the wallpaper (the real wallpaper shows through
// the window) and with one (the glass bends a picture drawn behind it). The driver writes
// Flutter's timeline summary for each to build/<scenario>.timeline_summary.json, and
// `dart run tool/perf_report.dart` prints them side by side.
//
// Add --dart-define=PERF_GLASS=balanced (or best, fast) to time that glass quality instead of
// the one in Settings.
//
// The scenarios are timed with the category bar along the bottom, then with it at the right,
// and last a category of many folders, with their glass and without.
//
// The test runs on a copy of the drawer's saved state (in perf/, beside it): what it changes
// (the wallpaper picture, the bar, the folders it makes) is never saved over the real one.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drawer/appearance.dart';
import 'package:drawer/main.dart';
import 'package:drawer/native.dart';
import 'package:drawer/store.dart';
import 'package:drawer/ui/glass.dart';
import 'package:drawer/ui/sheets.dart';
import 'package:drawer/ui/side_bar.dart';
import 'package:drawer/ui/tiles.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // Frames come when the engine asks for them, as in the app, rather than when the test pumps.
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('App page frame times', (tester) async {
    final store = await startUp(state: await _copyOfState());
    // A first start would ask for a picture of the wallpaper, and to be the Home app, over
    // the page that is timed.
    store.wallpaperAsked();
    store.homeAsked();
    final saved = store.appearance;
    final level = GlassLevel.values.asNameMap()[const String.fromEnvironment('PERF_GLASS')];
    final timed = level == null ? saved : saved.copyWith(level: level);
    await tester.pumpWidget(drawerRoot(store));
    await _settle(tester);

    store.setAppearance(timed.withoutWallpaper());
    await _settle(tester);
    await _scenarios(binding, tester, store, 'no_picture');

    store.setAppearance(timed.withWallpaper(await _testWallpaper(), null, null));
    await _settle(tester);
    await _scenarios(binding, tester, store, 'picture');
  });
}

/// A copy of the drawer's saved state, with the app list and icon colours beside it, to run
/// the test on.
Future<File> _copyOfState() async {
  final data = await Native.dataDir();
  final copy = Directory('$data/perf')..createSync(recursive: true);
  for (final name in ['drawer.json', 'apps.json', 'colors.json']) {
    final from = File('$data/$name'), to = File('${copy.path}/$name');
    if (from.existsSync()) {
      from.copySync(to.path);
    } else if (to.existsSync()) {
      to.deleteSync();
    }
  }
  return File('${copy.path}/drawer.json');
}

Future<void> _scenarios(
  IntegrationTestWidgetsFlutterBinding binding,
  WidgetTester tester,
  DrawerStore store,
  String look,
) async {
  final size = tester.view.physicalSize / tester.view.devicePixelRatio;
  final middle = Offset(size.width / 2, size.height / 2);
  // --dart-define=PERF_ONLY=sheet (say) times that one alone.
  const only = String.fromEnvironment('PERF_ONLY');
  Future<void> timed(String name, Future<void> Function() action) async {
    if (only.isNotEmpty && only != name) return;
    // In the log, to tell where a run stopped.
    debugPrint('perf: ${look}_$name');
    await binding.traceAction(action, reportKey: '${look}_$name');
  }

  // The bar's slots, one over each category, in the bar's order.
  final slots = find.byType(CategorySlot).hitTestable();

  // The lens dragged along the whole bar and back, opening each category it comes over.
  Future<void> alongTheBar() async {
    final first = tester.getCenter(slots.first), last = tester.getCenter(slots.last);
    for (final (from, to) in [(first, last), (last, first)]) {
      await tester.timedDragFrom(from, to - from, const Duration(milliseconds: 1200));
      await _settle(tester);
    }
  }

  store.setBarPosition(BarPosition.bottom);
  await _settle(tester);

  // Swiping between categories: the pages slide, and the glass over them is drawn every frame.
  await timed('swipe', () async {
    for (var i = 0; i < 6; i++) {
      await tester.flingFrom(middle, Offset(i.isEven ? -300 : 300, 0), 1500);
      await _settle(tester);
    }
  });

  // The quick menu: glass that grows out of the title, then closes.
  await timed('menu', () async {
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byType(QuickMenu).hitTestable().first);
      await _settle(tester);
      await tester.tapAt(Offset(size.width / 2, 60));
      await _settle(tester);
    }
  });

  // The ⋯ menu: a glass sheet that comes up from the bottom, then is tapped away.
  await timed('sheet', () async {
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byIcon(CupertinoIcons.ellipsis).hitTestable().first);
      await _settle(tester);
      await tester.tapAt(Offset(size.width / 2, 60));
      await _settle(tester);
    }
  });

  // Pulling the drawer down, not far enough to close it: it follows the finger, then springs
  // back.
  await timed('pull', () async {
    for (var i = 0; i < 3; i++) {
      // Slowly, and held still before letting go: on a phone a quick release reads as a
      // flick down, which closes the drawer and leaves the rest of the test without frames.
      final finger = await tester.startGesture(Offset(size.width / 2, 120));
      for (var step = 0; step < 30; step++) {
        await finger.moveBy(const Offset(0, 2));
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.pump(const Duration(milliseconds: 300));
      await finger.up();
      await _settle(tester);
    }
  });

  // An icon's long press popup.
  await timed('popup', () async {
    for (var i = 0; i < 3; i++) {
      await tester.longPress(find.byType(AppIcon).hitTestable().first);
      await _settle(tester);
      await tester.tapAt(Offset(size.width / 2, 60));
      await _settle(tester);
    }
  });

  // The bottom bar's lens, dragged along it.
  await timed('bottom_lens', alongTheBar);

  // Sliding along the index strip at the right of the icons, then back to the category. On
  // its capsule of letters: above and below it a drag down is a pull on the drawer.
  final strip = find.descendant(
    of: find.byWidgetPredicate((w) => w.runtimeType.toString() == '_IndexStrip'),
    matching: find.byType(Glass),
  );
  if (store.searchByIndex && strip.evaluate().isNotEmpty) {
    await timed('strip', () async {
      for (var i = 0; i < 2; i++) {
        final r = tester.getRect(strip.first);
        await tester.timedDragFrom(
          Offset(r.center.dx, r.top + 24),
          Offset(0, r.height - 48),
          const Duration(milliseconds: 1200),
        );
        await _settle(tester);
        final leave = find.byIcon(CupertinoIcons.xmark).hitTestable();
        if (leave.evaluate().isNotEmpty) await tester.tap(leave.first);
        await _settle(tester);
      }
    });
  }

  // With the bar at the right, floating over the pages.
  store.setBarPosition(BarPosition.right);
  await _settle(tester);

  // Swiping between categories: the pages pass under the bar.
  await timed('side_swipe', () async {
    for (var i = 0; i < 6; i++) {
      await tester.flingFrom(
        Offset(size.width * 0.4, size.height / 2),
        Offset(i.isEven ? -300 : 300, 0),
        1500,
      );
      await _settle(tester);
    }
  });

  // The side bar's lens, dragged along it: the bar swells and leans, the lens stretches.
  await timed('side_lens', alongTheBar);

  // A category of many folders, each on glass of its own, and then on plain squares: scrolled
  // up and down, and swiped away from and back to.
  //
  // Without Gesture support: a fling down at the top of the list would close the drawer, and
  // the rest of the test would be of a drawer that is not on screen.
  //
  // The drawer as it is before that is put back afterwards, whole: removing the category
  // alone would leave its folders in another one, for all that is timed after it.
  store.setBarPosition(BarPosition.bottom);
  final before = store.exportBackup();
  store.setGestures(false);
  final folders = store.addCategory(label: 'Folders');
  final apps = store.visibleApps;
  const count = 40;
  final each = (apps.length ~/ count).clamp(1, 4);
  for (var i = 0; i < count && (i + 1) * each <= apps.length; i++) {
    store.createFolder(
      folders.id,
      name: 'Folder ${i + 1}',
      apps: [for (final a in apps.skip(i * each).take(each)) a.component],
    );
  }
  await _settle(tester);
  await tester.tap(slots.last);
  await _settle(tester);
  for (final glass in [true, false]) {
    store.setAppearance(store.appearance.copyWith(glassFolders: glass));
    await _settle(tester);
    final kind = glass ? 'glass' : 'plain';
    await timed('folders_scroll_$kind', () async {
      for (var i = 0; i < 6; i++) {
        await tester.flingFrom(middle, Offset(0, i.isEven ? -300 : 300), 1500);
        await _settle(tester);
      }
    });
    await timed('folders_swipe_$kind', () async {
      for (var i = 0; i < 6; i++) {
        await tester.flingFrom(middle, Offset(i.isEven ? 300 : -300, 0), 1500);
        await _settle(tester);
      }
    });
    // A folder moved from the start to the end, and back: every other folder slides to its
    // new place.
    await timed('folders_slide_$kind', () async {
      for (var i = 0; i < 6; i++) {
        final keys = [for (final it in store.items(folders.id)) it.key];
        i.isEven
            ? store.placeAt(folders.id, keys.first, keys.length - 1)
            : store.placeAt(folders.id, keys.last, 0);
        await _settle(tester);
      }
    });
  }
  store.importBackup(before);
  await _settle(tester);
}

/// Waits for animations to end. Some glass keeps a ticker, so pumpAndSettle may not return.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (!tester.binding.hasScheduledFrame) break;
  }
  await tester.pump(const Duration(milliseconds: 200));
}

/// A colourful picture as big as the screen, standing in for a captured wallpaper.
Future<String> _testWallpaper() async {
  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  final w = view.physicalSize.width, h = view.physicalSize.height;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, w, h),
    Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(w, h),
        const [Color(0xFF1E3C72), Color(0xFF8E2DE2), Color(0xFFFF6A00)],
        const [0, 0.5, 1],
      ),
  );
  for (var i = 0; i < 12; i++) {
    canvas.drawCircle(
      Offset(w * ((i * 37) % 100) / 100, h * ((i * 53) % 100) / 100),
      w * 0.12,
      Paint()..color = Color.fromARGB(150, (i * 70) % 256, (i * 130) % 256, (i * 200) % 256),
    );
  }
  final image = await recorder.endRecording().toImage(w.round(), h.round());
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File('${await Native.dataDir()}/perf_wallpaper.png');
  await file.writeAsBytes(png!.buffer.asUint8List());
  return file.path;
}
