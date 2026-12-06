import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'categories.dart';
import 'l10n/l10n.dart';
import 'appearance.dart';
import 'native.dart';

/// How a category's icons are sorted. (What each is called is in `l10n/labels.dart`.)
enum SortMode { name, install, usage, color, custom }

/// Where the category bar is.
enum BarPosition { left, bottom, right }

class Category {
  Category({required this.id, required this.label, required this.icon});
  final String id;
  String label;
  String icon;

  Map<String, Object?> toJson() => {'id': id, 'label': label, 'icon': icon};
  factory Category.fromJson(Map<String, Object?> j) =>
      Category(id: j['id']! as String, label: j['label']! as String, icon: j['icon']! as String);
}

class Folder {
  Folder({required this.id, required this.name, required this.category, List<String>? apps})
    : apps = apps ?? [];
  final String id;
  String name;
  String category;

  /// Components, in the folder's own order.
  final List<String> apps;

  String get key => 'folder:$id';

  /// The name to show where a blank one would not do (menus, the open folder).
  String get title => name.isEmpty ? tr.folder : name;

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'category': category, 'apps': apps};
  factory Folder.fromJson(Map<String, Object?> j) => Folder(
    id: j['id']! as String,
    name: j['name']! as String,
    category: j['category']! as String,
    apps: List<String>.from(j['apps']! as List),
  );
}

/// One tile in a category's grid: an app or a folder.
sealed class DrawerItem {
  String get key;
  String get label;
}

class AppItem extends DrawerItem {
  AppItem(this.app);
  final AppInfo app;
  @override
  String get key => app.component;
  @override
  String get label => app.label;
}

class FolderItem extends DrawerItem {
  FolderItem(this.folder, this.apps);
  final Folder folder;
  final List<AppInfo> apps;
  @override
  String get key => folder.key;
  @override
  String get label => folder.name;
}

/// Everything the drawer knows and remembers. Saved as one JSON file.
class DrawerStore extends ChangeNotifier {
  DrawerStore({this.file});

  /// Where the state is saved; null keeps it in memory only (tests).
  final File? file;

  // ---- Installed apps (from Android, not saved) ----
  Map<String, AppInfo> apps = {};
  bool loaded = false;

  // ---- Saved state ----
  List<Category> categories = [];

  /// Built-in categories the user removed; auto sorting does not bring them back.
  Set<String> removedCategories = {};

  /// Which category each app is in (apps in a folder are in the folder's category).
  Map<String, String> assigned = {};
  Map<String, Folder> folders = {};

  /// Custom order: category id -> item keys.
  Map<String, List<String>> order = {};
  SortMode sort = SortMode.name;
  Set<String> hidden = {};
  Map<String, int> launches = {};
  String? lastCategory;

  // ---- Settings ----
  int columns = 4;
  BarPosition barPosition = BarPosition.bottom;

  /// The grid's rows are mirrored, the first one at the bottom.
  bool stackFromBottom = false;

  /// A category that does not fill the screen sits at the bottom, closer to the thumb,
  /// instead of at the top.
  bool moveIconsDown = true;
  bool showLabels = true;

  /// Category names under their icons in the category bar.
  bool categoryLabels = false;

  /// The A to Z strip that finds apps by their first letter: beside the grid with the
  /// category bar along the bottom, and pulled out of the bar with it at a side.
  bool searchByIndex = true;

  /// Pulling the drawer down closes it.
  bool gestures = true;

  /// The drawer is not on Android's Recents screen once it is left (see
  /// [Native.setHideFromRecents]).
  bool hideFromRecents = true;

  /// Light or dark, the Liquid Glass look, and the picture of the wallpaper behind it.
  Appearance appearance = const Appearance();

  /// How light the picture of the wallpaper is in each of [lightBands] bands from its top to
  /// its bottom, 0 (black) to 1 (white), once measured; kept with the picture it is of, so it
  /// is there at the next start.
  List<double>? _wallpaperLight;
  String? _wallpaperLightOf;

  /// Measures how light a picture is (see [pictureLuminance]); tests replace it.
  Future<List<double>?> Function(String path) measureLight = pictureLuminance;

  /// Whether text straight on the wallpaper (the title, icon labels, the status bar's icons)
  /// should be light: as on iOS's Home Screen, that follows the wallpaper, not the Light or
  /// Dark appearance, or Light appearance over a dark wallpaper has black text on black.
  /// [from] and [to] are the part of the screen's height the text is in (0 the top, 1 the
  /// bottom): a wallpaper can be light at one end and dark at the other. Null when there is
  /// no picture (Android then tones the real wallpaper down for the appearance, so the
  /// appearance's own text colour reads), or it is not measured yet.
  bool? darkWallpaper(Brightness brightness, {double from = 0, double to = 1}) {
    final bands = _wallpaperLightOf == appearance.wallpaper ? _wallpaperLight : null;
    if (bands == null || bands.isEmpty || appearance.wallpaper == null) return null;
    final first = (from * bands.length).floor().clamp(0, bands.length - 1);
    final last = ((to * bands.length).ceil() - 1).clamp(first, bands.length - 1);
    var light = 0.0;
    for (var i = first; i <= last; i++) {
      light += bands[i];
    }
    light /= last - first + 1;
    // The dim over the picture in dark appearance (Appearance.pictureOverlay) darkens it.
    if (brightness == Brightness.dark && appearance.dimInDark) light *= 0.65;
    return light < 0.35;
  }

  /// The phone's colours, for Material You, once found (see [refreshAccent]); kept, so that
  /// they are there at the next start.
  Accent? _phoneAccent;

  /// Finds a picture's main colour, for [refreshAccent]; tests replace it.
  Future<Accent?> Function(String path) pictureAccent = accentOfPicture;

  /// The app's tint: iOS's blue, or with Material You the phone's colours (blue while they
  /// are not known).
  Accent get accent => appearance.materialYou ? _phoneAccent ?? Accent.blue : Accent.blue;

  /// With Material You, finds the phone's colours again: they change with the wallpaper.
  /// Android 12 and later has a palette of its own, made of the wallpaper (or picked in its
  /// Wallpaper & style settings). Before that, Android 8.1 and later tells the wallpaper's
  /// main colour, and Android 8.0 nothing: there it is the main colour of the picture of the
  /// wallpaper behind the App page, if there is one. A palette is made of that colour as
  /// Material does. Blue when there is nothing to go by.
  Future<void> refreshAccent() async {
    if (!appearance.materialYou) return;
    final picture = appearance.wallpaper;
    Accent? found;
    try {
      final colors = await Native.systemColors();
      final light = colors?['light'], dark = colors?['dark'], seed = colors?['seed'];
      if (light != null && dark != null) {
        found = Accent(Color(light), Color(dark));
      } else if (seed != null) {
        found = Accent.fromSeed(Color(seed));
      }
    } catch (e) {
      debugPrint('Could not read the system colours: $e');
    }
    if (found == null && picture != null) found = await pictureAccent(picture);
    if (found == _phoneAccent) return;
    _phoneAccent = found;
    if (appearance.materialYou) notifyListeners();
    _save();
  }

  /// Measures the wallpaper picture if it is new.
  void _measureWallpaper() {
    final path = appearance.wallpaper;
    if (path == null || path == _wallpaperLightOf) return;
    measureLight(path).then((light) {
      if (light == null || appearance.wallpaper != path) return;
      _wallpaperLight = light;
      _wallpaperLightOf = path;
      notifyListeners();
      _save();
    });
  }

  /// The icon pack's package, or null for the apps' own icons, and its name.
  String? iconPack;
  String? iconPackLabel;

  /// Whether to ask for a picture of the wallpaper as the drawer opens: at the first start,
  /// and until it has been asked once (see [wallpaperAsked]). Found when the saved state is
  /// loaded, so never in a store that was not loaded.
  bool askForWallpaper = false;

  /// The picture of the wallpaper has been asked for: it is not asked for again.
  void wallpaperAsked() {
    if (!askForWallpaper) return;
    askForWallpaper = false;
    _save();
  }

  /// Whether to offer, at the start, to make Drawer the Home app: at the first start, and
  /// until it has been offered once (see [homeAsked]). Found when the saved state is loaded,
  /// so never in a store that was not loaded.
  bool askForHome = false;

  /// Drawer has been offered as the Home app: it is not offered again.
  void homeAsked() {
    if (!askForHome) return;
    askForHome = false;
    _save();
  }

  // ---- Loading and saving ----

  Future<void> load() async {
    final f = file;
    var asked = false;
    var askedHome = false;
    if (f != null && f.existsSync()) {
      try {
        final saved = jsonDecode(await f.readAsString()) as Map<String, Object?>;
        _fromJson(saved);
        asked = saved['askedForWallpaper'] == true;
        askedHome = saved['askedForHome'] == true;
      } catch (e) {
        debugPrint('Could not read ${f.path}: $e');
      }
    }
    // Not with a picture already there (from before this was asked).
    askForWallpaper = !asked && appearance.wallpaper == null;
    askForHome = !askedHome;
    _measureWallpaper();
  }

  void _fromJson(Map<String, Object?> j) {
    categories = [
      for (final c in (j['categories'] as List? ?? const [])) Category.fromJson((c as Map).cast()),
    ];
    removedCategories = {...(j['removed'] as List? ?? const []).cast<String>()};
    assigned = Map<String, String>.from(j['assigned'] as Map? ?? const {});
    folders = {
      for (final f in (j['folders'] as List? ?? const []))
        (f as Map)['id'] as String: Folder.fromJson(f.cast()),
    };
    order = {
      for (final e in (j['order'] as Map? ?? const {}).entries)
        e.key as String: List<String>.from(e.value as List),
    };
    sort = SortMode.values.asNameMap()[j['sort']] ?? SortMode.name;
    hidden = {...(j['hidden'] as List? ?? const []).cast<String>()};
    launches = Map<String, int>.from(j['launches'] as Map? ?? const {});
    lastCategory = j['last'] as String?;
    columns = (j['columns'] as int?) ?? 4;
    barPosition =
        BarPosition.values.asNameMap()[j['barPosition']] ??
        // Before there was a choice, the bar was on the right, or on the left if asked.
        (j['barOnLeft'] == true ? BarPosition.left : BarPosition.bottom);
    // A new key: "stackFromBottom" used to mean what Move icons down does now.
    stackFromBottom = (j['reverseRows'] as bool?) ?? false;
    moveIconsDown = (j['moveIconsDown'] as bool?) ?? true;
    showLabels = (j['showLabels'] as bool?) ?? true;
    categoryLabels = (j['categoryLabels'] as bool?) ?? false;
    searchByIndex = (j['searchByIndex'] as bool?) ?? true;
    gestures = (j['gestures'] as bool?) ?? true;
    hideFromRecents = (j['hideFromRecents'] as bool?) ?? true;
    // The old theme ("look") is not carried over: Liquid Glass replaced it.
    appearance = j['appearance'] is Map
        ? Appearance.fromJson((j['appearance']! as Map).cast())
        : const Appearance();
    // (A single number, from before it was measured in bands, is measured again.)
    final light = j['wallpaperLight'];
    _wallpaperLight = light is List ? [for (final v in light) (v as num).toDouble()] : null;
    _wallpaperLightOf = _wallpaperLight == null ? null : j['wallpaperLightOf'] as String?;
    _phoneAccent = Accent.fromJson(j['accent']);
    iconPack = j['iconPack'] as String?;
    iconPackLabel = j['iconPackLabel'] as String?;
    IconCache.instance.setPack(iconPack);
  }

  Map<String, Object?> toJson() => {
    'version': 1,
    'categories': categories,
    'removed': removedCategories.toList(),
    'assigned': assigned,
    'folders': folders.values.toList(),
    'order': order,
    'sort': sort.name,
    'hidden': hidden.toList(),
    'launches': launches,
    'last': lastCategory,
    'columns': columns,
    'barPosition': barPosition.name,
    'reverseRows': stackFromBottom,
    'moveIconsDown': moveIconsDown,
    'showLabels': showLabels,
    'categoryLabels': categoryLabels,
    'searchByIndex': searchByIndex,
    'gestures': gestures,
    'hideFromRecents': hideFromRecents,
    'askedForWallpaper': !askForWallpaper,
    'askedForHome': !askForHome,
    'appearance': appearance.toJson(),
    'wallpaperLight': _wallpaperLight,
    'wallpaperLightOf': _wallpaperLightOf,
    'accent': _phoneAccent?.toJson(),
    'iconPack': iconPack,
    'iconPackLabel': iconPackLabel,
  };

  // ---- Backup ----

  /// The version of the backup file this app writes; it reads this one and older ones.
  static const backupVersion = 1;

  /// A backup, as the text of its file: the categories, folders, icon order, hidden apps,
  /// usage counts and settings, as they are saved. Not what belongs to this phone alone: its
  /// picture of the wallpaper, what was measured of it, and its colours.
  String exportBackup({DateTime? now}) {
    // As plain JSON first: the saved state holds objects that turn into it.
    final state = jsonDecode(jsonEncode(toJson())) as Map<String, Object?>;
    for (final key in const [
      'wallpaperLight',
      'wallpaperLightOf',
      'accent',
      'askedForWallpaper',
      'askedForHome',
    ]) {
      state.remove(key);
    }
    final look = state['appearance']! as Map<String, Object?>;
    for (final key in const ['wallpaper', 'blurredWallpaper', 'wallpaperId']) {
      look.remove(key);
    }
    return const JsonEncoder.withIndent('  ').convert({
      'drawerBackup': backupVersion,
      'exported': (now ?? DateTime.now()).toIso8601String(),
      'state': state,
    });
  }

  /// Replaces the categories, folders, icon order, hidden apps, usage counts and settings
  /// with those of a backup ([text], its file's). This phone keeps its picture of the
  /// wallpaper. Apps the backup does not know are sorted into its categories; those it knows
  /// that are not installed here keep their place, in case they are installed later.
  ///
  /// Throws a [BackupException] for a file that is not a backup, or one of a newer app.
  void importBackup(String text) {
    final Object? backup;
    try {
      backup = jsonDecode(text);
    } on FormatException {
      throw const BackupException(BackupProblem.notABackup);
    }
    final version = backup is Map ? backup['drawerBackup'] : null;
    final state = backup is Map ? backup['state'] : null;
    if (version is! int || state is! Map) throw const BackupException(BackupProblem.notABackup);
    if (version > backupVersion) throw const BackupException(BackupProblem.newer);

    // What is here now, to go back to should the backup not be in the shape the app saves.
    final before = jsonDecode(jsonEncode(toJson())) as Map<String, Object?>;
    final picture = appearance;
    final light = _wallpaperLight, lightOf = _wallpaperLightOf, accent = _phoneAccent;
    final pack = iconPack;
    try {
      _fromJson(state.cast<String, Object?>());
    } on Object {
      _fromJson(before);
      throw const BackupException(BackupProblem.notABackup);
    }
    final wallpaper = picture.wallpaper;
    appearance = wallpaper == null
        ? appearance.withoutWallpaper()
        : appearance.withWallpaper(wallpaper, picture.blurredWallpaper, picture.wallpaperId);
    _wallpaperLight = light;
    _wallpaperLightOf = lightOf;
    _phoneAccent = accent;
    if (iconPack != pack) {
      for (final a in apps.values) {
        IconCache.instance.load(a.component);
      }
    }
    // The apps here go where the backup has them, and the rest where sorting puts them.
    setApps(apps.values.toList());
    refreshAccent();
  }

  Timer? _saveTimer;

  /// Saves soon; several changes in a row are written once.
  void _save() {
    final f = file;
    if (f == null) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), () async {
      // A save that fails (its folder is gone, the disk is full) is not an error of the
      // moment it happens to run in: the state is still here, and is saved again at the next
      // change.
      try {
        final tmp = File('${f.path}.tmp');
        await tmp.writeAsString(jsonEncode(toJson()));
        await tmp.rename(f.path);
      } on FileSystemException catch (e) {
        debugPrint('Could not save ${f.path}: $e');
      }
    });
  }

  /// Rebuilds the UI and saves.
  void _changed() {
    _items.clear();
    notifyListeners();
    _save();
  }

  // ---- Installed apps ----

  /// Android's app list from last time, beside the state file. Listing apps takes Android a
  /// second or more (it loads every app's label), so the drawer starts with this one.
  File? get _appsFile => file == null ? null : File('${file!.parent.path}/apps.json');
  String? _appsJson;

  /// Icon colours from last time (`colors.json`), for colour sorting: icons are loaded only
  /// as they are shown, and a category sorted by colour would otherwise shuffle as they do.
  File? get _colorsFile => file == null ? null : File('${file!.parent.path}/colors.json');
  final _colors = <String, int>{};
  Timer? _colorsSave;

  Future<void> saveColors() async {
    final f = _colorsFile;
    if (f == null) return;
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode(_colors));
    await tmp.rename(f.path);
  }

  Future<void> _loadColors() async {
    final f = _colorsFile;
    if (f == null || !f.existsSync()) return;
    try {
      _colors.addAll(Map<String, int>.from(jsonDecode(await f.readAsString()) as Map));
      IconCache.instance.seedColors({for (final e in _colors.entries) e.key: Color(e.value)});
    } catch (e) {
      debugPrint('Could not read ${f.path}: $e');
    }
  }

  /// Shows the apps from last time, if there is a list, with their icon colours.
  Future<void> loadCachedApps() async {
    await _loadColors();
    final f = _appsFile;
    if (f == null || !f.existsSync()) return;
    try {
      final json = await f.readAsString();
      final list = [for (final m in jsonDecode(json) as List) AppInfo.fromMap(m as Map)];
      _appsJson = json;
      setApps(list);
    } catch (e) {
      debugPrint('Could not read ${f.path}: $e');
    }
  }

  /// Keeps Android's current app list for the next start (written only when it changed).
  Future<void> cacheApps(List<AppInfo> list) async {
    final f = _appsFile;
    if (f == null) return;
    final json = jsonEncode([for (final a in list) a.toMap()]);
    if (json == _appsJson) return;
    _appsJson = json;
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(json);
    await tmp.rename(f.path);
  }

  /// Takes Android's current app list and sorts any app it has not seen into a category.
  ///
  /// Apps that disappear keep their place (category, folder, order), so an app that is
  /// being updated, or comes back later, is where it was.
  void setApps(List<AppInfo> list) {
    apps = {for (final a in list) a.component: a};
    final inFolders = {for (final f in folders.values) ...f.apps};
    final ids = {for (final c in categories) c.id};

    // Where an app auto sorting puts in [category] goes: there if it is in the bar, else to
    // the first broader one that is (Social to Communication, Music to Media...). A broad
    // category ([autoCategories]) is made for it, unless the user removed it before. Else
    // Utilities, made even if it was removed once: an app always has a category.
    String place(String category) {
      for (String? c = category; c != null; c = categoryParents[c]) {
        if (ids.contains(c)) return c;
        if (autoCategories.contains(c) && !removedCategories.contains(c)) {
          _insertBuiltIn(builtInCategory(c)!);
          ids.add(c);
          return c;
        }
      }
      if (ids.add(fallbackCategory)) _insertBuiltIn(builtInCategory(fallbackCategory)!);
      return fallbackCategory;
    }

    for (final app in list) {
      final c = app.component;
      if (inFolders.contains(c)) continue;
      final have = assigned[c];
      if (have != null && ids.contains(have)) continue;
      assigned[c] = place(classify(app));
    }
    // Apps whose category is no longer in the bar (removed, or left out of an import).
    for (final e in assigned.entries.toList()) {
      if (ids.contains(e.value) || !apps.containsKey(e.key)) continue;
      assigned[e.key] = place(e.value);
    }
    loaded = true;
    _changed();
  }

  /// Puts a built-in category in the bar where the built-in order says it goes.
  void _insertBuiltIn(CategoryDef def) {
    final rank = {for (var i = 0; i < builtInCategories.length; i++) builtInCategories[i].id: i};
    final mine = rank[def.id]!;
    var at = categories.length;
    for (var i = 0; i < categories.length; i++) {
      final r = rank[categories[i].id];
      if (r != null && r > mine) {
        at = i;
        break;
      }
    }
    categories.insert(at, Category(id: def.id, label: def.label, icon: def.icon));
  }

  // ---- Reading ----

  Category? category(String id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  Folder? folderOf(String component) {
    for (final f in folders.values) {
      if (f.apps.contains(component)) return f;
    }
    return null;
  }

  String? categoryOf(String component) => folderOf(component)?.category ?? assigned[component];

  bool _visible(String component) => apps.containsKey(component) && !hidden.contains(component);

  /// A folder's apps that are installed and not hidden, in the folder's order.
  List<AppInfo> folderApps(Folder f) {
    final list = [
      for (final c in f.apps)
        if (_visible(c)) apps[c]!,
    ];
    if (sort != SortMode.custom) list.sort(_compareApps);
    return list;
  }

  final _items = <String, List<DrawerItem>>{};

  /// What a category's grid shows, in the current sort order.
  List<DrawerItem> items(String categoryId) => _items[categoryId] ??= _buildItems(categoryId);

  List<DrawerItem> _buildItems(String categoryId) {
    final inFolders = {for (final f in folders.values) ...f.apps};
    final appItems = <DrawerItem>[
      for (final e in assigned.entries)
        if (e.value == categoryId && _visible(e.key) && !inFolders.contains(e.key)) AppItem(apps[e.key]!),
    ];
    final folderItems = <DrawerItem>[
      for (final f in folders.values)
        if (f.category == categoryId) FolderItem(f, folderApps(f)),
    ];

    if (sort == SortMode.custom) {
      final all = [...folderItems, ...appItems];
      final index = {for (final (i, k) in (order[categoryId] ?? const <String>[]).indexed) k: i};
      // Items not placed by hand yet (new apps) go at the end, by name.
      all.sort((a, b) {
        final ia = index[a.key], ib = index[b.key];
        if (ia != null && ib != null) return ia.compareTo(ib);
        if (ia != null) return -1;
        if (ib != null) return 1;
        return _compareLabels(a.label, b.label);
      });
      return all;
    }
    folderItems.sort((a, b) => _compareLabels(a.label, b.label));
    appItems.sort((a, b) => _compareApps((a as AppItem).app, (b as AppItem).app));
    if (sort == SortMode.color) {
      for (final i in appItems) {
        IconCache.instance.load(i.key);
      }
    }
    return [...folderItems, ...appItems];
  }

  static int _compareLabels(String a, String b) => a.toLowerCase().compareTo(b.toLowerCase());

  int _compareApps(AppInfo a, AppInfo b) {
    final int by = switch (sort) {
      SortMode.install => b.installed.compareTo(a.installed),
      SortMode.usage => (launches[b.component] ?? 0).compareTo(launches[a.component] ?? 0),
      SortMode.color => _colorKey(a.component).compareTo(_colorKey(b.component)),
      SortMode.name || SortMode.custom => 0,
    };
    return by != 0 ? by : _compareLabels(a.label, b.label);
  }

  /// Colourful icons by hue, then greys from light to dark, then icons not loaded yet.
  double _colorKey(String component) {
    final c = IconCache.instance.color(component);
    if (c == null) return 1000;
    final hsv = HSVColor.fromColor(c);
    if (hsv.saturation < 0.2) return 500 + (1 - hsv.value) * 100;
    return hsv.hue;
  }

  /// Called when an icon's colour is new or different: keeps it for next time, and places the
  /// icon when sorting by colour.
  void iconColor(String component, Color color) {
    _colors[component] = color.toARGB32();
    _colorsSave?.cancel();
    _colorsSave = Timer(const Duration(seconds: 2), () async {
      // As the state's own save: one that fails is not an error of the moment it runs in.
      try {
        await saveColors();
      } on FileSystemException catch (e) {
        debugPrint('Could not save the icon colours: $e');
      }
    });
    if (sort != SortMode.color) return;
    _colorTimer ??= Timer(const Duration(milliseconds: 150), () {
      _colorTimer = null;
      _items.clear();
      notifyListeners();
    });
  }

  Timer? _colorTimer;

  /// Installed, visible apps whose name matches, best matches first.
  /// Searches [among] instead, when given (the app picker's list).
  List<AppInfo> search(String query, {Iterable<AppInfo>? among}) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final hits = [
      for (final a in among ?? apps.values)
        if (!hidden.contains(a.component) && a.label.toLowerCase().contains(q)) a,
    ];
    int rank(AppInfo a) {
      final l = a.label.toLowerCase();
      if (l.startsWith(q)) return 0;
      if (l.split(' ').any((w) => w.startsWith(q))) return 1;
      return 2;
    }

    hits.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      return r != 0 ? r : _compareLabels(a.label, b.label);
    });
    return hits;
  }

  // ---- Search by index ----

  static const _letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

  /// Accented Latin letters, filed under their plain letter.
  static const _accents = {
    'A': 'ÀÁÂÃÄÅĀĂĄ',
    'C': 'ÇĆĈĊČ',
    'D': 'ĎĐ',
    'E': 'ÈÉÊËĒĔĖĘĚ',
    'G': 'ĜĞĠĢ',
    'I': 'ÌÍÎÏĨĪĬĮİ',
    'L': 'ĹĻĽĿŁ',
    'N': 'ÑŃŅŇ',
    'O': 'ÒÓÔÕÖØŌŎŐ',
    'R': 'ŔŖŘ',
    'S': 'ŚŜŞŠ',
    'T': 'ŢŤŦ',
    'U': 'ÙÚÛÜŨŪŬŮŰŲ',
    'Y': 'ÝŸŶ',
    'Z': 'ŹŻŽ',
  };

  /// The index letter a name is under by its first letter, A to Z, or # for anything else
  /// (digits, symbols, other scripts).
  static String indexLetter(String label) {
    final t = label.trim();
    if (t.isEmpty) return '#';
    final c = t[0].toUpperCase();
    if (_letters.contains(c)) return c;
    for (final e in _accents.entries) {
      if (e.value.contains(c)) return e.key;
    }
    return '#';
  }

  /// The index letter an app is under: A to Z by the first letter of its name ([indexLetter]);
  /// else where Android files it ([AppInfo.index]): a kana row, a zhuyin symbol or a pinyin
  /// initial, as fits Drawer's language; else #.
  static String indexLetterOf(AppInfo app) {
    final latin = indexLetter(app.label);
    if (latin != '#') return latin;
    final index = app.index;
    return index == null || index.isEmpty ? '#' : index;
  }

  /// The index letters that have apps: A to Z, then the others (kana rows, zhuyin) in their
  /// order, which is that of their code points, then #.
  List<String> get indexLetters {
    final have = {for (final a in visibleApps) indexLetterOf(a)};
    final latin = _letters.split('');
    final others = [
      for (final l in have)
        if (l != '#' && !latin.contains(l)) l,
    ]..sort();
    return [
      for (final l in latin)
        if (have.contains(l)) l,
      ...others,
      if (have.contains('#')) '#',
    ];
  }

  /// Visible apps under an index letter, from every category, by name.
  List<AppInfo> appsUnder(String letter) => [
    for (final a in visibleApps)
      if (indexLetterOf(a) == letter) a,
  ];

  List<AppInfo> get hiddenApps => [
    for (final c in hidden)
      if (apps.containsKey(c)) apps[c]!,
  ]..sort((a, b) => _compareLabels(a.label, b.label));

  /// Visible apps, by name: for pickers.
  List<AppInfo> get visibleApps => [
    for (final a in apps.values)
      if (!hidden.contains(a.component)) a,
  ]..sort((a, b) => _compareLabels(a.label, b.label));

  int countIn(String categoryId) => items(categoryId).length;

  // ---- Using apps ----

  /// Whether the drawer has left, for an app it opened or closed by a pull: nothing of it is
  /// drawn until it is back (see [beforeLaunch]).
  final away = ValueNotifier<bool>(false);

  /// Whether the picture of the wallpaper is drawn by itself under everything: while the
  /// drawer is away for an app it opened, and as it opens again, over the picture.
  final backdrop = ValueNotifier<bool>(false);

  /// Called, and waited for, before an app is opened; [launchFailed] when it then did not
  /// open. The App page takes the drawer off screen there: what Android keeps of an app left
  /// behind, a picture of its screen which it shows first when the app is back, is then
  /// without the drawer, which can open again after it (see `_DrawerPageState._leave`).
  Future<void> Function()? beforeLaunch;
  VoidCallback? launchFailed;

  Future<void> launch(AppInfo app, {Rect? bounds}) async {
    launches[app.component] = (launches[app.component] ?? 0) + 1;
    _save();
    if (sort == SortMode.usage) {
      _items.clear();
      // Re-sort after the app has opened, so icons do not jump under the finger.
      Future.delayed(const Duration(milliseconds: 600), notifyListeners);
    }
    await beforeLaunch?.call();
    var opened = false;
    try {
      opened = await Native.launch(app.component, bounds: bounds);
    } finally {
      if (!opened) launchFailed?.call();
    }
  }

  void setLastCategory(String id) {
    if (lastCategory == id) return;
    lastCategory = id;
    _save();
  }

  // ---- Arranging ----

  void setSort(SortMode mode) {
    if (mode == sort) return;
    if (mode == SortMode.custom) {
      useCustomOrder();
      return;
    }
    sort = mode;
    _changed();
  }

  /// Switches to custom order, starting from what is on screen now.
  void useCustomOrder() {
    if (sort == SortMode.custom) return;
    for (final c in categories) {
      order[c.id] = [for (final i in items(c.id)) i.key];
    }
    for (final f in folders.values) {
      final shown = [for (final a in folderApps(f)) a.component];
      final rest = [
        for (final c in f.apps)
          if (!shown.contains(c)) c,
      ];
      f.apps
        ..clear()
        ..addAll([...shown, ...rest]);
    }
    sort = SortMode.custom;
    _changed();
  }

  /// Puts [key] where [targetKey] is, in a category's custom order.
  void reorder(String categoryId, String key, String targetKey) {
    if (key == targetKey) return;
    useCustomOrder();
    final keys = [for (final i in items(categoryId)) i.key];
    final to = keys.indexOf(targetKey);
    if (to < 0) return;
    keys.remove(key);
    keys.insert(to.clamp(0, keys.length), key);
    order[categoryId] = keys;
    _changed();
  }

  /// Puts an app or a folder ([key]) at [index] among the icons of a category, in custom order:
  /// from the same category, from another one, or out of a folder.
  void placeAt(String categoryId, String key, int index) {
    useCustomOrder();
    final keys = [for (final i in items(categoryId)) i.key]..remove(key);
    final from = categoryOfKey(key);
    if (key.startsWith('folder:')) {
      folders[key.substring(7)]!.category = categoryId;
    } else {
      folderOf(key)?.apps.remove(key);
      assigned[key] = categoryId;
    }
    if (from != null && from != categoryId) order[from]?.remove(key);
    keys.insert(index.clamp(0, keys.length), key);
    order[categoryId] = keys;
    _changed();
  }

  /// The icon of [key] (an app's component, or a folder's key), as a category shows it; null
  /// for an app that does not show (hidden, or gone).
  DrawerItem? itemOf(String key) {
    if (key.startsWith('folder:')) {
      final f = folders[key.substring(7)];
      return f == null ? null : FolderItem(f, folderApps(f));
    }
    final app = apps[key];
    return app == null || !_visible(key) ? null : AppItem(app);
  }

  /// Moves an app or a folder to another category (at the end of it).
  void moveToCategory(String key, String categoryId) {
    final from = categoryOfKey(key);
    if (from == categoryId) return;
    if (key.startsWith('folder:')) {
      folders[key.substring(7)]!.category = categoryId;
    } else {
      folderOf(key)?.apps.remove(key);
      assigned[key] = categoryId;
    }
    if (from != null) order[from]?.remove(key);
    if (sort == SortMode.custom) (order[categoryId] ??= []).add(key);
    _changed();
  }

  String? categoryOfKey(String key) =>
      key.startsWith('folder:') ? folders[key.substring(7)]?.category : categoryOf(key);

  void hide(String component) {
    hidden.add(component);
    _changed();
  }

  void unhide(String component) {
    hidden.remove(component);
    _changed();
  }

  // ---- Folders ----

  Folder createFolder(String categoryId, {String? name, List<String> apps = const []}) {
    var n = 1;
    while (folders.containsKey('f$n')) {
      n++;
    }
    final folder = Folder(id: 'f$n', name: name ?? tr.folder, category: categoryId);
    folders[folder.id] = folder;
    if (sort == SortMode.custom) {
      final keys = order[categoryId] ??= [for (final i in items(categoryId)) i.key];
      // In place of its first app, or at the end.
      final at = apps.isEmpty ? -1 : keys.indexOf(apps.first);
      at < 0 ? keys.add(folder.key) : keys.insert(at, folder.key);
    }
    for (final c in apps) {
      _putInFolder(folder, c);
    }
    _changed();
    return folder;
  }

  void addToFolder(String folderId, String component) {
    _putInFolder(folders[folderId]!, component);
    _changed();
  }

  void _putInFolder(Folder folder, String component) {
    final old = folderOf(component);
    if (old == folder) return;
    old?.apps.remove(component);
    final from = assigned[component];
    if (from != null) order[from]?.remove(component);
    assigned[component] = folder.category;
    folder.apps.add(component);
  }

  /// Takes an app out of its folder; it goes next to the folder.
  void removeFromFolder(String component) {
    final folder = folderOf(component);
    if (folder == null) return;
    folder.apps.remove(component);
    assigned[component] = folder.category;
    final keys = order[folder.category];
    if (keys != null) {
      final at = keys.indexOf(folder.key);
      at < 0 ? keys.add(component) : keys.insert(at + 1, component);
    }
    _changed();
  }

  void renameFolder(String folderId, String name) {
    // Blank is allowed: the folder then shows without a label.
    folders[folderId]!.name = name.trim();
    _changed();
  }

  /// Removes a folder; its apps take its place in the category.
  void ungroup(String folderId) {
    final folder = folders.remove(folderId);
    if (folder == null) return;
    for (final c in folder.apps) {
      assigned[c] = folder.category;
    }
    final keys = order[folder.category];
    if (keys != null) {
      final at = keys.indexOf(folder.key);
      keys.remove(folder.key);
      keys.insertAll(at < 0 ? keys.length : at, folder.apps);
    }
    _changed();
  }

  /// Puts an app at [index] among the apps of a folder that show, in custom order. Hidden apps
  /// keep their places among them.
  void placeInFolder(String folderId, String component, int index) {
    useCustomOrder();
    final f = folders[folderId]!;
    if (folderOf(component) != f) _putInFolder(f, component);
    f.apps.remove(component);
    final shown = [
      for (final (i, c) in f.apps.indexed)
        if (_visible(c)) i,
    ];
    final i = index < 0 ? 0 : index;
    final at = i < shown.length ? shown[i] : (shown.isEmpty ? f.apps.length : shown.last + 1);
    f.apps.insert(at, component);
    _changed();
  }

  // ---- Categories ----

  /// Built-in categories not in the bar, for "Add category".
  List<CategoryDef> get missingBuiltIns => [
    for (final d in builtInCategories)
      if (category(d.id) == null) d,
  ];

  /// Adds a built-in category ([def]) or a custom one ([label]).
  Category addCategory({CategoryDef? def, String? label, String icon = 'folder'}) {
    final Category c;
    if (def != null) {
      removedCategories.remove(def.id);
      _insertBuiltIn(def);
      c = category(def.id)!;
    } else {
      var n = 1;
      while (category('custom$n') != null) {
        n++;
      }
      c = Category(
        id: 'custom$n',
        label: (label ?? '').trim().isEmpty ? tr.newCategoryName : label!.trim(),
        icon: icon,
      );
      categories.add(c);
    }
    _changed();
    return c;
  }

  /// Apps auto sorting would put in [categoryId] that are somewhere else now.
  List<AppInfo> appsBelongingTo(String categoryId) => [
    for (final a in apps.values)
      if (categoryOf(a.component) != categoryId && classify(a) == categoryId) a,
  ];

  void moveAppsTo(Iterable<String> components, String categoryId) {
    for (final c in components) {
      folderOf(c)?.apps.remove(c);
      final from = assigned[c];
      if (from != null) order[from]?.remove(c);
      assigned[c] = categoryId;
    }
    _changed();
  }

  void renameCategory(String id, String label) {
    if (label.trim().isEmpty) return;
    category(id)!.label = label.trim();
    _changed();
  }

  void setCategoryIcon(String id, String icon) {
    category(id)!.icon = icon;
    _changed();
  }

  /// [to] is the index after [from] has been taken out.
  void reorderCategories(int from, int to) {
    categories.insert(to, categories.removeAt(from));
    _changed();
  }

  /// Removes a category; its apps and folders go to [moveTo].
  void removeCategory(String id, {String? moveTo}) {
    if (categories.length <= 1) return;
    final dest = moveTo ?? categories.firstWhere((c) => c.id != id).id;
    for (final e in assigned.entries.toList()) {
      if (e.value == id) assigned[e.key] = dest;
    }
    for (final f in folders.values) {
      if (f.category == id) f.category = dest;
    }
    final moved = order.remove(id);
    if (moved != null && sort == SortMode.custom) (order[dest] ??= []).addAll(moved);
    categories.removeWhere((c) => c.id == id);
    if (builtInCategory(id) != null) removedCategories.add(id);
    if (lastCategory == id) lastCategory = dest;
    _changed();
  }

  /// "Reorder apps": sorts every app outside a folder again.
  void autoSortAgain() {
    final inFolders = {for (final f in folders.values) ...f.apps};
    assigned.removeWhere((c, _) => !inFolders.contains(c));
    removedCategories.clear();
    setApps(apps.values.toList());
  }

  /// Replaces categories, folders, order and hidden apps at once (an import). Built-in
  /// categories left out count as removed, so new apps go to a broader category that is
  /// there instead of bringing them back. Apps the arrangement does not place are sorted
  /// automatically. Sorting becomes Custom, so the order is kept as given.
  void replaceArrangement({
    required List<Category> categories,
    required Map<String, String> assigned,
    required Map<String, Folder> folders,
    required Map<String, List<String>> order,
    required Set<String> hidden,
    Map<String, int> launches = const {},
  }) {
    final ids = {for (final c in categories) c.id};
    this.categories = categories;
    removedCategories = {
      for (final d in builtInCategories)
        if (!ids.contains(d.id)) d.id,
    };
    this.assigned = assigned;
    this.folders = folders;
    this.order = order;
    this.hidden = hidden;
    this.launches = {...this.launches, ...launches};
    sort = SortMode.custom;
    if (!ids.contains(lastCategory)) lastCategory = categories.first.id;
    setApps(apps.values.toList());
  }

  // ---- Settings ----

  void setColumns(int n) {
    columns = n.clamp(3, 7);
    _changed();
  }

  void setBarPosition(BarPosition v) {
    barPosition = v;
    _changed();
  }

  void setStackFromBottom(bool v) {
    stackFromBottom = v;
    _changed();
  }

  void setMoveIconsDown(bool v) {
    moveIconsDown = v;
    _changed();
  }

  void setShowLabels(bool v) {
    showLabels = v;
    _changed();
  }

  void setCategoryLabels(bool v) {
    categoryLabels = v;
    _changed();
  }

  void setSearchByIndex(bool v) {
    searchByIndex = v;
    _changed();
  }

  void setGestures(bool v) {
    gestures = v;
    _changed();
  }

  void setHideFromRecents(bool v) {
    hideFromRecents = v;
    _changed();
  }

  /// Draws icons from an icon pack (null: the apps' own), loading them all again.
  void setIconPack(String? pack, {String? label}) {
    if (pack == iconPack) return;
    iconPack = pack;
    iconPackLabel = pack == null ? null : label;
    IconCache.instance.setPack(pack);
    for (final a in apps.values) {
      IconCache.instance.load(a.component);
    }
    _changed();
  }

  void setAppearance(Appearance v) {
    if (v == appearance) return;
    final recolor = v.materialYou && (!appearance.materialYou || v.wallpaper != appearance.wallpaper);
    appearance = v;
    _measureWallpaper();
    _changed();
    if (recolor) refreshAccent();
  }
}

/// What is wrong with a file given as a backup.
enum BackupProblem {
  /// It is not a backup of Drawer's.
  notABackup,

  /// It was made by a newer Drawer than this one.
  newer,
}

/// Thrown by [DrawerStore.importBackup].
class BackupException implements Exception {
  const BackupException(this.problem);
  final BackupProblem problem;

  @override
  String toString() => 'BackupException(${problem.name})';
}

/// The Material You tint for a picture (of the wallpaper): of its main colour, as Material
/// finds it; null if the picture cannot be read.
Future<Accent?> accentOfPicture(String path) async {
  try {
    final file = File(path);
    if (!file.existsSync()) return null;
    final picture = FileImage(file);
    return Accent(
      (await ColorScheme.fromImageProvider(provider: picture)).primary,
      (await ColorScheme.fromImageProvider(provider: picture, brightness: Brightness.dark)).primary,
    );
  } catch (e) {
    debugPrint('Could not find the colour of $path: $e');
    return null;
  }
}

/// How many bands [pictureLuminance] measures, from the picture's top to its bottom.
const lightBands = 24;

/// How light a picture is in each of [lightBands] bands from its top to its bottom, 0 (black)
/// to 1 (white), as the eye sees it (linear luminance); null if it cannot be read.
Future<List<double>?> pictureLuminance(String path) async {
  try {
    final file = File(path);
    if (!file.existsSync()) return null;
    // A few pixels a band are enough for an average, and cheap to read back.
    final codec = await ui.instantiateImageCodec(
      await file.readAsBytes(),
      targetWidth: 8,
      targetHeight: lightBands,
      allowUpscaling: false,
    );
    final image = (await codec.getNextFrame()).image;
    final rgba = (await image.toByteData())!.buffer.asUint8List();
    final width = image.width, height = image.height;
    image.dispose();
    codec.dispose();
    final sums = List.filled(lightBands, 0.0), counts = List.filled(lightBands, 0);
    for (var y = 0; y < height; y++) {
      final band = y * lightBands ~/ height;
      for (var x = 0; x < width; x++) {
        final i = (y * width + x) * 4;
        sums[band] += Color.fromARGB(255, rgba[i], rgba[i + 1], rgba[i + 2]).computeLuminance();
        counts[band]++;
      }
    }
    // A picture shorter than the bands leaves some empty: they take the one above.
    final bands = <double>[];
    for (var b = 0; b < lightBands; b++) {
      bands.add(counts[b] > 0 ? sums[b] / counts[b] : (bands.isEmpty ? 0.5 : bands.last));
    }
    return bands;
  } catch (e) {
    debugPrint('Could not measure $path: $e');
    return null;
  }
}
