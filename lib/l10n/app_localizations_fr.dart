// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'Drawer';

  @override
  String get cancel => 'Annuler';

  @override
  String get ok => 'OK';

  @override
  String get yes => 'Oui';

  @override
  String get no => 'Non';

  @override
  String get back => 'Retour';

  @override
  String get search => 'Rechercher';

  @override
  String get closeSearch => 'Fermer la recherche';

  @override
  String get menu => 'Menu';

  @override
  String get clear => 'Effacer';

  @override
  String get copy => 'Copier';

  @override
  String get rename => 'Renommer';

  @override
  String get remove => 'Supprimer';

  @override
  String get capture => 'Capturer';

  @override
  String get notNow => 'Plus tard';

  @override
  String get settings => 'Paramètres';

  @override
  String get add => 'Ajouter';

  @override
  String get searchApps => 'Rechercher des applis';

  @override
  String get noApps => 'Aucune appli';

  @override
  String get noAppsFound => 'Aucune appli trouvée';

  @override
  String get emptyCategoryTitle => 'Cette catégorie est vide';

  @override
  String get emptyCategoryBody =>
      'Faites glisser des icônes sur l\'icône de cette catégorie pour la remplir, ou supprimez-la.';

  @override
  String get quickMenu => 'Menu rapide';

  @override
  String get closeMenu => 'Fermer le menu';

  @override
  String get categoryBar => 'Barre des catégories';

  @override
  String get category => 'Catégorie';

  @override
  String get folder => 'Dossier';

  @override
  String get newCategoryName => 'Nouvelle';

  @override
  String get closeFolder => 'Fermer le dossier';

  @override
  String get folderName => 'Nom du dossier';

  @override
  String get addApps => 'Ajouter des applis';

  @override
  String get emptyFolderTitle => 'Ce dossier est vide';

  @override
  String get emptyFolderBody => 'Touchez + pour ajouter des applis';

  @override
  String addToFolderNamed(String name) {
    return 'Ajouter à « $name »';
  }

  @override
  String get newFolder => 'Nouveau dossier';

  @override
  String get addToFolder => 'Ajouter à un dossier';

  @override
  String get removeFromFolder => 'Retirer du dossier';

  @override
  String get removeFolder => 'Supprimer le dossier';

  @override
  String appCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count applis',
      one: '1 appli',
    );
    return '$_temp0';
  }

  @override
  String get appInfo => 'Infos sur l\'appli';

  @override
  String get moveToCategory => 'Déplacer vers une catégorie';

  @override
  String get hide => 'Masquer';

  @override
  String get uninstall => 'Désinstaller';

  @override
  String appHidden(String name) {
    return '$name est masquée. Retrouvez-la dans Menu › Applis masquées.';
  }

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get categoryName => 'Nom de la catégorie';

  @override
  String get changeIcon => 'Changer d\'icône';

  @override
  String get icon => 'Icône';

  @override
  String get moveTo => 'Déplacer vers';

  @override
  String removeCategory(String name) {
    return 'Supprimer la catégorie « $name »';
  }

  @override
  String removeCategoryQuestion(String name) {
    return 'Supprimer la catégorie « $name » ?';
  }

  @override
  String get cannotRemoveLastCategory =>
      'Impossible de supprimer la dernière catégorie.';

  @override
  String moveItemsTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Déplacer ses $count éléments vers',
      one: 'Déplacer son élément vers',
    );
    return '$_temp0';
  }

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments',
      one: '1 élément',
    );
    return '$_temp0';
  }

  @override
  String get addCategory => 'Ajouter une catégorie';

  @override
  String get customCategory => 'Catégorie personnalisée';

  @override
  String get suggested => 'Suggestions';

  @override
  String get newCategory => 'Nouvelle catégorie';

  @override
  String get editCategories => 'Modifier les catégories';

  @override
  String get organizeTitle => 'Y déplacer les applis correspondantes ?';

  @override
  String organizeBody(String apps, String category) {
    return 'Ces applis iraient dans « $category » : $apps.';
  }

  @override
  String listAndMore(String shown, int count) {
    return '$shown et $count autres';
  }

  @override
  String get addFolder => 'Ajouter un dossier';

  @override
  String get sorting => 'Tri';

  @override
  String get reorderApps => 'Reclasser les applis';

  @override
  String get reorderQuestion => 'Reclasser les applis ?';

  @override
  String get reorderBody =>
      'Reclasse en catégories toutes les applis hors des dossiers. Les applis que vous avez déplacées retournent dans leur catégorie.';

  @override
  String get reorder => 'Reclasser';

  @override
  String get reorderDone => 'Applis classées par catégorie';

  @override
  String get hiddenApps => 'Applis masquées';

  @override
  String get noHiddenTitle => 'Aucune appli masquée';

  @override
  String get noHiddenBody =>
      'Appuyez de manière prolongée sur une appli et choisissez Masquer.';

  @override
  String get makeVisible => 'Afficher';

  @override
  String addCount(int count) {
    return 'Ajouter $count';
  }

  @override
  String get customOrderTitle => 'Passer à l\'ordre personnalisé ?';

  @override
  String customOrderBody(String from, String to) {
    return 'Le tri passe de « $from » à « $to ». Les icônes restent là où vous les faites glisser.';
  }

  @override
  String get sortByName => 'Par nom';

  @override
  String get sortByInstallTime => 'Par date d\'installation';

  @override
  String get sortByUsage => 'Par utilisation';

  @override
  String get sortByIconColor => 'Par couleur d\'icône';

  @override
  String get sortCustom => 'Personnalisé';

  @override
  String get sortName => 'Nom';

  @override
  String get sortInstallTime => 'Date d\'installation';

  @override
  String get sortUsage => 'Utilisation';

  @override
  String get sortIconColor => 'Couleur d\'icône';

  @override
  String get left => 'Gauche';

  @override
  String get bottom => 'Bas';

  @override
  String get right => 'Droite';

  @override
  String get appearance => 'Apparence';

  @override
  String get iconPack => 'Pack d\'icônes';

  @override
  String get iconPackPreview => 'Aperçu';

  @override
  String get systemIcons => 'Icônes du système';

  @override
  String get layout => 'Disposition';

  @override
  String get columns => 'Colonnes';

  @override
  String get categoryBarPosition => 'Position de la barre des catégories';

  @override
  String get stackFromBottom => 'Empiler les applis depuis le bas';

  @override
  String get stackFromBottomDescription => 'Première rangée en bas';

  @override
  String get moveIconsDown => 'Descendre les icônes';

  @override
  String get moveIconsDownDescription => 'Garder les icônes près du pouce';

  @override
  String get iconLabels => 'Noms des icônes';

  @override
  String get iconLabelsDescription => 'Afficher le nom des applis';

  @override
  String get categoriesLabel => 'Noms des catégories';

  @override
  String get categoriesLabelDescription => 'Afficher le nom des catégories';

  @override
  String get gestures => 'Gestes';

  @override
  String get searchByIndex => 'Rechercher des applis par index';

  @override
  String get searchByIndexDescription =>
      'Trouvez les applis par leur première lettre. Avec la barre sur le côté, tirez-la vers les icônes.';

  @override
  String get gestureSupport => 'Prise en charge des gestes';

  @override
  String get gestureSupportDescription => 'Tirer vers le bas pour fermer';

  @override
  String get system => 'Système';

  @override
  String get homeApp => 'Appli d\'accueil';

  @override
  String get homeAppOn => 'Drawer est votre appli d\'accueil';

  @override
  String get homeAppOff => 'Faire de Drawer votre appli d\'accueil';

  @override
  String get homeAppFailed =>
      'Impossible d\'ouvrir les réglages de l\'appli d\'accueil.';

  @override
  String get hideFromRecents => 'Masquer des applis récentes';

  @override
  String get hideFromRecentsDescription =>
      'Ne pas afficher Drawer dans les applis récentes';

  @override
  String get backup => 'Sauvegarde';

  @override
  String get exportBackup => 'Exporter une sauvegarde';

  @override
  String get importBackup => 'Importer une sauvegarde';

  @override
  String get importFromSmartLauncher => 'Importer depuis Smart Launcher';

  @override
  String get about => 'À propos';

  @override
  String get githubRepository => 'Dépôt GitHub';

  @override
  String get thirdPartyNotices => 'Licences tierces';

  @override
  String aboutVersion(String version) {
    return 'Drawer $version';
  }

  @override
  String get noAppOpensLink => 'Aucune appli ne peut ouvrir ce lien.';

  @override
  String get light => 'Clair';

  @override
  String get dark => 'Sombre';

  @override
  String get automatic => 'Automatique';

  @override
  String get automaticDescription => 'Comme votre téléphone';

  @override
  String get materialYou => 'Material You';

  @override
  String get materialYouDescription =>
      'Utiliser les couleurs de votre téléphone';

  @override
  String get liquidGlass => 'Liquid Glass';

  @override
  String get liquidGlassFooter =>
      'Transparent laisse mieux voir au travers. Teinté ajoute du contraste.';

  @override
  String get glassOpacity => 'Opacité du verre, de transparent à teinté';

  @override
  String get glassFolders => 'Dossiers en verre';

  @override
  String get glassFoldersDescription =>
      'Liquid Glass derrière les icônes de dossier';

  @override
  String get wallpaper => 'Fond d\'écran';

  @override
  String get wallpaperFooter =>
      'Le verre a besoin d\'une image de votre fond d\'écran. Capturer en prend une du fond d\'écran seul.';

  @override
  String get wallpaperPicture => 'Image du fond d\'écran';

  @override
  String get wallpaperPictureNone => 'À capturer pour le verre';

  @override
  String get wallpaperPictureAgain => 'À recapturer après l\'avoir changé';

  @override
  String get removePicture => 'Supprimer l\'image';

  @override
  String get chooseAPictureInstead => 'Choisir plutôt une image';

  @override
  String get chooseAPictureDescription =>
      'Une capture d\'écran ou l\'image de votre fond d\'écran';

  @override
  String get chooseAPicture => 'Choisir une image';

  @override
  String get blur => 'Flou';

  @override
  String get blurDescription => 'Flouter le fond d\'écran derrière Drawer';

  @override
  String get darkDimsWallpaper =>
      'L\'apparence sombre assombrit le fond d\'écran';

  @override
  String get askWhenWallpaperChanges =>
      'Demander quand le fond d\'écran change';

  @override
  String get askWhenWallpaperChangesDescription =>
      'Proposer de capturer le nouveau';

  @override
  String get glassQuality => 'Qualité du verre';

  @override
  String get glassQualityFooter =>
      '« Optimale » courbe le fond d\'écran comme une lentille. « Équilibrée » et « Rapide » dessinent un verre plus simple.';

  @override
  String get best => 'Optimale';

  @override
  String get balanced => 'Équilibrée';

  @override
  String get fast => 'Rapide';

  @override
  String get wallpaperCaptured => 'Fond d\'écran capturé';

  @override
  String get wallpaperCaptureFailed =>
      'Impossible de capturer le fond d\'écran. Réessayez.';

  @override
  String get pictureFailed => 'Impossible d\'utiliser cette image.';

  @override
  String get setUpWallpaperTitle => 'Configurer votre fond d\'écran';

  @override
  String get setUpWallpaperBody =>
      'Le verre a besoin d\'une image de votre fond d\'écran. Vous pouvez aussi l\'ajouter plus tard dans Paramètres › Apparence.';

  @override
  String get setUpHomeTitle => 'Faire de Drawer votre appli d\'accueil ?';

  @override
  String get setUpHomeBody =>
      'Android vous demandera de confirmer. Drawer s\'ouvrira alors quand vous appuierez sur Accueil, à la place de votre lanceur.';

  @override
  String get setAsDefault => 'Définir par défaut';

  @override
  String get wallpaperChangedTitle => 'Votre fond d\'écran a changé';

  @override
  String get wallpaperChangedBody => 'Capturer le nouveau ?';

  @override
  String get dontAskAgain => 'Ne plus demander';

  @override
  String get noIconPacks =>
      'Aucun pack d\'icônes installé. Téléchargez-en un sur le Play Store.';

  @override
  String get iconPackStyles => 'Stylise chaque icône (Icon Pack Studio)';

  @override
  String get backupSaved => 'Sauvegarde enregistrée';

  @override
  String get backupSaveFailed => 'Impossible d\'enregistrer la sauvegarde.';

  @override
  String get importBackupQuestion => 'Importer une sauvegarde ?';

  @override
  String get importBackupBody =>
      'Elle remplace vos catégories, dossiers, applis masquées et paramètres.';

  @override
  String get pickBackup => 'Choisir la sauvegarde';

  @override
  String get backupImported => 'Sauvegarde importée';

  @override
  String get backupReadFailed => 'Impossible de lire la sauvegarde.';

  @override
  String get notADrawerBackup => 'Ce fichier n\'est pas une sauvegarde Drawer.';

  @override
  String get backupNewer =>
      'Cette sauvegarde vient d\'une version plus récente de Drawer. Mettez d\'abord Drawer à jour.';

  @override
  String get slImportQuestion => 'Importer depuis Smart Launcher ?';

  @override
  String get slImportBody =>
      'Choisissez une sauvegarde .slbk. Elle remplace vos catégories, dossiers, l\'ordre des icônes et les applis masquées.';

  @override
  String get slImportedTitle => 'Importé depuis Smart Launcher';

  @override
  String slSummary(int categories, int folders, int apps) {
    return '$categories catégories, $folders dossiers et $apps applis, dans l\'ordre de Smart Launcher. Le tri est maintenant « Personnalisé ».';
  }

  @override
  String slSummaryHidden(int categories, int folders, int apps, int hidden) {
    return '$categories catégories, $folders dossiers et $apps applis ($hidden masquées), dans l\'ordre de Smart Launcher. Le tri est maintenant « Personnalisé ».';
  }

  @override
  String slOtherProfile(String list) {
    return 'Dans un profil que Drawer ne voit pas : $list. Leur place est conservée.';
  }

  @override
  String slShortcuts(int count, String list) {
    return 'Les raccourcis ne sont pas pris en charge : $count ignorés ($list).';
  }

  @override
  String slNotInstalled(String list) {
    return 'Non installées : $list. Leur place est conservée.';
  }

  @override
  String get slNoCategories =>
      'La sauvegarde ne contient aucune catégorie de la page des applis.';

  @override
  String get crashTitle => 'Drawer s\'est arrêté la dernière fois';

  @override
  String get crashCopied => 'Rapport de plantage copié';

  @override
  String get categoryPhone => 'Communication';

  @override
  String get categorySocial => 'Réseaux sociaux';

  @override
  String get categoryInternet => 'Internet';

  @override
  String get categoryMedia => 'Multimédia';

  @override
  String get categoryCamera => 'Photographie';

  @override
  String get categoryMusic => 'Musique';

  @override
  String get categoryGames => 'Jeux';

  @override
  String get categoryEntertain => 'Divertissement';

  @override
  String get categoryReading => 'Infos et lecture';

  @override
  String get categoryProductivity => 'Productivité';

  @override
  String get categoryBusiness => 'Entreprise';

  @override
  String get categoryEducation => 'Éducation';

  @override
  String get categoryFinance => 'Finance';

  @override
  String get categoryShopping => 'Shopping';

  @override
  String get categoryLifestyle => 'Style de vie';

  @override
  String get categoryTravel => 'Voyages';

  @override
  String get categoryNavigation => 'Navigation';

  @override
  String get categoryFitness => 'Remise en forme';

  @override
  String get categoryMedical => 'Santé';

  @override
  String get categorySport => 'Sport';

  @override
  String get categoryWeather => 'Météo';

  @override
  String get categoryWearable => 'Objets connectés';

  @override
  String get categoryTheming => 'Personnalisation';

  @override
  String get categoryUtility => 'Outils';

  @override
  String get categorySettings => 'Paramètres';
}
