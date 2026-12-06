import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../l10n/labels.dart';
import '../native.dart';
import '../appearance.dart';
import '../store.dart';
import 'covering.dart';
import 'glass.dart';
import 'moving.dart';
import 'popup.dart' show MenuHold;
import 'settings_page.dart';
import 'sheets.dart';
import 'side_bar.dart';
import 'tiles.dart';

/// The App page: category title, search and menu on top; the current category's icons;
/// the category bar on the side. Swipe sideways to change category.
class DrawerPage extends StatefulWidget {
  const DrawerPage({super.key, required this.store});
  final DrawerStore store;

  @override
  State<DrawerPage> createState() => _DrawerPageState();
}

/// The picture of the wallpaper (blurred, with Blur), dimmed in dark appearance: behind the
/// App page, which the glass bends, and by itself while the drawer is away for an app it
/// opened. [appearance] has a picture.
class WallpaperBackdrop extends StatelessWidget {
  const WallpaperBackdrop({super.key, required this.appearance, required this.brightness});
  final Appearance appearance;
  final Brightness brightness;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image.file(
        File(appearance.background!),
        fit: BoxFit.cover,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
      ),
      ColoredBox(color: appearance.pictureOverlay(brightness)),
    ],
  );
}

class _DrawerPageState extends State<DrawerPage> with TickerProviderStateMixin, WidgetsBindingObserver {
  DrawerStore get store => widget.store;

  PageController? _pages;

  /// The open category. Changing it rebuilds only what shows it (the category bar), not the
  /// pages: a swipe changes it half way, and rebuilding both pages' grids then made the swipe
  /// stutter.
  final _open = ValueNotifier<String?>(null);
  String? get _current => _open.value;
  set _current(String? id) => _open.value = id;

  bool _searching = false;

  /// The index letter whose apps are shown, while searching by index.
  String? _letter;
  final _query = TextEditingController();
  StreamSubscription<String?>? _changes;
  Timer? _reload;

  // ---- Opening ----

  /// The drawer opening, from 0 to 1: the page fades in over the wallpaper, its icons come up
  /// into place, growing a little, and the category bar slides in from its edge. Android (or
  /// the launcher) animates the window itself; this is what is in it, which the window,
  /// see-through over the wallpaper, leaves to the app.
  ///
  /// It opens so when it starts, and when it is back after it left by itself: for an app it
  /// opened, or closed by a pull or with Back. Not when it is back from elsewhere (after
  /// Home, say):
  /// Android keeps a snapshot of an app left behind, and shows that first when the app is
  /// back, until the app has drawn. That snapshot has the drawer open in it, and opening
  /// under it would show the drawer open, gone, then opening. When it leaves by itself the
  /// drawer first takes itself off screen ([_leave]), so the snapshot is without it; and it
  /// opens once its own first frame is on screen ([_onShown]), not under the snapshot.
  late final AnimationController _enter =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 520))
        ..addStatusListener((status) {
          if (status != AnimationStatus.completed || !mounted) return;
          // The page has its own picture of the wallpaper again.
          store.backdrop.value = false;
          // What looks where it is on the wallpaper (WallpaperRegion) looked while it was still
          // on its way: build it again, so that it looks from where it has come to rest.
          setState(() {});
        });

  /// The start: opens once the picture of the wallpaper is there to fade in with the rest,
  /// or after a moment without it.
  void _openWhenReady() {
    final picture = store.appearance.background;
    if (picture == null) return _play(_enter);
    void open() {
      if (_ready == null || !mounted) return;
      _ready?.cancel();
      _ready = null;
      _play(_enter);
    }

    _ready = Timer(const Duration(milliseconds: 300), open);
    precacheImage(FileImage(File(picture)), context, onError: (_, _) {}).then((_) => open());
  }

  Timer? _ready;

  /// Takes the drawer off screen before it opens an app or closes, and waits for the frame
  /// without it. If nothing then covers the drawer (the app opened beside it, in a split
  /// screen), the drawer comes back by itself.
  ///
  /// For an app the picture of the wallpaper stays ([picture]), as if the drawer had left
  /// the wallpaper behind: Android's snapshot is then that picture, and the drawer opens
  /// again over it ([_comeBack]), with no change of what is behind. Closed by a pull, the
  /// picture has faded away with the rest already.
  Future<void> _leave({bool picture = true}) async {
    store.away.value = true;
    store.backdrop.value = picture;
    _covered = false;
    _enter.value = 0;
    _stay?.cancel();
    _stay = Timer(const Duration(milliseconds: 800), _comeBack);
    await WidgetsBinding.instance.endOfFrame;
  }

  /// Flutter's first frame on a new surface is on screen (see [Native.onShown]): back from
  /// where it left for, the drawer opens.
  void _onShown() {
    if (store.away.value && _covered) _comeBack();
  }

  /// Back from where it left for (or the app did not open): the drawer opens again.
  void _comeBack() {
    _stay?.cancel();
    _stay = null;
    if (!store.away.value) return;
    store.away.value = false;
    // In place again, should it be back without having been in the background.
    _settle.stop();
    _pull.value = 0;
    _closing = false;
    // Over the picture of the wallpaper, there from the first frame: as Android swaps its
    // snapshot for the drawer, the real wallpaper is gone for a few frames, and what is
    // see-through then shows black.
    store.backdrop.value = true;
    _play(_enter);
  }

  /// Whether the drawer is closing: the page then fades away altogether.
  bool _closing = false;

  /// Brings the drawer back when the app it opened does not cover it.
  Timer? _stay;

  /// Whether the drawer has been out of sight since it left for an app.
  bool _covered = false;

  /// A screen of the App page opening, from 0 to 1: search, the apps under an index letter,
  /// and the categories again after either. It comes up into place.
  late final AnimationController _swap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );

  /// Plays [animation] from its start, or skips to its end when Android is set to remove
  /// animations.
  void _play(AnimationController animation) {
    if (WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations) {
      animation.value = 1;
    } else {
      animation.forward(from: 0);
    }
  }

  /// [child], [from] away and scaled by [scale] at the start of [animation], and in its place
  /// at the end; it sets off [after] that much of the animation (0 to 1). Glass may be in
  /// [child], so it is moved, not faded: faded by itself, glass loses sight of what is behind
  /// it.
  Widget _arriving(
    Animation<double> animation,
    Widget child, {
    required Offset from,
    double scale = 1,
    double after = 0,
  }) {
    final curve = Interval(after, 1, curve: Curves.easeOutCubic);
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final left = 1 - curve.transform(animation.value);
        return Transform.translate(
          offset: from * left,
          child: Transform.scale(scale: 1 - (1 - scale) * left, child: child),
        );
      },
    );
  }

  // ---- Gesture support: pull the drawer down to close it ----

  /// How far the drawer is pulled down, in logical pixels; it follows the finger.
  final _pull = ValueNotifier<double>(0);

  /// Animates [_pull] back up, or down and out, when the finger lifts.
  late final AnimationController _settle =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 200))..addListener(
        () => _pull.value =
            _settleFrom + (_settleTo - _settleFrom) * Curves.easeOutCubic.transform(_settle.value),
      );
  double _settleFrom = 0, _settleTo = 0;

  /// Past this, letting go closes the drawer.
  static const _closeAt = 100.0;

  bool get _gestures => store.gestures && !_searching;

  void _drag(double dy) {
    if (!_gestures) return;
    if (_settle.isAnimating) _settle.stop();
    final was = _pull.value;
    _pull.value = max(0, was + dy);
    if (was < _closeAt && _pull.value >= _closeAt) HapticFeedback.lightImpact();
  }

  void _release(double velocity) {
    final pull = _pull.value;
    if (pull <= 0) return;
    if (pull >= _closeAt || (velocity > 800 && pull > 16)) {
      _close();
    } else {
      _animatePull(0);
    }
  }

  /// Closes the drawer, after a pull or with Back: it goes down and fades away, and once it
  /// is gone from the screen Android puts it in the background (see `popSystemNavigator` in
  /// MainActivity.kt), from where it opens again.
  void _close() {
    if (_closing) return;
    // As the Home app there is no screen behind to close to: the App page is the home
    // screen. A pull springs back, and Back does nothing, as on a launcher's home screen.
    if (Native.home.value) {
      if (_pull.value > 0) _animatePull(0);
      return;
    }
    _closing = true;
    _animatePull(MediaQuery.sizeOf(context).height).then((_) async {
      await _leave(picture: false);
      SystemNavigator.pop();
    });
  }

  TickerFuture _animatePull(double to) {
    _settleFrom = _pull.value;
    _settleTo = to;
    return _settle.forward(from: 0);
  }

  /// Overscrolling a grid at its top pulls the drawer; scrolling back up undoes it.
  bool _onScroll(ScrollNotification n) {
    // What scrolls carries glass with it: the title bars' buttons, glass folders.
    if (n is ScrollUpdateNotification) _glassFollows();
    if (n.metrics.axis == Axis.horizontal) {
      // The pages, sliding: drawn as they slide (see [_freeze]).
      if (n is ScrollStartNotification || n is ScrollEndNotification) {
        _paging = n is ScrollStartNotification;
        _freeze();
      }
      return false;
    }
    if (!_gestures) return false;
    if (n is OverscrollNotification && n.dragDetails != null) {
      if (n.overscroll < 0 || _pull.value > 0) _drag(-n.overscroll);
    } else if (n is ScrollUpdateNotification && n.dragDetails != null && _pull.value > 0) {
      final delta = n.scrollDelta ?? 0;
      if (delta > 0) _drag(-delta);
    } else if (n is ScrollEndNotification) {
      _release(n.dragDetails?.primaryVelocity ?? 0);
    }
    return false;
  }

  // Once the drawer is in the background, put it back in place for next time (and on its
  // apps: [_backToApps], told by Android). Having left by itself, it opens again once its
  // first frame is back on screen ([_onShown]; or a moment after it is back, should that never
  // be told), or when it is back in front without having been covered at all.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final away = store.away.value;
    if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) {
      _settle.stop();
      _pull.value = 0;
      _closing = false;
      if (away) {
        _covered = true;
        _stay?.cancel();
      }
    } else if (state == AppLifecycleState.inactive) {
      if (away && _covered) {
        _stay?.cancel();
        _stay = Timer(const Duration(milliseconds: 700), _comeBack);
      } else if (away) {
        // The app is opening over the drawer: give it longer to cover it.
        _stay?.cancel();
        _stay = Timer(const Duration(milliseconds: 2500), _comeBack);
      }
    } else if (state == AppLifecycleState.resumed) {
      // The app never covered the drawer (one that does not fill the screen).
      if (away && !_covered) _comeBack();
      store.refreshAccent();
      _checkWallpaper();
    }
  }

  /// Back to the apps, at once: what is open over them (a folder, Settings and its pages, a
  /// sheet, a popup, a dialog) is taken away, and search or a letter's apps closed. The
  /// category stays, as it was. For when the user leaves the drawer (Home, another app, the
  /// screen turned off), so that it is on its apps when they come back.
  ///
  /// Called as they leave ([Native.onLeft]), so that the picture Android keeps of the drawer,
  /// which it shows first when the drawer is back, is of its apps; and when Home is pressed as
  /// the Home app ([Native.onHome]), as Home leads to the home screen. Not for a screen the drawer
  /// opened and waits for (a file picker, the wallpaper's capture): Android does not tell of
  /// those, and the answer goes to what is open. Nor while a dialog is open that says or asks
  /// something only once ([onceDialogOpen]): it would be lost.
  ///
  /// The routes are taken off the navigator ([NavigatorState.removeRoute]), not popped: with
  /// no animation, and what waits for one is answered null, as when it is dismissed.
  void _backToApps() {
    if (!mounted || onceDialogOpen) return;
    // A long press menu still under the finger is drawn on the overlay, not a route.
    MenuHold.cancelHeld();
    final navigator = Navigator.of(context);
    // Down to the first route, the App page's own. Not by looking up the page's route
    // (ModalRoute.of): that would build the page again whenever anything opens over it.
    for (var i = 0; i < 50; i++) {
      Route<Object?>? top;
      // Pops nothing: finds the route on top.
      navigator.popUntil((route) {
        top = route;
        return true;
      });
      final route = top;
      if (route == null || route.isFirst) break;
      navigator.removeRoute(route);
    }
    if (_searching || _letter != null) {
      FocusManager.instance.primaryFocus?.unfocus();
      _rehome();
      setState(() {
        _searching = false;
        _query.clear();
        _letter = null;
      });
      _swap.value = 1;
    }
  }

  /// At the first start: asks for a picture of the wallpaper, for the glass to bend and
  /// blur. Once: it is there in Settings › Appearance afterwards.
  Future<void> _offerWallpaper() async {
    if (!store.askForWallpaper || capturingWallpaper) return;
    store.wallpaperAsked();
    if (store.appearance.wallpaper != null) return;
    await offerWallpaperSetup(context, store);
  }

  /// At the first start: offers to make Drawer the Home app, so that it opens when Home is
  /// pressed. Once: it is in Settings › System afterwards.
  Future<void> _offerHome() async {
    if (!store.askForHome) return;
    store.homeAsked();
    if (await Native.checkHome()) return;
    if (!mounted) return;
    await offerHomeSetup(context);
  }

  // ---- One picture of the page, while something comes over it ----

  /// Draws the page as one picture of itself while a sheet, a menu, a dialog, a folder or a
  /// Settings page comes in over it or goes out again ([CoverObserver]). The page is glass
  /// over a picture of the wallpaper, which takes the GPU many passes, and it would be drawn
  /// so again on every frame of what moves over it, though nothing in it changes: the ⋯
  /// menu's sheet came up haltingly for it, at any glass quality.
  ///
  /// Only for those frames (once what is over it is at rest nothing is drawn anyway), and
  /// only while the page itself is still: see [_freeze]. What changes it meanwhile takes
  /// the picture anew ([_onStore]).
  final _frozen = SnapshotController();
  CoverObserver? _covers;

  /// Whether the pages are being swiped, or are sliding to a category.
  bool _paging = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final covers = Navigator.of(context).widget.observers.whereType<CoverObserver>().firstOrNull;
    if (covers == _covers) return;
    _covers?.moving.removeListener(_freeze);
    _covers = covers?..moving.addListener(_freeze);
    _freeze();
  }

  /// Says whether the page is drawn as its picture now: while something moves over it, and
  /// nothing of its own does (it opening or closing, a screen of it coming in, a pull, its
  /// pages sliding), which has to be seen as it moves.
  void _freeze() {
    _frozen.allowSnapshotting =
        (_covers?.moving.value ?? false) &&
        !_enter.isAnimating &&
        !_swap.isAnimating &&
        !_settle.isAnimating &&
        _pull.value == 0 &&
        !_paging &&
        !store.away.value &&
        // Its icons sliding to new places (one hidden from a popup that is closing) are seen.
        IconMotion.sliding.value == 0;
  }

  void _onMoved(AnimationStatus _) => _freeze();

  /// Has the page's glass paint again in this frame, where something moves it without
  /// painting it: the page sliding back in from under Settings ([_RouteMoves]), the pages or
  /// a grid scrolling ([_onScroll]), a pull, a screen of it coming in. Without it, the glass is
  /// drawn a frame behind (see [repaintGlassUnder]). Once a frame, however many tell of it.
  ///
  /// Not while the page is drawn as its picture: its glass then is the picture's.
  void _glassFollows() {
    if (_followed || !mounted || _frozen.allowSnapshotting) return;
    final page = context.findRenderObject();
    if (page == null) return;
    _followed = true;
    repaintGlassUnder(page);
    WidgetsBinding.instance.addPostFrameCallback((_) => _followed = false);
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  bool _followed = false;

  /// The wallpaper already asked about, so each change is asked about once.
  int? _askedWallpaper;
  bool _checkingWallpaper = false;

  /// When the wallpaper changed since its picture was taken, offers to capture the new one.
  Future<void> _checkWallpaper() async {
    final a = store.appearance;
    if (_checkingWallpaper || capturingWallpaper || !a.askOnWallpaperChange) return;
    if (a.wallpaper == null || a.wallpaperId == null) return;
    _checkingWallpaper = true;
    try {
      final id = await Native.wallpaperId().catchError((Object _) => null);
      if (id == null || id == store.appearance.wallpaperId || id == _askedWallpaper) return;
      if (!mounted || capturingWallpaper) return;
      _askedWallpaper = id;
      await offerWallpaperCapture(context, store);
    } finally {
      _checkingWallpaper = false;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    store.addListener(_onStore);
    IconMotion.sliding.addListener(_freeze);
    _enter.addStatusListener(_onMoved);
    _swap.addStatusListener(_onMoved);
    _settle.addStatusListener(_onMoved);
    _pull.addListener(_freeze);
    _pull.addListener(_glassFollows);
    _swap.addListener(_glassFollows);
    store.away.addListener(_freeze);
    IconCache.instance.onColor = store.iconColor;
    Native.onShown = _onShown;
    Native.onLeft = _backToApps;
    Native.onHome = _backToApps;
    store.beforeLaunch = _leave;
    store.launchFailed = _comeBack;
    // Apps from last time are already in the store: show them now, refresh behind.
    _sync();
    _loadApps();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _openWhenReady();
      // A crash since last time: show what happened, to copy and send on.
      final crash = await Native.lastCrash().catchError((Object _) => null);
      if (crash != null && mounted) await showLastCrash(context, crash);
      if (mounted) await _offerWallpaper();
      if (mounted) await _offerHome();
      _checkWallpaper();
    });
    _changes = Native.packageChanges.listen((package) {
      if (package != null) {
        IconCache.instance.forget(package);
        forgetAppVersions(package);
      }
      // Installing sends several broadcasts in a row; reload once.
      _reload?.cancel();
      _reload = Timer(const Duration(milliseconds: 500), _loadApps);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _covers?.moving.removeListener(_freeze);
    store.away.removeListener(_freeze);
    _frozen.dispose();
    _ready?.cancel();
    _stay?.cancel();
    Native.onShown = null;
    Native.onLeft = null;
    Native.onHome = null;
    if (store.beforeLaunch == _leave) store.beforeLaunch = null;
    if (store.launchFailed == _comeBack) store.launchFailed = null;
    store.away.value = false;
    store.backdrop.value = false;
    _settle.dispose();
    _enter.dispose();
    _swap.dispose();
    _pull.dispose();
    _open.dispose();
    store.removeListener(_onStore);
    IconMotion.sliding.removeListener(_freeze);
    _changes?.cancel();
    _reload?.cancel();
    _pages?.dispose();
    _query.dispose();
    super.dispose();
  }

  /// Drawer's language has changed (the phone's, or the one set for Drawer in Android's
  /// settings): Android names the apps in the new one, so they are listed again.
  @override
  void didChangeLocales(List<Locale>? locales) => _loadApps();

  Future<void> _loadApps() async {
    try {
      final apps = await Native.getApps();
      store.setApps(apps);
      store.cacheApps(apps);
      // Every icon, in the background (Android keeps them on disk): categories then open
      // with their icons, and colour sorting knows every colour.
      for (final a in apps) {
        IconCache.instance.load(a.component);
      }
    } catch (e) {
      debugPrint('Could not list apps: $e');
    }
  }

  int _indexOf(String? id) {
    final i = store.categories.indexWhere((c) => c.id == id);
    return i < 0 ? 0 : i;
  }

  void _onStore() {
    // A picture of the page, if it is one now, is taken anew.
    _frozen.clear();
    setState(_sync);
  }

  /// Without a picture of the wallpaper, Android draws the real one behind the App page,
  /// toned down for light or dark: tell it when that changes.
  int? _sentWindowColor;
  void _sendWindowColor(Brightness brightness) {
    final color = store.appearance.windowColor(brightness);
    if (color == _sentWindowColor) return;
    _sentWindowColor = color;
    Native.setWindowLook(color).catchError((Object e) => debugPrint('$e'));
  }

  /// Tells Android whether the drawer is on its Recents screen, when that changes.
  bool? _sentHideFromRecents;
  void _sendHideFromRecents() {
    final hide = store.hideFromRecents;
    if (hide == _sentHideFromRecents) return;
    _sentHideFromRecents = hide;
    Native.setHideFromRecents(hide).catchError((Object e) => debugPrint('$e'));
  }

  /// Keeps the same category on screen when categories are added, removed or reordered.
  void _sync() {
    final cats = store.categories;
    if (cats.isEmpty) return;
    if (store.category(_current ?? '') == null) {
      _current = store.category(store.lastCategory ?? '') != null ? store.lastCategory : cats.first.id;
    }
    final pages = _pages;
    if (pages == null) {
      _pages = PageController(initialPage: _indexOf(_current), keepPage: false);
    } else if (pages.hasClients) {
      final want = _indexOf(_current);
      if (pages.page?.round() != want) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (pages.hasClients) pages.jumpToPage(want);
        });
      }
    }
  }

  /// Whether the pager is being put next to the category to open (see [_openCategory]).
  bool _nearing = false;

  void _openCategory(String id) {
    final pages = _pages;
    if (pages == null) return;
    if (!pages.hasClients) {
      // The pages are not on screen (a letter's apps are): they come back on this one.
      _setCurrent(id);
      _closeLetter();
      return;
    }
    final to = _indexOf(id);
    final at = pages.page ?? to.toDouble();
    final from = at.round();
    // Its page slides in, from the side it is on. From further away than the next page, the
    // slide starts at the page before it: sliding past all those between would build each.
    if ((to - from).abs() > 1) {
      _nearing = true;
      pages.jumpToPage(to > from ? to - 1 : to + 1);
      _nearing = false;
    }
    // Unless it is there already. Wherever the pages are between two (on their way to
    // another category, opened a moment ago by a lens dragged along the bar): the nearest
    // may be this one while they are still going to that other.
    if ((to - at).abs() > 0.001) {
      pages.animateToPage(to, duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
    }
    _setCurrent(id);
  }

  void _setCurrent(String id) {
    if (_current == id) return;
    // The room made for an icon in hand was on the page that is left.
    IconMotion.closeRoom();
    _current = id;
    store.setLastCategory(id);
  }

  void _openLetter(String letter) {
    if (_letter == letter) return;
    setState(() => _letter = letter);
    _play(_swap);
  }

  void _closeLetter() {
    if (_letter == null) return;
    _rehome();
    setState(() => _letter = null);
    _play(_swap);
  }

  /// Before the pages are put back on screen (search, or a letter's apps, were in their
  /// place): they come back on the open category. Pages put back start where their
  /// controller was made for, which is the category the drawer started on.
  void _rehome() {
    final old = _pages;
    if (old == null || old.hasClients) return;
    _pages = PageController(initialPage: _indexOf(_current), keepPage: false);
    old.dispose();
  }

  void _openSearch() {
    setState(() => _searching = true);
    _play(_swap);
  }

  void _closeSearch() {
    FocusScope.of(context).unfocus();
    _rehome();
    setState(() {
      _searching = false;
      _query.clear();
    });
    _play(_swap);
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    _sendWindowColor(brightness);
    _sendHideFromRecents();
    final letter = store.searchByIndex ? _letter : null;
    // What is straight on the wallpaper (the status bar's icons, the title, icon labels) is
    // light or dark as the wallpaper behind it needs, when a picture of it tells; else as the
    // appearance. Here for the wallpaper as a whole; each WallpaperRegion below looks behind
    // itself.
    final tone = store.darkWallpaper(brightness);
    final media = MediaQuery.of(context);
    final dark =
        store.darkWallpaper(brightness, to: media.padding.top / media.size.height) ??
        brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Status bar icons that read on the light or dark appearance.
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: PopScope(
        // Back closes search, then the apps under a letter, then the drawer: as a pull does,
        // not at once, so that it is gone from the screen before Android takes it away, and
        // opens again when it is back.
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (_searching) {
            _closeSearch();
          } else if (letter != null) {
            _closeLetter();
          } else {
            _close();
          }
        },
        // Pulled down, the whole page fades, the picture with it: the home screen's wallpaper
        // shows through as the drawer goes. Opening, it fades in the same way.
        child: _RouteMoves(
          onMove: _glassFollows,
          child: ListenableBuilder(
            listenable: Listenable.merge([_pull, _enter]),
            builder: (context, page) => Opacity(
              opacity:
                  (1 - _pull.value / 400).clamp(_closing ? 0.0 : 0.2, 1.0) *
                  const Interval(0, 0.6, curve: Curves.easeOut).transform(_enter.value),
              child: page,
            ),
            // The glass bends the picture of the wallpaper drawn behind the page (Android draws
            // the real wallpaper outside Flutter, where nothing can blur it). All of the page's
            // glass reads what is behind it together: each read on its own would end the GPU's
            // render pass and copy the screen (see glass.dart). With the package's hoisting
            // ([GlassBackdropGroup.hoisted]) the blur of all the group's glass is drawn
            // together, right over the picture, and its bending shares one copy of the screen,
            // however many title bars are on screen. Nothing may lie under that glass but the
            // picture: what is painted between the two is not blurred by it. The bars, which
            // the icons pass under, and each grid, which is cut off where it scrolls, are groups
            // of their own for that ([overBottom], [atSide], [ItemGrid]). The group is inside
            // the fade above, which would keep glass under it out of a group around both.
            child: _dropFromElsewhere(
              SnapshotWidget(
                controller: _frozen,
                mode: SnapshotMode.permissive,
                autoresize: true,
                child: OverWallpaper(
                  picture: store.appearance.background != null,
                  child: GlassBackdropGroup.hoisted(
                    backdrop: Positioned.fill(child: _background(brightness) ?? const SizedBox.shrink()),
                    overlay: Positioned.fill(
                      child: WallpaperTone(
                        dark: tone,
                        child: Builder(builder: _scaffold),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Takes an icon dropped where nothing else on [page] takes it, when the others have made
  /// room for it: it goes there. Else an icon from elsewhere: an app dragged out of an open
  /// folder (which has closed for it: `FolderRoute`), or an icon from another category, held
  /// over this one in the bar to open it ([CategorySlot]). It goes to the category on screen;
  /// out of a folder of that category, next to the folder. What is held over the page does
  /// not build it again: it is the same [page] each time.
  Widget _dropFromElsewhere(Widget page) => DragTarget<DragPayload>(
    onWillAcceptWithDetails: (d) =>
        _current != null &&
        (_gapFor(d.data) != null || d.data.folderId != null || store.categoryOfKey(d.data.key) != _current),
    onAcceptWithDetails: (d) {
      final here = _current!;
      final gap = _gapFor(d.data);
      if (gap != null) {
        store.placeAt(here, d.data.key, gap);
      } else if (store.categoryOfKey(d.data.key) == here) {
        store.removeFromFolder(d.data.key);
      } else {
        store.moveToCategory(d.data.key, here);
      }
    },
    builder: (_, _, _) => page,
  );

  /// Where the others made room for the icon in hand ([p]) on the page on screen, if they did.
  int? _gapFor(DragPayload p) {
    final room = IconMotion.room.value;
    return room != null && room.key == p.key && room.grid == 'category:$_current' ? room.index : null;
  }

  /// [context] is under the [WallpaperTone], for the text colours.
  Widget _scaffold(BuildContext context) {
    final letter = store.searchByIndex ? _letter : null;
    // What is on the bar's and the strip's glass is coloured for the wallpaper behind them.
    // Opening, the bar comes in from the edge it is at, a moment after the icons set off.
    final barFrom = switch (store.barPosition) {
      BarPosition.left => const Offset(-80, 0),
      BarPosition.right => const Offset(80, 0),
      BarPosition.bottom => const Offset(0, 80),
    };
    final atLeft = store.barPosition == BarPosition.left;

    /// The bar at a side ([SideBar]); with [pulled], the index strip is pulled out of it.
    Widget sideBar({bool pulled = false}) => ValueListenableBuilder(
      valueListenable: _open,
      builder: (context, current, _) => SideBar(
        store: store,
        current: current,
        onOpen: _openCategory,
        atLeft: atLeft,
        letters: pulled ? store.indexLetters : const [],
        letter: letter,
        onLetter: _openLetter,
        onLeave: _closeLetter,
      ),
    );
    final bar = WallpaperRegion(
      store: store,
      child: _arriving(
        _enter,
        from: barFrom,
        after: 0.12,
        store.barPosition == BarPosition.bottom
            ? ValueListenableBuilder(
                valueListenable: _open,
                builder: (context, current, _) =>
                    _CategoryBar(store: store, current: current, onOpen: _openCategory),
              )
            : sideBar(),
      ),
    );
    final besideGrid = store.barPosition == BarPosition.bottom;
    final barAtLeft = store.barPosition == BarPosition.left;
    final letters = store.indexLetters;

    /// The index strip, at the left or the right of the page ([atLeft]). By itself (not in
    /// the grid's row, which comes in with the icons) it comes in from its edge when the
    /// drawer opens, as the bar does ([arriving]).
    Widget strip({required bool atLeft, bool arriving = false, Alignment alignment = Alignment.center}) {
      final strip = _IndexStrip(
        letters: letters,
        current: letter,
        onLetter: _openLetter,
        atLeft: atLeft,
        alignment: alignment,
      );
      return WallpaperRegion(
        key: const ValueKey('index strip'),
        store: store,
        child: arriving ? _arriving(_enter, from: Offset(atLeft ? -80 : 80, 0), after: 0.12, strip) : strip,
      );
    }

    /// The icons: they come up into place, growing a little; the apps under a letter, and
    /// the categories after them, come up too. [lane] is the room they keep for a bar that
    /// lies over their page (at a side): each page keeps it, inside itself, so a page swiped
    /// away or in goes all the way to that edge of the screen, under the bar.
    ///
    /// With the bar along the bottom the index strip is at their right, and floats over
    /// their pages in the same way ([overBottom]): the pages keep the strip's width free at
    /// the right, and pass under the strip when swiped.
    Widget grid([EdgeInsets lane = EdgeInsets.zero]) {
      final floating = store.searchByIndex && besideGrid;
      final room = floating ? lane + const EdgeInsets.only(right: _IndexStrip.width) : lane;
      // The bar along the bottom lies over the pages too: they keep its height free at the
      // end of their lists, inside their scrolling (see [_BarBelow]).
      return _arriving(
        _enter,
        from: const Offset(0, 36),
        scale: 0.95,
        _BarBelow(
          extent: besideGrid ? _CategoryBar.extent : 0.0,
          child: _arriving(
            _swap,
            from: const Offset(0, 20),
            letter != null ? _swipeBack(Padding(padding: room, child: _letterResults(letter))) : _pager(room),
          ),
        ),
      );
    }

    /// What floats over the icons' pages with the bar along the bottom: the index strip at
    /// their right, and the bar. The two are one group of glass with the package's hoisting
    /// ([GlassBackdropGroup.hoisted]): the package draws the blur of all the group's glass
    /// together, where the group begins, and its bending from one copy of the screen, where
    /// a group for each copied the screen for each. On a phone a copy of the whole screen is
    /// most of what glass costs (see "Keeping the glass fast" in the README for what this
    /// saved). The group comes after the pages, so the icons under its glass are in what it
    /// reads. It has no backdrop of its own: the package would keep the pages' glass, were
    /// they its backdrop, out of every group.
    Widget overBottom() => GlassBackdropGroup.hoisted(
      backdrop: const SizedBox.shrink(),
      overlay: Positioned.fill(
        child: Stack(
          children: [
            if (store.searchByIndex)
              // The strip comes in with the icons, as a part of their page.
              Positioned.fill(
                child: _arriving(
                  _enter,
                  from: const Offset(0, 36),
                  scale: 0.95,
                  Stack(
                    children: [
                      Positioned(
                        top: 0,
                        // Above the bar, in the room the pages keep for it.
                        bottom: _CategoryBar.extent,
                        right: 0,
                        child: strip(atLeft: false),
                      ),
                    ],
                  ),
                ),
              ),
            Positioned(key: const ValueKey('bottom bar'), left: 0, right: 0, bottom: 0, child: bar),
          ],
        ),
      ),
    );

    /// The bar at a side: it floats over the icons' pages, in a lane at that edge. The pages
    /// are as wide as the screen and keep the lane free while they are at rest; swiped, they
    /// pass under the bar, and show through its glass.
    ///
    /// The index strip is pulled out of the bar ([SideBar]), over the edge of the icons, but
    /// with a screen reader, which cannot hold a pull and slide along it: the strip is then
    /// on screen, to be touched. The two share the lane: the bar at the bottom, as long as
    /// its categories need, and the strip right above it, in the room the bar leaves, so the
    /// icons get all the width beside one lane. With so many categories that the letters
    /// would get too small to read above the bar, the strip goes to the other side of the
    /// icons, and the bar has the whole height.
    Widget atSide(BuildContext context, BoxConstraints box) {
      const width = SideBar.laneWidth;
      final onScreen = store.searchByIndex && MediaQuery.accessibleNavigationOf(context);
      final barExtent = SideBar.extent(store.categories.length);
      final stacked = onScreen && box.maxHeight - barExtent >= _IndexStrip.leastExtent(letters.length) + 8;
      final Widget lane;
      if (store.searchByIndex && !onScreen) {
        lane = WallpaperRegion(
          store: store,
          child: _arriving(_enter, from: barFrom, after: 0.12, sideBar(pulled: true)),
        );
      } else if (stacked) {
        lane = Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: strip(atLeft: barAtLeft, arriving: true, alignment: Alignment.bottomCenter),
              ),
            ),
            SizedBox(width: width, height: barExtent, child: bar),
          ],
        );
      } else {
        lane = bar;
      }
      final pages = Stack(
        children: [
          Positioned.fill(
            child: KeyedSubtree(
              key: const ValueKey('grid'),
              child: grid(EdgeInsets.only(left: barAtLeft ? width : 0, right: barAtLeft ? 0 : width)),
            ),
          ),
          Positioned(
            key: const ValueKey('lane'),
            top: 0,
            bottom: 0,
            left: barAtLeft ? 0 : null,
            right: barAtLeft ? null : 0,
            width: width,
            // The glass of the page's group reads what is behind it when the first of it is
            // painted, which is in the pages (a title's buttons, a folder): before the icons
            // after it, which the bar would then not blur. So the bar's glass reads for
            // itself, once the pages are painted.
            child: GlassBackdropGroup(child: lane),
          ),
        ],
      );
      if (!onScreen || stacked) return pages;
      final children = [strip(atLeft: !barAtLeft, arriving: true), Expanded(child: pages)];
      return Row(children: barAtLeft ? children.reversed.toList() : children);
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: _pullToClose(
          Column(
            children: [
              Expanded(
                child: !store.loaded || _pages == null
                    ? const Center(child: CupertinoActivityIndicator(radius: 14))
                    : _searching
                    ? _arriving(_swap, from: const Offset(0, 20), _searchResults())
                    : besideGrid
                    // The bar along the bottom floats over the pages, as one at a side does:
                    // their icons scroll on under it, and show through its glass, which
                    // reads for itself once they are painted (see [atSide]).
                    ? Stack(
                        children: [
                          Positioned.fill(child: grid()),
                          Positioned.fill(child: overBottom()),
                        ],
                      )
                    : LayoutBuilder(builder: atSide),
              ),
              // The search field is at the bottom, within reach of the thumb: right above the
              // keyboard, with what it finds right above it. It comes up into place.
              if (_searching)
                WallpaperRegion(
                  store: store,
                  child: _arriving(_swap, from: const Offset(0, 16), _searchBar()),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The picture of the wallpaper (blurred, with Blur), dimmed in dark appearance; null
  /// without one, when the real wallpaper shows through the window.
  Widget? _background(Brightness brightness) {
    final a = store.appearance;
    if (a.background == null) return null;
    return WallpaperBackdrop(appearance: a, brightness: brightness);
  }

  /// Pulling down closes the drawer: overscrolling a grid at its top, or dragging anywhere
  /// that does not scroll (the top bar, empty space, the category bar). The content follows
  /// the finger (the page fades in [build]). The same widgets are built whether it is on or
  /// not, so turning it off keeps scroll positions.
  Widget _pullToClose(Widget child) {
    final on = _gestures;
    return GestureDetector(
      onVerticalDragUpdate: on ? (d) => _drag(d.delta.dy) : null,
      onVerticalDragEnd: on ? (d) => _release(d.primaryVelocity ?? 0) : null,
      onVerticalDragCancel: on ? () => _release(0) : null,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ScrollConfiguration(
          // The drawer itself moves at the top edge, instead of the content stretching.
          behavior: ScrollConfiguration.of(context).copyWith(overscroll: !on),
          child: ValueListenableBuilder<double>(
            valueListenable: _pull,
            child: child,
            builder: (context, pull, child) => Transform.translate(offset: Offset(0, pull), child: child),
          ),
        ),
      ),
    );
  }

  /// The colours of what is straight on the wallpaper (see [Palette.onWallpaper]).
  Palette get _onWallpaper =>
      Palette.onWallpaper(context, tone: store.darkWallpaper(Theme.of(context).brightness));

  /// The search field, with its button to leave the search. The keyboard's search key opens
  /// the first app found.
  Widget _searchBar() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
    child: SearchField(
      controller: _query,
      autofocus: true,
      onChanged: (_) => setState(() {}),
      onSubmitted: (q) {
        final hits = store.search(q);
        if (hits.isNotEmpty) {
          store.launch(hits.first);
          _closeSearch();
        }
      },
      onCancel: _closeSearch,
    ),
  );

  /// A category page's title bar ([categoryId]), or that of the apps under an index letter.
  /// As on iOS: a large title (tap it for the quick menu, a glass pull-down; long press it
  /// for the category's own menu) and round glass buttons for search and the ⋮ menu.
  Widget _titleBar([String? categoryId]) {
    final letter = store.searchByIndex ? _letter : null;
    final page = categoryId ?? _current;
    final title = letter ?? store.category(page ?? '')?.name ?? '';
    // The title is straight on the wallpaper: coloured for the wallpaper behind it.
    final heading = Builder(
      builder: (context) => Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: Palette.onWallpaper(context).text,
          fontSize: 30,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
      ),
    );
    return SizedBox(
      height: 64,
      child: Row(
        children: [
          const SizedBox(width: 18),
          // The title takes the room the buttons leave, and is cut short only past it.
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: letter != null || page == null
                  ? heading
                  : GestureDetector(
                      onLongPress: () => showCategoryMenu(context, store, page),
                      child: QuickMenu(
                        store: store,
                        currentCategory: page,
                        openCategory: _openCategory,
                        trigger: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(child: heading),
                            const SizedBox(width: 6),
                            Builder(
                              builder: (context) => Icon(
                                CupertinoIcons.chevron_down,
                                size: 16,
                                color: Palette.onWallpaper(context).dim,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 8),
          Builder(
            builder: (context) => RoundGlassButton(
              semanticLabel: letter != null ? tr.closeSearch : tr.search,
              icon: Icon(
                letter != null ? CupertinoIcons.xmark : CupertinoIcons.search,
                color: Palette.onGlass(context).text,
              ),
              onPressed: () => letter != null ? _closeLetter() : _openSearch(),
            ),
          ),
          const SizedBox(width: 8),
          Builder(
            builder: (context) => RoundGlassButton(
              semanticLabel: tr.menu,
              icon: Icon(CupertinoIcons.ellipsis, color: Palette.onGlass(context).text),
              onPressed: () =>
                  showDrawerMenu(this.context, store, currentCategory: page, openCategory: _openCategory),
            ),
          ),
          const SizedBox(width: 14),
        ],
      ),
    );
  }

  /// The apps under an index letter, from every category.
  /// As a category page: the letter's title bar right above its apps, as one block.
  /// The apps under a letter ([child]), which a swipe sideways leaves, either way, as
  /// Android's Back gesture does from either edge: far enough, or fast enough.
  Widget _swipeBack(Widget child) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    onHorizontalDragStart: (_) => _swiped = 0,
    onHorizontalDragUpdate: (d) => _swiped += d.primaryDelta ?? 0,
    onHorizontalDragEnd: (d) {
      if (_swiped.abs() > 64 || (d.primaryVelocity ?? 0).abs() > 400) _closeLetter();
    },
    child: child,
  );
  double _swiped = 0;

  Widget _letterResults(String letter) {
    final apps = store.appsUnder(letter);
    return _Block(
      store: store,
      title: _titleBar(),
      empty: (context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Text(tr.noApps, style: TextStyle(color: Palette.onWallpaper(context).dim)),
      ),
      count: apps.length,
      tileBuilder: (context, i, width) => ItemTile(
        store: store,
        item: AppItem(apps[i]),
        width: width,
        draggable: false,
        onOpened: _closeLetter,
      ),
    );
  }

  /// The categories' pages, to swipe between. Each keeps [lane] free inside itself, for a
  /// bar that lies over the pages.
  Widget _pager(EdgeInsets lane) {
    final cats = store.categories;
    return PageView.custom(
      controller: _pages,
      onPageChanged: (i) {
        if (!_nearing) _setCurrent(cats[i].id);
      },
      childrenDelegate: SliverChildBuilderDelegate(
        (context, i) => Padding(
          padding: lane,
          child: _CategoryGrid(store: store, categoryId: cats[i].id, title: _titleBar(cats[i].id)),
        ),
        childCount: cats.length,
      ),
    );
  }

  /// What the search finds, right above the search field: at the bottom of the room there
  /// is, near the thumb, as the field is. The best match is first; with Stack apps from
  /// bottom that is in the bottom row, as in a category.
  Widget _searchResults() {
    final palette = _onWallpaper;
    final hits = store.search(_query.text);
    if (_query.text.trim().isEmpty) return const SizedBox.expand();
    if (hits.isEmpty) {
      return Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(tr.noAppsFound, style: TextStyle(color: palette.dim)),
        ),
      );
    }
    return ItemGrid(
      columns: store.columns + 1,
      count: hits.length,
      moveDown: true,
      stackFromBottom: store.stackFromBottom,
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 6),
      tileBuilder: (context, i, width) => ItemTile(
        store: store,
        item: AppItem(hits[i]),
        width: width,
        draggable: false,
        onOpened: _closeSearch,
      ),
    );
  }
}

/// tr.searchByIndex: the strip of index letters beside the grid. Touching or sliding
/// along it picks a letter; a bubble shows it under the finger.
class _IndexStrip extends StatefulWidget {
  const _IndexStrip({
    required this.letters,
    required this.current,
    required this.onLetter,
    this.atLeft = false,
    this.alignment = Alignment.center,
  });
  final List<String> letters;
  final String? current;
  final ValueChanged<String> onLetter;

  /// Whether the strip is at the left of the page: the bubble with the letter under the
  /// finger is then at its right, over the page.
  final bool atLeft;

  /// Where the strip is in the height it is given, when it needs less.
  final Alignment alignment;

  /// The room the strip keeps above its first letter and below its last.
  static const _ends = 8.0;

  /// How wide the strip is.
  static const width = 26.0;

  /// The least height a strip of [count] letters is still read at: a letter then has 12.
  static double leastExtent(int count) => 12.0 * count + 2 * _ends;

  @override
  State<_IndexStrip> createState() => _IndexStripState();
}

class _IndexStripState extends State<_IndexStrip> {
  /// Where the finger is on the strip, while it is down.
  double? _touch;

  void _at(double y, double height) {
    final n = widget.letters.length;
    final letter = widget.letters[(y / height * n).floor().clamp(0, n - 1)];
    setState(() => _touch = y.clamp(0, height));
    if (letter != widget.current) {
      HapticFeedback.selectionClick();
      widget.onLetter(letter);
    }
  }

  void _lift() => setState(() => _touch = null);

  @override
  Widget build(BuildContext context) {
    final palette = Palette.onGlass(context);
    final letters = widget.letters;
    if (letters.isEmpty) return const SizedBox(width: _IndexStrip.width);
    return SizedBox(
      width: _IndexStrip.width,
      child: LayoutBuilder(
        builder: (context, box) {
          final cell = min(20.0, (box.maxHeight - 2 * _IndexStrip._ends) / letters.length);
          final height = cell * letters.length;
          final touch = _touch;
          return Align(
            alignment: widget.alignment,
            // On a slim glass capsule: behind the letters, not around them, as the letter's
            // bubble is drawn beside the strip, and glass keeps what is on it to its bounds.
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned.fill(child: Glass(radius: 13)),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: _IndexStrip._ends),
                  child: SizedBox(
                    height: height,
                    // Claims vertical drags, so sliding along the strip does not pull the drawer.
                    child: GestureDetector(
                      onVerticalDragStart: (_) {},
                      child: Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (e) => _at(e.localPosition.dy, height),
                        onPointerMove: (e) => _at(e.localPosition.dy, height),
                        onPointerUp: (_) => _lift(),
                        onPointerCancel: (_) => _lift(),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Column(
                              children: [
                                for (final l in letters)
                                  SizedBox(
                                    height: cell,
                                    child: Center(
                                      child: Text(
                                        l,
                                        style: TextStyle(
                                          fontSize: min(11, cell * 0.75),
                                          height: 1,
                                          fontWeight: l == widget.current ? FontWeight.bold : FontWeight.w500,
                                          color: l == widget.current ? palette.text : palette.dim,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (touch != null && widget.current != null)
                              Positioned(
                                left: widget.atLeft ? 32 : null,
                                right: widget.atLeft ? null : 32,
                                top: touch - 28,
                                child: IgnorePointer(
                                  child: Container(
                                    width: 56,
                                    height: 56,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(color: palette.accent, shape: BoxShape.circle),
                                    child: Text(
                                      widget.current!,
                                      style: TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold,
                                        color: palette.onAccent,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// A category's page: its title bar right above its icons, as one block.
/// The block sits at the bottom of the page (Move icons down) or at the top, so the title
/// follows the list as it grows or shrinks; a list taller than the page scrolls under the
/// title, which then stays at the top.
class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({required this.store, required this.categoryId, required this.title});
  final DrawerStore store;
  final String categoryId;
  final Widget title;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: IconMotion.room,
      builder: (context, _, _) => _block(
        // With the icon in hand where the others made room for it, if they did here.
        IconMotion.arranged(store.items(categoryId), 'category:$categoryId', (i) => i.key, store.itemOf),
      ),
    );
  }

  Widget _block(List<DrawerItem> items) {
    return _Block(
      store: store,
      title: title,
      empty: (context) {
        final palette = Palette.onWallpaper(context);
        return Padding(
          padding: const EdgeInsets.fromLTRB(32, 16, 32, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tr.emptyCategoryTitle, style: TextStyle(color: palette.text, fontSize: 18)),
              const SizedBox(height: 8),
              Text(
                tr.emptyCategoryBody,
                textAlign: TextAlign.center,
                style: TextStyle(color: palette.dim),
              ),
            ],
          ),
        );
      },
      count: items.length,
      keys: [for (final i in items) i.key],
      tileBuilder: (context, i, width) =>
          ItemTile(store: store, item: items[i], width: width, categoryId: categoryId, index: i),
    );
  }
}

/// A title bar right above a grid of tiles (or [empty], when there are none), as one block at
/// the bottom of the page (Move icons down) or at the top. Its text is coloured for the
/// wallpaper behind the block.
class _Block extends StatelessWidget {
  const _Block({
    required this.store,
    required this.title,
    required this.empty,
    required this.count,
    required this.tileBuilder,
    this.keys,
  });
  final DrawerStore store;
  final Widget title;
  final WidgetBuilder empty;
  final int count;
  final Widget Function(BuildContext, int index, double width) tileBuilder;

  /// The keys of the items, for their icons to slide when the order changes ([ItemGrid]).
  final List<String>? keys;

  @override
  Widget build(BuildContext context) {
    // The bottom bar keeps a margin of its own above itself. It lies over the page, so the
    // end of the list keeps its height free besides ([_BarBelow]): at rest the last row is
    // above it, and scrolled, the rows go on under it.
    final below = _BarBelow.of(context);
    final padding = EdgeInsets.fromLTRB(8, 0, 8, (store.barPosition == BarPosition.bottom ? 6 : 12) + below);
    // Move icons down: see [_Lowered]. On an upright screen that is tall enough for it
    // (taller than 500, and taller than wide). With Stack apps from bottom the first rows
    // are at the bottom already.
    final screen = MediaQuery.sizeOf(context);
    if (store.moveIconsDown &&
        !store.stackFromBottom &&
        count > 0 &&
        screen.height > 500 &&
        screen.height > screen.width) {
      final bars = MediaQuery.viewPaddingOf(context);
      return _Lowered(
        store: store,
        title: title,
        // Of the screen, not of the page under the bar: as much as with the bar at a side.
        keepFree: ((screen.height - bars.top - bars.bottom) / 5).roundToDouble(),
        grid: ItemGrid(
          columns: store.columns,
          count: count,
          keys: keys,
          fill: false,
          scrolls: false,
          padding: padding,
          tileBuilder: tileBuilder,
        ),
      );
    }
    return Column(
      mainAxisAlignment: store.moveIconsDown ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        Flexible(
          child: WallpaperRegion(
            store: store,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                title,
                if (count == 0)
                  Padding(
                    padding: EdgeInsets.only(bottom: below),
                    child: Builder(builder: empty),
                  )
                else
                  Flexible(
                    child: ItemGrid(
                      columns: store.columns,
                      count: count,
                      keys: keys,
                      fill: false,
                      stackFromBottom: store.stackFromBottom,
                      padding: padding,
                      tileBuilder: tileBuilder,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// How much of the bottom of the pages below is under the bar along the bottom (none with
/// the bar at a side): their lists keep that much free at their end, inside their scrolling,
/// so that at rest nothing is under the bar, and scrolled, the icons go on under it.
class _BarBelow extends InheritedWidget {
  const _BarBelow({required this.extent, required super.child});
  final double extent;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_BarBelow>()?.extent ?? 0;

  @override
  bool updateShouldNotify(_BarBelow oldWidget) => extent != oldWidget.extent;
}

/// A title bar and its grid with Move icons down: the grid has a fifth of the screen's
/// height, less the system bars, as padding above, to scroll into.
///
/// The top fifth of the screen is out of the thumb's reach, so nothing starts there. A block
/// that fits below it sits at the bottom, its title right above its icons. A taller one
/// starts a fifth of the way down, with its last rows off the bottom; scrolled, title and
/// icons go up into that fifth together, until the title is at the top. There it stays, and
/// the icons go on under it.
class _Lowered extends StatefulWidget {
  const _Lowered({required this.store, required this.title, required this.keepFree, required this.grid});
  final DrawerStore store;
  final Widget title;

  /// How much of the top is kept free of a list that is at rest.
  final double keepFree;

  /// The grid, as tall as its rows.
  final Widget grid;

  @override
  State<_Lowered> createState() => _LoweredState();
}

class _LoweredState extends State<_Lowered> {
  final _scroll = ScrollController();

  /// How far the list is scrolled past the point where its title reached the top: the
  /// title is held there, by as much, and the icons that have gone under it are not drawn.
  double get _past => _scroll.hasClients ? max(0.0, _scroll.offset - widget.keepFree) : 0.0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, page) => SingleChildScrollView(
        key: const ValueKey('lowered list'),
        controller: _scroll,
        // As tall as the page at least, with what is in it at its bottom; taller, when that
        // does not fit, and then it scrolls.
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: page.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SizedBox(height: widget.keepFree),
              WallpaperRegion(
                store: widget.store,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _scroll,
                      child: widget.title,
                      builder: (context, title) =>
                          Transform.translate(offset: Offset(0, _past), child: title),
                    ),
                    ClipRect(clipper: _BelowTitle(this), child: widget.grid),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Keeps the icons that have scrolled under the title, which is held at the top, from being
/// drawn (or touched) there.
class _BelowTitle extends CustomClipper<Rect> {
  _BelowTitle(this.list) : super(reclip: list._scroll);
  final _LoweredState list;

  @override
  Rect getClip(Size size) {
    final past = list._past;
    // Nothing else is cut: not what a tile draws beyond the grid's edges.
    return Rect.fromLTRB(-1000, past > 0 ? past : -1000, size.width + 1000, size.height + 1000);
  }

  @override
  bool shouldReclip(_BelowTitle oldClipper) => oldClipper.list != list;
}

/// The bar of category icons along the bottom, the package's tab bar (GlassTabBar). The open
/// category sits on the bar's pill, a wash of the tint, which lifts off as a lens of glass
/// when another is opened, and is carried under the finger by a drag along the bar. Its
/// categories share its length, however many there are, so it never scrolls: their slots get
/// narrower and what is in them smaller. (At a side of the screen the bar is the app's own:
/// [SideBar].)
///
/// Tap a category to open it, long press it to edit it, drop an icon on it to move it there,
/// or hold an icon over it to open it. The bar knows taps and drags only, so the last three
/// are the app's, on a slot laid over each category ([CategorySlot]) that lets every other
/// touch through to the bar.
///
/// Dragged along the bar, the lens opens each category it comes over, at once, as the side
/// bar's does. The package's bar tells only where a drag ends, so the app follows the finger
/// itself, beside the bar's own handling of it.
class _CategoryBar extends StatefulWidget {
  const _CategoryBar({required this.store, required this.current, required this.onOpen});
  final DrawerStore store;
  final String? current;
  final void Function(String id) onOpen;

  /// The margins the bar keeps around itself. They are given to the bar, not put around it,
  /// as its lens is drawn in them when it lifts off the bar.
  static const _beside = 12.0, _aboveAndBelow = 10.0;

  /// How tall the bar is, as the package makes it.
  static const _height = 62.0;

  /// How much of the bottom of the page the bar takes, with its margins: the room the
  /// pages keep for it under the end of their lists.
  static const extent = _height + 2 * _aboveAndBelow;

  @override
  State<_CategoryBar> createState() => _CategoryBarState();
}

class _CategoryBarState extends State<_CategoryBar> {
  static const _beside = _CategoryBar._beside,
      _aboveAndBelow = _CategoryBar._aboveAndBelow,
      _height = _CategoryBar._height;

  DrawerStore get store => widget.store;

  /// The finger on the bar, if one is, and where it came down.
  int? _pointer;
  Offset _down = Offset.zero;

  /// Whether that finger drags along the bar (which carries the lens): null until it has
  /// moved far enough to tell, false for one that goes up or down instead (a pull on the
  /// drawer).
  bool? _sliding;

  /// The category the bar is told is the open one while the lens is dragged: the one that
  /// was when the drag began. Told of another, the bar would put its lens there, away from
  /// the finger. It learns where the lens was let go of by itself.
  int? _held;

  /// The category that shows for this drag: the last it opened.
  String? _shown;

  void _onDown(PointerDownEvent event) {
    final y = event.localPosition.dy;
    if (_pointer != null || y < _aboveAndBelow || y > _aboveAndBelow + _height) return;
    _pointer = event.pointer;
    _down = event.localPosition;
    _sliding = null;
  }

  void _onMove(PointerMoveEvent event, double width) {
    if (event.pointer != _pointer || _sliding == false) return;
    final categories = store.categories;
    if (categories.isEmpty) return;
    if (_sliding == null) {
      final moved = event.localPosition - _down;
      if (moved.distance <= kTouchSlop) return;
      _sliding = moved.dx.abs() > moved.dy.abs();
      if (_sliding != true) return;
      _shown = widget.current;
      setState(() => _held = max(0, categories.indexWhere((c) => c.id == widget.current)));
    }
    final slot = (width - 2 * _beside) / categories.length;
    final over = ((event.localPosition.dx - _beside) / slot).floor().clamp(0, categories.length - 1);
    final id = categories[over].id;
    if (id == _shown) return;
    _shown = id;
    HapticFeedback.selectionClick();
    widget.onOpen(id);
  }

  void _onUp(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _sliding = null;
    if (_held != null) setState(() => _held = null);
  }

  @override
  Widget build(BuildContext context) {
    final categories = store.categories;
    if (categories.isEmpty) return const SizedBox.shrink();
    final n = categories.length;
    final current = widget.current;
    final onOpen = widget.onOpen;
    final open = min(n - 1, _held ?? max(0, categories.indexWhere((c) => c.id == current)));
    final palette = Palette.onGlass(context);
    final look = GlassLook.of(context);

    return LayoutBuilder(
      builder: (context, box) {
        final slot = (box.maxWidth - 2 * _beside) / n;
        // A name needs a slot wide enough to show some of it; it gets smaller as the slots
        // do.
        final labels = store.categoryLabels && slot >= 26;
        final labelSize = slot >= 44
            ? 10.0
            : slot >= 34
            ? 9.0
            : 8.0;
        return Listener(
          onPointerDown: _onDown,
          onPointerMove: (e) => _onMove(e, box.maxWidth),
          onPointerUp: _onUp,
          onPointerCancel: _onUp,
          child: Stack(
            children: [
              GlassTabBar.bottom(
                tabs: [
                  for (final c in categories)
                    GlassTab(
                      icon: TabFace(category: c, width: slot - 8, label: labels, labelSize: labelSize),
                      semanticLabel: c.name,
                    ),
                ],
                selectedIndex: open,
                onTabSelected: (i) => onOpen(categories[i].id),
                horizontalPadding: _beside,
                verticalPadding: _aboveAndBelow,
                barHeight: _height,
                // As big as the bar's own icons while there is room, smaller as the slots get
                // narrow.
                iconSize: (slot - 10).clamp(10.0, labels ? 24.0 : 27.5),
                selectedIconColor: palette.accent,
                unselectedIconColor: palette.text,
                // The pill under the open category, in the tint. The lens it lifts off as
                // stays clear glass.
                indicatorColor: palette.pill,
                settings: look.barSettings,
                quality: look.quality,
              ),
              // Over the bar itself, inside its margins.
              Positioned(
                left: _beside,
                right: _beside,
                top: _aboveAndBelow,
                height: _height,
                child: Row(
                  children: [
                    for (final c in categories)
                      Expanded(
                        child: CategorySlot(
                          store: store,
                          category: c,
                          open: c.id == current,
                          onOpen: () => onOpen(c.id),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Tells [onMove] on every frame of the page's route being moved by a page over it: Settings
/// slides the App page a third of the way off as it comes, and back as it goes. Its own small
/// widget, so that what it looks up of the route (which changes as pages come and go) builds
/// only itself again, not the App page.
class _RouteMoves extends StatefulWidget {
  const _RouteMoves({required this.onMove, required this.child});
  final VoidCallback onMove;
  final Widget child;

  @override
  State<_RouteMoves> createState() => _RouteMovesState();
}

class _RouteMovesState extends State<_RouteMoves> {
  Animation<double>? _moving;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final moving = ModalRoute.of(context)?.secondaryAnimation;
    if (moving == _moving) return;
    _moving?.removeListener(_onMove);
    _moving = moving?..addListener(_onMove);
  }

  void _onMove() => widget.onMove();

  @override
  void dispose() {
    _moving?.removeListener(_onMove);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
