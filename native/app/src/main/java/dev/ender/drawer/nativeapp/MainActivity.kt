package dev.ender.drawer.nativeapp

import android.app.AppOpsManager
import android.app.role.RoleManager
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.graphics.drawable.Drawable
import android.os.Build
import android.os.Bundle
import android.os.Process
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
import androidx.appcompat.app.AppCompatActivity
import androidx.recyclerview.widget.GridLayoutManager
import androidx.recyclerview.widget.RecyclerView
import java.util.Locale

data class AppEntry(
    val id: String,
    val name: String,
    val icon: Drawable,
    val installTime: Long,
    val updateTime: Long,
    var lastUsed: Long = 0L,
)

enum class SortMode { RECENT, NAME }

class MainActivity : AppCompatActivity() {
    private lateinit var appsView: RecyclerView
    private lateinit var search: EditText
    private lateinit var status: TextView
    private lateinit var count: TextView
    private lateinit var homeBtn: TextView
    private lateinit var sortBtn: TextView

    private val allApps = mutableListOf<AppEntry>()
    private var query: String = ""
    private var sortMode: SortMode = SortMode.RECENT

    private val appAdapter = AppsAdapter { launchApp(it) }
    private val roleLauncher = registerForActivityResult(ActivityResultContracts.StartActivityForResult()) {
        refreshHomeButton()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        appsView = findViewById(R.id.apps)
        search = findViewById(R.id.search)
        status = findViewById(R.id.status)
        count = findViewById(R.id.count)
        homeBtn = findViewById(R.id.homeBtn)
        sortBtn = findViewById(R.id.sortBtn)

        appsView.layoutManager = GridLayoutManager(this, 4)
        appsView.adapter = appAdapter
        appsView.itemAnimator = null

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
            updateSortLabel()
            applyFilter()
        }

        updateSortLabel()
        loadApps()
    }

    override fun onResume() {
        super.onResume()
        refreshHomeButton()
        // Refresh usage-based order when returning (no-op if permission not granted).
        if (sortMode == SortMode.RECENT && allApps.isNotEmpty()) {
            Thread {
                applyUsageStats(allApps)
                runOnUiThread { applyFilter() }
            }.start()
        }
    }

    private fun updateSortLabel() {
        sortBtn.text = if (sortMode == SortMode.RECENT) "Sort: Recent" else "Sort: A-Z"
    }

    private fun loadApps() {
        status.text = "Loading apps…"
        Thread {
            val pm = packageManager
            val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
            val resolved = pm.queryIntentActivities(intent, 0)
            val seen = HashSet<String>()
            val list = mutableListOf<AppEntry>()
            for (ri in resolved) {
                val ai = ri.activityInfo ?: continue
                val pkg = ai.packageName ?: continue
                if (!seen.add(pkg)) continue
                if (pkg == packageName) continue
                val label = ai.loadLabel(pm)?.toString()?.ifBlank { pkg } ?: pkg
                val icon = ai.loadIcon(pm) ?: pm.defaultActivityIcon
                val pi = runCatching { pm.getPackageInfo(pkg, 0) }.getOrNull()
                val installTime = pi?.firstInstallTime ?: 0L
                val updateTime = pi?.lastUpdateTime ?: 0L
                list.add(AppEntry(pkg, label, icon, installTime, updateTime))
            }
            applyUsageStats(list)
            runOnUiThread {
                allApps.clear()
                allApps.addAll(list)
                status.text = ""
                applyFilter()
            }
        }.start()
    }

    private fun hasUsageAccess(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName)
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName)
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun applyUsageStats(list: MutableList<AppEntry>) {
        if (!hasUsageAccess()) return
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val end = System.currentTimeMillis()
        val begin = end - 1000L * 60L * 60L * 24L * 30L // 30 days
        val stats = runCatching { usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, begin, end) }.getOrNull() ?: return
        val byPkg = HashMap<String, Long>()
        for (s in stats) {
            val p = s.packageName ?: continue
            val t = s.lastTimeUsed
            val prev = byPkg[p] ?: 0L
            if (t > prev) byPkg[p] = t
        }
        for (app in list) {
            app.lastUsed = byPkg[app.id] ?: 0L
        }
    }

    private fun applyFilter() {
        val q = query.trim().lowercase(Locale.getDefault())
        val filtered = allApps.filter { app ->
            q.isEmpty() || app.name.lowercase(Locale.getDefault()).contains(q) || app.id.lowercase(Locale.getDefault()).contains(q)
        }.sortedWith(
            when (sortMode) {
                SortMode.RECENT -> compareByDescending<AppEntry> { it.lastUsed }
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
        startActivity(intent)
    }

    private fun isDefaultHome(): Boolean {
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val resolved = packageManager.resolveActivity(intent, android.content.pm.PackageManager.MATCH_DEFAULT_ONLY)
        return resolved?.activityInfo?.packageName == packageName
    }

    private fun refreshHomeButton() {
        val home = isDefaultHome()
        homeBtn.text = if (home) "Home app ✓" else "Set as Home"
        homeBtn.setBackgroundResource(if (home) R.drawable.chip_bg_selected else R.drawable.chip_bg)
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

class AppsAdapter(private val onClick: (AppEntry) -> Unit) : RecyclerView.Adapter<AppVH>() {
    private val items = mutableListOf<AppEntry>()
    fun submit(list: List<AppEntry>) {
        items.clear()
        items.addAll(list)
        notifyDataSetChanged()
    }
    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): AppVH {
        val v = LayoutInflater.from(parent.context).inflate(R.layout.item_app, parent, false)
        return AppVH(v, onClick)
    }
    override fun getItemCount() = items.size
    override fun onBindViewHolder(holder: AppVH, position: Int) = holder.bind(items[position])
}

class AppVH(v: View, private val onClick: (AppEntry) -> Unit) : RecyclerView.ViewHolder(v) {
    private val icon: ImageView = v.findViewById(R.id.icon)
    private val name: TextView = v.findViewById(R.id.name)
    private var item: AppEntry? = null
    init { v.setOnClickListener { item?.let(onClick) } }
    fun bind(app: AppEntry) {
        item = app
        name.text = app.name
        icon.setImageDrawable(app.icon)
    }
}
