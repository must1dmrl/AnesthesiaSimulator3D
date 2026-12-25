extends RefCounted

# Persistent user settings (user://settings.cfg). Used by the main menu and by the game scene.

const PATH := "user://settings.cfg"
const UI_SCALE_PRESETS := [
    {"label": "Küçük (%90)", "value": 0.90},
    {"label": "Normal (%100)", "value": 1.00},
    {"label": "Büyük • Telefon (%115)", "value": 1.15},
    {"label": "Çok Büyük (%128)", "value": 1.28},
]

const DEFAULTS := {
    "master_volume": 0.8,      # 0.0 .. 1.0 (applied to the Master bus)
    "quality": 1,              # 0 = low, 1 = high (3D anti-aliasing and live-screen resolution)
    "look_sensitivity": 1.0,   # touch / mouse look multiplier
    "debug_collisions": false, # developer: draw collision boxes and interaction areas
    "alarm_sound": true,       # monitor alarm tones
    "guided_hints": true,      # show next-step clinical guidance hints (instructors can hide this)
    "ui_scale": 1.15,          # mobile-friendly UI & text scale factor (0.90 .. 1.28)
    "onboarding_seen": false,  # whether the first-time welcome guide has been shown
}


static func load_settings() -> Dictionary:
    var result: Dictionary = DEFAULTS.duplicate()
    var cfg := ConfigFile.new()
    if cfg.load(PATH) == OK:
        for key in DEFAULTS.keys():
            result[key] = cfg.get_value("game", key, DEFAULTS[key])
    return result


static func save_settings(values: Dictionary) -> void:
    var cfg := ConfigFile.new()
    for key in DEFAULTS.keys():
        cfg.set_value("game", key, values.get(key, DEFAULTS[key]))
    cfg.save(PATH)


static func apply_settings(values: Dictionary, viewport: Viewport) -> void:
    var volume := clampf(float(values.get("master_volume", 0.8)), 0.0, 1.0)
    AudioServer.set_bus_volume_db(0, -80.0 if volume <= 0.001 else linear_to_db(volume))
    if viewport != null:
        if int(values.get("quality", 1)) >= 1:
            viewport.msaa_3d = Viewport.MSAA_2X
        else:
            viewport.msaa_3d = Viewport.MSAA_DISABLED
        var scale_val := clampf(float(values.get("ui_scale", 1.15)), 0.85, 1.35)
        if viewport is Window:
            (viewport as Window).content_scale_factor = scale_val
        elif viewport.get_window() != null:
            viewport.get_window().content_scale_factor = scale_val
