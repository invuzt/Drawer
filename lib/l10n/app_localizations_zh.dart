// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => 'Drawer';

  @override
  String get cancel => '取消';

  @override
  String get ok => '确定';

  @override
  String get yes => '是';

  @override
  String get no => '否';

  @override
  String get back => '返回';

  @override
  String get search => '搜索';

  @override
  String get closeSearch => '关闭搜索';

  @override
  String get menu => '菜单';

  @override
  String get clear => '清除';

  @override
  String get copy => '复制';

  @override
  String get rename => '重命名';

  @override
  String get remove => '移除';

  @override
  String get capture => '截取';

  @override
  String get notNow => '以后再说';

  @override
  String get settings => '设置';

  @override
  String get add => '添加';

  @override
  String get searchApps => '搜索应用';

  @override
  String get noApps => '没有应用';

  @override
  String get noAppsFound => '未找到应用';

  @override
  String get emptyCategoryTitle => '此类别为空';

  @override
  String get emptyCategoryBody => '将图标拖到此类别的图标上来添加，或移除此类别。';

  @override
  String get quickMenu => '快捷菜单';

  @override
  String get closeMenu => '关闭菜单';

  @override
  String get categoryBar => '类别栏';

  @override
  String get category => '类别';

  @override
  String get folder => '文件夹';

  @override
  String get newCategoryName => '新类别';

  @override
  String get closeFolder => '关闭文件夹';

  @override
  String get folderName => '文件夹名称';

  @override
  String get addApps => '添加应用';

  @override
  String get emptyFolderTitle => '此文件夹为空';

  @override
  String get emptyFolderBody => '点按 + 添加应用';

  @override
  String addToFolderNamed(String name) {
    return '添加到“$name”';
  }

  @override
  String get newFolder => '新建文件夹';

  @override
  String get addToFolder => '添加到文件夹';

  @override
  String get removeFromFolder => '从文件夹中移除';

  @override
  String get removeFolder => '移除文件夹';

  @override
  String appCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个应用',
    );
    return '$_temp0';
  }

  @override
  String get appInfo => '应用信息';

  @override
  String get moveToCategory => '移至类别';

  @override
  String get hide => '隐藏';

  @override
  String get uninstall => '卸载';

  @override
  String appHidden(String name) {
    return '已隐藏“$name”。可在“菜单 › 隐藏的应用”中找到。';
  }

  @override
  String versionLabel(String version) {
    return '版本 $version';
  }

  @override
  String get categoryName => '类别名称';

  @override
  String get changeIcon => '更换图标';

  @override
  String get icon => '图标';

  @override
  String get moveTo => '移至';

  @override
  String removeCategory(String name) {
    return '移除“$name”类别';
  }

  @override
  String removeCategoryQuestion(String name) {
    return '要移除“$name”类别吗？';
  }

  @override
  String get cannotRemoveLastCategory => '无法移除最后一个类别。';

  @override
  String moveItemsTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '将其中的 $count 个项目移至',
    );
    return '$_temp0';
  }

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个项目',
    );
    return '$_temp0';
  }

  @override
  String get addCategory => '添加类别';

  @override
  String get customCategory => '自定义类别';

  @override
  String get suggested => '推荐';

  @override
  String get newCategory => '新建类别';

  @override
  String get editCategories => '编辑类别';

  @override
  String get organizeTitle => '要移入匹配的应用吗？';

  @override
  String organizeBody(String apps, String category) {
    return '$apps 将移至“$category”。';
  }

  @override
  String listAndMore(String shown, int count) {
    return '$shown，以及另外 $count 个';
  }

  @override
  String get addFolder => '添加文件夹';

  @override
  String get sorting => '排序';

  @override
  String get reorderApps => '重新分类应用';

  @override
  String get reorderQuestion => '要重新分类应用吗？';

  @override
  String get reorderBody => '将文件夹外的所有应用重新分类。你移动过的应用会回到原来的类别。';

  @override
  String get reorder => '重新分类';

  @override
  String get reorderDone => '已将应用分类';

  @override
  String get hiddenApps => '隐藏的应用';

  @override
  String get noHiddenTitle => '没有隐藏的应用';

  @override
  String get noHiddenBody => '长按应用并选择“隐藏”。';

  @override
  String get makeVisible => '取消隐藏';

  @override
  String addCount(int count) {
    return '添加 $count 个';
  }

  @override
  String get customOrderTitle => '要切换为自定义顺序吗？';

  @override
  String customOrderBody(String from, String to) {
    return '排序方式将从“$from”改为“$to”。图标会停留在你拖动到的位置。';
  }

  @override
  String get sortByName => '按名称';

  @override
  String get sortByInstallTime => '按安装时间';

  @override
  String get sortByUsage => '按使用次数';

  @override
  String get sortByIconColor => '按图标颜色';

  @override
  String get sortCustom => '自定义';

  @override
  String get sortName => '名称';

  @override
  String get sortInstallTime => '安装时间';

  @override
  String get sortUsage => '使用次数';

  @override
  String get sortIconColor => '图标颜色';

  @override
  String get left => '左侧';

  @override
  String get bottom => '底部';

  @override
  String get right => '右侧';

  @override
  String get appearance => '外观';

  @override
  String get iconPack => '图标包';

  @override
  String get iconPackPreview => '预览';

  @override
  String get systemIcons => '系统图标';

  @override
  String get layout => '布局';

  @override
  String get columns => '列数';

  @override
  String get categoryBarPosition => '类别栏位置';

  @override
  String get stackFromBottom => '从底部排列应用';

  @override
  String get stackFromBottomDescription => '第一行在最下方';

  @override
  String get moveIconsDown => '将图标下移';

  @override
  String get moveIconsDownDescription => '让图标靠近你的拇指';

  @override
  String get iconLabels => '图标标签';

  @override
  String get iconLabelsDescription => '显示应用名称';

  @override
  String get categoriesLabel => '类别标签';

  @override
  String get categoriesLabelDescription => '显示类别名称';

  @override
  String get gestures => '手势';

  @override
  String get searchByIndex => '按索引搜索应用';

  @override
  String get searchByIndexDescription => '按首字母查找应用。类别栏在侧边时，将它朝图标方向拉出。';

  @override
  String get gestureSupport => '手势支持';

  @override
  String get gestureSupportDescription => '下拉即可关闭';

  @override
  String get system => '系统';

  @override
  String get homeApp => '主屏幕应用';

  @override
  String get homeAppOn => 'Drawer 是主屏幕应用';

  @override
  String get homeAppOff => '将 Drawer 设为主屏幕应用';

  @override
  String get homeAppFailed => '无法打开主屏幕应用设置。';

  @override
  String get hideFromRecents => '在最近任务中隐藏';

  @override
  String get hideFromRecentsDescription => '不让 Drawer 出现在最近任务中';

  @override
  String get backup => '备份';

  @override
  String get exportBackup => '导出备份';

  @override
  String get importBackup => '导入备份';

  @override
  String get importFromSmartLauncher => '从 Smart Launcher 导入';

  @override
  String get about => '关于';

  @override
  String get githubRepository => 'GitHub 仓库';

  @override
  String get thirdPartyNotices => '第三方声明';

  @override
  String aboutVersion(String version) {
    return 'Drawer $version';
  }

  @override
  String get noAppOpensLink => '没有可以打开此链接的应用。';

  @override
  String get light => '浅色';

  @override
  String get dark => '深色';

  @override
  String get automatic => '自动';

  @override
  String get automaticDescription => '跟随手机设置';

  @override
  String get materialYou => 'Material You';

  @override
  String get materialYouDescription => '使用手机的颜色';

  @override
  String get liquidGlass => 'Liquid Glass';

  @override
  String get liquidGlassFooter => '“透明”更通透，“着色”能增加对比度。';

  @override
  String get glassOpacity => '玻璃不透明度，从透明到着色';

  @override
  String get glassFolders => '玻璃文件夹';

  @override
  String get glassFoldersDescription => '在文件夹图标后显示 Liquid Glass';

  @override
  String get wallpaper => '壁纸';

  @override
  String get wallpaperFooter => '玻璃效果需要一张壁纸图片。“截取”会截下不含其他内容的壁纸。';

  @override
  String get wallpaperPicture => '壁纸图片';

  @override
  String get wallpaperPictureNone => '截取以用于玻璃效果';

  @override
  String get wallpaperPictureAgain => '更换壁纸后请再截取一次';

  @override
  String get removePicture => '移除图片';

  @override
  String get chooseAPictureInstead => '改为选择图片';

  @override
  String get chooseAPictureDescription => '屏幕截图或你的壁纸图片';

  @override
  String get chooseAPicture => '选择图片';

  @override
  String get blur => '模糊';

  @override
  String get blurDescription => '模糊 Drawer 后方的壁纸';

  @override
  String get darkDimsWallpaper => '深色外观时调暗壁纸';

  @override
  String get askWhenWallpaperChanges => '壁纸更改时询问';

  @override
  String get askWhenWallpaperChangesDescription => '提议截取新的壁纸';

  @override
  String get glassQuality => '玻璃质量';

  @override
  String get glassQualityFooter => '“最佳”会像透镜一样折射壁纸。“平衡”和“快速”绘制更简单的玻璃。';

  @override
  String get best => '最佳';

  @override
  String get balanced => '平衡';

  @override
  String get fast => '快速';

  @override
  String get wallpaperCaptured => '已截取壁纸';

  @override
  String get wallpaperCaptureFailed => '无法截取壁纸，请重试。';

  @override
  String get pictureFailed => '无法使用该图片。';

  @override
  String get setUpWallpaperTitle => '设置你的壁纸';

  @override
  String get setUpWallpaperBody => '玻璃效果需要一张壁纸图片。你也可以稍后在“设置 › 外观”中添加。';

  @override
  String get setUpHomeTitle => '将 Drawer 设为主屏幕应用？';

  @override
  String get setUpHomeBody => 'Android 会请你确认。之后按主屏幕键时，Drawer 会代替启动器打开。';

  @override
  String get setAsDefault => '设为默认';

  @override
  String get wallpaperChangedTitle => '你的壁纸已更改';

  @override
  String get wallpaperChangedBody => '要截取新的壁纸吗？';

  @override
  String get dontAskAgain => '不再询问';

  @override
  String get noIconPacks => '未安装任何图标包。可从 Play 商店获取。';

  @override
  String get iconPackStyles => '为每个图标应用样式（Icon Pack Studio）';

  @override
  String get backupSaved => '备份已保存';

  @override
  String get backupSaveFailed => '无法保存备份。';

  @override
  String get importBackupQuestion => '要导入备份吗？';

  @override
  String get importBackupBody => '这将替换你的类别、文件夹、隐藏的应用和设置。';

  @override
  String get pickBackup => '选择备份';

  @override
  String get backupImported => '备份已导入';

  @override
  String get backupReadFailed => '无法读取备份。';

  @override
  String get notADrawerBackup => '该文件不是 Drawer 备份。';

  @override
  String get backupNewer => '该备份来自更新版本的 Drawer，请先更新。';

  @override
  String get slImportQuestion => '要从 Smart Launcher 导入吗？';

  @override
  String get slImportBody => '请选择 .slbk 备份。这将替换你的类别、文件夹、图标顺序和隐藏的应用。';

  @override
  String get slImportedTitle => '已从 Smart Launcher 导入';

  @override
  String slSummary(int categories, int folders, int apps) {
    return '$categories 个类别、$folders 个文件夹和 $apps 个应用，按 Smart Launcher 的顺序排列。排序方式现为“自定义”。';
  }

  @override
  String slSummaryHidden(int categories, int folders, int apps, int hidden) {
    return '$categories 个类别、$folders 个文件夹和 $apps 个应用（$hidden 个已隐藏），按 Smart Launcher 的顺序排列。排序方式现为“自定义”。';
  }

  @override
  String slOtherProfile(String list) {
    return '位于 Drawer 无法访问的配置文件中：$list。已保留它们的位置。';
  }

  @override
  String slShortcuts(int count, String list) {
    return '不支持快捷方式：已略过 $count 个（$list）。';
  }

  @override
  String slNotInstalled(String list) {
    return '未安装：$list。已保留它们的位置。';
  }

  @override
  String get slNoCategories => '此备份中没有应用页面的类别。';

  @override
  String get crashTitle => 'Drawer 上次意外停止';

  @override
  String get crashCopied => '已复制崩溃报告';

  @override
  String get categoryPhone => '通讯';

  @override
  String get categorySocial => '社交';

  @override
  String get categoryInternet => '网络';

  @override
  String get categoryMedia => '媒体';

  @override
  String get categoryCamera => '摄影';

  @override
  String get categoryMusic => '音乐';

  @override
  String get categoryGames => '游戏';

  @override
  String get categoryEntertain => '娱乐';

  @override
  String get categoryReading => '新闻与阅读';

  @override
  String get categoryProductivity => '效率';

  @override
  String get categoryBusiness => '商务';

  @override
  String get categoryEducation => '教育';

  @override
  String get categoryFinance => '财务';

  @override
  String get categoryShopping => '购物';

  @override
  String get categoryLifestyle => '生活';

  @override
  String get categoryTravel => '旅游';

  @override
  String get categoryNavigation => '导航';

  @override
  String get categoryFitness => '健身';

  @override
  String get categoryMedical => '健康';

  @override
  String get categorySport => '体育';

  @override
  String get categoryWeather => '天气';

  @override
  String get categoryWearable => '穿戴设备';

  @override
  String get categoryTheming => '个性化';

  @override
  String get categoryUtility => '工具';

  @override
  String get categorySettings => '设置';
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant() : super('zh_Hant');

  @override
  String get appName => 'Drawer';

  @override
  String get cancel => '取消';

  @override
  String get ok => '確定';

  @override
  String get yes => '是';

  @override
  String get no => '否';

  @override
  String get back => '返回';

  @override
  String get search => '搜尋';

  @override
  String get closeSearch => '關閉搜尋';

  @override
  String get menu => '選單';

  @override
  String get clear => '清除';

  @override
  String get copy => '複製';

  @override
  String get rename => '重新命名';

  @override
  String get remove => '移除';

  @override
  String get capture => '擷取';

  @override
  String get notNow => '稍後再說';

  @override
  String get settings => '設定';

  @override
  String get add => '新增';

  @override
  String get searchApps => '搜尋應用程式';

  @override
  String get noApps => '沒有應用程式';

  @override
  String get noAppsFound => '找不到應用程式';

  @override
  String get emptyCategoryTitle => '這個類別是空的';

  @override
  String get emptyCategoryBody => '將圖示拖曳到這個類別的圖示上來加入，或移除這個類別。';

  @override
  String get quickMenu => '快速選單';

  @override
  String get closeMenu => '關閉選單';

  @override
  String get categoryBar => '類別列';

  @override
  String get category => '類別';

  @override
  String get folder => '資料夾';

  @override
  String get newCategoryName => '新類別';

  @override
  String get closeFolder => '關閉資料夾';

  @override
  String get folderName => '資料夾名稱';

  @override
  String get addApps => '新增應用程式';

  @override
  String get emptyFolderTitle => '這個資料夾是空的';

  @override
  String get emptyFolderBody => '輕觸 + 來新增應用程式';

  @override
  String addToFolderNamed(String name) {
    return '新增到「$name」';
  }

  @override
  String get newFolder => '新資料夾';

  @override
  String get addToFolder => '加入資料夾';

  @override
  String get removeFromFolder => '從資料夾移除';

  @override
  String get removeFolder => '移除資料夾';

  @override
  String appCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個應用程式',
    );
    return '$_temp0';
  }

  @override
  String get appInfo => '應用程式資訊';

  @override
  String get moveToCategory => '移至類別';

  @override
  String get hide => '隱藏';

  @override
  String get uninstall => '解除安裝';

  @override
  String appHidden(String name) {
    return '已隱藏「$name」。可在「選單 › 隱藏的應用程式」中找到。';
  }

  @override
  String versionLabel(String version) {
    return '版本 $version';
  }

  @override
  String get categoryName => '類別名稱';

  @override
  String get changeIcon => '更換圖示';

  @override
  String get icon => '圖示';

  @override
  String get moveTo => '移至';

  @override
  String removeCategory(String name) {
    return '移除「$name」類別';
  }

  @override
  String removeCategoryQuestion(String name) {
    return '要移除「$name」類別嗎？';
  }

  @override
  String get cannotRemoveLastCategory => '無法移除最後一個類別。';

  @override
  String moveItemsTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '將其中的 $count 個項目移至',
    );
    return '$_temp0';
  }

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個項目',
    );
    return '$_temp0';
  }

  @override
  String get addCategory => '新增類別';

  @override
  String get customCategory => '自訂類別';

  @override
  String get suggested => '建議';

  @override
  String get newCategory => '新類別';

  @override
  String get editCategories => '編輯類別';

  @override
  String get organizeTitle => '要移入相符的應用程式嗎？';

  @override
  String organizeBody(String apps, String category) {
    return '$apps 會移至「$category」。';
  }

  @override
  String listAndMore(String shown, int count) {
    return '$shown，以及另外 $count 個';
  }

  @override
  String get addFolder => '新增資料夾';

  @override
  String get sorting => '排序';

  @override
  String get reorderApps => '重新分類應用程式';

  @override
  String get reorderQuestion => '要重新分類應用程式嗎？';

  @override
  String get reorderBody => '將資料夾外的所有應用程式重新分類。你移動過的應用程式會回到原本的類別。';

  @override
  String get reorder => '重新分類';

  @override
  String get reorderDone => '已將應用程式分類';

  @override
  String get hiddenApps => '隱藏的應用程式';

  @override
  String get noHiddenTitle => '沒有隱藏的應用程式';

  @override
  String get noHiddenBody => '長按應用程式並選擇「隱藏」。';

  @override
  String get makeVisible => '取消隱藏';

  @override
  String addCount(int count) {
    return '新增 $count 個';
  }

  @override
  String get customOrderTitle => '要切換為自訂順序嗎？';

  @override
  String customOrderBody(String from, String to) {
    return '排序方式會從「$from」改為「$to」。圖示會留在你拖曳到的位置。';
  }

  @override
  String get sortByName => '依名稱';

  @override
  String get sortByInstallTime => '依安裝時間';

  @override
  String get sortByUsage => '依使用次數';

  @override
  String get sortByIconColor => '依圖示顏色';

  @override
  String get sortCustom => '自訂';

  @override
  String get sortName => '名稱';

  @override
  String get sortInstallTime => '安裝時間';

  @override
  String get sortUsage => '使用次數';

  @override
  String get sortIconColor => '圖示顏色';

  @override
  String get left => '左側';

  @override
  String get bottom => '底部';

  @override
  String get right => '右側';

  @override
  String get appearance => '外觀';

  @override
  String get iconPack => '圖示包';

  @override
  String get iconPackPreview => '預覽';

  @override
  String get systemIcons => '系統圖示';

  @override
  String get layout => '版面配置';

  @override
  String get columns => '欄數';

  @override
  String get categoryBarPosition => '類別列位置';

  @override
  String get stackFromBottom => '從底部排列應用程式';

  @override
  String get stackFromBottomDescription => '第一列在最下方';

  @override
  String get moveIconsDown => '將圖示下移';

  @override
  String get moveIconsDownDescription => '讓圖示靠近你的拇指';

  @override
  String get iconLabels => '圖示標籤';

  @override
  String get iconLabelsDescription => '顯示應用程式名稱';

  @override
  String get categoriesLabel => '類別標籤';

  @override
  String get categoriesLabelDescription => '顯示類別名稱';

  @override
  String get gestures => '手勢';

  @override
  String get searchByIndex => '依索引搜尋應用程式';

  @override
  String get searchByIndexDescription => '依首字母尋找應用程式。類別列在側邊時，將它往圖示的方向拉出。';

  @override
  String get gestureSupport => '手勢支援';

  @override
  String get gestureSupportDescription => '下拉即可關閉';

  @override
  String get system => '系統';

  @override
  String get homeApp => '主畫面應用程式';

  @override
  String get homeAppOn => 'Drawer 是主畫面應用程式';

  @override
  String get homeAppOff => '將 Drawer 設為主畫面應用程式';

  @override
  String get homeAppFailed => '無法開啟主畫面應用程式設定。';

  @override
  String get hideFromRecents => '從最近使用中隱藏';

  @override
  String get hideFromRecentsDescription => '不讓 Drawer 出現在最近使用的應用程式中';

  @override
  String get backup => '備份';

  @override
  String get exportBackup => '匯出備份';

  @override
  String get importBackup => '匯入備份';

  @override
  String get importFromSmartLauncher => '從 Smart Launcher 匯入';

  @override
  String get about => '關於';

  @override
  String get githubRepository => 'GitHub 儲存庫';

  @override
  String get thirdPartyNotices => '第三方聲明';

  @override
  String aboutVersion(String version) {
    return 'Drawer $version';
  }

  @override
  String get noAppOpensLink => '沒有可開啟這個連結的應用程式。';

  @override
  String get light => '淺色';

  @override
  String get dark => '深色';

  @override
  String get automatic => '自動';

  @override
  String get automaticDescription => '跟隨手機設定';

  @override
  String get materialYou => 'Material You';

  @override
  String get materialYouDescription => '使用手機的色彩';

  @override
  String get liquidGlass => 'Liquid Glass';

  @override
  String get liquidGlassFooter => '「透明」更通透，「著色」則能增加對比。';

  @override
  String get glassOpacity => '玻璃不透明度，從透明到著色';

  @override
  String get glassFolders => '玻璃資料夾';

  @override
  String get glassFoldersDescription => '在資料夾圖示後方顯示 Liquid Glass';

  @override
  String get wallpaper => '桌布';

  @override
  String get wallpaperFooter => '玻璃效果需要一張桌布的圖片。「擷取」會拍下不含其他內容的桌布。';

  @override
  String get wallpaperPicture => '桌布圖片';

  @override
  String get wallpaperPictureNone => '擷取以用於玻璃效果';

  @override
  String get wallpaperPictureAgain => '更換桌布後請再擷取一次';

  @override
  String get removePicture => '移除圖片';

  @override
  String get chooseAPictureInstead => '改為選擇圖片';

  @override
  String get chooseAPictureDescription => '螢幕截圖或你的桌布圖片';

  @override
  String get chooseAPicture => '選擇圖片';

  @override
  String get blur => '模糊';

  @override
  String get blurDescription => '將 Drawer 後方的桌布模糊化';

  @override
  String get darkDimsWallpaper => '深色外觀時調暗桌布';

  @override
  String get askWhenWallpaperChanges => '桌布變更時詢問';

  @override
  String get askWhenWallpaperChangesDescription => '提議擷取新的桌布';

  @override
  String get glassQuality => '玻璃品質';

  @override
  String get glassQualityFooter => '「最佳」會像透鏡一樣折射桌布。「平衡」和「快速」會繪製較簡單的玻璃。';

  @override
  String get best => '最佳';

  @override
  String get balanced => '平衡';

  @override
  String get fast => '快速';

  @override
  String get wallpaperCaptured => '已擷取桌布';

  @override
  String get wallpaperCaptureFailed => '無法擷取桌布，請再試一次。';

  @override
  String get pictureFailed => '無法使用該圖片。';

  @override
  String get setUpWallpaperTitle => '設定你的桌布';

  @override
  String get setUpWallpaperBody => '玻璃效果需要一張桌布的圖片。你也可以稍後在「設定 › 外觀」中新增。';

  @override
  String get setUpHomeTitle => '將 Drawer 設為主畫面應用程式？';

  @override
  String get setUpHomeBody => 'Android 會請你確認。之後按下主畫面鍵時，Drawer 會取代啟動器開啟。';

  @override
  String get setAsDefault => '設為預設';

  @override
  String get wallpaperChangedTitle => '你的桌布已變更';

  @override
  String get wallpaperChangedBody => '要擷取新的桌布嗎？';

  @override
  String get dontAskAgain => '不要再詢問';

  @override
  String get noIconPacks => '尚未安裝任何圖示包。可從 Play 商店取得。';

  @override
  String get iconPackStyles => '為每個圖示套用樣式（Icon Pack Studio）';

  @override
  String get backupSaved => '已儲存備份';

  @override
  String get backupSaveFailed => '無法儲存備份。';

  @override
  String get importBackupQuestion => '要匯入備份嗎？';

  @override
  String get importBackupBody => '這會取代你的類別、資料夾、隱藏的應用程式和設定。';

  @override
  String get pickBackup => '選擇備份';

  @override
  String get backupImported => '已匯入備份';

  @override
  String get backupReadFailed => '無法讀取備份。';

  @override
  String get notADrawerBackup => '該檔案不是 Drawer 備份。';

  @override
  String get backupNewer => '該備份來自較新版本的 Drawer，請先更新。';

  @override
  String get slImportQuestion => '要從 Smart Launcher 匯入嗎？';

  @override
  String get slImportBody => '請選擇 .slbk 備份。這會取代你的類別、資料夾、圖示順序和隱藏的應用程式。';

  @override
  String get slImportedTitle => '已從 Smart Launcher 匯入';

  @override
  String slSummary(int categories, int folders, int apps) {
    return '$categories 個類別、$folders 個資料夾和 $apps 個應用程式，依 Smart Launcher 的順序排列。排序方式現在是「自訂」。';
  }

  @override
  String slSummaryHidden(int categories, int folders, int apps, int hidden) {
    return '$categories 個類別、$folders 個資料夾和 $apps 個應用程式（$hidden 個已隱藏），依 Smart Launcher 的順序排列。排序方式現在是「自訂」。';
  }

  @override
  String slOtherProfile(String list) {
    return '位於 Drawer 無法存取的設定檔中：$list。已保留它們的位置。';
  }

  @override
  String slShortcuts(int count, String list) {
    return '不支援捷徑：略過了 $count 個（$list）。';
  }

  @override
  String slNotInstalled(String list) {
    return '未安裝：$list。已保留它們的位置。';
  }

  @override
  String get slNoCategories => '這個備份沒有應用程式頁面的類別。';

  @override
  String get crashTitle => 'Drawer 上次意外停止';

  @override
  String get crashCopied => '已複製當機報告';

  @override
  String get categoryPhone => '通訊';

  @override
  String get categorySocial => '社交';

  @override
  String get categoryInternet => '網路';

  @override
  String get categoryMedia => '媒體';

  @override
  String get categoryCamera => '攝影';

  @override
  String get categoryMusic => '音樂';

  @override
  String get categoryGames => '遊戲';

  @override
  String get categoryEntertain => '娛樂';

  @override
  String get categoryReading => '新聞與閱讀';

  @override
  String get categoryProductivity => '生產力';

  @override
  String get categoryBusiness => '商業';

  @override
  String get categoryEducation => '教育';

  @override
  String get categoryFinance => '財經';

  @override
  String get categoryShopping => '購物';

  @override
  String get categoryLifestyle => '生活風格';

  @override
  String get categoryTravel => '旅遊';

  @override
  String get categoryNavigation => '導航';

  @override
  String get categoryFitness => '健身';

  @override
  String get categoryMedical => '健康';

  @override
  String get categorySport => '運動';

  @override
  String get categoryWeather => '天氣';

  @override
  String get categoryWearable => '穿戴式裝置';

  @override
  String get categoryTheming => '個人化';

  @override
  String get categoryUtility => '工具';

  @override
  String get categorySettings => '設定';
}
