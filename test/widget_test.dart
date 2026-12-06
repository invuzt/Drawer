import 'dart:async';
import 'dart:io';

import 'package:drawer/appearance.dart';
import 'package:drawer/l10n/labels.dart';
import 'package:drawer/main.dart';
import 'package:drawer/native.dart';
import 'package:drawer/store.dart';
import 'package:drawer/ui/drawer_page.dart';
import 'package:drawer/ui/folder_view.dart';
import 'package:drawer/ui/glass.dart';
import 'package:drawer/ui/moving.dart';
import 'package:drawer/ui/popup.dart';
import 'package:drawer/ui/settings_page.dart';
import 'package:drawer/ui/sheets.dart';
import 'package:drawer/ui/side_bar.dart';
import 'package:drawer/ui/tiles.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

Map<String, Object> app(String package, String label) => {
  'component': '$package/.Main',
  'package': package,
  'label': label,
  'category': -1,
};

/// The app as main() runs it.
/// The app. Its page is drawn as one picture under what comes over it only when asked
/// ([pictures]): taking the picture is slow where there is no GPU, and it is the same page.
Widget drawer(DrawerStore store, {bool pictures = false}) => drawerRoot(store, pictureUnderCovers: pictures);

/// Scrolls the Settings page on top until [f] is on screen.
Future<void> reveal(WidgetTester tester, Finder f) async {
  final page = find.descendant(of: find.byType(SettingsScaffold), matching: find.byType(Scrollable)).first;
  await tester.scrollUntilVisible(f, 200, scrollable: page);
  await tester.pumpAndSettle();
}

/// The app's slot over each category in the bar, in the bar's order: where an icon is dropped
/// on a category, and, as it lets touches through, where to tap the bar's tab under it.
final slots = find.byType(CategorySlot);

/// What Android tells when Flutter's first frame on a new surface is on screen: at the start,
/// and when the drawer is back from the background (see Native.onShown).
Future<void> shown(WidgetTester tester) => tester.binding.defaultBinaryMessenger.handlePlatformMessage(
  'drawer/apps',
  const StandardMethodCodec().encodeMethodCall(const MethodCall('shown')),
  (_) {},
);

/// What Android tells as the user leaves the drawer for elsewhere: Home, Recents, another
/// app (see Native.onLeft).
Future<void> left(WidgetTester tester) => tester.binding.defaultBinaryMessenger.handlePlatformMessage(
  'drawer/apps',
  const StandardMethodCodec().encodeMethodCall(const MethodCall('left')),
  (_) {},
);

/// What Android tells when Home is pressed while Drawer is the Home app (see Native.onHome).
Future<void> homePressed(WidgetTester tester) => tester.binding.defaultBinaryMessenger.handlePlatformMessage(
  'drawer/apps',
  const StandardMethodCodec().encodeMethodCall(const MethodCall('homePressed')),
  (_) {},
);

/// Android takes the drawer to the background, and brings it back.
Future<void> awayAndBack(WidgetTester tester) async {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pump();
}

/// How much of the App page shows (it fades in as the drawer opens), and whether anything of
/// the app is drawn at all (nothing once the drawer has left by itself).
double pageOpacity(WidgetTester tester) => tester
    .widget<Opacity>(find.descendant(of: find.byType(DrawerPage), matching: find.byType(Opacity)).first)
    .opacity;
bool drawn(WidgetTester tester) =>
    tester
        .widget<Opacity>(find.ancestor(of: find.byType(Navigator), matching: find.byType(Opacity)).first)
        .opacity ==
    1;

/// Taps the glass back button of the page on top.
Future<void> back(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Back').last);
  await tester.pumpAndSettle();
}

void main() {
  final launched = <String>[];
  // How many times the app list has been asked of Android.
  var appLists = 0;
  final iconSizes = <double>{};
  final iconsAsked = <String>{};
  // Every icon asked of Android, with the pack it was asked from (null: the app's own).
  final iconsAskedWithPack = <(String, String?)>[];
  final iconColors = <String, int>{};
  final windowLooks = <Map<String, Object?>>[];
  final iconPacksAsked = <String?>[];
  final blurAmounts = <int>[];
  // Android's id of the wallpaper now, and what capturing it answers (or throws).
  int? wallpaperNow;
  Object? capture;
  var captures = 0;
  String? crash;
  // The colours Android has for Material You (see Native.systemColors).
  var systemColors = <String, int>{};
  // Where Android was told that swipes in from the screen's edge are the app's (pixels).
  final excluded = <List<int>>[];
  // Whether Android was told to keep the drawer off its Recents screen.
  final hiddenFromRecents = <bool>[];
  // The files saved with Android's file picker (name and text), and the text of the one that
  // is picked there; null for none.
  final savedFiles = <(String, String)>[];
  String? pickedText;
  // While set, the file picker is still open: what is picked comes when it completes.
  Completer<String?>? picking;
  // The web pages opened in the browser, and whether there is one to open them.
  final opened = <String>[];
  var browser = true;
  // Whether Android has Drawer as its Home app, and how often it was asked to make it so.
  var isHome = false;
  var homeRequests = 0;

  setUp(() {
    // What the tiles follow while an icon is moved, as no drag left it.
    IconMotion.closeRoom();
    IconMotion.dragging.value = null;
    IconMotion.landing.value = null;
    systemColors = {};
    excluded.clear();
    hiddenFromRecents.clear();
    opened.clear();
    browser = true;
    isHome = false;
    homeRequests = 0;
    Native.home.value = false;
    savedFiles.clear();
    pickedText = null;
    picking = null;
    forgetOnceDialogs();
    launched.clear();
    iconsAsked.clear();
    iconsAskedWithPack.clear();
    windowLooks.clear();
    iconPacksAsked.clear();
    IconCache.instance.setPack(null);
    blurAmounts.clear();
    wallpaperNow = null;
    capture = null;
    captures = 0;
    crash = null;
    iconColors.clear();
    IconCache.instance.clear();
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('drawer/apps'), (call) async {
      switch (call.method) {
        case 'getApps':
          appLists++;
          return [
            app('com.android.chrome', 'Chrome'),
            app('org.mozilla.firefox', 'Firefox'),
            app('com.whatsapp', 'WhatsApp'),
            app('com.termux', 'Termux'),
          ];
        case 'launch':
          launched.add((call.arguments as Map)['component'] as String);
          return true;
        case 'pickWallpaperPicture':
          return {'wallpaper': '/data/drawer/wallpaper_1.jpg', 'blurred': '/data/drawer/blur_1.png'};
        case 'lastCrash':
          final report = crash;
          crash = null;
          return report;
        case 'wallpaperId':
          return wallpaperNow;
        case 'systemColors':
          return systemColors;
        case 'captureWallpaper':
          captures++;
          final answer = capture;
          if (answer is PlatformException) throw answer;
          return answer;
        case 'blurPicture':
          blurAmounts.add((call.arguments as Map)['amount'] as int);
          return '/data/drawer/blur_2.png';
        case 'setWindowLook':
          windowLooks.add(Map<String, Object?>.from(call.arguments as Map));
          return null;
        case 'saveTextFile':
          final args = call.arguments as Map;
          savedFiles.add((args['name'] as String, args['text'] as String));
          return true;
        case 'pickTextFile':
          return picking?.future ?? pickedText;
        case 'openUrl':
          opened.add((call.arguments as Map)['url'] as String);
          return browser;
        case 'hideFromRecents':
          hiddenFromRecents.add((call.arguments as Map)['hide'] as bool);
          return null;
        case 'isDefaultLauncher':
          return isHome;
        case 'requestDefaultLauncher':
          // Android's own question is not drawn here: it is taken as answered yes.
          homeRequests++;
          isHome = true;
          return true;
        case 'excludeBackGesture':
          excluded.add(((call.arguments as Map)['rects'] as List).cast<int>());
          return null;
        case 'appVersion':
          return {'name': '2.24.1', 'code': 241};
        case 'iconPacks':
          return [
            {'package': 'ginlemon.iconpackstudio', 'label': 'Icon Pack Studio', 'generator': true},
          ];
        case 'getIcon':
          final args = call.arguments as Map;
          iconSizes.add(args['dp'] as double);
          iconPacksAsked.add(args['pack'] as String?);
          iconsAsked.add(args['component'] as String);
          iconsAskedWithPack.add((args['component'] as String, args['pack'] as String?));
          final color = iconColors[args['component']];
          if (color == null) return null;
          // What Android sends: the icon's main colour, then the PNG (not decoded here).
          return (ByteData(4)..setUint32(0, color)).buffer.asUint8List() + [0x89, 0x50, 0x4e, 0x47];
      }
      return null;
    });
    messenger.setMockMethodCallHandler(const MethodChannel('drawer/changes'), (_) async => null);
  });

  testWidgets('shows a category, switches with the bar, launches, searches', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();

    // Icons are asked for in dp; Android picks the pixels (Flutter reads 1.0 at start).
    expect(iconSizes, {52.0});

    // First category. Sorting the apps into categories at the first start says nothing.
    expect(find.text('Communication'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.byType(GlassToast), findsNothing);

    // Category bar: the package's tab bar.
    expect(find.byType(GlassTabBar), findsOneWidget);
    await tester.tap(slots.at(1));
    await tester.pumpAndSettle();
    expect(tester.widget<GlassTabBar>(find.byType(GlassTabBar)).selectedIndex, 1);
    expect(find.text('Internet'), findsOneWidget);
    expect(find.text('Chrome'), findsOneWidget);

    await tester.tap(find.text('Firefox'));
    await tester.pump();
    expect(launched, ['org.mozilla.firefox/.Main']);

    // Swipe to the next category.
    await tester.fling(find.text('Chrome'), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Utilities'), findsOneWidget);
    expect(store.lastCategory, 'utility');
    // The bar follows the pages: its pill goes to the category swiped to.
    expect(tester.widget<GlassTabBar>(find.byType(GlassTabBar)).selectedIndex, 2);

    // Search: the field is at the bottom of the screen, within reach, and what it finds is
    // right above it.
    await tester.tap(find.byIcon(CupertinoIcons.search));
    await tester.pumpAndSettle();
    final screen = tester.getSize(find.byType(Scaffold).first);
    final field = find.byType(SearchField);
    expect(tester.getRect(field).bottom, greaterThan(screen.height - 20));
    expect(find.byType(GlassTabBar), findsNothing);
    await tester.enterText(find.byType(EditableText), 'chr');
    await tester.pumpAndSettle();
    expect(find.text('Chrome'), findsOneWidget);
    expect(find.text('Termux'), findsNothing);
    double gap() => tester.getRect(field).top - tester.getRect(find.text('Chrome')).bottom;
    expect(gap(), inInclusiveRange(0, 40));
    // The keyboard pushes both up: the field stays right above it.
    tester.view.viewInsets = FakeViewPadding(bottom: 300 * tester.view.devicePixelRatio);
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();
    expect(tester.getRect(field).bottom, inInclusiveRange(screen.height - 320, screen.height - 300));
    expect(gap(), inInclusiveRange(0, 40));
    // Nothing found says so, above the field too.
    await tester.enterText(find.byType(EditableText), 'zzz');
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('No apps found')).bottom, lessThan(tester.getRect(field).top));
    expect(tester.getRect(find.text('No apps found')).bottom, greaterThan(tester.getRect(field).top - 60));
    // Cancel leaves the search: the category is back.
    tester.view.resetViewInsets();
    await tester.tap(find.bySemanticsLabel('Cancel'));
    await tester.pumpAndSettle();
    expect(field, findsNothing);
    expect(find.text('Utilities'), findsOneWidget);
    expect(find.byType(GlassTabBar), findsOneWidget);
  });

  testWidgets('search by index files names in other scripts where Android says, after A to Z', (
    tester,
  ) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    store.setApps([
      const AppInfo(component: 'com.android.chrome/.Main', package: 'com.android.chrome', label: 'Chrome'),
      const AppInfo(component: 'tw.phone/.Main', package: 'tw.phone', label: '電話', index: 'ㄉ'),
      const AppInfo(component: 'jp.camera/.Main', package: 'jp.camera', label: 'カメラ', index: 'か'),
    ]);
    await tester.pumpAndSettle();
    final strip = find.byKey(const ValueKey('index strip'));
    final letters = [
      for (final t in tester.widgetList<Text>(find.descendant(of: strip, matching: find.byType(Text))))
        t.data,
    ];
    expect(letters, ['C', 'か', 'ㄉ']);

    await tester.tap(find.descendant(of: strip, matching: find.text('ㄉ')));
    await tester.pumpAndSettle();
    expect(find.text('電話'), findsOneWidget);
    expect(find.text('カメラ'), findsNothing);
    expect(find.text('Chrome'), findsNothing);
  });

  testWidgets('search by index shows the apps under a letter, from every category', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();

    // On Communication; Chrome is in Internet.
    expect(find.text('Chrome'), findsNothing);
    await tester.tap(find.text('C'));
    await tester.pumpAndSettle();
    expect(find.text('Chrome'), findsOneWidget);
    expect(find.text('WhatsApp'), findsNothing);
    expect(find.text('C'), findsNWidgets(2)); // the strip, and the title
    // Its title bar sits right above its apps, as on a category page.
    final title = tester.getRect(find.text('C').first); // the title (the strip's comes after)
    final app = tester.getRect(find.text('Chrome'));
    expect(title.top, greaterThan(300));
    expect(app.top - title.bottom, lessThan(90));

    await tester.tap(find.byIcon(CupertinoIcons.xmark));
    await tester.pumpAndSettle();
    expect(find.text('Communication'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);

    // Leaving a letter's apps goes back to the category that was open, not to the one the
    // drawer started on.
    await tester.tap(slots.at(1));
    await tester.pumpAndSettle();
    expect(find.text('Chrome'), findsOneWidget);
    await tester.tap(find.text('T'));
    await tester.pumpAndSettle();
    expect(find.text('Termux'), findsOneWidget);
    await tester.tap(find.byIcon(CupertinoIcons.xmark));
    await tester.pumpAndSettle();
    expect(find.text('Internet'), findsOneWidget);
    expect(find.text('Chrome'), findsOneWidget);
    expect(find.text('WhatsApp'), findsNothing);
    await tester.tap(slots.at(0));
    await tester.pumpAndSettle();
    expect(find.text('WhatsApp'), findsOneWidget);

    // A swipe sideways over a letter's apps leaves them too, either way.
    for (final way in [const Offset(-200, 0), const Offset(200, 0)]) {
      await tester.tap(find.text('C'));
      await tester.pumpAndSettle();
      expect(find.text('Chrome'), findsOneWidget);
      await tester.fling(find.text('Chrome'), way, 1000);
      await tester.pumpAndSettle();
      expect(find.text('WhatsApp'), findsOneWidget);
      expect(find.text('Chrome'), findsNothing);
    }

    store.setSearchByIndex(false);
    await tester.pumpAndSettle();
    expect(find.text('C'), findsNothing);
  });

  testWidgets("with a screen reader, the index strip stays on screen at a side: in the bar's lane", (
    tester,
  ) async {
    // A pull that is held and slid along cannot be done with a screen reader, so the strip is
    // not pulled out of the bar then: it is there to be touched.
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      accessibleNavigation: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    // The strip's capsule of glass (the strip as it is seen), the bar with the room it keeps
    // around itself, the icons' pages, and the open one's icons with their title.
    final strip = find.descendant(
      of: find.byWidgetPredicate((w) => w.runtimeType.toString() == '_IndexStrip'),
      matching: find.byType(Glass),
    );
    final bar = find.byType(SideBar);
    final page = find.byType(PageView);
    final open = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_CategoryGrid');
    final screen = tester.getSize(find.byType(Scaffold).first);

    // With the bar along the bottom: at the right of the icons, over their pages, in the
    // middle of the height above the bar (which lies over the pages too).
    final bottomBar = tester.getRect(find.byKey(const ValueKey('bottom bar')));
    expect(tester.getRect(strip).left, greaterThanOrEqualTo(tester.getRect(open).right));
    expect(tester.getRect(strip).center.dy, closeTo((tester.getRect(page).top + bottomBar.top) / 2, 1));
    expect(tester.getRect(page).right, screen.width);

    for (final position in [BarPosition.right, BarPosition.left]) {
      store.setBarPosition(position);
      await tester.pumpAndSettle();
      final left = position == BarPosition.left;
      // One lane at that edge: the bar at the bottom, the strip right above it, in line.
      expect(tester.getRect(bar).bottom, closeTo(screen.height, 0.01));
      expect(tester.getRect(strip).bottom, closeTo(tester.getRect(bar).top, 0.01));
      expect(tester.getRect(strip).center.dx, closeTo(tester.getRect(bar).center.dx, 0.01));
      // The icons have all the width beside it, and their pages the lane's too, under it.
      final icons = tester.getRect(open);
      expect(left ? icons.right : icons.left, left ? screen.width : 0);
      expect(left ? icons.left : icons.right, left ? tester.getRect(bar).right : tester.getRect(bar).left);
      expect(tester.getRect(page).width, screen.width);
    }

    // A letter still opens its apps, and the bubble with it is beside the strip, over the page.
    final gesture = await tester.startGesture(tester.getCenter(find.text('C')));
    await tester.pumpAndSettle();
    expect(find.text('Chrome'), findsOneWidget);
    final bubble = tester.getRect(find.text('C').last);
    expect(bubble.left, greaterThan(tester.getRect(strip).right));
    await gesture.up();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.xmark));
    await tester.pumpAndSettle();
    store.setBarPosition(BarPosition.right);
    await tester.pumpAndSettle();
    final held = await tester.startGesture(tester.getCenter(find.text('C')));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('C').last).right, lessThan(tester.getRect(strip).left));
    await held.up();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.xmark));
    await tester.pumpAndSettle();

    // With so many categories that the letters would not fit above the bar: the strip is on
    // the other side of the icons, in the middle, and the bar has the whole height.
    for (var i = 0; i < 12; i++) {
      store.addCategory(label: 'Extra $i');
    }
    await tester.pumpAndSettle();
    expect(tester.getRect(bar).height, closeTo(screen.height, 0.01));
    expect(tester.getRect(strip).right, lessThanOrEqualTo(tester.getRect(page).left));
    expect(tester.getRect(open).right, tester.getRect(bar).left);
    expect(tester.getRect(page).right, screen.width);
    expect(tester.getRect(strip).center.dy, closeTo(screen.height / 2, 1));
    store.setBarPosition(BarPosition.left);
    await tester.pumpAndSettle();
    expect(tester.getRect(strip).left, greaterThanOrEqualTo(tester.getRect(page).right));
    expect(tester.getRect(open).left, tester.getRect(bar).right);
    expect(tester.getRect(page).left, 0);

    // Without the index there is the bar alone.
    store.setSearchByIndex(false);
    await tester.pumpAndSettle();
    expect(strip, findsNothing);
    expect(tester.getRect(open).right, screen.width);
  });

  testWidgets('the bar along the bottom floats over the icons: a long list scrolls on under it', (
    tester,
  ) async {
    // A phone held upright.
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    void chats(int count) => store.setApps([
      for (var i = 0; i < count; i++)
        AppInfo(component: 'com.whatsapp$i/.Main', package: 'com.whatsapp$i', label: 'Chat $i'),
    ]);
    final bar = find.byKey(const ValueKey('bottom bar'));
    final pages = find.byType(PageView);
    final shown = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_CategoryGrid');
    ScrollPosition list() => tester
        .state<ScrollableState>(find.descendant(of: shown, matching: find.byType(Scrollable)).first)
        .position;
    Rect at(String label) => tester.getRect(find.text(label));
    bool underBar(String label) =>
        find.text(label).evaluate().isNotEmpty && at(label).overlaps(tester.getRect(bar));

    // The pages run to the bottom of the page, under the bar, which is as tall as it takes.
    expect(tester.getSize(bar).height, 82);
    expect(tester.getRect(pages).bottom, tester.getRect(bar).bottom);

    for (final down in [true, false]) {
      store.setMoveIconsDown(down);
      // Many apps: the list goes on under the bar, and at its end its last row is above it.
      chats(60);
      await tester.pumpAndSettle();
      list().jumpTo(list().maxScrollExtent / 2);
      await tester.pumpAndSettle();
      final rows = [for (var i = 0; i < 60; i++) 'Chat $i'];
      expect(rows.any(underBar), isTrue, reason: 'Move icons down: $down');
      list().jumpTo(list().maxScrollExtent);
      await tester.pumpAndSettle();
      // The lowest name drawn, of the last row (in the order the drawer sorts names in).
      final last = [
        for (final r in rows)
          if (find.text(r).evaluate().isNotEmpty) at(r).bottom,
      ].reduce((a, b) => a > b ? a : b);
      expect(last, lessThan(tester.getRect(bar).top));
      expect(last, greaterThan(tester.getRect(bar).top - 40));
      list().jumpTo(0);
      await tester.pumpAndSettle();
    }

    // A few: right above the bar, as before.
    store.setMoveIconsDown(true);
    chats(6);
    await tester.pumpAndSettle();
    expect(at('Chat 5').bottom, lessThan(tester.getRect(bar).top));
    expect(at('Chat 5').bottom, greaterThan(tester.getRect(bar).top - 40));
    // The bar still takes its touches.
    await tester.tap(slots.at(1));
    await tester.pumpAndSettle();
    expect(store.lastCategory, store.categories[1].id);
  });

  testWidgets('the index strip, and a bar at a side, float over the pages: swiped, their icons pass under', (
    tester,
  ) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    final bar = find.byType(SideBar);
    final pages = find.byType(PageView);
    final shown = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_CategoryGrid');
    final screen = tester.getSize(find.byType(Scaffold).first);

    // With the bar along the bottom it is the index strip, at the right, that floats over
    // the pages. At rest the open page keeps the strip's width free.
    final strip = find.descendant(
      of: find.byWidgetPredicate((w) => w.runtimeType.toString() == '_IndexStrip'),
      matching: find.byType(Glass),
    );
    final glass = tester.getRect(strip);
    expect(glass.right, screen.width);
    expect(tester.getRect(pages).left, 0);
    expect(tester.getRect(pages).right, screen.width);
    expect(tester.getRect(shown).right, glass.left);
    // Swiped to the next page, that one comes in from the edge of the screen, under the
    // strip, which is still the strip's to touch.
    final swipe = await tester.startGesture(tester.getCenter(shown));
    for (var i = 0; i < 10; i++) {
      await swipe.moveBy(const Offset(-20, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(shown, findsNWidgets(2));
    final under = [for (final e in shown.evaluate()) tester.getRect(find.byWidget(e.widget))]
        .where((r) => r.overlaps(glass));
    expect(under, hasLength(1));
    expect(under.single.left, lessThan(glass.left));
    expect(under.single.right, greaterThan(glass.right));
    await swipe.up();
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.text('C')));
    await tester.pumpAndSettle();
    expect(find.byIcon(CupertinoIcons.xmark), findsOneWidget); // the apps under C
    // They keep the strip's width free too.
    expect(tester.getRect(find.text('Chrome')).right, lessThan(glass.left));
    await tester.tap(find.byIcon(CupertinoIcons.xmark));
    await tester.pumpAndSettle();
    store.setSearchByIndex(false);
    await tester.pumpAndSettle();
    expect(tester.getRect(shown).right, screen.width);
    store.setSearchByIndex(true);

    for (final position in [BarPosition.right, BarPosition.left]) {
      store.setBarPosition(position);
      await tester.pumpAndSettle();
      final left = position == BarPosition.left;
      final lane = tester.getRect(bar);
      // The pages are as wide as the screen, under the bar's lane. At rest the open page
      // keeps the lane free: its icons are beside the bar, never under it.
      expect(tester.getRect(pages).left, 0);
      expect(tester.getRect(pages).right, screen.width);
      expect(shown, findsOneWidget);
      final rest = tester.getRect(shown);
      expect(rest.width, screen.width - lane.width);
      expect(left ? rest.left : rest.right, left ? lane.right : lane.left);

      // Swiped to the next page, a page crosses the lane, all the way to the edge of the
      // screen (the next one coming in at the right, the open one leaving at the left): it
      // is not cut off beside the bar.
      final finger = await tester.startGesture(tester.getCenter(shown));
      for (var i = 0; i < 10; i++) {
        await finger.moveBy(const Offset(-20, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(shown, findsNWidgets(2));
      final crossing = [for (final e in shown.evaluate()) tester.getRect(find.byWidget(e.widget))]
          .where((r) => r.overlaps(lane));
      expect(crossing, hasLength(1));
      expect(crossing.single.left, lessThan(lane.left));
      expect(crossing.single.right, greaterThan(lane.right));
      // The bar is over it: a touch there is the bar's.
      final hit = tester.hitTestOnBinding(tester.getCenter(slots.at(2)));
      expect(hit.path.map((e) => e.target), contains(tester.renderObject(slots.at(2))));
      await finger.up();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('the lens of a side bar is pulled out as the index strip, and back', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    final strip = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_IndexStrip');
    final side = find.byType(SideBar);
    final page = find.byType(PageView);
    final open = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_CategoryGrid');
    final screen = tester.getSize(find.byType(Scaffold).first);
    SideBarState lens() => tester.state<SideBarState>(side);

    // Along the bottom there is nothing to pull it out of: the strip is there as ever.
    expect(strip, findsOneWidget);
    expect(side, findsNothing);
    expect(excluded, isEmpty);

    // At a side the strip is gone, and the icons have all the width beside the bar's lane.
    store.setBarPosition(BarPosition.right);
    await tester.pumpAndSettle();
    expect(strip, findsNothing);
    expect(find.text('C'), findsNothing);
    final lane = tester.getRect(side);
    expect(lane.right, screen.width);
    expect(tester.getRect(open), Rect.fromLTRB(0, lane.top, lane.left, lane.bottom));
    expect(tester.getRect(page), Rect.fromLTRB(0, lane.top, screen.width, lane.bottom));
    // Android is told that a swipe in from the edge there is the app's, not Back: the lane's
    // bottom 200.
    final ratio = tester.view.devicePixelRatio;
    expect(
      excluded.last,
      [lane.left, lane.bottom - 200, lane.right, lane.bottom].map((v) => (v * ratio).round()),
    );
    expect(lens().out, 0);
    expect(lens().position, 0); // the pill, on the open category

    // A finger on the bar lifts the lens, which goes under it, wherever that is along the
    // bar: here over the third category.
    final from = tester.getCenter(slots.at(2));
    var finger = await tester.startGesture(from);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(lens().lift, 1);
    expect(lens().position, closeTo(2, 0.05));
    // Pulled toward the icons from there, the lens comes out of the bar: no letters yet.
    await finger.moveBy(const Offset(-30, 0));
    await tester.pumpAndSettle();
    expect(lens().out, inExclusiveRange(0.3, 0.6));
    expect(find.text('C'), findsNothing);
    expect(find.text('WhatsApp'), findsOneWidget);
    // Further, it parts from the bar and is the strip of letters; the letter under the finger
    // shows its apps.
    await finger.moveBy(const Offset(-30, 0));
    await tester.pumpAndSettle();
    expect(lens().out, closeTo(1, 0.01));
    expect(find.text('C'), findsWidgets);
    expect(find.text('WhatsApp'), findsNothing);
    expect(tester.getRect(find.text('C').last).center.dx, lessThan(lane.left + 10)); // over the icons' edge
    // Without lifting, the finger slides along it to another letter.
    await finger.moveTo(Offset(from.dx - 60, tester.getCenter(find.text('T').last).dy));
    await tester.pumpAndSettle();
    expect(find.text('Termux'), findsOneWidget);
    expect(find.text('Chrome'), findsNothing);

    // Pulled back to the bar, still held: the strip is the lens again, on the bar, and the
    // letter's apps are left.
    await finger.moveBy(const Offset(50, 0));
    await tester.pumpAndSettle();
    expect(find.text('Termux'), findsNothing);
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('C'), findsNothing);
    expect(lens().out, lessThan(0.3));
    expect(lens().lift, 1);
    // And out again, without lifting.
    await finger.moveBy(const Offset(-50, 0));
    await tester.pumpAndSettle();
    expect(lens().out, closeTo(1, 0.01));
    expect(find.text('WhatsApp'), findsNothing);
    // Let go of on a letter: its apps stay, and the lens goes back into the bar. No category
    // was opened by any of this.
    await finger.up();
    await tester.pumpAndSettle();
    expect(lens().out, closeTo(0, 0.01));
    expect(lens().lift, 0);
    expect(find.text('WhatsApp'), findsNothing);
    expect(find.byIcon(CupertinoIcons.xmark), findsOneWidget);
    expect(store.lastCategory, isNull);
    // While a letter's apps show, a swipe in from the screen's edge is Android's again: Back
    // leaves them. So does a swipe sideways over the apps.
    expect(excluded.last, isEmpty);
    await tester.fling(find.text('Termux'), const Offset(200, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('Communication'), findsOneWidget);
    expect(excluded.last, isNotEmpty);
    expect(lens().position, 0);

    // Back on the bar after a pull, and let go of there: the category the lens is over opens,
    // as when the lens was only ever on the bar.
    finger = await tester.startGesture(from);
    await finger.moveBy(const Offset(-30, 0));
    await finger.moveBy(const Offset(-30, 0));
    await tester.pumpAndSettle();
    expect(find.text('WhatsApp'), findsNothing);
    await finger.moveBy(const Offset(55, 0));
    await tester.pumpAndSettle();
    await finger.up();
    await tester.pumpAndSettle();
    expect(store.lastCategory, store.categories[2].id);
    expect(lens().position, closeTo(2, 0.01));
    expect(lens().out, closeTo(0, 0.01));

    // A category tapped while a letter's apps show opens, in their place.
    finger = await tester.startGesture(from);
    await finger.moveBy(const Offset(-30, 0));
    await finger.moveBy(const Offset(-30, 0));
    await tester.pumpAndSettle();
    await finger.up();
    await tester.pumpAndSettle();
    expect(find.byIcon(CupertinoIcons.xmark), findsOneWidget);
    await tester.tap(slots.at(1));
    await tester.pumpAndSettle();
    expect(find.byIcon(CupertinoIcons.xmark), findsNothing);
    expect(store.lastCategory, 'internet');
    expect(find.text('Chrome'), findsOneWidget);

    // With the bar at the left, the strip comes out to its right.
    store.setBarPosition(BarPosition.left);
    await tester.pumpAndSettle();
    final left = tester.getRect(side);
    expect(left.left, 0);
    expect(tester.getRect(open).left, left.right);
    finger = await tester.startGesture(tester.getCenter(slots.at(2)));
    await finger.moveBy(const Offset(30, 0));
    await finger.moveBy(const Offset(30, 0));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('C').last).center.dx, greaterThan(left.right - 10));
    await finger.moveBy(const Offset(-55, 0));
    await tester.pumpAndSettle();
    await finger.moveBy(const Offset(0, -500)); // back up to the second category
    await tester.pumpAndSettle();
    await finger.moveTo(tester.getCenter(slots.at(1)));
    await tester.pumpAndSettle();
    await finger.up();
    await tester.pumpAndSettle();
    expect(store.lastCategory, 'internet');

    // Without the index there is nothing to pull out: the lens stays on the bar, and the edge
    // is Android's.
    store.setSearchByIndex(false);
    await tester.pumpAndSettle();
    expect(strip, findsNothing);
    expect(excluded.last, isEmpty);
    finger = await tester.startGesture(tester.getCenter(slots.at(2)));
    await finger.moveBy(const Offset(40, 0));
    await finger.moveBy(const Offset(40, 0));
    await tester.pumpAndSettle();
    expect(lens().out, 0);
    expect(find.text('C'), findsNothing);
    await finger.up();
    await tester.pumpAndSettle();

    // With a screen reader the strip is on screen, in the lane, and the lens stays on the bar
    // as well.
    store.setSearchByIndex(true);
    await tester.pumpAndSettle();
    expect(strip, findsNothing);
    expect(excluded.last, isNotEmpty);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      accessibleNavigation: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpAndSettle();
    expect(strip, findsOneWidget);
    expect(excluded.last, isEmpty);
    finger = await tester.startGesture(tester.getCenter(slots.at(2)));
    await finger.moveBy(const Offset(40, 0));
    await finger.moveBy(const Offset(40, 0));
    await tester.pumpAndSettle();
    expect(lens().out, 0);
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('Move icons down puts a short category at the bottom', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    expect(store.moveIconsDown, isTrue);
    final down = tester.getTopLeft(find.text('WhatsApp')).dy;
    store.setMoveIconsDown(false);
    await tester.pumpAndSettle();
    final up = tester.getTopLeft(find.text('WhatsApp')).dy;
    // The test screen is 600 high; the grid area is most of it.
    expect(down - up, greaterThan(200));
  });

  testWidgets('Move icons down keeps the top fifth of an upright screen free', (tester) async {
    // A phone held upright: 400 by 900, so a fifth of its height is 180.
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    void chats(int count) => store.setApps([
      for (var i = 0; i < count; i++)
        AppInfo(component: 'com.whatsapp$i/.Main', package: 'com.whatsapp$i', label: 'Chat $i'),
    ]);
    // The title bar (64 high), and the bar of categories under the page.
    final title = find
        .ancestor(
          of: find.text('Communication'),
          matching: find.byWidgetPredicate((w) => w is SizedBox && w.height == 64),
        )
        .first;
    double top() => tester.getRect(title).top;
    double y(String label) => tester.getRect(find.text(label)).top;
    final bar = tester.getRect(find.byType(GlassTabBar)).top;
    final list = find.byKey(const ValueKey('lowered list'));
    // Back to the top of the list (a drag down past it would pull the drawer closed).
    Future<void> toTheTop() async {
      tester
          .state<ScrollableState>(find.descendant(of: list, matching: find.byType(Scrollable)))
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
    }

    // A few apps: at the bottom, the title right above them. Nothing to scroll.
    chats(6);
    await tester.pumpAndSettle();
    expect(top(), greaterThan(450));
    // (An app's name is 66 below the top of its row: the icon, and the room around it.)
    expect(y('Chat 0') - tester.getRect(title).bottom, 66);
    expect(bar - tester.getRect(find.text('Chat 5')).bottom, lessThan(30));
    final rest = top();
    await tester.drag(list, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(top(), rest);

    // As many as fit below the top fifth, but not on the whole page: they start a fifth of
    // the way down, with the last row off the bottom, and scroll up into that fifth, title
    // and all, until the last row is in. The title does not get to the top.
    chats(32);
    await tester.pumpAndSettle();
    expect(top(), 180);
    expect(y('Chat 0'), 180 + 64 + 66);
    expect(tester.getRect(find.text('Chat 31')).bottom, greaterThan(bar));
    await tester.drag(list, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(top(), inExclusiveRange(0, 180));
    expect(tester.getRect(find.text('Chat 31')).bottom, lessThan(bar));
    expect(y('Chat 0') - tester.getRect(title).bottom, 66); // still right under it

    // More than a page of them: the same start. Scrolled, the title goes up with them to
    // the top, and stays there while they go on under it.
    await toTheTop();
    chats(80);
    await tester.pumpAndSettle();
    expect(top(), 180);
    final finger = await tester.startGesture(tester.getCenter(list));
    await finger.moveBy(const Offset(0, -20)); // the slop
    await finger.moveBy(const Offset(0, -100));
    await tester.pump();
    expect(top(), 80);
    expect(y('Chat 0'), 80 + 64 + 66);
    await finger.moveBy(const Offset(0, -300));
    await tester.pump();
    expect(top(), 0);
    expect(y('Chat 0'), lessThan(0));
    await finger.up();
    await tester.pumpAndSettle();
    expect(top(), 0);
    // The rows under the title are not drawn there, and not to be touched: a touch on the
    // title is the title's.
    final under = find.textContaining('Chat').evaluate().where((e) {
      final r = tester.getRect(find.byWidget(e.widget));
      return r.top < 64 && r.bottom > 0;
    });
    expect(under, isNotEmpty);
    for (final e in under) {
      expect(find.byWidget(e.widget).hitTestable(), findsNothing);
    }
    expect(find.text('Communication').hitTestable(), findsOneWidget);
    // The title is still the title: its menu opens from where it is held.
    await tester.tap(find.text('Communication'));
    await tester.pumpAndSettle();
    expect(find.text('Sorting'), findsOneWidget);
    await tester.tapAt(const Offset(390, 10));
    await tester.pumpAndSettle();
    // Back at the top of the list, it is a fifth of the way down again.
    await toTheTop();
    expect(top(), 180);

    // Off: the list starts at the top of the page, as it did.
    store.setMoveIconsDown(false);
    await tester.pumpAndSettle();
    expect(top(), 0);
    expect(list, findsNothing);
    // And with Stack apps from bottom the first row is at the bottom anyway.
    store
      ..setMoveIconsDown(true)
      ..setStackFromBottom(true);
    await tester.pumpAndSettle();
    expect(list, findsNothing);
    expect(top(), 0);
    expect(y('Chat 0'), greaterThan(600));
  });

  testWidgets('Stack apps from bottom puts the first row at the bottom', (tester) async {
    final store = DrawerStore()..columns = 3;
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    store.setApps([
      for (var i = 0; i < 5; i++)
        AppInfo(component: 'com.whatsapp$i/.Main', package: 'com.whatsapp$i', label: 'Chat $i'),
    ]);
    await tester.pumpAndSettle();
    double y(String label) => tester.getTopLeft(find.text(label)).dy;
    double x(String label) => tester.getTopLeft(find.text(label)).dx;
    expect(store.stackFromBottom, isFalse); // off unless asked for
    expect(y('Chat 0'), lessThan(y('Chat 3'))); // first row on top

    store.setStackFromBottom(true);
    await tester.pumpAndSettle();
    expect(y('Chat 0'), greaterThan(y('Chat 3'))); // first row at the bottom
    expect(y('Chat 0'), y('Chat 2'));
    expect(x('Chat 0'), lessThan(x('Chat 1'))); // each row still reads left to right
    expect(x('Chat 3'), x('Chat 0')); // the short row starts on the left
  });

  group('pulling the drawer down closes it', () {
    late int closed;
    setUp(() {
      closed = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.pop') closed++;
          return null;
        },
      );
    });

    Future<DrawerStore> open(WidgetTester tester) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      return store;
    }

    testWidgets('from a grid that fits, or the top bar', (tester) async {
      await open(tester);
      final rest = tester.getTopLeft(find.text('Communication')).dy;
      await tester.drag(find.text('WhatsApp'), const Offset(0, 40)); // a little: springs back
      await tester.pumpAndSettle();
      expect(closed, 0);
      expect(tester.getTopLeft(find.text('Communication')).dy, rest);

      await tester.drag(find.text('WhatsApp'), const Offset(0, 200));
      await tester.pumpAndSettle();
      expect(closed, 1);
      // Nothing of it is drawn by then: the picture Android keeps of it is an empty one.
      expect(drawn(tester), isFalse);

      // Android puts the drawer in the background. Back, it opens again once its first frame
      // is on screen, and is in place.
      await awayAndBack(tester);
      expect(drawn(tester), isFalse);
      await shown(tester);
      await tester.pump();
      expect(drawn(tester), isTrue);
      expect(pageOpacity(tester), 0);
      await tester.pump(const Duration(milliseconds: 150));
      expect(pageOpacity(tester), inExclusiveRange(0, 1));
      expect(tester.getTopLeft(find.text('Communication')).dy, greaterThan(rest)); // coming up
      await tester.pumpAndSettle();
      expect(pageOpacity(tester), 1);
      expect(tester.getTopLeft(find.text('Communication')).dy, rest);

      await tester.drag(find.text('Communication'), const Offset(0, 200));
      await tester.pumpAndSettle();
      expect(closed, 2);
      await awayAndBack(tester);
      await shown(tester);
      await tester.pumpAndSettle();

      // Back closes it the same way: it goes down and away first.
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(closed, 2);
      expect(tester.getTopLeft(find.text('Communication')).dy, greaterThan(rest));
      await tester.pumpAndSettle();
      expect(closed, 3);
      expect(drawn(tester), isFalse);
      // Should Android leave it where it is, it comes back by itself, in place.
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();
      expect(drawn(tester), isTrue);
      expect(pageOpacity(tester), 1);
      expect(tester.getTopLeft(find.text('Communication')).dy, rest);
    });

    testWidgets('as the Home app, Back and a pull leave it open', (tester) async {
      Native.home.value = true;
      await open(tester);
      final rest = tester.getTopLeft(find.text('Communication')).dy;
      await tester.drag(find.text('WhatsApp'), const Offset(0, 200));
      await tester.pumpAndSettle();
      // There is no screen behind the home screen: the pull springs back, and nothing closes.
      expect(closed, 0);
      expect(drawn(tester), isTrue);
      expect(tester.getTopLeft(find.text('Communication')).dy, rest);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(closed, 0);
      expect(drawn(tester), isTrue);
      expect(tester.getTopLeft(find.text('Communication')).dy, rest);
    });

    testWidgets('from the top of a grid that scrolls', (tester) async {
      final store = await open(tester);
      store.setApps([
        for (var i = 0; i < 80; i++)
          AppInfo(component: 'com.whatsapp$i/.Main', package: 'com.whatsapp$i', label: 'Chat $i'),
      ]);
      await tester.pumpAndSettle();
      await tester.drag(find.text('Chat 1'), const Offset(0, 250));
      await tester.pumpAndSettle();
      expect(closed, 1);
    });

    testWidgets('not when Gesture support is off', (tester) async {
      final store = await open(tester);
      store.setGestures(false);
      await tester.pumpAndSettle();
      await tester.drag(find.text('WhatsApp'), const Offset(0, 200));
      await tester.pumpAndSettle();
      expect(closed, 0);
    });
  });

  testWidgets('the long press menu shows the package name and version', (tester) async {
    await tester.pumpWidget(drawer(DrawerStore()));
    await tester.pumpAndSettle();
    await tester.longPress(find.text('WhatsApp'));
    await tester.pumpAndSettle();
    // The package and the version, each on its own line.
    final package = tester.getRect(find.text('com.whatsapp'));
    final version = tester.getRect(find.text('Version 2.24.1 (241)'));
    expect(version.top, greaterThanOrEqualTo(package.bottom));
    expect(find.text('Move to category'), findsOneWidget);
    expect(find.byTooltip('App info'), findsOneWidget);

    // A small popup next to the icon, not a bottom sheet.
    expect(find.byType(SheetBody), findsNothing);
    final card = tester.getRect(
      find.ancestor(of: find.text('Move to category'), matching: find.byType(Material)).first,
    );
    final tile = tester.getRect(find.text('WhatsApp').first);
    expect(card.width, popupWidth);
    expect(card.bottom, lessThanOrEqualTo(tile.top)); // above it
    expect(tile.top - card.bottom, lessThan(80));
  });

  testWidgets('the long press popup keeps its size while its content comes in', (tester) async {
    await tester.pumpWidget(drawer(DrawerStore()));
    await tester.pumpAndSettle();
    Size card() => tester.getSize(
      find.ancestor(of: find.text('Move to category'), matching: find.byType(Material)).first,
    );
    final hold = await tester.startGesture(tester.getCenter(find.text('WhatsApp')));
    await tester.pump(const Duration(milliseconds: 600)); // long press: the popup drawn while held
    await tester.pump();
    final held = card();
    await hold.up(); // the real popup takes over
    await tester.pump();
    expect(card(), held);
    await tester.pumpAndSettle(); // the version has come in
    expect(card(), held);
    expect(held.width, popupWidth);
  });

  testWidgets('the long press menu opens while the finger is down; dragging closes it', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    const hold = Duration(milliseconds: 600); // longer than a long press

    final drag = await tester.startGesture(tester.getCenter(find.text('WhatsApp')));
    await tester.pump(hold);
    await tester.pumpAndSettle();
    expect(find.text('Move to category'), findsOneWidget); // finger still down
    await drag.moveBy(const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(find.text('Move to category'), findsNothing); // dragging the icon instead
    await drag.moveTo(tester.getCenter(slots.at(1))); // Internet, in the bar
    await tester.pumpAndSettle();
    await drag.up();
    await tester.pumpAndSettle();
    expect(store.categoryOf('com.whatsapp/.Main'), 'internet');
    await tester.tap(slots.at(0)); // back to Communication
    await tester.pumpAndSettle();
    store.moveToCategory('com.whatsapp/.Main', 'phone');
    await tester.pumpAndSettle();

    final still = await tester.startGesture(tester.getCenter(find.text('WhatsApp')));
    await tester.pump(hold);
    await still.up();
    await tester.pumpAndSettle();
    expect(find.text('Move to category'), findsOneWidget); // lifted without moving: it stays
  });

  group('an icon held over a category in the bar', () {
    const whatsapp = 'com.whatsapp/.Main';
    const empty = Offset(400, 120); // on the page, away from its icons
    int open(WidgetTester tester) => tester.widget<GlassTabBar>(find.byType(GlassTabBar)).selectedIndex;

    /// Picks [app] up and starts dragging it, the finger still down.
    Future<TestGesture> carry(WidgetTester tester, String app) async {
      final finger = await tester.startGesture(tester.getCenter(find.text(app)));
      await tester.pump(const Duration(milliseconds: 600)); // a long press: the menu, held
      await tester.pumpAndSettle();
      await finger.moveBy(const Offset(0, -60)); // dragging: the menu closes
      await tester.pumpAndSettle();
      return finger;
    }

    /// Carries [app] over the category [slot] in the bar, and holds it there until it opens.
    Future<TestGesture> bringTo(WidgetTester tester, String app, int slot) async {
      final finger = await carry(tester, app);
      await finger.moveTo(tester.getCenter(slots.at(slot)));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      return finger;
    }

    testWidgets('opens it after a moment, to be dropped on its page', (tester) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();

      final finger = await carry(tester, 'WhatsApp');
      await finger.moveTo(tester.getCenter(slots.at(1))); // Internet
      await tester.pump(const Duration(milliseconds: 300));
      expect(open(tester), 0); // not yet
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(open(tester), 1);
      expect(find.text('Chrome'), findsOneWidget);
      expect(store.categoryOf(whatsapp), 'phone'); // still in hand
      await finger.moveTo(empty);
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      expect(store.categoryOf(whatsapp), 'internet');
      expect(open(tester), 1);
      expect(find.text('WhatsApp'), findsOneWidget);
    });

    testWidgets('dropped on it at once, moves there and leaves the page as it is', (tester) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();

      final finger = await carry(tester, 'WhatsApp');
      await finger.moveTo(tester.getCenter(slots.at(1)));
      await tester.pump(const Duration(milliseconds: 200));
      await finger.up();
      await tester.pumpAndSettle();
      expect(store.categoryOf(whatsapp), 'internet');
      expect(open(tester), 0);
      await tester.pump(const Duration(seconds: 1)); // nothing is left to go off
      await tester.pumpAndSettle();
      expect(open(tester), 0);
    });

    testWidgets("then onto an icon, takes its place in custom order, and doesn't ask to switch to it", (
      tester,
    ) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      List<String> internet() => [for (final i in store.items('internet')) i.label];

      expect(store.sort, SortMode.name);
      var finger = await bringTo(tester, 'WhatsApp', 1);
      await finger.moveTo(tester.getCenter(find.text('Firefox')));
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      expect(find.byType(GlassDialog), findsNothing);
      expect(store.sort, SortMode.name);
      expect(internet(), ['Chrome', 'Firefox', 'WhatsApp']); // by name

      store.moveToCategory(whatsapp, 'phone');
      store.useCustomOrder();
      await tester.tap(slots.at(0));
      await tester.pumpAndSettle();
      finger = await bringTo(tester, 'WhatsApp', 1);
      await finger.moveTo(tester.getCenter(find.text('Firefox')));
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      expect(internet(), ['Chrome', 'WhatsApp', 'Firefox']); // in Firefox's place
    });

    testWidgets('then onto a folder, goes into it', (tester) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      final folder = store.createFolder('internet', name: 'Browsers', apps: ['com.android.chrome/.Main']);
      await tester.pumpAndSettle();

      final finger = await bringTo(tester, 'WhatsApp', 1);
      await finger.moveTo(tester.getCenter(find.text('Browsers')));
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      expect(store.folderOf(whatsapp), folder);
      expect(store.categoryOf(whatsapp), 'internet');
    });

    testWidgets('carried back over its own category, opens that again, and changes nothing there', (
      tester,
    ) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();

      final finger = await bringTo(tester, 'WhatsApp', 1);
      expect(open(tester), 1);
      await finger.moveTo(tester.getCenter(slots.at(0)));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(open(tester), 0);
      await finger.moveTo(empty);
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      expect(store.categoryOf(whatsapp), 'phone');
      expect(store.sort, SortMode.name);
      expect(find.byType(GlassDialog), findsNothing);
    });

    testWidgets('opens it with the bar at a side too', (tester) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      store.setBarPosition(BarPosition.right);
      await tester.pumpAndSettle();

      final finger = await bringTo(tester, 'WhatsApp', 1);
      expect(find.text('Chrome'), findsOneWidget);
      await finger.moveTo(empty);
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      expect(store.categoryOf(whatsapp), 'internet');
    });
  });

  group('Settings going back off the App page, which slides back in from the side', () {
    Future<void> openSettings(WidgetTester tester) async {
      await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
    }

    testWidgets('the page is drawn as it is, not as its picture', (tester) async {
      await tester.pumpWidget(drawer(DrawerStore(), pictures: true));
      await tester.pumpAndSettle();
      bool asPicture() => tester
          .widget<SnapshotWidget>(find.byType(SnapshotWidget, skipOffstage: false))
          .controller
          .allowSnapshotting;

      // A sheet coming in: as its picture, as before.
      await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(asPicture(), isTrue);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(asPicture(), isFalse); // at rest

      // Going back: on every frame of it.
      await tester.tap(find.bySemanticsLabel('Back').last);
      await tester.pump();
      var frames = 0;
      while (tester.binding.hasScheduledFrame && frames < 60) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(asPicture(), isFalse, reason: 'frame $frames of going back');
        frames++;
      }
      expect(frames, greaterThan(5));
      expect(find.byType(SettingsScaffold), findsNothing);
    });

    testWidgets('its glass paints again in the very frame it moves, not one behind', (tester) async {
      await tester.pumpWidget(drawer(DrawerStore()));
      await tester.pumpAndSettle();
      await openSettings(tester);

      // Each tick of the slide, after the page has heard of it and before the frame paints:
      // the page has had its glass paint again (repaintGlassUnder; the glass itself is not
      // built in tests). Once a tick.
      final route = ModalRoute.of(tester.element(find.byType(DrawerPage, skipOffstage: false)))!;
      final seen = <int>[];
      void onTick() => seen.add(glassRepaints);
      route.secondaryAnimation!.addListener(onTick);
      addTearDown(() => route.secondaryAnimation!.removeListener(onTick));
      final before = glassRepaints;
      await tester.tap(find.bySemanticsLabel('Back').last);
      await tester.pumpAndSettle(const Duration(milliseconds: 16));
      expect(seen.length, greaterThan(5));
      expect(seen.first, before + 1);
      for (var i = 1; i < seen.length; i++) {
        expect(seen[i], seen[i - 1] + 1, reason: 'tick $i');
      }
    });
  });

  testWidgets('Settings in the menu holds the layout options', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Right'));
    await tester.pumpAndSettle();
    expect(store.barPosition, BarPosition.right);
    final page = find.descendant(of: find.byType(SettingsScaffold), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('Gesture support'), 300, scrollable: page);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gesture support'));
    await tester.pumpAndSettle();
    expect(store.gestures, isFalse);
    // The drawer is kept off Android's Recents screen unless that is turned off: Android is
    // told at the start, and when it changes.
    expect(hiddenFromRecents, [true]);
    await tester.scrollUntilVisible(find.text('Hide from Recents'), 300, scrollable: page);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hide from Recents'));
    await tester.pumpAndSettle();
    expect(store.hideFromRecents, isFalse);
    expect(hiddenFromRecents, [true, false]);
    await tester.scrollUntilVisible(find.text('Import from Smart Launcher'), 300, scrollable: page);
    expect(find.text('Import from Smart Launcher'), findsOneWidget);
    expect(find.text('BACKUP'), findsOneWidget);

    // Backup: Export saves a file of the categories and settings where the user chooses.
    await tester.tap(find.text('Export backup'));
    await tester.pumpAndSettle();
    expect(savedFiles, hasLength(1));
    expect(savedFiles.single.$1, matches(RegExp(r'^Drawer-backup-\d{8}-\d{6}\.json$')));
    expect(savedFiles.single.$2, contains('"drawerBackup": 1'));
    expect(find.text('Backup saved'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    // Import asks first, then takes in the file that is picked: here one made with the bar
    // at the left and five columns.
    pickedText =
        (DrawerStore()
              ..setApps([
                AppInfo(component: 'com.whatsapp/.Main', package: 'com.whatsapp', label: 'WhatsApp'),
              ])
              ..setBarPosition(BarPosition.left)
              ..setColumns(5))
            .exportBackup();
    await tester.tap(find.text('Import backup'));
    await tester.pumpAndSettle();
    expect(find.text('Import a backup?'), findsOneWidget);
    await tester.tap(find.text('Pick backup'));
    await tester.pumpAndSettle();
    expect(store.barPosition, BarPosition.left);
    expect(store.columns, 5);
    expect(find.text('Backup imported'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    // A file that is not a backup says so, and changes nothing.
    pickedText = 'hello';
    await tester.scrollUntilVisible(find.text('Import backup'), 300, scrollable: page);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import backup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick backup'));
    await tester.pumpAndSettle();
    expect(find.text('That file is not a Drawer backup.'), findsOneWidget);
    expect(store.columns, 5);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // About, at the end: the repository and the third-party notices open in the browser, and
    // Drawer's version is under them.
    await tester.scrollUntilVisible(find.text('Third-party notices'), 300, scrollable: page);
    await tester.pumpAndSettle();
    expect(find.text('ABOUT'), findsOneWidget);
    expect(find.text('Drawer 2.24.1 (241)'), findsOneWidget);
    await tester.tap(find.text('GitHub repository'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Third-party notices'));
    await tester.pumpAndSettle();
    expect(opened, [repositoryUrl, noticesUrl]);
    expect(noticesUrl, endsWith('/THIRD_PARTY_NOTICES.md'));
    expect(File('THIRD_PARTY_NOTICES.md').existsSync(), isTrue); // the file the link is to
    // With no browser, it says so.
    browser = false;
    await tester.tap(find.text('GitHub repository'));
    await tester.pumpAndSettle();
    expect(find.text('No app can open this link.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('Settings › System makes Drawer the Home app', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Home app'));
    expect(find.text('Make Drawer your Home app'), findsOneWidget);
    await tester.tap(find.text('Make Drawer your Home app'));
    await tester.pumpAndSettle();
    // Android alone makes the choice: Drawer asked, and is told whether it was made so.
    expect(homeRequests, 1);
    expect(find.text('Drawer is your Home app'), findsOneWidget);
  });

  testWidgets('the first start offers to make Drawer the Home app, once', (tester) async {
    final store = DrawerStore()..askForHome = true;
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    expect(find.text('Make Drawer your Home app?'), findsOneWidget);
    expect(store.askForHome, isFalse); // asked: not again
    await tester.tap(find.text('Set as default'));
    await tester.pumpAndSettle();
    expect(homeRequests, 1);
    expect(Native.home.value, isTrue);
    expect(find.text('Make Drawer your Home app?'), findsNothing);
  });

  testWidgets('Home goes back to the apps from a Settings page', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScaffold), findsOneWidget);

    await homePressed(tester);
    await tester.pumpAndSettle();
    // Home leads to the home screen: the drawer's apps, with Settings gone.
    expect(find.byType(SettingsScaffold), findsNothing);
    expect(find.text('WhatsApp'), findsOneWidget);
  });

  testWidgets('Add folder in the menu opens a new, empty folder', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add folder'));
    await tester.pumpAndSettle();
    expect(find.text('This folder is empty'), findsOneWidget);
    final folder = store.folders.values.single;
    expect(folder.category, 'phone');

    // The add button is at the top right, beside the name; there is no add tile.
    final add = find.byTooltip('Add apps');
    final name = tester.getCenter(find.text('Folder').last); // the panel's title, not the tile
    expect(tester.getCenter(add).dx, greaterThan(name.dx + 100));
    expect((tester.getCenter(add).dy - name.dy).abs(), lessThan(8));
    expect(find.text('Add'), findsNothing);

    await tester.tap(add);
    await tester.pumpAndSettle();
    // Search the list, tick a result, clear the search, tick another: both stay ticked.
    final search = find.descendant(of: find.byType(SearchField), matching: find.byType(EditableText));
    await tester.enterText(search, 'fire');
    await tester.pumpAndSettle();
    expect(find.text('Chrome'), findsNothing);
    await tester.tap(find.text('Firefox'));
    await tester.pumpAndSettle();
    expect(find.text('Add 1'), findsOneWidget);
    await tester.enterText(search, '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chrome'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add 2'));
    await tester.pumpAndSettle();
    expect([for (final a in store.folderApps(folder)) a.label], ['Chrome', 'Firefox']);
    expect(find.text('This folder is empty'), findsNothing);
  });

  testWidgets('scrolling a category moves the painted grid without painting it again', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    store.setApps([
      for (var i = 0; i < 80; i++)
        AppInfo(component: 'com.whatsapp$i/.Main', package: 'com.whatsapp$i', label: 'Chat $i'),
    ]);
    await tester.pumpAndSettle();
    // No blurred label shadows: Impeller would blur them again on every frame.
    final label = tester.widget<Text>(find.text('Chat 1'));
    expect((label.style!.shadows ?? const <Shadow>[]).every((s) => s.blurRadius == 0), isTrue);

    final grid = tester.renderObject<RenderRepaintBoundary>(
      find.ancestor(of: find.text('Chat 1'), matching: find.byType(RepaintBoundary)).first,
    );
    grid.debugResetMetrics();
    await tester.drag(find.text('Chat 1'), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(grid.debugAsymmetricPaintCount, greaterThan(0)); // the scroll view repainted, moving it
    expect(grid.debugSymmetricPaintCount, 0); // the tiles were not painted again
  });

  group('icons slide to their new places', () {
    const chrome = 'com.android.chrome/.Main', firefox = 'org.mozilla.firefox/.Main';

    Future<DrawerStore> internet(WidgetTester tester) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      await tester.tap(slots.at(1));
      await tester.pumpAndSettle();
      return store;
    }

    testWidgets('when the order changes', (tester) async {
      final store = await internet(tester);
      final chromeAt = tester.getCenter(find.text('Chrome'));
      final firefoxAt = tester.getCenter(find.text('Firefox'));
      expect(chromeAt.dx, lessThan(firefoxAt.dx));
      store.useCustomOrder();
      store.reorder('internet', firefox, chrome);
      await tester.pump();
      // Just after the change, each is still where it was.
      expect(tester.getCenter(find.text('Chrome')).dx, moreOrLessEquals(chromeAt.dx, epsilon: 1));
      expect(tester.getCenter(find.text('Firefox')).dx, moreOrLessEquals(firefoxAt.dx, epsilon: 1));
      await tester.pump(const Duration(milliseconds: 120));
      final between = tester.getCenter(find.text('Chrome')).dx;
      expect(between, greaterThan(chromeAt.dx + 5));
      expect(between, lessThan(firefoxAt.dx - 5));
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.text('Chrome')), firefoxAt);
      expect(tester.getCenter(find.text('Firefox')), chromeAt);
    });

    testWidgets('and the title above them follows a row that goes', (tester) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      store.setApps([
        for (var i = 0; i < 5; i++)
          AppInfo(component: 'com.whatsapp$i/.Main', package: 'com.whatsapp$i', label: 'Chat $i'),
      ]);
      await tester.pumpAndSettle();
      expect(store.moveIconsDown, isTrue);
      final title = tester.getCenter(find.text('Communication')).dy;
      store.hide('com.whatsapp4/.Main'); // the second row's only icon
      await tester.pump();
      expect(tester.getCenter(find.text('Communication')).dy, moreOrLessEquals(title, epsilon: 1));
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.text('Communication')).dy, greaterThan(title + 40)); // a row lower
    });

    testWidgets('at once when Android is asked for no animations', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final store = await internet(tester);
      final chromeAt = tester.getCenter(find.text('Chrome'));
      final firefoxAt = tester.getCenter(find.text('Firefox'));
      store.useCustomOrder();
      store.reorder('internet', firefox, chrome);
      await tester.pump();
      expect(tester.getCenter(find.text('Chrome')), firefoxAt);
      expect(tester.getCenter(find.text('Firefox')), chromeAt);
    });
  });

  group('a dropped icon goes where it went', () {
    const firefox = 'org.mozilla.firefox/.Main', whatsapp = 'com.whatsapp/.Main';

    /// The icon of [component] in hand or on its way after a drop: not a tile's, nor the
    /// smaller one of the long press menu.
    Iterable<Element> flying(String component) => find
        .byWidgetPredicate((w) => w is AppIcon && w.component == component && w.size == iconSize)
        .evaluate()
        .where((e) => e.findAncestorWidgetOfExactType<ItemTile>() == null);

    /// Where [e] is drawn on the screen, at the size it is drawn.
    Rect drawnRect(Element e) {
      final box = e.renderObject! as RenderBox;
      return Rect.fromPoints(
        box.localToGlobal(Offset.zero),
        box.localToGlobal(box.size.bottomRight(Offset.zero)),
      );
    }

    Rect flight(String component) => drawnRect(flying(component).single);

    /// How much of the tile of [label] is drawn.
    double shown(WidgetTester tester, String label) => tester
        .widget<Opacity>(find.ancestor(of: find.text(label), matching: find.byType(Opacity)).first)
        .opacity;

    /// How much of the icon of the tile of [component] is drawn.
    double iconShown(WidgetTester tester, String component) => tester
        .widget<Opacity>(
          find
              .ancestor(
                of: find.descendant(
                  of: find.byType(ItemTile),
                  matching: find.byWidgetPredicate((w) => w is AppIcon && w.component == component),
                ),
                matching: find.byType(Opacity),
              )
              .first,
        )
        .opacity;

    Future<TestGesture> pickUp(WidgetTester tester, String label) async {
      final finger = await tester.startGesture(tester.getCenter(find.text(label)));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      await finger.moveBy(const Offset(0, -60));
      await tester.pumpAndSettle();
      return finger;
    }

    testWidgets('grows as it is picked up, and is faint in its place meanwhile', (tester) async {
      await tester.pumpWidget(drawer(DrawerStore()));
      await tester.pumpAndSettle();
      final tile = tester.getRect(find.byType(AppIcon).first);
      final finger = await tester.startGesture(tester.getCenter(find.text('WhatsApp')));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      final start = flight(whatsapp).width;
      await tester.pumpAndSettle();
      expect(start, lessThan(tile.width * 1.05)); // it grows from its own size
      expect(flight(whatsapp).width, moreOrLessEquals(tile.width * 1.1, epsilon: 0.5));
      expect(shown(tester, 'WhatsApp'), 0.25);
      await finger.moveBy(const Offset(0, -60));
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      expect(shown(tester, 'WhatsApp'), 1);
    });

    testWidgets('into its place, where its tile shows once it is there', (tester) async {
      final store = DrawerStore()..sort = SortMode.custom;
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      await tester.tap(slots.at(1)); // Internet
      await tester.pumpAndSettle();
      final chromeAt = tester.getRect(find.byType(AppIcon).first);
      final finger = await pickUp(tester, 'Firefox');
      await finger.moveTo(tester.getCenter(find.text('Chrome')));
      await tester.pump(const Duration(milliseconds: 100));
      final letGo = tester.getCenter(find.text('Chrome'));
      await finger.up();
      await tester.pump();
      expect(IconMotion.landing.value, firefox);
      expect(iconShown(tester, firefox), 0); // waiting for its icon
      expect(shown(tester, 'Firefox'), 1); // its label in its place
      expect(flight(firefox).center.dy, lessThan(letGo.dy)); // still in hand's place, above
      await tester.pumpAndSettle();
      expect(flying(firefox), isEmpty);
      expect(IconMotion.landing.value, isNull);
      expect(iconShown(tester, firefox), 1);
      expect([for (final i in store.items('internet')) i.label], ['Firefox', 'Chrome']);
      expect(tester.getRect(find.byType(AppIcon).first), chromeAt); // Firefox, in Chrome's place
    });

    testWidgets('into a folder, shrinking into its icon', (tester) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      final folder = store.createFolder('internet', name: 'Browsers', apps: ['com.android.chrome/.Main']);
      await tester.tap(slots.at(1));
      await tester.pumpAndSettle();
      final into = tester.getCenter(find.byType(FolderIcon));
      final finger = await pickUp(tester, 'Firefox');
      await finger.moveTo(tester.getCenter(find.text('Browsers')));
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pump();
      final start = flight(firefox);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      final late = flight(firefox);
      expect((late.center - into).distance, lessThan((start.center - into).distance));
      expect(late.width, lessThan(start.width));
      await tester.pumpAndSettle();
      expect(flying(firefox), isEmpty);
      expect(store.folderOf(firefox), folder);
    });

    testWidgets('back to its place when let go of where nothing takes it', (tester) async {
      await tester.pumpWidget(drawer(DrawerStore()));
      await tester.pumpAndSettle();
      final home = tester.getRect(find.byType(AppIcon).first);
      final finger = await pickUp(tester, 'WhatsApp');
      await finger.moveTo(const Offset(400, 120));
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pump();
      final start = flight(whatsapp);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect(
        (flight(whatsapp).center - home.center).distance,
        lessThan((start.center - home.center).distance),
      );
      await tester.pumpAndSettle();
      expect(flying(whatsapp), isEmpty);
      expect(shown(tester, 'WhatsApp'), 1);
      expect(tester.getRect(find.byType(AppIcon).first), home);
    });

    testWidgets('at once when Android is asked for no animations', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      final finger = await pickUp(tester, 'WhatsApp');
      await finger.moveTo(tester.getCenter(slots.at(1)));
      await tester.pump(const Duration(milliseconds: 100));
      await finger.up();
      await tester.pump();
      expect(IconMotion.landing.value, isNull);
      expect(flying(whatsapp), isEmpty);
      expect(store.categoryOf(whatsapp), 'internet');
    });
  });

  group('the icons make room for one held over them', () {
    List<String> phone(DrawerStore store) => [for (final i in store.items('phone')) i.label];

    /// The drawer with four apps in Communication, Chat 0 to Chat 3, in [sort].
    Future<(DrawerStore, List<Offset>)> chats(WidgetTester tester, {SortMode sort = SortMode.custom}) async {
      final store = DrawerStore()..sort = sort;
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      store.setApps([
        for (var i = 0; i < 4; i++)
          AppInfo(component: 'com.whatsapp$i/.Main', package: 'com.whatsapp$i', label: 'Chat $i'),
      ]);
      await tester.pumpAndSettle();
      return (store, [for (var i = 0; i < 4; i++) tester.getCenter(find.text('Chat $i'))]);
    }

    Future<TestGesture> pickUp(WidgetTester tester, String label) async {
      final finger = await tester.startGesture(tester.getCenter(find.text(label)));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      await finger.moveBy(const Offset(0, -30));
      await tester.pumpAndSettle();
      return finger;
    }

    /// Holds the finger over [at] until the others have made room.
    Future<void> holdOver(WidgetTester tester, TestGesture finger, Offset at) async {
      await finger.moveTo(at);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
    }

    void inPlaces(WidgetTester tester, List<Offset> cells, List<String> labels) {
      for (final (i, label) in labels.indexed) {
        expect(tester.getCenter(find.text(label)), cells[i], reason: '$label in place $i');
      }
    }

    testWidgets('before it is let go of, which puts it there', (tester) async {
      final (store, cells) = await chats(tester);
      final finger = await pickUp(tester, 'Chat 0');
      await finger.moveTo(cells[2]);
      await tester.pump(const Duration(milliseconds: 150));
      expect(IconMotion.room.value, isNull); // passing over: not yet
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();
      expect(IconMotion.room.value, const DropPreview('com.whatsapp0/.Main', 'category:phone', 2));
      inPlaces(tester, cells, ['Chat 1', 'Chat 2', 'Chat 0', 'Chat 3']);
      expect(phone(store), ['Chat 0', 'Chat 1', 'Chat 2', 'Chat 3']); // nothing moved yet
      await finger.up();
      await tester.pump();
      expect(phone(store), ['Chat 1', 'Chat 2', 'Chat 0', 'Chat 3']);
      expect(IconMotion.room.value, isNull);
      inPlaces(tester, cells, ['Chat 1', 'Chat 2', 'Chat 0', 'Chat 3']); // where they were, no slide
      await tester.pumpAndSettle();
      inPlaces(tester, cells, ['Chat 1', 'Chat 2', 'Chat 0', 'Chat 3']);
    });

    testWidgets('follows the finger, and goes over the bar', (tester) async {
      final (store, cells) = await chats(tester);
      final finger = await pickUp(tester, 'Chat 0');
      await holdOver(tester, finger, cells[2]);
      inPlaces(tester, cells, ['Chat 1', 'Chat 2', 'Chat 0', 'Chat 3']);
      await holdOver(tester, finger, cells[3]);
      inPlaces(tester, cells, ['Chat 1', 'Chat 2', 'Chat 3', 'Chat 0']);
      await holdOver(tester, finger, cells[0]);
      inPlaces(tester, cells, ['Chat 0', 'Chat 1', 'Chat 2', 'Chat 3']);
      await holdOver(tester, finger, cells[1]);
      inPlaces(tester, cells, ['Chat 1', 'Chat 0', 'Chat 2', 'Chat 3']);
      // Over the bar, the gap closes (without the category opening yet).
      await finger.moveTo(tester.getCenter(slots.at(1)));
      await tester.pump(const Duration(milliseconds: 200));
      expect(IconMotion.room.value, isNull);
      await finger.moveTo(const Offset(400, 120));
      await tester.pumpAndSettle();
      inPlaces(tester, cells, ['Chat 0', 'Chat 1', 'Chat 2', 'Chat 3']);
      await finger.up();
      await tester.pumpAndSettle();
      expect(phone(store), ['Chat 0', 'Chat 1', 'Chat 2', 'Chat 3']);
    });

    testWidgets('only in custom order', (tester) async {
      final (store, cells) = await chats(tester, sort: SortMode.name);
      final finger = await pickUp(tester, 'Chat 0');
      await holdOver(tester, finger, cells[2]);
      expect(IconMotion.room.value, isNull);
      inPlaces(tester, cells, ['Chat 0', 'Chat 1', 'Chat 2', 'Chat 3']);
      await finger.moveTo(const Offset(400, 120));
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      expect(store.sort, SortMode.name);
    });

    testWidgets('in an open folder', (tester) async {
      final (store, _) = await chats(tester);
      final folder = store.createFolder(
        'phone',
        name: 'Chats',
        apps: ['com.whatsapp0/.Main', 'com.whatsapp1/.Main', 'com.whatsapp2/.Main'],
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chats'));
      await tester.pumpAndSettle();
      List<String> inFolder() => [for (final a in store.folderApps(folder)) a.label];
      final cells = [for (var i = 0; i < 3; i++) tester.getCenter(find.text('Chat $i'))];
      final finger = await pickUp(tester, 'Chat 0');
      await holdOver(tester, finger, cells[2]);
      expect(IconMotion.room.value?.grid, 'folder:${folder.id}');
      inPlaces(tester, cells, ['Chat 1', 'Chat 2', 'Chat 0']);
      expect(inFolder(), ['Chat 0', 'Chat 1', 'Chat 2']);
      await finger.up();
      await tester.pumpAndSettle();
      expect(inFolder(), ['Chat 1', 'Chat 2', 'Chat 0']);
      expect(find.byType(FolderView), findsOneWidget); // still open
    });

    testWidgets('of another category, whose page it opened', (tester) async {
      final store = DrawerStore()..sort = SortMode.custom;
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      final finger = await pickUp(tester, 'WhatsApp');
      await finger.moveTo(tester.getCenter(slots.at(1))); // Internet
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      final chrome = tester.getCenter(find.text('Chrome')), firefox = tester.getCenter(find.text('Firefox'));
      await holdOver(tester, finger, firefox);
      expect(tester.getCenter(find.text('WhatsApp')), firefox); // in Firefox's place, faint
      expect(tester.getCenter(find.text('Chrome')), chrome);
      expect(tester.getCenter(find.text('Firefox')).dx, greaterThan(firefox.dx)); // moved over
      expect(store.categoryOf('com.whatsapp/.Main'), 'phone');
      await finger.moveTo(const Offset(400, 120));
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      expect([for (final i in store.items('internet')) i.label], ['Chrome', 'WhatsApp', 'Firefox']);
    });

    testWidgets('at once when Android is asked for no animations', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final (store, cells) = await chats(tester);
      final finger = await pickUp(tester, 'Chat 0');
      await finger.moveTo(cells[2]);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      inPlaces(tester, cells, ['Chat 1', 'Chat 2', 'Chat 0', 'Chat 3']);
      await finger.up();
      await tester.pump();
      expect(phone(store), ['Chat 1', 'Chat 2', 'Chat 0', 'Chat 3']);
    });
  });

  testWidgets('a category sorted by colour is in order at once, and stays so as icons load', (tester) async {
    // Kept from last time; the icons report the same colours when they load.
    iconColors['com.android.chrome/.Main'] = 0xFF2060FF; // blue
    iconColors['org.mozilla.firefox/.Main'] = 0xFFFF8000; // orange
    IconCache.instance.seedColors({for (final e in iconColors.entries) e.key: Color(e.value)});
    final store = DrawerStore()..sort = SortMode.color;
    List<String> internet() => [for (final i in store.items('internet')) i.label];

    await tester.pumpWidget(drawer(store));
    expect(internet(), ['Firefox', 'Chrome']); // by colour before any icon has loaded
    await tester.pumpAndSettle();
    expect(iconsAsked, containsAll(iconColors.keys)); // every icon is loaded in the background
    expect(internet(), ['Firefox', 'Chrome']);
  });

  testWidgets("a new language takes over at once, and Android is asked again for the apps' names", (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = [const Locale('en', 'US')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(drawer(DrawerStore()));
    await tester.pumpAndSettle();
    expect(find.text('Communication'), findsOneWidget);
    final before = appLists;
    tester.platformDispatcher.localesTestValue = [const Locale('de', 'DE')];
    await tester.pumpAndSettle();
    expect(find.text('Kommunikation'), findsOneWidget);
    expect(tr.cancel, 'Abbrechen');
    expect(appLists, before + 1);
  });

  group('in every language, on a phone', () {
    for (final locale in AppLocalizations.supportedLocales) {
      testWidgets('the App page, its menus, Settings and Appearance fit: ${locale.toLanguageTag()}', (
        tester,
      ) async {
        tester.platformDispatcher.localesTestValue = [locale];
        addTearDown(tester.platformDispatcher.clearLocalesTestValue);
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final t = lookupAppLocalizations(locale);
        final store = DrawerStore()..categoryLabels = true;
        await tester.pumpWidget(drawer(store));
        await tester.pumpAndSettle();
        expect(tr.localeName, t.localeName); // the app is in that language
        expect(find.text(t.categoryPhone), findsWidgets);
        Future<void> settle() => tester.pumpAndSettle();
        Future<void> tapAway() async {
          await tester.tapAt(const Offset(200, 40));
          await settle();
        }

        Future<void> goBack() async {
          await tester.tap(find.bySemanticsLabel(t.back).last);
          await settle();
        }

        // The quick menu, and an app's long-press popup.
        await tester.tap(find.text(t.categoryPhone).first);
        await settle();
        expect(find.text(t.categoryBar), findsOneWidget);
        await tapAway();
        await tester.longPress(find.text('WhatsApp'));
        await settle();
        expect(find.text(t.moveToCategory), findsOneWidget);
        await tapAway();

        // The ⋯ menu, a question it asks, and Hidden apps.
        Future<void> dots() async {
          await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
          await settle();
        }

        await dots();
        expect(find.text(t.addFolder), findsOneWidget);
        await tester.tap(find.text(t.reorderApps));
        await settle();
        expect(find.text(t.reorderQuestion), findsOneWidget);
        await tester.tap(find.text(t.cancel));
        await settle();
        await dots();
        await tester.tap(find.text(t.hiddenApps));
        await settle();
        expect(find.text(t.noHiddenTitle), findsOneWidget);
        await tapAway();

        // Settings, from top to bottom, and Appearance.
        await dots();
        await tester.tap(find.text(t.settings).last);
        await settle();
        await tester.tap(find.text(t.appearance));
        await settle();
        await reveal(tester, find.text(t.glassQualityFooter));
        await goBack();
        await reveal(tester, find.text(t.thirdPartyNotices));
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('tapping the title opens the quick menu', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Communication'));
    await tester.pumpAndSettle();
    for (final item in ['Add', 'Sorting', 'Category bar', 'Hidden apps', 'Settings']) {
      expect(find.text(item), findsOneWidget);
    }
    await tester.tap(find.text('Sorting'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('By usage'));
    await tester.pumpAndSettle();
    expect(store.sort, SortMode.usage);
    expect(find.text('Hidden apps'), findsNothing); // closed

    await tester.tap(find.text('Communication'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Folder'));
    await tester.pumpAndSettle();
    expect(find.text('This folder is empty'), findsOneWidget);
  });

  testWidgets('the quick menu moves the category bar, and closes without the title it opened from', (
    tester,
  ) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    // Bottom to a side and back puts the pages, and the title in them, in the tree anew: the
    // menu that is still closing was opened from a title that is gone by then.
    for (final to in [BarPosition.left, BarPosition.right, BarPosition.bottom, BarPosition.right]) {
      await tester.tap(find.text('Communication'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Category bar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(to.label));
      // While the menu closes, and after.
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorWidget), findsNothing);
      await tester.pumpAndSettle();
      expect(store.barPosition, to);
      expect(find.text('Category bar'), findsNothing); // closed
      expect(find.text('Communication'), findsOneWidget);
    }
  });

  testWidgets('the page is drawn as one picture of itself while something comes over it', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store, pictures: true));
    await tester.pumpAndSettle();
    bool picture() => tester
        .widget<SnapshotWidget>(
          find.descendant(of: find.byType(DrawerPage), matching: find.byType(SnapshotWidget)).first,
        )
        .controller
        .allowSnapshotting;
    Future<void> aMoment() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
    }

    expect(picture(), isFalse);
    // The ⋯ menu's sheet on its way up: the page under it is not drawn again for each of
    // its frames. At rest the page is itself again.
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await aMoment();
    expect(picture(), isTrue);
    // What changes the page meanwhile takes the picture anew, without a hitch.
    store.setSort(SortMode.usage);
    await aMoment();
    expect(picture(), isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(picture(), isFalse);
    expect(find.text('Add category'), findsOneWidget);
    // And on its way out.
    await tester.tapAt(const Offset(400, 20));
    await aMoment();
    expect(picture(), isTrue);
    await tester.pumpAndSettle();
    expect(picture(), isFalse);
    expect(find.text('Add category'), findsNothing);

    // The quick menu, the same.
    await tester.tap(find.text('Communication'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(picture(), isTrue);
    await tester.pumpAndSettle();
    expect(picture(), isFalse);
    // Closing it for another category bar position moves nothing of the page's own...
    await tester.tap(find.text('Category bar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Right'));
    await aMoment();
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(picture(), isFalse);
    expect(store.barPosition, BarPosition.right);

    // ...but while the pages slide to another category, the page is drawn as it moves,
    // whatever goes out over it.
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(400, 20));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(picture(), isTrue);
    await tester.tap(slots.at(1), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    await tester.pumpAndSettle();
    expect(picture(), isFalse);
  });

  testWidgets('the page opening under a dialog is drawn as it opens, not as a picture', (tester) async {
    // The first start: the question about the wallpaper comes up while the drawer opens.
    final store = DrawerStore()..askForWallpaper = true;
    await tester.pumpWidget(drawer(store, pictures: true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final page = tester.widget<SnapshotWidget>(
      find.descendant(of: find.byType(DrawerPage), matching: find.byType(SnapshotWidget)).first,
    );
    expect(find.text('Set up your wallpaper'), findsOneWidget);
    expect(page.controller.allowSnapshotting, isFalse);
    await tester.pumpAndSettle();
    expect(page.controller.allowSnapshotting, isFalse);
    await tester.tap(find.text('Not now'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(page.controller.allowSnapshotting, isTrue);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(page.controller.allowSnapshotting, isFalse);
  });

  testWidgets('a folder opens next to its icon', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    store.createFolder('phone', name: 'Chats', apps: ['com.whatsapp/.Main']);
    await tester.pumpAndSettle();
    final screen = tester.getSize(find.byType(Scaffold).first);
    final icon = tester.getCenter(find.text('Chats'));
    expect(icon.dx, lessThan(screen.width / 3)); // bottom left
    expect(icon.dy, greaterThan(screen.height / 2));

    Offset panel() =>
        tester.getCenter(find.descendant(of: find.byType(FolderView), matching: find.byType(Material)).first);
    await tester.tap(find.text('Chats'));
    await tester.pumpAndSettle();
    expect(panel().dx, lessThan(screen.width / 2 - 50));
    expect(panel().dy, greaterThan(screen.height / 2 + 20));
    await tester.tapAt(const Offset(780, 20)); // outside: closes
    await tester.pumpAndSettle();
    expect(find.byType(FolderView), findsNothing);
  });

  group('an app dragged out of an open folder', () {
    const whatsapp = 'com.whatsapp/.Main';
    const chrome = 'com.android.chrome/.Main';
    FolderRoute route(WidgetTester tester) =>
        ModalRoute.of(tester.element(find.byType(FolderView)))! as FolderRoute;
    Rect panel(WidgetTester tester) =>
        tester.getRect(find.descendant(of: find.byType(FolderView), matching: find.byType(MenuGlass)));

    /// Opens the folder called [folder], picks [app] up in it, and carries it out of the
    /// panel, the finger still down.
    Future<TestGesture> carryOut(WidgetTester tester, String folder, String app) async {
      await tester.tap(find.text(folder));
      await tester.pumpAndSettle();
      final finger = await tester.startGesture(tester.getCenter(find.text(app)));
      await tester.pump(const Duration(milliseconds: 600)); // a long press: the menu opens, held
      await tester.pumpAndSettle();
      await finger.moveBy(const Offset(0, -30)); // dragging: the menu closes
      await tester.pumpAndSettle();
      expect(route(tester).animation!.value, 1); // still in the panel: open
      final out = panel(tester);
      await finger.moveTo(Offset(out.center.dx, out.top - 40));
      await tester.pumpAndSettle();
      return finger;
    }

    testWidgets('closes it, and leaves it when dropped on the page', (tester) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      final folder = store.createFolder('phone', name: 'Chats', apps: [whatsapp]);
      await tester.pumpAndSettle();

      final finger = await carryOut(tester, 'Chats', 'WhatsApp');
      // Closed, though the finger is still down: it is still there, out of sight.
      expect(route(tester).animation!.value, 0);
      expect(route(tester).isActive, isTrue);
      expect(store.folderOf(whatsapp), folder);
      await finger.up();
      await tester.pumpAndSettle();
      expect(find.byType(FolderView), findsNothing);
      expect(store.folderOf(whatsapp), isNull);
      expect(store.categoryOf(whatsapp), 'phone');
      expect([for (final i in store.items('phone')) i.label], ['Chats', 'WhatsApp']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('in custom order, the icons on the page make room for it', (tester) async {
      final store = DrawerStore()..sort = SortMode.custom;
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      store.createFolder('internet', name: 'Browsers', apps: [chrome]);
      await tester.tap(slots.at(1));
      await tester.pumpAndSettle();
      List<String> internet() => [for (final i in store.items('internet')) i.label];
      expect(internet(), ['Browsers', 'Firefox']);

      final finger = await carryOut(tester, 'Browsers', 'Chrome');
      final firefox = tester.getCenter(find.text('Firefox'));
      await finger.moveTo(firefox);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(IconMotion.room.value?.grid, 'category:internet');
      expect(tester.getCenter(find.text('Firefox')).dx, greaterThan(firefox.dx)); // moved over
      await finger.up();
      await tester.pumpAndSettle();
      expect(store.folderOf(chrome), isNull);
      expect(internet(), ['Browsers', 'Chrome', 'Firefox']);
      expect(find.byType(FolderView), findsNothing);
    });

    testWidgets('held over another category in the bar, goes there when dropped on its page', (tester) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      store.createFolder('phone', name: 'Chats', apps: [whatsapp]);
      await tester.pumpAndSettle();

      final finger = await carryOut(tester, 'Chats', 'WhatsApp');
      await finger.moveTo(tester.getCenter(slots.at(1))); // Internet
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.text('Chrome'), findsOneWidget);
      await finger.moveTo(const Offset(400, 120));
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      expect(find.byType(FolderView), findsNothing);
      expect(store.folderOf(whatsapp), isNull);
      expect(store.categoryOf(whatsapp), 'internet');
    });

    testWidgets('moves to a category in the bar', (tester) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      store.createFolder('phone', name: 'Chats', apps: [whatsapp]);
      await tester.pumpAndSettle();

      var finger = await carryOut(tester, 'Chats', 'WhatsApp');
      await finger.moveTo(tester.getCenter(slots.at(1))); // Internet
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      expect(store.folderOf(whatsapp), isNull);
      expect(store.categoryOf(whatsapp), 'internet');

      // Onto its own folder's category, it only leaves the folder.
      store.addToFolder(store.folders.values.single.id, whatsapp);
      await tester.pumpAndSettle();
      finger = await carryOut(tester, 'Chats', 'WhatsApp');
      await finger.moveTo(tester.getCenter(slots.at(0))); // Communication
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      expect(store.folderOf(whatsapp), isNull);
      expect(store.categoryOf(whatsapp), 'phone');
    });

    testWidgets("onto an app, takes its place in custom order, and doesn't ask to switch to it", (
      tester,
    ) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      final folder = store.createFolder('internet', name: 'Browsers', apps: [chrome]);
      await tester.tap(slots.at(1)); // Internet
      await tester.pumpAndSettle();
      List<String> internet() => [for (final i in store.items('internet')) i.label];

      expect(store.sort, SortMode.name);
      var finger = await carryOut(tester, 'Browsers', 'Chrome');
      await finger.moveTo(tester.getCenter(find.text('Firefox')));
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      expect(find.byType(GlassDialog), findsNothing);
      expect(store.sort, SortMode.name);
      expect(store.folderOf(chrome), isNull);
      expect(internet(), ['Browsers', 'Chrome', 'Firefox']);

      store.addToFolder(folder.id, chrome);
      store.useCustomOrder();
      await tester.pumpAndSettle();
      finger = await carryOut(tester, 'Browsers', 'Chrome');
      await finger.moveTo(tester.getCenter(find.text('Firefox')));
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      expect(store.folderOf(chrome), isNull);
      expect(internet(), ['Browsers', 'Chrome', 'Firefox']); // in Firefox's place
    });

    testWidgets('stays in it when dropped back on the folder', (tester) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      final folder = store.createFolder('phone', name: 'Chats', apps: [whatsapp]);
      await tester.pumpAndSettle();

      final finger = await carryOut(tester, 'Chats', 'WhatsApp');
      // The folder's icon, under where the panel was: the closed panel lets the drop through.
      await finger.moveTo(tester.getCenter(find.byType(FolderIcon)));
      await tester.pumpAndSettle();
      // Over the folder, which grows to take it in: not over the panel.
      final swell = find.ancestor(of: find.byType(FolderIcon), matching: find.byType(SpringBuilder));
      expect(tester.widget<SpringBuilder>(swell.first).value, greaterThan(1));
      await finger.up();
      await tester.pumpAndSettle();
      expect(find.byType(FolderView), findsNothing);
      expect(store.folderOf(whatsapp), folder);
    });

    testWidgets('dragged and dropped inside the panel, leaves it open', (tester) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      final folder = store.createFolder('phone', name: 'Chats', apps: [whatsapp]);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chats'));
      await tester.pumpAndSettle();

      final finger = await tester.startGesture(tester.getCenter(find.text('WhatsApp')));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      await finger.moveBy(const Offset(0, -30));
      await tester.pumpAndSettle();
      expect(panel(tester).contains(tester.getCenter(find.text('WhatsApp').first)), isTrue);
      await finger.up();
      await tester.pumpAndSettle();
      expect(find.byType(FolderView), findsOneWidget);
      expect(route(tester).animation!.value, 1);
      expect(store.folderOf(whatsapp), folder);
      // Its barrier takes touches again: a tap outside closes it, and leaves the app in it.
      await tester.tapAt(const Offset(780, 20));
      await tester.pumpAndSettle();
      expect(find.byType(FolderView), findsNothing);
      expect(store.folderOf(whatsapp), folder);
    });

    testWidgets('Back while it is carried closes the folder and leaves the app in it', (tester) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      final folder = store.createFolder('phone', name: 'Chats', apps: [whatsapp]);
      await tester.pumpAndSettle();

      final finger = await carryOut(tester, 'Chats', 'WhatsApp');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(FolderView), findsNothing);
      await finger.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(store.folderOf(whatsapp), folder);
      expect(find.text('Communication'), findsOneWidget); // the drawer is still open
    });
  });

  testWidgets("a folder's icon is on Liquid Glass, unless Glass folders is turned off", (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    store.createFolder('phone', name: 'Chats', apps: ['com.whatsapp/.Main']);
    await tester.pumpAndSettle();
    final glass = find.descendant(of: find.byType(FolderIcon), matching: find.byType(Glass));
    expect(find.byType(FolderIcon), findsOneWidget);
    expect(glass, findsOneWidget);
    final size = tester.getSize(find.byType(FolderIcon));

    // Turned off in Appearance, under the Liquid Glass slider.
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Glass folders'));
    expect(store.appearance.glassFolders, isTrue);
    await tester.tap(find.text('Glass folders'));
    await tester.pumpAndSettle();
    expect(store.appearance.glassFolders, isFalse);
    await back(tester);
    await back(tester);
    // The same icon, as big, on a plain square.
    expect(find.byType(FolderIcon), findsOneWidget);
    expect(glass, findsNothing);
    expect(tester.getSize(find.byType(FolderIcon)), size);
    expect(find.text('Chats'), findsOneWidget);

    store.setAppearance(store.appearance.copyWith(glassFolders: true));
    await tester.pumpAndSettle();
    expect(glass, findsOneWidget);
  });

  testWidgets('the title bar sits right above the list and follows its height', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    double gap() =>
        tester.getTopLeft(find.text('WhatsApp')).dy - tester.getBottomLeft(find.text('Communication')).dy;
    expect(gap(), lessThan(90)); // directly above the icon (the label is under its 52 dp icon)
    final short = tester.getTopLeft(find.text('Communication')).dy;
    expect(short, greaterThan(300));

    // More apps: the list grows and the title moves up with it; a long list pins it at the top.
    store.setApps([
      for (var i = 0; i < 80; i++)
        AppInfo(component: 'com.whatsapp$i/.Main', package: 'com.whatsapp$i', label: 'Chat $i'),
    ]);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Communication')).dy, lessThan(20));

    // A short list again: the title is back down with it.
    store.setApps([AppInfo(component: 'com.whatsapp/.Main', package: 'com.whatsapp', label: 'WhatsApp')]);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Communication')).dy, greaterThan(300));

    // Move icons down off: at the top either way.
    store.setMoveIconsDown(false);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Communication')).dy, lessThan(20));
    expect(gap(), lessThan(90));
  });

  testWidgets('Settings: rows of every kind line up', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    // The line between two rows.
    GlassDivider lineBetween(String title, String next) {
      final from = tester.getBottomLeft(find.text(title)).dy, to = tester.getTopLeft(find.text(next)).dy;
      final lines = find.byType(GlassDivider).evaluate().where((e) {
        final at = tester.getCenter(find.byWidget(e.widget)).dy;
        return at > from && at < to;
      });
      return lines.single.widget as GlassDivider;
    }

    // Under a row with an icon it starts after the icon: under one that opens a page as
    // under one with a control.
    expect(lineBetween('Columns', 'Category bar position').indent, 56);
    expect(lineBetween('Appearance', 'Icon pack').indent, 56);

    // A title is the same text in every row, starting at the same place: one over a row of
    // choices as one beside a control.
    TextStyle style(String title) => tester.renderObject<RenderParagraph>(find.text(title)).text.style!;
    final choice = style('Category bar position'), control = style('Columns');
    expect(choice.fontSize, control.fontSize);
    expect(choice.fontWeight, control.fontWeight);
    expect(choice.letterSpacing, control.letterSpacing);
    expect(choice.color!.toARGB32(), control.color!.toARGB32());
    expect(
      tester.getTopLeft(find.text('Category bar position')).dx,
      tester.getTopLeft(find.text('Columns')).dx,
    );
  });

  testWidgets('Appearance: Dark, Tinted glass and the glass quality reach the App page', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    // Automatic, and the test's system is light: Android tones the wallpaper down for light.
    expect(store.appearance.mode, AppearanceMode.automatic);
    expect(windowLooks.last, {'background': const Appearance().windowColor(Brightness.light)});
    expect(tester.widget<Text>(find.text('WhatsApp')).style!.color, const Color(0xFF000000));

    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(store.appearance.mode, AppearanceMode.dark);
    expect(find.text('Automatic'), findsOneWidget);
    // The Liquid Glass slider, as iOS 27's: clear at the left, tinted at the right.
    final slider = find.byKey(const ValueKey('glass tint'));
    await reveal(tester, slider);
    expect(store.appearance.tint, tintRegular);
    await tester.drag(slider, const Offset(600, 0));
    await tester.pumpAndSettle();
    expect(store.appearance.tint, tintTinted);
    // The glass the app's widgets get.
    GlassLookScope look([Finder? at]) =>
        tester.element(at ?? slider).dependOnInheritedWidgetOfExactType<GlassLookScope>()!;
    expect(look().tint, tintTinted);
    // By its thumb, now at the right end: as on iOS, the track itself does not take a drag.
    final track = tester.getRect(slider);
    await tester.dragFrom(Offset(track.right - 22, track.center.dy), const Offset(-900, 0));
    await tester.pumpAndSettle();
    expect(store.appearance.tint, tintClear);
    expect(look().tint, tintClear);
    await reveal(tester, find.text('Fast'));
    await tester.tap(find.text('Fast'));
    await tester.pumpAndSettle();
    expect(store.appearance.level, GlassLevel.fast);
    expect(look(find.text('Fast')).level, GlassLevel.fast);

    // Back on the App page: white labels, and Android tones the wallpaper down for dark.
    await back(tester);
    await back(tester);
    expect(windowLooks.last, {'background': const Appearance().windowColor(Brightness.dark)});
    expect(tester.widget<Text>(find.text('WhatsApp')).style!.color, CupertinoColors.white);

    // Automatic again: follows the system.
    store.setAppearance(store.appearance.copyWith(mode: AppearanceMode.automatic));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.text('WhatsApp')).style!.color, const Color(0xFF000000));
  });

  testWidgets("Material You tints the app with the phone's colours instead of blue", (tester) async {
    // Android 12's own palette, as Kotlin sends it: ARGB in a signed 32 bit int.
    const light = Color(0xFF6750A4), dark = Color(0xFFD0BCFF);
    systemColors = {'light': light.toARGB32().toSigned(32), 'dark': dark.toARGB32().toSigned(32)};
    final store = DrawerStore()
      ..pictureAccent = (_) async => const Accent(Color(0xFF112233), Color(0xFF445566));
    // It is on unless turned off: the colours are looked up as the app starts (startUp).
    expect(store.appearance.materialYou, isTrue);
    await store.refreshAccent();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    GlassTabBar bar() => tester.widget<GlassTabBar>(find.byType(GlassTabBar));
    expect(store.accent, const Accent(light, dark));
    expect(bar().selectedIconColor, light);

    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    // It reaches the app's own colours, and the theme that the package's controls (and
    // Cupertino's) take their tint from.
    final row = tester.element(find.text('Material You'));
    expect(Palette.of(row).accent, light);
    expect(CupertinoTheme.of(row).primaryColor, light);
    // Switches take it too: they are iOS's green otherwise.
    GlassSwitch toggle() => tester.widget<GlassSwitch>(
      find.descendant(
        of: find.ancestor(of: find.text('Material You'), matching: find.byType(GlassListTile)),
        matching: find.byType(GlassSwitch),
      ),
    );
    expect(toggle().value, isTrue);
    expect(toggle().activeColor, light);
    // And sliders, which are blue otherwise.
    final slider = find.byKey(const ValueKey('glass tint'));
    await reveal(tester, slider);
    expect(tester.widget<GlassSlider>(slider).activeColor, light);
    // Back up to the switch. Turned off, the app is blue, and on again, in the phone's
    // colours.
    final page = find.descendant(of: find.byType(SettingsScaffold), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('Material You'), -200, scrollable: page);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Material You'));
    await tester.pumpAndSettle();
    expect(store.appearance.materialYou, isFalse);
    expect(store.accent, Accent.blue);
    expect(toggle().activeColor, isNull);
    expect(tester.widget<GlassSlider>(slider).activeColor, Accent.blue.light);
    await tester.tap(find.text('Material You'));
    await tester.pumpAndSettle();
    expect(store.accent, const Accent(light, dark));
    await back(tester);
    await back(tester);
    expect(bar().selectedIconColor, light);
    store.setAppearance(store.appearance.copyWith(mode: AppearanceMode.dark));
    await tester.pumpAndSettle();
    expect(bar().selectedIconColor, dark);
    expect(CupertinoTheme.of(tester.element(find.byType(GlassTabBar))).primaryColor, dark);
    store.setAppearance(store.appearance.copyWith(mode: AppearanceMode.light));

    // The palette changes with the wallpaper: looked up again when the app comes back.
    systemColors = {'light': 0xFF006E1C, 'dark': 0xFF78DC77};
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(bar().selectedIconColor, const Color(0xFF006E1C));

    // Before Android 12 there is only the wallpaper's main colour: a palette is made of it.
    systemColors = {'seed': const Color(0xFFB3261E).toARGB32().toSigned(32)};
    await store.refreshAccent();
    await tester.pumpAndSettle();
    final made = Accent.fromSeed(const Color(0xFFB3261E));
    expect(store.accent, made);
    expect(made.light, isNot(made.dark));
    expect(bar().selectedIconColor, made.light);

    // On Android 8.0 not even that: the colour of the picture of the wallpaper, if there is
    // one, and else blue.
    systemColors = {};
    await store.refreshAccent();
    await tester.pumpAndSettle();
    expect(store.accent, Accent.blue);
    store.setAppearance(store.appearance.withWallpaper('/data/drawer/wallpaper_1.jpg', null, 1));
    await tester.pumpAndSettle();
    expect(store.accent, const Accent(Color(0xFF112233), Color(0xFF445566)));
    expect(bar().selectedIconColor, const Color(0xFF112233));

    // Off: blue again.
    store.setAppearance(store.appearance.copyWith(materialYou: false));
    await tester.pumpAndSettle();
    expect(store.accent, Accent.blue);
    expect(bar().selectedIconColor, Accent.blue.light);
  });

  testWidgets("the open category's pill is a wash of the tint, in the bar at the bottom and at a side", (
    tester,
  ) async {
    const light = Color(0xFFFF9500), dark = Color(0xFFFFB340);
    systemColors = {'light': light.toARGB32().toSigned(32), 'dark': dark.toARGB32().toSigned(32)};
    final store = DrawerStore();
    await store.refreshAccent();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    Color pill() => tester.widget<GlassTabBar>(find.byType(GlassTabBar)).indicatorColor!;
    // See-through, so that the bar's glass shows in it, and the icon on it, in the tint
    // itself, stands out.
    expect(pill().withValues(alpha: 1), light);
    expect(pill().a, inInclusiveRange(0.15, 0.35));
    store.setAppearance(store.appearance.copyWith(mode: AppearanceMode.dark));
    await tester.pumpAndSettle();
    expect(pill().withValues(alpha: 1), dark);

    // At a side the pill is the bar's own: the one of the two that paints no glass.
    store.setBarPosition(BarPosition.right);
    await tester.pumpAndSettle();
    final resting = tester
        .widgetList<AnimatedGlassIndicator>(find.byType(AnimatedGlassIndicator))
        .where((i) => !i.paintGlass);
    expect(resting.single.indicatorColor.withValues(alpha: 1), dark);
    expect(resting.single.indicatorColor.a, inInclusiveRange(0.15, 0.4));
  });

  testWidgets('the drawer opens with an animation at the start, and back from an app it opened', (
    tester,
  ) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pump();
    // The start: the page fades in, its icons come up into place, the bar slides in.
    expect(pageOpacity(tester), 0);
    await tester.pump(const Duration(milliseconds: 150));
    expect(pageOpacity(tester), inExclusiveRange(0, 1));
    final rising = tester.getTopLeft(find.text('WhatsApp')).dy;
    final sliding = tester.getTopLeft(find.byType(GlassTabBar)).dy;
    await tester.pumpAndSettle();
    expect(pageOpacity(tester), 1);
    final icon = tester.getTopLeft(find.text('WhatsApp')).dy;
    final bar = tester.getTopLeft(find.byType(GlassTabBar)).dy;
    expect(rising, greaterThan(icon));
    expect(sliding, greaterThan(bar));

    // Left for Home and back: as it was, with no opening (Android shows its picture of the
    // drawer as it was first).
    await awayAndBack(tester);
    await shown(tester);
    await tester.pump();
    expect(drawn(tester), isTrue);
    expect(pageOpacity(tester), 1);
    expect(tester.getTopLeft(find.text('WhatsApp')).dy, icon);

    // Opening an app: the drawer takes itself off screen first, then opens the app.
    await tester.tap(find.text('WhatsApp'));
    expect(launched, isEmpty);
    await tester.pump();
    expect(drawn(tester), isFalse);
    expect(launched, ['com.whatsapp/.Main']);
    // Back from it, the drawer opens again, once its first frame is on screen.
    await awayAndBack(tester);
    expect(drawn(tester), isFalse);
    await shown(tester);
    await tester.pump();
    expect(drawn(tester), isTrue);
    expect(pageOpacity(tester), 0);
    await tester.pumpAndSettle();
    expect(pageOpacity(tester), 1);
    expect(tester.getTopLeft(find.text('WhatsApp')).dy, icon);

    // Should Android never tell, it opens a moment after it is back.
    await tester.tap(find.text('WhatsApp'));
    await tester.pump();
    await awayAndBack(tester);
    expect(drawn(tester), isFalse);
    await tester.pump(const Duration(milliseconds: 700));
    expect(drawn(tester), isTrue);
    await tester.pumpAndSettle();
    expect(pageOpacity(tester), 1);

    // An app that opens without covering the drawer (beside it, in a split screen): the
    // drawer comes back by itself.
    await tester.tap(find.text('WhatsApp'));
    await tester.pump();
    expect(drawn(tester), isFalse);
    await tester.pump(const Duration(milliseconds: 800));
    expect(drawn(tester), isTrue);
    await tester.pumpAndSettle();
    expect(pageOpacity(tester), 1);
  });

  testWidgets('choosing an icon pack loads the icons again from it', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    expect(iconPacksAsked.toSet(), {null}); // the apps' own icons

    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    store.launches['com.whatsapp/.Main'] = 3;
    await tester.tap(find.text('Icon pack'));
    await tester.pumpAndSettle();
    expect(find.text('Icon Pack Studio'), findsOneWidget);
    expect(find.text('System icons'), findsOneWidget);
    // At the top, a preview: the user's apps, the most launched first, then by name.
    final page = find.byType(IconPackPage);
    final preview = find.descendant(of: page, matching: find.byType(AppIcon));
    expect(
      [for (final e in preview.evaluate()) (e.widget as AppIcon).component],
      ['com.whatsapp/.Main', 'com.android.chrome/.Main', 'org.mozilla.firefox/.Main', 'com.termux/.Main'],
    );
    expect(find.bySemanticsLabel('Preview'), findsOneWidget);
    expect(tester.getRect(preview.first).bottom, lessThan(tester.getRect(find.text('System icons')).top));
    // At the drawer's size, and each asked of Android with the pack chosen then (none).
    expect(tester.getSize(preview.first), const Size.square(52));
    expect(
      iconsAskedWithPack.where((a) => a.$2 == null).map((a) => a.$1),
      containsAll([for (final e in preview.evaluate()) (e.widget as AppIcon).component]),
    );
    iconPacksAsked.clear();
    await tester.tap(find.text('Icon Pack Studio'));
    await tester.pumpAndSettle();
    expect(store.iconPack, 'ginlemon.iconpackstudio');
    expect(iconPacksAsked, isNotEmpty);
    expect(iconPacksAsked.toSet(), {'ginlemon.iconpackstudio'});
    expect(store.iconPackLabel, 'Icon Pack Studio');
    // The preview shows them in the new pack: each icon was asked of it.
    final askedOfPack = <String>{
      for (final (c, p) in iconsAskedWithPack)
        if (p == 'ginlemon.iconpackstudio') c,
    };
    expect(askedOfPack, containsAll([for (final e in preview.evaluate()) (e.widget as AppIcon).component]));
    store.setIconPack(null);
  });

  testWidgets('text on the wallpaper is light or dark as the picture behind it needs, as on iOS', (
    tester,
  ) async {
    // Bands from the top of the picture to its bottom.
    const dark = [0.02, 0.02, 0.02, 0.02], light = [0.9, 0.9, 0.9, 0.9], split = [0.9, 0.9, 0.02, 0.02];
    final store = DrawerStore()
      ..measureLight = (path) async => path.contains('dark')
          ? dark
          : path.contains('split')
          ? split
          : light;
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    Color? label() => tester.widget<Text>(find.text('WhatsApp')).style!.color;
    Color? title() => tester.widget<Text>(find.text('Communication')).style!.color;
    const black = Color(0xFF000000);
    // Light appearance, no picture: Android washes the wallpaper light, so dark text.
    expect(label(), black);

    // A dark picture: white text, though the appearance is light.
    store.setAppearance(store.appearance.withWallpaper('/x/dark.jpg', null, null));
    await tester.pumpAndSettle();
    expect(label(), CupertinoColors.white);
    expect(title(), CupertinoColors.white);
    // So is what is on see-through glass, which is in effect on the wallpaper; on tinted
    // glass, which has a colour of its own, it follows the appearance.
    Color? onGlass() => tester.widget<Icon>(find.byIcon(CupertinoIcons.ellipsis)).color;
    expect(onGlass(), CupertinoColors.white);
    store.setAppearance(store.appearance.copyWith(tint: tintTinted));
    await tester.pumpAndSettle();
    expect(onGlass(), black);
    expect(label(), CupertinoColors.white);
    store.setAppearance(store.appearance.copyWith(tint: tintRegular));
    await tester.pumpAndSettle();

    // Light at the top and dark at the bottom: white where the icons are, at the bottom...
    store.setAppearance(store.appearance.withWallpaper('/x/split.jpg', null, null));
    await tester.pumpAndSettle();
    expect(label(), CupertinoColors.white);
    expect(title(), CupertinoColors.white);
    // ...and black once they are at the top (Move icons down off).
    store.setMoveIconsDown(false);
    await tester.pumpAndSettle();
    expect(label(), black);
    expect(title(), black);
    store.setMoveIconsDown(true);

    // A light picture: dark text, in dark appearance too, unless its dim makes it dark.
    store.setAppearance(
      store.appearance
          .withWallpaper('/x/light.jpg', null, null)
          .copyWith(mode: AppearanceMode.dark, dimInDark: false),
    );
    await tester.pumpAndSettle();
    expect(label(), black);
    expect(title(), black);
  });

  testWidgets('Wallpaper: a chosen picture goes behind the glass, blurred when asked', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    Finder picture(String path) => find.byWidgetPredicate(
      (w) => w is Image && w.image is FileImage && (w.image as FileImage).file.path == path,
    );
    expect(find.byType(Image), findsNothing); // the real wallpaper shows: nothing is drawn

    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Choose a picture instead'));
    await tester.tap(find.text('Choose a picture instead'));
    await tester.pumpAndSettle();
    expect(store.appearance.wallpaper, '/data/drawer/wallpaper_1.jpg');
    expect(store.appearance.blurredWallpaper, '/data/drawer/blur_1.png');
    expect(store.appearance.blur, isFalse);
    expect(find.byTooltip('Remove picture'), findsOneWidget);

    // The strength is there with Blur off too, as on iOS, but greyed out: it cannot be moved.
    final strength = find.byKey(const ValueKey('blur strength'));
    await reveal(tester, strength);
    expect(tester.widget<GlassSlider>(strength).onChanged, isNull);
    final before = store.appearance.blurAmount;
    await tester.drag(strength, const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(store.appearance.blurAmount, before);
    expect(blurAmounts, isEmpty);

    // Blur on, then stronger: Android blurs the kept picture again, into a new file.
    await reveal(tester, find.text('Blur'));
    await tester.tap(find.text('Blur'));
    await tester.pumpAndSettle();
    expect(store.appearance.blur, isTrue);
    expect(tester.widget<GlassSlider>(strength).onChanged, isNotNull);
    await reveal(tester, strength);
    await tester.drag(strength, const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(blurAmounts, isNotEmpty);
    expect(store.appearance.blurAmount, blurAmounts.last);
    expect(store.appearance.blurredWallpaper, '/data/drawer/blur_2.png');

    // Behind the App page: the blurred picture, then the sharp one with Blur off.
    await back(tester);
    await back(tester);
    expect(picture('/data/drawer/blur_2.png'), findsOneWidget);
    store.setAppearance(store.appearance.copyWith(blur: false));
    await tester.pumpAndSettle();
    expect(picture('/data/drawer/blur_2.png'), findsNothing);
    expect(picture('/data/drawer/wallpaper_1.jpg'), findsOneWidget);

    // Removed: the real wallpaper again.
    store.setAppearance(store.appearance.withoutWallpaper());
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);
  });

  testWidgets("the App page's glass is the package's: read back together, or not at all without a picture", (
    tester,
  ) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    final bar = find.byType(GlassTabBar);
    GlassIconButton glass() => tester.widget<GlassIconButton>(find.byType(GlassIconButton).first);
    GlassTabBar tabs() => tester.widget<GlassTabBar>(bar);
    GlassQuality? themed() => GlassTheme.of(tester.element(bar)).data.light.quality;
    // The page's glass reads what is behind it together; the bar, which lies over the icons,
    // has a group of its own inside that, so it reads them once they are painted.
    Finder groupsOf(Finder glass) => find.ancestor(of: glass, matching: find.byType(GlassBackdropGroup));
    expect(groupsOf(bar), findsNWidgets(2));
    // The index strip beside the icons is in the bar's group, not one more of its own: the
    // two read the screen together.
    final strip = find.byKey(const ValueKey('index strip'));
    expect(strip, findsOneWidget);
    expect(groupsOf(strip), findsNWidgets(2));
    expect(tester.element(groupsOf(strip).first), same(tester.element(groupsOf(bar).first)));
    // Each grid is a group of its own too, for its folders' glass: begun inside what cuts the
    // grid off where it scrolls.
    final grids = find.byType(ItemGrid);
    expect(grids, findsWidgets);
    for (final grid in grids.evaluate()) {
      expect(
        find.descendant(of: find.byWidget(grid.widget), matching: find.byType(GlassBackdropGroup)),
        findsOneWidget,
      );
    }
    // No picture: the real wallpaper is outside Flutter. There is nothing to blur, so nothing
    // is read back, and the glass is not the one that samples what is behind it.
    expect(glass().settings!.blur, 0);
    expect(glass().settings!.frost, 0);
    expect(glass().quality, isNull);
    expect(tabs().settings!.blur, 0);
    expect(tabs().settings!.frost, 0);
    expect(tabs().quality, isNull);
    expect(themed(), GlassQuality.standard);

    // A picture: the package's iOS 27 glass as it comes, at its full quality.
    store.setAppearance(store.appearance.withWallpaper('/x/light.jpg', null, null));
    await tester.pumpAndSettle();
    expect(glass().settings, LiquidGlassSettings.ios27Light);
    expect(glass().quality, GlassQuality.premium);
    expect(tabs().settings, isNull); // the glass the package tuned for its bar
    expect(tabs().quality, GlassQuality.premium);
    expect(themed(), isNull); // each of the package's widgets at the quality it was made for

    // Fast: the package's shader-free glass, for all of its widgets.
    store.setAppearance(store.appearance.copyWith(level: GlassLevel.fast));
    await tester.pumpAndSettle();
    expect(glass().quality, isNull);
    expect(tabs().quality, isNull);
    expect(themed(), GlassQuality.minimal);
  });

  testWidgets('the category bar shares its length among all categories, and never scrolls', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    store.setCategoryLabels(true);
    await tester.pumpAndSettle();
    final bar = find.byType(GlassTabBar); // along the bottom
    final side = find.byType(SideBar); // at a side
    int open() => tester.widget<GlassTabBar>(bar).selectedIndex;

    /// The slots: one over each category, all the same size, one after the other along the
    /// bar ([of]) and inside it.
    void check(BarPosition position, Finder of) {
      final rects = [for (final e in slots.evaluate()) tester.getRect(find.byWidget(e.widget))];
      expect(rects, hasLength(store.categories.length));
      final around = tester.getRect(of).inflate(0.01);
      final horizontal = position == BarPosition.bottom;
      for (final (i, r) in rects.indexed) {
        expect(around.contains(r.topLeft) && around.contains(r.bottomRight), isTrue);
        expect(horizontal ? r.width : r.height, closeTo(horizontal ? rects[0].width : rects[0].height, 0.01));
        if (i > 0) {
          expect(
            horizontal ? r.left : r.top,
            closeTo(horizontal ? rects[i - 1].right : rects[i - 1].bottom, 0.01),
          );
        }
      }
      expect(find.ancestor(of: of, matching: find.byType(Scrollable)), findsNothing);
    }

    check(BarPosition.bottom, bar);
    expect(side, findsNothing);
    expect(tester.widget<GlassTabBar>(bar).tabs, hasLength(store.categories.length));
    expect(find.text('Utilities'), findsWidgets); // there is room for names
    final few = tester.getSize(slots.first).width;
    // The slots share all of the bar, inside the margins it keeps around itself.
    final whole = tester.widget<GlassTabBar>(bar);
    expect(
      few * store.categories.length,
      closeTo(tester.getSize(bar).width - 2 * whole.horizontalPadding, 0.01),
    );
    expect(tester.getSize(slots.first).height, whole.barHeight);

    for (var i = 0; i < 30; i++) {
      store.addCategory(label: 'Extra $i');
    }
    await tester.pumpAndSettle();
    check(BarPosition.bottom, bar);
    expect(tester.widget<GlassTabBar>(bar).tabs, hasLength(store.categories.length));
    expect(tester.getSize(slots.first).width, lessThan(few));
    // Too narrow for names: icons alone, and smaller.
    expect(find.text('Utilities'), findsNothing);
    expect(tester.widget<GlassTabBar>(bar).iconSize, lessThan(24));

    // Tapping a category opens it, and the bar's pill goes there.
    await tester.tap(slots.at(5));
    await tester.pumpAndSettle();
    expect(open(), 5);
    expect(store.lastCategory, store.categories[5].id);

    // Dragged along the bar, the pill opens the category it is let go over.
    final from = tester.getCenter(slots.at(5));
    final step = tester.getCenter(slots.at(6)).dx - from.dx;
    await tester.dragFrom(from, Offset(step * 3, 0));
    await tester.pumpAndSettle();
    expect(store.lastCategory, store.categories[8].id);
    expect(open(), 8);

    // On its way the lens opens each category it comes over, at once, before it is let go
    // of. The bar is not told so until then: it would put its lens there, away from the
    // finger.
    final slid = await tester.startGesture(tester.getCenter(slots.at(8)));
    Duration ms(int n) => Duration(milliseconds: n);
    await slid.moveBy(Offset(-step / 2, 0), timeStamp: ms(100));
    await slid.moveBy(Offset(-step / 2, 0), timeStamp: ms(200));
    await tester.pump(const Duration(milliseconds: 50));
    expect(store.lastCategory, store.categories[7].id);
    expect(open(), 8);
    await slid.moveBy(Offset(-step * 2, 0), timeStamp: ms(400));
    await tester.pump(const Duration(milliseconds: 50));
    expect(store.lastCategory, store.categories[5].id);
    await slid.moveBy(Offset(step, 0), timeStamp: ms(600));
    await tester.pump(const Duration(milliseconds: 50));
    expect(store.lastCategory, store.categories[6].id);
    // Let go of at rest (a flick carries the bar's lens one further).
    await slid.moveBy(Offset.zero, timeStamp: ms(1500));
    await slid.up(timeStamp: ms(1600));
    await tester.pumpAndSettle();
    expect(store.lastCategory, store.categories[6].id);
    expect(open(), 6);
    expect(find.text(store.categories[6].name), findsOneWidget); // its page's title
    // A finger that goes down the screen from the bar pulls the drawer, and opens nothing.
    final pulled = await tester.startGesture(tester.getCenter(slots.at(2)));
    await pulled.moveBy(const Offset(4, 30));
    await pulled.moveBy(Offset(step, 0));
    await tester.pump(const Duration(milliseconds: 50));
    expect(store.lastCategory, store.categories[6].id);
    await pulled.moveBy(const Offset(0, -30));
    await pulled.up();
    await tester.pumpAndSettle();
    await tester.tap(slots.at(8));
    await tester.pumpAndSettle();
    expect(open(), 8);

    // A long press opens the category's menu.
    await tester.longPress(slots.at(2));
    await tester.pumpAndSettle();
    expect(find.text('Remove "Utilities" category'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    store.setLastCategory(store.categories[8].id);

    // At a side the bar is the app's own, a strip of glass with a lens of its own. Its
    // categories share the height there is, so that all of them are on screen.
    store.setBarPosition(BarPosition.left);
    await tester.pumpAndSettle();
    expect(bar, findsNothing);
    final strip = find.descendant(of: side, matching: find.byType(Glass));
    SideBarState lens() => tester.state<SideBarState>(side);
    check(BarPosition.left, strip);
    final screen = tester.getSize(find.byType(Scaffold).first);
    expect(tester.getRect(slots.first).top, greaterThanOrEqualTo(0));
    expect(tester.getRect(slots.last).bottom, lessThanOrEqualTo(screen.height));
    expect(tester.getSize(slots.first).height, lessThan(30));
    expect(tester.getCenter(slots.first).dx, lessThan(screen.width / 4));
    // The pill is on the open category.
    final marked = store.categories.indexWhere((c) => c.id == tester.widget<SideBar>(side).current);
    expect(lens().position, marked);
    store.setBarPosition(BarPosition.right);
    await tester.pumpAndSettle();
    check(BarPosition.right, strip);
    expect(tester.getCenter(slots.first).dx, greaterThan(screen.width * 3 / 4));

    // With a few categories it is as long as they need, at the bottom, near the thumb.
    for (final c in store.categories.sublist(6)) {
      store.removeCategory(c.id);
    }
    await tester.pumpAndSettle();
    check(BarPosition.right, strip);
    expect(tester.getSize(slots.first).height, 60);
    expect(tester.getRect(slots.last).bottom, greaterThan(screen.height - 40));
    expect(tester.getCenter(slots.first).dx, greaterThan(screen.width * 3 / 4));
    expect(find.text('Utilities'), findsWidgets); // and there is room for names

    // A finger on a category lifts the lens, which goes under it; the category opens when the
    // finger lets go, and the lens rests there as the pill.
    final atRest = tester.getRect(strip);
    final pill = find.byWidgetPredicate((w) => w is AnimatedGlassIndicator && !w.paintGlass);
    final glass = find.byWidgetPredicate((w) => w is AnimatedGlassIndicator && w.paintGlass);
    final pillAtRest = tester.getSize(pill);
    expect(glass, findsNothing);
    final finger = await tester.startGesture(tester.getCenter(slots.at(1)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(lens().lift, 1);
    expect(lens().position, closeTo(1, 0.05));
    expect(store.lastCategory, isNot('internet'));
    // As the package's bar along the bottom does: the bar is a little bigger under the
    // finger, about its middle, and the lens bigger than the pill, standing out past the
    // bar's edges.
    expect(lens().swell, closeTo(1.04, 0.01));
    final swollen = tester.getRect(strip);
    expect(swollen.width, closeTo(atRest.width * 1.04, 0.6));
    expect(swollen.center.dx, closeTo(atRest.center.dx, 0.01));
    expect(swollen.center.dy, closeTo(atRest.center.dy, 0.01));
    final lifted = tester.getRect(glass);
    expect(lifted.width, greaterThan(pillAtRest.width + 10));
    expect(lifted.height, greaterThan(pillAtRest.height + 10));
    expect(lifted.left, lessThan(swollen.left));
    expect(lifted.right, greaterThan(swollen.right));
    await finger.up();
    await tester.pumpAndSettle();
    expect(store.lastCategory, 'internet');
    expect(lens().lift, 0);
    expect(lens().position, closeTo(1, 0.01));
    expect(lens().swell, 1);
    expect(tester.getRect(strip), atRest);
    expect(find.text('Chrome'), findsOneWidget);

    // Carried along the bar, the lens opens the category it is let go over.
    final top = tester.getCenter(slots.at(1));
    await tester.dragFrom(top, Offset(0, tester.getCenter(slots.at(2)).dy - top.dy));
    await tester.pumpAndSettle();
    expect(store.lastCategory, 'utility');
    expect(lens().position, closeTo(2, 0.01));

    // It keeps up with a finger that keeps moving, which tells where it is more than once a
    // frame: by the time the finger is over the fourth category, so is the lens. On its way
    // it opens each category it comes over, at once, before it is let go of.
    final carried = await tester.startGesture(tester.getCenter(slots.at(0)));
    final way = tester.getCenter(slots.at(3)).dy - tester.getCenter(slots.at(0)).dy;
    final opened = <String?>[];
    for (var i = 0; i < 60; i++) {
      await carried.moveBy(Offset(0, way / 120));
      await carried.moveBy(Offset(0, way / 120));
      await tester.pump(const Duration(milliseconds: 8));
      if (opened.isEmpty || opened.last != store.lastCategory) opened.add(store.lastCategory);
    }
    expect(lens().position, greaterThan(2.6));
    // From the third, which was open: the first, once the finger moved along the bar on
    // it, and then each of the next as the lens came over it.
    expect(opened, ['utility', for (final c in store.categories.take(4)) c.id]);
    expect(find.text(store.categories[3].name), findsWidgets);
    await carried.up();
    await tester.pumpAndSettle();
    expect(store.lastCategory, store.categories[3].id);
    expect(lens().position, closeTo(3, 0.01));
    expect(lens().lift, 0);
    await tester.tap(slots.at(2));
    await tester.pumpAndSettle();
    expect(store.lastCategory, 'utility');

    // While a finger is on the bar, another category is opened by a swipe between pages
    // (with another finger). As on the bar along the bottom: the lens stays under the
    // finger, which opens nothing by staying or by letting go, and springs to the open
    // category when the finger lets go.
    expect(store.lastCategory, 'utility');
    final held = await tester.startGesture(tester.getCenter(slots.at(0)));
    await tester.pump(const Duration(milliseconds: 50));
    await held.moveBy(const Offset(0, 14)); // it holds the lens, on the first category
    await tester.pump(const Duration(milliseconds: 50));
    expect(store.lastCategory, store.categories[0].id);
    await tester.pump(const Duration(milliseconds: 400)); // its page is there
    await tester.fling(find.byType(PageView), const Offset(-500, 0), 4000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(store.lastCategory, store.categories[1].id);
    expect(lens().position, lessThan(0.4));
    expect(lens().lift, 1); // still held
    await held.moveBy(const Offset(0, 4)); // a finger is never quite still
    await tester.pump(const Duration(milliseconds: 100));
    expect(store.lastCategory, store.categories[1].id);
    expect(lens().position, lessThan(0.4));
    await held.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(lens().lift, greaterThan(0)); // it goes there as the lens
    await tester.pumpAndSettle();
    expect(store.lastCategory, store.categories[1].id);
    expect(lens().position, closeTo(1, 0.01));
    expect(lens().lift, 0);
    expect(find.text('Remove "Communication" category'), findsNothing); // no menu either
    // So for a finger that has not moved: it is not a tap on its category any more.
    final still = await tester.startGesture(tester.getCenter(slots.at(3)));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.fling(find.byType(PageView), const Offset(-500, 0), 4000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(store.lastCategory, 'utility');
    await still.up();
    await tester.pumpAndSettle();
    expect(store.lastCategory, 'utility');
    expect(lens().position, closeTo(2, 0.01));
    expect(find.textContaining('Remove "'), findsNothing);
    // A finger that goes on along the bar after that opens what it comes over.
    final again = await tester.startGesture(tester.getCenter(slots.at(0)));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.fling(find.byType(PageView), const Offset(500, 0), 4000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(store.lastCategory, 'internet');
    expect(lens().position, lessThan(0.4));
    await again.moveBy(Offset(0, tester.getCenter(slots.at(1)).dy - tester.getCenter(slots.at(0)).dy));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(store.lastCategory, 'internet');
    expect(lens().position, closeTo(1, 0.1));
    await again.moveBy(Offset(0, tester.getCenter(slots.at(1)).dy - tester.getCenter(slots.at(0)).dy));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(store.lastCategory, 'utility');
    expect(lens().position, closeTo(2, 0.1));
    await again.up();
    await tester.pumpAndSettle();
    expect(store.lastCategory, 'utility');
    expect(lens().position, closeTo(2, 0.01));
    await tester.tap(slots.at(2));
    await tester.pumpAndSettle();
    expect(store.lastCategory, 'utility');

    // A finger held still on a category opens its menu, and opens no category.
    await tester.longPress(slots.at(0));
    await tester.pumpAndSettle();
    expect(find.text('Remove "Communication" category'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(store.lastCategory, 'utility');
    expect(lens().position, closeTo(2, 0.01));
    expect(lens().lift, 0);

    // A swipe between pages takes the pill to the category swiped to. It goes there as the
    // lens, lifted off the bar with no finger on it, as the package's bar has it, and is
    // the pill again once there.
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    var up = 0.0;
    for (var i = 0; i < 12 && lens().position < 2.9; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (lens().lift > up) up = lens().lift;
    }
    expect(up, greaterThan(0.5));
    expect(find.byWidgetPredicate((w) => w is AnimatedGlassIndicator && w.paintGlass), findsOneWidget);
    await tester.pumpAndSettle();
    expect(store.lastCategory, store.categories[3].id);
    expect(lens().position, closeTo(3, 0.01));
    expect(lens().lift, 0);

    // On a short screen they share the height there is.
    tester.view.physicalSize = const Size(800, 300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();
    check(BarPosition.right, strip);
    expect(tester.getSize(slots.first).height, lessThan(60));
    expect(tester.getRect(slots.first).top, greaterThanOrEqualTo(0));
  });

  testWidgets('the bar lights up under a finger, at a side as along the bottom', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    // The package's light (GlassGlow), whose layer says whether a finger is on it.
    Finder light(Finder bar) => find.descendant(
      of: bar,
      matching: find.byWidgetPredicate((w) => w.runtimeType.toString() == 'GlassGlowLayer'),
    );
    bool lit(Finder bar) =>
        light(bar).evaluate().any((e) => ((e as StatefulElement).state as dynamic).dragging as bool);

    for (final position in [BarPosition.bottom, BarPosition.right]) {
      store.setBarPosition(position);
      await tester.pumpAndSettle();
      final bar = position == BarPosition.bottom ? find.byType(GlassTabBar) : find.byType(SideBar);
      expect(light(bar), findsWidgets);
      expect(lit(bar), isFalse);
      final finger = await tester.startGesture(tester.getCenter(slots.at(2)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(lit(bar), isTrue, reason: '$position');
      await finger.up();
      await tester.pumpAndSettle();
      expect(lit(bar), isFalse);
      // The touch was still the bar's.
      expect(store.lastCategory, store.categories[2].id);
      await tester.tap(slots.at(0));
      await tester.pumpAndSettle();
    }
    // At a side, it is kept to the strip of glass: as big as that, and in its place.
    final side = light(find.byType(SideBar)).first;
    final strip = find.descendant(of: find.byType(SideBar), matching: find.byType(Glass)).first;
    expect(tester.getRect(side), tester.getRect(strip));
  });

  testWidgets('swiping between pages moves the bar to the category swiped to', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    int open() => tester.widget<GlassTabBar>(find.byType(GlassTabBar)).selectedIndex;
    expect(open(), 0);

    final width = tester.getSize(find.byType(PageView)).width;
    final finger = await tester.startGesture(tester.getCenter(find.byType(PageView)));
    for (var i = 0; i < 12; i++) {
      await finger.moveBy(Offset(-width * 0.6 / 12, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    // Past half way: the next page is the open one, and the bar says so.
    expect(store.lastCategory, store.categories[1].id);
    expect(open(), 1);

    await finger.up();
    await tester.pumpAndSettle();
    expect(open(), 1);
  });

  testWidgets('category names show in the bar only when turned on', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    expect(find.text('Utilities'), findsNothing); // on Communication, labels off
    store.setCategoryLabels(true);
    await tester.pumpAndSettle();
    expect(find.text('Utilities'), findsWidgets);
  });

  testWidgets('menu changes sorting and opens category editing', (tester) async {
    // A phone's screen (1080 x 2340 pixels).
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await tester.pumpAndSettle();
    expect(find.text('Add category'), findsOneWidget);
    // Add folder and Add category come first, side by side.
    final sorting = tester.getTopLeft(find.text('SORTING')).dy;
    final addFolder = tester.getCenter(find.text('Add folder'));
    final addCategory = tester.getCenter(find.text('Add category'));
    expect(addFolder.dy, lessThan(sorting));
    // On one line each (a long one a little smaller), level with each other.
    expect(addFolder.dy, moreOrLessEquals(addCategory.dy, epsilon: 1));
    expect(addFolder.dx, lessThan(addCategory.dx));
    await tester.tap(find.text('Install time'));
    await tester.pumpAndSettle();
    expect(store.sort, SortMode.install);
    // Compact: the layout options are in Settings, not here.
    expect(find.text('Gesture support'), findsNothing);
    expect(find.text('Import from Smart Launcher'), findsNothing);
    // Under half the screen, and at its bottom, within reach of the thumb.
    final screen = tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final sheet = tester.getRect(find.byType(SheetBody));
    expect(sheet.height, lessThan(screen / 2));
    expect(sheet.bottom, greaterThan(screen - 40));

    await tester.tap(find.text('Edit categories'));
    await tester.pumpAndSettle();
    expect(find.text('Edit categories'), findsOneWidget); // the page's title
    expect(find.bySemanticsLabel('Add category'), findsOneWidget);
    expect(find.text('Utilities'), findsOneWidget);
  });

  testWidgets('hiding an app from its popup, then bringing it back from Hidden apps', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('WhatsApp'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hide'));
    await tester.pumpAndSettle();
    expect(store.hiddenApps.map((a) => a.label), ['WhatsApp']);
    expect(find.text('WhatsApp'), findsNothing);
    // A glass toast, at the top.
    final message = find.text('WhatsApp hidden. Find it in Menu › Hidden apps.');
    expect(message, findsOneWidget);
    expect(tester.getTopLeft(message).dy, lessThan(200));
    // In the app's text style, not Flutter's yellow-underlined fallback for text without one.
    expect(DefaultTextStyle.of(tester.element(message)).style.decoration, isNot(TextDecoration.underline));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(message, findsNothing);

    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hidden apps'));
    await tester.pumpAndSettle();
    expect(find.text('WhatsApp'), findsOneWidget);
    await tester.tap(find.text('Make visible'));
    await tester.pumpAndSettle();
    expect(store.hiddenApps, isEmpty);
    expect(find.text('No hidden apps'), findsOneWidget);
  });

  testWidgets('renaming a folder in a glass dialog', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    final folder = store.createFolder('phone', name: 'Chats', apps: ['com.whatsapp/.Main']);
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Chats'));
    await tester.pumpAndSettle();
    expect(find.text('1 app'), findsOneWidget);
    expect(find.text('Remove folder'), findsOneWidget);
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    expect(find.byType(GlassDialog), findsOneWidget);
    expect(find.text('Folder name'), findsOneWidget);
    await tester.enterText(
      find.descendant(of: find.byType(GlassDialog), matching: find.byType(EditableText)),
      'Talk',
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(store.folders[folder.id]!.name, 'Talk');
    expect(find.byType(GlassDialog), findsNothing);
    expect(find.text('Talk'), findsOneWidget);

    // Cancel keeps the name.
    await tester.longPress(find.text('Talk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(store.folders[folder.id]!.name, 'Talk');
  });

  testWidgets('removing an empty category asks first, in a glass dialog', (tester) async {
    final store = DrawerStore();
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    final id = store.addCategory(label: 'Empty').id;
    final before = store.categories.length;
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit categories'));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Empty'));
    await tester.tap(find.text('Empty'));
    await tester.pumpAndSettle();
    expect(find.text('0 items'), findsWidgets);
    await tester.tap(find.text('Remove "Empty" category'));
    await tester.pumpAndSettle();
    expect(find.text('Remove "Empty" category?'), findsOneWidget);
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(store.category(id), isNull);
    expect(store.categories.length, before - 1);
    expect(find.text('Empty'), findsNothing);
  });

  group('leaving the drawer, and back: its apps, with nothing open over them', () {
    Future<DrawerStore> start(WidgetTester tester) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      store.createFolder('phone', name: 'Chats', apps: ['com.whatsapp/.Main']);
      await tester.pumpAndSettle();
      return store;
    }

    /// Home, and back: as the user leaves, then in the background, then on screen again.
    Future<void> homeAndBack(WidgetTester tester) async {
      await left(tester);
      await tester.pump();
      await awayAndBack(tester);
      await shown(tester);
      await tester.pumpAndSettle();
    }

    void onTheApps(WidgetTester tester, String category) {
      expect(find.byType(FolderView), findsNothing);
      expect(find.byType(SettingsScaffold, skipOffstage: false), findsNothing);
      expect(find.byType(GlassModalSheet), findsNothing);
      expect(find.byType(GlassDialog), findsNothing);
      expect(find.byType(SearchField), findsNothing);
      expect(find.text('Rename'), findsNothing);
      expect(find.byType(GlassTabBar), findsOneWidget);
      expect(find.text(category), findsOneWidget);
    }

    testWidgets('a folder, Settings, the ⋯ menu, a popup, a dialog', (tester) async {
      final store = await start(tester);

      await tester.tap(find.text('Chats'));
      await tester.pumpAndSettle();
      expect(find.byType(FolderView), findsOneWidget);
      await homeAndBack(tester);
      onTheApps(tester, 'Communication');

      await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      expect(
        find.byType(SettingsScaffold, skipOffstage: false),
        findsNWidgets(2),
      ); // Settings, under Appearance
      await homeAndBack(tester);
      onTheApps(tester, 'Communication');

      // Telling Android's leaving is enough: what it keeps of the drawer then is of its apps.
      await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
      await tester.pumpAndSettle();
      expect(find.text('Hidden apps'), findsOneWidget);
      await left(tester);
      await tester.pump();
      onTheApps(tester, 'Communication');
      expect(find.text('Hidden apps'), findsNothing);
      // The screen turned off: told once the drawer is out of sight.
      await tester.longPress(find.text('Chats'));
      await tester.pumpAndSettle();
      expect(find.text('Rename'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await left(tester);
      await awayAndBack(tester);
      await tester.pumpAndSettle();
      onTheApps(tester, 'Communication');

      // A menu still held open under the finger: closed for good, not let go of into a popup.
      final finger = await tester.startGesture(tester.getCenter(find.text('Chats')));
      await tester.pump(const Duration(milliseconds: 600)); // a long press
      await tester.pumpAndSettle();
      expect(find.text('Rename'), findsOneWidget);
      await left(tester);
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      onTheApps(tester, 'Communication');

      // A dialog that was waited for is answered as if cancelled.
      await tester.longPress(find.text('Chats'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      expect(find.byType(GlassDialog), findsOneWidget);
      await homeAndBack(tester);
      onTheApps(tester, 'Communication');
      expect(store.folders.values.single.name, 'Chats');

      // Everything still opens again.
      await tester.tap(find.text('Chats'));
      await tester.pumpAndSettle();
      expect(find.byType(FolderView), findsOneWidget);
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.byType(FolderView), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('search and the apps under a letter close, on the category that was open', (tester) async {
      await start(tester);
      await tester.tap(slots.at(1));
      await tester.pumpAndSettle();
      expect(find.text('Internet'), findsOneWidget);

      await tester.tap(find.byIcon(CupertinoIcons.search));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), 'chr');
      await tester.pumpAndSettle();
      await homeAndBack(tester);
      onTheApps(tester, 'Internet');
      // Opened again, it is empty.
      await tester.tap(find.byIcon(CupertinoIcons.search));
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, '');
      expect(find.text('Chrome'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Cancel'));
      await tester.pumpAndSettle();

      final strip = find.byKey(const ValueKey('index strip'));
      await tester.tap(find.descendant(of: strip, matching: find.text('C')));
      await tester.pumpAndSettle();
      expect(find.text('Internet'), findsNothing);
      await homeAndBack(tester);
      onTheApps(tester, 'Internet');
      expect(tester.widget<GlassTabBar>(find.byType(GlassTabBar)).selectedIndex, 1);
    });

    testWidgets('not for a file picker it opened: its answer goes to Settings, still open', (tester) async {
      final store = await start(tester);
      await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Import backup'));
      picking = Completer();
      await tester.tap(find.text('Import backup'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pick backup'));
      await tester.pumpAndSettle();

      // Android's file picker is in front meanwhile: the drawer is in the background, and not
      // told it was left (MainActivity.startedHere).
      await awayAndBack(tester);
      await shown(tester);
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScaffold), findsOneWidget);
      picking!.complete(
        (DrawerStore()
              ..setApps([
                const AppInfo(component: 'com.whatsapp/.Main', package: 'com.whatsapp', label: 'WhatsApp'),
              ])
              ..setColumns(5))
            .exportBackup(),
      );
      await tester.pumpAndSettle();
      expect(store.columns, 5);
      expect(find.text('Backup imported'), findsOneWidget);
      expect(find.byType(SettingsScaffold), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Answered, leaving closes Settings again.
      await homeAndBack(tester);
      onTheApps(tester, 'Communication');
    });
  });

  group('capturing the wallpaper', () {
    Future<DrawerStore> appearancePage(WidgetTester tester) async {
      final store = DrawerStore();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Capture'));
      return store;
    }

    testWidgets('Capture keeps the picture, its blurred copy and the wallpaper id', (tester) async {
      capture = {'wallpaper': '/data/drawer/wallpaper_2.jpg', 'blurred': '/data/drawer/blur_3.png', 'id': 12};
      final store = await appearancePage(tester);
      await tester.tap(find.text('Capture'));
      await tester.pumpAndSettle();
      expect(captures, 1);
      expect(store.appearance.wallpaper, '/data/drawer/wallpaper_2.jpg');
      expect(store.appearance.blurredWallpaper, '/data/drawer/blur_3.png');
      expect(store.appearance.wallpaperId, 12);
      expect(find.text('Wallpaper captured'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('saying no to Android changes nothing; a failure says so', (tester) async {
      final store = await appearancePage(tester);
      await tester.tap(find.text('Capture'));
      await tester.pumpAndSettle();
      expect(captures, 1);
      expect(store.appearance.wallpaper, isNull);

      capture = PlatformException(code: 'failed', message: 'Couldn’t capture the wallpaper. Try again.');
      await tester.tap(find.text('Capture'));
      await tester.pumpAndSettle();
      expect(store.appearance.wallpaper, isNull);
      expect(find.text('Couldn’t capture the wallpaper. Try again.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    DrawerStore captured() => DrawerStore()
      ..appearance = const Appearance(
        wallpaper: '/data/drawer/wallpaper_1.jpg',
        blurredWallpaper: '/data/drawer/blur_1.png',
        wallpaperId: 12,
      );

    Future<void> resume(WidgetTester tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
    }

    testWidgets('a new wallpaper: asks to capture it, once', (tester) async {
      wallpaperNow = 12;
      final store = captured();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      expect(find.text('Your wallpaper changed'), findsNothing); // the same wallpaper

      // Changed while the drawer was away: asked when it comes back.
      wallpaperNow = 13;
      await resume(tester);
      expect(find.text('Your wallpaper changed'), findsOneWidget);
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(captures, 0);
      await resume(tester);
      expect(find.text('Your wallpaper changed'), findsNothing); // asked once for this one

      // Another one: asked again; Capture takes the new picture.
      wallpaperNow = 14;
      capture = {'wallpaper': '/data/drawer/wallpaper_3.jpg', 'blurred': '/data/drawer/blur_4.png', 'id': 14};
      await resume(tester);
      await tester.tap(find.text('Capture'));
      await tester.pumpAndSettle();
      expect(captures, 1);
      expect(store.appearance.wallpaper, '/data/drawer/wallpaper_3.jpg');
      expect(store.appearance.wallpaperId, 14);
      await resume(tester);
      expect(find.text('Your wallpaper changed'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets("asked at start too; Don't ask again turns the question off", (tester) async {
      wallpaperNow = 13;
      final store = captured();
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      expect(find.text('Your wallpaper changed'), findsOneWidget);
      await tester.tap(find.text("Don't ask again"));
      await tester.pumpAndSettle();
      expect(store.appearance.askOnWallpaperChange, isFalse);
      wallpaperNow = 14;
      await resume(tester);
      expect(find.text('Your wallpaper changed'), findsNothing);
    });

    testWidgets('the first start asks for a picture of the wallpaper, once', (tester) async {
      capture = {'wallpaper': '/data/drawer/wallpaper_2.jpg', 'blurred': '/data/drawer/blur_3.png', 'id': 12};
      // A store that was loaded with nothing saved, as at the first start.
      final store = DrawerStore()..askForWallpaper = true;
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      expect(find.text('Set up your wallpaper'), findsOneWidget);
      expect(store.askForWallpaper, isFalse); // asked: not again
      await tester.tap(find.text('Capture'));
      await tester.pumpAndSettle();
      expect(captures, 1);
      expect(store.appearance.wallpaper, '/data/drawer/wallpaper_2.jpg');
      expect(store.appearance.wallpaperId, 12);
      expect(find.text('Set up your wallpaper'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('at the first start a picture can be chosen instead, or neither', (tester) async {
      var store = DrawerStore()..askForWallpaper = true;
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose a picture'));
      await tester.pumpAndSettle();
      expect(captures, 0);
      expect(store.appearance.wallpaper, '/data/drawer/wallpaper_1.jpg');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      store = DrawerStore()..askForWallpaper = true;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(drawer(store));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(captures, 0);
      expect(store.appearance.wallpaper, isNull);
      expect(store.askForWallpaper, isFalse);
      // Not asked when it comes back, either.
      await resume(tester);
      expect(find.text('Set up your wallpaper'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('never asked without a picture of the wallpaper', (tester) async {
      wallpaperNow = 13;
      await tester.pumpWidget(drawer(DrawerStore()));
      await tester.pumpAndSettle();
      await resume(tester);
      expect(find.text('Your wallpaper changed'), findsNothing);
    });
  });

  testWidgets('what is said only once stays open when the user leaves, and is answered after', (
    tester,
  ) async {
    // The crash report, then the first start's offer of a picture of the wallpaper.
    crash = 'SM-S9280, Android 17 (SDK 37), thread main\njava.lang.RuntimeException: boom';
    capture = {'wallpaper': '/data/drawer/wallpaper_2.jpg', 'blurred': '/data/drawer/blur_3.png', 'id': 12};
    final store = DrawerStore()..askForWallpaper = true;
    await tester.pumpWidget(drawer(store));
    await tester.pumpAndSettle();
    expect(find.text('Drawer stopped last time'), findsOneWidget);
    await left(tester);
    await awayAndBack(tester);
    await shown(tester);
    await tester.pumpAndSettle();
    expect(find.text('Drawer stopped last time'), findsOneWidget);
    expect(find.text('Set up your wallpaper'), findsNothing); // not over it, nor lost under it
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Left to take a screenshot to choose: the offer is there after.
    expect(find.text('Set up your wallpaper'), findsOneWidget);
    await left(tester);
    await awayAndBack(tester);
    await shown(tester);
    await tester.pumpAndSettle();
    expect(find.text('Set up your wallpaper'), findsOneWidget);
    await tester.tap(find.text('Capture'));
    await tester.pumpAndSettle();
    expect(store.appearance.wallpaper, '/data/drawer/wallpaper_2.jpg');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Answered, leaving closes what is open again.
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await tester.pumpAndSettle();
    await left(tester);
    await tester.pumpAndSettle();
    expect(find.text('Hidden apps'), findsNothing);
  });

  testWidgets('a crash last time is shown at the next start, to copy', (tester) async {
    crash = 'SM-S9280, Android 17 (SDK 37), thread wallpaper capture\njava.lang.RuntimeException: boom\n\tat x.y(z)';
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(drawer(DrawerStore()));
    await tester.pumpAndSettle();
    expect(find.text('Drawer stopped last time'), findsOneWidget);
    expect(find.textContaining('java.lang.RuntimeException: boom'), findsOneWidget);
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    expect(copied, startsWith('SM-S9280'));
    expect(find.text('Drawer stopped last time'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Shown once.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(drawer(DrawerStore()));
    await tester.pumpAndSettle();
    expect(find.text('Drawer stopped last time'), findsNothing);
  });
}
