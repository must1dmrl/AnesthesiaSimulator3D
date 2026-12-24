extends Control

# Fullscreen Live Patient Monitor Overlay (single-tap zoom for phone/tablet & bedside faculty viewing).

signal closed
signal drugs_requested
signal vent_requested

const MonitorScreenScript = preload("res://Simulation/MonitorScreen.gd")

var sim_manager: Node = null
var monitor_view: Control
var info_label: Label
var refresh_timer := 0.0


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    visible = false
    mouse_filter = Control.MOUSE_FILTER_STOP
    z_index = 290
    _build()


func _unhandled_input(event: InputEvent) -> void:
    if visible and event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        close()


func _build() -> void:
    var bg := ColorRect.new()
    bg.color = Color("#02080d")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 18)
    margin.add_theme_constant_override("margin_right", 18)
    margin.add_theme_constant_override("margin_top", 14)
    margin.add_theme_constant_override("margin_bottom", 14)
    add_child(margin)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 10)
    margin.add_child(col)

    var top := HBoxContainer.new()
    top.add_theme_constant_override("separation", 10)
    col.add_child(top)
    var title := Label.new()
    title.text = "CANLI HASTA MONİTÖRÜ  —  TAM EKRAN"
    title.add_theme_font_size_override("font_size", 20)
    title.add_theme_color_override("font_color", Color("#5bf0b5"))
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top.add_child(title)
    var close_btn := Button.new()
    close_btn.text = "AMELİYATHANEYE DÖN ✕"
    close_btn.custom_minimum_size = Vector2(210, 44)
    close_btn.focus_mode = Control.FOCUS_NONE
    close_btn.pressed.connect(close)
    top.add_child(close_btn)

    var frame := PanelContainer.new()
    frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
    var st := StyleBoxFlat.new()
    st.bg_color = Color("#02070b")
    st.border_color = Color("#285566")
    st.set_border_width_all(2)
    st.set_corner_radius_all(12)
    st.content_margin_left = 8
    st.content_margin_right = 8
    st.content_margin_top = 8
    st.content_margin_bottom = 8
    frame.add_theme_stylebox_override("panel", st)
    col.add_child(frame)

    monitor_view = MonitorScreenScript.new()
    monitor_view.set("mode", "patient")
    monitor_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    monitor_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
    frame.add_child(monitor_view)

    var bottom := HBoxContainer.new()
    bottom.add_theme_constant_override("separation", 10)
    col.add_child(bottom)
    info_label = Label.new()
    info_label.add_theme_font_size_override("font_size", 14)
    info_label.add_theme_color_override("font_color", Color("#b8d4de"))
    info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    bottom.add_child(info_label)

    var d_btn := Button.new()
    d_btn.text = "💉 İlaç / IV Sıvı"
    d_btn.custom_minimum_size = Vector2(180, 44)
    d_btn.focus_mode = Control.FOCUS_NONE
    d_btn.pressed.connect(func():
        close()
        drugs_requested.emit())
    bottom.add_child(d_btn)

    var v_btn := Button.new()
    v_btn.text = "🫁 Ventilatör"
    v_btn.custom_minimum_size = Vector2(160, 44)
    v_btn.focus_mode = Control.FOCUS_NONE
    v_btn.pressed.connect(func():
        close()
        vent_requested.emit())
    bottom.add_child(v_btn)


func open_monitor() -> void:
    visible = true
    _sync()


func close() -> void:
    if not visible:
        return
    visible = false
    closed.emit()


func _process(delta: float) -> void:
    if not visible:
        return
    refresh_timer -= delta
    if refresh_timer <= 0.0:
        refresh_timer = 0.2
        _sync()


func _sync() -> void:
    if sim_manager == null or sim_manager.get("patient") == null:
        return
    var p = sim_manager.patient
    monitor_view.call("set_values", p.get_monitor_values(), str(p.vent_mode), float(p.oxygen_fraction))
    var tof_pct := roundi(float(p.tof_ratio()) * 100.0)
    var fluid_ml := roundi(float(p.fluid_given_ml))
    info_label.text = "FiO₂: %d%%   •   EtSevo: %.1f%%   •   BIS: %d   •   TOF: %d%%   •   IV Sıvı: %d mL" % [
        roundi(float(p.oxygen_fraction) * 100.0), float(p.et_agent), roundi(float(p.bis_like())), tof_pct, fluid_ml
    ]
