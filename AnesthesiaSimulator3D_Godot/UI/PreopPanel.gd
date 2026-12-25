extends Control

# Pre-operative panel: airway assessment and equipment check (data-driven from Core/CaseData.gd, "preop").
# Teaching tool with fictional patient data. All changing text sits in fixed-size boxes (stable layout).
#
# `state` is shared with Main.gd:  {"airway": {step_id: true}, "equipment": {item_id: "ok"|"fault"|"fixed"}, "wrong": int}

signal closed
signal progress_changed

const CaseDataScript = preload("res://Core/CaseData.gd")
const AudioManagerScript = preload("res://Core/AudioManager.gd")
const ACCENT := Color("#4cf0b0")
const TEXT_COLOR := Color("#e8f1f4")
const MUTED := Color("#8fa9b4")
const GOOD := Color("#6be0a4")
const BAD := Color("#ff8b78")
const AMBER := Color("#f4c95d")

var state: Dictionary = {}
var case_id := "case_001"

var airway_steps: Array = []
var equipment_items: Array = []
var current_step := 0
var wrong_in_step := 0
var tab_airway: Button
var tab_equipment: Button
var airway_view: Control
var equipment_view: Control
var step_list: VBoxContainer
var canvas: ExamCanvas
var prompt_label: Label
var options_box: VBoxContainer
var result_label: Label
var equipment_list: VBoxContainer
var summary_label: Label


# ---------------------------------------------------------------- exam drawings
class ExamCanvas extends Control:
    const LOGICAL := Vector2(360.0, 230.0)
    var kind := "none"
    var value := 0.0

    func set_exam(new_kind: String, new_value: float) -> void:
        kind = new_kind
        value = new_value
        queue_redraw()

    func _text(text_value: String, at: Vector2, font_size: int, color: Color) -> void:
        draw_string(ThemeDB.fallback_font, at, text_value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

    func _ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
        var pts := PackedVector2Array()
        for i in range(40):
            var a := TAU * float(i) / 40.0
            pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
        draw_colored_polygon(pts, color)

    func _draw() -> void:
        var s := minf(size.x / LOGICAL.x, size.y / LOGICAL.y)
        var origin := (size - LOGICAL * s) * 0.5
        draw_set_transform(origin, 0.0, Vector2.ONE * s)
        draw_rect(Rect2(Vector2.ZERO, LOGICAL), Color("#0a1a24"))
        match kind:
            "mallampati":
                _draw_mallampati()
            "mouth":
                _draw_mouth()
            "tmd":
                _draw_tmd()
            "neck":
                _draw_neck()
            "teeth":
                _draw_teeth()
            _:
                _text("Bulguları birleştir", Vector2(110.0, 118.0), 14, Color("#6f8791"))
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    func _draw_mallampati() -> void:
        var cls := int(roundf(value))
        _text("AĞIZ İÇİ GÖRÜNÜM", Vector2(8.0, 16.0), 11, Color("#9edbc6"))
        _ellipse(Vector2(180.0, 118.0), 112.0, 84.0, Color("#4a1420"))
        # Hard palate (always visible), soft palate (classes I-III).
        draw_colored_polygon(PackedVector2Array([Vector2(90.0, 76.0), Vector2(180.0, 58.0), Vector2(270.0, 76.0), Vector2(270.0, 92.0), Vector2(180.0, 76.0), Vector2(90.0, 92.0)]), Color("#e8c5a2"))
        if cls <= 3:
            draw_colored_polygon(PackedVector2Array([Vector2(96.0, 92.0), Vector2(180.0, 76.0), Vector2(264.0, 92.0), Vector2(250.0, 112.0), Vector2(180.0, 100.0), Vector2(110.0, 112.0)]), Color("#d98591"))
        else:
            draw_colored_polygon(PackedVector2Array([Vector2(96.0, 92.0), Vector2(180.0, 76.0), Vector2(264.0, 92.0), Vector2(250.0, 104.0), Vector2(180.0, 92.0), Vector2(110.0, 104.0)]), Color("#e8c5a2"))
        # Uvula and tonsillar pillars.
        if cls == 1:
            _ellipse(Vector2(180.0, 118.0), 9.0, 20.0, Color("#ef9da5"))
            draw_arc(Vector2(118.0, 130.0), 34.0, deg_to_rad(250.0), deg_to_rad(330.0), 12, Color("#c46a78"), 4.0, false)
            draw_arc(Vector2(242.0, 130.0), 34.0, deg_to_rad(210.0), deg_to_rad(290.0), 12, Color("#c46a78"), 4.0, false)
        elif cls == 2:
            _ellipse(Vector2(180.0, 108.0), 8.0, 7.0, Color("#ef9da5"))
        # Tongue.
        _ellipse(Vector2(180.0, 170.0), 100.0, 40.0, Color("#c85c76"))
        draw_line(Vector2(180.0, 135.0), Vector2(180.0, 205.0), Color("#a84860"), 2.0)

    func _draw_mouth() -> void:
        var px_per_cm := 22.0
        var gap := value * px_per_cm
        var top_y := 112.0 - gap * 0.5
        var bottom_y := 112.0 + gap * 0.5
        _text("KESİCİ DİŞLER ARASI MESAFE", Vector2(8.0, 16.0), 11, Color("#9edbc6"))
        draw_rect(Rect2(110.0, 20.0, 80.0, top_y - 20.0), Color("#d98591"))
        draw_rect(Rect2(110.0, bottom_y, 80.0, 210.0 - bottom_y), Color("#d98591"))
        draw_rect(Rect2(122.0, top_y - 26.0, 56.0, 26.0), Color("#f4efe4"))
        draw_rect(Rect2(122.0, bottom_y, 56.0, 26.0), Color("#f4efe4"))
        # Ruler (zero at the upper incisor edge).
        var x := 240.0
        draw_line(Vector2(x, top_y), Vector2(x, top_y + 8.0 * px_per_cm), Color("#e6d2ac"), 2.0)
        for i in range(0, 9):
            var y := top_y + float(i) * px_per_cm
            draw_line(Vector2(x, y), Vector2(x + 12.0, y), Color("#e6d2ac"), 2.0)
            _text("%d" % i, Vector2(x + 18.0, y + 4.0), 11, Color("#e6d2ac"))
        draw_line(Vector2(190.0, bottom_y), Vector2(x, bottom_y), Color(0.4, 0.9, 0.7, 0.5), 1.0)
        draw_line(Vector2(190.0, top_y), Vector2(x, top_y), Color(0.4, 0.9, 0.7, 0.5), 1.0)

    func _draw_tmd() -> void:
        var px_per_cm := 22.0
        var chin := Vector2(90.0, 80.0)
        var direction := Vector2(cos(deg_to_rad(40.0)), sin(deg_to_rad(40.0)))
        var notch := chin + direction * value * px_per_cm
        _text("TİROMENTAL MESAFE (yan görünüm)", Vector2(8.0, 16.0), 11, Color("#9edbc6"))
        # Jaw, neck and larynx outline.
        draw_polyline(PackedVector2Array([Vector2(40.0, 60.0), Vector2(60.0, 78.0), chin, Vector2(150.0, 92.0), Vector2(230.0, 100.0)]), Color("#e0b79a"), 3.0, false)
        draw_polyline(PackedVector2Array([Vector2(120.0, 200.0), notch + Vector2(-14.0, 20.0), notch + Vector2(-6.0, -6.0), notch, notch + Vector2(26.0, 6.0), Vector2(240.0, 210.0)]), Color("#e0b79a"), 3.0, false)
        draw_circle(chin, 4.0, Color("#ffd166"))
        draw_circle(notch, 4.0, Color("#ff7a6a"))
        _text("çene ucu", chin + Vector2(-60.0, -6.0), 10, Color("#ffd166"))
        _text("tiroid çentiği", notch + Vector2(10.0, 4.0), 10, Color("#ff9a8a"))
        # Ruler along the line, starting at the chin.
        for i in range(0, 11):
            var p := chin + direction * float(i) * px_per_cm
            var n := direction.orthogonal() * 7.0
            draw_line(p, p + n, Color("#e6d2ac"), 2.0)
            if i % 1 == 0:
                _text("%d" % i, p + n * 1.8, 10, Color("#e6d2ac"))
        draw_line(chin, chin + direction * 10.0 * px_per_cm, Color("#e6d2ac"), 1.5)

    func _draw_neck() -> void:
        var tilt := deg_to_rad(value)
        var pivot := Vector2(170.0, 170.0)
        _text("BOYUN EKSTANSİYONU (yan görünüm)", Vector2(8.0, 16.0), 11, Color("#9edbc6"))
        draw_line(pivot, Vector2(170.0, 225.0), Color("#e0b79a"), 10.0)
        draw_line(pivot, pivot + Vector2(0.0, -62.0), Color(0.5, 0.6, 0.7, 0.5), 1.5)
        var head_dir := Vector2(sin(tilt), -cos(tilt))
        var head_center := pivot + head_dir * 62.0
        draw_line(pivot, head_center, Color("#e0b79a"), 10.0)
        _ellipse(head_center, 36.0, 40.0, Color("#e0b79a"))
        var face_dir := Vector2(-cos(tilt), -sin(tilt))
        draw_colored_polygon(PackedVector2Array([head_center + face_dir * 36.0 + Vector2(0.0, -6.0), head_center + face_dir * 52.0 + Vector2(0.0, 4.0), head_center + face_dir * 36.0 + Vector2(0.0, 8.0)]), Color("#d6a283"))
        draw_arc(pivot, 48.0, deg_to_rad(-90.0), deg_to_rad(-90.0) + tilt, 20, Color("#ffd166"), 2.0, false)
        _text("%d°" % int(roundf(value)), pivot + Vector2(54.0, -40.0), 14, Color("#ffd166"))

    func _draw_teeth() -> void:
        var variant := int(roundf(value))
        _text("DİŞ YAPISI", Vector2(8.0, 16.0), 11, Color("#9edbc6"))
        draw_rect(Rect2(70.0, 70.0, 220.0, 24.0), Color("#d98591"))
        for i in range(8):
            var x := 78.0 + float(i) * 26.0
            var rect := Rect2(x, 90.0, 22.0, 34.0)
            if variant == 1 and i == 3:
                var tilt := deg_to_rad(18.0)
                var pivot := Vector2(x + 11.0, 90.0)
                var corners := PackedVector2Array()
                for corner in [Vector2(-11.0, 0.0), Vector2(11.0, 0.0), Vector2(11.0, 34.0), Vector2(-11.0, 34.0)]:
                    corners.append(pivot + (corner as Vector2).rotated(tilt))
                draw_colored_polygon(corners, Color("#f4efe4"))
            elif variant == 3 and (i == 3 or i == 4):
                draw_rect(Rect2(x, 90.0, 22.0, 48.0), Color("#f4efe4"))
            else:
                draw_rect(rect, Color("#f4efe4"))
            draw_rect(rect, Color("#7a6a6a"), false, 1.0)


# ---------------------------------------------------------------- state helpers
static func completion(shared_state: Dictionary, for_case: String) -> Dictionary:
    var data: Dictionary = CaseDataScript.get_case(for_case)
    var preop: Dictionary = data.get("preop", {})
    var airway_total: int = (preop.get("airway", []) as Array).size()
    var equipment_total: int = (preop.get("equipment", []) as Array).size()
    var airway_state: Dictionary = shared_state.get("airway", {})
    var equipment_state: Dictionary = shared_state.get("equipment", {})
    var equipment_done := 0
    for key in equipment_state.keys():
        var value := str(equipment_state[key])
        if value == "ok" or value == "fixed":
            equipment_done += 1
    var airway_done := airway_state.size()
    return {
        "airway_done": airway_done, "airway_total": airway_total,
        "equipment_done": equipment_done, "equipment_total": equipment_total,
        "wrong": int(shared_state.get("wrong", 0)),
        "complete": airway_total > 0 and airway_done >= airway_total and equipment_done >= equipment_total
    }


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


# ---------------------------------------------------------------- UI helpers
func _label(value: String, font_size: int, color: Color) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    return label


func _boxed(label: Label, min_size: Vector2) -> Control:
    var box := Control.new()
    box.custom_minimum_size = min_size
    box.clip_contents = true
    label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    box.add_child(label)
    return box


func _button(caption: String, callback: Callable, height: float = 46.0) -> Button:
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


var equipment_scroll: ScrollContainer
var step_scroll: ScrollContainer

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
    header.add_theme_constant_override("separation", 8)
    column.add_child(header)
    var title := _label("ÖN DEĞERLENDİRME & EKİPMAN", 20, TEXT_COLOR)
    title.autowrap_mode = TextServer.AUTOWRAP_OFF
    title.clip_text = true
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(title)
    tab_airway = _button("HAVA YOLU", _show_airway, 42.0)
    tab_airway.custom_minimum_size.x = 155
    header.add_child(tab_airway)
    tab_equipment = _button("EKİPMAN KONTROLÜ", _show_equipment, 42.0)
    tab_equipment.custom_minimum_size.x = 195
    header.add_child(tab_equipment)
    var close_button := _button("KAPAT", close, 42.0)
    close_button.custom_minimum_size.x = 105
    header.add_child(close_button)

    summary_label = _label("", 13, AMBER)
    summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.add_child(summary_label)

    airway_view = _build_airway()
    airway_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
    column.add_child(airway_view)
    equipment_view = _build_equipment()
    equipment_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
    column.add_child(equipment_view)
    add_child(card)


func _build_airway() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    var left := _panel(Color(0.05, 0.1, 0.13, 0.95))
    left.custom_minimum_size.x = 240
    row.add_child(left)
    var left_box := VBoxContainer.new()
    left_box.add_theme_constant_override("separation", 6)
    left.add_child(left_box)
    var heading := _label("BULGULAR", 13, ACCENT)
    heading.autowrap_mode = TextServer.AUTOWRAP_OFF
    left_box.add_child(heading)
    step_scroll = ScrollContainer.new()
    step_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    step_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    left_box.add_child(step_scroll)
    step_list = VBoxContainer.new()
    step_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    step_list.add_theme_constant_override("separation", 6)
    step_scroll.add_child(step_list)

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
    canvas = ExamCanvas.new()
    canvas.custom_minimum_size = Vector2(0, 190)
    canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right_box.add_child(canvas)
    prompt_label = _label("", 15, TEXT_COLOR)
    prompt_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right_box.add_child(prompt_label)
    options_box = VBoxContainer.new()
    options_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    options_box.add_theme_constant_override("separation", 6)
    right_box.add_child(options_box)
    result_label = _label("", 14, AMBER)
    result_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right_box.add_child(result_label)
    var pad := Control.new()
    pad.custom_minimum_size = Vector2(0, 18)
    right_box.add_child(pad)
    return row


func _build_equipment() -> Control:
    var panel := _panel(Color(0.05, 0.1, 0.13, 0.95))
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 8)
    panel.add_child(box)
    var heading := _label("EKİPMANI SIRAYLA KONTROL ET (arıza varsa düzelt)", 13, ACCENT)
    heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(heading)
    equipment_scroll = ScrollContainer.new()
    equipment_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    equipment_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(equipment_scroll)
    equipment_list = VBoxContainer.new()
    equipment_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    equipment_list.add_theme_constant_override("separation", 8)
    equipment_scroll.add_child(equipment_list)
    return panel


# ---------------------------------------------------------------- open / close
func open_panel(for_case: String) -> void:
    case_id = for_case
    var data: Dictionary = CaseDataScript.get_case(case_id)
    var preop: Dictionary = data.get("preop", {})
    airway_steps = preop.get("airway", [])
    equipment_items = preop.get("equipment", [])
    if not state.has("airway"):
        state["airway"] = {}
    if not state.has("equipment"):
        state["equipment"] = {}
    if not state.has("wrong"):
        state["wrong"] = 0
    current_step = 0
    for i in range(airway_steps.size()):
        var step: Dictionary = airway_steps[i]
        if not (state["airway"] as Dictionary).has(str(step["id"])):
            current_step = i
            break
    visible = true
    _show_airway()


func close() -> void:
    if not visible:
        return
    visible = false
    closed.emit()


func _show_airway() -> void:
    airway_view.visible = true
    equipment_view.visible = false
    tab_airway.disabled = true
    tab_equipment.disabled = false
    _rebuild_steps()
    _show_step(current_step)
    _refresh_summary()


func _show_equipment() -> void:
    airway_view.visible = false
    equipment_view.visible = true
    tab_airway.disabled = false
    tab_equipment.disabled = true
    _rebuild_equipment()
    _refresh_summary()


func _refresh_summary() -> void:
    var info: Dictionary = completion(state, case_id)
    summary_label.text = "Hava yolu değerlendirmesi: %d / %d     Ekipman kontrolü: %d / %d     Hatalı yanıt: %d" % [
        int(info["airway_done"]), int(info["airway_total"]), int(info["equipment_done"]), int(info["equipment_total"]), int(info["wrong"])]


# ---------------------------------------------------------------- airway assessment
func _rebuild_steps() -> void:
    var saved_y := step_scroll.scroll_vertical if step_scroll != null else 0
    for child in step_list.get_children():
        child.queue_free()
    for i in range(airway_steps.size()):
        var step: Dictionary = airway_steps[i]
        var done := (state["airway"] as Dictionary).has(str(step["id"]))
        var b := _button("%s%s" % ["✓ " if done else "", str(step["title"])], _show_step.bind(i), 48.0)
        b.alignment = HORIZONTAL_ALIGNMENT_LEFT
        if done:
            b.add_theme_color_override("font_color", GOOD)
        step_list.add_child(b)
    var pad := Control.new()
    pad.custom_minimum_size = Vector2(0, 14)
    step_list.add_child(pad)
    if step_scroll != null:
        step_scroll.set_deferred("scroll_vertical", saved_y)


func _show_step(index: int) -> void:
    if index < 0 or index >= airway_steps.size():
        return
    current_step = index
    wrong_in_step = 0
    var step: Dictionary = airway_steps[index]
    canvas.set_exam(str(step["draw"]), float(step["value"]))
    prompt_label.text = "%s — %s" % [str(step["title"]), str(step["prompt"])]
    var done := (state["airway"] as Dictionary).has(str(step["id"]))
    result_label.text = ("Doğru: " + str(step["explain"])) if done else ""
    result_label.add_theme_color_override("font_color", GOOD if done else AMBER)
    for child in options_box.get_children():
        child.queue_free()
    var options: Array = step["options"]
    for i in range(options.size()):
        var b := _button(str(options[i]), _on_option.bind(i), 46.0)
        b.disabled = done
        options_box.add_child(b)


func _on_option(option_index: int) -> void:
    var step: Dictionary = airway_steps[current_step]
    if option_index == int(step["correct"]):
        (state["airway"] as Dictionary)[str(step["id"])] = true
        result_label.text = "Doğru: " + str(step["explain"])
        result_label.add_theme_color_override("font_color", GOOD)
        AudioManagerScript.play_event("success")
        _rebuild_steps()
        for child in options_box.get_children():
            if child is Button:
                (child as Button).disabled = true
        progress_changed.emit()
        _refresh_summary()
    else:
        wrong_in_step += 1
        state["wrong"] = int(state["wrong"]) + 1
        AudioManagerScript.play_event("error")
        if wrong_in_step >= 2:
            result_label.text = "Yanlış. İpucu: " + str(step["explain"])
        else:
            result_label.text = "Yanlış, bulguyu tekrar incele."
        result_label.add_theme_color_override("font_color", BAD)
        progress_changed.emit()
        _refresh_summary()


# ---------------------------------------------------------------- equipment check
func _rebuild_equipment() -> void:
    var saved_y := equipment_scroll.scroll_vertical if equipment_scroll != null else 0
    for child in equipment_list.get_children():
        child.queue_free()
    var equipment_state: Dictionary = state["equipment"]
    for item in equipment_items:
        var entry: Dictionary = item
        var item_id := str(entry["id"])
        var item_state := str(equipment_state.get(item_id, "todo"))
        var row := HBoxContainer.new()
        row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_theme_constant_override("separation", 10)
        var name_label := _label(str(entry["title"]), 14, TEXT_COLOR)
        name_label.custom_minimum_size.x = 220
        name_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
        row.add_child(name_label)
        var status_text := "kontrol edilmedi"
        var status_color := MUTED
        var button_text := "KONTROL ET"
        var enabled := true
        match item_state:
            "ok":
                status_text = str(entry["ok_text"])
                status_color = GOOD
                button_text = "✓ TAMAM"
                enabled = false
            "fault":
                status_text = str(entry["fault_text"])
                status_color = BAD
                button_text = "DEĞİŞTİR / DÜZELT"
            "fixed":
                status_text = str(entry["fix_text"])
                status_color = GOOD
                button_text = "✓ TAMAM"
                enabled = false
        var status_label := _label(status_text, 13, status_color)
        status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(status_label)
        var action := _button(button_text, _on_equipment_pressed.bind(item_id), 44.0)
        action.custom_minimum_size.x = 175
        action.disabled = not enabled
        row.add_child(action)
        equipment_list.add_child(row)
    var pad := Control.new()
    pad.custom_minimum_size = Vector2(0, 22)
    equipment_list.add_child(pad)
    if equipment_scroll != null:
        equipment_scroll.set_deferred("scroll_vertical", saved_y)


func _on_equipment_pressed(item_id: String) -> void:
    var equipment_state: Dictionary = state["equipment"]
    var current := str(equipment_state.get(item_id, "todo"))
    var entry: Dictionary = {}
    for item in equipment_items:
        var candidate: Dictionary = item
        if str(candidate["id"]) == item_id:
            entry = candidate
    if entry.is_empty():
        return
    if current == "todo":
        if str(entry["fault_text"]) != "":
            equipment_state[item_id] = "fault"
            AudioManagerScript.play_event("error")
        else:
            equipment_state[item_id] = "ok"
            AudioManagerScript.play_event("click")
    elif current == "fault":
        equipment_state[item_id] = "fixed"
        AudioManagerScript.play_event("success")
    _rebuild_equipment()
    progress_changed.emit()
    _refresh_summary()
