// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appName => 'Drawer';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get ok => 'OK';

  @override
  String get yes => 'Ja';

  @override
  String get no => 'Nein';

  @override
  String get back => 'Zurück';

  @override
  String get search => 'Suchen';

  @override
  String get closeSearch => 'Suche schließen';

  @override
  String get menu => 'Menü';

  @override
  String get clear => 'Löschen';

  @override
  String get copy => 'Kopieren';

  @override
  String get rename => 'Umbenennen';

  @override
  String get remove => 'Entfernen';

  @override
  String get capture => 'Aufnehmen';

  @override
  String get notNow => 'Später';

  @override
  String get settings => 'Einstellungen';

  @override
  String get add => 'Hinzufügen';

  @override
  String get searchApps => 'Apps suchen';

  @override
  String get noApps => 'Keine Apps';

  @override
  String get noAppsFound => 'Keine Apps gefunden';

  @override
  String get emptyCategoryTitle => 'Diese Kategorie ist leer';

  @override
  String get emptyCategoryBody =>
      'Zieh Symbole auf das Symbol dieser Kategorie, um sie zu füllen, oder entferne sie.';

  @override
  String get quickMenu => 'Schnellmenü';

  @override
  String get closeMenu => 'Menü schließen';

  @override
  String get categoryBar => 'Kategorieleiste';

  @override
  String get category => 'Kategorie';

  @override
  String get folder => 'Ordner';

  @override
  String get newCategoryName => 'Neu';

  @override
  String get closeFolder => 'Ordner schließen';

  @override
  String get folderName => 'Ordnername';

  @override
  String get addApps => 'Apps hinzufügen';

  @override
  String get emptyFolderTitle => 'Dieser Ordner ist leer';

  @override
  String get emptyFolderBody => 'Tippe auf +, um Apps hinzuzufügen';

  @override
  String addToFolderNamed(String name) {
    return 'Zu „$name“ hinzufügen';
  }

  @override
  String get newFolder => 'Neuer Ordner';

  @override
  String get addToFolder => 'Zu Ordner hinzufügen';

  @override
  String get removeFromFolder => 'Aus Ordner entfernen';

  @override
  String get removeFolder => 'Ordner auflösen';

  @override
  String appCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Apps',
      one: '1 App',
    );
    return '$_temp0';
  }

  @override
  String get appInfo => 'App-Info';

  @override
  String get moveToCategory => 'In Kategorie verschieben';

  @override
  String get hide => 'Ausblenden';

  @override
  String get uninstall => 'Deinstallieren';

  @override
  String appHidden(String name) {
    return '$name ausgeblendet. Du findest die App unter Menü › Ausgeblendete Apps.';
  }

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get categoryName => 'Kategoriename';

  @override
  String get changeIcon => 'Symbol ändern';

  @override
  String get icon => 'Symbol';

  @override
  String get moveTo => 'Verschieben nach';

  @override
  String removeCategory(String name) {
    return 'Kategorie „$name“ entfernen';
  }

  @override
  String removeCategoryQuestion(String name) {
    return 'Kategorie „$name“ entfernen?';
  }

  @override
  String get cannotRemoveLastCategory =>
      'Die letzte Kategorie kann nicht entfernt werden.';

  @override
  String moveItemsTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Die $count Elemente darin verschieben nach',
      one: 'Das Element darin verschieben nach',
    );
    return '$_temp0';
  }

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente',
      one: '1 Element',
    );
    return '$_temp0';
  }

  @override
  String get addCategory => 'Kategorie hinzufügen';

  @override
  String get customCategory => 'Eigene Kategorie';

  @override
  String get suggested => 'Vorschläge';

  @override
  String get newCategory => 'Neue Kategorie';

  @override
  String get editCategories => 'Kategorien bearbeiten';

  @override
  String get organizeTitle => 'Passende Apps hierher verschieben?';

  @override
  String organizeBody(String apps, String category) {
    return 'Diese Apps kämen nach „$category“: $apps.';
  }

  @override
  String listAndMore(String shown, int count) {
    return '$shown und $count weitere';
  }

  @override
  String get addFolder => 'Ordner hinzufügen';

  @override
  String get sorting => 'Sortierung';

  @override
  String get reorderApps => 'Apps neu einsortieren';

  @override
  String get reorderQuestion => 'Apps neu einsortieren?';

  @override
  String get reorderBody =>
      'Sortiert alle Apps außerhalb von Ordnern neu in Kategorien ein. Von dir verschobene Apps kehren in ihre Kategorie zurück.';

  @override
  String get reorder => 'Neu einsortieren';

  @override
  String get reorderDone => 'Apps in Kategorien einsortiert';

  @override
  String get hiddenApps => 'Ausgeblendete Apps';

  @override
  String get noHiddenTitle => 'Keine ausgeblendeten Apps';

  @override
  String get noHiddenBody => 'Halte eine App gedrückt und wähle „Ausblenden“.';

  @override
  String get makeVisible => 'Einblenden';

  @override
  String addCount(int count) {
    return '$count hinzufügen';
  }

  @override
  String get customOrderTitle => 'Zu benutzerdefinierter Reihenfolge wechseln?';

  @override
  String customOrderBody(String from, String to) {
    return 'Die Sortierung wechselt von „$from“ zu „$to“. Symbole bleiben dort, wohin du sie ziehst.';
  }

  @override
  String get sortByName => 'Nach Name';

  @override
  String get sortByInstallTime => 'Nach Installationszeit';

  @override
  String get sortByUsage => 'Nach Nutzung';

  @override
  String get sortByIconColor => 'Nach Symbolfarbe';

  @override
  String get sortCustom => 'Benutzerdefiniert';

  @override
  String get sortName => 'Name';

  @override
  String get sortInstallTime => 'Installationszeit';

  @override
  String get sortUsage => 'Nutzung';

  @override
  String get sortIconColor => 'Symbolfarbe';

  @override
  String get left => 'Links';

  @override
  String get bottom => 'Unten';

  @override
  String get right => 'Rechts';

  @override
  String get appearance => 'Darstellung';

  @override
  String get iconPack => 'Symbolpaket';

  @override
  String get iconPackPreview => 'Vorschau';

  @override
  String get systemIcons => 'Systemsymbole';

  @override
  String get layout => 'Layout';

  @override
  String get columns => 'Spalten';

  @override
  String get categoryBarPosition => 'Position der Kategorieleiste';

  @override
  String get stackFromBottom => 'Apps von unten anordnen';

  @override
  String get stackFromBottomDescription => 'Erste Reihe ganz unten';

  @override
  String get moveIconsDown => 'Symbole nach unten';

  @override
  String get moveIconsDownDescription => 'Symbole in Daumennähe halten';

  @override
  String get iconLabels => 'Symbolbeschriftungen';

  @override
  String get iconLabelsDescription => 'App-Namen anzeigen';

  @override
  String get categoriesLabel => 'Kategoriebeschriftungen';

  @override
  String get categoriesLabelDescription => 'Kategorienamen anzeigen';

  @override
  String get gestures => 'Gesten';

  @override
  String get searchByIndex => 'Apps über Index suchen';

  @override
  String get searchByIndexDescription =>
      'Apps nach Anfangsbuchstaben finden. Ist die Leiste an der Seite, zieh sie zu den Symbolen hin.';

  @override
  String get gestureSupport => 'Gestensteuerung';

  @override
  String get gestureSupportDescription => 'Zum Schließen nach unten ziehen';

  @override
  String get system => 'System';

  @override
  String get homeApp => 'Start-App';

  @override
  String get homeAppOn => 'Drawer ist deine Start-App';

  @override
  String get homeAppOff => 'Drawer als Start-App festlegen';

  @override
  String get homeAppFailed =>
      'Die Einstellungen für die Start-App lassen sich nicht öffnen.';

  @override
  String get hideFromRecents => 'In „Letzte Apps“ ausblenden';

  @override
  String get hideFromRecentsDescription =>
      'Drawer nicht unter „Letzte Apps“ zeigen';

  @override
  String get backup => 'Sicherung';

  @override
  String get exportBackup => 'Sicherung exportieren';

  @override
  String get importBackup => 'Sicherung importieren';

  @override
  String get importFromSmartLauncher => 'Aus Smart Launcher importieren';

  @override
  String get about => 'Über';

  @override
  String get githubRepository => 'GitHub-Repository';

  @override
  String get thirdPartyNotices => 'Hinweise zu Drittanbietern';

  @override
  String aboutVersion(String version) {
    return 'Drawer $version';
  }

  @override
  String get noAppOpensLink => 'Keine App kann diesen Link öffnen.';

  @override
  String get light => 'Hell';

  @override
  String get dark => 'Dunkel';

  @override
  String get automatic => 'Automatisch';

  @override
  String get automaticDescription => 'Wie auf deinem Smartphone';

  @override
  String get materialYou => 'Material You';

  @override
  String get materialYouDescription => 'Farben deines Smartphones verwenden';

  @override
  String get liquidGlass => 'Liquid Glass';

  @override
  String get liquidGlassFooter =>
      'Klar ist durchsichtiger. Getönt sorgt für mehr Kontrast.';

  @override
  String get glassOpacity => 'Deckkraft des Glases, von klar bis getönt';

  @override
  String get glassFolders => 'Glasordner';

  @override
  String get glassFoldersDescription => 'Liquid Glass hinter Ordnersymbolen';

  @override
  String get wallpaper => 'Hintergrund';

  @override
  String get wallpaperFooter =>
      'Das Glas braucht ein Bild deines Hintergrunds. „Aufnehmen“ nimmt den bloßen Hintergrund auf.';

  @override
  String get wallpaperPicture => 'Hintergrundbild';

  @override
  String get wallpaperPictureNone => 'Für das Glas aufnehmen';

  @override
  String get wallpaperPictureAgain => 'Nach einem Wechsel erneut aufnehmen';

  @override
  String get removePicture => 'Bild entfernen';

  @override
  String get chooseAPictureInstead => 'Stattdessen ein Bild wählen';

  @override
  String get chooseAPictureDescription =>
      'Ein Screenshot oder dein Hintergrundbild';

  @override
  String get chooseAPicture => 'Bild wählen';

  @override
  String get blur => 'Unschärfe';

  @override
  String get blurDescription => 'Hintergrund hinter Drawer weichzeichnen';

  @override
  String get darkDimsWallpaper => 'Dunkle Darstellung dunkelt Hintergrund ab';

  @override
  String get askWhenWallpaperChanges => 'Bei neuem Hintergrund fragen';

  @override
  String get askWhenWallpaperChangesDescription =>
      'Anbieten, den neuen aufzunehmen';

  @override
  String get glassQuality => 'Glasqualität';

  @override
  String get glassQualityFooter =>
      '„Beste“ bricht den Hintergrund wie eine Linse. „Ausgewogen“ und „Schnell“ zeichnen einfacheres Glas.';

  @override
  String get best => 'Beste';

  @override
  String get balanced => 'Ausgewogen';

  @override
  String get fast => 'Schnell';

  @override
  String get wallpaperCaptured => 'Hintergrund aufgenommen';

  @override
  String get wallpaperCaptureFailed =>
      'Hintergrund konnte nicht aufgenommen werden. Versuch es noch einmal.';

  @override
  String get pictureFailed => 'Dieses Bild kann nicht verwendet werden.';

  @override
  String get setUpWallpaperTitle => 'Hintergrund einrichten';

  @override
  String get setUpWallpaperBody =>
      'Das Glas braucht ein Bild deines Hintergrunds. Du kannst es auch später unter Einstellungen › Darstellung hinzufügen.';

  @override
  String get setUpHomeTitle => 'Drawer als Start-App festlegen?';

  @override
  String get setUpHomeBody =>
      'Android fragt dich um Bestätigung. Drawer öffnet sich dann beim Drücken der Home-Taste statt deines Launchers.';

  @override
  String get setAsDefault => 'Als Standard festlegen';

  @override
  String get wallpaperChangedTitle => 'Dein Hintergrund hat sich geändert';

  @override
  String get wallpaperChangedBody => 'Den neuen aufnehmen?';

  @override
  String get dontAskAgain => 'Nicht mehr fragen';

  @override
  String get noIconPacks =>
      'Keine Symbolpakete installiert. Hol dir eins im Play Store.';

  @override
  String get iconPackStyles => 'Gestaltet jedes Symbol (Icon Pack Studio)';

  @override
  String get backupSaved => 'Sicherung gespeichert';

  @override
  String get backupSaveFailed =>
      'Die Sicherung konnte nicht gespeichert werden.';

  @override
  String get importBackupQuestion => 'Eine Sicherung importieren?';

  @override
  String get importBackupBody =>
      'Sie ersetzt deine Kategorien, Ordner, ausgeblendeten Apps und Einstellungen.';

  @override
  String get pickBackup => 'Sicherung wählen';

  @override
  String get backupImported => 'Sicherung importiert';

  @override
  String get backupReadFailed => 'Die Sicherung konnte nicht gelesen werden.';

  @override
  String get notADrawerBackup => 'Diese Datei ist keine Drawer-Sicherung.';

  @override
  String get backupNewer =>
      'Diese Sicherung stammt aus einer neueren Drawer-Version. Aktualisiere Drawer zuerst.';

  @override
  String get slImportQuestion => 'Aus Smart Launcher importieren?';

  @override
  String get slImportBody =>
      'Wähle eine .slbk-Sicherung. Sie ersetzt deine Kategorien, Ordner, Symbolreihenfolge und ausgeblendeten Apps.';

  @override
  String get slImportedTitle => 'Aus Smart Launcher importiert';

  @override
  String slSummary(int categories, int folders, int apps) {
    return '$categories Kategorien, $folders Ordner und $apps Apps, in der Reihenfolge von Smart Launcher. Die Sortierung ist jetzt „Benutzerdefiniert“.';
  }

  @override
  String slSummaryHidden(int categories, int folders, int apps, int hidden) {
    return '$categories Kategorien, $folders Ordner und $apps Apps ($hidden ausgeblendet), in der Reihenfolge von Smart Launcher. Die Sortierung ist jetzt „Benutzerdefiniert“.';
  }

  @override
  String slOtherProfile(String list) {
    return 'In einem Profil, das Drawer nicht sieht: $list. Ihr Platz bleibt erhalten.';
  }

  @override
  String slShortcuts(int count, String list) {
    return 'Verknüpfungen werden nicht unterstützt: $count ausgelassen ($list).';
  }

  @override
  String slNotInstalled(String list) {
    return 'Nicht installiert: $list. Ihr Platz bleibt erhalten.';
  }

  @override
  String get slNoCategories =>
      'Die Sicherung enthält keine Kategorien der App-Seite.';

  @override
  String get crashTitle => 'Drawer ist beim letzten Mal abgestürzt';

  @override
  String get crashCopied => 'Absturzbericht kopiert';

  @override
  String get categoryPhone => 'Kommunikation';

  @override
  String get categorySocial => 'Soziales';

  @override
  String get categoryInternet => 'Internet';

  @override
  String get categoryMedia => 'Medien';

  @override
  String get categoryCamera => 'Fotografie';

  @override
  String get categoryMusic => 'Musik';

  @override
  String get categoryGames => 'Spiele';

  @override
  String get categoryEntertain => 'Unterhaltung';

  @override
  String get categoryReading => 'News & Lesen';

  @override
  String get categoryProductivity => 'Produktivität';

  @override
  String get categoryBusiness => 'Business';

  @override
  String get categoryEducation => 'Bildung';

  @override
  String get categoryFinance => 'Finanzen';

  @override
  String get categoryShopping => 'Shopping';

  @override
  String get categoryLifestyle => 'Lifestyle';

  @override
  String get categoryTravel => 'Reisen';

  @override
  String get categoryNavigation => 'Navigation';

  @override
  String get categoryFitness => 'Fitness';

  @override
  String get categoryMedical => 'Gesundheit';

  @override
  String get categorySport => 'Sport';

  @override
  String get categoryWeather => 'Wetter';

  @override
  String get categoryWearable => 'Wearables';

  @override
  String get categoryTheming => 'Personalisierung';

  @override
  String get categoryUtility => 'Tools';

  @override
  String get categorySettings => 'Einstellungen';
}
