import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('de'),
    Locale('es'),
    Locale('fr'),
    Locale('ja'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Drawer'**
  String get appName;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @closeSearch.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get closeSearch;

  /// No description provided for @menu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @capture.
  ///
  /// In en, this message translates to:
  /// **'Capture'**
  String get capture;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// A menu row that opens the choices of what to add (a folder, a category).
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @searchApps.
  ///
  /// In en, this message translates to:
  /// **'Search apps'**
  String get searchApps;

  /// No description provided for @noApps.
  ///
  /// In en, this message translates to:
  /// **'No apps'**
  String get noApps;

  /// No description provided for @noAppsFound.
  ///
  /// In en, this message translates to:
  /// **'No apps found'**
  String get noAppsFound;

  /// No description provided for @emptyCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'This category is empty'**
  String get emptyCategoryTitle;

  /// No description provided for @emptyCategoryBody.
  ///
  /// In en, this message translates to:
  /// **'Drag icons onto this category\'s icon to fill it, or remove it.'**
  String get emptyCategoryBody;

  /// No description provided for @quickMenu.
  ///
  /// In en, this message translates to:
  /// **'Quick menu'**
  String get quickMenu;

  /// No description provided for @closeMenu.
  ///
  /// In en, this message translates to:
  /// **'Close menu'**
  String get closeMenu;

  /// No description provided for @categoryBar.
  ///
  /// In en, this message translates to:
  /// **'Category bar'**
  String get categoryBar;

  /// In the Add menu: adds a category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// In the Add menu: adds a folder. Also the name a folder has until it is given one.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get folder;

  /// The name a new category has when none was typed.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newCategoryName;

  /// No description provided for @closeFolder.
  ///
  /// In en, this message translates to:
  /// **'Close folder'**
  String get closeFolder;

  /// No description provided for @folderName.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get folderName;

  /// No description provided for @addApps.
  ///
  /// In en, this message translates to:
  /// **'Add apps'**
  String get addApps;

  /// No description provided for @emptyFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'This folder is empty'**
  String get emptyFolderTitle;

  /// No description provided for @emptyFolderBody.
  ///
  /// In en, this message translates to:
  /// **'Tap + to add apps'**
  String get emptyFolderBody;

  /// No description provided for @addToFolderNamed.
  ///
  /// In en, this message translates to:
  /// **'Add to {name}'**
  String addToFolderNamed(String name);

  /// No description provided for @newFolder.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get newFolder;

  /// No description provided for @addToFolder.
  ///
  /// In en, this message translates to:
  /// **'Add to folder'**
  String get addToFolder;

  /// No description provided for @removeFromFolder.
  ///
  /// In en, this message translates to:
  /// **'Remove from folder'**
  String get removeFromFolder;

  /// No description provided for @removeFolder.
  ///
  /// In en, this message translates to:
  /// **'Remove folder'**
  String get removeFolder;

  /// No description provided for @appCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 app} other{{count} apps}}'**
  String appCount(int count);

  /// No description provided for @appInfo.
  ///
  /// In en, this message translates to:
  /// **'App info'**
  String get appInfo;

  /// No description provided for @moveToCategory.
  ///
  /// In en, this message translates to:
  /// **'Move to category'**
  String get moveToCategory;

  /// No description provided for @hide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hide;

  /// No description provided for @uninstall.
  ///
  /// In en, this message translates to:
  /// **'Uninstall'**
  String get uninstall;

  /// {name} is an app. "Menu › Hidden apps" is the path to the list of hidden apps.
  ///
  /// In en, this message translates to:
  /// **'{name} hidden. Find it in Menu › Hidden apps.'**
  String appHidden(String name);

  /// No description provided for @versionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String versionLabel(String version);

  /// No description provided for @categoryName.
  ///
  /// In en, this message translates to:
  /// **'Category name'**
  String get categoryName;

  /// No description provided for @changeIcon.
  ///
  /// In en, this message translates to:
  /// **'Change icon'**
  String get changeIcon;

  /// No description provided for @icon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get icon;

  /// No description provided for @moveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to'**
  String get moveTo;

  /// No description provided for @removeCategory.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{name}\" category'**
  String removeCategory(String name);

  /// No description provided for @removeCategoryQuestion.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{name}\" category?'**
  String removeCategoryQuestion(String name);

  /// No description provided for @cannotRemoveLastCategory.
  ///
  /// In en, this message translates to:
  /// **'Can\'t remove the last category.'**
  String get cannotRemoveLastCategory;

  /// No description provided for @moveItemsTo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Move its 1 item to} other{Move its {count} items to}}'**
  String moveItemsTo(int count);

  /// No description provided for @itemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String itemCount(int count);

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get addCategory;

  /// No description provided for @customCategory.
  ///
  /// In en, this message translates to:
  /// **'Custom category'**
  String get customCategory;

  /// No description provided for @suggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested'**
  String get suggested;

  /// No description provided for @newCategory.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get newCategory;

  /// No description provided for @editCategories.
  ///
  /// In en, this message translates to:
  /// **'Edit categories'**
  String get editCategories;

  /// No description provided for @organizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Move matching apps in?'**
  String get organizeTitle;

  /// {apps} is a list of app names, {category} the new category.
  ///
  /// In en, this message translates to:
  /// **'{apps} would move to \"{category}\".'**
  String organizeBody(String apps, String category);

  /// {shown} is a list of names, {count} how many more there are.
  ///
  /// In en, this message translates to:
  /// **'{shown} and {count} more'**
  String listAndMore(String shown, int count);

  /// No description provided for @addFolder.
  ///
  /// In en, this message translates to:
  /// **'Add folder'**
  String get addFolder;

  /// No description provided for @sorting.
  ///
  /// In en, this message translates to:
  /// **'Sorting'**
  String get sorting;

  /// No description provided for @reorderApps.
  ///
  /// In en, this message translates to:
  /// **'Reorder apps'**
  String get reorderApps;

  /// No description provided for @reorderQuestion.
  ///
  /// In en, this message translates to:
  /// **'Reorder apps?'**
  String get reorderQuestion;

  /// No description provided for @reorderBody.
  ///
  /// In en, this message translates to:
  /// **'Sorts every app outside a folder into categories again. Apps you moved go back.'**
  String get reorderBody;

  /// No description provided for @reorder.
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get reorder;

  /// No description provided for @reorderDone.
  ///
  /// In en, this message translates to:
  /// **'Apps sorted into categories'**
  String get reorderDone;

  /// No description provided for @hiddenApps.
  ///
  /// In en, this message translates to:
  /// **'Hidden apps'**
  String get hiddenApps;

  /// No description provided for @noHiddenTitle.
  ///
  /// In en, this message translates to:
  /// **'No hidden apps'**
  String get noHiddenTitle;

  /// No description provided for @noHiddenBody.
  ///
  /// In en, this message translates to:
  /// **'Long press an app and choose Hide.'**
  String get noHiddenBody;

  /// No description provided for @makeVisible.
  ///
  /// In en, this message translates to:
  /// **'Make visible'**
  String get makeVisible;

  /// No description provided for @addCount.
  ///
  /// In en, this message translates to:
  /// **'Add {count}'**
  String addCount(int count);

  /// No description provided for @customOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch to custom order?'**
  String get customOrderTitle;

  /// {from} and {to} are names of sortings, such as "By name" and "Custom".
  ///
  /// In en, this message translates to:
  /// **'Sorting goes from \"{from}\" to \"{to}\". Icons stay where you drag them.'**
  String customOrderBody(String from, String to);

  /// No description provided for @sortByName.
  ///
  /// In en, this message translates to:
  /// **'By name'**
  String get sortByName;

  /// No description provided for @sortByInstallTime.
  ///
  /// In en, this message translates to:
  /// **'By install time'**
  String get sortByInstallTime;

  /// No description provided for @sortByUsage.
  ///
  /// In en, this message translates to:
  /// **'By usage'**
  String get sortByUsage;

  /// No description provided for @sortByIconColor.
  ///
  /// In en, this message translates to:
  /// **'By icon color'**
  String get sortByIconColor;

  /// The sorting in which icons stay where the user drags them.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get sortCustom;

  /// A short label on a button: sort by name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get sortName;

  /// A short label on a button: sort by install time.
  ///
  /// In en, this message translates to:
  /// **'Install time'**
  String get sortInstallTime;

  /// A short label on a button: sort by how often apps are opened.
  ///
  /// In en, this message translates to:
  /// **'Usage'**
  String get sortUsage;

  /// A short label on a button: sort by the colour of the icons.
  ///
  /// In en, this message translates to:
  /// **'Icon color'**
  String get sortIconColor;

  /// Where the category bar is.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get left;

  /// Where the category bar is.
  ///
  /// In en, this message translates to:
  /// **'Bottom'**
  String get bottom;

  /// Where the category bar is.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get right;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @iconPack.
  ///
  /// In en, this message translates to:
  /// **'Icon pack'**
  String get iconPack;

  /// What a screen reader says for the row of app icons at the top of the Icon pack page, which shows them in the chosen pack.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get iconPackPreview;

  /// No description provided for @systemIcons.
  ///
  /// In en, this message translates to:
  /// **'System icons'**
  String get systemIcons;

  /// No description provided for @layout.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get layout;

  /// No description provided for @columns.
  ///
  /// In en, this message translates to:
  /// **'Columns'**
  String get columns;

  /// No description provided for @categoryBarPosition.
  ///
  /// In en, this message translates to:
  /// **'Category bar position'**
  String get categoryBarPosition;

  /// No description provided for @stackFromBottom.
  ///
  /// In en, this message translates to:
  /// **'Stack apps from bottom'**
  String get stackFromBottom;

  /// No description provided for @stackFromBottomDescription.
  ///
  /// In en, this message translates to:
  /// **'First row at the bottom'**
  String get stackFromBottomDescription;

  /// No description provided for @moveIconsDown.
  ///
  /// In en, this message translates to:
  /// **'Move icons down'**
  String get moveIconsDown;

  /// No description provided for @moveIconsDownDescription.
  ///
  /// In en, this message translates to:
  /// **'Keep icons near your thumb'**
  String get moveIconsDownDescription;

  /// No description provided for @iconLabels.
  ///
  /// In en, this message translates to:
  /// **'Icon labels'**
  String get iconLabels;

  /// No description provided for @iconLabelsDescription.
  ///
  /// In en, this message translates to:
  /// **'Show app names'**
  String get iconLabelsDescription;

  /// No description provided for @categoriesLabel.
  ///
  /// In en, this message translates to:
  /// **'Categories label'**
  String get categoriesLabel;

  /// No description provided for @categoriesLabelDescription.
  ///
  /// In en, this message translates to:
  /// **'Show category names'**
  String get categoriesLabelDescription;

  /// No description provided for @gestures.
  ///
  /// In en, this message translates to:
  /// **'Gestures'**
  String get gestures;

  /// No description provided for @searchByIndex.
  ///
  /// In en, this message translates to:
  /// **'Search apps by index'**
  String get searchByIndex;

  /// No description provided for @searchByIndexDescription.
  ///
  /// In en, this message translates to:
  /// **'Find apps by first letter. With the bar at a side, pull it toward the icons.'**
  String get searchByIndexDescription;

  /// No description provided for @gestureSupport.
  ///
  /// In en, this message translates to:
  /// **'Gesture support'**
  String get gestureSupport;

  /// No description provided for @gestureSupportDescription.
  ///
  /// In en, this message translates to:
  /// **'Pull down to close'**
  String get gestureSupportDescription;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @homeApp.
  ///
  /// In en, this message translates to:
  /// **'Home app'**
  String get homeApp;

  /// No description provided for @homeAppOn.
  ///
  /// In en, this message translates to:
  /// **'Drawer is your Home app'**
  String get homeAppOn;

  /// No description provided for @homeAppOff.
  ///
  /// In en, this message translates to:
  /// **'Make Drawer your Home app'**
  String get homeAppOff;

  /// No description provided for @homeAppFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the Home app settings.'**
  String get homeAppFailed;

  /// No description provided for @hideFromRecents.
  ///
  /// In en, this message translates to:
  /// **'Hide from Recents'**
  String get hideFromRecents;

  /// No description provided for @hideFromRecentsDescription.
  ///
  /// In en, this message translates to:
  /// **'Keep Drawer out of Recents'**
  String get hideFromRecentsDescription;

  /// No description provided for @backup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backup;

  /// No description provided for @exportBackup.
  ///
  /// In en, this message translates to:
  /// **'Export backup'**
  String get exportBackup;

  /// No description provided for @importBackup.
  ///
  /// In en, this message translates to:
  /// **'Import backup'**
  String get importBackup;

  /// No description provided for @importFromSmartLauncher.
  ///
  /// In en, this message translates to:
  /// **'Import from Smart Launcher'**
  String get importFromSmartLauncher;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @githubRepository.
  ///
  /// In en, this message translates to:
  /// **'GitHub repository'**
  String get githubRepository;

  /// No description provided for @thirdPartyNotices.
  ///
  /// In en, this message translates to:
  /// **'Third-party notices'**
  String get thirdPartyNotices;

  /// Under the About section: the app and its version.
  ///
  /// In en, this message translates to:
  /// **'Drawer {version}'**
  String aboutVersion(String version);

  /// No description provided for @noAppOpensLink.
  ///
  /// In en, this message translates to:
  /// **'No app can open this link.'**
  String get noAppOpensLink;

  /// The light appearance.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// The dark appearance.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// The appearance follows the phone: light or dark.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get automatic;

  /// No description provided for @automaticDescription.
  ///
  /// In en, this message translates to:
  /// **'Follow your phone'**
  String get automaticDescription;

  /// No description provided for @materialYou.
  ///
  /// In en, this message translates to:
  /// **'Material You'**
  String get materialYou;

  /// No description provided for @materialYouDescription.
  ///
  /// In en, this message translates to:
  /// **'Use your phone\'s colors'**
  String get materialYouDescription;

  /// No description provided for @liquidGlass.
  ///
  /// In en, this message translates to:
  /// **'Liquid Glass'**
  String get liquidGlass;

  /// No description provided for @liquidGlassFooter.
  ///
  /// In en, this message translates to:
  /// **'Clear is more see-through. Tinted adds contrast.'**
  String get liquidGlassFooter;

  /// No description provided for @glassOpacity.
  ///
  /// In en, this message translates to:
  /// **'Glass opacity, from clear to tinted'**
  String get glassOpacity;

  /// A switch: whether a folder's icon is drawn on Liquid Glass.
  ///
  /// In en, this message translates to:
  /// **'Glass folders'**
  String get glassFolders;

  /// No description provided for @glassFoldersDescription.
  ///
  /// In en, this message translates to:
  /// **'Liquid Glass behind folder icons'**
  String get glassFoldersDescription;

  /// No description provided for @wallpaper.
  ///
  /// In en, this message translates to:
  /// **'Wallpaper'**
  String get wallpaper;

  /// No description provided for @wallpaperFooter.
  ///
  /// In en, this message translates to:
  /// **'The glass needs a picture of your wallpaper. Capture takes one of the bare wallpaper.'**
  String get wallpaperFooter;

  /// No description provided for @wallpaperPicture.
  ///
  /// In en, this message translates to:
  /// **'Wallpaper picture'**
  String get wallpaperPicture;

  /// No description provided for @wallpaperPictureNone.
  ///
  /// In en, this message translates to:
  /// **'Capture it for the glass'**
  String get wallpaperPictureNone;

  /// No description provided for @wallpaperPictureAgain.
  ///
  /// In en, this message translates to:
  /// **'Capture again after changing it'**
  String get wallpaperPictureAgain;

  /// No description provided for @removePicture.
  ///
  /// In en, this message translates to:
  /// **'Remove picture'**
  String get removePicture;

  /// No description provided for @chooseAPictureInstead.
  ///
  /// In en, this message translates to:
  /// **'Choose a picture instead'**
  String get chooseAPictureInstead;

  /// No description provided for @chooseAPictureDescription.
  ///
  /// In en, this message translates to:
  /// **'A screenshot or your wallpaper image'**
  String get chooseAPictureDescription;

  /// No description provided for @chooseAPicture.
  ///
  /// In en, this message translates to:
  /// **'Choose a picture'**
  String get chooseAPicture;

  /// No description provided for @blur.
  ///
  /// In en, this message translates to:
  /// **'Blur'**
  String get blur;

  /// No description provided for @blurDescription.
  ///
  /// In en, this message translates to:
  /// **'Blur the wallpaper behind Drawer'**
  String get blurDescription;

  /// No description provided for @darkDimsWallpaper.
  ///
  /// In en, this message translates to:
  /// **'Dark Appearance Dims Wallpaper'**
  String get darkDimsWallpaper;

  /// No description provided for @askWhenWallpaperChanges.
  ///
  /// In en, this message translates to:
  /// **'Ask when the wallpaper changes'**
  String get askWhenWallpaperChanges;

  /// No description provided for @askWhenWallpaperChangesDescription.
  ///
  /// In en, this message translates to:
  /// **'Offer to capture the new one'**
  String get askWhenWallpaperChangesDescription;

  /// No description provided for @glassQuality.
  ///
  /// In en, this message translates to:
  /// **'Glass quality'**
  String get glassQuality;

  /// No description provided for @glassQualityFooter.
  ///
  /// In en, this message translates to:
  /// **'Best bends the wallpaper like a lens. Balanced and Fast draw simpler glass.'**
  String get glassQualityFooter;

  /// A glass quality: the richest.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get best;

  /// A glass quality: the middle one.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get balanced;

  /// A glass quality: the simplest.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get fast;

  /// No description provided for @wallpaperCaptured.
  ///
  /// In en, this message translates to:
  /// **'Wallpaper captured'**
  String get wallpaperCaptured;

  /// No description provided for @wallpaperCaptureFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t capture the wallpaper. Try again.'**
  String get wallpaperCaptureFailed;

  /// No description provided for @pictureFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not use that picture.'**
  String get pictureFailed;

  /// No description provided for @setUpWallpaperTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your wallpaper'**
  String get setUpWallpaperTitle;

  /// No description provided for @setUpWallpaperBody.
  ///
  /// In en, this message translates to:
  /// **'The glass needs a picture of your wallpaper. You can also add it later in Settings › Appearance.'**
  String get setUpWallpaperBody;

  /// No description provided for @setUpHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Make Drawer your Home app?'**
  String get setUpHomeTitle;

  /// No description provided for @setUpHomeBody.
  ///
  /// In en, this message translates to:
  /// **'Android will ask you to confirm. Drawer then opens when you press Home, instead of your launcher.'**
  String get setUpHomeBody;

  /// No description provided for @setAsDefault.
  ///
  /// In en, this message translates to:
  /// **'Set as default'**
  String get setAsDefault;

  /// No description provided for @wallpaperChangedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your wallpaper changed'**
  String get wallpaperChangedTitle;

  /// No description provided for @wallpaperChangedBody.
  ///
  /// In en, this message translates to:
  /// **'Capture the new one?'**
  String get wallpaperChangedBody;

  /// No description provided for @dontAskAgain.
  ///
  /// In en, this message translates to:
  /// **'Don\'t ask again'**
  String get dontAskAgain;

  /// No description provided for @noIconPacks.
  ///
  /// In en, this message translates to:
  /// **'No icon packs installed. Get one from the Play Store.'**
  String get noIconPacks;

  /// No description provided for @iconPackStyles.
  ///
  /// In en, this message translates to:
  /// **'Styles each icon (Icon Pack Studio)'**
  String get iconPackStyles;

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get backupSaved;

  /// No description provided for @backupSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the backup.'**
  String get backupSaveFailed;

  /// No description provided for @importBackupQuestion.
  ///
  /// In en, this message translates to:
  /// **'Import a backup?'**
  String get importBackupQuestion;

  /// No description provided for @importBackupBody.
  ///
  /// In en, this message translates to:
  /// **'It replaces your categories, folders, hidden apps and settings.'**
  String get importBackupBody;

  /// No description provided for @pickBackup.
  ///
  /// In en, this message translates to:
  /// **'Pick backup'**
  String get pickBackup;

  /// No description provided for @backupImported.
  ///
  /// In en, this message translates to:
  /// **'Backup imported'**
  String get backupImported;

  /// No description provided for @backupReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read the backup.'**
  String get backupReadFailed;

  /// No description provided for @notADrawerBackup.
  ///
  /// In en, this message translates to:
  /// **'That file is not a Drawer backup.'**
  String get notADrawerBackup;

  /// No description provided for @backupNewer.
  ///
  /// In en, this message translates to:
  /// **'That backup is from a newer Drawer. Update first.'**
  String get backupNewer;

  /// No description provided for @slImportQuestion.
  ///
  /// In en, this message translates to:
  /// **'Import from Smart Launcher?'**
  String get slImportQuestion;

  /// Smart Launcher is another app; .slbk is the file type of its backups.
  ///
  /// In en, this message translates to:
  /// **'Pick a .slbk backup. It replaces your categories, folders, icon order and hidden apps.'**
  String get slImportBody;

  /// No description provided for @slImportedTitle.
  ///
  /// In en, this message translates to:
  /// **'Imported from Smart Launcher'**
  String get slImportedTitle;

  /// No description provided for @slSummary.
  ///
  /// In en, this message translates to:
  /// **'{categories} categories, {folders} folders and {apps} apps, in Smart Launcher\'s order. Sorting is now Custom.'**
  String slSummary(int categories, int folders, int apps);

  /// No description provided for @slSummaryHidden.
  ///
  /// In en, this message translates to:
  /// **'{categories} categories, {folders} folders and {apps} apps ({hidden} hidden), in Smart Launcher\'s order. Sorting is now Custom.'**
  String slSummaryHidden(int categories, int folders, int apps, int hidden);

  /// No description provided for @slOtherProfile.
  ///
  /// In en, this message translates to:
  /// **'In a profile Drawer cannot see: {list}. Their place is kept.'**
  String slOtherProfile(String list);

  /// No description provided for @slShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts are not supported: {count} left out ({list}).'**
  String slShortcuts(int count, String list);

  /// No description provided for @slNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Not installed: {list}. Their place is kept.'**
  String slNotInstalled(String list);

  /// No description provided for @slNoCategories.
  ///
  /// In en, this message translates to:
  /// **'The backup has no App page categories.'**
  String get slNoCategories;

  /// No description provided for @crashTitle.
  ///
  /// In en, this message translates to:
  /// **'Drawer stopped last time'**
  String get crashTitle;

  /// No description provided for @crashCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied the crash report'**
  String get crashCopied;

  /// No description provided for @categoryPhone.
  ///
  /// In en, this message translates to:
  /// **'Communication'**
  String get categoryPhone;

  /// No description provided for @categorySocial.
  ///
  /// In en, this message translates to:
  /// **'Social'**
  String get categorySocial;

  /// No description provided for @categoryInternet.
  ///
  /// In en, this message translates to:
  /// **'Internet'**
  String get categoryInternet;

  /// No description provided for @categoryMedia.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get categoryMedia;

  /// No description provided for @categoryCamera.
  ///
  /// In en, this message translates to:
  /// **'Photography'**
  String get categoryCamera;

  /// No description provided for @categoryMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get categoryMusic;

  /// No description provided for @categoryGames.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get categoryGames;

  /// No description provided for @categoryEntertain.
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get categoryEntertain;

  /// No description provided for @categoryReading.
  ///
  /// In en, this message translates to:
  /// **'News & Reading'**
  String get categoryReading;

  /// No description provided for @categoryProductivity.
  ///
  /// In en, this message translates to:
  /// **'Productivity'**
  String get categoryProductivity;

  /// No description provided for @categoryBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get categoryBusiness;

  /// No description provided for @categoryEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get categoryEducation;

  /// No description provided for @categoryFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get categoryFinance;

  /// No description provided for @categoryShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get categoryShopping;

  /// No description provided for @categoryLifestyle.
  ///
  /// In en, this message translates to:
  /// **'Lifestyle'**
  String get categoryLifestyle;

  /// No description provided for @categoryTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get categoryTravel;

  /// No description provided for @categoryNavigation.
  ///
  /// In en, this message translates to:
  /// **'Navigation'**
  String get categoryNavigation;

  /// No description provided for @categoryFitness.
  ///
  /// In en, this message translates to:
  /// **'Fitness'**
  String get categoryFitness;

  /// No description provided for @categoryMedical.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get categoryMedical;

  /// No description provided for @categorySport.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get categorySport;

  /// No description provided for @categoryWeather.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get categoryWeather;

  /// No description provided for @categoryWearable.
  ///
  /// In en, this message translates to:
  /// **'Wearables'**
  String get categoryWearable;

  /// No description provided for @categoryTheming.
  ///
  /// In en, this message translates to:
  /// **'Personalization'**
  String get categoryTheming;

  /// No description provided for @categoryUtility.
  ///
  /// In en, this message translates to:
  /// **'Utilities'**
  String get categoryUtility;

  /// No description provided for @categorySettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get categorySettings;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'ja',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'ja':
      return AppLocalizationsJa();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
