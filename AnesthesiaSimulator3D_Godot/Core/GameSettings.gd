extends RefCounted

# Persistent user settings (user://settings.cfg). Used by the main menu and by the game scene.

const PATH := "user://settings.cfg"
const DEFAULTS := {
    "master_volume": 0.8,     # 0.0 .. 1.0 (applied to the Master bus; sound effects arrive in a later version)
    "quality": 1,             # 0 = low, 1 = high (3D anti-aliasing and live-screen resolution)
    "look_sensitivity": 1.0,  # touch / mouse look multiplier
    "debug_collisions": false, # developer: draw collision boxes and interaction areas
    "alarm_sound": true,      # monitor alarm tones
    "guided_hints": true      # show next-step clinical guidance hints (instructors can hide this)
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
