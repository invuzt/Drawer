package dev.ender.drawer

import android.app.ActivityManager
import android.app.role.RoleManager
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.graphics.Rect
import android.graphics.drawable.ColorDrawable
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.FlutterActivityLaunchConfigs.BackgroundMode
import io.flutter.embedding.android.RenderMode
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
import kotlin.math.ceil

/**
 * The bridge to Dart. Apps (Apps.kt) lists, draws and launches apps in every profile;
 * [SmartLauncherBackup] reads backups to import. Everything else (sorting, categories,
 * folders) is in Dart.
 */
class MainActivity : FlutterActivity() {
    private val io = Executors.newFixedThreadPool(4)
    private val main = Handler(Looper.getMainLooper())
    private val apps by lazy { Apps(this) }
    private var stopWatching: (() -> Unit)? = null
    private var pendingBackup: MethodChannel.Result? = null
    private var channel: MethodChannel? = null

    // Draw over the wallpaper, like a launcher's app page.
    override fun getBackgroundMode() = BackgroundMode.transparent

    // In a transparent surface of its own, which Android's compositor shows as it is. With a
    // transparent background Flutter would otherwise draw into a TextureView, which Android
    // then draws into the window again on every frame: a second pass over the whole screen,
    // and a frame of delay. (The surface sits above the window, so no Android view could be
    // drawn over Flutter; Drawer has none.)
    override fun getRenderMode() = RenderMode.surface

    override fun onCreate(savedInstanceState: Bundle?) {
        recordCrashes(this)
        super.onCreate(savedInstanceState)
        // Transparent mode clears the window's background; put the dim back (the theme's, or
        // the one chosen in Drawer's Theme settings), so the wallpaper is dimmed from the
        // moment the drawer opens, before Flutter draws.
        val look = getSharedPreferences("look", MODE_PRIVATE)
        window.setBackgroundDrawable(ColorDrawable(look.getInt("background", getColor(R.color.scrim))))
        hideFromRecents(look.getBoolean("hideFromRecents", true))
    }

    /**
     * Keeps the drawer off the Recents screen once it is left ([hide]), as a launcher's app
     * page is, or puts it back there. Android then shows it in Recents only while it is the
     * app in front. Its task stays, so it opens again at once all the same.
     *
     * Every task of the drawer's: Android may still list one from before it was last stopped,
     * opened another way (from a shortcut, say), beside the one it runs in now.
     */
    private fun hideFromRecents(hide: Boolean) {
        try {
            val manager = getSystemService(ACTIVITY_SERVICE) as ActivityManager
            manager.appTasks
                .filter { it.taskInfo.baseIntent.component?.className == MainActivity::class.java.name }
                .forEach { it.setExcludeFromRecents(hide) }
        } catch (e: Exception) {
            android.util.Log.w("Drawer", "Could not change the Recents screen: $e")
        }
    }

    // Back on the App page (and swiping it closed) leaves the drawer running in the
    // background rather than closing it, so it opens again at once. As the Home app there is
    // no screen behind it to leave for: Home is Drawer.
    override fun popSystemNavigator(): Boolean {
        if (isDefaultLauncher()) return true
        moveTaskToBack(true)
        return true
    }

    /**
     * Home was pressed while Drawer is the Home app: back to the App page, whatever is open
     * over it, as Home leads to the home screen. Drawer's task is already in front, so
     * Android starts it again rather than making a new one (its launch mode is singleTask).
     */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.action == Intent.ACTION_MAIN && intent.hasCategory(Intent.CATEGORY_HOME)) {
            setIntent(intent)
            channel?.invokeMethod("homePressed", null)
        }
    }

    /**
     * Whether Android has Drawer as its Home app now: its role on Android 10 and later, and
     * before that whichever app the Home intent resolves to.
     */
    private fun isDefaultLauncher(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roles = getSystemService(RoleManager::class.java)
            if (roles != null && roles.isRoleAvailable(RoleManager.ROLE_HOME)) {
                return roles.isRoleHeld(RoleManager.ROLE_HOME)
            }
        }
        val home = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        return packageManager.resolveActivity(home, PackageManager.MATCH_DEFAULT_ONLY)
            ?.activityInfo
            ?.packageName == packageName
    }

    private var pendingHome: MethodChannel.Result? = null

    /**
     * Asks for Drawer to be the Home app. Android alone makes the choice: from Android 10 its
     * own question (the Home role), before that the Home app screen in Settings. Answers
     * whether Drawer is the Home app once the user was asked, or fails if this phone has no
     * screen to ask in.
     */
    private fun requestDefaultLauncher(result: MethodChannel.Result) {
        if (isDefaultLauncher()) {
            result.success(true)
            return
        }
        pendingHome?.success(false)
        pendingHome = result
        if (startHomeRequest()) return
        pendingHome = null
        result.error("failed", null, null)
    }

    /** Starts the screen where Drawer is made Home; false if this phone has none of them. */
    private fun startHomeRequest(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roles = getSystemService(RoleManager::class.java)
            if (roles != null && roles.isRoleAvailable(RoleManager.ROLE_HOME)) {
                try {
                    startActivityForResult(roles.createRequestRoleIntent(RoleManager.ROLE_HOME), ASK_HOME)
                    return true
                } catch (e: Exception) {
                    android.util.Log.w("Drawer", "No screen to choose the Home app: $e")
                }
            }
        }
        val screens = listOf(
            Intent(Settings.ACTION_HOME_SETTINGS),
            Intent(Settings.ACTION_MANAGE_DEFAULT_APPS_SETTINGS),
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null)),
        )
        for (screen in screens) {
            try {
                startActivityForResult(screen, ASK_HOME)
                return true
            } catch (e: Exception) {
                android.util.Log.w("Drawer", "No Home app settings: $e")
            }
        }
        return false
    }

    /** The Home app last told of, so that Dart hears of a change once. */
    private var wasHome: Boolean? = null

    /** Tells Dart of a change of Home app, for the System setting and for Back. */
    private fun homeChanged() {
        val now = isDefaultLauncher()
        if (wasHome == now) return
        wasHome = now
        channel?.invokeMethod("homeChanged", now)
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        val messenger = engine.dartExecutor.binaryMessenger

        channel = MethodChannel(messenger, "drawer/apps")
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "dataDir" -> result.success(filesDir.absolutePath)
                "isDefaultLauncher" -> result.success(isDefaultLauncher())
                "requestDefaultLauncher" -> requestDefaultLauncher(result)
                "getApps" -> background(result) { apps.list() }
                "getIcon" -> {
                    val component = call.argument<String>("component")!!
                    // In pixels at this screen's density, so icons are drawn 1:1.
                    val dp = call.argument<Double>("dp") ?: 52.0
                    val size = ceil(dp * resources.displayMetrics.density).toInt()
                    val pack = call.argument<String>("pack")
                    background(result) { apps.icon(component, size, pack) }
                }
                "launch" -> result.success(apps.launch(call.argument("component")!!, call.argument("bounds")))
                "appInfo" -> result.success(apps.openInfo(call.argument("component")!!))
                "appVersion" -> {
                    val component = call.argument<String>("component")!!
                    background(result) { apps.version(component) }
                }
                "uninstall" -> result.success(apps.uninstall(call.argument("component")!!))
                "pickSmartLauncherBackup" -> pickBackup(result)
                "saveTextFile" -> saveText(result, call.argument("name")!!, call.argument("text")!!)
                "pickTextFile" -> pickText(result)
                "iconPacks" -> background(result) { apps.iconPacks() }
                "setWindowLook" -> {
                    val background = (call.argument<Number>("background") ?: 0).toInt()
                    window.setBackgroundDrawable(ColorDrawable(background))
                    getSharedPreferences("look", MODE_PRIVATE).edit().putInt("background", background).apply()
                    result.success(null)
                }
                "openUrl" -> {
                    // In the browser, or whichever app opens the link; false with none. In a
                    // task of that app's own: started plainly from this activity, the page
                    // could open on top of the drawer, in the drawer's task.
                    val opened = try {
                        val view = Intent(Intent.ACTION_VIEW, Uri.parse(call.argument<String>("url")!!))
                        applicationContext.startActivity(view.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                        true
                    } catch (e: Exception) {
                        false
                    }
                    result.success(opened)
                }
                "hideFromRecents" -> {
                    val hide = call.argument<Boolean>("hide") ?: true
                    getSharedPreferences("look", MODE_PRIVATE).edit().putBoolean("hideFromRecents", hide).apply()
                    hideFromRecents(hide)
                    result.success(null)
                }
                "excludeBackGesture" -> {
                    // Where a swipe in from the screen's edge is the app's, not Android's Back
                    // (Android 10 and later; it honours 200 dp of each edge, from the bottom).
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        val edges = call.argument<List<Int>>("rects").orEmpty().chunked(4)
                        window.decorView.systemGestureExclusionRects =
                            edges.filter { it.size == 4 }.map { (l, t, r, b) -> Rect(l, t, r, b) }
                    }
                    result.success(null)
                }
                "pickWallpaperPicture" -> pickPicture(result, call.argument<Int>("amount") ?: 50)
                "captureWallpaper" -> captureWallpaper(result, call.argument<Int>("amount") ?: 50)
                "wallpaperId" -> result.success(wallpaperId(this))
                "systemColors" -> background(result) { systemColors(this) }
                "lastCrash" -> background(result) { takeLastCrash(this) }
                "blurPicture" -> {
                    val amount = call.argument<Int>("amount") ?: 50
                    background(result) { WallpaperPicture.blur(this, amount) }
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(messenger, "drawer/changes").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
                stopWatching?.invoke()
                stopWatching = apps.watch(main) { sink.success(it) }
            }

            override fun onCancel(arguments: Any?) {
                stopWatching?.invoke()
                stopWatching = null
            }
        })
    }

    // Flutter's first frame on a new surface is on screen: at the start, and each time the
    // drawer is back from the background. Dart opens the drawer then (its opening animation),
    // not sooner: until this frame Android shows its own picture of the drawer in its place.
    override fun onFlutterUiDisplayed() {
        super.onFlutterUiDisplayed()
        channel?.invokeMethod("shown", null)
    }

    /**
     * Whether a screen Drawer started itself is in front, and Drawer waits for it: a file
     * picker, the wallpaper's capture, Android's uninstall dialog, or what a text selection
     * opens (Share, or an app's action such as Translate). Leaving for that is no leaving:
     * what is open (Settings, search, a dialog) stays for when it is done. Until Drawer is
     * back in front.
     *
     * Every way Activity starts another goes through here. Apps opened from the drawer, their
     * App info and web pages are started by Android (LauncherApps) or the app's context, not
     * here: those are leaving.
     */
    private var startedHere = false

    override fun startActivityForResult(intent: Intent, requestCode: Int, options: Bundle?) {
        startedHere = true
        try {
            super.startActivityForResult(intent, requestCode, options)
        } catch (e: RuntimeException) {
            // Nothing started (no app for it): still in front.
            startedHere = false
            throw e
        }
    }

    override fun onResume() {
        super.onResume()
        startedHere = false
        // The user may have made Drawer the Home app since it was last here (in Android's
        // settings, or in the question Drawer asked): the System setting and Back follow it.
        homeChanged()
    }

    // The user is leaving for elsewhere: Home, Recents, another app. Android has not yet
    // taken its picture of the drawer, which it shows first when the drawer is back: Dart
    // closes what is open over the apps now, and that picture is of the apps.
    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (!startedHere) channel?.invokeMethod("left", null)
    }

    // Out of sight, for a way out that gives no hint first: the screen turned off, a
    // notification opened. Told again after a hint, which changes nothing.
    override fun onStop() {
        super.onStop()
        if (!startedHere) channel?.invokeMethod("left", null)
    }

    override fun onDestroy() {
        channel = null
        stopWatching?.invoke()
        stopWatching = null
        io.shutdown()
        super.onDestroy()
    }

    private var pendingPicture: MethodChannel.Result? = null
    private var pictureAmount = 50

    /** Lets the user pick a picture of their wallpaper; answers with its copies' paths. */
    private fun pickPicture(result: MethodChannel.Result, amount: Int) {
        pendingPicture?.success(null)
        pendingPicture = result
        pictureAmount = amount
        val pick = Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("image/*")
        try {
            startActivityForResult(pick, PICK_PICTURE)
        } catch (e: Exception) {
            pendingPicture = null
            result.error("failed", getString(R.string.no_file_picker), null)
        }
    }

    private var pendingCapture: MethodChannel.Result? = null

    /** Captures the wallpaper (see [WallpaperCaptureActivity]); answers with the picture's paths and the wallpaper's id, or null. */
    private fun captureWallpaper(result: MethodChannel.Result, amount: Int) {
        pendingCapture?.success(null)
        pendingCapture = result
        val capture = Intent(this, WallpaperCaptureActivity::class.java)
            .putExtra(WallpaperCaptureActivity.EXTRA_AMOUNT, amount)
        startActivityForResult(capture, CAPTURE_WALLPAPER)
        @Suppress("DEPRECATION")
        overridePendingTransition(android.R.anim.fade_in, 0)
    }

    private var pendingSave: MethodChannel.Result? = null
    private var textToSave = ""

    /** Lets the user choose where to save [text] as a file called [name]; answers whether it was saved. */
    private fun saveText(result: MethodChannel.Result, name: String, text: String) {
        pendingSave?.success(false)
        pendingSave = result
        textToSave = text
        val create = Intent(Intent.ACTION_CREATE_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("application/json")
            .putExtra(Intent.EXTRA_TITLE, name)
        try {
            startActivityForResult(create, SAVE_TEXT)
        } catch (e: Exception) {
            pendingSave = null
            result.error("failed", getString(R.string.no_file_picker), null)
        }
    }

    private var pendingText: MethodChannel.Result? = null

    /** Lets the user pick a file; answers with its text, or null. */
    private fun pickText(result: MethodChannel.Result) {
        pendingText?.success(null)
        pendingText = result
        val pick = Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*")
        try {
            startActivityForResult(pick, PICK_TEXT)
        } catch (e: Exception) {
            pendingText = null
            result.error("failed", getString(R.string.no_file_picker), null)
        }
    }

    /** Lets the user pick a backup file to import; answers with its contents, or null. */
    private fun pickBackup(result: MethodChannel.Result) {
        pendingBackup?.success(null)
        pendingBackup = result
        val pick = Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*")
        try {
            startActivityForResult(pick, PICK_BACKUP)
        } catch (e: Exception) {
            pendingBackup = null
            result.error("failed", getString(R.string.no_file_picker), null)
        }
    }

    // FlutterActivity is a plain Activity, so results come here rather than to an
    // ActivityResultLauncher.
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == ASK_HOME) {
            val result = pendingHome ?: return
            pendingHome = null
            homeChanged()
            result.success(isDefaultLauncher())
            return
        }
        if (requestCode == CAPTURE_WALLPAPER) {
            val result = pendingCapture ?: return
            pendingCapture = null
            val error = data?.getStringExtra(WallpaperCaptureActivity.EXTRA_ERROR)
            val wallpaper = data?.getStringExtra("wallpaper")
            when {
                resultCode == RESULT_OK && wallpaper != null -> result.success(
                    mapOf(
                        "wallpaper" to wallpaper,
                        "blurred" to data.getStringExtra("blurred"),
                        "id" to data.getIntExtra("id", -1).takeIf { it >= 0 },
                    )
                )
                error != null -> result.error("failed", error, null)
                else -> result.success(null)
            }
            return
        }
        if (requestCode == PICK_PICTURE) {
            val result = pendingPicture ?: return
            pendingPicture = null
            val uri = data?.data
            if (resultCode != RESULT_OK || uri == null) {
                result.success(null)
            } else {
                val amount = pictureAmount
                background(result) { WallpaperPicture.importPicture(this, uri, amount) }
            }
            return
        }
        if (requestCode == SAVE_TEXT) {
            val result = pendingSave ?: return
            pendingSave = null
            val text = textToSave
            textToSave = ""
            val uri = data?.data
            if (resultCode != RESULT_OK || uri == null) {
                result.success(false)
            } else {
                background(result) {
                    contentResolver.openOutputStream(uri, "wt")!!.use { it.write(text.toByteArray()) }
                    true
                }
            }
            return
        }
        if (requestCode == PICK_TEXT) {
            val result = pendingText ?: return
            pendingText = null
            val uri = data?.data
            if (resultCode != RESULT_OK || uri == null) {
                result.success(null)
            } else {
                background(result) {
                    // A backup is some kilobytes: a file far bigger than that is not one.
                    val bytes = contentResolver.openInputStream(uri)!!.use { it.readNBytesCompat(MAX_TEXT + 1) }
                    if (bytes.size > MAX_TEXT) throw IllegalArgumentException(getString(R.string.file_too_big))
                    String(bytes)
                }
            }
            return
        }
        if (requestCode != PICK_BACKUP) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = pendingBackup ?: return
        pendingBackup = null
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            result.success(null)
        } else {
            background(result) { SmartLauncherBackup.read(this, uri) }
        }
    }

    private fun background(result: MethodChannel.Result, work: () -> Any?) {
        io.execute {
            try {
                val value = work()
                main.post { result.success(value) }
            } catch (e: Exception) {
                main.post { result.error("failed", e.message, null) }
            }
        }
    }

    companion object {
        private const val PICK_BACKUP = 41
        private const val PICK_PICTURE = 42
        private const val CAPTURE_WALLPAPER = 43
        private const val SAVE_TEXT = 44
        private const val PICK_TEXT = 45
        private const val ASK_HOME = 46
        private const val MAX_TEXT = 8 * 1024 * 1024
    }
}

/** Reads up to [limit] bytes (InputStream.readNBytes is not there before Android 13). */
private fun java.io.InputStream.readNBytesCompat(limit: Int): ByteArray {
    val out = java.io.ByteArrayOutputStream()
    val chunk = ByteArray(64 * 1024)
    while (out.size() < limit) {
        val n = read(chunk, 0, minOf(chunk.size, limit - out.size()))
        if (n < 0) break
        out.write(chunk, 0, n)
    }
    return out.toByteArray()
}

private const val CRASH_FILE = "last_crash.txt"
private var recordingCrashes = false

/**
 * Keeps the stack trace of a crash, for Drawer to show at its next start: Drawer is built and
 * tried on the phone itself, where its log cannot be read.
 */
fun recordCrashes(context: android.content.Context) {
    if (recordingCrashes) return
    recordingCrashes = true
    val file = java.io.File(context.filesDir, CRASH_FILE)
    val previous = Thread.getDefaultUncaughtExceptionHandler()
    Thread.setDefaultUncaughtExceptionHandler { thread, e ->
        try {
            file.writeText(
                "${android.os.Build.MODEL}, Android ${android.os.Build.VERSION.RELEASE} " +
                    "(SDK ${android.os.Build.VERSION.SDK_INT}), thread ${thread.name}\n" +
                    android.util.Log.getStackTraceString(e)
            )
        } catch (_: Throwable) {
        }
        previous?.uncaughtException(thread, e)
    }
}

/** The last crash's report (see [recordCrashes]), once: it is deleted. */
fun takeLastCrash(context: android.content.Context): String? {
    val file = java.io.File(context.filesDir, CRASH_FILE)
    if (!file.exists()) return null
    return file.readText().also { file.delete() }
}
