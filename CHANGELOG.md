# Changelog

What changed in each version of Drawer. A version's number is the one in `pubspec.yaml`, which **⋯ › Settings › About** shows. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the version numbers follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added

- Drawer can be your Home app: **⋯ › Settings › System › Home app** asks Android to make it so, and Android shows its own confirmation (Android 10 and later; before that, the Home app screen in Settings). Drawer then opens when you press Home, instead of your launcher, and Home goes back to your apps from a folder or Settings. The first start offers it once.

## [1.1.1] - 2026-12-06

### Fixed

- Going back from Settings or Edit categories to your apps, the bar's glass no longer goes missing over its right end, with its icons sitting off it, and the index strip's glass no longer disappears, until everything snaps into place at the end. The glass now slides back in with the page. Glass that moves with what's under it (in a swipe between categories, a scroll through glass folders, a pull down) keeps in step with it too, where it trailed a frame behind since 1.1.0.

## [1.1.0] - 2026-12-05

### Added

- The index strip files Chinese and Japanese names too, after A to Z: kana by its row (あ か さ…), Chinese by its first zhuyin symbol in Traditional Chinese in Taiwan, and by its first pinyin letter otherwise. In Japanese, names that begin with a kanji are under 他. They used to all be under #.
- Drawer in Traditional Chinese, Simplified Chinese, Japanese, German, French and Spanish. It follows your phone's language, and on Android 13 and later you can choose a language for Drawer alone in **Settings › Apps › Drawer › Language**. When the language changes, the apps' names change with it.
- Hold an icon you're dragging over a category in the bar for a moment to open that category, then drop the icon where you want it on its page. Dropped on the category straight away, it still just moves there.
- Drag an app out of an open folder to take it out. The folder closes as the app leaves it, and you drop the app on the page, on a category in the bar, or on another folder.
- In Custom order, icons make room for the one you're dragging: hold it over another icon for a moment, and the others slide apart to show where it will go. Let go anywhere on the page and it goes there. This works in an open folder too.
- Moving icons is animated, on springs. A picked-up icon grows, and its place shows a faint copy of it. Let go, it flies into its place, or shrinks into the folder or category that took it, or flies back if nothing did. When the order changes, the other icons slide to their new places, and the title above them follows when a row comes or goes. With **Remove animations** on in Android's settings, everything is in place at once.

### Changed

- Leave Drawer (Home, another app, the screen turned off) and it's on your apps when you come back: an open folder, Settings, the ⋯ menu, a popup, search or a letter's apps are closed. The category you were on stays. A screen Drawer opened for you (a file picker, the wallpaper capture, Share or Translate on selected text) keeps what you were in for when you're back, and so does a crash report or an offer of a wallpaper picture that you haven't answered yet.
- The glass takes less work: the bar, the index strip, the title bars' buttons and the folders share their copies of the screen, so swiping between categories is smoother. On a Galaxy S24 Ultra a swipe runs at about 105 frames a second, from 55 to 88.
- In a folder's long-press menu, **Remove folder (keep apps)** is now just **Remove folder**.
- An icon dropped on another in Custom order takes that icon's place, wherever it came from. An app dragged out of a folder onto an icon used to go after it.
- An icon dragged in Custom order no longer lights up what it's over: the gap the others make shows where it will go. A folder still lights up for an app.

### Fixed

- In Settings, the line under a row that opens a page (Appearance, the Backup rows, GitHub repository) starts after the row's icon, as it does under the other rows.
- In Settings, the title of **Category bar position** is the same size and weight as the titles around it, and lines up with them.
- Material You's description says "colors", spelled as in the rest of the app.
- The big buttons at the top of the ⋯ menu keep their label on one line, a little smaller where it's long, instead of wrapping out of the button.

## [1.0.0] - 2026-12-04

The first version. It needs Android 8.0 or later. [Releases](https://github.com/EnderDragonEP/Drawer/releases) has an APK for each kind of phone (64-bit ARM, 32-bit ARM and x86_64), and a universal one for any of them.

### Added

- **Automatic categories**: the first time Drawer runs, it sorts your apps offline into six broad categories: Communication, Internet, Games, Media, Utilities and Settings. New apps are sorted as they're installed. You can add narrower built-in categories, such as Social, Photography, Music or Finance, and Drawer offers to move their apps in.
- **Category bar**: along the bottom, or at the left or right side. It holds every category without scrolling, and it floats over the icons.
  - The open category sits on a pill. When you open another one, the pill lifts off as a lens of Liquid Glass.
  - Drag the lens along the bar to flip through the categories, or swipe sideways on the icons.
  - **Categories label** shows each name under its icon.
- **Search by index**: a strip of letters that shows every app under a letter, from all categories. With the bar at a side, you pull the strip out of the bar.
- **Search**: the field sits right above the keyboard, and the results sit right above the field.
- **Move icons down** (on by default) keeps the icons out of the top fifth of the screen, within reach of your thumb. Also **Stack apps from bottom**, **Columns** (3 to 7) and **Icon labels**.
- **Sorting** for each category: by name, install time, usage, icon color, or a custom order that you drag into place.
- **Folders**: Liquid Glass folder icons that open right next to themselves.
- **An app's popup**, on a long press: its name, package and version, then App info, Add to folder, Move to category, Hide and Uninstall. Hidden apps are listed under **⋯ › Hidden apps**.
- **Liquid Glass** bars, buttons, menus, sheets, dialogs and folders, from [liquid_glass_widgets](https://pub.dev/packages/liquid_glass_widgets).
  - The glass blurs and bends a picture of your wallpaper, made with **Capture** or **Choose a picture**.
  - Drawer asks for that picture the first time it opens, and again when your wallpaper changes.
- **Appearance**:
  - Light, Dark or Automatic, and Material You (on by default).
  - A Liquid Glass slider from clear to tinted, as in iOS 27.
  - Blur, Dark Appearance Dims Wallpaper, Glass quality (Best, Balanced or Fast) and Glass folders.
  - Text on the wallpaper is white or black, to suit the part of the wallpaper behind it.
- **Icon packs**: standard (ADW-style) packs, and generator packs such as Icon Pack Studio. A preview shows some of your apps in the pack you've chosen.
- **Import from Smart Launcher**: categories, folders, icon order, hidden apps and launch counts, from a Smart Launcher 6 backup (`.slbk`).
- **Backups**: export everything you've set up to a file, and import it again.
- **Work profile**: work apps are listed with the rest, with their badge.
- **Gesture support** (on by default) lets you pull the drawer down to close it. **Hide from Recents** (on by default) keeps it off the Recents screen once you leave it.
- **About**, in Settings, with the version and the notices for the open-source components.
- If Drawer crashes, it shows you the report at the next start, so you can copy it.
- None of the app's text is in its code, so it's ready to be translated. It's in English only so far.

[Unreleased]: https://github.com/EnderDragonEP/Drawer/compare/v1.1.1...HEAD
[1.1.1]: https://github.com/EnderDragonEP/Drawer/compare/v1.1.0...v1.1.1
[1.1.0]: https://github.com/EnderDragonEP/Drawer/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/EnderDragonEP/Drawer/releases/tag/v1.0.0
