import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'appearance.dart';
import 'l10n/l10n.dart';
import 'native.dart';
import 'store.dart';
import 'ui/covering.dart';
import 'ui/drawer_page.dart';
import 'ui/glass.dart';
import 'ui/tiles.dart';

Future<void> main() async => runApp(drawerRoot(await startUp()));

/// Everything main() does before it runs the app: the system bars, the saved state and the
/// app list from last time, and the glass's shaders (liquid_glass_widgets'). The performance
/// test starts the same way.
///
/// [state] is the file the drawer's state is kept in, when it is not the drawer's own: the
/// performance test's copy of it, so that nothing the test does is saved over the real one.
Future<DrawerStore> startUp({File? state}) async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  IconCache.instance.size = iconSize;
  // Whether Drawer is Android's Home app, for Settings › System and for Back.
  await Native.checkHome();

  final store = DrawerStore(file: state ?? File('${await Native.dataDir()}/drawer.json'));
  await store.load();
  store.refreshAccent();
  await store.loadCachedApps();
  // The glass's shaders, before the first frame. The package's own watch on frame times
  // reports a slow stretch as an error, which would fail the performance test
  // (integration_test/perf_test.dart), where frame times are measured anyway.
  await LiquidGlassWidgets.initialize(enablePerformanceMonitor: false);
  return store;
}

/// The app, in liquid_glass_widgets' scopes. Its glass is light or dark as [glassBrightness]
/// says: as the wallpaper behind it needs while it is see-through, else as the appearance.
///
/// Without [pictureUnderCovers] the App page is drawn anew on every frame of what comes over
/// it, not as one picture (see [CoverObserver]): the tests' way, where taking the picture
/// costs more than it saves.
Widget drawerRoot(DrawerStore store, {bool pictureUnderCovers = true}) => LiquidGlassWidgets.wrap(
  brightnessResolver: glassBrightness,
  child: DrawerApp(store: store, pictureUnderCovers: pictureUnderCovers),
);

class DrawerApp extends StatefulWidget {
  const DrawerApp({super.key, required this.store, this.pictureUnderCovers = true});
  final DrawerStore store;
  final bool pictureUnderCovers;

  @override
  State<DrawerApp> createState() => _DrawerAppState();
}

class _DrawerAppState extends State<DrawerApp> {
  DrawerStore get store => widget.store;

  /// Tells the App page while something comes in over it, or goes out.
  final _covers = CoverObserver();

  @override
  Widget build(BuildContext context) {
    // Rebuilt when the store changes.
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final a = store.appearance;
        return MaterialApp(
          onGenerateTitle: (context) => AppLocalizations.of(context).appName,
          // The app's text, in the phone's language where there is a translation of it
          // (lib/l10n), and Flutter's own widgets' text with it.
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          localeListResolutionCallback: appLocale,
          debugShowCheckedModeBanner: false,
          themeMode: a.mode.themeMode,
          theme: themeFor(Brightness.light, store.accent),
          darkTheme: themeFor(Brightness.dark, store.accent),
          color: Colors.transparent,
          navigatorObservers: [if (widget.pictureUnderCovers) _covers],
          builder: (context, child) {
            // The text of the language Flutter has chosen for the phone's, for all of the app
            // (see [tr]). What is on screen is built anew when the language changes: most of
            // it reads its text without asking to be told of that.
            useStrings(AppLocalizations.of(context));
            final page = KeyedSubtree(key: ValueKey(Localizations.localeOf(context)), child: child!);
            return GlassLookScope(
              tint: a.tint,
              accent: store.accent,
              level: a.level,
              picture: a.background != null,
              // How dark the wallpaper is, for glass anywhere in the app (popups, sheets) to be
              // light or dark as it needs; the App page's own glass looks behind itself.
              wallpaperDark: store.darkWallpaper(Theme.of(context).brightness),
              // The package's widgets take their glass from here: iOS 27's, at the quality
              // chosen in Appearance.
              child: GlassTheme(
                data: glassTheme(a.level, picture: a.background != null),
                // A Material over everything gives the text style to what is put straight on
                // the navigator's overlay, such as toasts, which otherwise has none (Flutter's
                // yellow-underlined fallback).
                child: Material(
                  type: MaterialType.transparency,
                  // Nothing is drawn once the drawer has left (for an app it opened, or closed),
                  // but, for an app, the picture of the wallpaper; the drawer then opens again
                  // over it.
                  child: ListenableBuilder(
                    listenable: Listenable.merge([store.away, store.backdrop]),
                    child: page,
                    builder: (context, child) => Stack(
                      fit: StackFit.expand,
                      children: [
                        if (store.backdrop.value && a.background != null)
                          WallpaperBackdrop(appearance: a, brightness: Theme.of(context).brightness)
                        else
                          const SizedBox.shrink(),
                        Opacity(opacity: store.away.value ? 0 : 1, child: child),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
          home: DrawerPage(store: store),
        );
      },
    );
  }
}
