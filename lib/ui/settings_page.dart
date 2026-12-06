import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../l10n/labels.dart';
import '../appearance.dart';
import '../categories.dart';
import '../native.dart';
import '../store.dart';
import 'glass.dart';
import 'sheets.dart';
import 'tiles.dart';

/// Opens Settings: pages as iOS's Settings app.
Future<void> openSettings(BuildContext context, DrawerStore store) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SettingsPage(store: store)));

/// A page of settings, as in iOS: a glass back button, a large title, and grouped lists on
/// the grouped background. A [SolidPage]: what is on it follows the appearance.
class SettingsScaffold extends StatelessWidget {
  const SettingsScaffold({super.key, required this.title, required this.children, this.action});
  final String title;
  final List<Widget> children;

  /// A button at the top right.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final media = MediaQuery.of(context);
    // iOS's grouped background.
    final background = palette.dark ? const Color(0xFF000000) : const Color(0xFFF2F2F7);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: palette.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: SolidPage(
        child: Scaffold(
          backgroundColor: background,
          body: Stack(
            children: [
              ListView(
                padding: EdgeInsets.fromLTRB(16, media.padding.top + 56, 16, media.padding.bottom + 32),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: palette.text,
                      ),
                    ),
                  ),
                  ...children,
                ],
              ),
              // As iOS's scroll edge: what scrolls up fades out under the buttons.
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: media.padding.top + 64,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          background,
                          background.withValues(alpha: 0.85),
                          background.withValues(alpha: 0),
                        ],
                        stops: const [0, 0.6, 1],
                      ),
                    ),
                  ),
                ),
              ),
              // The buttons stay in place, floating over the page, as on iOS.
              Positioned(
                left: 16,
                right: 16,
                top: media.padding.top + 6,
                child: Row(
                  children: [
                    PageButton(
                      semanticLabel: tr.back,
                      icon: CupertinoIcons.chevron_back,
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    const Spacer(),
                    ?action,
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

/// A round glass button floating over a Settings page (Back, Add), as iOS's: the package's
/// GlassIconButton, over the page that scrolls under it.
class PageButton extends StatelessWidget {
  const PageButton({super.key, required this.icon, required this.onPressed, required this.semanticLabel});
  final IconData icon;
  final VoidCallback onPressed;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => RoundGlassButton(
    icon: Icon(icon, size: 22, color: Palette.of(context).text),
    onPressed: onPressed,
    semanticLabel: semanticLabel,
  );
}

/// A setting's icon, as iOS's: a white symbol on a coloured rounded square.
Widget settingIcon(IconData icon, Color color) => Container(
  width: 30,
  height: 30,
  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
  child: Icon(icon, color: CupertinoColors.white, size: 19),
);

/// Where Drawer's source is, and its third-party notices there.
const repositoryUrl = 'https://github.com/EnderDragonEP/Drawer';
const noticesUrl = '$repositoryUrl/blob/main/THIRD_PARTY_NOTICES.md';

/// A row that opens another page, or, with [external], a web page in the browser.
///
/// The row is the tile itself, not something around it: a section looks at each of its rows
/// for an icon, to start the line under the row after the icon.
Widget _link(Widget icon, String title, String? value, VoidCallback onTap, {bool external = false}) =>
    GlassListTile(
      leading: icon,
      title: Text(title),
      trailing: Builder(
        builder: (context) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (value != null)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Palette.of(context).dim, fontSize: 16),
                ),
              ),
            const SizedBox(width: 6),
            if (external)
              Icon(CupertinoIcons.arrow_up_right, size: 16, color: Palette.of(context).dim)
            else
              GlassListTile.chevron,
          ],
        ),
      ),
      onTap: onTap,
    );

/// A setting turned on and off with a switch (the package's GlassSwitch, whose thumb lifts
/// off as a lens of glass while it is touched); tapping the row flips it too.
Widget toggle(String title, bool value, ValueChanged<bool>? onChanged, {String? description, Widget? icon}) =>
    GlassListTile(
      leading: icon,
      title: Text(title),
      subtitle: description == null ? null : Text(description),
      trailing: Builder(
        builder: (context) =>
            GlassSwitch(value: value, onChanged: onChanged, activeColor: Palette.of(context).switchOn),
      ),
      onTap: onChanged == null ? null : () => onChanged(!value),
    );

/// A setting with a few choices, as a segmented control under its title.
Widget _choice<T extends Enum>(
  String title,
  List<T> values,
  String Function(T) label,
  T selected,
  ValueChanged<T> onSelected, {
  Widget? icon,
}) => Builder(
  builder: (context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The icon and the title as a tile has them: the same gap, the same text.
        Row(
          children: [
            if (icon != null) ...[icon, const SizedBox(width: 12)],
            Expanded(
              child: DefaultTextStyle(
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Palette.of(context).text),
                child: Text(title),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _Segments(
          labels: [for (final v in values) label(v)],
          selected: values.indexOf(selected),
          onSelected: (i) => onSelected(values[i]),
        ),
      ],
    ),
  ),
);

// ---- Settings ------------------------------------------------------------------------------

/// ⋯ › Settings: how the App page looks and behaves.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.store});
  final DrawerStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => SettingsScaffold(
        title: tr.settings,
        children: [
          section([
            _link(
              settingIcon(CupertinoIcons.circle_lefthalf_fill, CupertinoColors.systemBlue),
              tr.appearance,
              store.appearance.mode.label,
              () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => AppearancePage(store: store))),
            ),
            _link(
              settingIcon(CupertinoIcons.square_grid_2x2_fill, CupertinoColors.systemPurple),
              tr.iconPack,
              store.iconPack == null ? tr.systemIcons : store.iconPackLabel ?? store.iconPack!,
              () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => IconPackPage(store: store))),
            ),
          ]),
          section(header: tr.layout, [
            GlassListTile(
              leading: settingIcon(CupertinoIcons.square_grid_3x2_fill, CupertinoColors.systemIndigo),
              title: Text(tr.columns),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${store.columns}', style: TextStyle(fontSize: 17, color: Palette.of(context).dim)),
                  const SizedBox(width: 12),
                  GlassStepper(
                    value: store.columns.toDouble(),
                    min: 3,
                    max: 7,
                    onChanged: (v) => store.setColumns(v.round()),
                  ),
                ],
              ),
            ),
            _choice(
              tr.categoryBarPosition,
              BarPosition.values,
              (p) => p.label,
              store.barPosition,
              store.setBarPosition,
              icon: settingIcon(CupertinoIcons.sidebar_left, CupertinoColors.systemTeal),
            ),
            toggle(
              tr.stackFromBottom,
              store.stackFromBottom,
              store.setStackFromBottom,
              description: tr.stackFromBottomDescription,
              icon: settingIcon(CupertinoIcons.arrow_down_to_line, CupertinoColors.systemGreen),
            ),
            toggle(
              tr.moveIconsDown,
              store.moveIconsDown,
              store.setMoveIconsDown,
              description: tr.moveIconsDownDescription,
              icon: settingIcon(CupertinoIcons.arrow_down_circle_fill, CupertinoColors.systemOrange),
            ),
            toggle(
              tr.iconLabels,
              store.showLabels,
              store.setShowLabels,
              description: tr.iconLabelsDescription,
              icon: settingIcon(CupertinoIcons.tag_fill, CupertinoColors.systemRed),
            ),
            toggle(
              tr.categoriesLabel,
              store.categoryLabels,
              store.setCategoryLabels,
              description: tr.categoriesLabelDescription,
              icon: settingIcon(CupertinoIcons.text_badge_checkmark, CupertinoColors.systemYellow),
            ),
          ]),
          section(header: tr.gestures, [
            toggle(
              tr.searchByIndex,
              store.searchByIndex,
              store.setSearchByIndex,
              description: tr.searchByIndexDescription,
              icon: settingIcon(CupertinoIcons.textformat_abc, CupertinoColors.systemGrey),
            ),
            toggle(
              tr.gestureSupport,
              store.gestures,
              store.setGestures,
              description: tr.gestureSupportDescription,
              icon: settingIcon(CupertinoIcons.hand_draw_fill, CupertinoColors.systemGreen),
            ),
          ]),
          section(header: tr.system, [
            ValueListenableBuilder<bool>(
              valueListenable: Native.home,
              builder: (context, home, _) => GlassListTile(
                leading: settingIcon(CupertinoIcons.house_fill, CupertinoColors.systemGreen),
                title: Text(tr.homeApp),
                subtitle: Text(home ? tr.homeAppOn : tr.homeAppOff),
                trailing: GlassListTile.chevron,
                onTap: () => makeHomeApp(context),
              ),
            ),
            toggle(
              tr.hideFromRecents,
              store.hideFromRecents,
              store.setHideFromRecents,
              description: tr.hideFromRecentsDescription,
              icon: settingIcon(CupertinoIcons.rectangle_stack_fill, CupertinoColors.systemIndigo),
            ),
          ]),
          section(header: tr.backup, [
            _link(
              settingIcon(CupertinoIcons.arrow_up_doc_fill, CupertinoColors.systemBlue),
              tr.exportBackup,
              null,
              () => exportBackup(Navigator.of(context).context, store),
            ),
            _link(
              settingIcon(CupertinoIcons.arrow_down_doc_fill, CupertinoColors.systemBlue),
              tr.importBackup,
              null,
              () => importBackup(Navigator.of(context).context, store),
            ),
            _link(
              settingIcon(CupertinoIcons.arrow_down_doc_fill, CupertinoColors.systemOrange),
              tr.importFromSmartLauncher,
              null,
              () => importFromSmartLauncher(Navigator.of(context).context, store),
            ),
          ]),
          const _About(),
        ],
      ),
    );
  }
}

/// Settings › About: where the app's source is, the notices of what it is built on, and its
/// version under them.
class _About extends StatefulWidget {
  const _About();

  @override
  State<_About> createState() => _AboutState();
}

class _AboutState extends State<_About> {
  /// Drawer's own version, as Android has it.
  late final Future<String?> _version = Native.appVersion('dev.ender.drawer/.MainActivity')
      .catchError((Object _) => null);

  Future<void> _open(String url) async {
    final root = Navigator.of(context).context;
    final opened = await Native.openUrl(url).catchError((Object _) => false);
    if (!opened && root.mounted) {
      toast(root, tr.noAppOpensLink, type: GlassToastType.error);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _version,
    builder: (context, version) =>
        section(header: tr.about, footer: version.data == null ? null : tr.aboutVersion(version.data!), [
          _link(
            settingIcon(CupertinoIcons.chevron_left_slash_chevron_right, CupertinoColors.systemGrey),
            tr.githubRepository,
            null,
            () => _open(repositoryUrl),
            external: true,
          ),
          _link(
            settingIcon(CupertinoIcons.doc_text_fill, CupertinoColors.systemGrey),
            tr.thirdPartyNotices,
            null,
            () => _open(noticesUrl),
            external: true,
          ),
        ]),
  );
}

// ---- Appearance ----------------------------------------------------------------------------

/// Settings › Appearance, as iOS's Display & Brightness: light or dark, the Liquid Glass
/// look, the picture of the wallpaper behind the glass, and how much work the glass does.
class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key, required this.store});
  final DrawerStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final a = store.appearance;
        void set(Appearance v) => store.setAppearance(v);
        final system = MediaQuery.platformBrightnessOf(context);
        final shown = switch (a.mode) {
          AppearanceMode.light => Brightness.light,
          AppearanceMode.dark => Brightness.dark,
          AppearanceMode.automatic => system,
        };
        return SettingsScaffold(
          title: tr.appearance,
          children: [
            section(header: tr.appearance, [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _Preview(
                      label: tr.light,
                      brightness: Brightness.light,
                      appearance: a,
                      selected: shown == Brightness.light,
                      onTap: () => set(a.copyWith(mode: AppearanceMode.light)),
                    ),
                    _Preview(
                      label: tr.dark,
                      brightness: Brightness.dark,
                      appearance: a,
                      selected: shown == Brightness.dark,
                      onTap: () => set(a.copyWith(mode: AppearanceMode.dark)),
                    ),
                  ],
                ),
              ),
              toggle(
                tr.automatic,
                a.mode == AppearanceMode.automatic,
                (on) => set(
                  a.copyWith(
                    mode: on
                        ? AppearanceMode.automatic
                        : system == Brightness.dark
                        ? AppearanceMode.dark
                        : AppearanceMode.light,
                  ),
                ),
                description: tr.automaticDescription,
              ),
              toggle(
                tr.materialYou,
                a.materialYou,
                (on) => set(a.copyWith(materialYou: on)),
                description: tr.materialYouDescription,
              ),
            ]),
            section(header: tr.liquidGlass, footer: tr.liquidGlassFooter, [
              _GlassSample(appearance: a, brightness: shown),
              _GlassTint(
                tint: a.tint,
                onChanged: (v) => set(a.copyWith(tint: v)),
              ),
              toggle(
                tr.glassFolders,
                a.glassFolders,
                (on) => set(a.copyWith(glassFolders: on)),
                description: tr.glassFoldersDescription,
              ),
            ]),
            section(header: tr.wallpaper, footer: tr.wallpaperFooter, [
              _WallpaperRow(store: store),
              GlassListTile(
                title: Text(tr.chooseAPictureInstead, style: TextStyle(color: Palette.of(context).accent)),
                subtitle: Text(tr.chooseAPictureDescription),
                onTap: () => _choosePicture(context, store),
              ),
              toggle(
                tr.blur,
                a.blur && a.blurredWallpaper != null,
                a.wallpaper == null ? null : (v) => set(a.copyWith(blur: v)),
                description: tr.blurDescription,
              ),
              // Always there, as iOS's sliders are: greyed out while Blur is off.
              _BlurStrength(store: store, enabled: a.wallpaper != null && a.blur),
              toggle(tr.darkDimsWallpaper, a.dimInDark, (v) => set(a.copyWith(dimInDark: v))),
              toggle(
                tr.askWhenWallpaperChanges,
                a.askOnWallpaperChange,
                (v) => set(a.copyWith(askOnWallpaperChange: v)),
                description: tr.askWhenWallpaperChangesDescription,
              ),
            ]),
            section(header: tr.glassQuality, footer: tr.glassQualityFooter, [
              Padding(
                padding: const EdgeInsets.all(16),
                child: _Segments(
                  labels: [for (final l in GlassLevel.values) l.label],
                  selected: a.level.index,
                  onSelected: (i) => set(a.copyWith(level: GlassLevel.values[i])),
                ),
              ),
            ]),
          ],
        );
      },
    );
  }
}

/// A small picture of the App page in one appearance, with its name and a tick circle under
/// it, as iOS's Light and Dark choices.
class _Preview extends StatelessWidget {
  const _Preview({
    required this.label,
    required this.brightness,
    required this.appearance,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Brightness brightness;
  final Appearance appearance;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final dark = brightness == Brightness.dark;
    final glass = dark
        ? tintBetween(
            appearance.tint,
            const Color(0x1F1C1C1E),
            const Color(0x4D1C1C1E),
            const Color(0xD91C1C1E),
          )
        : tintBetween(
            appearance.tint,
            const Color(0x1FFFFFFF),
            const Color(0x59FFFFFF),
            const Color(0xE6F8F8F8),
          );
    final ink = dark ? CupertinoColors.white : const Color(0xFF000000);
    final picture = appearance.background;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 84,
              height: 168,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.text.withValues(alpha: 0.15)),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (picture != null)
                    Image.file(File(picture), fit: BoxFit.cover, cacheWidth: 200)
                  else
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: dark
                              ? const [Color(0xFF1B2A6B), Color(0xFF5B2A86), Color(0xFF0E0E1A)]
                              : const [Color(0xFF8EC5FC), Color(0xFFE0C3FC), Color(0xFFFDE2C8)],
                        ),
                      ),
                    ),
                  ColoredBox(color: appearance.pictureOverlay(brightness)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(width: 34, height: 6, color: ink.withValues(alpha: 0.85)),
                        const SizedBox(height: 10),
                        Expanded(
                          child: GridView.count(
                            crossAxisCount: 4,
                            mainAxisSpacing: 5,
                            crossAxisSpacing: 5,
                            physics: const NeverScrollableScrollPhysics(),
                            children: [
                              for (var i = 0; i < 16; i++)
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: ink.withValues(alpha: 0.55),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        // The category bar, as glass.
                        Container(
                          height: 18,
                          decoration: BoxDecoration(
                            color: glass,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: CupertinoColors.white.withValues(alpha: 0.35),
                              width: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(fontSize: 15, color: palette.text)),
            const SizedBox(height: 6),
            Icon(
              selected ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle,
              color: selected ? palette.accent : palette.dim,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}

/// The picture of the wallpaper: a thumbnail, and a button to capture it (again).
class _WallpaperRow extends StatelessWidget {
  const _WallpaperRow({required this.store});
  final DrawerStore store;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final a = store.appearance;
    final path = a.wallpaper;
    return GlassListTile(
      leading: Container(
        width: 30,
        height: 52,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: palette.wash, borderRadius: BorderRadius.circular(6)),
        child: path == null
            ? Icon(CupertinoIcons.photo, size: 18, color: palette.dim)
            : Image.file(File(path), fit: BoxFit.cover, cacheWidth: 90),
      ),
      title: Text(tr.wallpaperPicture),
      subtitle: Text(path == null ? tr.wallpaperPictureNone : tr.wallpaperPictureAgain),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (path != null)
            IconButton(
              tooltip: tr.removePicture,
              color: CupertinoColors.systemRed,
              icon: const Icon(CupertinoIcons.trash, size: 20),
              onPressed: () => store.setAppearance(store.appearance.withoutWallpaper()),
            ),
          CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(44, 32),
            onPressed: () => captureWallpaper(context, store),
            child: Text(
              tr.capture,
              style: TextStyle(color: palette.accent, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Whether a capture is under way (Drawer is then away, behind the capture screen).
bool capturingWallpaper = false;

/// Captures the wallpaper (see [Native.captureWallpaper]) and keeps it,
/// with a blurred copy and Android's id of the wallpaper.
Future<void> captureWallpaper(BuildContext context, DrawerStore store) async {
  if (capturingWallpaper) return;
  final root = Navigator.of(context).context;
  capturingWallpaper = true;
  try {
    final picture = await Native.captureWallpaper(store.appearance.blurAmount);
    if (picture == null) return; // the user said no
    final id = picture.id ?? await Native.wallpaperId().catchError((Object _) => null);
    store.setAppearance(store.appearance.withWallpaper(picture.wallpaper, picture.blurred, id));
    if (root.mounted) toast(root, tr.wallpaperCaptured, type: GlassToastType.success);
  } on PlatformException catch (e) {
    if (root.mounted) {
      toast(root, e.message ?? tr.wallpaperCaptureFailed, type: GlassToastType.error);
    }
  } finally {
    capturingWallpaper = false;
  }
}

/// Asks Android to make Drawer the Home app (see [Native.requestHome]): its own question on
/// Android 10 and later, the Home app screen in Settings before that. Android alone makes the
/// choice.
Future<void> makeHomeApp(BuildContext context) async {
  final root = Navigator.of(context).context;
  try {
    await Native.requestHome();
  } on PlatformException {
    if (root.mounted) toast(root, tr.homeAppFailed, type: GlassToastType.error);
  }
}

/// Offers to make Drawer the Home app, at the first start, so that it opens when Home is
/// pressed. Once: it is in Settings › System afterwards.
Future<void> offerHomeSetup(BuildContext context) async {
  final root = Navigator.of(context).context;
  // Asked once ([once]): kept open when the user leaves, say for Android's own settings.
  final answer = await once(
    showGlassDialog<bool>(
      root,
      title: tr.setUpHomeTitle,
      message: tr.setUpHomeBody,
      actions: [
        GlassDialogAction(label: tr.notNow, onPressed: () => Navigator.pop(root)),
        GlassDialogAction(
          label: tr.setAsDefault,
          isPrimary: true,
          onPressed: () => Navigator.pop(root, true),
        ),
      ],
    ),
  );
  if (answer == true && root.mounted) await makeHomeApp(root);
}

/// Asks for a picture of the wallpaper, at the first start: to capture it, to choose a
/// picture of it, or neither for now (both are in Settings › Appearance afterwards).
Future<void> offerWallpaperSetup(BuildContext context, DrawerStore store) async {
  final root = Navigator.of(context).context;
  // Asked once ([once]): kept open when the user leaves, say for a screenshot to choose.
  final answer = await once(
    showGlassDialog<String>(
      root,
      title: tr.setUpWallpaperTitle,
      message: tr.setUpWallpaperBody,
      actions: [
        GlassDialogAction(label: tr.notNow, onPressed: () => Navigator.pop(root)),
        GlassDialogAction(label: tr.chooseAPicture, onPressed: () => Navigator.pop(root, 'choose')),
        GlassDialogAction(
          label: tr.capture,
          isPrimary: true,
          onPressed: () => Navigator.pop(root, 'capture'),
        ),
      ],
    ),
  );
  if (!root.mounted) return;
  if (answer == 'capture') {
    await captureWallpaper(root, store);
  } else if (answer == 'choose') {
    await _choosePicture(root, store);
  }
}

/// Asks whether to capture the wallpaper again: it changed since
/// its picture was taken. tr.dontAskAgain turns off Ask when the wallpaper changes.
Future<void> offerWallpaperCapture(BuildContext context, DrawerStore store) async {
  final root = Navigator.of(context).context;
  // Asked once for each wallpaper ([once]): kept open when the user leaves.
  final answer = await once(
    showGlassDialog<String>(
      root,
      title: tr.wallpaperChangedTitle,
      message: tr.wallpaperChangedBody,
      actions: [
        GlassDialogAction(label: tr.dontAskAgain, onPressed: () => Navigator.pop(root, 'never')),
        GlassDialogAction(label: tr.notNow, onPressed: () => Navigator.pop(root)),
        GlassDialogAction(
          label: tr.capture,
          isPrimary: true,
          onPressed: () => Navigator.pop(root, 'capture'),
        ),
      ],
    ),
  );
  if (answer == 'never') {
    store.setAppearance(store.appearance.copyWith(askOnWallpaperChange: false));
  } else if (answer == 'capture' && root.mounted) {
    await captureWallpaper(root, store);
  }
}

/// Lets the user pick a picture of their wallpaper, and keeps it with a blurred copy.
Future<void> _choosePicture(BuildContext context, DrawerStore store) async {
  final root = Navigator.of(context).context;
  try {
    final picture = await Native.pickWallpaperPicture(store.appearance.blurAmount);
    if (picture == null) return;
    // Taken to be of the wallpaper as it is now, to notice when it changes.
    final id = await Native.wallpaperId().catchError((Object _) => null);
    store.setAppearance(store.appearance.withWallpaper(picture.wallpaper, picture.blurred, id));
  } on PlatformException catch (e) {
    if (root.mounted) toast(root, e.message ?? tr.pictureFailed, type: GlassToastType.error);
  }
}

/// Real glass over the wallpaper's picture (or a stand-in for it), to see what the slider
/// under it does, as in iOS 27's Liquid Glass setting.
class _GlassSample extends StatelessWidget {
  const _GlassSample({required this.appearance, required this.brightness});
  final Appearance appearance;
  final Brightness brightness;

  @override
  Widget build(BuildContext context) {
    final dark = brightness == Brightness.dark;
    final picture = appearance.background;
    final standIn = dark
        ? const [Color(0xFF1B2A6B), Color(0xFF5B2A86), Color(0xFF0E0E1A)]
        : const [Color(0xFF8EC5FC), Color(0xFFE0C3FC), Color(0xFFFDE2C8)];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 150,
          // As the App page's glass: over the wallpaper, not on the solid page around it.
          child: SolidPage(
            solid: false,
            child: OverWallpaper(
              picture: true,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (picture != null)
                    Image.file(File(picture), fit: BoxFit.cover, cacheWidth: 800)
                  else
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: standIn,
                        ),
                      ),
                    ),
                  ColoredBox(color: appearance.pictureOverlay(brightness)),
                  OnGlass(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        // The two read what is behind them together, as the App page's glass.
                        child: GlassBackdropGroup(
                          child: Row(
                            children: [
                              Glass(
                                radius: 22,
                                width: 44,
                                height: 44,
                                child: Builder(
                                  builder: (context) => Icon(
                                    CupertinoIcons.line_horizontal_3_decrease,
                                    color: Palette.of(context).text,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Glass(
                                  radius: 22,
                                  height: 44,
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                  child: Builder(
                                    builder: (context) {
                                      final ink = Palette.of(context);
                                      return Row(
                                        children: [
                                          Icon(CupertinoIcons.search, size: 20, color: ink.text),
                                          const SizedBox(width: 8),
                                          Text(tr.search, style: TextStyle(fontSize: 17, color: ink.dim)),
                                        ],
                                      );
                                    },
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
            ),
          ),
        ),
      ),
    );
  }
}

/// iOS 27's Liquid Glass slider (the package's GlassSlider): clear at the left, tinted at the
/// right. The glass changes as the thumb moves; near the middle, the glass as it comes, the
/// thumb settles on it.
class _GlassTint extends StatelessWidget {
  const _GlassTint({required this.tint, required this.onChanged});
  final double tint;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          Icon(CupertinoIcons.square_on_square, size: 20, color: palette.dim),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Semantics(
                label: tr.glassOpacity,
                child: GlassSlider(
                  key: const ValueKey('glass tint'),
                  value: tint,
                  activeColor: palette.sliderOn,
                  onChanged: (v) => onChanged((v - tintRegular).abs() < 0.04 ? tintRegular : v),
                ),
              ),
            ),
          ),
          Icon(CupertinoIcons.square_fill_on_square_fill, size: 20, color: palette.dim),
        ],
      ),
    );
  }
}

/// How strong the blur is, 0 to 100. The picture is blurred again (by Android, from the kept
/// copy) when the finger lifts.
class _BlurStrength extends StatefulWidget {
  const _BlurStrength({required this.store, required this.enabled});
  final DrawerStore store;

  /// Whether it can be moved: with Blur on. Off, it shows the strength there will be.
  final bool enabled;

  @override
  State<_BlurStrength> createState() => _BlurStrengthState();
}

class _BlurStrengthState extends State<_BlurStrength> {
  late double _value = widget.store.appearance.blurAmount.toDouble();

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final on = widget.enabled;
    // The slider dims itself when it cannot be moved; its drops go with it.
    final drops = on ? palette.dim : palette.dim.withValues(alpha: palette.dim.a * 0.5);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          Icon(CupertinoIcons.drop, size: 18, color: drops),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: GlassSlider(
                key: const ValueKey('blur strength'),
                value: _value,
                max: 100,
                activeColor: palette.sliderOn,
                onChanged: on ? (v) => setState(() => _value = v) : null,
                onChangeEnd: on
                    ? (v) async {
                        final store = widget.store;
                        final amount = v.round();
                        store.setAppearance(store.appearance.copyWith(blurAmount: amount));
                        final path = await Native.blurPicture(amount).catchError((Object _) => null);
                        if (path != null) {
                          store.setAppearance(store.appearance.copyWith(blurredWallpaper: path));
                        }
                      }
                    : null,
              ),
            ),
          ),
          Icon(CupertinoIcons.drop_fill, size: 22, color: drops),
        ],
      ),
    );
  }
}

// ---- Icon packs ----------------------------------------------------------------------------

/// Settings › Icon pack: the apps' own icons, or an installed icon pack.
class IconPackPage extends StatefulWidget {
  const IconPackPage({super.key, required this.store});
  final DrawerStore store;

  @override
  State<IconPackPage> createState() => _IconPackPageState();
}

class _IconPackPageState extends State<IconPackPage> {
  late final Future<List<IconPackInfo>> _packs = Native.iconPacks().catchError(
    (Object _) => <IconPackInfo>[],
  );

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => FutureBuilder<List<IconPackInfo>>(
        future: _packs,
        builder: (context, snap) {
          final palette = Palette.of(context);
          final packs = snap.data ?? const <IconPackInfo>[];
          Widget option(String? package, String label, String? subtitle) => GlassListTile(
            title: Text(label),
            subtitle: subtitle == null ? null : Text(subtitle),
            trailing: store.iconPack == package
                ? Icon(CupertinoIcons.checkmark, color: palette.accent, size: 20)
                : null,
            onTap: () => store.setIconPack(package, label: label),
          );
          final preview = _previewApps(store);
          return SettingsScaffold(
            title: tr.iconPack,
            children: [
              // A few of the user's own apps, in the pack that is chosen: picking another
              // shows them in that one.
              if (preview.isNotEmpty) section([_IconPreview(apps: preview)]),
              section(
                footer: snap.connectionState == ConnectionState.done && packs.isEmpty ? tr.noIconPacks : null,
                [
                  option(null, tr.systemIcons, null),
                  for (final p in packs) option(p.package, p.label, p.generator ? tr.iconPackStyles : null),
                ],
              ),
              if (snap.connectionState != ConnectionState.done) const CupertinoActivityIndicator(),
            ],
          );
        },
      ),
    );
  }
}

/// The apps the icon pack preview shows: the most launched, then the rest by name.
List<AppInfo> _previewApps(DrawerStore store) {
  final apps = store.visibleApps.where((a) => !a.paused).toList();
  int launches(AppInfo a) => store.launches[a.component] ?? 0;
  // A stable sort: those launched as often stay in name order.
  final ordered = [for (final (i, a) in apps.indexed) (i, a)]
    ..sort((x, y) => launches(y.$2) != launches(x.$2) ? launches(y.$2) - launches(x.$2) : x.$1 - y.$1);
  return [for (final (_, a) in ordered.take(_IconPreview.count)) a];
}

/// A row of app icons, at the size they have in the drawer, in the icon pack chosen now.
class _IconPreview extends StatelessWidget {
  const _IconPreview({required this.apps});
  final List<AppInfo> apps;

  /// How many there are, at most: as many as fit across a phone at the drawer's size.
  static const count = 5;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: tr.iconPackPreview,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [for (final a in apps) AppIcon(a.component, key: ValueKey(a.component))],
          ),
        ),
      ),
    );
  }
}

// ---- Categories ----------------------------------------------------------------------------

/// ⋯ › Edit categories: drag them into order; tap one to rename it, change its icon or
/// remove it.
class EditCategoriesPage extends StatelessWidget {
  const EditCategoriesPage({super.key, required this.store});
  final DrawerStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => SettingsScaffold(
        title: tr.editCategories,
        action: PageButton(
          semanticLabel: tr.addCategory,
          icon: CupertinoIcons.plus,
          onPressed: () => addCategory(context, store),
        ),
        children: [
          // In a card as tall as its rows (the page scrolls, not this list), in edit mode as
          // iOS's lists: each row has a grabber at its end, to drag it by.
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: GlassReorderableList.grouped(
              surfaceStyle: GlassSurfaceStyle.solid,
              itemCount: store.categories.length,
              onReorderItem: store.reorderCategories,
              itemBuilder: (context, i) {
                final c = store.categories[i];
                return GlassListTile(
                  key: ValueKey(c.id),
                  leading: Icon(categoryIcon(c.icon)),
                  title: Text(c.name),
                  subtitle: Text(tr.itemCount(store.countIn(c.id))),
                  isEditing: true,
                  canReorder: true,
                  reorderIndex: i,
                  onTap: () => showCategoryMenu(context, store, c.id),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// A few choices side by side, one of them picked, as iOS's segmented control, as wide as
/// there is room: the package's GlassSegmentedControl, whose pill lifts off as a lens of
/// glass while it is dragged.
class _Segments extends StatelessWidget {
  const _Segments({required this.labels, required this.selected, required this.onSelected});
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: GlassSegmentedControl(
        segments: [for (final label in labels) GlassSegment(label: label)],
        selectedIndex: selected,
        onSegmentSelected: onSelected,
      ),
    );
  }
}
