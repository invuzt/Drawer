import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A launchable app as Android reports it.
class AppInfo {
  const AppInfo({
    required this.component,
    required this.package,
    required this.label,
    this.index,
    this.androidCategory = -1,
    this.system = false,
    this.installed = 0,
    this.profile,
    this.paused = false,
  });

  /// The app's id everywhere in the drawer: "package/activity", with `@<user id>` added for
  /// an app in another profile (a work profile, such as Island's).
  final String component;
  final String package;
  final String label;

  /// Where Android files the name in an index, for a name not in the Latin alphabet: a kana
  /// row (か), a zhuyin symbol (ㄉ) or a pinyin initial (D), as fits Drawer's language. Null
  /// where it can't say (see IndexLetters.kt).
  final String? index;

  /// ApplicationInfo.category (-1 when the app does not declare one).
  final int androidCategory;
  final bool system;

  /// First install time, ms since epoch.
  final int installed;

  /// The Android user id of the profile the app is in; null for Drawer's own profile.
  final int? profile;

  /// Its profile is paused ("work apps" turned off): opening it asks to turn them on.
  final bool paused;

  factory AppInfo.fromMap(Map<Object?, Object?> m) => AppInfo(
    component: m['component']! as String,
    package: m['package']! as String,
    label: m['label']! as String,
    index: m['index'] as String?,
    androidCategory: (m['category'] as int?) ?? -1,
    system: (m['system'] as bool?) ?? false,
    installed: (m['installed'] as int?) ?? 0,
    profile: m['profile'] as int?,
    paused: (m['paused'] as bool?) ?? false,
  );

  Map<String, Object?> toMap() => {
    'component': component,
    'package': package,
    'label': label,
    'index': index,
    'category': androidCategory,
    'system': system,
    'installed': installed,
    'profile': profile,
    'paused': paused,
  };
}

/// The Kotlin side (MainActivity.kt, Apps.kt).
class Native {
  static const _apps = MethodChannel('drawer/apps');
  static const _changes = EventChannel('drawer/changes');

  static Future<String> dataDir() async => (await _apps.invokeMethod<String>('dataDir'))!;

  static Future<List<AppInfo>> getApps() async {
    final list = await _apps.invokeListMethod<Map<Object?, Object?>>('getApps') ?? const [];
    return list.map(AppInfo.fromMap).toList();
  }

  /// Fires with a package name whenever an app is installed, removed or updated.
  static Stream<String?> get packageChanges => _changes.receiveBroadcastStream().cast<String?>();

  /// [bounds] is the icon's rectangle in physical pixels, for the opening animation.
  static Future<bool> launch(String component, {Rect? bounds}) async =>
      await _apps.invokeMethod<bool>('launch', {
        'component': component,
        if (bounds != null)
          'bounds': [bounds.left.round(), bounds.top.round(), bounds.width.round(), bounds.height.round()],
      }) ??
      false;

  /// The app's version as "name (code)", or null if Android cannot say.
  static Future<String?> appVersion(String component) async {
    final v = await _apps.invokeMapMethod<String, Object?>('appVersion', {'component': component});
    if (v == null) return null;
    final name = v['name'] as String?;
    final code = v['code'];
    return name == null ? '$code' : '$name ($code)';
  }

  /// What Android draws behind the App page: the colour over the wallpaper. Android keeps it
  /// for the next start, so the drawer opens looking right.
  static Future<void> setWindowLook(int background) =>
      _apps.invokeMethod('setWindowLook', {'background': background});

  /// Where on the screen (physical pixels) a swipe in from the edge is the app's, and not
  /// Android's Back gesture: the category bar at a side, when the index strip is pulled out
  /// of it. None, to give the edges back.
  static Future<void> excludeBackGesture(List<Rect> rects) => _apps.invokeMethod('excludeBackGesture', {
    'rects': [
      for (final r in rects) ...[r.left.round(), r.top.round(), r.right.round(), r.bottom.round()],
    ],
  });

  /// Opens a web page in the phone's browser; false if no app there opens it.
  static Future<bool> openUrl(String url) async =>
      await _apps.invokeMethod<bool>('openUrl', {'url': url}) ?? false;

  /// Whether the drawer is kept off Android's Recents screen once it is left, as a
  /// launcher's app page is: Android then shows it there only while it is the app in front.
  /// It stays running in the background all the same, and opens again at once. Android keeps
  /// the choice, for the next start.
  static Future<void> setHideFromRecents(bool hide) => _apps.invokeMethod('hideFromRecents', {'hide': hide});

  /// Whether Android has Drawer as its Home app now, as the System setting and Back follow
  /// it. Read at the start ([checkHome]), and kept up to date as Android tells of a change
  /// (`homeChanged` in MainActivity.kt).
  static final ValueNotifier<bool> home = ValueNotifier(false);

  /// Reads whether Drawer is the Home app now.
  static Future<bool> checkHome() async {
    final now = await _apps.invokeMethod<bool>('isDefaultLauncher').catchError((Object _) => false);
    home.value = now ?? false;
    return now ?? false;
  }

  /// Asks Android to make Drawer the Home app: its own question on Android 10 and later, the
  /// Home app screen in Settings before that. Answers whether Drawer is the Home app after the
  /// user was asked. Android alone makes the choice.
  static Future<bool> requestHome() async {
    final now = await _apps.invokeMethod<bool>('requestDefaultLauncher') ?? false;
    home.value = now;
    return now;
  }

  /// Lets the user pick a picture of their wallpaper (a screenshot of the home screen, or the
  /// wallpaper image); returns the paths of its copy and of a copy blurred by [amount], or null
  /// if none was picked.
  static Future<WallpaperPicture?> pickWallpaperPicture(int amount) async => WallpaperPicture._from(
    await _apps.invokeMapMethod<String, Object?>('pickWallpaperPicture', {'amount': amount}),
  );

  /// Captures the wallpaper: a screen with nothing but the wallpaper on
  /// it, and one frame of it, with Android's screen capture permission. Returns the picture
  /// (with a copy blurred by [amount]), or null if the user said no.
  static Future<WallpaperPicture?> captureWallpaper(int amount) async => WallpaperPicture._from(
    await _apps.invokeMapMethod<String, Object?>('captureWallpaper', {'amount': amount}),
  );

  /// Called when Flutter's first frame on a new surface is on screen: at the start, and each
  /// time the drawer is back from the background, where Android takes its surface away. Until
  /// then Android shows the picture it kept of the drawer in its place.
  static set onShown(VoidCallback? callback) {
    _onShown = callback;
    _listen();
  }

  /// Called when the user leaves Drawer: for Home, Recents or another app (an app opened from
  /// the drawer, its App info and web pages too), before Android takes its picture of the
  /// drawer to show when it is back; and once Drawer is out of sight (the screen turned off).
  /// Not for a screen Drawer waits for: a file picker, the wallpaper's capture, the uninstall
  /// dialog, what a text selection opens (see `startedHere` in MainActivity.kt).
  static set onLeft(VoidCallback? callback) {
    _onLeft = callback;
    _listen();
  }

  /// Called when Home is pressed while Drawer is the Home app: back to the app page, whatever
  /// is open over it, as Home leads to the home screen.
  static set onHome(VoidCallback? callback) {
    _onHome = callback;
    _listen();
  }

  static VoidCallback? _onShown, _onLeft, _onHome;

  static void _listen() => _apps.setMethodCallHandler(
    _onShown == null && _onLeft == null && _onHome == null
        ? null
        : (call) async {
            switch (call.method) {
              case 'shown':
                _onShown?.call();
              case 'left':
                _onLeft?.call();
              case 'homePressed':
                _onHome?.call();
              case 'homeChanged':
                home.value = call.arguments as bool? ?? false;
            }
          },
  );

  /// The report of Drawer's last crash, if it crashed since this was last asked.
  static Future<String?> lastCrash() => _apps.invokeMethod<String>('lastCrash');

  /// Android's id of the wallpaper: it changes whenever the wallpaper does.
  static Future<int?> wallpaperId() => _apps.invokeMethod<int>('wallpaperId');

  /// The colours Android has for Material You, as ARGB: its own palette's tint for the light
  /// and for the dark appearance ('light' and 'dark', Android 12 and later), or else the
  /// wallpaper's main colour ('seed', Android 8.1 to 11). Empty when it has neither.
  static Future<Map<String, int>?> systemColors() => _apps.invokeMapMethod<String, int>('systemColors');

  /// Blurs the picked picture again, by [amount] (0 to 100); returns the new copy's path.
  static Future<String?> blurPicture(int amount) =>
      _apps.invokeMethod<String>('blurPicture', {'amount': amount});

  static Future<void> appInfo(String component) => _apps.invokeMethod('appInfo', {'component': component});

  static Future<void> uninstall(String component) =>
      _apps.invokeMethod('uninstall', {'component': component});

  /// Lets the user choose where to save [text] as a file called [name], with Android's file
  /// picker; false if they chose nowhere.
  static Future<bool> saveTextFile(String name, String text) async =>
      await _apps.invokeMethod<bool>('saveTextFile', {'name': name, 'text': text}) ?? false;

  /// Lets the user pick a file with Android's file picker, and returns its text; null if
  /// they picked none.
  static Future<String?> pickTextFile() => _apps.invokeMethod<String>('pickTextFile');

  /// Opens Android's file picker for a backup to import (.slbk) and returns its
  /// Category and DrawerItem rows, or null if nothing was picked.
  static Future<Map<Object?, Object?>?> pickSmartLauncherBackup() =>
      _apps.invokeMapMethod<Object?, Object?>('pickSmartLauncherBackup');

  /// Android turns [dp] into pixels with its own screen density: Flutter's is not known yet
  /// when the app starts (it reads 1.0 until the first layout).
  static Future<Uint8List?> _icon(String component, double dp, String? pack) =>
      _apps.invokeMethod<Uint8List>('getIcon', {'component': component, 'dp': dp, 'pack': pack});

  /// Installed icon packs.
  static Future<List<IconPackInfo>> iconPacks() async {
    final list = await _apps.invokeListMethod<Map<Object?, Object?>>('iconPacks') ?? const [];
    return [
      for (final m in list)
        IconPackInfo(m['package']! as String, m['label']! as String, (m['generator'] as bool?) ?? false),
    ];
  }
}

/// An installed icon pack. A generator (Icon Pack Studio) styles each app's own icon.
class IconPackInfo {
  const IconPackInfo(this.package, this.label, this.generator);
  final String package;
  final String label;
  final bool generator;
}

/// Icons rendered by Android, kept in memory once loaded. Android also caches them on disk.
class IconCache {
  IconCache._();
  static final instance = IconCache._();

  /// Icon edge in logical pixels (dp), as shown in the grid.
  double size = 52;

  /// The icon pack icons are drawn from (its package), or null for the apps' own icons.
  String? get pack => _pack;
  String? _pack;

  /// Changes the icon pack: icons are loaded again from it. Colours stay until the new icons
  /// replace them, so colour sorting does not shuffle meanwhile.
  void setPack(String? pack) {
    if (pack == _pack) return;
    _pack = pack;
    _images.clear();
    _pending.clear();
  }

  final _images = <String, Uint8List>{};
  final _colors = <String, Color>{};
  final _pending = <String, Future<Uint8List?>>{};

  /// Called when an icon's colour is new or different: colour sorting re-sorts, and the
  /// colour is kept for next time.
  void Function(String component, Color color)? onColor;

  /// Colours kept from last time, so colour sorting has them before any icon loads (else it
  /// re-sorts, and icons move, as they come in).
  void seedColors(Map<String, Color> colors) => _colors.addAll(colors);

  @visibleForTesting
  void clear() {
    _images.clear();
    _colors.clear();
  }

  Uint8List? peek(String component) => _images[component];
  Color? color(String component) => _colors[component];

  Future<Uint8List?> load(String component) {
    final have = _images[component];
    if (have != null) return SynchronousFuture(have);
    return _pending[component] ??= _fetch(component);
  }

  Future<Uint8List?> _fetch(String component) async {
    try {
      final pack = _pack;
      final bytes = await Native._icon(component, size, pack);
      if (pack != _pack) return null; // the pack changed meanwhile
      if (bytes == null || bytes.length < 5) return null;
      final color = Color(ByteData.sublistView(bytes).getUint32(0));
      final png = Uint8List.sublistView(bytes, 4);
      _images[component] = png;
      if (_colors[component] != color) {
        _colors[component] = color;
        onColor?.call(component, color);
      }
      return png;
    } catch (_) {
      return null;
    } finally {
      _pending.remove(component);
    }
  }

  /// Drops an app's icon so it is loaded again (after the app was updated). Its colour stays
  /// until the new icon says otherwise, so colour sorting does not move it meanwhile.
  void forget(String package) {
    _images.removeWhere((k, _) => k.startsWith('$package/'));
  }
}

/// The files of a picture of the wallpaper: as big as the screen, and blurred.
class WallpaperPicture {
  const WallpaperPicture(this.wallpaper, this.blurred, [this.id]);
  final String wallpaper;
  final String? blurred;

  /// Android's id of the wallpaper the picture is of, when it was captured.
  final int? id;

  static WallpaperPicture? _from(Map<String, Object?>? m) {
    final wallpaper = m?['wallpaper'] as String?;
    return wallpaper == null ? null : WallpaperPicture(wallpaper, m!['blurred'] as String?, m['id'] as int?);
  }
}
