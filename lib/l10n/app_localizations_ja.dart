// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appName => 'Drawer';

  @override
  String get cancel => 'キャンセル';

  @override
  String get ok => 'OK';

  @override
  String get yes => 'はい';

  @override
  String get no => 'いいえ';

  @override
  String get back => '戻る';

  @override
  String get search => '検索';

  @override
  String get closeSearch => '検索を閉じる';

  @override
  String get menu => 'メニュー';

  @override
  String get clear => '消去';

  @override
  String get copy => 'コピー';

  @override
  String get rename => '名前を変更';

  @override
  String get remove => '削除';

  @override
  String get capture => 'キャプチャ';

  @override
  String get notNow => '後で';

  @override
  String get settings => '設定';

  @override
  String get add => '追加';

  @override
  String get searchApps => 'アプリを検索';

  @override
  String get noApps => 'アプリはありません';

  @override
  String get noAppsFound => 'アプリが見つかりません';

  @override
  String get emptyCategoryTitle => 'このカテゴリは空です';

  @override
  String get emptyCategoryBody => 'アイコンをこのカテゴリのアイコンにドラッグして追加するか、このカテゴリを削除します。';

  @override
  String get quickMenu => 'クイックメニュー';

  @override
  String get closeMenu => 'メニューを閉じる';

  @override
  String get categoryBar => 'カテゴリバー';

  @override
  String get category => 'カテゴリ';

  @override
  String get folder => 'フォルダ';

  @override
  String get newCategoryName => '新規';

  @override
  String get closeFolder => 'フォルダを閉じる';

  @override
  String get folderName => 'フォルダ名';

  @override
  String get addApps => 'アプリを追加';

  @override
  String get emptyFolderTitle => 'このフォルダは空です';

  @override
  String get emptyFolderBody => '+ をタップしてアプリを追加';

  @override
  String addToFolderNamed(String name) {
    return '「$name」に追加';
  }

  @override
  String get newFolder => '新規フォルダ';

  @override
  String get addToFolder => 'フォルダに追加';

  @override
  String get removeFromFolder => 'フォルダから取り出す';

  @override
  String get removeFolder => 'フォルダを削除';

  @override
  String appCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のアプリ',
    );
    return '$_temp0';
  }

  @override
  String get appInfo => 'アプリ情報';

  @override
  String get moveToCategory => 'カテゴリに移動';

  @override
  String get hide => '非表示';

  @override
  String get uninstall => 'アンインストール';

  @override
  String appHidden(String name) {
    return '「$name」を非表示にしました。「メニュー › 非表示のアプリ」にあります。';
  }

  @override
  String versionLabel(String version) {
    return 'バージョン $version';
  }

  @override
  String get categoryName => 'カテゴリ名';

  @override
  String get changeIcon => 'アイコンを変更';

  @override
  String get icon => 'アイコン';

  @override
  String get moveTo => '移動先';

  @override
  String removeCategory(String name) {
    return 'カテゴリ「$name」を削除';
  }

  @override
  String removeCategoryQuestion(String name) {
    return 'カテゴリ「$name」を削除しますか？';
  }

  @override
  String get cannotRemoveLastCategory => '最後のカテゴリは削除できません。';

  @override
  String moveItemsTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '中の $count 個の項目の移動先',
    );
    return '$_temp0';
  }

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個の項目',
    );
    return '$_temp0';
  }

  @override
  String get addCategory => 'カテゴリを追加';

  @override
  String get customCategory => 'カスタムカテゴリ';

  @override
  String get suggested => 'おすすめ';

  @override
  String get newCategory => '新規カテゴリ';

  @override
  String get editCategories => 'カテゴリを編集';

  @override
  String get organizeTitle => '該当するアプリを移動しますか？';

  @override
  String organizeBody(String apps, String category) {
    return '$apps が「$category」に移動します。';
  }

  @override
  String listAndMore(String shown, int count) {
    return '$shown、ほか $count 個';
  }

  @override
  String get addFolder => 'フォルダを追加';

  @override
  String get sorting => '並べ替え';

  @override
  String get reorderApps => 'アプリを再分類';

  @override
  String get reorderQuestion => 'アプリを再分類しますか？';

  @override
  String get reorderBody => 'フォルダ外のすべてのアプリをカテゴリに分類し直します。移動したアプリは元のカテゴリに戻ります。';

  @override
  String get reorder => '再分類';

  @override
  String get reorderDone => 'アプリをカテゴリに分類しました';

  @override
  String get hiddenApps => '非表示のアプリ';

  @override
  String get noHiddenTitle => '非表示のアプリはありません';

  @override
  String get noHiddenBody => 'アプリを長押しして「非表示」を選びます。';

  @override
  String get makeVisible => '表示する';

  @override
  String addCount(int count) {
    return '$count 個を追加';
  }

  @override
  String get customOrderTitle => 'カスタム順に切り替えますか？';

  @override
  String customOrderBody(String from, String to) {
    return '並べ替えが「$from」から「$to」に変わります。アイコンはドラッグした場所にとどまります。';
  }

  @override
  String get sortByName => '名前順';

  @override
  String get sortByInstallTime => 'インストール日順';

  @override
  String get sortByUsage => '使用頻度順';

  @override
  String get sortByIconColor => 'アイコンの色順';

  @override
  String get sortCustom => 'カスタム';

  @override
  String get sortName => '名前';

  @override
  String get sortInstallTime => 'インストール日';

  @override
  String get sortUsage => '使用頻度';

  @override
  String get sortIconColor => 'アイコンの色';

  @override
  String get left => '左';

  @override
  String get bottom => '下';

  @override
  String get right => '右';

  @override
  String get appearance => '外観';

  @override
  String get iconPack => 'アイコンパック';

  @override
  String get iconPackPreview => 'プレビュー';

  @override
  String get systemIcons => 'システムのアイコン';

  @override
  String get layout => 'レイアウト';

  @override
  String get columns => '列数';

  @override
  String get categoryBarPosition => 'カテゴリバーの位置';

  @override
  String get stackFromBottom => 'アプリを下から並べる';

  @override
  String get stackFromBottomDescription => '1 行目を一番下に';

  @override
  String get moveIconsDown => 'アイコンを下に寄せる';

  @override
  String get moveIconsDownDescription => 'アイコンを親指の近くに';

  @override
  String get iconLabels => 'アイコンのラベル';

  @override
  String get iconLabelsDescription => 'アプリ名を表示';

  @override
  String get categoriesLabel => 'カテゴリのラベル';

  @override
  String get categoriesLabelDescription => 'カテゴリ名を表示';

  @override
  String get gestures => 'ジェスチャー';

  @override
  String get searchByIndex => 'インデックスでアプリを検索';

  @override
  String get searchByIndexDescription =>
      '頭文字でアプリを探します。バーが横にあるときは、アイコンの方へ引き出します。';

  @override
  String get gestureSupport => 'ジェスチャーに対応';

  @override
  String get gestureSupportDescription => '下に引いて閉じる';

  @override
  String get system => 'システム';

  @override
  String get homeApp => 'ホームアプリ';

  @override
  String get homeAppOn => 'Drawer がホームアプリです';

  @override
  String get homeAppOff => 'Drawer をホームアプリにする';

  @override
  String get homeAppFailed => 'ホームアプリの設定を開けませんでした。';

  @override
  String get hideFromRecents => '最近のアプリに表示しない';

  @override
  String get hideFromRecentsDescription => 'Drawer を最近のアプリ画面に出さない';

  @override
  String get backup => 'バックアップ';

  @override
  String get exportBackup => 'バックアップをエクスポート';

  @override
  String get importBackup => 'バックアップをインポート';

  @override
  String get importFromSmartLauncher => 'Smart Launcher からインポート';

  @override
  String get about => '情報';

  @override
  String get githubRepository => 'GitHub リポジトリ';

  @override
  String get thirdPartyNotices => 'サードパーティのライセンス';

  @override
  String aboutVersion(String version) {
    return 'Drawer $version';
  }

  @override
  String get noAppOpensLink => 'このリンクを開けるアプリがありません。';

  @override
  String get light => 'ライト';

  @override
  String get dark => 'ダーク';

  @override
  String get automatic => '自動';

  @override
  String get automaticDescription => 'スマートフォンに合わせる';

  @override
  String get materialYou => 'Material You';

  @override
  String get materialYouDescription => 'スマートフォンの色を使う';

  @override
  String get liquidGlass => 'Liquid Glass';

  @override
  String get liquidGlassFooter => 'クリアは透明度が高く、ティントはコントラストが上がります。';

  @override
  String get glassOpacity => 'ガラスの不透明度（クリアからティントまで）';

  @override
  String get glassFolders => 'ガラスのフォルダ';

  @override
  String get glassFoldersDescription => 'フォルダのアイコンの背後に Liquid Glass';

  @override
  String get wallpaper => '壁紙';

  @override
  String get wallpaperFooter => 'ガラスには壁紙の画像が必要です。「キャプチャ」で壁紙だけを撮影します。';

  @override
  String get wallpaperPicture => '壁紙の画像';

  @override
  String get wallpaperPictureNone => 'ガラス用にキャプチャ';

  @override
  String get wallpaperPictureAgain => '壁紙を変えたら再度キャプチャ';

  @override
  String get removePicture => '画像を削除';

  @override
  String get chooseAPictureInstead => '代わりに画像を選ぶ';

  @override
  String get chooseAPictureDescription => 'スクリーンショットまたは壁紙の画像';

  @override
  String get chooseAPicture => '画像を選ぶ';

  @override
  String get blur => 'ぼかし';

  @override
  String get blurDescription => 'Drawer の背後の壁紙をぼかす';

  @override
  String get darkDimsWallpaper => 'ダークモードで壁紙を暗くする';

  @override
  String get askWhenWallpaperChanges => '壁紙が変わったら確認';

  @override
  String get askWhenWallpaperChangesDescription => '新しい壁紙のキャプチャを提案';

  @override
  String get glassQuality => 'ガラスの品質';

  @override
  String get glassQualityFooter =>
      '「最高」は壁紙をレンズのように曲げます。「バランス」と「高速」はよりシンプルなガラスを描きます。';

  @override
  String get best => '最高';

  @override
  String get balanced => 'バランス';

  @override
  String get fast => '高速';

  @override
  String get wallpaperCaptured => '壁紙をキャプチャしました';

  @override
  String get wallpaperCaptureFailed => '壁紙をキャプチャできませんでした。もう一度お試しください。';

  @override
  String get pictureFailed => 'その画像は使用できません。';

  @override
  String get setUpWallpaperTitle => '壁紙を設定';

  @override
  String get setUpWallpaperBody => 'ガラスには壁紙の画像が必要です。あとで「設定 › 外観」から追加することもできます。';

  @override
  String get setUpHomeTitle => 'Drawer をホームアプリにしますか？';

  @override
  String get setUpHomeBody => 'Android が確認します。ホームを押すと、ランチャーの代わりに Drawer が開きます。';

  @override
  String get setAsDefault => '既定に設定';

  @override
  String get wallpaperChangedTitle => '壁紙が変わりました';

  @override
  String get wallpaperChangedBody => '新しい壁紙をキャプチャしますか？';

  @override
  String get dontAskAgain => '今後は確認しない';

  @override
  String get noIconPacks => 'アイコンパックがインストールされていません。Play ストアから入手できます。';

  @override
  String get iconPackStyles => '各アイコンにスタイルを適用（Icon Pack Studio）';

  @override
  String get backupSaved => 'バックアップを保存しました';

  @override
  String get backupSaveFailed => 'バックアップを保存できませんでした。';

  @override
  String get importBackupQuestion => 'バックアップをインポートしますか？';

  @override
  String get importBackupBody => 'カテゴリ、フォルダ、非表示のアプリ、設定が置き換えられます。';

  @override
  String get pickBackup => 'バックアップを選ぶ';

  @override
  String get backupImported => 'バックアップをインポートしました';

  @override
  String get backupReadFailed => 'バックアップを読み込めませんでした。';

  @override
  String get notADrawerBackup => 'そのファイルは Drawer のバックアップではありません。';

  @override
  String get backupNewer => 'そのバックアップは新しいバージョンの Drawer のものです。先にアップデートしてください。';

  @override
  String get slImportQuestion => 'Smart Launcher からインポートしますか？';

  @override
  String get slImportBody =>
      '.slbk バックアップを選んでください。カテゴリ、フォルダ、アイコンの順序、非表示のアプリが置き換えられます。';

  @override
  String get slImportedTitle => 'Smart Launcher からインポートしました';

  @override
  String slSummary(int categories, int folders, int apps) {
    return '$categories 個のカテゴリ、$folders 個のフォルダ、$apps 個のアプリを Smart Launcher の順序で読み込みました。並べ替えは「カスタム」になりました。';
  }

  @override
  String slSummaryHidden(int categories, int folders, int apps, int hidden) {
    return '$categories 個のカテゴリ、$folders 個のフォルダ、$apps 個のアプリ（うち $hidden 個は非表示）を Smart Launcher の順序で読み込みました。並べ替えは「カスタム」になりました。';
  }

  @override
  String slOtherProfile(String list) {
    return 'Drawer から見えないプロファイルにあります：$list。位置はそのまま保たれます。';
  }

  @override
  String slShortcuts(int count, String list) {
    return 'ショートカットには対応していません：$count 個を除外しました（$list）。';
  }

  @override
  String slNotInstalled(String list) {
    return '未インストール：$list。位置はそのまま保たれます。';
  }

  @override
  String get slNoCategories => 'このバックアップにはアプリページのカテゴリがありません。';

  @override
  String get crashTitle => '前回 Drawer が停止しました';

  @override
  String get crashCopied => 'クラッシュレポートをコピーしました';

  @override
  String get categoryPhone => '連絡';

  @override
  String get categorySocial => 'ソーシャル';

  @override
  String get categoryInternet => 'インターネット';

  @override
  String get categoryMedia => 'メディア';

  @override
  String get categoryCamera => '写真';

  @override
  String get categoryMusic => '音楽';

  @override
  String get categoryGames => 'ゲーム';

  @override
  String get categoryEntertain => 'エンタメ';

  @override
  String get categoryReading => 'ニュースと読書';

  @override
  String get categoryProductivity => '仕事効率化';

  @override
  String get categoryBusiness => 'ビジネス';

  @override
  String get categoryEducation => '教育';

  @override
  String get categoryFinance => 'ファイナンス';

  @override
  String get categoryShopping => 'ショッピング';

  @override
  String get categoryLifestyle => 'ライフスタイル';

  @override
  String get categoryTravel => '旅行';

  @override
  String get categoryNavigation => 'ナビ';

  @override
  String get categoryFitness => 'フィットネス';

  @override
  String get categoryMedical => '健康';

  @override
  String get categorySport => 'スポーツ';

  @override
  String get categoryWeather => '天気';

  @override
  String get categoryWearable => 'ウェアラブル';

  @override
  String get categoryTheming => 'カスタマイズ';

  @override
  String get categoryUtility => 'ツール';

  @override
  String get categorySettings => '設定';
}
