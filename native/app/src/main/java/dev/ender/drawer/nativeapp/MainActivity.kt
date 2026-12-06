package dev.ender.drawer.nativeapp

import android.app.role.RoleManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.drawable.Drawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.text.Editable
import android.text.TextWatcher
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.EditText
import android.widget.ImageView
import android.widget.TextView
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AlertDialog
import androidx.appcompat.app.AppCompatActivity
import com.google.android.material.color.DynamicColors
import androidx.recyclerview.widget.GridLayoutManager
import androidx.recyclerview.widget.RecyclerView
import java.util.Locale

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

    private val allApps = mutableListOf<AppEntry>()
    private var query: String = ""
    private var sortMode: SortMode = SortMode.RECENT
    private var hidden: MutableSet<String> = linkedSetOf()
    private var iconSizeDp: Int = 54

    private val appAdapter = AppsAdapter(
        onClick = { launchApp(it) },
        onLongClick = { showAppMenu(it) },
        iconSizeDp = { iconSizeDp }
    )

    private val roleLauncher = registerForActivityResult(ActivityResultContracts.StartActivityForResult()) {
        refreshHomeButton()
    }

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

        appsView.layoutManager = GridLayoutManager(this, 4)
        appsView.adapter = appAdapter
        appsView.itemAnimator = null
        appsView.setHasFixedSize(true)
        appsView.setItemViewCacheSize(20)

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
        loadApps()
    }

    override fun onResume() {
        super.onResume()
        refreshHomeButton()
        // Keep UI responsive; don't reload all icons on every resume.
        if (allApps.isNotEmpty()) applyFilter()
    }

    private fun loadPrefs() {
        sortMode = runCatching { SortMode.valueOf(prefs.getString("sort_mode", SortMode.RECENT.name)!!) }
            .getOrDefault(SortMode.RECENT)
        hidden = (prefs.getStringSet("hidden", emptySet()) ?: emptySet()).toMutableSet()
        iconSizeDp = prefs.getInt("icon_size_dp", 54).coerceIn(40, 72)
    }

    private fun saveHidden() {
        prefs.edit().putStringSet("hidden", hidden.toSet()).apply()
    }

    private fun updateSortLabel() {
        sortBtn.text = if (sortMode == SortMode.RECENT) "Sort: Recent" else "Sort: A-Z"
    }

    private val iconCache = HashMap<String, Drawable>()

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
                val icon = iconCache[pkg] ?: defaultIcon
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
                val icon = runCatching {
                    val i = pm.getLaunchIntentForPackage(pkg)
                    if (i != null) pm.getActivityIcon(i) else pm.getApplicationIcon(pkg)
                }.getOrNull() ?: continue
                iconCache[pkg] = icon
                val idx = allApps.indexOfFirst { it.id == pkg }
                if (idx >= 0) {
                    val old = allApps[idx]
                    allApps[idx] = old.copy(icon = icon)
                    changed = true
                }
            }
            if (changed) {
                runOnUiThread { applyFilter() }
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

    private fun launchApp(app: AppEntry) {
        val intent = packageManager.getLaunchIntentForPackage(app.id) ?: return
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        val now = System.currentTimeMillis()
        app.lastOpened = now
        prefs.edit().putLong("last_opened_${app.id}", now).apply()
        startActivity(intent)
    }

    private fun showAppMenu(app: AppEntry) {
        val items = arrayOf("App info", "Hide", "Uninstall")
        AlertDialog.Builder(this)
            .setTitle(app.name)
            .setItems(items) { _, which ->
                when (which) {
                    0 -> openAppInfo(app.id)
                    1 -> hideApp(app)
                    2 -> uninstallApp(app.id)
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
            "Refresh apps",
            "Settings"
        )
        AlertDialog.Builder(this)
            .setTitle("Drawer")
            .setItems(items) { _, which ->
                when (which) {
                    0 -> showHiddenApps()
                    1 -> showIconSizeDialog()
                    2 -> loadApps()
                    3 -> showSettings()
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
        }
        AlertDialog.Builder(this)
            .setTitle("Settings")
            .setMessage(msg)
            .setPositiveButton("Set as Home") { _, _ -> requestDefaultHome() }
            .setNeutralButton("Close", null)
            .show()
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
    private val onClick: (AppEntry) -> Unit,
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
    private val onClick: (AppEntry) -> Unit,
    private val onLongClick: (AppEntry) -> Unit,
    private val iconSizeDp: () -> Int,
) : RecyclerView.ViewHolder(v) {
    private val icon: ImageView = v.findViewById(R.id.icon)
    private val name: TextView = v.findViewById(R.id.name)
    private var item: AppEntry? = null
    init {
        v.setOnClickListener { item?.let(onClick) }
        v.setOnLongClickListener { item?.let(onLongClick); true }
    }
    fun bind(app: AppEntry) {
        item = app
        name.text = app.name
        icon.setImageDrawable(app.icon)
        val size = (iconSizeDp() * itemView.resources.displayMetrics.density).toInt()
        val lp = icon.layoutParams
        if (lp.width != size || lp.height != size) {
            lp.width = size
            lp.height = size
            icon.layoutParams = lp
        }
    }
}
