// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appName => 'Drawer';

  @override
  String get cancel => 'Cancelar';

  @override
  String get ok => 'Aceptar';

  @override
  String get yes => 'Sí';

  @override
  String get no => 'No';

  @override
  String get back => 'Atrás';

  @override
  String get search => 'Buscar';

  @override
  String get closeSearch => 'Cerrar búsqueda';

  @override
  String get menu => 'Menú';

  @override
  String get clear => 'Borrar';

  @override
  String get copy => 'Copiar';

  @override
  String get rename => 'Cambiar nombre';

  @override
  String get remove => 'Eliminar';

  @override
  String get capture => 'Capturar';

  @override
  String get notNow => 'Ahora no';

  @override
  String get settings => 'Ajustes';

  @override
  String get add => 'Añadir';

  @override
  String get searchApps => 'Buscar aplicaciones';

  @override
  String get noApps => 'No hay aplicaciones';

  @override
  String get noAppsFound => 'No se encontraron aplicaciones';

  @override
  String get emptyCategoryTitle => 'Esta categoría está vacía';

  @override
  String get emptyCategoryBody =>
      'Arrastra iconos al icono de esta categoría para llenarla, o elimínala.';

  @override
  String get quickMenu => 'Menú rápido';

  @override
  String get closeMenu => 'Cerrar menú';

  @override
  String get categoryBar => 'Barra de categorías';

  @override
  String get category => 'Categoría';

  @override
  String get folder => 'Carpeta';

  @override
  String get newCategoryName => 'Nueva';

  @override
  String get closeFolder => 'Cerrar carpeta';

  @override
  String get folderName => 'Nombre de la carpeta';

  @override
  String get addApps => 'Añadir aplicaciones';

  @override
  String get emptyFolderTitle => 'Esta carpeta está vacía';

  @override
  String get emptyFolderBody => 'Toca + para añadir aplicaciones';

  @override
  String addToFolderNamed(String name) {
    return 'Añadir a «$name»';
  }

  @override
  String get newFolder => 'Nueva carpeta';

  @override
  String get addToFolder => 'Añadir a carpeta';

  @override
  String get removeFromFolder => 'Quitar de la carpeta';

  @override
  String get removeFolder => 'Eliminar carpeta';

  @override
  String appCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aplicaciones',
      one: '1 aplicación',
    );
    return '$_temp0';
  }

  @override
  String get appInfo => 'Información de la aplicación';

  @override
  String get moveToCategory => 'Mover a categoría';

  @override
  String get hide => 'Ocultar';

  @override
  String get uninstall => 'Desinstalar';

  @override
  String appHidden(String name) {
    return '$name está oculta. La encontrarás en Menú › Aplicaciones ocultas.';
  }

  @override
  String versionLabel(String version) {
    return 'Versión $version';
  }

  @override
  String get categoryName => 'Nombre de la categoría';

  @override
  String get changeIcon => 'Cambiar icono';

  @override
  String get icon => 'Icono';

  @override
  String get moveTo => 'Mover a';

  @override
  String removeCategory(String name) {
    return 'Eliminar la categoría «$name»';
  }

  @override
  String removeCategoryQuestion(String name) {
    return '¿Eliminar la categoría «$name»?';
  }

  @override
  String get cannotRemoveLastCategory =>
      'No se puede eliminar la última categoría.';

  @override
  String moveItemsTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mover sus $count elementos a',
      one: 'Mover su elemento a',
    );
    return '$_temp0';
  }

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      one: '1 elemento',
    );
    return '$_temp0';
  }

  @override
  String get addCategory => 'Añadir categoría';

  @override
  String get customCategory => 'Categoría personalizada';

  @override
  String get suggested => 'Sugerencias';

  @override
  String get newCategory => 'Nueva categoría';

  @override
  String get editCategories => 'Editar categorías';

  @override
  String get organizeTitle => '¿Mover aquí las aplicaciones correspondientes?';

  @override
  String organizeBody(String apps, String category) {
    return 'Estas aplicaciones irían a «$category»: $apps.';
  }

  @override
  String listAndMore(String shown, int count) {
    return '$shown y $count más';
  }

  @override
  String get addFolder => 'Añadir carpeta';

  @override
  String get sorting => 'Orden';

  @override
  String get reorderApps => 'Reclasificar aplicaciones';

  @override
  String get reorderQuestion => '¿Reclasificar las aplicaciones?';

  @override
  String get reorderBody =>
      'Vuelve a clasificar en categorías todas las aplicaciones que no están en carpetas. Las que moviste vuelven a su categoría.';

  @override
  String get reorder => 'Reclasificar';

  @override
  String get reorderDone => 'Aplicaciones clasificadas en categorías';

  @override
  String get hiddenApps => 'Aplicaciones ocultas';

  @override
  String get noHiddenTitle => 'No hay aplicaciones ocultas';

  @override
  String get noHiddenBody => 'Mantén pulsada una aplicación y elige Ocultar.';

  @override
  String get makeVisible => 'Mostrar';

  @override
  String addCount(int count) {
    return 'Añadir $count';
  }

  @override
  String get customOrderTitle => '¿Cambiar al orden personalizado?';

  @override
  String customOrderBody(String from, String to) {
    return 'El orden pasa de «$from» a «$to». Los iconos se quedan donde los arrastres.';
  }

  @override
  String get sortByName => 'Por nombre';

  @override
  String get sortByInstallTime => 'Por fecha de instalación';

  @override
  String get sortByUsage => 'Por uso';

  @override
  String get sortByIconColor => 'Por color del icono';

  @override
  String get sortCustom => 'Personalizado';

  @override
  String get sortName => 'Nombre';

  @override
  String get sortInstallTime => 'Fecha de instalación';

  @override
  String get sortUsage => 'Uso';

  @override
  String get sortIconColor => 'Color del icono';

  @override
  String get left => 'Izquierda';

  @override
  String get bottom => 'Abajo';

  @override
  String get right => 'Derecha';

  @override
  String get appearance => 'Apariencia';

  @override
  String get iconPack => 'Paquete de iconos';

  @override
  String get iconPackPreview => 'Vista previa';

  @override
  String get systemIcons => 'Iconos del sistema';

  @override
  String get layout => 'Diseño';

  @override
  String get columns => 'Columnas';

  @override
  String get categoryBarPosition => 'Posición de la barra de categorías';

  @override
  String get stackFromBottom => 'Apilar aplicaciones desde abajo';

  @override
  String get stackFromBottomDescription => 'Primera fila abajo';

  @override
  String get moveIconsDown => 'Bajar los iconos';

  @override
  String get moveIconsDownDescription => 'Mantener los iconos cerca del pulgar';

  @override
  String get iconLabels => 'Nombres de los iconos';

  @override
  String get iconLabelsDescription => 'Mostrar los nombres de las aplicaciones';

  @override
  String get categoriesLabel => 'Nombres de las categorías';

  @override
  String get categoriesLabelDescription =>
      'Mostrar los nombres de las categorías';

  @override
  String get gestures => 'Gestos';

  @override
  String get searchByIndex => 'Buscar aplicaciones por índice';

  @override
  String get searchByIndexDescription =>
      'Busca aplicaciones por su primera letra. Con la barra a un lado, tira de ella hacia los iconos.';

  @override
  String get gestureSupport => 'Compatibilidad con gestos';

  @override
  String get gestureSupportDescription => 'Desliza hacia abajo para cerrar';

  @override
  String get system => 'Sistema';

  @override
  String get homeApp => 'App de inicio';

  @override
  String get homeAppOn => 'Drawer es tu app de inicio';

  @override
  String get homeAppOff => 'Hacer que Drawer sea tu app de inicio';

  @override
  String get homeAppFailed =>
      'No se pudieron abrir los ajustes de la app de inicio.';

  @override
  String get hideFromRecents => 'Ocultar de Recientes';

  @override
  String get hideFromRecentsDescription => 'No mostrar Drawer en Recientes';

  @override
  String get backup => 'Copia de seguridad';

  @override
  String get exportBackup => 'Exportar copia de seguridad';

  @override
  String get importBackup => 'Importar copia de seguridad';

  @override
  String get importFromSmartLauncher => 'Importar desde Smart Launcher';

  @override
  String get about => 'Acerca de';

  @override
  String get githubRepository => 'Repositorio de GitHub';

  @override
  String get thirdPartyNotices => 'Avisos de terceros';

  @override
  String aboutVersion(String version) {
    return 'Drawer $version';
  }

  @override
  String get noAppOpensLink => 'Ninguna aplicación puede abrir este enlace.';

  @override
  String get light => 'Claro';

  @override
  String get dark => 'Oscuro';

  @override
  String get automatic => 'Automático';

  @override
  String get automaticDescription => 'Como en tu teléfono';

  @override
  String get materialYou => 'Material You';

  @override
  String get materialYouDescription => 'Usar los colores de tu teléfono';

  @override
  String get liquidGlass => 'Liquid Glass';

  @override
  String get liquidGlassFooter =>
      'Transparente deja ver más. Tintado añade contraste.';

  @override
  String get glassOpacity => 'Opacidad del cristal, de transparente a tintado';

  @override
  String get glassFolders => 'Carpetas de cristal';

  @override
  String get glassFoldersDescription =>
      'Liquid Glass detrás de los iconos de carpeta';

  @override
  String get wallpaper => 'Fondo de pantalla';

  @override
  String get wallpaperFooter =>
      'El cristal necesita una imagen de tu fondo de pantalla. Capturar toma una del fondo solo.';

  @override
  String get wallpaperPicture => 'Imagen del fondo';

  @override
  String get wallpaperPictureNone => 'Captúrala para el cristal';

  @override
  String get wallpaperPictureAgain =>
      'Vuelve a capturarla tras cambiar el fondo';

  @override
  String get removePicture => 'Quitar imagen';

  @override
  String get chooseAPictureInstead => 'Elegir una imagen en su lugar';

  @override
  String get chooseAPictureDescription =>
      'Una captura de pantalla o la imagen de tu fondo';

  @override
  String get chooseAPicture => 'Elegir imagen';

  @override
  String get blur => 'Desenfoque';

  @override
  String get blurDescription => 'Desenfocar el fondo detrás de Drawer';

  @override
  String get darkDimsWallpaper => 'El aspecto oscuro atenúa el fondo';

  @override
  String get askWhenWallpaperChanges => 'Preguntar cuando cambie el fondo';

  @override
  String get askWhenWallpaperChangesDescription => 'Ofrecer capturar el nuevo';

  @override
  String get glassQuality => 'Calidad del cristal';

  @override
  String get glassQualityFooter =>
      '«Máxima» curva el fondo como una lente. «Equilibrada» y «Rápida» dibujan un cristal más simple.';

  @override
  String get best => 'Máxima';

  @override
  String get balanced => 'Equilibrada';

  @override
  String get fast => 'Rápida';

  @override
  String get wallpaperCaptured => 'Fondo capturado';

  @override
  String get wallpaperCaptureFailed =>
      'No se pudo capturar el fondo. Inténtalo de nuevo.';

  @override
  String get pictureFailed => 'No se pudo usar esa imagen.';

  @override
  String get setUpWallpaperTitle => 'Configura tu fondo de pantalla';

  @override
  String get setUpWallpaperBody =>
      'El cristal necesita una imagen de tu fondo de pantalla. También puedes añadirla más tarde en Ajustes › Apariencia.';

  @override
  String get setUpHomeTitle => '¿Hacer que Drawer sea tu app de inicio?';

  @override
  String get setUpHomeBody =>
      'Android te pedirá que lo confirmes. Drawer se abrirá al pulsar Inicio, en lugar de tu launcher.';

  @override
  String get setAsDefault => 'Establecer como predeterminada';

  @override
  String get wallpaperChangedTitle => 'Tu fondo de pantalla ha cambiado';

  @override
  String get wallpaperChangedBody => '¿Capturar el nuevo?';

  @override
  String get dontAskAgain => 'No volver a preguntar';

  @override
  String get noIconPacks =>
      'No hay paquetes de iconos instalados. Consigue uno en Play Store.';

  @override
  String get iconPackStyles =>
      'Aplica un estilo a cada icono (Icon Pack Studio)';

  @override
  String get backupSaved => 'Copia de seguridad guardada';

  @override
  String get backupSaveFailed => 'No se pudo guardar la copia de seguridad.';

  @override
  String get importBackupQuestion => '¿Importar una copia de seguridad?';

  @override
  String get importBackupBody =>
      'Sustituye tus categorías, carpetas, aplicaciones ocultas y ajustes.';

  @override
  String get pickBackup => 'Elegir copia';

  @override
  String get backupImported => 'Copia de seguridad importada';

  @override
  String get backupReadFailed => 'No se pudo leer la copia de seguridad.';

  @override
  String get notADrawerBackup =>
      'Ese archivo no es una copia de seguridad de Drawer.';

  @override
  String get backupNewer =>
      'Esa copia es de una versión más reciente de Drawer. Actualiza Drawer primero.';

  @override
  String get slImportQuestion => '¿Importar desde Smart Launcher?';

  @override
  String get slImportBody =>
      'Elige una copia .slbk. Sustituye tus categorías, carpetas, el orden de los iconos y las aplicaciones ocultas.';

  @override
  String get slImportedTitle => 'Importado desde Smart Launcher';

  @override
  String slSummary(int categories, int folders, int apps) {
    return '$categories categorías, $folders carpetas y $apps aplicaciones, en el orden de Smart Launcher. El orden es ahora «Personalizado».';
  }

  @override
  String slSummaryHidden(int categories, int folders, int apps, int hidden) {
    return '$categories categorías, $folders carpetas y $apps aplicaciones ($hidden ocultas), en el orden de Smart Launcher. El orden es ahora «Personalizado».';
  }

  @override
  String slOtherProfile(String list) {
    return 'En un perfil que Drawer no ve: $list. Se conserva su lugar.';
  }

  @override
  String slShortcuts(int count, String list) {
    return 'Los accesos directos no son compatibles: se omitieron $count ($list).';
  }

  @override
  String slNotInstalled(String list) {
    return 'No instaladas: $list. Se conserva su lugar.';
  }

  @override
  String get slNoCategories =>
      'La copia no tiene categorías de la página de aplicaciones.';

  @override
  String get crashTitle => 'Drawer se detuvo la última vez';

  @override
  String get crashCopied => 'Informe de fallo copiado';

  @override
  String get categoryPhone => 'Comunicación';

  @override
  String get categorySocial => 'Redes sociales';

  @override
  String get categoryInternet => 'Internet';

  @override
  String get categoryMedia => 'Multimedia';

  @override
  String get categoryCamera => 'Fotografía';

  @override
  String get categoryMusic => 'Música';

  @override
  String get categoryGames => 'Juegos';

  @override
  String get categoryEntertain => 'Entretenimiento';

  @override
  String get categoryReading => 'Noticias y lectura';

  @override
  String get categoryProductivity => 'Productividad';

  @override
  String get categoryBusiness => 'Empresa';

  @override
  String get categoryEducation => 'Educación';

  @override
  String get categoryFinance => 'Finanzas';

  @override
  String get categoryShopping => 'Compras';

  @override
  String get categoryLifestyle => 'Estilo de vida';

  @override
  String get categoryTravel => 'Viajes';

  @override
  String get categoryNavigation => 'Navegación';

  @override
  String get categoryFitness => 'Fitness';

  @override
  String get categoryMedical => 'Salud';

  @override
  String get categorySport => 'Deportes';

  @override
  String get categoryWeather => 'Tiempo';

  @override
  String get categoryWearable => 'Wearables';

  @override
  String get categoryTheming => 'Personalización';

  @override
  String get categoryUtility => 'Utilidades';

  @override
  String get categorySettings => 'Ajustes';
}
