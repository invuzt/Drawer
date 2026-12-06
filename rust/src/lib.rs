slint::include_modules!();

mod apps;
mod model;

use slint::{ComponentHandle, ModelRc, SharedString};
use std::cell::RefCell;
use std::rc::Rc;

struct State {
    all_apps: Vec<apps::AppEntry>,
    category: String,
}

fn refresh(ui: &AppWindow, state: &State) {
    let query = ui.get_query().to_string();
    let filtered = model::filter_apps(&state.all_apps, &query, &state.category);
    let tiles: Vec<AppTile> = filtered
        .iter()
        .map(|a| AppTile {
            id: a.id.clone().into(),
            name: a.name.clone().into(),
            icon: a.icon.clone(),
        })
        .collect();
    ui.set_apps(ModelRc::new(slint::VecModel::from(tiles)));
    ui.set_categories(model::categories(&state.all_apps, &state.category));
    ui.set_status(SharedString::from(format!("{} apps", filtered.len())));
    ui.set_is_home(apps::is_default_home());
}

fn load_and_show(ui: &AppWindow, state: &Rc<RefCell<State>>) {
    ui.set_status("Loading apps…".into());
    match apps::load_apps() {
        Ok(list) => {
            state.borrow_mut().all_apps = list;
        }
        Err(e) => {
            ui.set_status(format!("Failed to load apps: {e}").into());
        }
    }
    refresh(ui, &state.borrow());
}

#[cfg(target_os = "android")]
#[no_mangle]
fn android_main(app: slint::android::AndroidApp) {
    android_logger::init_once(
        android_logger::Config::default().with_max_level(log::LevelFilter::Info),
    );
    slint::android::init(app).unwrap();

    let ui = AppWindow::new().unwrap();
    let state = Rc::new(RefCell::new(State {
        all_apps: Vec::new(),
        category: String::new(),
    }));

    {
        let ui_weak = ui.as_weak();
        let state = state.clone();
        ui.on_search(move |_q| {
            if let Some(ui) = ui_weak.upgrade() {
                refresh(&ui, &state.borrow());
            }
        });
    }
    {
        let ui_weak = ui.as_weak();
        let state = state.clone();
        ui.on_select_category(move |id| {
            let mut s = state.borrow_mut();
            s.category = id.to_string();
            drop(s);
            if let Some(ui) = ui_weak.upgrade() {
                refresh(&ui, &state.borrow());
            }
        });
    }
    {
        let ui_weak = ui.as_weak();
        ui.on_launch(move |id| {
            let pkg = id.to_string();
            log::info!("launch {pkg}");
            if let Err(e) = apps::launch_app(&pkg) {
                log::error!("launch failed: {e}");
                if let Some(ui) = ui_weak.upgrade() {
                    ui.set_status(format!("Can't open {pkg}: {e}").into());
                }
            }
        });
    }
    {
        let ui_weak = ui.as_weak();
        let state = state.clone();
        ui.on_request_home(move || {
            match apps::request_default_home() {
                Ok(()) => {}
                Err(e) => log::error!("request home: {e}"),
            }
            // Refresh after returning from chooser.
            if let Some(ui) = ui_weak.upgrade() {
                refresh(&ui, &state.borrow());
            }
        });
    }

    load_and_show(&ui, &state);
    ui.run().unwrap();
}

// Host build stub so `cargo check` can work on non-Android when deps allow.
#[cfg(not(target_os = "android"))]
pub fn main() {}
