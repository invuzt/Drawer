package dev.ender.drawer.nativeapp

import android.app.role.RoleManager
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.graphics.drawable.Drawable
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
import androidx.appcompat.app.AppCompatActivity
import androidx.recyclerview.widget.GridLayoutManager
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import java.util.Locale

data class AppEntry(
    val id: String,
    val name: String,
    val category: String,
    val icon: Drawable,
)

class MainActivity : AppCompatActivity() {
    private lateinit var appsView: RecyclerView
    private lateinit var categoriesView: RecyclerView
    private lateinit var search: EditText
    private lateinit var status: TextView
    private lateinit var homeBtn: TextView

    private val allApps = mutableListOf<AppEntry>()
    private var selectedCategory: String = ""
    private var query: String = ""

    private val appAdapter = AppsAdapter { launchApp(it) }
    private val categoryAdapter = CategoryAdapter { selectCategory(it) }

    private val roleLauncher = registerForActivityResult(ActivityResultContracts.StartActivityForResult()) {
        refreshHomeButton()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        appsView = findViewById(R.id.apps)
        categoriesView = findViewById(R.id.categories)
        search = findViewById(R.id.search)
        status = findViewById(R.id.status)
        homeBtn = findViewById(R.id.homeBtn)

        appsView.layoutManager = GridLayoutManager(this, 4)
        appsView.adapter = appAdapter

        categoriesView.layoutManager = LinearLayoutManager(this, LinearLayoutManager.HORIZONTAL, false)
        categoriesView.adapter = categoryAdapter

        search.addTextChangedListener(object : TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) {}
            override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) {
                query = s?.toString().orEmpty()
                applyFilter()
            }
            override fun afterTextChanged(s: Editable?) {}
        })

        homeBtn.setOnClickListener { requestDefaultHome() }

        loadApps()
    }

    override fun onResume() {
        super.onResume()
        refreshHomeButton()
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
                val cat = categoryFor(ai.applicationInfo)
                list.add(AppEntry(pkg, label, cat, icon))
            }
            list.sortBy { it.name.lowercase(Locale.getDefault()) }
            runOnUiThread {
                allApps.clear()
                allApps.addAll(list)
                rebuildCategories()
                applyFilter()
            }
        }.start()
    }

    private fun categoryFor(info: ApplicationInfo?): String {
        val cat = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) info?.category ?: -1 else -1
        return when (cat) {
            ApplicationInfo.CATEGORY_GAME -> "Games"
            ApplicationInfo.CATEGORY_AUDIO, ApplicationInfo.CATEGORY_VIDEO, ApplicationInfo.CATEGORY_IMAGE -> "Media"
            ApplicationInfo.CATEGORY_SOCIAL -> "Communication"
            ApplicationInfo.CATEGORY_NEWS, ApplicationInfo.CATEGORY_MAPS -> "Internet"
            ApplicationInfo.CATEGORY_PRODUCTIVITY -> "Utilities"
            else -> "Other"
        }
    }

    private fun rebuildCategories() {
        val cats = linkedSetOf<String>()
        for (app in allApps) cats.add(app.category)
        val order = listOf("Communication", "Internet", "Games", "Media", "Utilities", "Other")
        val sorted = cats.sortedBy { order.indexOf(it).let { i -> if (i == -1) 99 else i } }
        val items = mutableListOf(CategoryItem("", "All", selectedCategory.isEmpty()))
        for (c in sorted) items.add(CategoryItem(c, c, c == selectedCategory))
        categoryAdapter.submit(items)
    }

    private fun applyFilter() {
        val q = query.trim().lowercase(Locale.getDefault())
        val filtered = allApps.filter { app ->
            val catOk = selectedCategory.isEmpty() || app.category == selectedCategory
            val qOk = q.isEmpty() || app.name.lowercase(Locale.getDefault()).contains(q) || app.id.lowercase(Locale.getDefault()).contains(q)
            catOk && qOk
        }
        appAdapter.submit(filtered)
        status.text = "${filtered.size} apps"
    }

    private fun selectCategory(id: String) {
        selectedCategory = id
        rebuildCategories()
        applyFilter()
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

data class CategoryItem(val id: String, val name: String, val selected: Boolean)

class CategoryAdapter(private val onClick: (String) -> Unit) : RecyclerView.Adapter<CategoryVH>() {
    private val items = mutableListOf<CategoryItem>()
    fun submit(list: List<CategoryItem>) {
        items.clear()
        items.addAll(list)
        notifyDataSetChanged()
    }
    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): CategoryVH {
        val v = LayoutInflater.from(parent.context).inflate(R.layout.item_category, parent, false)
        return CategoryVH(v, onClick)
    }
    override fun getItemCount() = items.size
    override fun onBindViewHolder(holder: CategoryVH, position: Int) = holder.bind(items[position])
}

class CategoryVH(v: View, private val onClick: (String) -> Unit) : RecyclerView.ViewHolder(v) {
    private val name: TextView = v.findViewById(R.id.name)
    private var id: String = ""
    init { v.setOnClickListener { onClick(id) } }
    fun bind(item: CategoryItem) {
        id = item.id
        name.text = item.name
        name.setBackgroundResource(if (item.selected) R.drawable.chip_bg_selected else R.drawable.chip_bg)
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
