extends Control

# Drug station: prepare labelled syringes from vials and administer them to the patient.
# Teaching tool only: concentrations and dose ranges come from Core/DrugData.gd (typical adult teaching values).
#
# A prepared syringe is a Dictionary:
#   {"drug": id, "conc": amount per mL, "volume": mL still in the syringe, "capacity": mL, "label": text}
# `prepared` is the array owned by Main.gd (shared by reference with the spinal mini game).

signal closed
signal drug_given(drug_id: String, amount: float, result: Dictionary)

const DrugDataScript = preload("res://Core/DrugData.gd")
const ACCENT := Color("#4cf0b0")
const TEXT_COLOR := Color("#e8f1f4")
const MUTED := Color("#8fa9b4")
const MAX_SYRINGES := 8
const AudioManagerScript = preload("res://Core/AudioManager.gd")

# Assigned by Main.gd before the node enters the tree.
var sim_manager: Node = null
var prepared: Array = []
# Shared with Main.gd: one chosen drug per group; locked once administered (except vasopressors).
var choices: Dictionary = {}
var locked: Dictionary = {}
var choice_label: Label
var patient_weight := 80.0

var mode := "prep"
var selected_drug := ""
var syringe_capacity := 5.0
var draw_volume := 0.0
var admin_index := -1
var admin_volume := 0.0
var admin_busy := false

var tab_prep: Button
var tab_admin: Button
var prep_view: Control
var admin_view: Control
var vial_list: VBoxContainer
var drug_card: Label
var size_row: HBoxContainer
var syringe_view: SyringeView
var volume_slider: HSlider
var calc_label: Label
var rating_label: Label
var make_button: Button
var prepared_list: VBoxContainer
var admin_list: VBoxContainer
var admin_detail: Label
var admin_slider: HSlider
var admin_check: CheckButton
var admin_button: Button
var log_label: Label
var banner_label: Label


# ---------------------------------------------------------------- syringe drawing
class SyringeView extends Control:
    var capacity := 5.0
    var volume := 0.0
    var liquid := Color("#9fd8ff")

    func _draw() -> void:
        var w := size.x
        var h := size.y
        var barrel := Rect2(w * 0.5 - 28.0, 28.0, 56.0, h - 90.0)
        draw_rect(barrel, Color(0.85, 0.93, 0.97, 0.15))
        var fill_h := barrel.size.y * clampf(volume / maxf(capacity, 0.1), 0.0, 1.0)
        draw_rect(Rect2(barrel.position.x, barrel.end.y - fill_h, barrel.size.x, fill_h), liquid)
        draw_rect(barrel, Color(0.85, 0.93, 0.97, 0.9), false, 2.0)
        # Graduations.
        var steps := 10
        for i in range(steps + 1):
            var y := barrel.end.y - barrel.size.y * float(i) / float(steps)
            var long_tick := i % 5 == 0
            draw_line(Vector2(barrel.position.x - (14.0 if long_tick else 8.0), y), Vector2(barrel.position.x, y), Color(0.9, 0.95, 1.0, 0.9), 1.5)
            if long_tick:
                draw_string(ThemeDB.fallback_font, Vector2(barrel.position.x - 52.0, y + 4.0), "%.1f" % (capacity * float(i) / float(steps)),
                    HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.85, 0.93, 1.0))
        # Plunger (rod and thumb rest) follows the volume.
        var plunger_y := barrel.end.y - fill_h
        draw_rect(Rect2(barrel.position.x + 4.0, plunger_y - 6.0, barrel.size.x - 8.0, 8.0), Color(0.25, 0.3, 0.34))
        draw_rect(Rect2(w * 0.5 - 4.0, plunger_y - 40.0, 8.0, 36.0), Color(0.6, 0.66, 0.7))
        draw_rect(Rect2(w * 0.5 - 22.0, plunger_y - 46.0, 44.0, 8.0), Color(0.75, 0.8, 0.84))
        # Hub and needle.
        draw_rect(Rect2(w * 0.5 - 10.0, barrel.end.y, 20.0, 14.0), Color(0.8, 0.9, 0.95, 0.9))
        draw_line(Vector2(w * 0.5, barrel.end.y + 14.0), Vector2(w * 0.5, h - 4.0), Color(0.9, 0.93, 0.95), 2.0)


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    visible = false
    mouse_filter = Control.MOUSE_FILTER_STOP
    z_index = 300   # above the equipment workspace (z_index 100) so it can be opened from the airway lab
    var started := Time.get_ticks_msec()
    _build()
    print("[İlaç istasyonu] arayüz kuruldu: %d ms" % (Time.get_ticks_msec() - started))


func _unhandled_input(event: InputEvent) -> void:
    if visible and event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        close()


# ---------------------------------------------------------------- UI helpers
func _label(value: String, font_size: int, color: Color) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.custom_minimum_size.x = 160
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


func _button(caption: String, callback: Callable, height: float = 44.0) -> Button:
    var b := Button.new()
    b.text = caption
    b.custom_minimum_size.y = height
    b.clip_text = true
    b.focus_mode = Control.FOCUS_NONE
    b.pressed.connect(callback)
    return b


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


func _class_color(drug_class: String) -> Color:
    # Colours follow the usual syringe-label convention.
    if drug_class.contains("İndüksiyon"):
        return Color("#f2d34e")
    if drug_class.contains("Opioid"):
        return Color("#5aa0ff")
    if drug_class.contains("Kas gevşetici"):
        return Color("#ff5a4e")
    if drug_class.contains("Vazopresör"):
        return Color("#b982ff")
    if drug_class.contains("Antikolinerjik"):
        return Color("#5ed48a")
    if drug_class.contains("NMB geri"):
        return Color("#52e0c4")
    if drug_class.contains("Lokal anestezik"):
        return Color("#7cd2ff")
    if drug_class.contains("Antiemetik"):
        return Color("#ff9a8a")
    return Color("#b8c2c8")


func _build() -> void:
    var scrim := ColorRect.new()
    scrim.color = Color(0.0, 0.0, 0.0, 0.80)
    scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    scrim.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(scrim)
    var card := _panel(Color(0.035, 0.07, 0.095, 0.99))
    card.anchor_left = 0.03
    card.anchor_right = 0.97
    card.anchor_top = 0.03
    card.anchor_bottom = 0.97
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 8)
    card.add_child(column)

    var header := HBoxContainer.new()
    header.add_theme_constant_override("separation", 8)
    column.add_child(header)
    var title := _label("İLAÇ İSTASYONU", 21, TEXT_COLOR)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(title)
    tab_prep = _button("İLAÇ HAZIRLA", _show_prep, 44.0)
    tab_prep.custom_minimum_size.x = 155
    header.add_child(tab_prep)
    tab_admin = _button("İLAÇ UYGULA", _show_admin, 44.0)
    tab_admin.custom_minimum_size.x = 155
    header.add_child(tab_admin)
    var close_button := _button("KAPAT", close, 44.0)
    close_button.custom_minimum_size.x = 115
    header.add_child(close_button)

    banner_label = _label("", 13, Color("#f4c95d"))
    var b_box := _boxed(banner_label, Vector2(0, 22))
    b_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.add_child(b_box)
    choice_label = _label("", 12, Color("#7fb8a6"))
    var c_box := _boxed(choice_label, Vector2(0, 22))
    c_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.add_child(c_box)

    prep_view = _build_prep()
    prep_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
    column.add_child(prep_view)
    admin_view = _build_admin()
    admin_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
    column.add_child(admin_view)

    var footer := _panel(Color(0.06, 0.11, 0.14, 0.95))
    log_label = _label("Eğitim amaçlı simülasyon: doz aralıkları tipik yetişkin ders kitabı değerleridir.", 13, MUTED)
    var l_box := _boxed(log_label, Vector2(0, 38))
    l_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer.add_child(l_box)
    column.add_child(footer)
    add_child(card)    # attached last: the whole subtree is laid out once, not after every added child


func _build_prep() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)

    # Vials.
    var left := _panel(Color(0.05, 0.1, 0.13, 0.95))
    left.custom_minimum_size.x = 330
    row.add_child(left)
    var left_box := VBoxContainer.new()
    left_box.add_theme_constant_override("separation", 6)
    left.add_child(left_box)
    left_box.add_child(_label("İLAÇ KUTULARI (flakon / ampul)", 13, ACCENT))
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    left_box.add_child(scroll)
    vial_list = VBoxContainer.new()
    vial_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    vial_list.add_theme_constant_override("separation", 6)
    scroll.add_child(vial_list)
    _rebuild_vials()

    # Syringe builder (scrollable on tall mobile UI scales so bottom make button is always reachable!).
    var middle := _panel(Color(0.05, 0.1, 0.13, 0.95))
    middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(middle)
    var mid_scroll := ScrollContainer.new()
    mid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    mid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    middle.add_child(mid_scroll)
    var middle_box := VBoxContainer.new()
    middle_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    middle_box.add_theme_constant_override("separation", 6)
    mid_scroll.add_child(middle_box)
    middle_box.add_child(_label("ŞIRINGA HAZIRLAMA", 13, ACCENT))
    drug_card = _label("Soldan bir ilaç seç.", 14, TEXT_COLOR)
    var dc_box := _boxed(drug_card, Vector2(0, 88))
    dc_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    middle_box.add_child(dc_box)
    size_row = HBoxContainer.new()
    size_row.add_theme_constant_override("separation", 6)
    middle_box.add_child(size_row)
    for size_ml in DrugDataScript.SYRINGE_SIZES:
        var sb := _button("%d mL" % int(size_ml), _select_size.bind(float(size_ml)), 40.0)
        sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        size_row.add_child(sb)
    var builder := HBoxContainer.new()
    builder.size_flags_vertical = Control.SIZE_EXPAND_FILL
    builder.add_theme_constant_override("separation", 10)
    middle_box.add_child(builder)
    syringe_view = SyringeView.new()
    syringe_view.custom_minimum_size = Vector2(115, 220)
    builder.add_child(syringe_view)
    var controls := VBoxContainer.new()
    controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    controls.add_theme_constant_override("separation", 6)
    builder.add_child(controls)
    controls.add_child(_label("Çekilecek hacim (mL)", 13, MUTED))
    volume_slider = HSlider.new()
    volume_slider.min_value = 0.0
    volume_slider.max_value = 5.0
    volume_slider.step = 0.1
    volume_slider.custom_minimum_size = Vector2(180, 40)
    volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    volume_slider.value_changed.connect(_on_volume_changed)
    controls.add_child(volume_slider)
    var step_row := HBoxContainer.new()
    step_row.add_theme_constant_override("separation", 6)
    controls.add_child(step_row)
    var minus := _button("- 0,5", _nudge_volume.bind(-0.5), 38.0)
    minus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    step_row.add_child(minus)
    var plus := _button("+ 0,5", _nudge_volume.bind(0.5), 38.0)
    plus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    step_row.add_child(plus)
    calc_label = _label("", 14, TEXT_COLOR)
    var cc_box := _boxed(calc_label, Vector2(0, 40))
    cc_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    controls.add_child(cc_box)
    rating_label = _label("", 13, Color("#f4c95d"))
    var rr_box := _boxed(rating_label, Vector2(0, 22))
    rr_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    controls.add_child(rr_box)
    make_button = _button("ŞIRINGAYI ETİKETLE VE HAZIRLA", _make_syringe, 48.0)
    controls.add_child(make_button)
    var prep_pad := Control.new()
    prep_pad.custom_minimum_size = Vector2(0, 14)
    middle_box.add_child(prep_pad)

    # Prepared syringes.
    var right := _panel(Color(0.05, 0.1, 0.13, 0.95))
    right.custom_minimum_size.x = 240
    row.add_child(right)
    var right_box := VBoxContainer.new()
    right_box.add_theme_constant_override("separation", 6)
    right.add_child(right_box)
    right_box.add_child(_label("HAZIR ŞIRINGALAR", 13, ACCENT))
    var scroll2 := ScrollContainer.new()
    scroll2.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    right_box.add_child(scroll2)
    prepared_list = VBoxContainer.new()
    prepared_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    prepared_list.add_theme_constant_override("separation", 6)
    scroll2.add_child(prepared_list)
    return row


func _build_admin() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    var left := _panel(Color(0.05, 0.1, 0.13, 0.95))
    left.custom_minimum_size.x = 310
    row.add_child(left)
    var left_box := VBoxContainer.new()
    left_box.add_theme_constant_override("separation", 6)
    left.add_child(left_box)
    left_box.add_child(_label("HAZIR ŞIRINGALAR (damar yolundan)", 13, ACCENT))
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    left_box.add_child(scroll)
    admin_list = VBoxContainer.new()
    admin_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    admin_list.add_theme_constant_override("separation", 6)
    scroll.add_child(admin_list)

    var right := _panel(Color(0.05, 0.1, 0.13, 0.95))
    right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(right)
    var r_scroll := ScrollContainer.new()
    r_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    r_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    right.add_child(r_scroll)
    var right_box := VBoxContainer.new()
    right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right_box.add_theme_constant_override("separation", 8)
    r_scroll.add_child(right_box)
    right_box.add_child(_label("UYGULAMA", 13, ACCENT))
    admin_detail = _label("Soldan bir şırınga seç.", 14, TEXT_COLOR)
    var ad_box := _boxed(admin_detail, Vector2(0, 86))
    ad_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right_box.add_child(ad_box)
    right_box.add_child(_label("Uygulanacak hacim (mL) — gerekirse parça parça ver", 13, MUTED))
    admin_slider = HSlider.new()
    admin_slider.min_value = 0.0
    admin_slider.max_value = 1.0
    admin_slider.step = 0.1
    admin_slider.custom_minimum_size = Vector2(200, 40)
    admin_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    admin_slider.value_changed.connect(_on_admin_volume_changed)
    right_box.add_child(admin_slider)
    admin_check = CheckButton.new()
    admin_check.text = "Etiketi okudum: ilaç, konsantrasyon ve doz doğru"
    admin_check.focus_mode = Control.FOCUS_NONE
    admin_check.custom_minimum_size.y = 42
    admin_check.toggled.connect(_on_admin_check)
    right_box.add_child(admin_check)
    admin_button = _button("DAMAR YOLUNDAN UYGULA (IV)", _give_selected, 48.0)
    admin_button.disabled = true
    right_box.add_child(admin_button)
    var fluid_sep := HSeparator.new()
    right_box.add_child(fluid_sep)
    right_box.add_child(_label("IV SIVI YÖNETİMİ (KRİSTALOİD — %0,9 NaCl / RİNGER LAKTAT)", 13, ACCENT))
    var fluid_row := HBoxContainer.new()
    fluid_row.add_theme_constant_override("separation", 10)
    right_box.add_child(fluid_row)
    var b250 := _button("💧 +250 mL Bolus", _give_fluid_bolus.bind(250.0), 44.0)
    b250.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    fluid_row.add_child(b250)
    var b500 := _button("💧 +500 mL Bolus", _give_fluid_bolus.bind(500.0), 44.0)
    b500.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    fluid_row.add_child(b500)
    var admin_pad := Control.new()
    admin_pad.custom_minimum_size = Vector2(0, 16)
    right_box.add_child(admin_pad)
    return row


func _give_fluid_bolus(ml: float) -> void:
    if sim_manager == null or not sim_manager.has_method("give_fluid_bolus"):
        return
    AudioManagerScript.play_event("inject")
    var result: Dictionary = sim_manager.call("give_fluid_bolus", ml)
    log_label.text = str(result.get("text", "IV sıvı verildi."))
    drug_given.emit("iv_fluid", ml, result)


# ---------------------------------------------------------------- open / close
func open_station(start_mode: String) -> void:
    visible = true
    _rebuild_vials()
    banner_label.text = "Hasta: %.0f kg" % patient_weight
    if start_mode == "admin":
        _show_admin()
    else:
        _show_prep()


func close() -> void:
    if not visible:
        return
    visible = false
    closed.emit()


func _show_prep() -> void:
    mode = "prep"
    prep_view.visible = true
    admin_view.visible = false
    tab_prep.disabled = true
    tab_admin.disabled = false
    _refresh_prepared()
    _refresh_builder()


func _show_admin() -> void:
    mode = "admin"
    prep_view.visible = false
    admin_view.visible = true
    tab_prep.disabled = false
    tab_admin.disabled = true
    admin_index = -1
    _refresh_admin()


# ---------------------------------------------------------------- preparation
func _blocking_choice(id: String) -> String:
    # Returns the id of another drug already chosen in the same group ("" if the drug may be used).
    var group := DrugDataScript.group_of(id)
    if group != "" and choices.has(group) and str(choices[group]) != id:
        return str(choices[group])
    return ""


func _rebuild_vials() -> void:
    for child in vial_list.get_children():
        child.queue_free()
    for group in DrugDataScript.GROUP_ORDER:
        var ids: Array = DrugDataScript.ids_in_group(str(group))
        if ids.is_empty():
            continue
        var group_title := _label(str(DrugDataScript.GROUP_TITLES.get(group, group)), 12, ACCENT)
        group_title.autowrap_mode = TextServer.AUTOWRAP_OFF
        group_title.clip_text = true
        vial_list.add_child(group_title)
        for id in ids:
            var d: Dictionary = DrugDataScript.get_drug(str(id))
            var other := _blocking_choice(str(id))
            var caption := "%s\n%s" % [str(d["name"]), str(d["conc_text"])]
            if other != "":
                caption = "%s\n(bu grupta seçili: %s)" % [str(d["name"]), str(DrugDataScript.get_drug(other)["short"])]
            var b := _button(caption, _select_drug.bind(str(id)), 62.0)
            b.alignment = HORIZONTAL_ALIGNMENT_LEFT
            b.add_theme_color_override("font_color", _class_color(str(d["class"])))
            b.disabled = other != ""
            vial_list.add_child(b)
    _refresh_choice_summary()


func _refresh_choice_summary() -> void:
    if choice_label == null:
        return
    var parts: Array = []
    for group in DrugDataScript.GROUP_ORDER:
        if choices.has(group):
            var d: Dictionary = DrugDataScript.get_drug(str(choices[group]))
            parts.append("%s%s" % [str(d["short"]), " (uygulandı)" if bool(locked.get(group, false)) else ""])
    choice_label.text = "Seçilen ilaçlar: " + (", ".join(PackedStringArray(parts)) if not parts.is_empty() else "henüz yok")


func _select_drug(id: String) -> void:
    if _blocking_choice(id) != "":
        log_label.text = "Bu işlem için bu gruptan zaten bir ilaç seçildi."
        return
    selected_drug = id
    var d: Dictionary = DrugDataScript.get_drug(id)
    # Pick a sensible default syringe for the drug's typical volume.
    var typical := float(d["ref"]) * (patient_weight if str(d["dose_mode"]) == "per_kg" else 1.0) / float(d["conc"])
    syringe_capacity = 20.0
    for size_ml in DrugDataScript.SYRINGE_SIZES:
        if float(size_ml) >= typical * 1.2:
            syringe_capacity = float(size_ml)
            break
    draw_volume = 0.0
    _refresh_builder()


func _select_size(size_ml: float) -> void:
    syringe_capacity = size_ml
    draw_volume = minf(draw_volume, size_ml)
    _refresh_builder()


func _on_volume_changed(value: float) -> void:
    draw_volume = value
    _refresh_builder(false)


func _nudge_volume(amount: float) -> void:
    draw_volume = clampf(draw_volume + amount, 0.0, syringe_capacity)
    _refresh_builder()


func _refresh_builder(update_slider: bool = true) -> void:
    if selected_drug == "":
        drug_card.text = "Soldan bir ilaç seç."
        make_button.disabled = true
        calc_label.text = ""
        rating_label.text = ""
        syringe_view.volume = 0.0
        syringe_view.queue_redraw()
        return
    var d: Dictionary = DrugDataScript.get_drug(selected_drug)
    drug_card.text = "%s\nSınıf: %s\nKonsantrasyon: %s\nTipik aralık: %s" % [
        str(d["name"]), str(d["class"]), str(d["conc_text"]), _range_text(d)]
    draw_volume = clampf(draw_volume, 0.0, syringe_capacity)
    if update_slider:
        volume_slider.set_block_signals(true)
        volume_slider.max_value = syringe_capacity
        volume_slider.value = draw_volume
        volume_slider.set_block_signals(false)
    syringe_view.capacity = syringe_capacity
    syringe_view.volume = draw_volume
    syringe_view.liquid = _class_color(str(d["class"])).lerp(Color("#cfe9ff"), 0.45)
    syringe_view.queue_redraw()
    var amount := draw_volume * float(d["conc"])
    calc_label.text = "Çekilen: %.1f mL  =  %s" % [draw_volume, DrugDataScript.describe_amount(selected_drug, amount, patient_weight)]
    if draw_volume <= 0.0:
        rating_label.text = ""
    else:
        rating_label.text = "Doz değerlendirmesi: " + DrugDataScript.rate_dose(selected_drug, amount, patient_weight)
    make_button.disabled = draw_volume <= 0.0 or prepared.size() >= MAX_SYRINGES


func _range_text(d: Dictionary) -> String:
    if str(d["dose_mode"]) == "per_kg":
        return "%s–%s %s" % [_num(float(d["min"])), _num(float(d["max"])), str(d["dose_unit"])]
    return "%s–%s %s (tek doz)" % [_num(float(d["min"])), _num(float(d["max"])), str(d["dose_unit"])]


func _num(value: float) -> String:
    if absf(value - roundf(value)) < 0.005:
        return "%d" % int(roundf(value))
    return "%.2f" % value


func _make_syringe() -> void:
    if selected_drug == "" or draw_volume <= 0.0 or prepared.size() >= MAX_SYRINGES:
        return
    var d: Dictionary = DrugDataScript.get_drug(selected_drug)
    var blocking := _blocking_choice(selected_drug)
    if blocking != "":
        log_label.text = "Bu grupta zaten %s seçildi; önce onu at." % str(DrugDataScript.get_drug(blocking)["short"])
        return
    AudioManagerScript.play_event("click")
    choices[DrugDataScript.group_of(selected_drug)] = selected_drug
    var label_text := "%s %s" % [str(d["short"]), str(d["conc_text"])]
    prepared.append({
        "drug": selected_drug, "conc": float(d["conc"]), "volume": draw_volume,
        "capacity": syringe_capacity, "label": label_text
    })
    log_label.text = "Hazırlandı: %s — %.1f mL (%s)" % [label_text, draw_volume, DrugDataScript.describe_amount(selected_drug, draw_volume * float(d["conc"]), patient_weight)]
    draw_volume = 0.0
    _rebuild_vials()
    _refresh_prepared()
    _refresh_builder()


func _release_choice_if_unused(group: String) -> void:
    if group == "" or bool(locked.get(group, false)):
        return
    for entry in prepared:
        var s: Dictionary = entry
        if DrugDataScript.group_of(str(s["drug"])) == group:
            return
    choices.erase(group)


func _discard_syringe(index: int) -> void:
    if index >= 0 and index < prepared.size():
        var group := DrugDataScript.group_of(str(prepared[index]["drug"]))
        prepared.remove_at(index)
        _release_choice_if_unused(group)
        _rebuild_vials()
    _refresh_prepared()
    _refresh_admin()
    _refresh_builder()


func _syringe_text(s: Dictionary) -> String:
    var d: Dictionary = DrugDataScript.get_drug(str(s["drug"]))
    var amount := float(s["volume"]) * float(s["conc"])
    return "%s\n%.1f mL  =  %s %s" % [str(s["label"]), float(s["volume"]), _num(amount), str(d["unit"])]


func _refresh_prepared() -> void:
    for child in prepared_list.get_children():
        child.queue_free()
    if prepared.is_empty():
        prepared_list.add_child(_label("Henüz şırınga yok.", 13, MUTED))
    for i in range(prepared.size()):
        var s: Dictionary = prepared[i]
        var d: Dictionary = DrugDataScript.get_drug(str(s["drug"]))
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 6)
        var info := _label(_syringe_text(s), 13, _class_color(str(d["class"])))
        info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(info)
        var discard := _button("AT", _discard_syringe.bind(i), 44.0)
        discard.custom_minimum_size.x = 64
        row.add_child(discard)
        prepared_list.add_child(row)


# ---------------------------------------------------------------- administration
func _refresh_admin() -> void:
    for child in admin_list.get_children():
        child.queue_free()
    if prepared.is_empty():
        admin_list.add_child(_label("Hazır şırınga yok. Önce 'İLAÇ HAZIRLA' sekmesinden hazırla.", 13, MUTED))
    for i in range(prepared.size()):
        var s: Dictionary = prepared[i]
        var d: Dictionary = DrugDataScript.get_drug(str(s["drug"]))
        var b := _button(_syringe_text(s), _select_admin.bind(i), 66.0)
        b.alignment = HORIZONTAL_ALIGNMENT_LEFT
        b.add_theme_color_override("font_color", _class_color(str(d["class"])))
        admin_list.add_child(b)
    if admin_index >= prepared.size():
        admin_index = -1
    _refresh_admin_detail()


func _select_admin(index: int) -> void:
    admin_index = index
    var s: Dictionary = prepared[index]
    admin_volume = float(s["volume"])
    admin_check.set_pressed_no_signal(false)
    _refresh_admin_detail()


func _on_admin_volume_changed(value: float) -> void:
    admin_volume = value
    _refresh_admin_detail(false)


func _on_admin_check(_pressed: bool) -> void:
    _refresh_admin_detail(false)


func _refresh_admin_detail(update_slider: bool = true) -> void:
    if admin_index < 0 or admin_index >= prepared.size():
        admin_detail.text = "Soldan bir şırınga seç."
        admin_button.disabled = true
        return
    var s: Dictionary = prepared[admin_index]
    admin_volume = clampf(admin_volume, 0.0, float(s["volume"]))
    if update_slider:
        admin_slider.set_block_signals(true)
        admin_slider.max_value = float(s["volume"])
        admin_slider.value = admin_volume
        admin_slider.set_block_signals(false)
    var amount := admin_volume * float(s["conc"])
    admin_detail.text = "%s\nUygulanacak: %.1f mL = %s\nDoz değerlendirmesi: %s" % [
        str(s["label"]), admin_volume, DrugDataScript.describe_amount(str(s["drug"]), amount, patient_weight),
        DrugDataScript.rate_dose(str(s["drug"]), amount, patient_weight)]
    admin_button.disabled = admin_volume <= 0.0 or not admin_check.button_pressed or admin_busy


func _give_selected() -> void:
    if admin_index < 0 or admin_index >= prepared.size() or admin_volume <= 0.0:
        return
    var s: Dictionary = prepared[admin_index]
    var amount := admin_volume * float(s["conc"])
    var drug_id := str(s["drug"])
    var result: Dictionary = {"ok": false, "text": "İlaç sistemi bağlı değil."}
    if sim_manager != null and sim_manager.has_method("give_drug"):
        result = sim_manager.call("give_drug", drug_id, amount, "iv")
    log_label.text = str(result.get("text", ""))
    if bool(result.get("ok", false)):
        s["volume"] = float(s["volume"]) - admin_volume
        var group := DrugDataScript.group_of(drug_id)
        if not (group in ["vasopressor", "reversal", "anticholinergic"]):
            locked[group] = true
        if float(s["volume"]) <= 0.05:
            prepared.remove_at(admin_index)
            admin_index = -1
        _release_choice_if_unused(group)
        _rebuild_vials()
        drug_given.emit(drug_id, amount, result)
    admin_check.set_pressed_no_signal(false)
    _refresh_admin()
