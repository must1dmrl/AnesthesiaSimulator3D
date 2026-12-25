extends Control

# In-game patient file (the paper on the Mayo stand). Shows the case information again, read-only.

signal closed
signal preop_requested

const CaseDataScript = preload("res://Core/CaseData.gd")
const ACCENT := Color("#4cf0b0")
const TEXT_COLOR := Color("#e8f1f4")
const MUTED := Color("#8fa9b4")

var card_body: VBoxContainer
var title_label: Label


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    visible = false
    mouse_filter = Control.MOUSE_FILTER_STOP
    z_index = 40
    var scrim := ColorRect.new()
    scrim.color = Color(0.0, 0.0, 0.0, 0.72)
    scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    scrim.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(scrim)
    var card := PanelContainer.new()
    card.anchor_left = 0.04
    card.anchor_right = 0.96
    card.anchor_top = 0.04
    card.anchor_bottom = 0.96
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.035, 0.07, 0.095, 0.97)
    style.border_color = Color(0.18, 0.34, 0.4, 0.9)
    style.set_border_width_all(1)
    style.set_corner_radius_all(14)
    style.content_margin_left = 26
    style.content_margin_right = 26
    style.content_margin_top = 20
    style.content_margin_bottom = 20
    card.add_theme_stylebox_override("panel", style)
    add_child(card)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 12)
    card.add_child(column)
    var header := HBoxContainer.new()
    column.add_child(header)
    title_label = _label("HASTA DOSYASI", 22, TEXT_COLOR, true)
    title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(title_label)
    var preop_button := Button.new()
    preop_button.text = "ÖN DEĞERLENDİRME / EKİPMAN"
    preop_button.custom_minimum_size = Vector2(260, 44)
    preop_button.focus_mode = Control.FOCUS_NONE
    preop_button.pressed.connect(_on_preop_pressed)
    header.add_child(preop_button)
    var close_button := Button.new()
    close_button.text = "KAPAT"
    close_button.custom_minimum_size = Vector2(110, 44)
    close_button.focus_mode = Control.FOCUS_NONE
    close_button.pressed.connect(close)
    header.add_child(close_button)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    column.add_child(scroll)
    card_body = VBoxContainer.new()
    card_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    card_body.add_theme_constant_override("separation", 14)
    scroll.add_child(card_body)


func _unhandled_input(event: InputEvent) -> void:
    if visible and event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        close()


func _label(value: String, font_size: int, color: Color, bold: bool = false) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    return label


func _section(title_text: String) -> VBoxContainer:
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 8)
    box.add_child(_label(title_text, 14, ACCENT, true))
    var line := ColorRect.new()
    line.color = Color(0.3, 0.9, 0.7, 0.25)
    line.custom_minimum_size = Vector2(0, 1)
    box.add_child(line)
    return box


func _kv_grid(rows: Array, key_width: float, _value_width: float) -> GridContainer:
    var grid := GridContainer.new()
    grid.columns = 2
    grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    grid.add_theme_constant_override("h_separation", 10)
    grid.add_theme_constant_override("v_separation", 6)
    for row in rows:
        var pair: Array = row
        var key := _label(str(pair[0]), 13, MUTED)
        key.custom_minimum_size = Vector2(key_width, 0)
        grid.add_child(key)
        var value := _label(str(pair[1]), 14, TEXT_COLOR)
        value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        grid.add_child(value)
    return grid


# progress_lines: lines describing what the player has done so far (shown at the top).
func open_case(case_id: String, stage_title: String, progress_lines: Array) -> void:
    var data: Dictionary = CaseDataScript.get_case(case_id)
    for child in card_body.get_children():
        child.queue_free()
    title_label.text = "HASTA DOSYASI   •   VAKA %03d   •   %s" % [int(data["number"]), str(data["title"]).to_upper()]
    var status := _section("ŞU ANKİ DURUM")
    status.add_child(_label("Aşama: " + stage_title, 15, TEXT_COLOR))
    for line in progress_lines:
        status.add_child(_label("•  " + str(line), 13, Color("#7fb8a6")))
    card_body.add_child(status)

    var columns := HBoxContainer.new()
    columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    columns.add_theme_constant_override("separation", 18)
    card_body.add_child(columns)
    var left := VBoxContainer.new()
    left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    left.add_theme_constant_override("separation", 12)
    columns.add_child(left)
    var patient_section := _section("HASTA")
    patient_section.add_child(_kv_grid(data["patient"], 96, 0))
    left.add_child(patient_section)
    var labs_section := _section("LABORATUVAR")
    labs_section.add_child(_kv_grid(data["labs"], 96, 0))
    left.add_child(labs_section)

    var middle := VBoxContainer.new()
    middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    middle.add_theme_constant_override("separation", 12)
    columns.add_child(middle)
    var operation_section := _section("OPERASYON VE ANESTEZİ PLANI")
    operation_section.add_child(_kv_grid(data["operation"], 100, 0))
    middle.add_child(operation_section)
    var airway_section := _section("HAVA YOLU DEĞERLENDİRMESİ")
    airway_section.add_child(_kv_grid(data["airway"], 100, 0))
    middle.add_child(airway_section)

    var right := VBoxContainer.new()
    right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right.add_theme_constant_override("separation", 12)
    columns.add_child(right)
    var goals_section := _section("ÖĞRENME HEDEFLERİ")
    for goal in data["goals"]:
        var goal_label := _label("•  " + str(goal), 14, TEXT_COLOR)
        goal_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        goals_section.add_child(goal_label)
    right.add_child(goals_section)
    card_body.add_child(_label("Kurgusal eğitim verisidir; gerçek hasta bakımı için klinik karar desteği değildir.", 12, Color("#6f8791")))
    var pad := Control.new()
    pad.custom_minimum_size = Vector2(0, 18)
    card_body.add_child(pad)
    visible = true


func _on_preop_pressed() -> void:
    preop_requested.emit()


func close() -> void:
    if not visible:
        return
    visible = false
    closed.emit()
