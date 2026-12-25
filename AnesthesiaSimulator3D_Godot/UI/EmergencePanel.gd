extends Control

# Emergence & Safe Extubation / LMA Removal Panel
# Walks the student through closing the vaporizer, giving 100% O2 with high FGF,
# reversing neuromuscular blockade (TOF >= 90%), and safely extubating / removing LMA.

signal closed
signal extubation_completed
signal drug_station_requested
signal ventilator_requested

const AudioManagerScript = preload("res://Core/AudioManager.gd")

var sim_manager: Node = null

var title_label: Label
var vitals_label: Label
var step1_label: Label
var step2_label: Label
var step3_label: Label
var feedback_label: Label
var washout_btn: Button
var drug_btn: Button
var extubate_btn: Button
var refresh_timer := 0.0


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    visible = false
    mouse_filter = Control.MOUSE_FILTER_STOP
    z_index = 310
    _build()


func _unhandled_input(event: InputEvent) -> void:
    if visible and event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        close()


func _build() -> void:
    var scrim := ColorRect.new()
    scrim.color = Color(0.0, 0.0, 0.0, 0.80)
    scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    scrim.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(scrim)

    var card := PanelContainer.new()
    card.anchor_left = 0.06
    card.anchor_right = 0.94
    card.anchor_top = 0.05
    card.anchor_bottom = 0.95
    var st := StyleBoxFlat.new()
    st.bg_color = Color(0.04, 0.08, 0.11, 0.98)
    st.border_color = Color("#3a7c87")
    st.set_border_width_all(2)
    st.set_corner_radius_all(16)
    st.content_margin_left = 22
    st.content_margin_right = 22
    st.content_margin_top = 18
    st.content_margin_bottom = 18
    card.add_theme_stylebox_override("panel", st)
    add_child(card)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 12)
    card.add_child(col)

    var header := HBoxContainer.new()
    col.add_child(header)
    title_label = _label("UYANDIRMA VE GÜVENLİ EKSTÜBASYON", 20, Color("#5bf0b5"))
    title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(title_label)
    var close_btn := Button.new()
    close_btn.text = "KAPAT ✕"
    close_btn.custom_minimum_size = Vector2(115, 40)
    close_btn.focus_mode = Control.FOCUS_NONE
    close_btn.pressed.connect(close)
    header.add_child(close_btn)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    col.add_child(scroll)
    var body := VBoxContainer.new()
    body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    body.add_theme_constant_override("separation", 10)
    scroll.add_child(body)

    vitals_label = _label("", 15, Color("#d8ecf2"))
    body.add_child(vitals_label)
    body.add_child(HSeparator.new())

    # Step 1: Turn off vaporizer & 100% O2 washout
    step1_label = _label("", 14, Color("#e8f2f5"))
    body.add_child(step1_label)
    var row1 := HBoxContainer.new()
    row1.add_theme_constant_override("separation", 10)
    body.add_child(row1)
    washout_btn = _button("1 • Sevofluranı Kapat (%0) + %100 O₂ & 6 L/dk Akış Aç", _on_washout, 44.0)
    washout_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row1.add_child(washout_btn)
    var vent_btn := _button("Ventilatörü Aç", func(): ventilator_requested.emit(), 44.0)
    vent_btn.custom_minimum_size.x = 145
    row1.add_child(vent_btn)

    # Step 2: Reversal / TOF check
    step2_label = _label("", 14, Color("#e8f2f5"))
    body.add_child(step2_label)
    drug_btn = _button("2 • İlaç İstasyonunu Aç (Sugammadeks / Neostigmin + Atropin)", _on_open_drugs, 44.0)
    body.add_child(drug_btn)

    # Step 3: Extubate / Remove LMA
    step3_label = _label("", 14, Color("#e8f2f5"))
    body.add_child(step3_label)
    extubate_btn = _button("3 • Kafi İndir ve Ekstübe Et / LMA'yı Çıkar", _on_extubate, 50.0)
    extubate_btn.disabled = true
    body.add_child(extubate_btn)

    feedback_label = _label("Cerrahi sona erdi. Gazı kapat, kas gevşemesinin döndüğünü (TOF ≥ %90) gör ve güvenle ekstübe et.", 13, Color("#ffd166"))
    body.add_child(feedback_label)
    var pad := Control.new()
    pad.custom_minimum_size = Vector2(0, 16)
    body.add_child(pad)


func open_panel() -> void:
    visible = true
    _refresh()


func close() -> void:
    if not visible:
        return
    visible = false
    closed.emit()


func _patient() -> Object:
    return sim_manager.get("patient") if sim_manager != null else null


func _on_washout() -> void:
    if sim_manager == null:
        return
    AudioManagerScript.play_event("click")
    var p := _patient()
    if p != null:
        sim_manager.call("set_vent", {
            "on": bool(p.vent_on),
            "connected": bool(p.vent_connected),
            "vt": float(p.vent_vt),
            "rr": float(p.vent_rr),
            "peep": float(p.vent_peep),
            "fio2": 1.0,
            "fgf": 6.0,
            "vaporizer": 0.0
        })
        # Gently accelerate teaching washout so students don't wait several minutes
        p.et_agent = minf(float(p.et_agent), 0.35)
    feedback_label.text = "Sevofluran kapatıldı, %100 O₂ ve yüksek akış (6 L/dk) ile ajan hızla yıkanıyor."
    _refresh()


func _on_open_drugs() -> void:
    AudioManagerScript.play_event("click")
    drug_station_requested.emit()


func _on_extubate() -> void:
    if sim_manager == null or not sim_manager.has_method("extubate_patient"):
        return
    AudioManagerScript.play_event("success")
    var res: Dictionary = sim_manager.call("extubate_patient")
    feedback_label.text = "✓ " + str(res.get("text", "Ekstübasyon tamamlandı!"))
    extubation_completed.emit()
    _refresh()


func _process(delta: float) -> void:
    if not visible:
        return
    refresh_timer -= delta
    if refresh_timer <= 0.0:
        refresh_timer = 0.25
        _refresh()


func _refresh() -> void:
    var p := _patient()
    if p == null:
        return
    var is_lma := str(p.airway_device) == "lma"
    title_label.text = "UYANDIRMA VE LMA ÇIKARILMASI" if is_lma else "UYANDIRMA VE GÜVENLİ EKSTÜBASYON"
    var tof_pct := roundi(float(p.tof_ratio()) * 100.0)
    var et_sevo := float(p.et_agent)
    var vap := float(p.vaporizer)
    var fio2_pct := roundi(float(p.oxygen_fraction) * 100.0)
    var spo2 := roundi(float(p.spo2))
    var bis := roundi(float(p.bis_like()))
    vitals_label.text = "SpO₂: %d%%   •   FiO₂: %d%%   •   EtSevo: %.2f%%   •   TOF: %d%%   •   BIS: %d" % [
        spo2, fio2_pct, et_sevo, tof_pct, bis
    ]

    var gas_ok := (vap <= 0.1 and fio2_pct >= 80 and et_sevo <= 0.65)
    var tof_ok := (tof_pct >= 90)
    var already_done := bool(p.extubated)

    step1_label.text = ("%s 1. Anestezi gazı kapatıldı & %%100 O₂ veriliyor (Vaporizör: %.1f%%, EtSevo: %.2f%%)" % [
        "✓" if gas_ok else "○", vap, et_sevo
    ])
    step1_label.add_theme_color_override("font_color", Color("#6ef5be") if gas_ok else Color("#e8f2f5"))

    step2_label.text = ("%s 2. Kas gevşemesi tamamen döndü (TOF: %%%d — hedef ≥ %%90)" % [
        "✓" if tof_ok else "○", tof_pct
    ])
    step2_label.add_theme_color_override("font_color", Color("#6ef5be") if tof_ok else Color("#ffd166"))
    drug_btn.visible = not tof_ok and not already_done

    var dev_text := "LMA'yı Çıkar" if is_lma else "Kafı İndir ve Ekstübe Et"
    if already_done:
        step3_label.text = "✓ 3. Havayolu güvenle çıkarıldı; hasta spontan soluyor."
        step3_label.add_theme_color_override("font_color", Color("#6ef5be"))
        extubate_btn.text = "✓ TAMAMLANDI — PENCEREYİ KAPAT"
        extubate_btn.disabled = true
    else:
        step3_label.text = ("○ 3. Hazır olunca %s" % dev_text)
        extubate_btn.text = "3 • " + dev_text
        extubate_btn.disabled = not (gas_ok and tof_ok)


func _label(txt: String, sz: int, col: Color) -> Label:
    var l := Label.new()
    l.text = txt
    l.add_theme_font_size_override("font_size", sz)
    l.add_theme_color_override("font_color", col)
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    return l


func _button(txt: String, cb: Callable, h: float) -> Button:
    var b := Button.new()
    b.text = txt
    b.custom_minimum_size.y = h
    b.focus_mode = Control.FOCUS_NONE
    b.pressed.connect(cb)
    return b
