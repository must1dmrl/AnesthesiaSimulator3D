extends Node3D

# ANESTEZİ SİMÜLATÖRÜ 3D - main menu
# A slowly orbiting 3D camera shows an operating-room corner (table, operating light, anaesthesia
# workstation and patient monitor with live waveforms). The menu, case list, settings and the case
# introduction screen are built in code on a CanvasLayer.

const GameSettingsScript = preload("res://Core/GameSettings.gd")
const GameSessionScript = preload("res://Core/GameSession.gd")
const CaseDataScript = preload("res://Core/CaseData.gd")
const MonitorScreenScript = preload("res://Simulation/MonitorScreen.gd")
const AudioManagerScript = preload("res://Core/AudioManager.gd")
const GuideOverlayScript = preload("res://UI/GuideOverlay.gd")

const GAME_SCENE := "res://Main.tscn"
const MODEL_DIR := "res://Assets/Models/"
const MODEL_TABLE := MODEL_DIR + "Operating_Table_opt.glb"
const MODEL_LIGHT := MODEL_DIR + "Double_Operating_Light_opt.glb"
const MODEL_WORKSTATION := MODEL_DIR + "Anesthesia_Workstation_opt.glb"
const MODEL_MONITOR := MODEL_DIR + "Patient_Monitor_opt.glb"

const ACCENT := Color("#4cf0b0")
const TEXT_COLOR := Color("#e8f1f4")
const MUTED := Color("#8fa9b4")
const AMBER := Color("#d9b45a")
const PANEL_BG := Color(0.035, 0.07, 0.095, 0.96)

var camera: Camera3D
var time_passed := 0.0
var ui: CanvasLayer
var menu_column: Control
var overlay_cases: Control
var overlay_settings: Control
var overlay_intro: Control
var guide_overlay: Control
var loading_overlay: ColorRect
var intro_title: Label
var intro_body: VBoxContainer
var settings: Dictionary = {}
var font_cache: Dictionary = {}
var screen_viewports: Array = []
var screen_timer := 0.0
var transitioning := false
var volume_value_label: Label
var sensitivity_value_label: Label
var quality_buttons: Array[Button] = []
var ui_scale_buttons: Array[Button] = []
var volume_slider: HSlider
var sensitivity_slider: HSlider
var alarm_toggle: CheckButton
var debug_toggle: CheckButton
var audio: Node


func _ready() -> void:
    settings = GameSettingsScript.load_settings()
    GameSettingsScript.apply_settings(settings, get_viewport())
    audio = AudioManagerScript.new()
    audio.name = "AudioManager"
    add_child(audio)
    audio.call("update_vitals", {"hr": 76, "spo2": 98, "systolic": 118})
    audio.call("start_monitoring")
    _build_stage()
    _build_ui()
    _build_portrait_guard()
    _play_intro()


func _build_portrait_guard() -> void:
    if ui == null or ui.get_node_or_null("PortraitGuard") != null:
        return
    var guard := ColorRect.new()
    guard.name = "PortraitGuard"
    guard.color = Color(0.02, 0.055, 0.085, 0.98)
    guard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    guard.mouse_filter = Control.MOUSE_FILTER_STOP
    guard.z_index = 4000
    guard.visible = false
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    guard.add_child(center)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 14)
    center.add_child(box)
    var title := Label.new()
    title.text = "LÜTFEN CİHAZINIZI YATAY ÇEVİRİN"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 24)
    title.add_theme_color_override("font_color", Color("#5eead4"))
    box.add_child(title)
    var sub := Label.new()
    sub.text = "Anestezi Simülatörü 3D yalnızca yatay (landscape) ekranda oynanabilir.\nDevam etmek için telefonunuzu yan çevirin."
    sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    sub.custom_minimum_size.x = 340
    sub.add_theme_font_size_override("font_size", 16)
    sub.add_theme_color_override("font_color", Color("#e2eef2"))
    box.add_child(sub)
    ui.add_child(guard)
    if not get_viewport().size_changed.is_connected(_update_portrait_guard):
        get_viewport().size_changed.connect(_update_portrait_guard)
    call_deferred("_update_portrait_guard")


func _update_portrait_guard() -> void:
    if ui == null:
        return
    var guard := ui.get_node_or_null("PortraitGuard") as Control
    if guard == null:
        return
    var sz := get_viewport().get_visible_rect().size
    guard.visible = sz.y > sz.x * 1.02


func _process(delta: float) -> void:
    time_passed += delta
    screen_timer -= delta
    if screen_timer <= 0.0:
        screen_timer = 0.08
        for viewport in screen_viewports:
            if is_instance_valid(viewport):
                (viewport as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
    if camera == null:
        return
    # Slow cinematic orbit around the operating table.
    var angle := sin(time_passed * 0.11) * 0.30
    var radius := 5.6
    var height := 1.75 + 0.10 * sin(time_passed * 0.19)
    camera.position = Vector3(sin(angle) * radius, height, -0.3 + cos(angle) * radius)
    camera.look_at(Vector3(0.0, 1.35, -0.4), Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        if guide_overlay != null and guide_overlay.visible:
            get_viewport().set_input_as_handled()
            guide_overlay.call("close")
        elif overlay_intro.visible:
            get_viewport().set_input_as_handled()
            _close_overlay(overlay_intro)
        elif overlay_cases.visible:
            get_viewport().set_input_as_handled()
            _close_overlay(overlay_cases)
        elif overlay_settings.visible:
            get_viewport().set_input_as_handled()
            _close_overlay(overlay_settings)


# ====================================================================== 3D background

func _instantiate(path: String) -> Node3D:
    if not ResourceLoader.exists(path):
        return null
    var res = load(path)
    if res == null or not (res is PackedScene):
        return null
    return (res as PackedScene).instantiate() as Node3D


func _add_model(path: String, pos: Vector3, rot_y: float, scale_value: float) -> Node3D:
    var model := _instantiate(path)
    if model == null:
        return null
    model.position = pos
    model.rotation = Vector3(0.0, rot_y, 0.0)
    model.scale = Vector3.ONE * scale_value
    add_child(model)
    return model


func _add_box(box_name: String, pos: Vector3, box_size: Vector3, color: Color, rough: float, metal: float) -> void:
    var mesh := BoxMesh.new()
    mesh.size = box_size
    var node := MeshInstance3D.new()
    node.name = box_name
    node.mesh = mesh
    node.position = pos
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = rough
    material.metallic = metal
    node.material_override = material
    add_child(node)


func _screen_material(screen_mode: String, vent_active: bool) -> StandardMaterial3D:
    var ref_size := Vector2i(800, 406) if screen_mode == "vent" else Vector2i(800, 500)
    var viewport := SubViewport.new()
    viewport.size = ref_size if int(settings.get("quality", 1)) >= 1 else Vector2i(int(ref_size.x * 0.6), int(ref_size.y * 0.6))
    viewport.size_2d_override = ref_size
    viewport.size_2d_override_stretch = true
    viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
    screen_viewports.append(viewport)
    var screen: Control = MonitorScreenScript.new()
    screen.set("mode", screen_mode)
    viewport.add_child(screen)
    add_child(viewport)
    var values := {"hr": 76, "spo2": 98, "systolic": 118, "diastolic": 76, "etco2": 36, "rr": 12, "temperature": 36.6}
    screen.call("set_values", values, "tube" if vent_active else "none", 0.5)
    var material := StandardMaterial3D.new()
    material.albedo_texture = viewport.get_texture()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    return material


func _build_stage() -> void:
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("#03080c")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#22333d")
    env.ambient_light_energy = 0.55
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    var world_env := WorldEnvironment.new()
    world_env.environment = env
    add_child(world_env)

    # Floor and back wall.
    var floor_mesh := PlaneMesh.new()
    floor_mesh.size = Vector2(26.0, 26.0)
    var floor_node := MeshInstance3D.new()
    floor_node.mesh = floor_mesh
    var floor_material := StandardMaterial3D.new()
    floor_material.albedo_color = Color("#0d1b22")
    floor_material.roughness = 0.38
    floor_material.metallic = 0.25
    floor_node.material_override = floor_material
    add_child(floor_node)
    _add_box("BackWall", Vector3(0.0, 3.0, -5.2), Vector3(26.0, 6.0, 0.2), Color("#0b171d"), 0.8, 0.0)
    _add_box("WallPanel", Vector3(0.0, 2.2, -5.08), Vector3(7.0, 2.6, 0.05), Color("#102530"), 0.6, 0.1)

    # Table and operating light.
    _add_model(MODEL_TABLE, Vector3(0.0, 0.0, -0.3), -PI * 0.5, 1.3)
    _add_model(MODEL_LIGHT, Vector3(0.0, 4.6, -0.3), 0.0, 1.9)

    # Anaesthesia workstation (left) and patient monitor on a pedestal (right).
    var workstation := _add_model(MODEL_WORKSTATION, Vector3(-2.5, 0.0, -1.1), PI + 0.30, 1.4)
    if workstation != null:
        var vent_node := workstation.find_child("Display_Black_Panel", true, false)
        if vent_node is MeshInstance3D:
            (vent_node as MeshInstance3D).material_override = _screen_material("vent", true)
    _add_box("MonitorPedestal", Vector3(2.4, 0.4, -0.9), Vector3(0.7, 0.8, 0.5), Color("#cfd9dc"), 0.45, 0.2)
    var monitor := _add_model(MODEL_MONITOR, Vector3(2.4, 0.8, -0.6), PI - 0.30, 2.5)
    if monitor != null:
        var screen_node := monitor.find_child("Monitor_Display_Flat_Surface", true, false)
        if screen_node is MeshInstance3D:
            (screen_node as MeshInstance3D).material_override = _screen_material("patient", false)

    # Lighting: cold key light over the table, soft teal and green accents.
    var spot := SpotLight3D.new()
    spot.position = Vector3(0.0, 3.0, -0.3)
    spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
    spot.spot_range = 7.5
    spot.spot_angle = 38.0
    spot.light_energy = 5.0
    spot.light_color = Color("#dff3ff")
    spot.shadow_enabled = true
    add_child(spot)
    var teal := OmniLight3D.new()
    teal.position = Vector3(-3.4, 2.2, 1.2)
    teal.omni_range = 5.0
    teal.light_energy = 1.1
    teal.light_color = Color("#3aa6c9")
    add_child(teal)
    var green := OmniLight3D.new()
    green.position = Vector3(2.2, 1.9, 0.4)
    green.omni_range = 3.2
    green.light_energy = 0.9
    green.light_color = Color("#35e6a0")
    add_child(green)

    camera = Camera3D.new()
    camera.fov = 40.0
    camera.position = Vector3(0.0, 1.75, 5.3)
    add_child(camera)
    camera.current = true


# ====================================================================== UI helpers

func _make_font(spacing: int, italic: bool, bold: bool) -> Font:
    var cache_key := "%d_%s_%s" % [spacing, str(italic), str(bold)]
    if font_cache.has(cache_key):
        return font_cache[cache_key]
    var base := SystemFont.new()
    base.font_names = PackedStringArray(["Roboto", "Noto Sans", "Segoe UI", "Helvetica Neue", "Arial"])
    base.font_weight = 700 if bold else 400
    base.font_italic = italic
    var variation := FontVariation.new()
    variation.base_font = base
    variation.spacing_glyph = spacing
    font_cache[cache_key] = variation
    return variation


func _label(value: String, font_size: int, color: Color, spacing: int = 0, bold: bool = false, italic: bool = false) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    label.add_theme_font_override("font", _make_font(spacing, italic, bold))
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    return label


func _box_style(bg: Color, border: Color, border_width: int, radius: int = 6) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = bg
    style.border_color = border
    style.set_border_width_all(border_width)
    style.set_corner_radius_all(radius)
    style.content_margin_left = 22
    style.content_margin_right = 18
    style.content_margin_top = 12
    style.content_margin_bottom = 12
    return style


func _style_button(button: Button, font_size: int, primary: bool) -> void:
    var border := ACCENT if primary else Color(0.2, 0.36, 0.43, 0.7)
    button.add_theme_stylebox_override("normal", _box_style(Color(0.05, 0.11, 0.14, 0.78), border, 2 if primary else 1))
    button.add_theme_stylebox_override("hover", _box_style(Color(0.08, 0.2, 0.24, 0.95), ACCENT, 2))
    button.add_theme_stylebox_override("pressed", _box_style(Color(0.12, 0.3, 0.32, 1.0), ACCENT, 2))
    button.add_theme_stylebox_override("disabled", _box_style(Color(0.04, 0.07, 0.09, 0.55), Color(0.16, 0.24, 0.28, 0.6), 1))
    button.add_theme_color_override("font_color", TEXT_COLOR)
    button.add_theme_color_override("font_hover_color", Color.WHITE)
    button.add_theme_color_override("font_pressed_color", ACCENT)
    button.add_theme_color_override("font_disabled_color", Color("#9a8a58"))
    button.add_theme_font_size_override("font_size", font_size)
    button.add_theme_font_override("font", _make_font(3, false, true))
    button.alignment = HORIZONTAL_ALIGNMENT_LEFT
    button.focus_mode = Control.FOCUS_NONE
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    button.pressed.connect(_on_ui_click)


func _menu_button(caption: String, primary: bool, callback: Callable) -> Button:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(0, 62)
    _style_button(button, 19, primary)
    button.pressed.connect(callback)
    return button


func _card_style() -> StyleBoxFlat:
    var style := _box_style(PANEL_BG, Color(0.18, 0.34, 0.4, 0.9), 1, 14)
    style.content_margin_left = 28
    style.content_margin_right = 28
    style.content_margin_top = 22
    style.content_margin_bottom = 22
    return style


# Builds a responsive full-screen overlay with a centered card safe at any mobile UI scale.
func _make_overlay(_card_size: Vector2, title_text: String) -> Array:
    var overlay := Control.new()
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.visible = false
    overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    var scrim := ColorRect.new()
    scrim.color = Color(0.0, 0.0, 0.0, 0.72)
    scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    scrim.mouse_filter = Control.MOUSE_FILTER_STOP
    overlay.add_child(scrim)
    var card := PanelContainer.new()
    card.anchor_left = 0.05
    card.anchor_right = 0.95
    card.anchor_top = 0.05
    card.anchor_bottom = 0.95
    card.add_theme_stylebox_override("panel", _card_style())
    overlay.add_child(card)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 12)
    card.add_child(column)
    var header := HBoxContainer.new()
    column.add_child(header)
    var title := _label(title_text, 22, TEXT_COLOR, 3, true)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(title)
    var back := Button.new()
    back.text = "←  GERİ"
    back.custom_minimum_size = Vector2(142, 46)
    _style_button(back, 16, false)
    back.pressed.connect(_close_overlay.bind(overlay))
    header.add_child(back)
    var line := ColorRect.new()
    line.color = Color(0.3, 0.9, 0.7, 0.35)
    line.custom_minimum_size = Vector2(0, 2)
    column.add_child(line)
    var content := VBoxContainer.new()
    content.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 12)
    column.add_child(content)
    ui.add_child(overlay)
    return [overlay, content, title]


func _open_overlay(overlay: Control) -> void:
    if overlay.get_parent() == ui:
        ui.move_child(overlay, ui.get_child_count() - 1)
    overlay.modulate.a = 0.0
    overlay.visible = true
    var tween := create_tween()
    tween.tween_property(overlay, "modulate:a", 1.0, 0.22)


func _close_overlay(overlay: Control) -> void:
    var tween := create_tween()
    tween.tween_property(overlay, "modulate:a", 0.0, 0.16)
    tween.tween_callback(overlay.hide)


func _kv_grid(rows: Array, key_width: float, value_width: float) -> GridContainer:
    var grid := GridContainer.new()
    grid.columns = 2
    grid.add_theme_constant_override("h_separation", 12)
    grid.add_theme_constant_override("v_separation", 8)
    for row in rows:
        var pair: Array = row
        var key := _label(str(pair[0]), 13, MUTED)
        key.custom_minimum_size = Vector2(key_width, 0)
        grid.add_child(key)
        var value := _label(str(pair[1]), 15, TEXT_COLOR)
        value.custom_minimum_size = Vector2(value_width, 0)
        grid.add_child(value)
    return grid


func _section(title_text: String) -> VBoxContainer:
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 10)
    box.add_child(_label(title_text, 14, ACCENT, 4, true))
    var line := ColorRect.new()
    line.color = Color(0.3, 0.9, 0.7, 0.25)
    line.custom_minimum_size = Vector2(0, 1)
    box.add_child(line)
    return box


# ====================================================================== UI

func _build_ui() -> void:
    ui = CanvasLayer.new()
    add_child(ui)

    # Soft vignette over the 3D scene.
    var vignette_gradient := Gradient.new()
    vignette_gradient.offsets = PackedFloat32Array([0.45, 1.0])
    vignette_gradient.colors = PackedColorArray([Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.72)])
    var vignette_texture := GradientTexture2D.new()
    vignette_texture.gradient = vignette_gradient
    vignette_texture.fill = GradientTexture2D.FILL_RADIAL
    vignette_texture.fill_from = Vector2(0.5, 0.5)
    vignette_texture.fill_to = Vector2(1.0, 0.5)
    var vignette := TextureRect.new()
    vignette.texture = vignette_texture
    vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    vignette.stretch_mode = TextureRect.STRETCH_SCALE
    vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui.add_child(vignette)

    # Left gradient so the menu stays readable on any background.
    var side_gradient := Gradient.new()
    side_gradient.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
    side_gradient.colors = PackedColorArray([Color(0.01, 0.03, 0.045, 0.94), Color(0.01, 0.03, 0.045, 0.62), Color(0.01, 0.03, 0.045, 0.0)])
    var side_texture := GradientTexture2D.new()
    side_texture.gradient = side_gradient
    side_texture.fill_from = Vector2(0.0, 0.5)
    side_texture.fill_to = Vector2(1.0, 0.5)
    var side := TextureRect.new()
    side.texture = side_texture
    side.anchor_right = 0.0
    side.anchor_bottom = 1.0
    side.offset_right = 820.0
    side.stretch_mode = TextureRect.STRETCH_SCALE
    side.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui.add_child(side)

    _build_main_column()
    var cases := _make_overlay(Vector2(780, 520), "VAKALAR")
    overlay_cases = cases[0]
    _fill_cases(cases[1])
    var settings_parts := _make_overlay(Vector2(780, 660), "AYARLAR")
    overlay_settings = settings_parts[0]
    _fill_settings(settings_parts[1])
    var intro := _make_overlay(Vector2(1180, 700), "VAKA TANITIMI")
    overlay_intro = intro[0]
    intro_title = intro[2]
    intro_body = intro[1]

    guide_overlay = GuideOverlayScript.new()
    guide_overlay.name = "GuideOverlay"
    ui.add_child(guide_overlay)

    loading_overlay = ColorRect.new()
    loading_overlay.color = Color("#02060a")
    loading_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    loading_overlay.visible = false
    loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    var loading_label := _label("AMELİYATHANE HAZIRLANIYOR…", 22, ACCENT, 4, true)
    loading_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    loading_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
    loading_label.grow_vertical = Control.GROW_DIRECTION_BOTH
    loading_overlay.add_child(loading_label)
    ui.add_child(loading_overlay)


func _build_main_column() -> void:
    menu_column = MarginContainer.new()
    menu_column.anchor_bottom = 1.0
    menu_column.anchor_right = 0.62
    menu_column.add_theme_constant_override("margin_left", 48)
    menu_column.add_theme_constant_override("margin_right", 28)
    menu_column.add_theme_constant_override("margin_top", 24)
    menu_column.add_theme_constant_override("margin_bottom", 20)
    ui.add_child(menu_column)

    var column := VBoxContainer.new()
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_theme_constant_override("separation", 9)
    menu_column.add_child(column)

    column.add_child(_label("ANESTEZİ EĞİTİM SİMÜLASYONU", 13, ACCENT, 4, true))
    var title := _label("ANESTEZİ SİMÜLATÖRÜ 3D", 34, TEXT_COLOR, 2, true)
    column.add_child(title)
    column.add_child(_label("by Mustafa Demirel  •  v3.3 Staj Sürümü", 18, MUTED, 1, false, true))
    var accent_line := ColorRect.new()
    accent_line.color = ACCENT
    accent_line.custom_minimum_size = Vector2(88, 3)
    accent_line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    column.add_child(accent_line)
    var gap := Control.new()
    gap.custom_minimum_size = Vector2(0, 12)
    column.add_child(gap)

    var buttons: Array[Button] = []
    buttons.append(_menu_button("▶  YENİ VAKA BAŞLAT", true, _on_new_case))
    buttons.append(_menu_button("📋  VAKALAR (5 STAJ SENARYOSU)", false, _on_cases))
    buttons.append(_menu_button("❓  NASIL OYNANIR? (REHBER)", false, _on_how_to_play))
    buttons.append(_menu_button("⚙  AYARLAR & YAZI BOYUTU", false, _on_settings))
    buttons.append(_menu_button("OYUNDAN ÇIK", false, _on_quit))
    for b in buttons:
        b.custom_minimum_size.y = 54
        column.add_child(b)

    var spacer := Control.new()
    spacer.custom_minimum_size = Vector2(0, 10)
    column.add_child(spacer)
    var footer := _label("Eğitim amaçlı simülasyondur; gerçek hasta bakımı için klinik karar desteği değildir.", 12, Color("#6f8791"))
    column.add_child(footer)


func _play_intro() -> void:
    # Fade the whole menu column in, button by button.
    var column := menu_column.get_child(0)
    var tween := create_tween().set_parallel(true)
    var index := 0
    for child in column.get_children():
        if child is Control:
            (child as Control).modulate.a = 0.0
            tween.tween_property(child, "modulate:a", 1.0, 0.45).set_delay(0.10 + 0.07 * float(index))
            index += 1


# ====================================================================== panels

func _fill_cases(content: VBoxContainer) -> void:
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    content.add_child(scroll)
    var list_col := VBoxContainer.new()
    list_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    list_col.add_theme_constant_override("separation", 10)
    scroll.add_child(list_col)
    for c in CaseDataScript.all_cases():
        var entry: Dictionary = c
        var card := PanelContainer.new()
        card.add_theme_stylebox_override("panel", _box_style(Color(0.06, 0.12, 0.15, 0.95), ACCENT, 2, 10))
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 18)
        card.add_child(row)
        var info := VBoxContainer.new()
        info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        info.add_theme_constant_override("separation", 4)
        row.add_child(info)
        info.add_child(_label("VAKA %03d" % int(entry["number"]), 13, ACCENT, 4, true))
        info.add_child(_label(str(entry["title"]), 18, TEXT_COLOR, 0, true))
        info.add_child(_label(str(entry["subtitle"]), 13, MUTED))
        info.add_child(_label(str(entry["tags"]), 12, Color("#7fb8a6")))
        var choose := Button.new()
        choose.text = "VAKAYI SEÇ  ▶"
        choose.custom_minimum_size = Vector2(180, 58)
        choose.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        _style_button(choose, 15, true)
        choose.pressed.connect(_on_case_chosen.bind(str(entry["id"])))
        row.add_child(choose)
        list_col.add_child(card)


func _fill_settings(outer_content: VBoxContainer) -> void:
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    outer_content.add_child(scroll)
    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 12)
    scroll.add_child(content)

    # Mobile UI & text scale right at the top for immediate accessibility!
    content.add_child(_section("ARAYÜZ VE YAZI BOYUTU (TELEFON OPTİMİZASYONU)"))
    var scale_row := HBoxContainer.new()
    scale_row.add_theme_constant_override("separation", 8)
    content.add_child(scale_row)
    var scale_group := ButtonGroup.new()
    ui_scale_buttons.clear()
    for preset in GameSettingsScript.UI_SCALE_PRESETS:
        var p: Dictionary = preset
        var sb := Button.new()
        sb.text = str(p["label"])
        sb.toggle_mode = true
        sb.button_group = scale_group
        sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        sb.custom_minimum_size = Vector2(0, 48)
        _style_button(sb, 14, false)
        sb.alignment = HORIZONTAL_ALIGNMENT_CENTER
        sb.add_theme_stylebox_override("pressed", _box_style(Color(0.1, 0.32, 0.30, 1.0), ACCENT, 2))
        sb.toggled.connect(_on_ui_scale_toggled.bind(float(p["value"])))
        scale_row.add_child(sb)
        ui_scale_buttons.append(sb)
    content.add_child(_label("Telefonda yazılar veya butonlar küçük görünüyorsa «Büyük (%115)» veya «Çok Büyük (%128)» seç. Değişiklik anında uygulanır.", 13, Color("#88aab5")))

    # Master volume.
    content.add_child(_section("SES"))
    var volume_row := HBoxContainer.new()
    volume_row.add_theme_constant_override("separation", 16)
    content.add_child(volume_row)
    var volume_caption := _label("Ana ses seviyesi", 16, TEXT_COLOR)
    volume_caption.custom_minimum_size = Vector2(220, 0)
    volume_row.add_child(volume_caption)
    volume_slider = HSlider.new()
    volume_slider.min_value = 0.0
    volume_slider.max_value = 1.0
    volume_slider.step = 0.05
    volume_slider.value = float(settings.get("master_volume", 0.8))
    volume_slider.custom_minimum_size = Vector2(220, 44)
    volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    volume_slider.value_changed.connect(_on_volume_changed)
    volume_row.add_child(volume_slider)
    volume_value_label = _label("", 16, ACCENT, 0, true)
    volume_value_label.custom_minimum_size = Vector2(60, 0)
    volume_row.add_child(volume_value_label)
    alarm_toggle = CheckButton.new()
    alarm_toggle.text = "Monitör alarm sesi"
    alarm_toggle.button_pressed = bool(settings.get("alarm_sound", true))
    alarm_toggle.custom_minimum_size = Vector2(0, 44)
    alarm_toggle.focus_mode = Control.FOCUS_NONE
    alarm_toggle.add_theme_font_size_override("font_size", 14)
    alarm_toggle.toggled.connect(_on_alarm_toggled)
    content.add_child(alarm_toggle)

    # Graphics quality.
    content.add_child(_section("GRAFİK"))
    var quality_row := HBoxContainer.new()
    quality_row.add_theme_constant_override("separation", 12)
    content.add_child(quality_row)
    var quality_caption := _label("Grafik kalitesi", 16, TEXT_COLOR)
    quality_caption.custom_minimum_size = Vector2(220, 0)
    quality_row.add_child(quality_caption)
    var group := ButtonGroup.new()
    var captions := ["DÜŞÜK", "YÜKSEK"]
    for i in range(2):
        var q := Button.new()
        q.text = captions[i]
        q.toggle_mode = true
        q.button_group = group
        q.custom_minimum_size = Vector2(150, 48)
        _style_button(q, 15, false)
        q.alignment = HORIZONTAL_ALIGNMENT_CENTER
        q.add_theme_stylebox_override("pressed", _box_style(Color(0.1, 0.3, 0.3, 1.0), ACCENT, 2))
        q.toggled.connect(_on_quality_toggled.bind(i))
        quality_row.add_child(q)
        quality_buttons.append(q)

    # Look sensitivity & teaching hints.
    content.add_child(_section("KONTROL & EĞİTİM"))
    var sensitivity_row := HBoxContainer.new()
    sensitivity_row.add_theme_constant_override("separation", 16)
    content.add_child(sensitivity_row)
    var sensitivity_caption := _label("Dokunmatik bakış hassasiyeti", 16, TEXT_COLOR)
    sensitivity_caption.custom_minimum_size = Vector2(220, 0)
    sensitivity_row.add_child(sensitivity_caption)
    sensitivity_slider = HSlider.new()
    sensitivity_slider.min_value = 0.5
    sensitivity_slider.max_value = 2.0
    sensitivity_slider.step = 0.1
    sensitivity_slider.value = float(settings.get("look_sensitivity", 1.0))
    sensitivity_slider.custom_minimum_size = Vector2(220, 44)
    sensitivity_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    sensitivity_slider.value_changed.connect(_on_sensitivity_changed)
    sensitivity_row.add_child(sensitivity_slider)
    sensitivity_value_label = _label("", 16, ACCENT, 0, true)
    sensitivity_value_label.custom_minimum_size = Vector2(60, 0)
    sensitivity_row.add_child(sensitivity_value_label)

    var hints_cb := CheckButton.new()
    hints_cb.name = "HintsToggle"
    hints_cb.text = "Klinik ipuçlarını göster (hoca gözetiminde kapatılabilir)"
    hints_cb.button_pressed = bool(settings.get("guided_hints", true))
    hints_cb.custom_minimum_size = Vector2(0, 44)
    hints_cb.focus_mode = Control.FOCUS_NONE
    hints_cb.add_theme_font_size_override("font_size", 14)
    hints_cb.toggled.connect(func(v: bool):
        settings["guided_hints"] = v
        GameSettingsScript.save_settings(settings))
    content.add_child(hints_cb)

    debug_toggle = CheckButton.new()
    debug_toggle.text = "Geliştirici: çarpışma kutularını göster"
    debug_toggle.button_pressed = bool(settings.get("debug_collisions", false))
    debug_toggle.custom_minimum_size = Vector2(0, 44)
    debug_toggle.focus_mode = Control.FOCUS_NONE
    debug_toggle.add_theme_font_size_override("font_size", 14)
    debug_toggle.toggled.connect(_on_debug_toggled)
    content.add_child(debug_toggle)

    var reset := Button.new()
    reset.text = "VARSAYILANLARA DÖN"
    reset.custom_minimum_size = Vector2(260, 46)
    _style_button(reset, 15, false)
    reset.pressed.connect(_on_settings_reset)
    content.add_child(reset)
    _refresh_settings_ui()


func _refresh_settings_ui() -> void:
    volume_value_label.text = "%d%%" % roundi(float(settings.get("master_volume", 0.8)) * 100.0)
    sensitivity_value_label.text = "%.1f×" % float(settings.get("look_sensitivity", 1.0))
    if alarm_toggle != null:
        alarm_toggle.set_pressed_no_signal(bool(settings.get("alarm_sound", true)))
    if debug_toggle != null:
        debug_toggle.set_pressed_no_signal(bool(settings.get("debug_collisions", false)))
    var hcb := overlay_settings.find_child("HintsToggle", true, false) as CheckButton if overlay_settings != null else null
    if hcb != null:
        hcb.set_pressed_no_signal(bool(settings.get("guided_hints", true)))
    var quality := int(settings.get("quality", 1))
    for i in range(quality_buttons.size()):
        quality_buttons[i].set_pressed_no_signal(i == quality)
    var cur_scale := float(settings.get("ui_scale", 1.15))
    var best_i := 2
    var best_d := 99.0
    for i in range(GameSettingsScript.UI_SCALE_PRESETS.size()):
        var d := absf(float(GameSettingsScript.UI_SCALE_PRESETS[i]["value"]) - cur_scale)
        if d < best_d:
            best_d = d
            best_i = i
    for i in range(ui_scale_buttons.size()):
        ui_scale_buttons[i].set_pressed_no_signal(i == best_i)


func _fill_intro(case_id: String) -> void:
    var data: Dictionary = CaseDataScript.get_case(case_id)
    for child in intro_body.get_children():
        child.queue_free()
    intro_title.text = "VAKA %03d   •   %s" % [int(data["number"]), str(data["title"]).to_upper()]
    intro_body.add_child(_label(str(data["subtitle"]) + "   —   " + str(data["summary"]), 14, MUTED))

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    intro_body.add_child(scroll)
    var columns := HBoxContainer.new()
    columns.add_theme_constant_override("separation", 30)
    columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(columns)

    var left := VBoxContainer.new()
    left.add_theme_constant_override("separation", 16)
    columns.add_child(left)
    var patient_section := _section("HASTA")
    patient_section.add_child(_kv_grid(data["patient"], 118, 215))
    left.add_child(patient_section)

    var middle := VBoxContainer.new()
    middle.add_theme_constant_override("separation", 16)
    columns.add_child(middle)
    var operation_section := _section("OPERASYON VE ANESTEZİ PLANI")
    operation_section.add_child(_kv_grid(data["operation"], 118, 215))
    middle.add_child(operation_section)
    var airway_section := _section("HAVA YOLU DEĞERLENDİRMESİ")
    airway_section.add_child(_kv_grid(data["airway"], 118, 215))
    middle.add_child(airway_section)

    var right := VBoxContainer.new()
    right.add_theme_constant_override("separation", 16)
    columns.add_child(right)
    var lab_section := _section("LABORATUVAR")
    lab_section.add_child(_kv_grid(data["labs"], 100, 120))
    right.add_child(lab_section)
    var goals_section := _section("ÖĞRENME HEDEFLERİ")
    for goal in data["goals"]:
        var goal_label := _label("•  " + str(goal), 14, TEXT_COLOR)
        goal_label.custom_minimum_size = Vector2(250, 0)
        goals_section.add_child(goal_label)
    right.add_child(goals_section)
    var flow_section := _section("VAKA AKIŞI")
    var flow_index := 1
    for step in data["flow"]:
        flow_section.add_child(_label("%d  %s" % [flow_index, str(step)], 13, Color("#7fb8a6")))
        flow_index += 1
    right.add_child(flow_section)

    intro_body.add_child(_label("Bu bilgiler kurgusal eğitim verisidir; ilaç dozları vaka içinde senaryo kurallarına göre verilir.", 12, Color("#6f8791")))
    var start_row := HBoxContainer.new()
    intro_body.add_child(start_row)
    var start_spacer := Control.new()
    start_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    start_row.add_child(start_spacer)
    var start := Button.new()
    start.text = "AMELİYATHANEYE GEÇ  ▶"
    start.custom_minimum_size = Vector2(340, 66)
    _style_button(start, 19, true)
    start.alignment = HORIZONTAL_ALIGNMENT_CENTER
    start.pressed.connect(_start_game)
    start_row.add_child(start)


# ====================================================================== callbacks

func _on_ui_click() -> void:
    AudioManagerScript.play_event("click")


func _on_new_case() -> void:
    _on_case_chosen("case_001")


func _on_cases() -> void:
    _open_overlay(overlay_cases)


func _on_how_to_play() -> void:
    if guide_overlay != null:
        if guide_overlay.get_parent() == ui:
            ui.move_child(guide_overlay, ui.get_child_count() - 1)
        guide_overlay.call("open_how_to_play", false)


func _on_ui_scale_toggled(pressed: bool, scale_val: float) -> void:
    if not pressed:
        return
    settings["ui_scale"] = scale_val
    GameSettingsScript.apply_settings(settings, get_viewport())
    GameSettingsScript.save_settings(settings)


func _on_training() -> void:
    _on_how_to_play()


func _on_settings() -> void:
    _refresh_settings_ui()
    _open_overlay(overlay_settings)


func _on_quit() -> void:
    get_tree().quit()


func _on_case_chosen(case_id: String) -> void:
    GameSessionScript.current_case_id = case_id
    overlay_cases.visible = false
    _fill_intro(case_id)
    _open_overlay(overlay_intro)


func _on_volume_changed(value: float) -> void:
    settings["master_volume"] = value
    GameSettingsScript.apply_settings(settings, get_viewport())
    GameSettingsScript.save_settings(settings)
    _refresh_settings_ui()


func _on_sensitivity_changed(value: float) -> void:
    settings["look_sensitivity"] = value
    GameSettingsScript.save_settings(settings)
    _refresh_settings_ui()


func _on_quality_toggled(pressed: bool, quality_index: int) -> void:
    if not pressed:
        return
    settings["quality"] = quality_index
    GameSettingsScript.apply_settings(settings, get_viewport())
    GameSettingsScript.save_settings(settings)


func _on_alarm_toggled(pressed: bool) -> void:
    settings["alarm_sound"] = pressed
    if audio != null:
        audio.set("alarms_enabled", pressed)
    GameSettingsScript.save_settings(settings)


func _on_debug_toggled(pressed: bool) -> void:
    settings["debug_collisions"] = pressed
    GameSettingsScript.save_settings(settings)


func _on_settings_reset() -> void:
    settings = GameSettingsScript.DEFAULTS.duplicate()
    volume_slider.set_value_no_signal(float(settings["master_volume"]))
    sensitivity_slider.set_value_no_signal(float(settings["look_sensitivity"]))
    if audio != null:
        audio.set("alarms_enabled", bool(settings["alarm_sound"]))
    GameSettingsScript.apply_settings(settings, get_viewport())
    GameSettingsScript.save_settings(settings)
    _refresh_settings_ui()


func _start_game() -> void:
    if transitioning:
        return
    transitioning = true
    loading_overlay.modulate.a = 0.0
    loading_overlay.visible = true
    var tween := create_tween()
    tween.tween_property(loading_overlay, "modulate:a", 1.0, 0.35)
    await tween.finished
    await get_tree().process_frame
    get_tree().change_scene_to_file(GAME_SCENE)
