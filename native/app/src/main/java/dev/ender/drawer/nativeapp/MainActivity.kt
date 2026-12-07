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
import android.graphics.Outline
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Shader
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
import android.view.LayoutInflater
import android.view.MotionEvent
import android.view.VelocityTracker
import android.view.ViewOutlineProvider
import android.view.animation.PathInterpolator
import android.view.View
import android.view.ViewGroup
import android.widget.EditText
import android.widget.ImageView
import android.widget.TextView
import android.widget.Toast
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
    private lateinit var status: TextView
    private lateinit var count: TextView
    private lateinit var homeBtn: TextView
    private lateinit var sortBtn: TextView
    private lateinit var menuBtn: TextView
    private lateinit var homeAppsView: RecyclerView
    private lateinit var clockText: TextView
    private lateinit var dateText: TextView
    private lateinit var alarmText: TextView
    private lateinit var batteryText: TextView
    private lateinit var drawerPageView: View
    private lateinit var homePageView: View

    private val allApps = mutableListOf<AppEntry>()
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
    private var drawerCornerRadiusPx = -1f

    // Edit (wiggle) mode: theta(t) = A * sin(2*pi*f*t + phase) per icon,
    // A = 2 degrees, f = 3.75 Hz, phase from the icon's own package hash.
    private var editMode = false
    private var wiggleStartNs = 0L
    private val wiggleCallback = object : Choreographer.FrameCallback {
        override fun doFrame(frameTimeNanos: Long) {
            updateWiggle(frameTimeNanos)
        }
    }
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

    private val homeAdapter = AppsAdapter(
        onClick = { app, source -> if (!editMode) launchApp(app, source) },
        onLongClick = { showHomeAppMenu(it) },
        iconSizeDp = { iconSizeDp }
    )

    private val roleLauncher = registerForActivityResult(ActivityResultContracts.StartActivityForResult()) {
        refreshHomeButton()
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
        status = findViewById(R.id.status)
        count = findViewById(R.id.count)
        homeBtn = findViewById(R.id.homeBtn)
        sortBtn = findViewById(R.id.sortBtn)
        menuBtn = findViewById(R.id.menuBtn)
        homeAppsView = findViewById(R.id.homeApps)
        clockText = findViewById(R.id.clockText)
        dateText = findViewById(R.id.dateText)
        alarmText = findViewById(R.id.alarmText)
        batteryText = findViewById(R.id.batteryText)
        drawerPageView = findViewById(R.id.drawerPage)
        homePageView = findViewById(R.id.homePage)

        homeAppsView.layoutManager = GridLayoutManager(this, 4)
        homeAppsView.adapter = homeAdapter
        homeAppsView.itemAnimator = null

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
            insets
        }
        ViewCompat.requestApplyInsets(rootFrame)

        pageHeightPx = resources.displayMetrics.heightPixels
        pageOffsetPx = pageHeightPx.toFloat()
        touchSlopPx = android.view.ViewConfiguration.get(this).scaledTouchSlop
        drawerPageView.outlineProvider = object : ViewOutlineProvider() {
            override fun getOutline(view: View, outline: Outline) {
                val r = if (drawerCornerRadiusPx < 0f) {
                    32f * resources.displayMetrics.density
                } else {
                    drawerCornerRadiusPx
                }
                outline.setRoundRect(0, 0, view.width, view.height, r)
            }
        }
        drawerPageView.clipToOutline = true
        applyPageOffset()

        onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() {
                if (editMode) {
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

        homeBtn.setOnClickListener { requestDefaultHome() }
        sortBtn.setOnClickListener {
            sortMode = if (sortMode == SortMode.RECENT) SortMode.NAME else SortMode.RECENT
            prefs.edit().putString("sort_mode", sortMode.name).apply()
            updateSortLabel()
            applyFilter()
        }
        menuBtn.setOnClickListener { showMainMenu() }

        updateSortLabel()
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
        refreshHomeButton()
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
        // Parallax: the home "wallpaper" scales 1.00 -> 1.05 and drifts up a
        // touch as the drawer rises over it.
        val zoom = 1f + 0.05f * p
        homePageView.scaleX = zoom
        homePageView.scaleY = zoom
        homePageView.translationY = -0.04f * h * p
        // Corner radius morphs 32dp -> the icon squircle radius (24% of the
        // icon size) as the drawer opens.
        val density = resources.displayMetrics.density
        val radius = (32f + (iconSizeDp * 0.24f - 32f) * p) * density
        if (abs(radius - drawerCornerRadiusPx) > 0.5f) {
            drawerCornerRadiusPx = radius
            drawerPageView.invalidateOutline()
        }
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

    private fun snapDrawerOpen(open: Boolean, initialVelocityPxPerSec: Float = 0f) {
        stopSpring()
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
            }
            MotionEvent.ACTION_MOVE -> {
                velocityTracker?.addMovement(ev)
                val dx = ev.x - downX
                val dy = ev.y - downY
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
        val tile = if (isHomePage) {
            findTile(homeAppsView, pkg) ?: findTile(appsView, pkg)
        } else {
            findTile(appsView, pkg) ?: findTile(homeAppsView, pkg)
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
            for (rv in listOf(appsView, homeAppsView)) {
                for (i in 0 until rv.childCount) rv.getChildAt(i).rotation = 0f
            }
        }
    }

    private fun updateWiggle(frameTimeNanos: Long) {
        if (!editMode) return
        if (wiggleStartNs == 0L) wiggleStartNs = frameTimeNanos
        val t = (frameTimeNanos - wiggleStartNs) / 1_000_000_000f
        val amplitudeDeg = 2f
        val omega = (2.0 * PI * 3.75).toFloat()
        for (rv in listOf(appsView, homeAppsView)) {
            for (i in 0 until rv.childCount) {
                val child = rv.getChildAt(i)
                val holder = rv.getChildViewHolder(child) as? AppVH ?: continue
                child.rotation = amplitudeDeg * sin(omega * t + holder.wigglePhase)
            }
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
        val pinned = homeIds.mapNotNull { byId[it] }
        homeAdapter.submit(pinned)
        homeAppsView.visibility = if (pinned.isEmpty()) View.GONE else View.VISIBLE
        if (pinned.isNotEmpty()) {
            val rows = ((pinned.size + 3) / 4).coerceAtMost(6)
            val itemHeightPx = ((iconSizeDp + 44) * resources.displayMetrics.density).toInt()
            val lp = homeAppsView.layoutParams
            lp.height = rows * itemHeightPx
            homeAppsView.layoutParams = lp
        }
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

    private fun updateSortLabel() {
        sortBtn.text = if (sortMode == SortMode.RECENT) "Sort: Recent" else "Sort: A-Z"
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
        if (allApps.isEmpty()) status.text = "Loading apps…"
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
                status.text = ""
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
        appAdapter.submit(filtered)
        count.text = "${filtered.size} apps"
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

    private fun showHomeAppMenu(app: AppEntry) {
        val items = arrayOf("Open", "App info", "Remove from Home", "Uninstall", "Change icon")
        AlertDialog.Builder(this)
            .setTitle(app.name)
            .setItems(items) { _, which ->
                when (which) {
                    0 -> launchApp(app)
                    1 -> openAppInfo(app.id)
                    2 -> removeFromHome(app)
                    3 -> uninstallApp(app.id)
                    4 -> showIconPicker(app)
                }
            }
            .show()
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

    private fun showMainMenu() {
        val hiddenCount = hidden.size
        val items = arrayOf(
            if (hiddenCount > 0) "Hidden apps ($hiddenCount)" else "Hidden apps",
            "Icon size",
            if (editMode) "Done editing" else "Edit mode",
            "Refresh apps",
            "Settings"
        )
        AlertDialog.Builder(this)
            .setTitle("Drawer")
            .setItems(items) { _, which ->
                when (which) {
                    0 -> showHiddenApps()
                    1 -> showIconSizeDialog()
                    2 -> setEditMode(!editMode)
                    3 -> loadApps()
                    4 -> showSettings()
                }
            }
            .show()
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
                homeAdapter.notifyDataSetChanged()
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

    private fun showSettings() {
        val msg = buildString {
            append("Home: ")
            append(if (isDefaultHome()) "Drawer Native is the default Home app" else "Not the default Home app")
            append("\n\n")
            append("Sort: ")
            append(if (sortMode == SortMode.RECENT) "Recent (local open order, then install/update time)" else "A-Z")
            append("\n\n")
            append("Icon size: ")
            append(iconSizeDp)
            append("dp")
            append("\n\n")
            append("Usage access: not used. Order is stored locally on this device.")
            append("\n\n")
            append("Backup stores which apps sit on Home and which are hidden. Restore puts the saved layout back.")
        }
        AlertDialog.Builder(this)
            .setTitle("Settings")
            .setMessage(msg)
            .setPositiveButton("Backup apps") { _, _ -> createBackup() }
            .setNegativeButton("Restore apps") { _, _ -> restoreBackup() }
            .setNeutralButton("Close", null)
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
        homeAdapter.notifyDataSetChanged()
        refreshHome()
        Toast.makeText(this, "Backup restored", Toast.LENGTH_SHORT).show()
    }

    private fun isDefaultHome(): Boolean {
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val resolved = packageManager.resolveActivity(intent, PackageManager.MATCH_DEFAULT_ONLY)
        return resolved?.activityInfo?.packageName == packageName
    }

    private fun refreshHomeButton() {
        val home = isDefaultHome()
        homeBtn.text = if (home) "Home app ✓" else "Set as Home"
        homeBtn.setBackgroundResource(if (home) R.drawable.chip_bg_selected else R.drawable.chip_bg)
        val attr = if (home) com.google.android.material.R.attr.colorOnPrimaryContainer else com.google.android.material.R.attr.colorOnSecondaryContainer
        val tv = android.util.TypedValue()
        theme.resolveAttribute(attr, tv, true)
        homeBtn.setTextColor(tv.data)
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

    /**
     * Mask any icon into a squircle so every app, whatever corner or adaptive
     * shape it ships with, ends up with the same rounded outline.
     */
    /**
     * Samsung One UI-style tile: a 1:1 squircle held upright (0 degrees) with a
     * continuous corner radius of 24% of its width. The app's own artwork is
     * scaled into the central safe zone (68% of the tile, centred) over a clean,
     * bright vertical gradient sampled from the icon's own corner colour, with
     * a soft drop shadow and a faint top highlight for subtle depth. The
     * artwork itself is never redrawn or replaced, so every app stays
     * recognisable; only its container is made uniform.
     */
    private fun toRoundedIcon(d: Drawable, sizePx: Int): Drawable {
        if (sizePx <= 0) return d
        val src = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
        val c = Canvas(src)
        d.setBounds(0, 0, sizePx, sizePx)
        d.draw(c)

        val radius = sizePx * 0.24f
        val squircle = Path().apply {
            addRoundRect(RectF(0f, 0f, sizePx.toFloat(), sizePx.toFloat()), radius, radius, Path.Direction.CCW)
        }

        // Sample the icon's corners for the background tint; fall back to a
        // clean near-white when the corners are transparent.
        val inset = (sizePx * 0.04f).toInt().coerceIn(1, maxOf(1, sizePx / 2 - 1))
        val corners = listOf(
            src.getPixel(inset, inset), src.getPixel(sizePx - 1 - inset, inset),
            src.getPixel(inset, sizePx - 1 - inset), src.getPixel(sizePx - 1 - inset, sizePx - 1 - inset),
        ).filter { Color.alpha(it) > 128 }
        val bg: Int? = if (corners.isEmpty()) null else {
            var r = 0; var g = 0; var b = 0
            corners.forEach { r += Color.red(it); g += Color.green(it); b += Color.blue(it) }
            Color.rgb(r / corners.size, g / corners.size, b / corners.size)
        }

        val out = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
        val c2 = Canvas(out)

        // Subtle depth: a soft shadow peeking out below the tile.
        c2.save()
        c2.translate(0f, sizePx * 0.03f)
        val shadow = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.argb(46, 0, 0, 0)
            maskFilter = BlurMaskFilter(sizePx * 0.035f, BlurMaskFilter.Blur.NORMAL)
        }
        c2.drawPath(squircle, shadow)
        c2.restore()

        c2.save()
        c2.clipPath(squircle)
        if (bg != null) {
            val light = Color.rgb(
                (Color.red(bg) + (255 - Color.red(bg)) * 0.38f).toInt(),
                (Color.green(bg) + (255 - Color.green(bg)) * 0.38f).toInt(),
                (Color.blue(bg) + (255 - Color.blue(bg)) * 0.38f).toInt(),
            )
            val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                shader = LinearGradient(0f, 0f, 0f, sizePx.toFloat(), light, bg, Shader.TileMode.CLAMP)
            }
            c2.drawRect(0f, 0f, sizePx.toFloat(), sizePx.toFloat(), bgPaint)
        } else {
            c2.drawBitmap(src, Rect(0, 0, sizePx, sizePx), Rect(0, 0, sizePx, sizePx), null)
        }

        // The app's artwork, centred in the safe zone.
        val content = (sizePx * 0.68f).toInt()
        val offset = (sizePx - content) / 2
        val artPaint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        c2.drawBitmap(
            src,
            Rect(0, 0, sizePx, sizePx),
            Rect(offset, offset, offset + content, offset + content),
            artPaint,
        )

        // Faint top highlight for a gentle, clean depth.
        val hiPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f, 0f, 0f, sizePx * 0.45f,
                Color.argb(38, 255, 255, 255), Color.argb(0, 255, 255, 255),
                Shader.TileMode.CLAMP,
            )
        }
        c2.drawRect(0f, 0f, sizePx.toFloat(), sizePx * 0.45f, hiPaint)
        c2.restore()

        return BitmapDrawable(itemView.resources, out)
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
        icon.setImageDrawable(toRoundedIcon(app.icon, size))
        val lp = icon.layoutParams
        if (lp.width != size || lp.height != size) {
            lp.width = size
            lp.height = size
            icon.layoutParams = lp
        }
    }
}
