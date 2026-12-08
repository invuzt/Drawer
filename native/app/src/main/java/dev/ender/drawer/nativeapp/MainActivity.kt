package dev.ender.drawer.nativeapp

import android.app.ActivityOptions
import android.app.AlarmManager
import android.app.role.RoleManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BlurMaskFilter
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.RenderEffect
import android.graphics.Outline
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.ShapeDrawable
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.drawable.AdaptiveIconDrawable
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.net.Uri
import android.os.Build
import android.os.BatteryManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.text.Editable
import android.text.TextWatcher
import android.view.Choreographer
import android.view.Gravity
import android.view.LayoutInflater
import android.view.MotionEvent
import android.view.VelocityTracker
import android.view.KeyEvent
import android.view.ViewOutlineProvider
import android.view.animation.PathInterpolator
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import android.view.View
import android.view.ViewGroup
import android.widget.EditText
import android.widget.ImageView
import android.widget.TextView
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.Toast
import android.util.TypedValue
import androidx.activity.OnBackPressedCallback
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AlertDialog
import androidx.appcompat.app.AppCompatActivity
import com.google.android.material.color.DynamicColors
import androidx.recyclerview.widget.GridLayoutManager
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.recyclerview.widget.RecyclerView
import java.text.DateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.PI
import kotlin.math.floor
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.ln
import kotlin.math.pow
import kotlin.math.abs
import kotlin.math.sin
import kotlin.math.sqrt
import org.json.JSONArray
import org.json.JSONObject

data class AppEntry(
    val id: String,
    val name: String,
    val icon: Drawable,
    val installTime: Long,
    val updateTime: Long,
    var lastOpened: Long = 0L,
)

enum class SortMode { RECENT, NAME }

class MainActivity : AppCompatActivity() {
    private lateinit var appsView: RecyclerView
    private lateinit var search: EditText
    private lateinit var homeSearchPill: View
    private var homeSearchPillBar: View? = null
    private lateinit var homeBoard: FrameLayout
    private var gridIndicatorView: GridIndicatorView? = null
    private var snapPreviewView: View? = null
    private val homeBoardItems = mutableListOf<HomeBoardItem>()
    private val homePositions = mutableMapOf<String, Pair<Int, Int>>()
    private var clockVisible = true
    private var searchPillVisible = true
    private var clockWidgetView: View? = null
    private var undoPillView: View? = null
    private var undoRunnable: Runnable? = null
    private val openLocks = mutableMapOf<String, Long>()
    private var boardDragItem: HomeBoardItem? = null
    private var boardDragging = false
    private var boardTracker: VelocityTracker? = null
    private var boardDownRawX = 0f
    private var boardDownRawY = 0f
    private var boardGrabOffsetX = 0f
    private var boardGrabOffsetY = 0f
    private var boardStartCol = 0
    private var boardStartRow = 0
    private var boardCurCol = 0
    private var boardCurRow = 0
    private var boardLayoutHooked = false
    private lateinit var clockText: TextView
    private lateinit var dateText: TextView
    private lateinit var alarmText: TextView
    private lateinit var batteryText: TextView
    private lateinit var drawerPageView: View
    private lateinit var scrimView: View
    private lateinit var topScrimView: View
    private var lastHomeBlurDp = -1
    private lateinit var drawerCard: LinearLayout
    private lateinit var homePageView: View

    private val allApps = mutableListOf<AppEntry>()
    private var currentFilteredApps: List<AppEntry> = emptyList()
    private var query: String = ""
    private var sortMode: SortMode = SortMode.RECENT
    private var hidden: MutableSet<String> = linkedSetOf()
    private var iconSizeDp: Int = 54
    private val homeIds = mutableListOf<String>()
    private val iconOverrides = mutableMapOf<String, String>()

    // Vertical pager: drawer translationY 0 = Drawer open, pageHeight = Home visible.
    private var pageHeightPx: Int = 0
    private var pageOffsetPx: Float = 0f
    private var isHomePage: Boolean = true

    // Damped spring for the pager: F = -k*x - c*v, integrated every frame.
    // Damping ratio 0.80 (lightly underdamped) and a medium-high stiffness
    // (omega0 ~ 27.6 rad/s) settle in roughly 400 ms with a barely-there
    // overshoot. Grabbing the page mid-flight keeps its velocity, and
    // releasing re-throws the spring with the finger's velocity in px/s.
    private val springStiffness = 760f
    private val springDampingRatio = 0.80f
    private val springDamping = 2f * springDampingRatio * sqrt(springStiffness)
    private var springRunning = false
    private var springTargetPx = 0f
    private var springVelocityPxPerSec = 0f
    private var springLastFrameNs = 0L
    private val springCallback = object : Choreographer.FrameCallback {
        override fun doFrame(frameTimeNanos: Long) {
            stepSpring(frameTimeNanos)
        }
    }

    // Bottom overscroll (stretch + bounce) for the drawer grid:
    // d_eff = d_max * (1 - e^(-alpha * raw / d_max)), d_max = 84dp, alpha = 1.8.
    // Rows stretch s_y = 1 + 0.10 * (|raw|/d_max)^0.85 and shift up by
    // d_eff * e^(-0.65 * r), r = row index from the bottom edge. On release a
    // damped spring (same k / zeta as the pager) bounces the displacement to 0,
    // starting from the finger's release velocity converted into d_eff space.
    private val overscrollAlpha = 1.8f
    private var overscrollRawPx = 0f
    private var overscrollActive = false
    private var overscrollLastY = 0f
    private var overscrollTracker: VelocityTracker? = null
    private var overscrollValuePx = 0f
    private var overscrollVelocityPxPerSec = 0f
    private var overscrollSpringRunning = false
    private var overscrollLastFrameNs = 0L
    private val overscrollCallback = object : Choreographer.FrameCallback {
        override fun doFrame(frameTimeNanos: Long) {
            stepOverscrollSpring(frameTimeNanos)
        }
    }

    // Shared One UI easing for the pager-driven effects and icon returns:
    // cubic-bezier(0.22, 1.0, 0.36, 1.0).
    private val pagerEase = PathInterpolator(0.22f, 1f, 0.36f, 1f)

    // Edit (wiggle) mode: theta(t) = A * sin(2*pi*f*t + phase) per icon,
    // A = 2 degrees, f = 3.75 Hz, phase from the icon's own package hash.
    private var editMode = false
    private var wiggleStartNs = 0L
    private val wiggleCallback = object : Choreographer.FrameCallback {
        override fun doFrame(frameTimeNanos: Long) {
            updateWiggle(frameTimeNanos)
        }
    }

    // Floating long-press menu over Home (settings panel / icon shortcuts).
    private var floatingOverlay: FrameLayout? = null
    private var floatingPanel: LinearLayout? = null
    private var floatingSpring: FloatSpring? = null
    private var pillPressSpring: FloatSpring? = null
    private var homeLongPressPending = false
    private val homeLongPressRunnable = Runnable { onHomeLongPress() }
    private var lastLaunchedId: String? = null
    private var downX: Float = 0f
    private var downY: Float = 0f
    private var startOffsetPx: Float = 0f
    private var draggingPage: Boolean = false
    private var draggingDownForNotifications: Boolean = false
    private var childCancelled: Boolean = false
    private var canCloseDrawer: Boolean = false
    private var touchSlopPx: Int = 0
    private var velocityTracker: VelocityTracker? = null

    private val appAdapter = AppsAdapter(
        onClick = { app, source -> if (!editMode) launchApp(app, source) },
        onLongClick = { showAppMenu(it) },
        iconSizeDp = { iconSizeDp }
    )

    private val roleLauncher = registerForActivityResult(ActivityResultContracts.StartActivityForResult()) {
    }

    private val backupCreate = registerForActivityResult(ActivityResultContracts.CreateDocument("application/json")) { uri ->
        val text = pendingBackupJson
        pendingBackupJson = null
        if (uri != null && text != null) {
            contentResolver.openOutputStream(uri)?.use { it.write(text.toByteArray(Charsets.UTF_8)) }
            Toast.makeText(this, "Backup saved", Toast.LENGTH_SHORT).show()
        }
    }
    private val restoreGetContent = registerForActivityResult(ActivityResultContracts.GetContent()) { uri ->
        if (uri != null) {
            contentResolver.openInputStream(uri)?.use { it.readBytes().toString(Charsets.UTF_8) }?.let { json ->
                restoreBackupJson(json)
            } ?: run {
                Toast.makeText(this, "No backup found", Toast.LENGTH_SHORT).show()
            }
        } else {
            Toast.makeText(this, "No backup found", Toast.LENGTH_SHORT).show()
        }
    }
    private var pendingBackupJson: String? = null

    private val prefs by lazy { getSharedPreferences("drawer_native", Context.MODE_PRIVATE) }

    override fun onCreate(savedInstanceState: Bundle?) {
        DynamicColors.applyToActivityIfAvailable(this)
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= 34) {
            overrideActivityTransition(OVERRIDE_TRANSITION_OPEN, R.anim.expressive_enter, R.anim.expressive_exit)
            overrideActivityTransition(OVERRIDE_TRANSITION_CLOSE, R.anim.expressive_enter, R.anim.expressive_exit)
        } else {
            @Suppress("DEPRECATION")
            overridePendingTransition(R.anim.expressive_enter, R.anim.expressive_exit)
        }
        setContentView(R.layout.activity_main)

        appsView = findViewById(R.id.apps)
        search = findViewById(R.id.search)
        homeBoard = findViewById(R.id.homeBoard)
        drawerPageView = findViewById(R.id.drawerPage)
        scrimView = findViewById(R.id.scrimView)
        topScrimView = findViewById(R.id.topScrimView)
        drawerCard = findViewById(R.id.drawerCard)
        drawerCard.background = oneUiPanelBackground(24f)
        drawerCard.elevation = 8f * resources.displayMetrics.density
        drawerCard.outlineProvider = object : ViewOutlineProvider() {
            override fun getOutline(view: View, outline: Outline) {
                val r = 24f * resources.displayMetrics.density
                outline.setRoundRect(0, 0, view.width, view.height, r)
            }
        }
        drawerCard.clipToOutline = true
        homePageView = findViewById(R.id.homePage)

        // Keep bottom controls/grid above the navigation bar, and lift the whole
        // bottom panel above the keyboard when it opens (targetSdk 35 is edge-to-edge,
        // so adjustResize no longer shrinks the window).
        WindowCompat.setDecorFitsSystemWindows(window, false)
        val rootFrame = findViewById<View>(R.id.rootFrame)
        ViewCompat.setOnApplyWindowInsetsListener(rootFrame) { v, insets ->
            val bars = insets.getInsets(WindowInsetsCompat.Type.systemBars())
            val ime = insets.getInsets(WindowInsetsCompat.Type.ime())
            // The keyboard reaches further up than the navigation bar; take whichever
            // is larger so the bottom panel floats just above the keyboard.
            v.setPadding(bars.left, 0, bars.right, maxOf(bars.bottom, ime.bottom))
            // Drawer card clears the status bar: statusBars inset + 12dp on top.
            val top12 = (12f * resources.displayMetrics.density).toInt()
            // drawerPageView is the included drawer root (its own id is
            // replaced by the include id), so its padding is the card margin.
            drawerPageView.setPadding(
                drawerPageView.paddingLeft,
                bars.top + top12,
                drawerPageView.paddingRight,
                drawerPageView.paddingBottom,
            )
            val topScrimHeight = bars.top + (64f * resources.displayMetrics.density).toInt()
            topScrimView.layoutParams?.let { lp ->
                if (lp.height != topScrimHeight) {
                    lp.height = topScrimHeight
                    topScrimView.layoutParams = lp
                }
            }
            insets
        }
        ViewCompat.requestApplyInsets(rootFrame)

        pageHeightPx = resources.displayMetrics.heightPixels
        pageOffsetPx = pageHeightPx.toFloat()
        touchSlopPx = android.view.ViewConfiguration.get(this).scaledTouchSlop
        applyPageOffset()

        onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() {
                if (floatingOverlay != null) {
                    dismissFloatingMenu()
                } else if (editMode) {
                    setEditMode(false)
                } else if (!isHomePage) {
                    snapDrawerOpen(false)
                } else {
                    isEnabled = false
                    onBackPressedDispatcher.onBackPressed()
                }
            }
        })

        appsView.layoutManager = GridLayoutManager(this, 4)
        appsView.adapter = appAdapter
        appsView.itemAnimator = null
        appsView.setItemViewCacheSize(20)
        appsView.setOnTouchListener { _, ev -> onDrawerGridTouch(ev) }

        loadPrefs()

        search.addTextChangedListener(object : TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) {}
            override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) {
                query = s?.toString().orEmpty()
                applyFilter()
            }
            override fun afterTextChanged(s: Editable?) {}
        })
        search.setOnEditorActionListener { _, actionId, _ ->
            if (actionId == EditorInfo.IME_ACTION_SEARCH ||
                actionId == EditorInfo.IME_ACTION_DONE ||
                actionId == EditorInfo.IME_ACTION_GO
            ) {
                launchTopFilteredApp()
            } else {
                false
            }
        }
        search.setOnKeyListener { _, keyCode, event ->
            if (keyCode == KeyEvent.KEYCODE_ENTER &&
                event.action == KeyEvent.ACTION_DOWN && event.repeatCount == 0
            ) {
                launchTopFilteredApp()
            } else {
                false
            }
        }

        buildHomeBoard()
        updateClockWidget()
        val batteryIntent = registerReceiver(batteryReceiver, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        if (batteryIntent != null) updateBatteryWidget(batteryIntent)
        widgetHandler.post(widgetTicker)
        registerPackageEvents()
        loadApps()
    }

    override fun onDestroy() {
        stopSpring()
        stopOverscrollSpring()
        floatingSpring?.cancel()
        pillPressSpring?.cancel()
        widgetHandler.removeCallbacks(homeLongPressRunnable)
        Choreographer.getInstance().removeFrameCallback(wiggleCallback)
        widgetHandler.removeCallbacks(widgetTicker)
        runCatching { unregisterReceiver(batteryReceiver) }
        runCatching { unregisterReceiver(packageReceiver) }
        super.onDestroy()
    }

    override fun onResume() {
        super.onResume()
        updateClockWidget()
        // An app was opened from this launcher: the icon it came from takes the
        // app back, so the return reads as the window shrinking into it.
        settleReturnedApp()
        // Keep UI responsive; don't reload all icons on every resume.
        if (allApps.isNotEmpty()) applyFilter()
    }

    private val widgetHandler = Handler(Looper.getMainLooper())
    private val widgetTicker = object : Runnable {
        override fun run() {
            updateClockWidget()
            widgetHandler.postDelayed(this, 15_000L)
        }
    }

    private val batteryReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent != null) updateBatteryWidget(intent)
        }
    }

    private fun updateClockWidget() {
        val now = Date()
        clockText.text = DateFormat.getTimeInstance(DateFormat.SHORT, Locale.getDefault()).format(now)
        dateText.text = DateFormat.getDateInstance(DateFormat.FULL, Locale.getDefault()).format(now)
        val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val info = runCatching { am.getNextAlarmClock() }.getOrNull()
        alarmText.text = if (info == null) {
            "No alarm"
        } else {
            "Alarm • " + DateFormat.getTimeInstance(DateFormat.SHORT, Locale.getDefault()).format(Date(info.triggerTime))
        }
    }

    private fun updateBatteryWidget(intent: Intent) {
        val level = intent.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
        val scale = intent.getIntExtra(BatteryManager.EXTRA_SCALE, -1)
        val pct = if (level >= 0 && scale > 0) level * 100 / scale else -1
        val status = intent.getIntExtra(BatteryManager.EXTRA_STATUS, -1)
        batteryText.text = when {
            pct < 0 -> "Battery • —"
            status == BatteryManager.BATTERY_STATUS_FULL -> "Full • $pct%"
            status == BatteryManager.BATTERY_STATUS_CHARGING -> "Charging • $pct%"
            else -> "Battery • $pct%"
        }
    }

    private fun loadPrefs() {
        sortMode = runCatching { SortMode.valueOf(prefs.getString("sort_mode", SortMode.RECENT.name)!!) }
            .getOrDefault(SortMode.RECENT)
        hidden = (prefs.getStringSet("hidden", emptySet()) ?: emptySet()).toMutableSet()
        iconSizeDp = prefs.getInt("icon_size_dp", 54).coerceIn(40, 72)
        homeIds.clear()
        val savedHome = prefs.getString("home_apps", "") ?: ""
        if (savedHome.isNotEmpty()) {
            homeIds.addAll(savedHome.split(",").filter { it.isNotEmpty() })
        }
        clockVisible = prefs.getBoolean("clock_visible", true)
        searchPillVisible = prefs.getBoolean("search_pill_visible", true)
        homePositions.clear()
        val savedPositions = prefs.getString("home_positions", "") ?: ""
        if (savedPositions.isNotEmpty()) {
            for (entry in savedPositions.split(";")) {
                val eq = entry.indexOf('=')
                if (eq > 0) {
                    val parts = entry.substring(eq + 1).split(",")
                    val col = parts.getOrNull(0)?.toIntOrNull()
                    val row = parts.getOrNull(1)?.toIntOrNull()
                    if (col != null && row != null) {
                        homePositions[entry.substring(0, eq)] = col to row
                    }
                }
            }
        }
        iconOverrides.clear()
        prefs.getAll().forEach { (k, v) ->
            if (k.startsWith("icon_override_")) {
                val src = v as? String
                if (src != null) iconOverrides[k.substringAfter("icon_override_")] = src
            }
        }
    }

    private fun saveHome() {
        prefs.edit().putString("home_apps", homeIds.joinToString(",")).apply()
    }

    private fun goHomeInstant() {
        // Pressing Home brings this same activity forward; land on Home, not Drawer.
        stopSpring()
        clearSearch()
        if (floatingOverlay != null) dismissFloatingMenu(immediate = true)
        if (editMode) setEditMode(false)
        pageOffsetPx = pageHeightPx.toFloat()
        isHomePage = true
        applyPageOffset()
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        goHomeInstant()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        goHomeInstant()
    }

    private fun applyPageOffset() {
        if (pageHeightPx <= 0) return
        val h = pageHeightPx.toFloat()
        val shown = pageOffsetPx.coerceIn(0f, h)
        drawerPageView.translationY = shown
        // Progress 0 = Home, 1 = Drawer fully open; eased for these effects so
        // they stay in sync with each other while the spring drives the page.
        val p = pagerEase.getInterpolation(1f - shown / h)
        // Home sinks away behind the drawer: it scales 1.00 -> 0.95, drifts up
        // a touch, and fades out completely by p = 0.74 (alpha = 1 - 1.35p),
        // while its rendering blurs 0 -> 24dp behind the scrim layers.
        val shrink = 1f - 0.05f * p
        homePageView.scaleX = shrink
        homePageView.scaleY = shrink
        homePageView.translationY = -0.04f * h * p
        homePageView.alpha = (1f - 1.35f * p).coerceAtLeast(0f)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val blurDp = (24f * p).toInt()
            if (blurDp != lastHomeBlurDp) {
                lastHomeBlurDp = blurDp
                val density = resources.displayMetrics.density
                homePageView.setRenderEffect(
                    if (blurDp <= 0) {
                        null
                    } else {
                        RenderEffect.createBlurEffect(
                            blurDp * density, blurDp * density, Shader.TileMode.CLAMP,
                        )
                    },
                )
            }
        }
        // Scrims deepen with progress: main scrim to 92% (p^1.2), top
        // protective gradient to full over the status-bar + clock area.
        val scrimP = p.pow(1.2f)
        scrimView.alpha = 0.92f * scrimP
        scrimView.visibility = if (p > 0.001f) View.VISIBLE else View.GONE
        topScrimView.alpha = scrimP
        topScrimView.visibility = if (p > 0.001f) View.VISIBLE else View.GONE
    }

    private fun stepSpring(frameTimeNanos: Long) {
        if (!springRunning) return
        if (springLastFrameNs == 0L) springLastFrameNs = frameTimeNanos
        var remaining = ((frameTimeNanos - springLastFrameNs) / 1_000_000_000f).coerceIn(0f, 0.05f)
        springLastFrameNs = frameTimeNanos
        // Semi-implicit Euler in <= 1/240 s substeps: stable for this stiffness.
        while (remaining > 0f) {
            val dt = remaining.coerceAtMost(1f / 240f)
            val accel = -springStiffness * (pageOffsetPx - springTargetPx) -
                springDamping * springVelocityPxPerSec
            springVelocityPxPerSec += accel * dt
            pageOffsetPx += springVelocityPxPerSec * dt
            remaining -= dt
        }
        if (abs(pageOffsetPx - springTargetPx) < 0.5f && abs(springVelocityPxPerSec) < 25f) {
            springRunning = false
            pageOffsetPx = springTargetPx
            springVelocityPxPerSec = 0f
            applyPageOffset()
            return
        }
        applyPageOffset()
        Choreographer.getInstance().postFrameCallback(springCallback)
    }

    private fun stopSpring() {
        springRunning = false
        Choreographer.getInstance().removeFrameCallback(springCallback)
        springLastFrameNs = 0L
    }

    private fun overscrollMaxPx(): Float = 84f * resources.displayMetrics.density

    private fun overscrollEffectivePx(): Float {
        val dMax = overscrollMaxPx()
        return dMax * (1f - exp(-overscrollAlpha * overscrollRawPx / dMax))
    }

    private fun beginOverscrollTouch(ev: MotionEvent) {
        overscrollLastY = ev.y
        overscrollTracker?.recycle()
        overscrollTracker = VelocityTracker.obtain().also { it.addMovement(ev) }
        if (overscrollSpringRunning) {
            // Grab the bounce mid-flight: convert the current visual
            // displacement back into raw pull so the drag continues
            // from exactly where the grid is.
            stopOverscrollSpring()
            val dMax = overscrollMaxPx()
            val frac = (overscrollValuePx / dMax).coerceIn(0f, 0.95f)
            overscrollRawPx = if (frac <= 0f) 0f else (-dMax / overscrollAlpha) * ln(1f - frac)
            overscrollActive = overscrollValuePx > 0.5f
            if (overscrollActive) {
                applyOverscrollAmount(overscrollValuePx)
            } else {
                resetOverscrollItems()
            }
        } else {
            overscrollRawPx = 0f
            overscrollActive = false
        }
    }

    private fun onDrawerGridTouch(ev: MotionEvent): Boolean {
        when (ev.actionMasked) {
            MotionEvent.ACTION_DOWN -> beginOverscrollTouch(ev)
            MotionEvent.ACTION_MOVE -> {
                // The first touch usually lands on a tile; the grid only sees
                // events once it intercepts the scroll, so begin there too.
                if (overscrollTracker == null) {
                    beginOverscrollTouch(ev)
                    return false
                }
                overscrollTracker?.addMovement(ev)
                val dy = ev.y - overscrollLastY
                overscrollLastY = ev.y
                if (!appsView.canScrollVertically(1) && dy < 0f) {
                    // At the bottom edge, further upward travel becomes pull.
                    overscrollRawPx += -dy
                    overscrollActive = true
                    applyOverscrollAmount(overscrollEffectivePx())
                } else if (overscrollActive && dy > 0f) {
                    overscrollRawPx = (overscrollRawPx - dy).coerceAtLeast(0f)
                    if (overscrollRawPx == 0f) {
                        overscrollActive = false
                        resetOverscrollItems()
                    } else {
                        applyOverscrollAmount(overscrollEffectivePx())
                    }
                }
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                if (overscrollActive) {
                    overscrollTracker?.computeCurrentVelocity(1000)
                    val vy = overscrollTracker?.yVelocity ?: 0f
                    // Finger velocity mapped into displacement space: the
                    // derivative of d_eff at the current raw pull.
                    val dMax = overscrollMaxPx()
                    val derivative = overscrollAlpha * exp(-overscrollAlpha * overscrollRawPx / dMax)
                    overscrollValuePx = overscrollEffectivePx()
                    overscrollRawPx = 0f
                    overscrollActive = false
                    startOverscrollBounce((-vy * derivative).coerceIn(-4000f, 4000f))
                }
                overscrollTracker?.recycle()
                overscrollTracker = null
            }
        }
        return false
    }

    private fun applyOverscrollAmount(amountPx: Float) {
        val dMax = overscrollMaxPx()
        val norm = (amountPx / dMax).coerceIn(0f, 1f)
        val stretch = 0.10f * norm.pow(0.85f)
        val tops = (0 until appsView.childCount)
            .map { appsView.getChildAt(it).top }
            .distinct()
            .sortedDescending()
        for (i in 0 until appsView.childCount) {
            val child = appsView.getChildAt(i)
            val r = tops.indexOf(child.top).coerceAtLeast(0)
            val w = exp(-0.65f * r)
            child.translationY = -amountPx * w
            child.pivotY = 0f
            child.scaleY = 1f + stretch * w
        }
    }

    private fun resetOverscrollItems() {
        for (i in 0 until appsView.childCount) {
            val child = appsView.getChildAt(i)
            child.translationY = 0f
            child.scaleY = 1f
        }
    }

    private fun startOverscrollBounce(initialVelocityPxPerSec: Float) {
        stopOverscrollSpring()
        overscrollVelocityPxPerSec = initialVelocityPxPerSec
        if (abs(overscrollValuePx) < 0.5f && abs(overscrollVelocityPxPerSec) < 1f) {
            overscrollValuePx = 0f
            resetOverscrollItems()
            return
        }
        overscrollSpringRunning = true
        overscrollLastFrameNs = 0L
        Choreographer.getInstance().postFrameCallback(overscrollCallback)
    }

    private fun stopOverscrollSpring() {
        overscrollSpringRunning = false
        Choreographer.getInstance().removeFrameCallback(overscrollCallback)
        overscrollLastFrameNs = 0L
    }

    private fun stepOverscrollSpring(frameTimeNanos: Long) {
        if (!overscrollSpringRunning) return
        if (overscrollLastFrameNs == 0L) overscrollLastFrameNs = frameTimeNanos
        var remaining = ((frameTimeNanos - overscrollLastFrameNs) / 1_000_000_000f).coerceIn(0f, 0.05f)
        overscrollLastFrameNs = frameTimeNanos
        while (remaining > 0f) {
            val dt = remaining.coerceAtMost(1f / 240f)
            val accel = -springStiffness * overscrollValuePx -
                springDamping * overscrollVelocityPxPerSec
            overscrollVelocityPxPerSec += accel * dt
            overscrollValuePx += overscrollVelocityPxPerSec * dt
            remaining -= dt
        }
        if (abs(overscrollValuePx) < 0.5f && abs(overscrollVelocityPxPerSec) < 25f) {
            overscrollSpringRunning = false
            overscrollValuePx = 0f
            overscrollVelocityPxPerSec = 0f
            resetOverscrollItems()
            return
        }
        applyOverscrollAmount(overscrollValuePx)
        Choreographer.getInstance().postFrameCallback(overscrollCallback)
    }

    private fun cancelHomeLongPress() {
        if (homeLongPressPending) {
            homeLongPressPending = false
            widgetHandler.removeCallbacks(homeLongPressRunnable)
        }
    }

    private fun snapDrawerOpen(open: Boolean, initialVelocityPxPerSec: Float = 0f) {
        stopSpring()
        if (!open) clearSearch()
        springTargetPx = if (open) 0f else pageHeightPx.toFloat()
        isHomePage = !open
        springVelocityPxPerSec = initialVelocityPxPerSec
        if (abs(pageOffsetPx - springTargetPx) < 0.5f && abs(springVelocityPxPerSec) < 1f) {
            pageOffsetPx = springTargetPx
            springVelocityPxPerSec = 0f
            applyPageOffset()
            return
        }
        springRunning = true
        springLastFrameNs = 0L
        Choreographer.getInstance().postFrameCallback(springCallback)
    }

    override fun dispatchTouchEvent(ev: MotionEvent): Boolean {
        when (ev.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                // Grab the page mid-flight; its velocity lives on in the spring
                // state until the finger's own velocity takes over on release.
                stopSpring()
                velocityTracker?.recycle()
                velocityTracker = VelocityTracker.obtain().also { it.addMovement(ev) }
                downX = ev.x
                downY = ev.y
                startOffsetPx = pageOffsetPx
                draggingPage = false
                draggingDownForNotifications = false
                childCancelled = false
                canCloseDrawer = startOffsetPx < pageHeightPx * 0.5f && !appsView.canScrollVertically(-1)
                cancelHomeLongPress()
                if (isHomePage && !editMode && pageOffsetPx > pageHeightPx * 0.5f) {
                    homeLongPressPending = true
                    widgetHandler.postDelayed(homeLongPressRunnable, 450L)
                }
            }
            MotionEvent.ACTION_MOVE -> {
                velocityTracker?.addMovement(ev)
                val dx = ev.x - downX
                val dy = ev.y - downY
                if (homeLongPressPending && (abs(dx) > touchSlopPx * 2 || abs(dy) > touchSlopPx * 2)) {
                    cancelHomeLongPress()
                }
                if (floatingOverlay != null && (abs(dx) > touchSlopPx * 2 || abs(dy) > touchSlopPx * 2)) {
                    dismissFloatingMenu(immediate = true)
                }
                if (editMode && startOffsetPx > pageHeightPx * 0.5f) {
                    // While editing Home, touches belong to the board, not the pager.
                    return super.dispatchTouchEvent(ev)
                }
                if (!draggingPage && !draggingDownForNotifications &&
                    abs(dy) > touchSlopPx && abs(dy) > abs(dx) * 1.4f
                ) {
                    if (startOffsetPx > pageHeightPx * 0.5f) {
                        // On Home: up opens Drawer, down is for notifications.
                        if (dy < 0) draggingPage = true else draggingDownForNotifications = true
                    } else if (dy > 0 && canCloseDrawer) {
                        draggingPage = true
                    }
                    if ((draggingPage || draggingDownForNotifications) && !childCancelled) {
                        childCancelled = true
                        val cancel = MotionEvent.obtain(ev.downTime, ev.eventTime, MotionEvent.ACTION_CANCEL, ev.x, ev.y, ev.metaState)
                        super.dispatchTouchEvent(cancel)
                        cancel.recycle()
                    }
                }
                if (draggingPage) {
                    pageOffsetPx = (startOffsetPx + dy).coerceIn(0f, pageHeightPx.toFloat())
                    applyPageOffset()
                    return true
                }
                if (draggingDownForNotifications) {
                    return true
                }
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                cancelHomeLongPress()
                velocityTracker?.computeCurrentVelocity(1000)
                val vy = velocityTracker?.yVelocity ?: 0f
                if (draggingPage) {
                    draggingPage = false
                    val open = when {
                        vy < -700f -> true
                        vy > 700f -> false
                        else -> pageOffsetPx < pageHeightPx * 0.5f
                    }
                    snapDrawerOpen(open, vy)
                    velocityTracker?.recycle()
                    velocityTracker = null
                    return true
                }
                if (draggingDownForNotifications) {
                    draggingDownForNotifications = false
                    if (ev.actionMasked == MotionEvent.ACTION_UP) {
                        val minDownPx = 48 * resources.displayMetrics.density
                        if (ev.y - downY > minDownPx) expandNotifications()
                    }
                    velocityTracker?.recycle()
                    velocityTracker = null
                    return true
                }
                velocityTracker?.recycle()
                velocityTracker = null
            }
        }
        return super.dispatchTouchEvent(ev)
    }

    private fun expandNotifications() {
        // Best effort: hidden StatusBarManager API is blocked on some Android versions.
        // When this app is the default Home app, a down swipe from the status bar is
        // handled by SystemUI anyway.
        runCatching {
            val sbm = getSystemService("statusbar") ?: return
            val method = sbm.javaClass.getMethod("expandNotificationsPanel")
            method.isAccessible = true
            method.invoke(sbm)
        }
    }

    private fun settleReturnedApp() {
        val pkg = lastLaunchedId ?: return
        lastLaunchedId = null
        // Settle whichever copy of the icon is on screen.
        val homeTile = homeBoardItems.firstOrNull { it.kind == BoardKind.ICON && it.id == pkg }?.view
        val tile = if (isHomePage) {
            homeTile ?: findTile(appsView, pkg)
        } else {
            findTile(appsView, pkg) ?: homeTile
        } ?: return
        tile.animate().cancel()
        tile.scaleX = 1.22f
        tile.scaleY = 1.22f
        tile.animate().scaleX(1f).scaleY(1f).setDuration(400L)
            .setInterpolator(pagerEase)
            .start()
    }

    private fun findTile(view: RecyclerView, pkg: String): View? {
        for (i in 0 until view.childCount) {
            val child = view.getChildAt(i)
            val holder = view.getChildViewHolder(child)
            if (holder is AppVH && holder.appId == pkg) return child
        }
        return null
    }

    private fun setEditMode(on: Boolean) {
        if (editMode == on) return
        editMode = on
        if (on) {
            wiggleStartNs = 0L
            Choreographer.getInstance().postFrameCallback(wiggleCallback)
            Toast.makeText(this, "Editing icons — Back or Done editing to finish", Toast.LENGTH_SHORT).show()
        } else {
            Choreographer.getInstance().removeFrameCallback(wiggleCallback)
            wiggleStartNs = 0L
            for (rv in listOf(appsView)) {
                for (i in 0 until rv.childCount) rv.getChildAt(i).rotation = 0f
            }
            for (item in homeBoardItems) item.view.rotation = 0f
        }
        updateBoardEditAffordances()
    }

    private fun updateWiggle(frameTimeNanos: Long) {
        if (!editMode) return
        if (wiggleStartNs == 0L) wiggleStartNs = frameTimeNanos
        val t = (frameTimeNanos - wiggleStartNs) / 1_000_000_000f
        val amplitudeDeg = 2f
        val omega = (2.0 * PI * 3.75).toFloat()
        for (rv in listOf(appsView)) {
            for (i in 0 until rv.childCount) {
                val child = rv.getChildAt(i)
                val holder = rv.getChildViewHolder(child) as? AppVH ?: continue
                child.rotation = amplitudeDeg * sin(omega * t + holder.wigglePhase)
            }
        }
        for (item in homeBoardItems) {
            item.view.rotation = amplitudeDeg * sin(omega * t + phaseForId(item.id))
        }
        Choreographer.getInstance().postFrameCallback(wiggleCallback)
    }

    private fun refreshHome() {
        val byId = allApps.associateBy { it.id }
        if (allApps.isNotEmpty()) {
            val before = homeIds.size
            homeIds.retainAll(byId.keys)
            if (homeIds.size != before) saveHome()
        }
        refreshBoardIcons()
    }

    private fun addToHome(app: AppEntry) {
        if (homeIds.contains(app.id)) {
            Toast.makeText(this, "Already on Home", Toast.LENGTH_SHORT).show()
            return
        }
        if (homeIds.size >= 24) {
            Toast.makeText(this, "Home is full (4×6)", Toast.LENGTH_SHORT).show()
            return
        }
        homeIds.add(app.id)
        saveHome()
        refreshHome()
        Toast.makeText(this, "Added to Home", Toast.LENGTH_SHORT).show()
    }

    private fun removeFromHome(app: AppEntry) {
        homeIds.remove(app.id)
        saveHome()
        refreshHome()
    }


    private fun saveHidden() {
        prefs.edit().putStringSet("hidden", hidden.toSet()).apply()
    }

    private val iconCache = HashMap<String, Drawable>()

    private val packageReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            val action = intent?.action ?: return
            val pkg = intent.data?.schemeSpecificPart ?: return
            when (action) {
                Intent.ACTION_PACKAGE_ADDED,
                Intent.ACTION_PACKAGE_REMOVED,
                Intent.ACTION_PACKAGE_CHANGED,
                Intent.ACTION_PACKAGE_REPLACED -> {
                    // A changed or updated package may have a new icon and label.
                    iconCache.remove(pkg)
                    if (action == Intent.ACTION_PACKAGE_REMOVED && !intent.getBooleanExtra(Intent.EXTRA_REPLACING, false)) {
                        hidden.remove(pkg)
                        saveHidden()
                        homeIds.remove(pkg)
                        saveHome()
                    }
                    loadApps()
                }
            }
        }
    }

    private fun registerPackageEvents() {
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_PACKAGE_ADDED)
            addAction(Intent.ACTION_PACKAGE_REMOVED)
            addAction(Intent.ACTION_PACKAGE_CHANGED)
            addAction(Intent.ACTION_PACKAGE_REPLACED)
            addDataScheme("package")
        }
        registerReceiver(packageReceiver, filter)
    }

    private fun resolveIcon(pkg: String): Drawable {
        val source = iconOverrides[pkg] ?: pkg
        if (iconCache[source] == null) {
            iconCache[source] = runCatching {
                val i = packageManager.getLaunchIntentForPackage(source)
                if (i != null) packageManager.getActivityIcon(i) else packageManager.getApplicationIcon(source)
            }.getOrNull() ?: packageManager.defaultActivityIcon
        }
        return iconCache[source]!!
    }

    private fun loadApps() {
        Thread {
            val pm = packageManager
            val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
            val resolved = pm.queryIntentActivities(intent, 0)
            val seen = HashSet<String>()
            val list = mutableListOf<AppEntry>()
            val defaultIcon = pm.defaultActivityIcon
            for (ri in resolved) {
                val ai = ri.activityInfo ?: continue
                val pkg = ai.packageName ?: continue
                if (!seen.add(pkg)) continue
                if (pkg == packageName) continue
                val label = ai.loadLabel(pm)?.toString()?.ifBlank { pkg } ?: pkg
                val icon = resolveIcon(pkg)
                val pi = runCatching { pm.getPackageInfo(pkg, 0) }.getOrNull()
                val installTime = pi?.firstInstallTime ?: 0L
                val updateTime = pi?.lastUpdateTime ?: 0L
                val lastOpened = prefs.getLong("last_opened_$pkg", 0L)
                list.add(AppEntry(pkg, label, icon, installTime, updateTime, lastOpened))
            }
            runOnUiThread {
                allApps.clear()
                allApps.addAll(list)
                applyFilter()
                refreshHome()
                appsView.scheduleLayoutAnimation()
                loadIconsAsync()
            }
        }.start()
    }

    private fun loadIconsAsync() {
        val pm = packageManager
        val missing = allApps.filter { iconCache[it.id] == null }.map { it.id }
        if (missing.isEmpty()) return
        Thread {
            var changed = false
            for (pkg in missing) {
                val icon = resolveIcon(pkg)
                iconCache[pkg] = icon
                val idx = allApps.indexOfFirst { it.id == pkg }
                if (idx >= 0) {
                    val old = allApps[idx]
                    allApps[idx] = old.copy(icon = icon)
                    changed = true
                }
            }
            if (changed) {
                runOnUiThread {
                    applyFilter()
                    refreshHome()
                }
            }
        }.start()
    }

    private fun applyFilter() {
        val q = query.trim().lowercase(Locale.getDefault())
        val filtered = allApps.filter { app ->
            !hidden.contains(app.id) && (q.isEmpty() || app.name.lowercase(Locale.getDefault()).contains(q) || app.id.lowercase(Locale.getDefault()).contains(q))
        }.sortedWith(
            when (sortMode) {
                SortMode.RECENT -> compareByDescending<AppEntry> { it.lastOpened }
                    .thenByDescending { it.updateTime }
                    .thenByDescending { it.installTime }
                    .thenBy { it.name.lowercase(Locale.getDefault()) }
                SortMode.NAME -> compareBy { it.name.lowercase(Locale.getDefault()) }
            }
        )
        currentFilteredApps = filtered
        appAdapter.submit(filtered)
    }

    private fun launchApp(app: AppEntry, source: View? = null) {
        val intent = packageManager.getLaunchIntentForPackage(app.id) ?: return
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        val now = System.currentTimeMillis()
        app.lastOpened = now
        prefs.edit().putLong("last_opened_${app.id}", now).apply()
        lastLaunchedId = app.id
        // Zoom the opened app out of the icon that was tapped. The system owns
        // the return animation, so the icon is settled again in onResume.
        val options = source?.let { view ->
            runCatching {
                ActivityOptions.makeScaleUpAnimation(view, 0, 0, view.width, view.height).toBundle()
            }.getOrNull()
        }
        if (options != null) startActivity(intent, options) else startActivity(intent)
    }

    private fun showAppMenu(app: AppEntry) {
        val onHome = homeIds.contains(app.id)
        val items = if (onHome) {
            arrayOf("App info", "Remove from Home", "Hide", "Uninstall", "Change icon")
        } else {
            arrayOf("App info", "Add to Home", "Hide", "Uninstall", "Change icon")
        }
        AlertDialog.Builder(this)
            .setTitle(app.name)
            .setItems(items) { _, which ->
                when (which) {
                    0 -> openAppInfo(app.id)
                    1 -> if (onHome) removeFromHome(app) else addToHome(app)
                    2 -> hideApp(app)
                    3 -> uninstallApp(app.id)
                    4 -> showIconPicker(app)
                }
            }
            .show()
    }

    private fun showIconPicker(app: AppEntry) {
        val candidates = allApps.filter { it.id != app.id }.toMutableList()
        candidates.add(0, app)
        AlertDialog.Builder(this)
            .setTitle("Icon from")
            .setItems(candidates.map { it.name }.toTypedArray()) { _, which ->
                val src = candidates[which]
                if (src.id != app.id) {
                    prefs.edit().putString("icon_override_${app.id}", src.id).apply()
                    iconOverrides[app.id] = src.id
                } else {
                    prefs.edit().remove("icon_override_${app.id}").apply()
                    iconOverrides.remove(app.id)
                }
                loadApps()
                Toast.makeText(this, "Icon set", Toast.LENGTH_SHORT).show()
            }
            .setNegativeButton("Cancel", null)
            .show()
    }

    /**
     * The shared One UI panel look: a rounded card filled with the theme
     * surface at 88% opacity and a 1dp hairline border at 15% grey.
     */
    private fun oneUiPanelBackground(cornerRadiusDp: Float): GradientDrawable {
        val density = resources.displayMetrics.density
        val surface = resolveThemeColor(com.google.android.material.R.attr.colorSurface)
        return GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = cornerRadiusDp * density
            setColor(Color.argb(224, Color.red(surface), Color.green(surface), Color.blue(surface)))
            setStroke(maxOf(1, density.toInt()), Color.argb(38, 128, 128, 128))
        }
    }

    private fun resolveThemeColor(attr: Int): Int {
        val tv = TypedValue()
        theme.resolveAttribute(attr, tv, true)
        return tv.data
    }

    private fun clearSearch() {
        if (search.text.isNotEmpty()) search.setText("")
        search.clearFocus()
        val imm = getSystemService(INPUT_METHOD_SERVICE) as? InputMethodManager
        imm?.hideSoftInputFromWindow(search.windowToken, 0)
    }

    private fun launchTopFilteredApp(): Boolean {
        val app = currentFilteredApps.firstOrNull() ?: return false
        val iconView = findTile(appsView, app.id)?.findViewById<View>(R.id.icon)
        launchApp(app, iconView)
        return true
    }

    private fun toggleSort() {
        sortMode = if (sortMode == SortMode.RECENT) SortMode.NAME else SortMode.RECENT
        prefs.edit().putString("sort_mode", sortMode.name).apply()
        applyFilter()
    }

    private fun setPillInk(alpha: Int) {
        val bar = homeSearchPillBar ?: return
        bar.foreground = if (alpha <= 0) {
            null
        } else {
            ShapeDrawable().apply { paint.color = Color.argb(alpha, 0, 0, 0) }
        }
    }

    private fun openDrawerAndSearch() {
        snapDrawerOpen(true)
        drawerPageView.postDelayed({
            search.requestFocus()
            val imm = getSystemService(INPUT_METHOD_SERVICE) as? InputMethodManager
            imm?.showSoftInput(search, InputMethodManager.SHOW_IMPLICIT)
        }, 380L)
    }

    private fun onHomeLongPress() {
        homeLongPressPending = false
        if (!isHomePage || floatingOverlay != null) return
        val x = downX
        val y = downY
        val pillRect = Rect()
        if (homeSearchPill.getGlobalVisibleRect(pillRect) && pillRect.contains(x.toInt(), y.toInt())) {
            return
        }
        for (item in homeBoardItems) {
            val rect = Rect()
            if (item.view.getGlobalVisibleRect(rect) && rect.contains(x.toInt(), y.toInt())) {
                val app = item.app
                if (item.kind == BoardKind.ICON && app != null) {
                    showFloatingMenu(rect.centerX().toFloat(), rect.bottom.toFloat(), app.name, homeIconItems(app))
                    return
                }
                break
            }
        }
        showFloatingMenu(x, y, "Settings", homeSettingsItems())
    }

    private fun homeIconItems(app: AppEntry): List<Pair<String, () -> Unit>> {
        val iconView = homeBoardItems.firstOrNull { it.kind == BoardKind.ICON && it.id == app.id }
            ?.view?.findViewById<View>(R.id.icon)
        return listOf(
            "Open" to { launchApp(app, iconView) },
            "App info" to { openAppInfo(app.id) },
            "Remove from Home" to { removeFromHome(app) },
            "Change icon" to { showIconPicker(app) },
            "Uninstall" to { uninstallApp(app.id) },
        )
    }

    private fun homeSettingsItems(): List<Pair<String, () -> Unit>> {
        val hiddenLabel = if (hidden.isNotEmpty()) "Hidden apps (${hidden.size})" else "Hidden apps"
        val items = mutableListOf<Pair<String, () -> Unit>>(
            (if (isDefaultHome()) "Home app \u2713" else "Set as Home") to { requestDefaultHome() },
            (if (sortMode == SortMode.RECENT) "Sort: Recent" else "Sort: A-Z") to { toggleSort() },
            "Icon size" to { showIconSizeDialog() },
            (if (editMode) "Done editing" else "Edit mode") to { setEditMode(!editMode) },
            hiddenLabel to { showHiddenApps() },
        )
        if (!clockVisible) {
            items.add("Show clock widget" to {
                clockVisible = true
                prefs.edit().putBoolean("clock_visible", true).apply()
                buildHomeBoard()
            })
        }
        if (!searchPillVisible) {
            items.add("Show search bar" to {
                searchPillVisible = true
                prefs.edit().putBoolean("search_pill_visible", true).apply()
                buildHomeBoard()
            })
        }
        items.add("Refresh apps" to { loadApps() })
        items.add("Backup apps" to { createBackup() })
        items.add("Restore apps" to { restoreBackup() })
        return items
    }

    /**
     * One UI-style floating panel: a 24dp-radius rounded card (~54% of the
     * screen wide, safe 18dp margins) with an 88%-opaque surface fill and a
     * 1dp hairline border, anchored 10dp from the touch/icon with auto-flip.
     * It pops in from the anchor point (scale 0.82 -> 1.00, alpha 0 -> 1) on a
     * damped spring (zeta 0.82) while the home page shrinks to 0.93 behind it.
     */
    private fun showFloatingMenu(
        anchorX: Float,
        anchorY: Float,
        title: String?,
        items: List<Pair<String, () -> Unit>>,
    ) {
        if (floatingOverlay != null) dismissFloatingMenu(immediate = true)
        val root = findViewById<FrameLayout>(R.id.rootFrame)
        val density = resources.displayMetrics.density
        val dp = { v: Float -> (v * density).toInt() }

        val overlay = FrameLayout(this).apply {
            setBackgroundColor(Color.argb(30, 0, 0, 0))
            isClickable = true
            setOnClickListener { dismissFloatingMenu() }
        }

        val panel = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = oneUiPanelBackground(24f)
            setPadding(dp(18f), dp(12f), dp(18f), dp(12f))
        }
        if (title != null) {
            val titleView = TextView(this).apply {
                text = title
                textSize = 13f
                setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurfaceVariant))
                setPadding(dp(4f), 0, 0, dp(6f))
            }
            panel.addView(titleView)
        }
        val rowTextColor = resolveThemeColor(com.google.android.material.R.attr.colorOnSurface)
        items.forEachIndexed { index, (label, action) ->
            if (index > 0) {
                val divider = View(this).apply { setBackgroundColor(Color.argb(26, 128, 128, 128)) }
                val dlp = LinearLayout.LayoutParams(
                    android.view.ViewGroup.LayoutParams.MATCH_PARENT, dp(1f),
                )
                dlp.leftMargin = dp(4f)
                dlp.rightMargin = dp(4f)
                divider.layoutParams = dlp
                panel.addView(divider)
            }
            val row = TextView(this).apply {
                text = label
                textSize = 15f
                setTextColor(rowTextColor)
                gravity = Gravity.CENTER_VERTICAL
                setPadding(dp(4f), 0, 0, 0)
                setOnClickListener {
                    dismissFloatingMenu()
                    action()
                }
            }
            row.layoutParams = LinearLayout.LayoutParams(
                android.view.ViewGroup.LayoutParams.MATCH_PARENT, dp(46f),
            )
            panel.addView(row)
        }

        val screenW = if (root.width > 0) root.width else resources.displayMetrics.widthPixels
        val screenH = if (root.height > 0) root.height else resources.displayMetrics.heightPixels
        val panelWidth = (screenW * 0.54f).toInt()
        panel.measure(
            View.MeasureSpec.makeMeasureSpec(panelWidth, View.MeasureSpec.EXACTLY),
            View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED),
        )
        val panelHeight = panel.measuredHeight
        val margin = dp(18f)
        val offset = dp(10f)
        val left = (anchorX - panelWidth / 2f)
            .coerceIn(margin.toFloat(), maxOf(margin.toFloat(), (screenW - panelWidth - margin).toFloat()))
        var flipped = false
        var top = anchorY + offset
        if (top + panelHeight > screenH - margin) {
            flipped = true
            top = anchorY - panelHeight - offset
        }
        top = top.coerceIn(margin.toFloat(), maxOf(margin.toFloat(), (screenH - panelHeight - margin).toFloat()))

        val lp = FrameLayout.LayoutParams(panelWidth, android.view.ViewGroup.LayoutParams.WRAP_CONTENT)
        lp.leftMargin = left.toInt()
        lp.topMargin = top.toInt()
        overlay.addView(panel, lp)
        root.addView(
            overlay,
            FrameLayout.LayoutParams(
                android.view.ViewGroup.LayoutParams.MATCH_PARENT,
                android.view.ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )
        floatingOverlay = overlay
        floatingPanel = panel

        // Spring originates at the touch/icon anchor nearest the panel edge.
        panel.pivotX = (anchorX - left).coerceIn(0f, panelWidth.toFloat())
        panel.pivotY = if (flipped) panelHeight.toFloat() else 0f
        panel.scaleX = 0.82f
        panel.scaleY = 0.82f
        panel.alpha = 0f
        val spring = FloatSpring(panel.scaleX, 1f, 1000f, 0.82f) { v ->
            panel.scaleX = v
            panel.scaleY = v
            val pr = ((v - 0.82f) / 0.18f).coerceIn(0f, 1f)
            panel.alpha = pr
            val hs = 1f - 0.07f * pr
            homePageView.scaleX = hs
            homePageView.scaleY = hs
        }
        floatingSpring = spring
        spring.start()
    }

    private fun dismissFloatingMenu(immediate: Boolean = false) {
        val overlay = floatingOverlay ?: return
        floatingSpring?.cancel()
        floatingSpring = null
        overlay.setOnClickListener(null)
        val panel = floatingPanel

        fun finish() {
            (overlay.parent as? android.view.ViewGroup)?.removeView(overlay)
            if (floatingOverlay === overlay) {
                floatingOverlay = null
                floatingPanel = null
            }
            applyPageOffset()
        }

        if (immediate || panel == null) {
            finish()
            return
        }
        val spring = FloatSpring(panel.scaleX, 0.82f, 1000f, 0.82f) { v ->
            panel.scaleX = v
            panel.scaleY = v
            val pr = ((v - 0.82f) / 0.18f).coerceIn(0f, 1f)
            panel.alpha = pr
            val hs = 1f - 0.07f * pr
            homePageView.scaleX = hs
            homePageView.scaleY = hs
        }
        spring.onSettled = { finish() }
        floatingSpring = spring
        spring.start()
    }

    // ------------------------------------------------------------------
    // Home board: a 4 x 9 grid (16dp side margins, 8dp gaps) holding the
    // clock widget (4x2), pinned icons (1x1) and the search pill (4x1).
    // In edit mode everything can be dragged between cells, snapped with a
    // preview, pushed aside on overlap, or removed via its corner badge.
    // ------------------------------------------------------------------

    private fun phaseForId(id: String): Float =
        ((id.hashCode() and 0xFFFF).toFloat() / 65535f) * (2f * PI.toFloat())

    private fun statusTopPx(): Int {
        val bars = ViewCompat.getRootWindowInsets(homeBoard)
            ?.getInsets(WindowInsetsCompat.Type.statusBars())
        return bars?.top ?: (24f * resources.displayMetrics.density).toInt()
    }

    private fun boardMetrics(): BoardMetrics {
        val density = resources.displayMetrics.density
        val w = homeBoard.width.coerceAtLeast(1).toFloat()
        val h = homeBoard.height.coerceAtLeast(1).toFloat()
        val mx = 16f * density
        val gap = 8f * density
        val top = statusTopPx() + 12f * density
        val bottom = 16f * density
        val cellW = (w - 2f * mx - 3f * gap) / 4f
        val cellH = (h - top - bottom - 8f * gap) / 9f
        return BoardMetrics(cellW, cellH, mx, top, gap)
    }

    private fun snapRect(m: BoardMetrics, col: Int, row: Int, spanX: Int, spanY: Int): RectF {
        val left = m.marginLeft + col * (m.cellW + m.gap)
        val top = m.marginTop + row * (m.cellH + m.gap)
        val width = spanX * m.cellW + (spanX - 1) * m.gap
        val height = spanY * m.cellH + (spanY - 1) * m.gap
        return RectF(left, top, left + width, top + height)
    }

    private fun rectsOverlap(
        c1: Int, r1: Int, sx1: Int, sy1: Int,
        c2: Int, r2: Int, sx2: Int, sy2: Int,
    ): Boolean = c1 < c2 + sx2 && c1 + sx1 > c2 && r1 < r2 + sy2 && r1 + sy1 > r2

    private fun findFreeCellScan(
        spanX: Int, spanY: Int,
        placed: List<PlacedBoardItem>, excludeId: String?,
        fromBottom: Boolean,
    ): Pair<Int, Int>? {
        val rows = if (fromBottom) (9 - spanY downTo 0) else (0..9 - spanY)
        for (row in rows) {
            for (col in 0..4 - spanX) {
                val hit = placed.any {
                    it.id != excludeId && rectsOverlap(col, row, spanX, spanY, it.col, it.row, it.spanX, it.spanY)
                }
                if (!hit) return col to row
            }
        }
        return null
    }

    private fun findNearestFreeCell(
        spanX: Int, spanY: Int,
        placed: List<PlacedBoardItem>, excludeId: String?,
        originCol: Int, originRow: Int,
    ): Pair<Int, Int>? {
        val candidates = mutableListOf<Pair<Int, Int>>()
        for (row in 0..9 - spanY) {
            for (col in 0..4 - spanX) {
                candidates.add(col to row)
            }
        }
        candidates.sortWith(
            compareBy(
                { kotlin.math.abs(it.first - originCol) + kotlin.math.abs(it.second - originRow) },
                { it.second },
                { it.first },
            ),
        )
        for ((col, row) in candidates) {
            val hit = placed.any {
                it.id != excludeId && rectsOverlap(col, row, spanX, spanY, it.col, it.row, it.spanX, it.spanY)
            }
            if (!hit) return col to row
        }
        return null
    }

    private fun resolveBoardPlacements(): List<PlacedBoardItem> {
        val placed = mutableListOf<PlacedBoardItem>()
        fun claim(id: String, kind: BoardKind, sx: Int, sy: Int, app: AppEntry?, fromBottom: Boolean) {
            val saved = homePositions[id]
            val pos = if (saved != null &&
                saved.first in 0..4 - sx && saved.second in 0..9 - sy &&
                placed.none { rectsOverlap(saved.first, saved.second, sx, sy, it.col, it.row, it.spanX, it.spanY) }
            ) {
                saved
            } else {
                findFreeCellScan(sx, sy, placed, null, fromBottom)
            } ?: return
            placed.add(PlacedBoardItem(id, kind, sx, sy, pos.first, pos.second, app))
        }
        if (clockVisible) claim("clock", BoardKind.CLOCK, 4, 2, null, false)
        if (searchPillVisible) claim("pill", BoardKind.PILL, 4, 1, null, true)
        val byId = allApps.associateBy { it.id }
        for (pkg in homeIds) {
            val app = byId[pkg] ?: continue
            claim(pkg, BoardKind.ICON, 1, 1, app, true)
        }
        for (item in placed) homePositions[item.id] = item.col to item.row
        saveHomePositions()
        return placed
    }

    private fun saveHomePositions() {
        val text = homePositions.entries.joinToString(";") { (id, pos) -> "$id=${pos.first},${pos.second}" }
        prefs.edit().putString("home_positions", text).apply()
    }

    private fun buildHomeBoard() {
        homeBoard.removeAllViews()
        homeBoardItems.clear()
        gridIndicatorView = GridIndicatorView(this).apply {
            visibility = if (editMode) View.VISIBLE else View.GONE
        }
        homeBoard.addView(
            gridIndicatorView,
            FrameLayout.LayoutParams(
                android.view.ViewGroup.LayoutParams.MATCH_PARENT,
                android.view.ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )
        snapPreviewView = makeSnapPreview()
        homeBoard.addView(
            snapPreviewView,
            FrameLayout.LayoutParams(0, 0),
        )
        if (!boardLayoutHooked) {
            boardLayoutHooked = true
            homeBoard.addOnLayoutChangeListener { _, _, _, _, _, _, _, _, _ ->
                if (boardDragItem == null) layoutBoardItems(false)
            }
        }
        for (spec in resolveBoardPlacements()) addBoardElement(spec)
        layoutBoardItems(false)
        updateBoardEditAffordances()
    }

    private fun makeSnapPreview(): View {
        val strokeColor = resolveThemeColor(com.google.android.material.R.attr.colorPrimary)
        val bg = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = 16f * resources.displayMetrics.density
            setColor(Color.argb(31, Color.red(strokeColor), Color.green(strokeColor), Color.blue(strokeColor)))
            setStroke(
                maxOf(1, resources.displayMetrics.density.toInt()),
                Color.argb(115, Color.red(strokeColor), Color.green(strokeColor), Color.blue(strokeColor)),
            )
        }
        return View(this).apply {
            background = bg
            visibility = View.GONE
            isClickable = false
            isFocusable = false
        }
    }

    private fun addBoardElement(spec: PlacedBoardItem) {
        val view: View = when (spec.kind) {
            BoardKind.CLOCK -> {
                if (clockWidgetView == null) {
                    val inflated = LayoutInflater.from(this).inflate(R.layout.widget_clock, homeBoard, false)
                    clockText = inflated.findViewById(R.id.clockText)
                    dateText = inflated.findViewById(R.id.dateText)
                    alarmText = inflated.findViewById(R.id.alarmText)
                    batteryText = inflated.findViewById(R.id.batteryText)
                    clockWidgetView = inflated
                }
                clockWidgetView!!
            }
            BoardKind.PILL -> {
                if (!::homeSearchPill.isInitialized) {
                    val inflated = LayoutInflater.from(this).inflate(R.layout.widget_search_pill, homeBoard, false)
                    homeSearchPill = inflated
                    homeSearchPillBar = inflated.findViewById(R.id.pillBar)
                    homeSearchPillBar?.outlineProvider = object : ViewOutlineProvider() {
                        override fun getOutline(view: View, outline: Outline) {
                            val r = 28f * resources.displayMetrics.density
                            outline.setRoundRect(0, 0, view.width, view.height, r)
                        }
                    }
                    homeSearchPillBar?.clipToOutline = true
                    inflated.setOnClickListener { if (!editMode) openDrawerAndSearch() }
                }
                homeSearchPill
            }
            BoardKind.ICON -> {
                val app = spec.app ?: return
                val inflated = LayoutInflater.from(this).inflate(R.layout.item_app, homeBoard, false)
                val density = resources.displayMetrics.density
                inflated.setPadding(
                    (4f * density).toInt(), (2f * density).toInt(),
                    (4f * density).toInt(), (2f * density).toInt(),
                )
                val icon = inflated.findViewById<ImageView>(R.id.icon)
                val name = inflated.findViewById<TextView>(R.id.name)
                name.text = app.name
                val settingPx = (iconSizeDp * density).toInt()
                val cellFitPx = if (homeBoard.width > 0) {
                    (boardMetrics().cellH - 26f * density).toInt()
                } else {
                    settingPx
                }
                val size = minOf(settingPx, cellFitPx.coerceAtLeast((24f * density).toInt()))
                icon.setImageDrawable(normalizeIcon(app.icon, size, this))
                val lp = icon.layoutParams
                lp.width = size
                lp.height = size
                icon.layoutParams = lp
                inflated.setOnClickListener {
                    if (!editMode) animateAndLaunch(app, inflated, icon)
                }
                inflated
            }
        }
        val item = HomeBoardItem(spec.id, spec.kind, spec.spanX, spec.spanY, spec.col, spec.row, view, spec.app)
        val badge = makeBadge(item)
        item.badge = badge
        item.view.setOnTouchListener { _, ev -> onBoardTouch(item, ev) }
        homeBoard.addView(view, FrameLayout.LayoutParams(0, 0))
        homeBoard.addView(badge, FrameLayout.LayoutParams(0, 0).apply {
            width = (24f * resources.displayMetrics.density).toInt()
            height = (24f * resources.displayMetrics.density).toInt()
        })
        homeBoardItems.add(item)
    }

    private fun makeBadge(item: HomeBoardItem): TextView {
        val density = resources.displayMetrics.density
        return TextView(this).apply {
            text = "\u00D7"
            textSize = 15f
            gravity = Gravity.CENTER
            setTextColor(Color.WHITE)
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.rgb(0xE5, 0x39, 0x35))
                setStroke(maxOf(1, (1.5f * density).toInt()), Color.WHITE)
            }
            visibility = View.GONE
            setOnClickListener { if (editMode) onBoardItemRemoveClicked(item) }
        }
    }

    private fun refreshBoardIcons() {
        if (!::homeBoard.isInitialized) return
        val stale = homeBoardItems.filter { it.kind == BoardKind.ICON }
        for (item in stale) {
            item.springX?.cancel()
            item.springY?.cancel()
            homeBoard.removeView(item.view)
            item.badge?.let { homeBoard.removeView(it) }
        }
        homeBoardItems.removeAll(stale.toSet())
        val placed = resolveBoardPlacements()
        for (item in homeBoardItems) {
            placed.firstOrNull { it.id == item.id }?.let {
                item.col = it.col
                item.row = it.row
            }
        }
        for (spec in placed.filter { it.kind == BoardKind.ICON }) addBoardElement(spec)
        layoutBoardItems(false)
        updateBoardEditAffordances()
    }

    private fun layoutBoardItems(animated: Boolean) {
        if (homeBoard.width <= 0 || homeBoard.height <= 0) return
        val m = boardMetrics()
        for (item in homeBoardItems) {
            val rect = snapRect(m, item.col, item.row, item.spanX, item.spanY)
            item.widthPx = rect.width().toInt()
            item.heightPx = rect.height().toInt()
            val lp = item.view.layoutParams as? FrameLayout.LayoutParams ?: continue
            lp.width = item.widthPx
            lp.height = item.heightPx
            item.view.layoutParams = lp
            item.view.x = rect.left
            item.view.y = rect.top
            updateBadgePosition(item)
        }
        gridIndicatorView?.invalidate()
    }

    private fun updateBadgePosition(item: HomeBoardItem) {
        val badge = item.badge ?: return
        val half = badge.layoutParams?.width?.div(2) ?: 0
        badge.x = item.view.x + item.widthPx - half
        badge.y = item.view.y - half
    }

    private fun updateBoardEditAffordances() {
        gridIndicatorView?.visibility = if (editMode) View.VISIBLE else View.GONE
        for (item in homeBoardItems) {
            item.badge?.visibility = if (editMode) View.VISIBLE else View.GONE
        }
        if (!editMode) snapPreviewView?.visibility = View.GONE
    }

    private fun animateAndLaunch(app: AppEntry, root: View, icon: View) {
        val now = SystemClock.uptimeMillis()
        val until = openLocks[app.id] ?: 0L
        if (now < until) return
        openLocks[app.id] = now + 400L
        root.animate().cancel()
        root.animate().scaleX(0.86f).scaleY(0.86f).setDuration(90L)
            .setInterpolator(PathInterpolator(0.3f, 0f, 1f, 1f))
            .withEndAction { launchApp(app, icon) }
            .start()
    }

    private fun cellForPoint(px: Float, py: Float, spanX: Int, spanY: Int): Pair<Int, Int> {
        val m = boardMetrics()
        val col = floor((px - m.marginLeft + m.gap / 2f) / (m.cellW + m.gap))
            .toInt().coerceIn(0, 4 - spanX)
        val row = floor((py - m.marginTop + m.gap / 2f) / (m.cellH + m.gap))
            .toInt().coerceIn(0, 9 - spanY)
        return col to row
    }

    private fun updateSnapPreview(item: HomeBoardItem, col: Int, row: Int) {
        val preview = snapPreviewView ?: return
        val m = boardMetrics()
        val rect = snapRect(m, col, row, item.spanX, item.spanY)
        val lp = preview.layoutParams as? FrameLayout.LayoutParams ?: return
        lp.width = rect.width().toInt()
        lp.height = rect.height().toInt()
        preview.layoutParams = lp
        preview.x = rect.left
        preview.y = rect.top
        preview.visibility = View.VISIBLE
        preview.bringToFront()
    }

    private fun onBoardTouch(item: HomeBoardItem, ev: MotionEvent): Boolean {
        when (ev.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                boardTracker?.recycle()
                boardTracker = VelocityTracker.obtain().also { it.addMovement(ev) }
                boardDownRawX = ev.rawX
                boardDownRawY = ev.rawY
                val loc = IntArray(2)
                homeBoard.getLocationOnScreen(loc)
                boardGrabOffsetX = (ev.rawX - loc[0]) - item.view.x
                boardGrabOffsetY = (ev.rawY - loc[1]) - item.view.y
                boardStartCol = item.col
                boardStartRow = item.row
                boardCurCol = item.col
                boardCurRow = item.row
                item.springX?.cancel()
                item.springY?.cancel()
                if (item.kind == BoardKind.PILL && !editMode) {
                    setPillInk(31)
                    pillPressSpring?.cancel()
                    val v = item.view
                    pillPressSpring = FloatSpring(v.scaleX, 0.97f, 1200f, 0.80f) { s ->
                        v.scaleX = s; v.scaleY = s
                    }.also { it.start() }
                }
                return editMode
            }
            MotionEvent.ACTION_HOVER_ENTER -> {
                if (item.kind == BoardKind.PILL && !editMode) setPillInk(20)
                return editMode
            }
            MotionEvent.ACTION_HOVER_EXIT -> {
                if (item.kind == BoardKind.PILL && !editMode) setPillInk(0)
                return editMode
            }
            MotionEvent.ACTION_MOVE -> {
                boardTracker?.addMovement(ev)
                if (!editMode) return false
                if (!boardDragging) {
                    val dx = ev.rawX - boardDownRawX
                    val dy = ev.rawY - boardDownRawY
                    if (dx * dx + dy * dy <= (touchSlopPx * 2f) * (touchSlopPx * 2f)) {
                        return true
                    }
                    boardDragging = true
                    boardDragItem = item
                    item.view.bringToFront()
                    item.badge?.bringToFront()
                    item.view.scaleX = 1.04f
                    item.view.scaleY = 1.04f
                }
                val loc = IntArray(2)
                homeBoard.getLocationOnScreen(loc)
                val px = ev.rawX - loc[0]
                val py = ev.rawY - loc[1]
                item.view.x = px - boardGrabOffsetX
                item.view.y = py - boardGrabOffsetY
                updateBadgePosition(item)
                val cell = cellForPoint(px, py, item.spanX, item.spanY)
                if (cell.first != boardCurCol || cell.second != boardCurRow) {
                    boardCurCol = cell.first
                    boardCurRow = cell.second
                    updateSnapPreview(item, cell.first, cell.second)
                }
                return true
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                boardTracker?.computeCurrentVelocity(1000)
                val vx = boardTracker?.xVelocity ?: 0f
                val vy = boardTracker?.yVelocity ?: 0f
                if (item.kind == BoardKind.PILL && !editMode) {
                    setPillInk(0)
                    pillPressSpring?.cancel()
                    val v = item.view
                    pillPressSpring = FloatSpring(v.scaleX, 1f, 1200f, 0.80f) { s ->
                        v.scaleX = s; v.scaleY = s
                    }.also { it.start() }
                }
                if (boardDragging && boardDragItem === item) {
                    boardDragging = false
                    boardDragItem = null
                    snapPreviewView?.visibility = View.GONE
                    val ok = ev.actionMasked == MotionEvent.ACTION_UP &&
                        commitBoardDrop(item, boardCurCol, boardCurRow, vx, vy)
                    if (!ok) {
                        item.col = boardStartCol
                        item.row = boardStartRow
                        animateItemToCell(item, item.col, item.row, vx, vy)
                    }
                    boardTracker?.recycle()
                    boardTracker = null
                    return true
                }
                boardTracker?.recycle()
                boardTracker = null
                return editMode
            }
        }
        return editMode
    }

    private fun commitBoardDrop(item: HomeBoardItem, col: Int, row: Int, vx: Float, vy: Float): Boolean {
        val sim = homeBoardItems.associate { it.id to (it.col to it.row) }.toMutableMap()
        fun simPlaced(): List<PlacedBoardItem> = homeBoardItems.map {
            val pos = sim[it.id] ?: (it.col to it.row)
            PlacedBoardItem(it.id, it.kind, it.spanX, it.spanY, pos.first, pos.second, it.app)
        }
        sim[item.id] = col to row
        val displaced = homeBoardItems.filter {
            it !== item && rectsOverlap(col, row, item.spanX, item.spanY, it.col, it.row, it.spanX, it.spanY)
        }
        for (other in displaced) {
            val free = findNearestFreeCell(
                other.spanX, other.spanY, simPlaced(), other.id, other.col, other.row,
            ) ?: return false
            sim[other.id] = free
        }
        val moved = mutableListOf<HomeBoardItem>()
        for (it in homeBoardItems) {
            val pos = sim[it.id] ?: continue
            if (pos.first != it.col || pos.second != it.row) moved.add(it)
            it.col = pos.first
            it.row = pos.second
            homePositions[it.id] = pos
        }
        saveHomePositions()
        for (it in moved) {
            animateItemToCell(it, it.col, it.row, if (it === item) vx else 0f, if (it === item) vy else 0f)
        }
        if (!moved.contains(item)) animateItemToCell(item, item.col, item.row, vx, vy)
        return true
    }

    private fun animateItemToCell(item: HomeBoardItem, col: Int, row: Int, vx: Float, vy: Float) {
        val m = boardMetrics()
        val rect = snapRect(m, col, row, item.spanX, item.spanY)
        item.springX?.cancel()
        item.springY?.cancel()
        val xs = FloatSpring(item.view.x, rect.left, 760f, 0.82f, initialVelocity = vx) { v ->
            item.view.x = v
            updateBadgePosition(item)
        }
        val ys = FloatSpring(item.view.y, rect.top, 760f, 0.82f, initialVelocity = vy) { v ->
            item.view.y = v
            updateBadgePosition(item)
        }
        item.springX = xs
        item.springY = ys
        item.view.animate().cancel()
        item.view.animate().scaleX(1f).scaleY(1f).setDuration(180L).start()
        xs.start()
        ys.start()
    }

    private fun onBoardItemRemoveClicked(item: HomeBoardItem) {
        when (item.kind) {
            BoardKind.ICON -> {
                val app = item.app ?: return
                val index = homeIds.indexOf(app.id)
                val pos = homePositions[app.id]
                homePositions.remove(app.id)
                saveHomePositions()
                removeFromHome(app)
                showUndoPill("Removed from Home") {
                    if (index >= 0 && !homeIds.contains(app.id)) {
                        homeIds.add(index.coerceAtMost(homeIds.size), app.id)
                        saveHome()
                        if (pos != null) homePositions[app.id] = pos
                        saveHomePositions()
                        refreshHome()
                    }
                }
            }
            BoardKind.CLOCK -> {
                clockVisible = false
                prefs.edit().putBoolean("clock_visible", false).apply()
                detachBoardItem(item)
                showUndoPill("Clock removed") {
                    clockVisible = true
                    prefs.edit().putBoolean("clock_visible", true).apply()
                    buildHomeBoard()
                }
            }
            BoardKind.PILL -> {
                searchPillVisible = false
                prefs.edit().putBoolean("search_pill_visible", false).apply()
                detachBoardItem(item)
                showUndoPill("Search bar removed") {
                    searchPillVisible = true
                    prefs.edit().putBoolean("search_pill_visible", true).apply()
                    buildHomeBoard()
                }
            }
        }
    }

    private fun detachBoardItem(item: HomeBoardItem) {
        item.springX?.cancel()
        item.springY?.cancel()
        homeBoard.removeView(item.view)
        item.badge?.let { homeBoard.removeView(it) }
        homeBoardItems.remove(item)
    }

    private fun showUndoPill(message: String, onUndo: () -> Unit) {
        dismissUndoPill()
        val root = findViewById<FrameLayout>(R.id.rootFrame)
        val density = resources.displayMetrics.density
        val pill = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            background = oneUiPanelBackground(24f)
            elevation = 8f * density
            setPadding((18f * density).toInt(), (10f * density).toInt(), (18f * density).toInt(), (10f * density).toInt())
        }
        val label = TextView(this).apply {
            text = message
            textSize = 14f
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorOnSurface))
        }
        pill.addView(label)
        val undo = TextView(this).apply {
            text = "Undo"
            textSize = 14f
            setTextColor(resolveThemeColor(com.google.android.material.R.attr.colorPrimary))
            setPadding((16f * density).toInt(), 0, 0, 0)
            setOnClickListener {
                dismissUndoPill()
                onUndo()
            }
        }
        pill.addView(undo)
        val lp = FrameLayout.LayoutParams(
            android.view.ViewGroup.LayoutParams.WRAP_CONTENT,
            android.view.ViewGroup.LayoutParams.WRAP_CONTENT,
            Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL,
        )
        lp.bottomMargin = (28f * density).toInt()
        pill.scaleX = 0.82f
        pill.scaleY = 0.82f
        pill.alpha = 0f
        root.addView(pill, lp)
        undoPillView = pill
        val spring = FloatSpring(0.82f, 1f, 1000f, 0.82f) { v ->
            pill.scaleX = v
            pill.scaleY = v
            pill.alpha = ((v - 0.82f) / 0.18f).coerceIn(0f, 1f)
        }
        spring.start()
        val runnable = Runnable { dismissUndoPill() }
        undoRunnable = runnable
        widgetHandler.postDelayed(runnable, 4000L)
    }

    private fun dismissUndoPill() {
        undoRunnable?.let { widgetHandler.removeCallbacks(it) }
        undoRunnable = null
        undoPillView?.let { (it.parent as? android.view.ViewGroup)?.removeView(it) }
        undoPillView = null
    }

    private fun openAppInfo(pkg: String) {
        val i = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$pkg"))
        i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(i)
    }

    private fun hideApp(app: AppEntry) {
        hidden.add(app.id)
        saveHidden()
        removeFromHome(app)
        applyFilter()
    }

    private fun uninstallApp(pkg: String) {
        val i = Intent(Intent.ACTION_DELETE, Uri.parse("package:$pkg"))
        startActivity(i)
    }

    private fun showIconSizeDialog() {
        val sizes = arrayOf("Small (44dp)", "Medium (54dp)", "Large (64dp)", "XL (72dp)")
        val values = arrayOf(44, 54, 64, 72)
        val checked = values.indexOf(iconSizeDp).let { if (it == -1) 1 else it }
        AlertDialog.Builder(this)
            .setTitle("Icon size")
            .setSingleChoiceItems(sizes, checked) { dialog, which ->
                iconSizeDp = values[which]
                prefs.edit().putInt("icon_size_dp", iconSizeDp).apply()
                appAdapter.notifyDataSetChanged()
                refreshHome()
                dialog.dismiss()
            }
            .setNegativeButton("Cancel", null)
            .show()
    }

    private fun showHiddenApps() {
        val hiddenApps = allApps.filter { hidden.contains(it.id) }.sortedBy { it.name.lowercase(Locale.getDefault()) }
        if (hiddenApps.isEmpty()) {
            AlertDialog.Builder(this).setMessage("No hidden apps.").setPositiveButton("OK", null).show()
            return
        }
        val names = hiddenApps.map { it.name }.toTypedArray()
        AlertDialog.Builder(this)
            .setTitle("Hidden apps")
            .setItems(names) { _, which ->
                val app = hiddenApps[which]
                AlertDialog.Builder(this)
                    .setTitle(app.name)
                    .setItems(arrayOf("Unhide", "App info")) { _, w ->
                        when (w) {
                            0 -> { hidden.remove(app.id); saveHidden(); applyFilter() }
                            1 -> openAppInfo(app.id)
                        }
                    }
                    .show()
            }
            .setNegativeButton("Close", null)
            .show()
    }

    private fun currentBackupJson(): String {
        val jo = JSONObject()
        jo.put("hidden", JSONArray(hidden))
        jo.put("homeIds", JSONArray(homeIds))
        jo.put("iconSize", iconSizeDp)
        jo.put("sortMode", sortMode.name)
        return jo.toString()
    }

    private fun createBackup() {
        pendingBackupJson = currentBackupJson()
        backupCreate.launch("drawer_backup.json")
    }

    private fun restoreBackup() {
        restoreGetContent.launch("application/json")
    }

    private fun restoreBackupJson(json: String) {
        val jo = runCatching { JSONObject(json) }.getOrNull() ?: run {
            Toast.makeText(this, "Backup is not valid", Toast.LENGTH_SHORT).show()
            return
        }
        val hiddenNow = mutableSetOf<String>()
        val hiddenArr = jo.optJSONArray("hidden")
        if (hiddenArr != null) {
            for (i in 0 until hiddenArr.length()) {
                val v = hiddenArr.optString(i)
                if (v.isNotEmpty()) hiddenNow.add(v)
            }
        }
        val homeNow = mutableListOf<String>()
        val homeArr = jo.optJSONArray("homeIds")
        if (homeArr != null) {
            for (i in 0 until homeArr.length()) {
                val v = homeArr.optString(i)
                if (v.isNotEmpty()) homeNow.add(v)
            }
        }
        hidden.clear()
        hidden.addAll(hiddenNow)
        homeIds.clear()
        homeIds.addAll(homeNow)
        iconSizeDp = jo.optInt("iconSize", iconSizeDp).coerceIn(40, 72)
        sortMode = runCatching { SortMode.valueOf(jo.optString("sortMode", SortMode.RECENT.name)) }.getOrDefault(SortMode.RECENT)
        prefs.edit().putStringSet("hidden", hidden).putString("home_apps", homeIds.joinToString(","))
            .putInt("icon_size_dp", iconSizeDp).putString("sort_mode", sortMode.name).apply()
        saveHidden()
        saveHome()
        applyFilter()
        appAdapter.notifyDataSetChanged()
        refreshHome()
        Toast.makeText(this, "Backup restored", Toast.LENGTH_SHORT).show()
    }

    private fun isDefaultHome(): Boolean {
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val resolved = packageManager.resolveActivity(intent, PackageManager.MATCH_DEFAULT_ONLY)
        return resolved?.activityInfo?.packageName == packageName
    }

    private fun requestDefaultHome() {
        if (isDefaultHome()) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val rm = getSystemService(RoleManager::class.java)
            if (rm != null && rm.isRoleAvailable(RoleManager.ROLE_HOME) && !rm.isRoleHeld(RoleManager.ROLE_HOME)) {
                roleLauncher.launch(rm.createRequestRoleIntent(RoleManager.ROLE_HOME))
                return
            }
        }
        val intents = listOf(
            Intent(Settings.ACTION_HOME_SETTINGS),
            Intent(Settings.ACTION_SETTINGS)
        )
        for (i in intents) {
            if (i.resolveActivity(packageManager) != null) {
                roleLauncher.launch(i)
                return
            }
        }
    }
}

class AppsAdapter(
    private val onClick: (AppEntry, View) -> Unit,
    private val onLongClick: (AppEntry) -> Unit,
    private val iconSizeDp: () -> Int,
) : RecyclerView.Adapter<AppVH>() {
    private val items = mutableListOf<AppEntry>()
    init { setHasStableIds(true) }
    fun submit(list: List<AppEntry>) {
        items.clear()
        items.addAll(list)
        notifyDataSetChanged()
    }
    override fun getItemId(position: Int): Long = items[position].id.hashCode().toLong()
    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): AppVH {
        val v = LayoutInflater.from(parent.context).inflate(R.layout.item_app, parent, false)
        return AppVH(v, onClick, onLongClick, iconSizeDp)
    }
    override fun getItemCount() = items.size
    override fun onBindViewHolder(holder: AppVH, position: Int) = holder.bind(items[position])
}

class AppVH(
    v: View,
    private val onClick: (AppEntry, View) -> Unit,
    private val onLongClick: (AppEntry) -> Unit,
    private val iconSizeDp: () -> Int,
) : RecyclerView.ViewHolder(v) {
    private val icon: ImageView = v.findViewById(R.id.icon)
    private val name: TextView = v.findViewById(R.id.name)
    private var item: AppEntry? = null
    // Wiggle phase in [0, 2*pi), derived from the package name so each icon
    // swings independently and keeps its phase across rebinds.
    var wigglePhase: Float = 0f
    val appId: String?
        get() = item?.id
    // A tap starts an app; until this instant a second tap is ignored so an
    // opening animation cannot be interrupted by an accidental double tap.
    private var openLockedUntil = 0L
    private var longPressed = false
    private val isOpenLocked: Boolean
        get() = SystemClock.uptimeMillis() < openLockedUntil

    init {
        v.setOnClickListener { item?.let { app -> animateOpen { onClick(app, icon) } } }
        v.setOnLongClickListener { longPressed = true; item?.let(onLongClick); true }
        // Press-in feedback: the tile dips a little under the finger, like the
        // icon is being held back before it springs open.
        v.setOnTouchListener { view, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> if (!isOpenLocked) {
                    view.animate().cancel()
                    view.animate().scaleX(0.90f).scaleY(0.90f).setDuration(110L)
                        .setInterpolator(PathInterpolator(0.3f, 0f, 0.8f, 0.35f))
                        .start()
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> if (!isOpenLocked) {
                    val wasLongPress = longPressed
                    longPressed = false
                    if (event.actionMasked == MotionEvent.ACTION_CANCEL || wasLongPress) {
                        view.animate().cancel()
                        view.animate().scaleX(1f).scaleY(1f).setDuration(350L)
                            .setInterpolator(PathInterpolator(0.22f, 1f, 0.36f, 1f))
                            .start()
                    }
                }
            }
            false
        }
    }

    /**
     * Anticipate, then zoom: the tile pulls back a touch so the launch has a
     * wind-up, and the opened app is scaled up out of this icon by the system
     * (see launchApp), which takes over from there.
     */
    private fun animateOpen(action: () -> Unit) {
        if (isOpenLocked) return
        openLockedUntil = SystemClock.uptimeMillis() + 400L
        val v = itemView
        v.animate().cancel()
        v.animate().scaleX(0.86f).scaleY(0.86f).setDuration(90L)
            .setInterpolator(PathInterpolator(0.3f, 0f, 1f, 1f))
            .withEndAction { action() }
            .start()
    }

    fun bind(app: AppEntry) {
        item = app
        wigglePhase = ((app.id.hashCode() and 0xFFFF).toFloat() / 65535f) * (2f * PI.toFloat())
        openLockedUntil = 0L
        longPressed = false
        itemView.animate().cancel()
        itemView.scaleX = 1f
        itemView.scaleY = 1f
        itemView.rotation = 0f
        itemView.translationY = 0f
        name.text = app.name
        val size = (iconSizeDp() * itemView.resources.displayMetrics.density).toInt()
        icon.setImageDrawable(normalizeIcon(app.icon, size, itemView.context))
        val lp = icon.layoutParams
        if (lp.width != size || lp.height != size) {
            lp.width = size
            lp.height = size
            icon.layoutParams = lp
        }
    }
}

/**
 * Minimal damped-spring scalar animator: F = -k*x - c*v integrated per frame
 * with semi-implicit Euler at <= 1/240 s substeps. Used for the floating
 * menu pop/dismiss and the search-pill press shrink.
 */
private class FloatSpring(
    initialValue: Float,
    private val targetValue: Float,
    private val stiffness: Float,
    dampingRatio: Float,
    initialVelocity: Float = 0f,
    private val onUpdate: (Float) -> Unit,
) {
    var value: Float = initialValue
        private set
    private var velocity: Float = initialVelocity
    private val damping: Float = 2f * dampingRatio * sqrt(stiffness)
    private var running = false
    private var lastFrameNs = 0L
    var onSettled: (() -> Unit)? = null

    private val callback = object : Choreographer.FrameCallback {
        override fun doFrame(frameTimeNanos: Long) {
            step(frameTimeNanos)
        }
    }

    fun start() {
        cancel()
        if (abs(value - targetValue) < 0.0005f && abs(velocity) < 1f) {
            value = targetValue
            onUpdate(value)
            onSettled?.invoke()
            return
        }
        running = true
        lastFrameNs = 0L
        Choreographer.getInstance().postFrameCallback(callback)
    }

    fun cancel() {
        running = false
        Choreographer.getInstance().removeFrameCallback(callback)
        lastFrameNs = 0L
    }

    private fun step(frameTimeNanos: Long) {
        if (!running) return
        if (lastFrameNs == 0L) lastFrameNs = frameTimeNanos
        var remaining = ((frameTimeNanos - lastFrameNs) / 1_000_000_000f).coerceIn(0f, 0.05f)
        lastFrameNs = frameTimeNanos
        while (remaining > 0f) {
            val dt = remaining.coerceAtMost(1f / 240f)
            val accel = -stiffness * (value - targetValue) - damping * velocity
            velocity += accel * dt
            value += velocity * dt
            remaining -= dt
        }
        if (abs(value - targetValue) < 0.0005f && abs(velocity) < 1f) {
            running = false
            value = targetValue
            velocity = 0f
            onUpdate(value)
            onSettled?.invoke()
            return
        }
        onUpdate(value)
        Choreographer.getInstance().postFrameCallback(callback)
    }
}

private enum class BoardKind { CLOCK, ICON, PILL }

private class HomeBoardItem(
    val id: String,
    val kind: BoardKind,
    val spanX: Int,
    val spanY: Int,
    var col: Int,
    var row: Int,
    val view: View,
    val app: AppEntry?,
) {
    var badge: View? = null
    var widthPx: Int = 0
    var heightPx: Int = 0
    var springX: FloatSpring? = null
    var springY: FloatSpring? = null
}

private data class PlacedBoardItem(
    val id: String,
    val kind: BoardKind,
    val spanX: Int,
    val spanY: Int,
    val col: Int,
    val row: Int,
    val app: AppEntry?,
)

private data class BoardMetrics(
    val cellW: Float,
    val cellH: Float,
    val marginLeft: Float,
    val marginTop: Float,
    val gap: Float,
)

/** Faint 4x9 cell grid shown behind home elements while editing. */
private class GridIndicatorView(context: Context) : View(context) {
    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val density = resources.displayMetrics.density
        val mx = 16f * density
        val gap = 8f * density
        val statusTop = ViewCompat.getRootWindowInsets(this)
            ?.getInsets(WindowInsetsCompat.Type.statusBars())?.top
            ?: (24f * density).toInt()
        val top = statusTop + 12f * density
        val bottom = 16f * density
        val cols = 4
        val rows = 9
        val w = width.toFloat()
        val h = height.toFloat()
        if (w <= 0f || h <= 0f) return
        val cellW = (w - 2f * mx - (cols - 1) * gap) / cols
        val cellH = (h - top - bottom - (rows - 1) * gap) / rows
        if (cellW <= 0f || cellH <= 0f) return
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = maxOf(1f, density)
            color = Color.argb(40, 128, 128, 128)
        }
        val radius = 12f * density
        for (row in 0 until rows) {
            for (col in 0 until cols) {
                val left = mx + col * (cellW + gap)
                val topY = top + row * (cellH + gap)
                canvas.drawRoundRect(
                    RectF(left, topY, left + cellW, topY + cellH),
                    radius,
                    radius,
                    paint,
                )
            }
        }
    }
}

/**
 * Samsung One UI-style icon normalizer. The container is a true 1:1
 * superellipse squircle (|x/a|^n + |y/b|^n = 1, n = 4.4), held upright.
 * Adaptive icons keep their own background layer filling the squircle and
 * their foreground layer scaled 1.12x inside it, clipped by the squircle.
 * Legacy icons are measured by their alpha bounding box (alpha > 15) and
 * scaled so the real content fills the central 68% safe zone over an
 * adaptive neutral background sampled from the icon's edges (falling back
 * to #F5F6F8 / #1E2024 by theme), so every icon ends up the same optical
 * size. A soft 8% shadow and a 6% inner edge stroke finish the tile.
 */
private fun normalizeIcon(d: Drawable, sizePx: Int, context: Context): Drawable {
    if (sizePx <= 0) return d
    val src = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
    d.setBounds(0, 0, sizePx, sizePx)
    d.draw(Canvas(src))

    val squircle = superellipsePath(sizePx)
    val out = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
    val c2 = Canvas(out)

    // Soft edge shadow (8% black, blurred), peeking below the tile.
    c2.save()
    c2.translate(0f, sizePx * 0.03f)
    val shadow = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.argb(20, 0, 0, 0)
        maskFilter = BlurMaskFilter(sizePx * 0.035f, BlurMaskFilter.Blur.NORMAL)
    }
    c2.drawPath(squircle, shadow)
    c2.restore()

    c2.save()
    c2.clipPath(squircle)
    if (d is AdaptiveIconDrawable) {
        val bgDrawable = d.background
        if (bgDrawable != null) {
            bgDrawable.setBounds(0, 0, sizePx, sizePx)
            bgDrawable.draw(c2)
        } else {
            drawNormalizerBackground(c2, src, sizePx, context)
        }
        val fgDrawable = d.foreground
        if (fgDrawable != null) {
            val fgSize = (sizePx * 1.12f).toInt()
            val fgOffset = (sizePx - fgSize) / 2
            fgDrawable.setBounds(fgOffset, fgOffset, fgOffset + fgSize, fgOffset + fgSize)
            fgDrawable.draw(c2)
        }
    } else {
        drawNormalizerBackground(c2, src, sizePx, context)
        val bounds = alphaBounds(src)
        if (bounds != null) {
            val contentW = bounds[2] - bounds[0]
            val contentH = bounds[3] - bounds[1]
            if (contentW > 0 && contentH > 0) {
                val scale = minOf(
                    0.68f * sizePx / contentW,
                    0.68f * sizePx / contentH,
                )
                val destW = contentW * scale
                val destH = contentH * scale
                val left = (sizePx - destW) / 2f
                val top = (sizePx - destH) / 2f
                val artPaint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
                c2.drawBitmap(
                    src,
                    Rect(bounds[0], bounds[1], bounds[2], bounds[3]),
                    RectF(left, top, left + destW, top + destH),
                    artPaint,
                )
            }
        }
    }

    // Faint top highlight for a gentle, clean depth.
    val hiPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        shader = LinearGradient(
            0f, 0f, 0f, sizePx * 0.45f,
            Color.argb(38, 255, 255, 255), Color.argb(0, 255, 255, 255),
            Shader.TileMode.CLAMP,
        )
    }
    c2.drawRect(0f, 0f, sizePx.toFloat(), sizePx * 0.45f, hiPaint)

    // Inner hairline edge (6% black) so light tiles separate from the page.
    val edgePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = maxOf(1f, sizePx * 0.006f)
        color = Color.argb(16, 0, 0, 0)
    }
    c2.drawPath(squircle, edgePaint)
    c2.restore()

    return BitmapDrawable(context.resources, out)
}

private fun superellipsePath(sizePx: Int): Path {
    val path = Path()
    val center = sizePx / 2f
    val power = 2f / 4.4f
    val steps = 72
    for (i in 0..steps) {
        val theta = (2f * PI.toFloat() * i / steps)
        val ct = cos(theta)
        val st = kotlin.math.sin(theta)
        val x = center + center * (if (ct >= 0f) 1f else -1f) * abs(ct).pow(power)
        val y = center + center * (if (st >= 0f) 1f else -1f) * abs(st).pow(power)
        if (i == 0) path.moveTo(x, y) else path.lineTo(x, y)
    }
    path.close()
    return path
}

/** [left, top, right, bottomExcl] of pixels with alpha > 15, or null. */
private fun alphaBounds(src: Bitmap): IntArray? {
    val w = src.width
    val h = src.height
    val pixels = IntArray(w * h)
    src.getPixels(pixels, 0, w, 0, 0, w, h)
    var minX = w
    var minY = h
    var maxX = -1
    var maxY = -1
    for (y in 0 until h) {
        val row = y * w
        for (x in 0 until w) {
            if (Color.alpha(pixels[row + x]) > 15) {
                if (x < minX) minX = x
                if (x > maxX) maxX = x
                if (y < minY) minY = y
                if (y > maxY) maxY = y
            }
        }
    }
    return if (maxX < 0) null else intArrayOf(minX, minY, maxX + 1, maxY + 1)
}

private fun drawNormalizerBackground(c: Canvas, src: Bitmap, sizePx: Int, context: Context) {
    val dominant = dominantEdgeColor(src)
    val base = dominant ?: neutralTileColor(context)
    val lift = if (dominant != null) 0.38f else 0.12f
    val light = Color.rgb(
        (Color.red(base) + (255 - Color.red(base)) * lift).toInt(),
        (Color.green(base) + (255 - Color.green(base)) * lift).toInt(),
        (Color.blue(base) + (255 - Color.blue(base)) * lift).toInt(),
    )
    val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        shader = LinearGradient(0f, 0f, 0f, sizePx.toFloat(), light, base, Shader.TileMode.CLAMP)
    }
    c.drawRect(0f, 0f, sizePx.toFloat(), sizePx.toFloat(), paint)
}

private fun dominantEdgeColor(src: Bitmap): Int? {
    val w = src.width
    val h = src.height
    if (w <= 0 || h <= 0) return null
    val inset = (minOf(w, h) * 0.02f).toInt().coerceIn(0, minOf(w, h) / 2 - 1)
    val step = maxOf(1, minOf(w, h) / 24)
    var rSum = 0
    var gSum = 0
    var bSum = 0
    var count = 0
    fun sample(x: Int, y: Int) {
        val px = src.getPixel(x, y)
        if (Color.alpha(px) > 128) {
            rSum += Color.red(px)
            gSum += Color.green(px)
            bSum += Color.blue(px)
            count++
        }
    }
    var x = inset
    while (x < w - inset) {
        sample(x, inset)
        sample(x, h - 1 - inset)
        x += step
    }
    var y = inset
    while (y < h - inset) {
        sample(inset, y)
        sample(w - 1 - inset, y)
        y += step
    }
    return if (count == 0) null else Color.rgb(rSum / count, gSum / count, bSum / count)
}

private fun neutralTileColor(context: Context): Int {
    // AppVH is outside the Activity, so resolve the theme color directly.
    val tv = TypedValue()
    context.theme.resolveAttribute(com.google.android.material.R.attr.colorSurface, tv, true)
    val surface = tv.data
    val luminance = (0.299 * Color.red(surface) + 0.587 * Color.green(surface) + 0.114 * Color.blue(surface)) / 255.0
    return if (luminance < 0.5) Color.rgb(0x1E, 0x20, 0x24) else Color.rgb(0xF5, 0xF6, 0xF8)
}
