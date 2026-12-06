// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Drawer';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get back => 'Back';

  @override
  String get search => 'Search';

  @override
  String get closeSearch => 'Close search';

  @override
  String get menu => 'Menu';

  @override
  String get clear => 'Clear';

  @override
  String get copy => 'Copy';

  @override
  String get rename => 'Rename';

  @override
  String get remove => 'Remove';

  @override
  String get capture => 'Capture';

  @override
  String get notNow => 'Not now';

  @override
  String get settings => 'Settings';

  @override
  String get add => 'Add';

  @override
  String get searchApps => 'Search apps';

  @override
  String get noApps => 'No apps';

  @override
  String get noAppsFound => 'No apps found';

  @override
  String get emptyCategoryTitle => 'This category is empty';

  @override
  String get emptyCategoryBody =>
      'Drag icons onto this category\'s icon to fill it, or remove it.';

  @override
  String get quickMenu => 'Quick menu';

  @override
  String get closeMenu => 'Close menu';

  @override
  String get categoryBar => 'Category bar';

  @override
  String get category => 'Category';

  @override
  String get folder => 'Folder';

  @override
  String get newCategoryName => 'New';

  @override
  String get closeFolder => 'Close folder';

  @override
  String get folderName => 'Folder name';

  @override
  String get addApps => 'Add apps';

  @override
  String get emptyFolderTitle => 'This folder is empty';

  @override
  String get emptyFolderBody => 'Tap + to add apps';

  @override
  String addToFolderNamed(String name) {
    return 'Add to $name';
  }

  @override
  String get newFolder => 'New folder';

  @override
  String get addToFolder => 'Add to folder';

  @override
  String get removeFromFolder => 'Remove from folder';

  @override
  String get removeFolder => 'Remove folder';

  @override
  String appCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count apps',
      one: '1 app',
    );
    return '$_temp0';
  }

  @override
  String get appInfo => 'App info';

  @override
  String get moveToCategory => 'Move to category';

  @override
  String get hide => 'Hide';

  @override
  String get uninstall => 'Uninstall';

  @override
  String appHidden(String name) {
    return '$name hidden. Find it in Menu › Hidden apps.';
  }

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get categoryName => 'Category name';

  @override
  String get changeIcon => 'Change icon';

  @override
  String get icon => 'Icon';

  @override
  String get moveTo => 'Move to';

  @override
  String removeCategory(String name) {
    return 'Remove \"$name\" category';
  }

  @override
  String removeCategoryQuestion(String name) {
    return 'Remove \"$name\" category?';
  }

  @override
  String get cannotRemoveLastCategory => 'Can\'t remove the last category.';

  @override
  String moveItemsTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Move its $count items to',
      one: 'Move its 1 item to',
    );
    return '$_temp0';
  }

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get addCategory => 'Add category';

  @override
  String get customCategory => 'Custom category';

  @override
  String get suggested => 'Suggested';

  @override
  String get newCategory => 'New category';

  @override
  String get editCategories => 'Edit categories';

  @override
  String get organizeTitle => 'Move matching apps in?';

  @override
  String organizeBody(String apps, String category) {
    return '$apps would move to \"$category\".';
  }

  @override
  String listAndMore(String shown, int count) {
    return '$shown and $count more';
  }

  @override
  String get addFolder => 'Add folder';

  @override
  String get sorting => 'Sorting';

  @override
  String get reorderApps => 'Reorder apps';

  @override
  String get reorderQuestion => 'Reorder apps?';

  @override
  String get reorderBody =>
      'Sorts every app outside a folder into categories again. Apps you moved go back.';

  @override
  String get reorder => 'Reorder';

  @override
  String get reorderDone => 'Apps sorted into categories';

  @override
  String get hiddenApps => 'Hidden apps';

  @override
  String get noHiddenTitle => 'No hidden apps';

  @override
  String get noHiddenBody => 'Long press an app and choose Hide.';

  @override
  String get makeVisible => 'Make visible';

  @override
  String addCount(int count) {
    return 'Add $count';
  }

  @override
  String get customOrderTitle => 'Switch to custom order?';

  @override
  String customOrderBody(String from, String to) {
    return 'Sorting goes from \"$from\" to \"$to\". Icons stay where you drag them.';
  }

  @override
  String get sortByName => 'By name';

  @override
  String get sortByInstallTime => 'By install time';

  @override
  String get sortByUsage => 'By usage';

  @override
  String get sortByIconColor => 'By icon color';

  @override
  String get sortCustom => 'Custom';

  @override
  String get sortName => 'Name';

  @override
  String get sortInstallTime => 'Install time';

  @override
  String get sortUsage => 'Usage';

  @override
  String get sortIconColor => 'Icon color';

  @override
  String get left => 'Left';

  @override
  String get bottom => 'Bottom';

  @override
  String get right => 'Right';

  @override
  String get appearance => 'Appearance';

  @override
  String get iconPack => 'Icon pack';

  @override
  String get iconPackPreview => 'Preview';

  @override
  String get systemIcons => 'System icons';

  @override
  String get layout => 'Layout';

  @override
  String get columns => 'Columns';

  @override
  String get categoryBarPosition => 'Category bar position';

  @override
  String get stackFromBottom => 'Stack apps from bottom';

  @override
  String get stackFromBottomDescription => 'First row at the bottom';

  @override
  String get moveIconsDown => 'Move icons down';

  @override
  String get moveIconsDownDescription => 'Keep icons near your thumb';

  @override
  String get iconLabels => 'Icon labels';

  @override
  String get iconLabelsDescription => 'Show app names';

  @override
  String get categoriesLabel => 'Categories label';

  @override
  String get categoriesLabelDescription => 'Show category names';

  @override
  String get gestures => 'Gestures';

  @override
  String get searchByIndex => 'Search apps by index';

  @override
  String get searchByIndexDescription =>
      'Find apps by first letter. With the bar at a side, pull it toward the icons.';

  @override
  String get gestureSupport => 'Gesture support';

  @override
  String get gestureSupportDescription => 'Pull down to close';

  @override
  String get system => 'System';

  @override
  String get homeApp => 'Home app';

  @override
  String get homeAppOn => 'Drawer is your Home app';

  @override
  String get homeAppOff => 'Make Drawer your Home app';

  @override
  String get homeAppFailed => 'Could not open the Home app settings.';

  @override
  String get hideFromRecents => 'Hide from Recents';

  @override
  String get hideFromRecentsDescription => 'Keep Drawer out of Recents';

  @override
  String get backup => 'Backup';

  @override
  String get exportBackup => 'Export backup';

  @override
  String get importBackup => 'Import backup';

  @override
  String get importFromSmartLauncher => 'Import from Smart Launcher';

  @override
  String get about => 'About';

  @override
  String get githubRepository => 'GitHub repository';

  @override
  String get thirdPartyNotices => 'Third-party notices';

  @override
  String aboutVersion(String version) {
    return 'Drawer $version';
  }

  @override
  String get noAppOpensLink => 'No app can open this link.';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get automatic => 'Automatic';

  @override
  String get automaticDescription => 'Follow your phone';

  @override
  String get materialYou => 'Material You';

  @override
  String get materialYouDescription => 'Use your phone\'s colors';

  @override
  String get liquidGlass => 'Liquid Glass';

  @override
  String get liquidGlassFooter =>
      'Clear is more see-through. Tinted adds contrast.';

  @override
  String get glassOpacity => 'Glass opacity, from clear to tinted';

  @override
  String get glassFolders => 'Glass folders';

  @override
  String get glassFoldersDescription => 'Liquid Glass behind folder icons';

  @override
  String get wallpaper => 'Wallpaper';

  @override
  String get wallpaperFooter =>
      'The glass needs a picture of your wallpaper. Capture takes one of the bare wallpaper.';

  @override
  String get wallpaperPicture => 'Wallpaper picture';

  @override
  String get wallpaperPictureNone => 'Capture it for the glass';

  @override
  String get wallpaperPictureAgain => 'Capture again after changing it';

  @override
  String get removePicture => 'Remove picture';

  @override
  String get chooseAPictureInstead => 'Choose a picture instead';

  @override
  String get chooseAPictureDescription =>
      'A screenshot or your wallpaper image';

  @override
  String get chooseAPicture => 'Choose a picture';

  @override
  String get blur => 'Blur';

  @override
  String get blurDescription => 'Blur the wallpaper behind Drawer';

  @override
  String get darkDimsWallpaper => 'Dark Appearance Dims Wallpaper';

  @override
  String get askWhenWallpaperChanges => 'Ask when the wallpaper changes';

  @override
  String get askWhenWallpaperChangesDescription =>
      'Offer to capture the new one';

  @override
  String get glassQuality => 'Glass quality';

  @override
  String get glassQualityFooter =>
      'Best bends the wallpaper like a lens. Balanced and Fast draw simpler glass.';

  @override
  String get best => 'Best';

  @override
  String get balanced => 'Balanced';

  @override
  String get fast => 'Fast';

  @override
  String get wallpaperCaptured => 'Wallpaper captured';

  @override
  String get wallpaperCaptureFailed =>
      'Couldn’t capture the wallpaper. Try again.';

  @override
  String get pictureFailed => 'Could not use that picture.';

  @override
  String get setUpWallpaperTitle => 'Set up your wallpaper';

  @override
  String get setUpWallpaperBody =>
      'The glass needs a picture of your wallpaper. You can also add it later in Settings › Appearance.';

  @override
  String get setUpHomeTitle => 'Make Drawer your Home app?';

  @override
  String get setUpHomeBody =>
      'Android will ask you to confirm. Drawer then opens when you press Home, instead of your launcher.';

  @override
  String get setAsDefault => 'Set as default';

  @override
  String get wallpaperChangedTitle => 'Your wallpaper changed';

  @override
  String get wallpaperChangedBody => 'Capture the new one?';

  @override
  String get dontAskAgain => 'Don\'t ask again';

  @override
  String get noIconPacks =>
      'No icon packs installed. Get one from the Play Store.';

  @override
  String get iconPackStyles => 'Styles each icon (Icon Pack Studio)';

  @override
  String get backupSaved => 'Backup saved';

  @override
  String get backupSaveFailed => 'Could not save the backup.';

  @override
  String get importBackupQuestion => 'Import a backup?';

  @override
  String get importBackupBody =>
      'It replaces your categories, folders, hidden apps and settings.';

  @override
  String get pickBackup => 'Pick backup';

  @override
  String get backupImported => 'Backup imported';

  @override
  String get backupReadFailed => 'Could not read the backup.';

  @override
  String get notADrawerBackup => 'That file is not a Drawer backup.';

  @override
  String get backupNewer => 'That backup is from a newer Drawer. Update first.';

  @override
  String get slImportQuestion => 'Import from Smart Launcher?';

  @override
  String get slImportBody =>
      'Pick a .slbk backup. It replaces your categories, folders, icon order and hidden apps.';

  @override
  String get slImportedTitle => 'Imported from Smart Launcher';

  @override
  String slSummary(int categories, int folders, int apps) {
    return '$categories categories, $folders folders and $apps apps, in Smart Launcher\'s order. Sorting is now Custom.';
  }

  @override
  String slSummaryHidden(int categories, int folders, int apps, int hidden) {
    return '$categories categories, $folders folders and $apps apps ($hidden hidden), in Smart Launcher\'s order. Sorting is now Custom.';
  }

  @override
  String slOtherProfile(String list) {
    return 'In a profile Drawer cannot see: $list. Their place is kept.';
  }

  @override
  String slShortcuts(int count, String list) {
    return 'Shortcuts are not supported: $count left out ($list).';
  }

  @override
  String slNotInstalled(String list) {
    return 'Not installed: $list. Their place is kept.';
  }

  @override
  String get slNoCategories => 'The backup has no App page categories.';

  @override
  String get crashTitle => 'Drawer stopped last time';

  @override
  String get crashCopied => 'Copied the crash report';

  @override
  String get categoryPhone => 'Communication';

  @override
  String get categorySocial => 'Social';

  @override
  String get categoryInternet => 'Internet';

  @override
  String get categoryMedia => 'Media';

  @override
  String get categoryCamera => 'Photography';

  @override
  String get categoryMusic => 'Music';

  @override
  String get categoryGames => 'Games';

  @override
  String get categoryEntertain => 'Entertainment';

  @override
  String get categoryReading => 'News & Reading';

  @override
  String get categoryProductivity => 'Productivity';

  @override
  String get categoryBusiness => 'Business';

  @override
  String get categoryEducation => 'Education';

  @override
  String get categoryFinance => 'Finance';

  @override
  String get categoryShopping => 'Shopping';

  @override
  String get categoryLifestyle => 'Lifestyle';

  @override
  String get categoryTravel => 'Travel';

  @override
  String get categoryNavigation => 'Navigation';

  @override
  String get categoryFitness => 'Fitness';

  @override
  String get categoryMedical => 'Health';

  @override
  String get categorySport => 'Sport';

  @override
  String get categoryWeather => 'Weather';

  @override
  String get categoryWearable => 'Wearables';

  @override
  String get categoryTheming => 'Personalization';

  @override
  String get categoryUtility => 'Utilities';

  @override
  String get categorySettings => 'Settings';
}
