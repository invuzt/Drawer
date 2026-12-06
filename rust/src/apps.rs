use jni::objects::{JObject, JValue};
use jni::sys::{jint, jobject};
use jni::{JNIEnv, JavaVM};
use slint::{Image, Rgba8Pixel, SharedPixelBuffer};
use std::collections::HashMap;

#[derive(Clone)]
pub struct AppEntry {
    pub id: String,      // package name
    pub name: String,
    pub category: String,
    pub icon: Image,
}

fn with_jvm<F, R>(f: F) -> Result<R, String>
where
    F: for<'a> FnOnce(&mut JNIEnv<'a>, &JObject<'a>) -> Result<R, String>,
{
    let ctx = ndk_context::android_context();
    let vm = unsafe { JavaVM::from_raw(ctx.vm().cast()) }.map_err(|e| format!("JavaVM: {e}"))?;
    let mut env = vm
        .attach_current_thread()
        .map_err(|e| format!("attach_current_thread: {e}"))?;
    let activity = unsafe { JObject::from_raw(ctx.context() as jobject) };
    // Do NOT delete activity ref (ndk-context owns it); we just borrow it.
    let res = f(&mut env, &activity);
    // Prevent Drop from deleting the borrowed global/context ref.
    std::mem::forget(activity);
    res
}

fn jstring_to_string(env: &mut JNIEnv<'_>, obj: &JObject<'_>) -> String {
    if obj.is_null() {
        return String::new();
    }
    // Borrow the local ref as a JString without deleting it on drop.
    let jstr = unsafe { jni::objects::JString::from_raw(obj.as_raw() as _) };
    let out = unsafe { env.get_string(&jstr) }
        .map(|v| v.to_string_lossy().into_owned())
        .unwrap_or_default();
    let _ = jstr.into_raw();
    out
}

fn category_for(env: &mut JNIEnv<'_>, pm: &JObject<'_>, package: &str) -> String {
    // ApplicationInfo category (API 26+). FALLBACK: "Other".
    let Ok(pkg_j) = env.new_string(package) else { return "Other".into(); };
    let info = env
        .call_method(
            pm,
            "getApplicationInfo",
            "(Ljava/lang/String;I)Landroid/content/pm/ApplicationInfo;",
            &[JValue::Object(&pkg_j.into()), JValue::Int(0)],
        )
        .and_then(|v| v.l());
    let Ok(info) = info else { return "Other".into(); };
    if info.is_null() {
        return "Other".into();
    }
    let cat = env
        .get_field(&info, "category", "I")
        .and_then(|v| v.i())
        .unwrap_or(-1);
    let _ = env.delete_local_ref(info);
    match cat {
        // CATEGORY_GAME = 0
        0 => "Games".into(),
        // CATEGORY_AUDIO = 1
        1 => "Media".into(),
        // CATEGORY_VIDEO = 2
        2 => "Media".into(),
        // CATEGORY_IMAGE = 3
        3 => "Media".into(),
        // CATEGORY_SOCIAL = 4
        4 => "Communication".into(),
        // CATEGORY_NEWS = 5
        5 => "Internet".into(),
        // CATEGORY_MAPS = 6
        6 => "Internet".into(),
        // CATEGORY_PRODUCTIVITY = 7
        7 => "Utilities".into(),
        _ => "Other".into(),
    }
}

fn drawable_to_image(env: &mut JNIEnv<'_>, drawable: &JObject<'_>) -> Option<Image> {
    if drawable.is_null() {
        return None;
    }
    let size: jint = 96;
    // Bitmap.Config.ARGB_8888
    let config_class = env.find_class("android/graphics/Bitmap$Config").ok()?;
    let argb = env
        .get_static_field(config_class, "ARGB_8888", "Landroid/graphics/Bitmap$Config;")
        .ok()?
        .l()
        .ok()?;

    let bitmap_class = env.find_class("android/graphics/Bitmap").ok()?;
    let bitmap = env
        .call_static_method(
            bitmap_class,
            "createBitmap",
            "(IILandroid/graphics/Bitmap$Config;)Landroid/graphics/Bitmap;",
            &[JValue::Int(size), JValue::Int(size), JValue::Object(&argb)],
        )
        .ok()?
        .l()
        .ok()?;
    if bitmap.is_null() {
        return None;
    }

    // Canvas canvas = new Canvas(bitmap)
    let canvas_class = env.find_class("android/graphics/Canvas").ok()?;
    let canvas = env
        .new_object(canvas_class, "(Landroid/graphics/Bitmap;)V", &[JValue::Object(&bitmap)])
        .ok()?;

    // drawable.setBounds(0,0,size,size)
    let _ = env.call_method(
        drawable,
        "setBounds",
        "(IIII)V",
        &[JValue::Int(0), JValue::Int(0), JValue::Int(size), JValue::Int(size)],
    );
    // drawable.draw(canvas)
    let _ = env.call_method(drawable, "draw", "(Landroid/graphics/Canvas;)V", &[JValue::Object(&canvas)]);

    // int[] pixels = new int[size*size]
    let count = (size * size) as i32;
    let pixels = env.new_int_array(count).ok()?;
    // bitmap.getPixels(pixels, 0, size, 0, 0, size, size)
    let pixels_jobj = unsafe { JObject::from_raw(pixels.as_raw() as _) };
    let _ = env.call_method(
        &bitmap,
        "getPixels",
        "([IIIIIII)V",
        &[
            JValue::Object(&pixels_jobj),
            JValue::Int(0),
            JValue::Int(size),
            JValue::Int(0),
            JValue::Int(0),
            JValue::Int(size),
            JValue::Int(size),
        ],
    );
    std::mem::forget(pixels_jobj);

    let mut buf = vec![0i32; count as usize];
    env.get_int_array_region(&pixels, 0, &mut buf).ok()?;

    let mut rgba = SharedPixelBuffer::<Rgba8Pixel>::new(size as u32, size as u32);
    let slice = rgba.make_mut_slice();
    for (i, px) in buf.iter().enumerate() {
        let argb = *px as u32;
        let a = ((argb >> 24) & 0xff) as u8;
        let r = ((argb >> 16) & 0xff) as u8;
        let g = ((argb >> 8) & 0xff) as u8;
        let b = (argb & 0xff) as u8;
        // Premultiply for Slint
        let (r, g, b) = if a == 255 {
            (r, g, b)
        } else {
            (
                ((r as u16 * a as u16) / 255) as u8,
                ((g as u16 * a as u16) / 255) as u8,
                ((b as u16 * a as u16) / 255) as u8,
            )
        };
        slice[i] = Rgba8Pixel { r, g, b, a };
    }

    // Locals are freed by the caller's push_local_frame/pop_local_frame.
    let _ = (bitmap, canvas, argb, pixels);
    Some(Image::from_rgba8_premultiplied(rgba))
}

pub fn load_apps() -> Result<Vec<AppEntry>, String> {
    with_jvm(|env, activity| {
        // PackageManager pm = activity.getPackageManager();
        let pm = env
            .call_method(activity, "getPackageManager", "()Landroid/content/pm/PackageManager;", &[])
            .map_err(|e| format!("getPackageManager: {e}"))?
            .l()
            .map_err(|e| format!("pm obj: {e}"))?;

        // Intent intent = new Intent(Intent.ACTION_MAIN);
        let intent_class = env.find_class("android/content/Intent").map_err(|e| format!("Intent: {e}"))?;
        let action_main = env.new_string("android.intent.action.MAIN").map_err(|e| format!("{e}"))?;
        let intent = env
            .new_object(&intent_class, "(Ljava/lang/String;)V", &[JValue::Object(&action_main.into())])
            .map_err(|e| format!("new Intent: {e}"))?;
        let cat_launcher = env.new_string("android.intent.category.LAUNCHER").map_err(|e| format!("{e}"))?;
        let _ = env
            .call_method(
                &intent,
                "addCategory",
                "(Ljava/lang/String;)Landroid/content/Intent;",
                &[JValue::Object(&cat_launcher.into())],
            )
            .map_err(|e| format!("addCategory: {e}"))?;

        // List<ResolveInfo> list = pm.queryIntentActivities(intent, 0);
        let list = env
            .call_method(
                &pm,
                "queryIntentActivities",
                "(Landroid/content/Intent;I)Ljava/util/List;",
                &[JValue::Object(&intent), JValue::Int(0)],
            )
            .map_err(|e| format!("queryIntentActivities: {e}"))?
            .l()
            .map_err(|e| format!("{e}"))?;

        let size = env.call_method(&list, "size", "()I", &[]).map_err(|e| format!("{e}"))?.i().unwrap_or(0);
        let mut apps = Vec::with_capacity(size as usize);
        let mut seen: HashMap<String, bool> = HashMap::new();

        for i in 0..size {
            // local frame per item to avoid ref table exhaustion
            env.push_local_frame(32).map_err(|e| format!("push_local_frame: {e}"))?;

            let resolve = match env.call_method(&list, "get", "(I)Ljava/lang/Object;", &[JValue::Int(i)]) {
                Ok(v) => match v.l() { Ok(o) => o, Err(_) => { let _ = unsafe { env.pop_local_frame(&JObject::null()) }; continue; } },
                Err(_) => { let _ = unsafe { env.pop_local_frame(&JObject::null()) }; continue; }
            };
            let activity_info = match env.get_field(&resolve, "activityInfo", "Landroid/content/pm/ActivityInfo;") {
                Ok(v) => match v.l() { Ok(o) => o, Err(_) => { let _ = unsafe { env.pop_local_frame(&JObject::null()) }; continue; } },
                Err(_) => { let _ = unsafe { env.pop_local_frame(&JObject::null()) }; continue; }
            };
            if activity_info.is_null() {
                let _ = unsafe { env.pop_local_frame(&JObject::null()) };
                continue;
            }
            let pkg_obj = match env.get_field(&activity_info, "packageName", "Ljava/lang/String;") {
                Ok(v) => match v.l() { Ok(o) => o, Err(_) => { let _ = unsafe { env.pop_local_frame(&JObject::null()) }; continue; } },
                Err(_) => { let _ = unsafe { env.pop_local_frame(&JObject::null()) }; continue; }
            };
            let package = jstring_to_string(env, &pkg_obj);
            if package.is_empty() || seen.insert(package.clone(), true).is_some() {
                let _ = unsafe { env.pop_local_frame(&JObject::null()) };
                continue;
            }
            // skip self
            if package == "dev.ender.drawer.rust" {
                let _ = unsafe { env.pop_local_frame(&JObject::null()) };
                continue;
            }

            // label
            let label_obj = env
                .call_method(&activity_info, "loadLabel", "(Landroid/content/pm/PackageManager;)Ljava/lang/CharSequence;", &[JValue::Object(&pm)])
                .and_then(|v| v.l())
                .unwrap_or(JObject::null());
            let name = if label_obj.is_null() {
                package.clone()
            } else {
                let s = env.call_method(&label_obj, "toString", "()Ljava/lang/String;", &[])
                    .and_then(|v| v.l())
                    .unwrap_or(JObject::null());
                let n = jstring_to_string(env, &s);
                if n.is_empty() { package.clone() } else { n }
            };

            // icon
            let icon = env
                .call_method(&activity_info, "loadIcon", "(Landroid/content/pm/PackageManager;)Landroid/graphics/drawable/Drawable;", &[JValue::Object(&pm)])
                .and_then(|v| v.l())
                .ok()
                .and_then(|d| drawable_to_image(env, &d))
                .unwrap_or_else(|| Image::default());

            let category = category_for(env, &pm, &package);

            apps.push(AppEntry { id: package, name, category, icon });
            let _ = unsafe { env.pop_local_frame(&JObject::null()) };
        }

        apps.sort_by(|a, b| a.name.to_lowercase().cmp(&b.name.to_lowercase()));
        let _ = env.delete_local_ref(list);
        let _ = env.delete_local_ref(intent);
        let _ = env.delete_local_ref(pm);
        Ok(apps)
    })
}

pub fn launch_app(package: &str) -> Result<(), String> {
    with_jvm(|env, activity| {
        let pm = env
            .call_method(activity, "getPackageManager", "()Landroid/content/pm/PackageManager;", &[])
            .map_err(|e| format!("pm: {e}"))?
            .l()
            .map_err(|e| format!("{e}"))?;
        let pkg_j = env.new_string(package).map_err(|e| format!("{e}"))?;
        let intent = env
            .call_method(
                &pm,
                "getLaunchIntentForPackage",
                "(Ljava/lang/String;)Landroid/content/Intent;",
                &[JValue::Object(&pkg_j.into())],
            )
            .map_err(|e| format!("getLaunchIntentForPackage: {e}"))?
            .l()
            .map_err(|e| format!("{e}"))?;
        if intent.is_null() {
            return Err("No launch intent".into());
        }
        let _ = env.call_method(
            &intent,
            "addFlags",
            "(I)Landroid/content/Intent;",
            &[JValue::Int(0x10000000)], // FLAG_ACTIVITY_NEW_TASK
        );
        env.call_method(
            activity,
            "startActivity",
            "(Landroid/content/Intent;)V",
            &[JValue::Object(&intent)],
        )
        .map_err(|e| format!("startActivity: {e}"))?;
        let _ = env.delete_local_ref(intent);
        let _ = env.delete_local_ref(pm);
        Ok(())
    })
}

pub fn is_default_home() -> bool {
    with_jvm(|env, activity| {
        let pm = env
            .call_method(activity, "getPackageManager", "()Landroid/content/pm/PackageManager;", &[])
            .map_err(|e| format!("{e}"))?
            .l()
            .map_err(|e| format!("{e}"))?;
        let intent_class = env.find_class("android/content/Intent").map_err(|e| format!("{e}"))?;
        let action_main = env.new_string("android.intent.action.MAIN").map_err(|e| format!("{e}"))?;
        let intent = env
            .new_object(&intent_class, "(Ljava/lang/String;)V", &[JValue::Object(&action_main.into())])
            .map_err(|e| format!("{e}"))?;
        let cat_home = env.new_string("android.intent.category.HOME").map_err(|e| format!("{e}"))?;
        let _ = env.call_method(&intent, "addCategory", "(Ljava/lang/String;)Landroid/content/Intent;", &[JValue::Object(&cat_home.into())]);
        let resolve = env
            .call_method(
                &pm,
                "resolveActivity",
                "(Landroid/content/Intent;I)Landroid/content/pm/ResolveInfo;",
                &[JValue::Object(&intent), JValue::Int(0x00010000)], // MATCH_DEFAULT_ONLY
            )
            .map_err(|e| format!("{e}"))?
            .l()
            .map_err(|e| format!("{e}"))?;
        if resolve.is_null() {
            let _ = env.delete_local_ref(intent);
            let _ = env.delete_local_ref(pm);
            return Ok(false);
        }
        let activity_info = env
            .get_field(&resolve, "activityInfo", "Landroid/content/pm/ActivityInfo;")
            .map_err(|e| format!("{e}"))?
            .l()
            .map_err(|e| format!("{e}"))?;
        if activity_info.is_null() {
            let _ = env.delete_local_ref(resolve);
            let _ = env.delete_local_ref(intent);
            let _ = env.delete_local_ref(pm);
            return Ok(false);
        }
        let pkg_obj = env
            .get_field(&activity_info, "packageName", "Ljava/lang/String;")
            .map_err(|e| format!("{e}"))?
            .l()
            .map_err(|e| format!("{e}"))?;
        let pkg = jstring_to_string(env, &pkg_obj);
        let _ = env.delete_local_ref(activity_info);
        let _ = env.delete_local_ref(pkg_obj);
        let _ = env.delete_local_ref(resolve);
        let _ = env.delete_local_ref(intent);
        let _ = env.delete_local_ref(pm);
        Ok(pkg == "dev.ender.drawer.rust")
    })
    .unwrap_or(false)
}

pub fn request_default_home() -> Result<(), String> {
    with_jvm(|env, activity| {
        // Try RoleManager (API 29+)
        let role_service = env.new_string("role").map_err(|e| format!("{e}"))?;
        let role_mgr = env
            .call_method(
                activity,
                "getSystemService",
                "(Ljava/lang/String;)Ljava/lang/Object;",
                &[JValue::Object(&role_service.into())],
            )
            .map_err(|e| format!("getSystemService: {e}"))?
            .l()
            .map_err(|e| format!("{e}"))?;

        if !role_mgr.is_null() {
            let role_home_str = env.new_string("android.app.role.HOME").map_err(|e| format!("{e}"))?;
            let role_home: JObject = role_home_str.into();
            let available = env
                .call_method(&role_mgr, "isRoleAvailable", "(Ljava/lang/String;)Z", &[JValue::Object(&role_home)])
                .and_then(|v| v.z())
                .unwrap_or(false);
            let held = env
                .call_method(&role_mgr, "isRoleHeld", "(Ljava/lang/String;)Z", &[JValue::Object(&role_home)])
                .and_then(|v| v.z())
                .unwrap_or(false);
            if available && !held {
                let intent = env
                    .call_method(
                        &role_mgr,
                        "createRequestRoleIntent",
                        "(Ljava/lang/String;)Landroid/content/Intent;",
                        &[JValue::Object(&role_home)],
                    )
                    .map_err(|e| format!("createRequestRoleIntent: {e}"))?
                    .l()
                    .map_err(|e| format!("{e}"))?;
                if !intent.is_null() {
                    env.call_method(
                        activity,
                        "startActivityForResult",
                        "(Landroid/content/Intent;I)V",
                        &[JValue::Object(&intent), JValue::Int(77)],
                    )
                    .map_err(|e| format!("startActivityForResult: {e}"))?;
                    let _ = env.delete_local_ref(intent);
                    let _ = env.delete_local_ref(role_mgr);
                    return Ok(());
                }
            }
            let _ = env.delete_local_ref(role_mgr);
        }

        // Fallback: open home settings
        let action = env.new_string("android.settings.HOME_SETTINGS").map_err(|e| format!("{e}"))?;
        let intent_class = env.find_class("android/content/Intent").map_err(|e| format!("{e}"))?;
        let intent = env
            .new_object(&intent_class, "(Ljava/lang/String;)V", &[JValue::Object(&action.into())])
            .map_err(|e| format!("{e}"))?;
        env.call_method(activity, "startActivity", "(Landroid/content/Intent;)V", &[JValue::Object(&intent)])
            .map_err(|e| format!("startActivity: {e}"))?;
        let _ = env.delete_local_ref(intent);
        Ok(())
    })
}
