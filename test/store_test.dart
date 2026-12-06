import 'dart:convert';
import 'dart:io';

import 'package:drawer/appearance.dart';
import 'package:drawer/categories.dart';
import 'package:drawer/native.dart';
import 'package:drawer/store.dart';
import 'package:drawer/ui/glass.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' show GlassQuality, LiquidGlassSettings;

AppInfo app(String package, String label, {int installed = 0}) =>
    AppInfo(component: '$package/.Main', package: package, label: label, installed: installed);

final chrome = app('com.android.chrome', 'Chrome', installed: 3);
final firefox = app('org.mozilla.firefox', 'Firefox', installed: 1);
final brave = app('com.brave.browser', 'Brave', installed: 2);
final whatsapp = app('com.whatsapp', 'WhatsApp');
final termux = app('com.termux', 'Termux');

List<String> labels(DrawerStore s, String category) => [for (final i in s.items(category)) i.label];

void main() {
  late DrawerStore s;
  setUp(() {
    s = DrawerStore();
    s.setApps([chrome, firefox, brave, whatsapp, termux]);
  });

  test('first run sorts apps into categories, in the built-in order', () {
    expect([for (final c in s.categories) c.id], ['phone', 'internet', 'utility']);
    expect(labels(s, 'internet'), ['Brave', 'Chrome', 'Firefox']);
  });

  test('auto sorting makes only broad categories; narrow ones go to theirs', () {
    final spotify = app('com.spotify.music', 'Spotify');
    final instagram = app('com.instagram.android', 'Instagram');
    s.setApps([chrome, firefox, brave, whatsapp, termux, spotify, instagram]);
    // Music goes to Media, Social to Communication, which are made for them.
    expect(s.category('music'), isNull);
    expect(s.category('social'), isNull);
    expect(labels(s, 'media'), ['Spotify']);
    expect(labels(s, 'phone'), containsAll(['Instagram', 'WhatsApp']));
    expect([for (final c in s.categories) c.id], ['phone', 'internet', 'media', 'utility']);

    // Added by hand, a narrow category gets its apps from then on.
    s.addCategory(def: builtInCategory('music'));
    expect(s.appsBelongingTo('music').map((a) => a.label), ['Spotify']);
    s.moveAppsTo([spotify.component], 'music');
    final deezer = app('com.deezer.android', 'Deezer');
    s.setApps([chrome, firefox, brave, whatsapp, termux, spotify, instagram, deezer]);
    expect(labels(s, 'music'), ['Deezer', 'Spotify']);
  });

  test('a broad category the user removed is not made again', () {
    final spotify = app('com.spotify.music', 'Spotify');
    s.setApps([chrome, firefox, brave, whatsapp, termux, spotify]);
    s.removeCategory('media', moveTo: 'utility');
    final deezer = app('com.deezer.android', 'Deezer');
    s.setApps([chrome, firefox, brave, whatsapp, termux, spotify, deezer]);
    expect(s.category('media'), isNull);
    expect(labels(s, 'utility'), containsAll(['Spotify', 'Deezer']));
  });

  test('sort modes', () {
    s.setSort(SortMode.install);
    expect(labels(s, 'internet'), ['Chrome', 'Brave', 'Firefox']);
    s.launches[firefox.component] = 5;
    s.setSort(SortMode.usage);
    expect(labels(s, 'internet'), ['Firefox', 'Brave', 'Chrome']);
  });

  test('dragging switches to custom order, starting from what was shown', () {
    s.reorder('internet', firefox.component, brave.component);
    expect(s.sort, SortMode.custom);
    expect(labels(s, 'internet'), ['Firefox', 'Brave', 'Chrome']);
    s.reorder('internet', firefox.component, chrome.component);
    expect(labels(s, 'internet'), ['Brave', 'Chrome', 'Firefox']);
  });

  test('folders', () {
    s.useCustomOrder();
    final f = s.createFolder('internet', name: 'Browsers', apps: [chrome.component]);
    expect(labels(s, 'internet'), ['Brave', 'Browsers', 'Firefox']);
    s.addToFolder(f.id, firefox.component);
    expect(labels(s, 'internet'), ['Brave', 'Browsers']);
    expect([for (final a in s.folderApps(f)) a.label], ['Chrome', 'Firefox']);

    s.removeFromFolder(chrome.component);
    expect(labels(s, 'internet'), ['Brave', 'Browsers', 'Chrome']);

    // Moving an app out of its folder's category takes it out of the folder.
    s.moveToCategory(firefox.component, 'utility');
    expect(f.apps, isEmpty);
    expect(labels(s, 'utility'), ['Termux', 'Firefox']);

    s.addToFolder(f.id, brave.component);
    s.ungroup(f.id);
    expect(s.folders, isEmpty);
    expect(labels(s, 'internet'), ['Brave', 'Chrome']);
  });

  test('an icon put at a place in custom order', () {
    // In its own category: as shown, with it at that place.
    s.placeAt('internet', firefox.component, 0);
    expect(s.sort, SortMode.custom);
    expect(labels(s, 'internet'), ['Firefox', 'Brave', 'Chrome']);
    s.placeAt('internet', firefox.component, 2);
    expect(labels(s, 'internet'), ['Brave', 'Chrome', 'Firefox']);

    // From another category, and past the end.
    s.placeAt('internet', whatsapp.component, 1);
    expect(labels(s, 'internet'), ['Brave', 'WhatsApp', 'Chrome', 'Firefox']);
    expect(labels(s, 'phone'), isEmpty);
    s.placeAt('utility', whatsapp.component, 99);
    expect(labels(s, 'utility'), ['Termux', 'WhatsApp']);
    expect(labels(s, 'internet'), ['Brave', 'Chrome', 'Firefox']);

    // Out of a folder, and a folder itself.
    final f = s.createFolder('internet', name: 'Browsers', apps: [chrome.component]);
    expect(labels(s, 'internet'), ['Brave', 'Browsers', 'Firefox']);
    s.placeAt('internet', chrome.component, 0);
    expect(f.apps, isEmpty);
    expect(labels(s, 'internet'), ['Chrome', 'Brave', 'Browsers', 'Firefox']);
    s.placeAt('utility', f.key, 0);
    expect(f.category, 'utility');
    expect(labels(s, 'utility'), ['Browsers', 'Termux', 'WhatsApp']);
    expect(labels(s, 'internet'), ['Chrome', 'Brave', 'Firefox']);
  });

  test("an app put at a place in its folder, the hidden ones keeping theirs", () {
    final f = s.createFolder(
      'internet',
      name: 'Browsers',
      apps: [chrome.component, firefox.component, brave.component],
    );
    List<String> shown() => [for (final a in s.folderApps(f)) a.label];
    s.useCustomOrder();
    expect(f.apps, [brave.component, chrome.component, firefox.component]); // as it showed
    s.hide(chrome.component);
    expect(shown(), ['Brave', 'Firefox']);

    s.placeInFolder(f.id, brave.component, 1);
    expect(shown(), ['Firefox', 'Brave']);
    expect(f.apps, [chrome.component, firefox.component, brave.component]);
    s.placeInFolder(f.id, brave.component, 0);
    expect(shown(), ['Brave', 'Firefox']);
    expect(f.apps, [chrome.component, brave.component, firefox.component]);
    s.unhide(chrome.component);
    expect(shown(), ['Chrome', 'Brave', 'Firefox']);
  });

  test('in automatic orders, folders come first', () {
    s.createFolder('internet', name: 'Zzz', apps: [chrome.component]);
    expect(labels(s, 'internet'), ['Zzz', 'Brave', 'Firefox']);
  });

  test('removing a category moves its items', () {
    s.createFolder('phone', apps: [whatsapp.component]);
    s.removeCategory('phone', moveTo: 'internet');
    expect(s.category('phone'), isNull);
    expect(labels(s, 'internet'), ['Folder', 'Brave', 'Chrome', 'Firefox']);
    expect(s.removedCategories, contains('phone'));
  });

  test('search by index files apps under their first letter', () {
    expect(DrawerStore.indexLetter('Chrome'), 'C');
    expect(DrawerStore.indexLetter('  firefox'), 'F');
    expect(DrawerStore.indexLetter('Élan'), 'E');
    expect(DrawerStore.indexLetter('9GAG'), '#');
    expect(DrawerStore.indexLetter('美廉社'), '#');
    expect(s.indexLetters, ['B', 'C', 'F', 'T', 'W']);
    s.hide(firefox.component);
    expect(s.indexLetters, ['B', 'C', 'T', 'W']);
    expect([for (final a in s.appsUnder('C')) a.label], ['Chrome']);
  });

  test('names in other scripts are filed where Android says, after A to Z', () {
    AppInfo named(String package, String label, [String? index]) =>
        AppInfo(component: '$package/.Main', package: package, label: label, index: index);
    final phone = named('tw.phone', '電話', 'ㄉ');
    final messages = named('tw.messages', '訊息', 'ㄒ');
    final camera = named('jp.camera', 'カメラ', 'か');
    final clock = named('jp.clock', '時計', '他');
    final digits = named('com.digits', '9GAG');
    final unknown = named('kr.unknown', '카카오톡'); // no index from Android
    final wide = named('com.wide', 'Ｇｍａｉｌ', 'G'); // full-width Latin, filed by Android
    s.setApps([chrome, firefox, whatsapp, phone, messages, camera, clock, digits, unknown, wide]);

    expect(DrawerStore.indexLetterOf(chrome), 'C'); // Latin names as before, whatever the index
    expect(DrawerStore.indexLetterOf(named('x', 'Chrome', 'ㄑ')), 'C');
    expect(DrawerStore.indexLetterOf(phone), 'ㄉ');
    expect(DrawerStore.indexLetterOf(unknown), '#');
    expect(s.indexLetters, ['C', 'F', 'G', 'W', 'か', 'ㄉ', 'ㄒ', '他', '#']);
    expect([for (final a in s.appsUnder('ㄉ')) a.label], ['電話']);
    expect([for (final a in s.appsUnder('G')) a.label], ['Ｇｍａｉｌ']);
    expect([for (final a in s.appsUnder('#')) a.label], ['9GAG', '카카오톡']);

    // Kept with the rest of the app's details, for the next start.
    expect(AppInfo.fromMap(camera.toMap()).index, 'か');
    expect(AppInfo.fromMap(chrome.toMap()).index, isNull);
  });

  test('hidden apps are left out', () {
    s.hide(brave.component);
    expect(labels(s, 'internet'), ['Chrome', 'Firefox']);
    expect(s.search('br'), isEmpty);
    expect([for (final a in s.search('fi')) a.label], ['Firefox']);
  });

  test('an app that disappears keeps its place', () {
    final f = s.createFolder('internet', apps: [chrome.component]);
    s.setApps([firefox, brave, whatsapp, termux]); // Chrome being updated
    expect(s.folderApps(f), isEmpty);
    s.setApps([chrome, firefox, brave, whatsapp, termux]);
    expect([for (final a in s.folderApps(f)) a.label], ['Chrome']);
  });

  test('the category bar is at the bottom unless the left was chosen before', () async {
    expect(DrawerStore().barPosition, BarPosition.bottom);
    final dir = await Directory.systemTemp.createTemp('drawer_test');
    Future<BarPosition> loaded(Map<String, Object?> json) async {
      final file = File('${dir.path}/drawer.json')..writeAsStringSync(jsonEncode(json));
      final store = DrawerStore(file: file);
      await store.load();
      return store.barPosition;
    }

    expect(await loaded({'barOnLeft': true}), BarPosition.left);
    expect(await loaded({'barOnLeft': false}), BarPosition.bottom);
    expect(await loaded({'barPosition': 'right'}), BarPosition.right);
    await dir.delete(recursive: true);
  });

  test('the next start shows the apps from last time before Android lists them', () async {
    final dir = await Directory.systemTemp.createTemp('drawer_test');
    final file = File('${dir.path}/drawer.json');
    final work = AppInfo(
      component: 'com.tencent.mm/com.tencent.mm.Main@10',
      package: 'com.tencent.mm',
      label: 'WeChat',
      profile: 10,
      paused: true,
    );
    final first = DrawerStore(file: file)..setApps([chrome, whatsapp, work]);
    await first.cacheApps(first.apps.values.toList());
    await file.writeAsString(jsonEncode(first.toJson()));

    final next = DrawerStore(file: file);
    await next.load();
    await next.loadCachedApps();
    expect(next.loaded, isTrue);
    expect(labels(next, 'phone'), ['WeChat', 'WhatsApp']);
    final cached = next.apps[work.component]!;
    expect([cached.profile, cached.paused], [10, true]);
    await dir.delete(recursive: true);
  });

  test('icon colours are kept, so the next start sorts by colour before icons load', () async {
    final dir = await Directory.systemTemp.createTemp('drawer_test');
    final file = File('${dir.path}/drawer.json');
    final first = DrawerStore(file: file)..setApps([chrome, firefox, brave]);
    first.iconColor(chrome.component, const Color(0xFFFF0000)); // red
    first.iconColor(brave.component, const Color(0xFF00C000)); // green
    first.iconColor(firefox.component, const Color(0xFF0000FF)); // blue
    await first.saveColors();

    IconCache.instance.clear(); // a new start: no icon loaded yet
    final next = DrawerStore(file: file);
    await next.load();
    await next.loadCachedApps();
    next
      ..setApps([chrome, firefox, brave])
      ..setSort(SortMode.color);
    expect(labels(next, 'internet'), ['Chrome', 'Brave', 'Firefox']);
    IconCache.instance.clear();
    await dir.delete(recursive: true);
  });

  test('the glass goes from clear to tinted; the middle is the glass as it comes', () {
    const regular = Appearance();
    expect(regular.tint, tintRegular);
    // In the middle, the package's iOS 27 glass, untouched.
    expect(GlassLook.settingsFor(tintRegular, dark: false), LiquidGlassSettings.ios27Light);
    expect(GlassLook.settingsFor(tintRegular, dark: true), LiquidGlassSettings.ios27Dark);
    // Clear at the left end (the package's clear glass), more of its own colour to the right.
    expect(GlassLook.settingsFor(tintClear, dark: false), LiquidGlassSettings.ios27Clear);
    double alpha(double tint, {bool thick = false}) =>
        GlassLook.settingsFor(tint, dark: false, thick: thick).glassColor.a;
    expect(alpha(tintClear), lessThan(alpha(0.25)));
    expect(alpha(0.25), lessThan(alpha(tintRegular)));
    expect(alpha(tintRegular), lessThan(alpha(0.75)));
    expect(alpha(0.75), lessThan(alpha(tintTinted)));
    // More frost with it, and thick glass (menus, sheets) more of both than thin (bars).
    double frost(double tint) => GlassLook.settingsFor(tint, dark: true).frost;
    expect(frost(tintClear), lessThan(frost(tintRegular)));
    expect(
      GlassLook.settingsFor(tintRegular, dark: true).frostOpacity,
      lessThan(GlassLook.settingsFor(tintRegular, dark: true, thick: true).frostOpacity),
    );
    expect(alpha(tintClear), lessThan(alpha(tintClear, thick: true)));
    expect(alpha(tintTinted), lessThan(alpha(tintTinted, thick: true)));
    // The glass quality is the package's tier.
    expect(
      [for (final l in GlassLevel.values) l.quality],
      [GlassQuality.premium, GlassQuality.standard, GlassQuality.minimal],
    );
    // From before the slider: Clear was the glass as it comes, Tinted the most opaque.
    expect(Appearance.fromJson({'glass': 'clear'}).tint, tintRegular);
    expect(Appearance.fromJson({'glass': 'tinted'}).tint, tintTinted);
    expect(Appearance.fromJson(const Appearance(tint: 0.3).toJson()).tint, 0.3);
    // Android tones the real wallpaper down behind the App page; not under a picture of it.
    expect(const Appearance().windowColor(Brightness.dark), 0x80000000);
    expect(const Appearance().withWallpaper('/x/w.jpg', null, null).windowColor(Brightness.dark), 0);
    // Material You is on unless turned off, which is kept.
    expect(const Appearance().materialYou, isTrue);
    // Folder icons are on glass unless turned off, and it is kept.
    expect(Appearance.fromJson({}).glassFolders, isTrue);
    expect(Appearance.fromJson(const Appearance(glassFolders: false).toJson()).glassFolders, isFalse);
    expect(const Appearance(glassFolders: false).withWallpaper('w.jpg', null, 1).glassFolders, isFalse);
    expect(const Appearance(glassFolders: false).withoutWallpaper().glassFolders, isFalse);
    expect(Appearance.fromJson({}).materialYou, isTrue);
    expect(Appearance.fromJson(const Appearance(materialYou: false).toJson()).materialYou, isFalse);
    expect(Accent.fromJson(Accent.blue.toJson()), Accent.blue);
    expect(Accent.fromJson(null), isNull);
    expect(themeFor(Brightness.dark, Accent.blue).cupertinoOverrideTheme!.primaryColor, Accent.blue.dark);
  });

  testWidgets('behind glass, a dim that deepens toward the clear end, as Apple advises', (tester) async {
    late BuildContext context;
    Future<Palette> at(double tint) async {
      await tester.pumpWidget(
        GlassLookScope(
          tint: tint,
          child: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );
      return Palette.of(context);
    }

    const regular = Color(0x2B000000);
    expect((await at(tintRegular)).dimBehindGlass(regular: regular), regular);
    expect((await at(tintTinted)).dimBehindGlass(regular: regular), regular);
    final half = (await at(0.25)).dimBehindGlass(regular: regular).a;
    final clear = (await at(tintClear)).dimBehindGlass(regular: regular).a;
    expect(half, greaterThan(regular.a));
    expect(clear, greaterThan(half));
    expect(clear, closeTo(0.35, 0.01));
    // Never lighter than the dim it had.
    expect((await at(tintClear)).dimBehindGlass(regular: const Color(0xCC000000)).a, closeTo(0.8, 0.01));
  });

  test('the wallpaper picture is measured once, and the dim in dark appearance counts', () async {
    final dir = await Directory.systemTemp.createTemp('drawer_test');
    final file = File('${dir.path}/drawer.json');
    var measured = 0;
    final store = DrawerStore(file: file)
      ..measureLight = (_) async {
        measured++;
        return [0.9, 0.5, 0.5, 0.02]; // light at the top, dark at the bottom
      };
    expect(store.darkWallpaper(Brightness.light), isNull); // no picture
    store.setAppearance(const Appearance().withWallpaper('/x/wallpaper_1.jpg', null, null));
    await Future<void>.delayed(Duration.zero);
    expect(store.darkWallpaper(Brightness.light), isFalse); // 0.48 on the whole
    expect(store.darkWallpaper(Brightness.dark), isTrue); // dimmed
    store.setAppearance(store.appearance.copyWith(dimInDark: false));
    expect(store.darkWallpaper(Brightness.dark), isFalse);
    expect(measured, 1);
    // Behind a part of the screen: the status bar at the top, icons at the bottom.
    expect(store.darkWallpaper(Brightness.light, to: 0.05), isFalse);
    expect(store.darkWallpaper(Brightness.light, from: 0.8), isTrue);
    expect(store.darkWallpaper(Brightness.light, from: 0.3, to: 0.7), isFalse);

    // Kept for the next start.
    await file.writeAsString(jsonEncode(store.toJson()));
    final again = DrawerStore(file: file)..measureLight = (_) async => fail('measured again');
    await again.load();
    expect(again.darkWallpaper(Brightness.light, from: 0.8), isTrue);
    await dir.delete(recursive: true);
  });

  test('saves and loads', () async {
    final dir = await Directory.systemTemp.createTemp('drawer_test');
    final file = File('${dir.path}/drawer.json');
    s.createFolder('internet', name: 'Web', apps: [chrome.component]);
    s.renameCategory('utility', 'Tools');
    s.setAppearance(
      const Appearance(
        mode: AppearanceMode.dark,
        tint: 0.8,
        level: GlassLevel.balanced,
        wallpaper: '/x/wallpaper_1.jpg',
        blurredWallpaper: '/x/blur_1.png',
        wallpaperId: 7,
        dimInDark: false,
        blur: true,
        blurAmount: 70,
        askOnWallpaperChange: false,
      ),
    );
    s.setSort(SortMode.custom);
    await file.writeAsString(jsonEncode(s.toJson()));

    final again = DrawerStore(file: file);
    await again.load();
    again.setApps([chrome, firefox, brave, whatsapp, termux]);
    expect(again.category('utility')!.label, 'Tools');
    expect(again.appearance, s.appearance);
    expect(again.appearance.background, '/x/blur_1.png');
    expect(again.sort, SortMode.custom);
    expect(labels(again, 'internet'), labels(s, 'internet'));
    // With a picture of the wallpaper there, it is not asked for.
    expect(again.askForWallpaper, isFalse);

    // The first start, with nothing saved: the picture is asked for, until it has been once.
    final fresh = File('${dir.path}/new.json');
    final first = DrawerStore(file: fresh);
    await first.load();
    expect(first.askForWallpaper, isTrue);
    // The Home app is offered at the first start too, until it has been once.
    expect(first.askForHome, isTrue);
    await fresh.writeAsString(jsonEncode(first.toJson()));
    final second = DrawerStore(file: fresh);
    await second.load();
    expect(second.askForWallpaper, isTrue); // left before it was asked
    expect(second.askForHome, isTrue); // left before it was asked
    second.wallpaperAsked();
    second.homeAsked();
    await fresh.writeAsString(jsonEncode(second.toJson()));
    final third = DrawerStore(file: fresh);
    await third.load();
    expect(third.askForWallpaper, isFalse);
    expect(third.askForHome, isFalse);
    await dir.delete(recursive: true);
  });

  test('a backup holds the user\'s data and settings, and is taken in on another phone', () {
    s.createFolder('internet', name: 'Web', apps: [chrome.component]);
    s.renameCategory('utility', 'Tools');
    s.hide(termux.component);
    s.setSort(SortMode.custom);
    s.setBarPosition(BarPosition.left);
    s.setColumns(5);
    s.setHideFromRecents(false);
    s.setAppearance(
      const Appearance(
        mode: AppearanceMode.dark,
        materialYou: false,
        tint: 0.8,
        level: GlassLevel.balanced,
        wallpaper: '/phone/a/wallpaper_1.jpg',
        blurredWallpaper: '/phone/a/blur_1.png',
        wallpaperId: 7,
      ),
    );
    final text = s.exportBackup(now: DateTime(2026, 12, 2, 22, 30));
    final file = jsonDecode(text) as Map<String, Object?>;
    expect(file['drawerBackup'], DrawerStore.backupVersion);
    expect(file['exported'], '2026-12-02T22:30:00.000');
    // Not what belongs to the phone it was made on: its picture of the wallpaper.
    expect(text, isNot(contains('/phone/a/')));
    expect(text, isNot(contains('wallpaperId')));

    // Another phone, with a picture of its own wallpaper, and an app the first did not have.
    final other = DrawerStore()
      ..setApps([chrome, firefox, whatsapp, termux, app('com.spotify.music', 'Spotify')])
      ..setAppearance(const Appearance(wallpaper: '/phone/b/wallpaper_9.jpg', wallpaperId: 3));
    other.importBackup(text);
    expect(other.category('utility')!.label, 'Tools');
    expect(other.folders.values.single.name, 'Web');
    expect(other.folders.values.single.apps, [chrome.component]);
    expect(other.hidden, {termux.component});
    expect(other.sort, SortMode.custom);
    expect(other.barPosition, BarPosition.left);
    expect(other.columns, 5);
    expect(other.hideFromRecents, isFalse);
    expect(other.appearance.mode, AppearanceMode.dark);
    expect(other.appearance.materialYou, isFalse);
    expect(other.appearance.tint, 0.8);
    expect(other.appearance.level, GlassLevel.balanced);
    // Its own picture stays.
    expect(other.appearance.wallpaper, '/phone/b/wallpaper_9.jpg');
    expect(other.appearance.wallpaperId, 3);
    // The app the backup does not know is sorted into a category; the one that is not here
    // (Brave) keeps its place for later.
    expect(other.categoryOf('com.spotify.music/.Main'), isNotNull);
    expect(other.assigned[brave.component], 'internet');
    expect(labels(other, 'internet'), contains('Firefox'));

    // What is not a backup changes nothing, and says what is wrong with it.
    final before = jsonEncode(other.toJson());
    for (final bad in [
      'not json',
      '{"categories": []}',
      '[1, 2]',
      '{"drawerBackup": 1, "state": {"categories": 5}}',
    ]) {
      expect(
        () => other.importBackup(bad),
        throwsA(isA<BackupException>().having((e) => e.problem, 'problem', BackupProblem.notABackup)),
        reason: bad,
      );
      expect(jsonEncode(other.toJson()), before, reason: bad);
    }
    expect(
      () => other.importBackup('{"drawerBackup": 99, "state": {}}'),
      throwsA(isA<BackupException>().having((e) => e.problem, 'problem', BackupProblem.newer)),
    );
    expect(jsonEncode(other.toJson()), before);
  });
}
