extends Control

# Anaesthesia workstation panel: breathing circuit, ventilator settings, fresh gas flow and the sevoflurane vaporizer.
# Settings are written to the physiology model (Patient/PatientPhysiology.gd) which drives EtCO2, SpO2, pressures and
# the depth of anaesthesia. Teaching tool; values and time constants are simplified and accelerated.

signal closed
signal settings_changed

const MonitorScreenScript = preload("res://Simulation/MonitorScreen.gd")
const ACCENT := Color("#4cf0b0")
const TEXT_COLOR := Color("#e8f1f4")
const MUTED := Color("#8fa9b4")
const WARN := Color("#ffb06b")
const BAD := Color("#ff7a6a")

# Assigned by Main.gd before the node enters the tree.
var sim_manager: Node = null

var screen: Control
var circuit_toggle: CheckButton
var vent_toggle: CheckButton
var vt_slider: HSlider
var rr_slider: HSlider
var peep_slider: HSlider
var fio2_slider: HSlider
var fgf_slider: HSlider
var vap_slider: HSlider
var vt_label: Label
var rr_label: Label
var peep_label: Label
var fio2_label: Label
var fgf_label: Label
var vap_label: Label
var readout_label: Label
var warning_label: Label
var hint_label: Label
var refresh_timer := 0.0
var loading := false


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    visible = false
    mouse_filter = Control.MOUSE_FILTER_STOP
    z_index = 300
    _build()


func _unhandled_input(event: InputEvent) -> void:
    if visible and event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        close()


func _label(value: String, font_size: int, color: Color) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.custom_minimum_size.x = 140
    return label


# Dynamic text goes into a fixed-size box: its height can no longer change while a slider is dragged
# (a wrapping label that changes line count moved the controls under the finger and made the panel jitter/freeze).
func _boxed(label: Label, min_size: Vector2) -> Control:
    var box := Control.new()
    box.custom_minimum_size = min_size
    box.clip_contents = true
    label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    box.add_child(label)
    return box


func _panel(color: Color) -> PanelContainer:
    var panel := PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = Color("#244653")
    style.set_border_width_all(1)
    style.set_corner_radius_all(10)
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 10
    style.content_margin_bottom = 10
    panel.add_theme_stylebox_override("panel", style)
    return panel


func _slider_row(parent: Control, caption: String, min_v: float, max_v: float, step_v: float, value: float) -> Array:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    parent.add_child(row)
    var name_label := _label(caption, 13, TEXT_COLOR)
    name_label.custom_minimum_size.x = 128
    row.add_child(name_label)
    var slider := HSlider.new()
    slider.min_value = min_v
    slider.max_value = max_v
    slider.step = step_v
    slider.value = value
    slider.custom_minimum_size = Vector2(140, 36)
    slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    slider.value_changed.connect(_on_slider_changed)
    row.add_child(slider)
    var value_label := _label("", 13, ACCENT)
    value_label.autowrap_mode = TextServer.AUTOWRAP_OFF
    row.add_child(_boxed(value_label, Vector2(130, 24)))
    return [slider, value_label]


func _build() -> void:
    var scrim := ColorRect.new()
    scrim.color = Color(0.0, 0.0, 0.0, 0.8)
    scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    scrim.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(scrim)
    var card := _panel(Color(0.035, 0.07, 0.095, 0.98))
    card.anchor_left = 0.03
    card.anchor_right = 0.97
    card.anchor_top = 0.03
    card.anchor_bottom = 0.97
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 8)
    card.add_child(column)

    var header := HBoxContainer.new()
    column.add_child(header)
    var title := _label("ANESTEZİ CİHAZI  —  VENTİLATÖR VE İDAME", 20, TEXT_COLOR)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(title)
    var close_button := Button.new()
    close_button.text = "KAPAT"
    close_button.custom_minimum_size = Vector2(120, 42)
    close_button.focus_mode = Control.FOCUS_NONE
    close_button.pressed.connect(close)
    header.add_child(close_button)

    var body := HBoxContainer.new()
    body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    body.add_theme_constant_override("separation", 12)
    column.add_child(body)

    # Left: live ventilator screen and read-outs (scrollable on compact phones).
    var left := _panel(Color(0.05, 0.1, 0.13, 0.95))
    left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    left.size_flags_stretch_ratio = 0.95
    body.add_child(left)
    var left_scroll := ScrollContainer.new()
    left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    left.add_child(left_scroll)
    var left_box := VBoxContainer.new()
    left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    left_box.add_theme_constant_override("separation", 8)
    left_scroll.add_child(left_box)
    screen = MonitorScreenScript.new()
    screen.set("mode", "vent")
    screen.custom_minimum_size = Vector2(360, 210)
    screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    left_box.add_child(screen)
    readout_label = _label("", 13, TEXT_COLOR)
    readout_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    left_box.add_child(readout_label)
    warning_label = _label("", 13, WARN)
    warning_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    left_box.add_child(warning_label)
    var left_pad := Control.new()
    left_pad.custom_minimum_size = Vector2(0, 14)
    left_box.add_child(left_pad)

    # Right: controls.
    var right := _panel(Color(0.05, 0.1, 0.13, 0.95))
    right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right.size_flags_stretch_ratio = 1.15
    body.add_child(right)
    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    right.add_child(scroll)
    var right_box := VBoxContainer.new()
    right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right_box.add_theme_constant_override("separation", 6)
    scroll.add_child(right_box)

    right_box.add_child(_label("DEVRE VE VENTİLATÖR", 13, ACCENT))
    circuit_toggle = CheckButton.new()
    circuit_toggle.text = "Solunum devresi hastanın tüpüne bağlı"
    circuit_toggle.focus_mode = Control.FOCUS_NONE
    circuit_toggle.custom_minimum_size.y = 42
    circuit_toggle.toggled.connect(_on_toggle_changed)
    right_box.add_child(circuit_toggle)
    vent_toggle = CheckButton.new()
    vent_toggle.text = "Ventilatör AÇIK (hacim kontrollü)"
    vent_toggle.focus_mode = Control.FOCUS_NONE
    vent_toggle.custom_minimum_size.y = 42
    vent_toggle.toggled.connect(_on_toggle_changed)
    right_box.add_child(vent_toggle)

    var vt_parts := _slider_row(right_box, "Tidal hacim (Vt)", 200.0, 800.0, 10.0, 500.0)
    vt_slider = vt_parts[0]
    vt_label = vt_parts[1]
    var rr_parts := _slider_row(right_box, "Solunum sayısı", 6.0, 30.0, 1.0, 12.0)
    rr_slider = rr_parts[0]
    rr_label = rr_parts[1]
    var peep_parts := _slider_row(right_box, "PEEP (cmH₂O)", 0.0, 15.0, 1.0, 5.0)
    peep_slider = peep_parts[0]
    peep_label = peep_parts[1]
    var fio2_parts := _slider_row(right_box, "FiO₂ (%)", 21.0, 100.0, 1.0, 50.0)
    fio2_slider = fio2_parts[0]
    fio2_label = fio2_parts[1]

    right_box.add_child(_label("TAZE GAZ VE İNHALASYON ANESTEZİĞİ", 13, ACCENT))
    var fgf_parts := _slider_row(right_box, "Taze gaz akışı (L/dk)", 0.5, 8.0, 0.5, 2.0)
    fgf_slider = fgf_parts[0]
    fgf_label = fgf_parts[1]
    var vap_parts := _slider_row(right_box, "Sevofluran vaporizör (%)", 0.0, 8.0, 0.5, 0.0)
    vap_slider = vap_parts[0]
    vap_label = vap_parts[1]
    hint_label = _label("Sevofluran MAC ≈ %2,0. Hedef: ~0,7–1,3 MAC ve derinlik göstergesi 40–60. Yüksek taze gaz akışı ajanı daha çabuk yükseltir ve çıkarır. Ajan, devre bağlı ve ventilatör açıkken hastaya ulaşır.", 12, MUTED)
    right_box.add_child(hint_label)
    var right_pad := Control.new()
    right_pad.custom_minimum_size = Vector2(0, 18)
    right_box.add_child(right_pad)
    add_child(card)


func open_panel() -> void:
    visible = true
    _load_from_sim()
    _update_labels()


func close() -> void:
    if not visible:
        return
    visible = false
    closed.emit()


func _patient() -> Object:
    if sim_manager != null:
        return sim_manager.get("patient")
    return null


func _load_from_sim() -> void:
    var p := _patient()
    if p == null:
        return
    loading = true
    circuit_toggle.button_pressed = bool(p.vent_connected)
    vent_toggle.button_pressed = bool(p.vent_on)
    vt_slider.value = float(p.vent_vt)
    rr_slider.value = float(p.vent_rr)
    peep_slider.value = float(p.vent_peep)
    fio2_slider.value = roundf(float(p.oxygen_fraction) * 100.0)
    fgf_slider.value = float(p.fgf)
    vap_slider.value = float(p.vaporizer)
    loading = false


func _on_slider_changed(_value: float) -> void:
    _apply()


func _on_toggle_changed(_pressed: bool) -> void:
    _apply()


func _apply() -> void:
    _update_labels()
    if loading or sim_manager == null:
        return
    var p := _patient()
    if p != null and circuit_toggle.button_pressed and not bool(p.has_secured_airway()):
        circuit_toggle.set_pressed_no_signal(false)
        warning_label.text = "Devre bağlanamıyor: hava yolu henüz güvene alınmadı (trakeal tüp veya LMA yok)."
    sim_manager.call("set_vent", {
        "on": vent_toggle.button_pressed, "connected": circuit_toggle.button_pressed,
        "vt": vt_slider.value, "rr": rr_slider.value, "peep": peep_slider.value,
        "fio2": fio2_slider.value / 100.0, "fgf": fgf_slider.value, "vaporizer": vap_slider.value
    })
    settings_changed.emit()


func _update_labels() -> void:
    var ibw := 71.0
    var p := _patient()
    if p != null:
        ibw = float(p.ideal_body_weight())
    vt_label.text = "%d mL  (%.1f mL/kg)" % [roundi(vt_slider.value), vt_slider.value / maxf(ibw, 1.0)]
    rr_label.text = "%d /dk" % roundi(rr_slider.value)
    peep_label.text = "%d" % roundi(peep_slider.value)
    fio2_label.text = "%d%%" % roundi(fio2_slider.value)
    fgf_label.text = "%.1f L/dk" % fgf_slider.value
    vap_label.text = "%.1f %%" % vap_slider.value


func _process(delta: float) -> void:
    if not visible:
        return
    refresh_timer -= delta
    if refresh_timer > 0.0:
        return
    refresh_timer = 0.25
    var p := _patient()
    if p == null:
        readout_label.text = "Simülasyon bağlı değil."
        return
    var params: Dictionary = p.vent_params()
    screen.call("set_vent_params", params)
    screen.call("set_values", p.get_monitor_values(), str(p.vent_mode), float(p.oxygen_fraction))
    var mv := float(params["mv"])
    var dev_name := "LMA" if str(p.airway_device) == "lma" else ("ETT" if str(p.airway_device) == "tube" else "Yok")
    readout_label.text = "Havayolu: %s   •   Dk Vent: %.1f L/dk   •   Ppeak %d / Pplato %d cmH₂O\nEtCO₂ %d mmHg   •   SpO₂ %d%%   •   TOF %d%%\nEt Sevo: %.1f %% (%.2f MAC)   •   BIS: %d" % [
        dev_name, mv, roundi(float(params["ppeak"])), roundi(float(params["pplat"])),
        roundi(float(p.etco2)), roundi(float(p.spo2)), roundi(float(params.get("tof", 1.0)) * 100.0),
        float(params["et_agent"]), float(params["mac"]), roundi(float(params["bis"]))]
    var warnings: Array = []
    var vt_per_kg := vt_slider.value / maxf(float(params["ibw"]), 1.0)
    if not bool(p.has_secured_airway()):
        warnings.append("Hava yolu güvende değil: devre/ventilatör etkisiz.")
    elif not bool(params["connected"]):
        warnings.append("Devre hastaya bağlı değil.")
    elif not bool(params["on"]):
        warnings.append("Ventilatör kapalı: yalnızca elle ventilasyon (sınırlı süre).")
    if str(p.airway_device) == "lma" and float(params["ppeak"]) > 20.0:
        warnings.append("LMA ile tepe basınç >20 cmH₂O: kaçak riski, Vt'yi düşük tut.")
    if vt_per_kg > 8.5:
        warnings.append("Tidal hacim yüksek (>8 mL/kg): akciğer hasarı riski.")
    elif vt_per_kg < 5.0 and bool(params["on"]):
        warnings.append("Tidal hacim düşük (<6 mL/kg).")
    if float(params["ppeak"]) > 30.0:
        warnings.append("Tepe basınç yüksek (>30 cmH₂O).")
    if bool(params["machine"]):
        if float(p.etco2) > 50.0:
            warnings.append("EtCO₂ yüksek: ventilasyonu artır.")
        elif float(p.etco2) < 28.0:
            warnings.append("EtCO₂ düşük: ventilasyonu azalt.")
    if bool(p.awareness_flag):
        warnings.append("FARKINDALIK RİSKİ: hasta felçli ama yeterince uyutulmamış. Sevofluranı artır / uyutucu ver.")
    elif float(params["mac"]) < 0.5 and float(p.drug_nmb) > 0.5 and bool(params["connected"]):
        warnings.append("Anestezi derinliği düşüyor: idame için sevofluran aç.")
    warning_label.text = "\n".join(PackedStringArray(warnings))
