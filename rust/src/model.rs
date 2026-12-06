use crate::apps::AppEntry;
use crate::{AppTile, CategoryChip};
use slint::{ModelRc, VecModel};

pub fn categories(apps: &[AppEntry], selected: &str) -> ModelRc<CategoryChip> {
    let mut names: Vec<String> = Vec::new();
    for a in apps {
        if !names.iter().any(|n| n == &a.category) {
            names.push(a.category.clone());
        }
    }
    // Stable preferred order, then any unknowns.
    let order = ["Communication", "Internet", "Games", "Media", "Utilities", "Other"];
    names.sort_by_key(|n| order.iter().position(|o| o == n).unwrap_or(99));
    let mut out: Vec<CategoryChip> = Vec::with_capacity(names.len() + 1);
    out.push(CategoryChip {
        id: "".into(),
        name: "All".into(),
        selected: selected.is_empty(),
    });
    for n in names {
        out.push(CategoryChip {
            id: n.clone().into(),
            name: n.clone().into(),
            selected: n == selected,
        });
    }
    ModelRc::new(VecModel::from(out))
}

pub fn filter_apps<'a>(apps: &'a [AppEntry], query: &str, category: &str) -> Vec<&'a AppEntry> {
    let q = query.trim().to_lowercase();
    apps.iter()
        .filter(|a| {
            let cat_ok = category.is_empty() || a.category == category;
            let q_ok = q.is_empty()
                || a.name.to_lowercase().contains(&q)
                || a.id.to_lowercase().contains(&q);
            cat_ok && q_ok
        })
        .collect()
}
