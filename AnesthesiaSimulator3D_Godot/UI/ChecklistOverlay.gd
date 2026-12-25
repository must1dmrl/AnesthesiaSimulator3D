extends Control

# Live "Yapılacaklar / Görevler" checklist overlay showing every stage and concrete step
# for the active case, with live status icons, exact 3D OR location hints, and 1-tap helpers.

signal closed
signal quick_action_requested(action_id: String)

const ACCENT := Color("#4cf0b0")
const CYAN := Color("#67d6ff")
const TEXT_COLOR := Color("#edf6f8")
const MUTED := Color("#8ea9b5")
const AMBER := Color("#f4c96b")

var title_label: Label
var progress_label: Label
var progress_bar: ProgressBar
var list_box: VBoxContainer
var scroll: ScrollContainer


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    visible = false
    _build()


func _unhandled_input(event: InputEvent) -> void:
    if visible and event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        close()


func _box_style(bg: Color, border: Color, bw: int = 1, radius: int = 12, pad_h: int = 14, pad_v: int = 10) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = bg
    s.border_color = border
    s.set_border_width_all(bw)
    s.set_corner_radius_all(radius)
    s.content_margin_left = pad_h
    s.content_margin_right = pad_h
    s.content_margin_top = pad_v
    s.content_margin_bottom = pad_v
    return s


func _lbl(val: String, px: int, col: Color) -> Label:
    var l := Label.new()
    l.text = val
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.add_theme_font_size_override("font_size", px)
    l.add_theme_color_override("font_color", col)
    return l


func _build() -> void:
    var scrim := ColorRect.new()
    scrim.color = Color(0.01, 0.025, 0.04, 0.82)
    scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    scrim.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(scrim)

    var shell := PanelContainer.new()
    shell.anchor_left = 0.06
    shell.anchor_right = 0.94
    shell.anchor_top = 0.05
    shell.anchor_bottom = 0.95
    shell.add_theme_stylebox_override("panel", _box_style(Color(0.03, 0.065, 0.09, 0.99), CYAN, 2, 16, 20, 16))
    add_child(shell)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 10)
    shell.add_child(col)

    var header := HBoxContainer.new()
    header.add_theme_constant_override("separation", 12)
    col.add_child(header)

    var h_left := VBoxContainer.new()
    h_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    h_left.add_theme_constant_override("separation", 2)
    header.add_child(h_left)

    title_label = _lbl("📋 YAPILACAKLAR LİSTESİ", 20, TEXT_COLOR)
    h_left.add_child(title_label)
    progress_label = _lbl("", 13, ACCENT)
    h_left.add_child(progress_label)

    var close_btn := Button.new()
    close_btn.text = "KAPAT  ✕"
    close_btn.custom_minimum_size = Vector2(118, 42)
    close_btn.focus_mode = Control.FOCUS_NONE
    close_btn.add_theme_font_size_override("font_size", 14)
    close_btn.pressed.connect(close)
    header.add_child(close_btn)

    progress_bar = ProgressBar.new()
    progress_bar.min_value = 0.0
    progress_bar.max_value = 100.0
    progress_bar.custom_minimum_size = Vector2(0, 14)
    progress_bar.show_percentage = false
    col.add_child(progress_bar)

    scroll = ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    col.add_child(scroll)

    list_box = VBoxContainer.new()
    list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    list_box.add_theme_constant_override("separation", 8)
    scroll.add_child(list_box)

    var footer_note := _lbl("İpucu: «👉 ŞİMDİ YAP» işaretli görevi tamamladığında aşağıdaki ana aşama butonuna basarak bir sonraki aşamaya geçebilirsin.", 12, MUTED)
    col.add_child(footer_note)


# tasks: Array of Dictionaries:
#   {"stage": String, "title": String, "hint": String, "done": bool, "active": bool, "action_id": String, "action_label": String}
func open_checklist(case_title: String, tasks: Array) -> void:
    for c in list_box.get_children():
        c.queue_free()
    if scroll != null:
        scroll.scroll_vertical = 0

    var done_count := 0
    for item in tasks:
        if bool((item as Dictionary).get("done", false)):
            done_count += 1
    var total := maxi(tasks.size(), 1)
    title_label.text = "📋 YAPILACAKLAR  •  " + case_title
    progress_label.text = "Tamamlanan görev: %d / %d  (%%%d)" % [done_count, tasks.size(), roundi(float(done_count) * 100.0 / float(total))]
    progress_bar.value = float(done_count) * 100.0 / float(total)

    var last_stage := ""
    var first_pending_marked := false
    for raw in tasks:
        var t: Dictionary = raw
        var st := str(t.get("stage", ""))
        if st != "" and st != last_stage:
            last_stage = st
            var sh := _lbl(st, 13, CYAN)
            list_box.add_child(sh)

        var is_done := bool(t.get("done", false))
        var is_now := (not is_done) and (not first_pending_marked) and bool(t.get("active", true))
        if is_now:
            first_pending_marked = true

        var bg := Color(0.04, 0.085, 0.105, 0.92)
        var border := Color("#234350")
        var icon := "○"
        var title_col := MUTED
        if is_done:
            bg = Color(0.045, 0.125, 0.11, 0.92)
            border = Color("#2f7e67")
            icon = "✅"
            title_col = ACCENT
        elif is_now:
            bg = Color(0.085, 0.16, 0.19, 0.98)
            border = AMBER
            icon = "👉"
            title_col = Color.WHITE

        var card := PanelContainer.new()
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        card.add_theme_stylebox_override("panel", _box_style(bg, border, 2 if is_now else 1, 10, 14, 10))
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 12)
        card.add_child(row)

        var text_col := VBoxContainer.new()
        text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        text_col.add_theme_constant_override("separation", 3)
        row.add_child(text_col)

        var prefix := (icon + " ŞİMDİ YAP: ") if is_now else (icon + " ")
        text_col.add_child(_lbl(prefix + str(t.get("title", "")), 15, title_col))
        var hint_str := str(t.get("hint", ""))
        if hint_str != "":
            text_col.add_child(_lbl(hint_str, 13, Color("#d4e7ee") if is_now else MUTED))

        var act_id := str(t.get("action_id", ""))
        var act_lbl := str(t.get("action_label", ""))
        if is_now and act_id != "" and act_lbl != "":
            var act_btn := Button.new()
            act_btn.text = act_lbl
            act_btn.custom_minimum_size = Vector2(155, 42)
            act_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
            act_btn.focus_mode = Control.FOCUS_NONE
            act_btn.add_theme_font_size_override("font_size", 13)
            act_btn.add_theme_stylebox_override("normal", _box_style(Color(0.09, 0.34, 0.30, 1.0), ACCENT, 1, 8, 10, 6))
            act_btn.add_theme_color_override("font_color", Color.WHITE)
            act_btn.pressed.connect(func():
                visible = false
                quick_action_requested.emit(act_id))
            row.add_child(act_btn)

        list_box.add_child(card)

    visible = true


func close() -> void:
    visible = false
    closed.emit()
