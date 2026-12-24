extends Control

# Spinal anaesthesia mini game (Case 002) - skeleton with simple physics.
# This is a stylised teaching game, not a validated simulator and not a procedure guide.
# No drug names or doses are used; the injection step is a placeholder until the drug system exists.
#
# Flow: 0 position (flexion)  ->  1 level selection  ->  2 antisepsis  ->  3 needle  ->  4 drug (placeholder)  ->  done
#
# World units are millimetres in a midline sagittal section: patient faces LEFT, the back (posterior) is on
# the RIGHT, y grows towards the feet (caudal). Skin is at X_SKIN; depth d = X_SKIN - x.

const AudioManagerScript = preload("res://Core/AudioManager.gd")
const MODEL_LUMBAR_3D := "res://Assets/Models/Lumbar_Spine_3D.glb"

signal completed(success: bool, score: int)
signal back_requested

# Assigned by Main.gd before the node enters the tree (optional).
var sim_manager: Node = null
var guided_hints: bool = true
# Shared with Main.gd / the drug station: syringes prepared by the player.
var prepared_syringes: Array = []
var syringe_picker: OptionButton
var attached_syringe: Dictionary = {}

var task_title: Label
var task_description: Label
var status_label: Label
var feedback_label: Label
var score_label: Label
var gauge_label: Label
var resistance_bar: ProgressBar
var angle_slider: HSlider
var progress_bar: ProgressBar
var confirm_button: Button
var aux_button: Button
var position_box: VBoxContainer
var needle_box: VBoxContainer
var drug_box: VBoxContainer
var drug_buttons: Array[Button] = []
var canvas: SpinalCanvas
var spine_3d_panel: PanelContainer
var spine_3d_vp: SubViewport
var spine_3d_root: Node3D
var spine_3d_needle: Node3D
var spine_3d_cam: Camera3D
var spine_3d_orbit := 0.0

var task_index := 0
var current_score := 100
var flexion_done := false
var level_ok := false
var bone_contacts := 0
var redirections := 0
var syringe_attached := false
var aspirated := false
var injected := false
var penalized_level := false
var status_timer := 0.0


class SpinalCanvas extends Control:
    signal interspace_selected(index: int)
    signal layer_entered(layer_index: int)
    signal bone_contact
    signal needle_notice(text: String)

    const LEVEL_NAMES := ["T8", "T9", "T10", "T11", "T12", "L1", "L2", "L3", "L4", "L5", "S1"]
    const LEVEL_Y := [0.0, 26.0, 52.0, 78.0, 104.0, 132.0, 162.0, 194.0, 227.0, 259.0, 291.0]
    const X_SKIN := 80.0
    const FLEX_GAP := 4.0             # extra mm per level when the patient is flexed (interspaces open)
    const LORDOSIS_CLOSE := 4.0       # mm per level the interspaces are closed when standing straight
    const BASE_SPEED := 14.0          # mm per second when no resistance
    const NEEDLE_SCALE := 4.0         # px per mm in needle view
    const REDIRECT_DEPTH := 28.0      # beyond this depth the angle can no longer be changed
    const ANTERIOR_LIMIT_D := 78.0    # anterior wall of the canal
    const LOGICAL_SIZE := Vector2(480.0, 270.0)
    const PATCH := Rect2(96.0, 30.0, 288.0, 208.0)
    const CELL := 16.0
    # name, depth start, depth end (mm), resistance 0..1
    const TISSUES := [
        ["Cilt", 0.0, 2.0, 0.60],
        ["Deri altı yağ dokusu", 2.0, 30.0, 0.12],
        ["Supraspinöz bağ", 30.0, 33.0, 0.45],
        ["İnterspinöz bağ", 33.0, 46.0, 0.40],
        ["Ligamentum flavum", 46.0, 52.0, 1.00],
        ["Epidural boşluk", 52.0, 57.0, 0.04],
        ["Dura mater", 57.0, 58.0, 0.55],
        ["Subaraknoid boşluk (BOS)", 58.0, 78.0, 0.02]
    ]

    var view_mode := "overview"       # overview | back | needle
    var input_enabled := true
    var flexed := false
    var selected_interspace := -1
    var show_labels := true
    var entry_y := 0.0
    var angle_deg := 12.0
    var depth := 0.0
    var advance_dir := 0
    var stylet_in := true
    var csf_visible := false
    var csf_time := 0.0
    var current_layer := -1
    var blocked_time := 0.0
    var blocked_last := false
    var paint_cells := PackedByteArray()
    var paint_cols := 0
    var paint_rows := 0
    var painted := 0
    var paint_started := false
    var paint_bad_start := false
    var paint_complete := false
    var paint_dry := 0.0
    var drag_active := false
    var last_pointer := Vector2.ZERO
    var spinous_polys: Array[PackedVector2Array] = []
    var body_polys: Array[PackedVector2Array] = []
    var needle_locked := false

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_STOP
        mouse_default_cursor_shape = Control.CURSOR_CROSS
        paint_cols = int(PATCH.size.x / CELL)
        paint_rows = int(PATCH.size.y / CELL)
        paint_cells.resize(paint_cols * paint_rows)
        _rebuild_geometry()

    # ------------------------------------------------------------------ geometry

    func level_y(i: int) -> float:
        var base := float(LEVEL_Y[i])
        return base + (FLEX_GAP * float(i) if flexed else -LORDOSIS_CLOSE * float(i))

    func interspace_center_y(k: int) -> float:
        return (level_y(k) + level_y(k + 1)) * 0.5

    func interspace_name(k: int) -> String:
        return "%s–%s" % [LEVEL_NAMES[k], LEVEL_NAMES[k + 1]]

    func set_flexed(value: bool) -> void:
        flexed = value
        _rebuild_geometry()

    func _rebuild_geometry() -> void:
        spinous_polys.clear()
        body_polys.clear()
        for i in range(LEVEL_NAMES.size()):
            var yc := level_y(i)
            var tilt := 1.5 if i >= 5 else 6.0   # thoracic spinous processes point more caudally
            spinous_polys.append(PackedVector2Array([
                Vector2(X_SKIN - 31.0, yc - 5.0 + tilt), Vector2(X_SKIN - 31.0, yc + 5.0 + tilt),
                Vector2(X_SKIN - 52.0, yc + 10.5), Vector2(X_SKIN - 52.0, yc - 10.5)
            ]))
            body_polys.append(PackedVector2Array([
                Vector2(-38.0, yc - 11.0), Vector2(-35.0, yc - 13.0), Vector2(-6.0, yc - 13.0), Vector2(-3.0, yc - 11.0),
                Vector2(-3.0, yc + 11.0), Vector2(-6.0, yc + 13.0), Vector2(-35.0, yc + 13.0), Vector2(-38.0, yc + 11.0)
            ]))

    func is_bone(p: Vector2) -> bool:
        if X_SKIN - p.x >= ANTERIOR_LIMIT_D:
            return true
        for poly in spinous_polys:
            if Geometry2D.is_point_in_polygon(p, poly):
                return true
        for poly in body_polys:
            if Geometry2D.is_point_in_polygon(p, poly):
                return true
        return false

    func tissue_index_at_depth(d: float) -> int:
        for i in range(TISSUES.size()):
            var t: Array = TISSUES[i]
            if d >= float(t[1]) and d < float(t[2]):
                return i
        return -1

    func needle_dir() -> Vector2:
        var a := deg_to_rad(angle_deg)
        return Vector2(-cos(a), -sin(a))     # towards the front, tilted cephalad (up)

    func needle_entry() -> Vector2:
        return Vector2(X_SKIN, entry_y)

    func needle_tip() -> Vector2:
        return needle_entry() + needle_dir() * depth

    func current_resistance() -> float:
        if depth <= 0.0:
            return 0.0
        var tip := needle_tip()
        if is_bone(tip):
            return 1.0
        var idx := tissue_index_at_depth(X_SKIN - tip.x)
        if idx < 0:
            return 0.0
        var t: Array = TISSUES[idx]
        return float(t[3])

    # Place the needle for the selected interspace: entry below the target so that a cephalad tilt reaches the window.
    func prepare_needle() -> void:
        depth = 0.0
        stylet_in = true
        csf_visible = false
        needle_locked = false
        current_layer = -1
        if selected_interspace >= 0:
            entry_y = interspace_center_y(selected_interspace) + 12.0

    # ------------------------------------------------------------------ needle physics

    func try_set_angle(new_angle: float) -> bool:
        if depth > REDIRECT_DEPTH:
            needle_notice.emit("İğne derinde: açıyı değiştirmek için deri altına kadar geri çek.")
            return false
        angle_deg = clampf(new_angle, 0.0, 35.0)
        return true

    func try_move_entry(delta_mm: float) -> bool:
        if depth > 0.5:
            needle_notice.emit("İğne ciltte: giriş noktasını değiştirmek için iğneyi tamamen çıkar.")
            return false
        entry_y += delta_mm
        return true

    func advance_by(mm: float) -> void:
        if needle_locked:
            return
        if mm > 0.0 and not stylet_in:
            needle_notice.emit("Mandren çıkarılmışken ilerletme: önce mandreni tak.")
            return
        if mm < 0.0:
            depth = maxf(depth + mm, 0.0)
            _update_layer()
            return
        var resistance := current_resistance()
        var allowed := mm * (1.0 - clampf(resistance * 0.88, 0.0, 0.95))
        var remaining := allowed
        blocked_last = false
        while remaining > 0.0:
            var step := minf(remaining, 0.25)
            var new_tip := needle_entry() + needle_dir() * (depth + step)
            if is_bone(new_tip):
                blocked_last = true
                if blocked_time <= 0.0:
                    blocked_time = 0.8
                    bone_contact.emit()
                break
            depth += step
            remaining -= step
            _update_layer()

    func _update_layer() -> void:
        var idx := -1
        if depth > 0.0:
            idx = tissue_index_at_depth(X_SKIN - needle_tip().x)
        if idx != current_layer:
            current_layer = idx
            if idx >= 0:
                layer_entered.emit(idx)

    # Returns "csf", "no_csf" or "in".
    func toggle_stylet() -> String:
        if stylet_in:
            stylet_in = false
            if current_layer == 7:
                csf_visible = true
                csf_time = 0.0
                needle_locked = true
                return "csf"
            return "no_csf"
        stylet_in = true
        csf_visible = false
        return "in"

    func needle_in_subarachnoid() -> bool:
        return current_layer == 7

    # ------------------------------------------------------------------ antisepsis painting

    func reset_paint() -> void:
        for i in range(paint_cells.size()):
            paint_cells[i] = 0
        painted = 0
        paint_started = false
        paint_bad_start = false
        paint_complete = false
        paint_dry = 0.0

    func paint_fraction() -> float:
        return float(painted) / float(maxi(1, paint_cols * paint_rows))

    func _paint_at(p: Vector2) -> void:
        var center := PATCH.position + PATCH.size * Vector2(0.5, 0.55)
        if not paint_started:
            paint_started = true
            if p.distance_to(center) > 46.0:
                paint_bad_start = true
        var radius := 18.0
        var c0 := int((p.x - radius - PATCH.position.x) / CELL)
        var c1 := int((p.x + radius - PATCH.position.x) / CELL)
        var r0 := int((p.y - radius - PATCH.position.y) / CELL)
        var r1 := int((p.y + radius - PATCH.position.y) / CELL)
        for r in range(maxi(r0, 0), mini(r1, paint_rows - 1) + 1):
            for c in range(maxi(c0, 0), mini(c1, paint_cols - 1) + 1):
                var cell_center := PATCH.position + Vector2((float(c) + 0.5) * CELL, (float(r) + 0.5) * CELL)
                if cell_center.distance_to(p) <= radius and paint_cells[r * paint_cols + c] == 0:
                    paint_cells[r * paint_cols + c] = 1
                    painted += 1
        if not paint_complete and paint_fraction() >= 0.9:
            paint_complete = true
            paint_dry = 4.0

    # ------------------------------------------------------------------ process

    func _process(delta: float) -> void:
        if blocked_time > 0.0:
            blocked_time -= delta
        if csf_visible:
            csf_time += delta
        if paint_complete and paint_dry > 0.0:
            paint_dry -= delta
        if view_mode == "needle" and advance_dir != 0 and input_enabled:
            if advance_dir > 0:
                advance_by(BASE_SPEED * delta)      # advance_by applies the tissue resistance itself
            else:
                advance_by(-BASE_SPEED * 1.2 * delta)
        queue_redraw()

    # ------------------------------------------------------------------ input

    func _logical_point(point: Vector2) -> Vector2:
        var scale_factor := minf(size.x / LOGICAL_SIZE.x, size.y / LOGICAL_SIZE.y)
        var origin := (size - LOGICAL_SIZE * scale_factor) * 0.5
        return (point - origin) / maxf(scale_factor, 0.001)

    func _gui_input(event: InputEvent) -> void:
        if not input_enabled:
            return
        if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed:
                _pointer_down(_logical_point(event.position))
            else:
                drag_active = false
            accept_event()
        elif event is InputEventMouseMotion and drag_active:
            _pointer_move(_logical_point(event.position))
            accept_event()
        elif event is InputEventScreenTouch:
            if event.pressed:
                _pointer_down(_logical_point(event.position))
            else:
                drag_active = false
            accept_event()
        elif event is InputEventScreenDrag and drag_active:
            _pointer_move(_logical_point(event.position))
            accept_event()

    func _pointer_down(p: Vector2) -> void:
        drag_active = true
        last_pointer = p
        if view_mode == "overview":
            var k := _interspace_at(p)
            if k >= 0:
                selected_interspace = k
                interspace_selected.emit(k)
        elif view_mode == "back":
            _paint_at(p)

    func _pointer_move(p: Vector2) -> void:
        var delta := p - last_pointer
        last_pointer = p
        if view_mode == "back":
            _paint_at(p)
        elif view_mode == "needle":
            if depth <= 0.5:
                try_move_entry(delta.y / NEEDLE_SCALE)
            else:
                var along := delta.dot(needle_dir()) / NEEDLE_SCALE
                advance_by(along)

    func _interspace_at(p: Vector2) -> int:
        var y_world := (p.y - 10.0) / _overview_scale() - 12.0
        var best := -1
        var best_dist := 1000.0
        for k in range(LEVEL_NAMES.size() - 1):
            var dist := absf(interspace_center_y(k) - y_world)
            if dist < best_dist:
                best_dist = dist
                best = k
        return best if best_dist <= 16.0 else -1

    # ------------------------------------------------------------------ drawing helpers

    func _overview_scale() -> float:
        return 250.0 / (level_y(LEVEL_NAMES.size() - 1) - level_y(0) + 30.0)

    func _ws(p: Vector2) -> Vector2:
        if view_mode == "needle":
            var k := selected_interspace if selected_interspace >= 0 else 8
            return Vector2(240.0 + (p.x - 30.0) * NEEDLE_SCALE, 135.0 + (p.y - interspace_center_y(k)) * NEEDLE_SCALE)
        var s := _overview_scale()
        return Vector2(235.0 + (p.x + 40.0) * s, 10.0 + (p.y + 12.0) * s)

    func _wpoly(poly: PackedVector2Array) -> PackedVector2Array:
        var out := PackedVector2Array()
        for p in poly:
            out.append(_ws(p))
        return out

    func _text(value: String, at: Vector2, font_size: int, color: Color) -> void:
        draw_string(ThemeDB.fallback_font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

    func _outline(poly: PackedVector2Array, color: Color, width: float) -> void:
        var closed: PackedVector2Array = poly.duplicate()
        closed.append(poly[0])
        draw_polyline(closed, color, width, false)

    # ------------------------------------------------------------------ drawing

    func _draw() -> void:
        var scale_factor := minf(size.x / LOGICAL_SIZE.x, size.y / LOGICAL_SIZE.y)
        var origin := (size - LOGICAL_SIZE * scale_factor) * 0.5
        draw_set_transform(origin, 0.0, Vector2.ONE * scale_factor)
        draw_rect(Rect2(Vector2.ZERO, LOGICAL_SIZE), Color("#07131d"))
        for x in range(0, 481, 16):
            draw_line(Vector2(x, 0), Vector2(x, 270), Color(0.12, 0.25, 0.31, 0.12), 1.0)
        for y in range(0, 271, 16):
            draw_line(Vector2(0, y), Vector2(480, y), Color(0.12, 0.25, 0.31, 0.12), 1.0)
        match view_mode:
            "back":
                _draw_back()
            "needle":
                _draw_needle_view()
            _:
                _draw_overview()
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    func _draw_spine_shapes(alpha: float) -> void:
        for i in range(LEVEL_NAMES.size()):
            var body := _wpoly(body_polys[i])
            draw_colored_polygon(body, Color(0.78, 0.68, 0.52, 0.30 * alpha))
            _outline(body, Color(0.92, 0.84, 0.66, 0.75 * alpha), 1.2)
            var process := _wpoly(spinous_polys[i])
            draw_colored_polygon(process, Color(0.82, 0.72, 0.56, 0.45 * alpha))
            _outline(process, Color(0.95, 0.86, 0.68, 0.85 * alpha), 1.2)

    func _draw_overview() -> void:
        # Soft tissue of the back and the skin line (transparent so vertebrae stay visible).
        var top := level_y(0) - 14.0
        var bottom := level_y(LEVEL_NAMES.size() - 1) + 14.0
        var back_fill := PackedVector2Array([
            _ws(Vector2(26.0, top)), _ws(Vector2(X_SKIN, top)), _ws(Vector2(X_SKIN, bottom)), _ws(Vector2(26.0, bottom))
        ])
        draw_colored_polygon(back_fill, Color(0.75, 0.45, 0.42, 0.14))
        draw_line(_ws(Vector2(X_SKIN, top)), _ws(Vector2(X_SKIN, bottom)), Color(0.95, 0.72, 0.62, 0.9), 2.0)
        # Canal (dura sac).
        draw_rect(Rect2(_ws(Vector2(4.0, top)), _ws(Vector2(22.0, bottom)) - _ws(Vector2(4.0, top))), Color(0.3, 0.6, 0.9, 0.16))
        _draw_spine_shapes(1.0)
        # Labels and interspace highlights.
        for i in range(LEVEL_NAMES.size()):
            var label_pos := _ws(Vector2(-40.0, level_y(i))) + Vector2(-30.0, 4.0)
            _text(str(LEVEL_NAMES[i]), label_pos, 11, Color("#e8f1f4"))
        for k in range(LEVEL_NAMES.size() - 1):
            var a := _ws(Vector2(26.0, level_y(k) + 11.0))
            var b := _ws(Vector2(X_SKIN, level_y(k + 1) - 11.0))
            if k == selected_interspace:
                draw_rect(Rect2(a, b - a), Color(0.3, 0.94, 0.7, 0.22))
                draw_rect(Rect2(a, b - a), Color(0.3, 0.94, 0.7, 0.95), false, 1.5)
                _text(interspace_name(k), b + Vector2(8.0, -2.0), 12, Color("#4cf0b0"))
            elif show_labels:
                draw_line(_ws(Vector2(X_SKIN, interspace_center_y(k))), _ws(Vector2(X_SKIN + 5.0, interspace_center_y(k))), Color(0.5, 0.7, 0.8, 0.4), 1.0)
        # Tuffier line (line between the iliac crests) about at L4.
        var tuffier_y := level_y(8) + 6.0
        var t0 := _ws(Vector2(-40.0, tuffier_y))
        var t1 := _ws(Vector2(X_SKIN + 40.0, tuffier_y))
        var x := t0.x
        while x < t1.x:
            draw_line(Vector2(x, t0.y), Vector2(minf(x + 6.0, t1.x), t0.y), Color(0.96, 0.78, 0.35, 0.9), 1.5)
            x += 11.0
        _text("İLİAK KREST HATTI (Tuffier)  ≈ L4", Vector2(t1.x - 150.0, t0.y - 4.0), 10, Color("#f4c95d"))
        _text("ÖN", Vector2(190.0, 262.0), 9, Color("#6f8791"))
        _text("ARKA (SIRT)", Vector2(330.0, 262.0), 9, Color("#6f8791"))
        _text("Omurga seviyesini seçmek için iki omur arasına dokun", Vector2(8.0, 12.0), 10, Color("#9edbc6"))
        if flexed:
            _text("Oturur, öne eğik (fleksiyon): omurlar arası açıldı", Vector2(8.0, 24.0), 10, Color("#9edbc6"))

    func _draw_back() -> void:
        # Back of the patient seen from behind: skin patch to paint with antiseptic.
        draw_rect(PATCH, Color(0.86, 0.66, 0.55, 0.9))
        draw_rect(PATCH, Color(1.0, 0.85, 0.75, 0.9), false, 2.0)
        var mid_x := PATCH.position.x + PATCH.size.x * 0.5
        for y in range(int(PATCH.position.y), int(PATCH.end.y), 10):
            draw_line(Vector2(mid_x, y), Vector2(mid_x, y + 5), Color(0.55, 0.3, 0.28, 0.7), 1.5)
        var crest_y := PATCH.position.y + PATCH.size.y * 0.55
        draw_line(Vector2(PATCH.position.x, crest_y), Vector2(PATCH.end.x, crest_y), Color(0.55, 0.3, 0.28, 0.5), 1.0)
        _text("İLİAK KREST HATTI", Vector2(PATCH.position.x + 4.0, crest_y - 3.0), 9, Color(0.4, 0.2, 0.2))
        if selected_interspace >= 0:
            draw_circle(Vector2(mid_x, crest_y + (float(selected_interspace) - 8.0) * 14.0), 4.0, Color(0.2, 0.4, 0.9))
            _text(interspace_name(selected_interspace), Vector2(mid_x + 8.0, crest_y + (float(selected_interspace) - 8.0) * 14.0 + 3.0), 10, Color(0.1, 0.2, 0.6))
        # Painted antiseptic.
        for r in range(paint_rows):
            for c in range(paint_cols):
                if paint_cells[r * paint_cols + c] != 0:
                    draw_rect(Rect2(PATCH.position + Vector2(float(c) * CELL, float(r) * CELL), Vector2(CELL, CELL)), Color(0.78, 0.45, 0.12, 0.62))
        _text("Antisepsi: merkezden dışa doğru boya (%d%%)" % roundi(paint_fraction() * 100.0), Vector2(8.0, 14.0), 11, Color("#9edbc6"))
        if paint_complete:
            var message := "Antiseptik kuruyor… %.0f sn" % maxf(paint_dry, 0.0) if paint_dry > 0.0 else "Antiseptik kurudu ✓"
            _text(message, Vector2(8.0, 258.0), 11, Color("#f4c95d"))

    func _draw_needle_view() -> void:
        var k := selected_interspace if selected_interspace >= 0 else 8
        var yc := interspace_center_y(k)
        var top_world := yc - 40.0
        var bottom_world := yc + 40.0
        # Tissue bands from the skin inwards.
        var band_colors := [
            Color(0.9, 0.6, 0.55, 0.85), Color(0.95, 0.85, 0.5, 0.35), Color(0.9, 0.6, 0.3, 0.4), Color(0.9, 0.7, 0.35, 0.3),
            Color(0.95, 0.85, 0.2, 0.55), Color(0.85, 0.9, 0.95, 0.18), Color(0.7, 0.8, 0.95, 0.6), Color(0.25, 0.5, 0.9, 0.35)
        ]
        for i in range(TISSUES.size()):
            var t: Array = TISSUES[i]
            var x_a := X_SKIN - float(t[1])
            var x_b := X_SKIN - float(t[2])
            var a := _ws(Vector2(x_b, top_world))
            var b := _ws(Vector2(x_a, bottom_world))
            var band_color: Color = band_colors[i]
            draw_rect(Rect2(a, b - a), band_color)
            if show_labels and i != 0:
                _text(str(t[0]).substr(0, 14), Vector2(a.x + 1.0, 262.0 - float(i % 2) * 9.0), 8, Color(0.9, 0.95, 1.0, 0.75))
        _draw_spine_shapes(1.0)
        # CSF fibres.
        if show_labels:
            for j in range(6):
                var fy := yc - 10.0 + float(j) * 4.0
                draw_line(_ws(Vector2(22.0, fy)), _ws(Vector2(6.0, fy + 3.0)), Color(0.85, 0.85, 0.95, 0.22), 1.0)
        # Needle: shaft from the hub (outside the skin) to the tip.
        var entry := needle_entry()
        var dir := needle_dir()
        var tip := needle_tip()
        var hub_far := entry - dir * 46.0
        var shaft_start := entry - dir * 4.0
        draw_line(_ws(hub_far), _ws(shaft_start), Color(0.55, 0.65, 0.75), 5.0)             # hub
        draw_line(_ws(shaft_start), _ws(tip), Color(0.9, 0.93, 0.95), 1.6)                   # shaft
        if stylet_in:
            draw_circle(_ws(hub_far), 3.0, Color(0.3, 0.8, 0.7))
        draw_circle(_ws(tip), 2.0, Color(1.0, 0.95, 0.6))
        if depth <= 0.5 and show_labels:
            # Guide line along the planned path (before insertion only).
            var guide_end := entry + dir * 70.0
            var gx := 0.0
            while gx < 1.0:
                var ga := entry.lerp(guide_end, gx)
                var gb := entry.lerp(guide_end, minf(gx + 0.04, 1.0))
                draw_line(_ws(ga), _ws(gb), Color(0.4, 0.9, 0.8, 0.45), 1.0)
                gx += 0.08
        if csf_visible:
            var drips := int(csf_time * 2.5)
            for d_i in range(mini(drips, 6)):
                draw_circle(_ws(hub_far) + Vector2(-3.0 + float(d_i % 2) * 4.0, 6.0 + float(d_i) * 6.0), 2.2, Color(0.75, 0.9, 1.0, 0.95))
            _text("BOS GELİYOR", _ws(hub_far) + Vector2(-70.0, -8.0), 10, Color("#9be7ff"))
        if blocked_time > 0.0:
            draw_circle(_ws(tip), 7.0, Color(1.0, 0.45, 0.2, 0.6))
            _text("KEMİK TEMASI", _ws(tip) + Vector2(10.0, -8.0), 10, Color("#ff9a6b"))
        # Info.
        _text("Derinlik %.0f mm   Açı %.0f° (sefalad)" % [depth, angle_deg], Vector2(8.0, 14.0), 11, Color("#9edbc6"))
        var layer_name := "—"
        if current_layer >= 0:
            var t_now: Array = TISSUES[current_layer]
            layer_name = str(t_now[0])
        _text("Katman: " + layer_name, Vector2(8.0, 26.0), 11, Color("#e8f1f4"))
        _text("ARKA (SIRT) →", Vector2(380.0, 14.0), 9, Color("#6f8791"))
        _text("← ÖN", Vector2(8.0, 258.0), 9, Color("#6f8791"))


# ====================================================================== lab UI and flow

func _ready() -> void:
    custom_minimum_size = Vector2(760.0, 440.0)
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    _build_interface()
    canvas.show_labels = guided_hints
    _build_3d_spine()
    _set_task(0)


func _process(delta: float) -> void:
    if spine_3d_panel != null and spine_3d_panel.visible and spine_3d_cam != null:
        spine_3d_orbit += delta * 0.22
        var ang := deg_to_rad(32.0 + sin(spine_3d_orbit) * 14.0)
        spine_3d_cam.position = Vector3(sin(ang) * 1.95, 0.12, cos(ang) * 1.95)
        spine_3d_cam.look_at(Vector3(0.0, -0.08, 0.05), Vector3.UP)
        _sync_3d_needle()

    status_timer -= delta
    if status_timer > 0.0:
        return
    status_timer = 0.15
    if task_index == 2:
        if canvas.paint_complete:
            if canvas.paint_dry > 0.0:
                status_label.text = "Antiseptik kuruyor… %.0f sn" % canvas.paint_dry
                confirm_button.disabled = true
            else:
                status_label.text = "Antiseptik kurudu ✓"
                confirm_button.disabled = false
        else:
            status_label.text = "Boyanan alan: %%%d (hedef %%90)" % roundi(canvas.paint_fraction() * 100.0)
            confirm_button.disabled = true
    elif task_index == 3:
        var resistance := canvas.current_resistance()
        var feel := "yok"
        if resistance >= 0.9:
            feel = "ÇOK SERT (Lig. Flavum)"
        elif resistance >= 0.5:
            feel = "sert (Cilt / Dura)"
        elif resistance >= 0.3:
            feel = "orta (Bağ dokusu)"
        elif resistance > 0.05:
            feel = "yumuşak (Yağ dokusu)"
        elif canvas.depth > 0.0:
            feel = "boşluk hissi (Epidural / BOS)"
        gauge_label.text = "DERİNLİK: %.0f mm  •  AÇI: %.0f°\nDİRENÇ: %s (%d%%)" % [canvas.depth, canvas.angle_deg, feel, roundi(resistance * 100.0)]
        if resistance_bar != null:
            resistance_bar.value = resistance * 100.0
            resistance_bar.modulate = Color("#ff6b6b") if resistance >= 0.85 else (Color("#ffd166") if resistance >= 0.45 else Color("#5bf0b5"))
        if angle_slider != null and absf(angle_slider.value - canvas.angle_deg) > 0.5:
            angle_slider.set_block_signals(true)
            angle_slider.value = canvas.angle_deg
            angle_slider.set_block_signals(false)
        status_label.text = "Mandren: %s   •   BOS: %s" % ["takılı" if canvas.stylet_in else "ÇIKARILDI", "AKIYOR ✓" if canvas.csf_visible else "yok"]


func _small_label(value: String, color: Color) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", 11)
    label.add_theme_color_override("font_color", color)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    return label


func _panel_style(color: Color, radius: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = Color("#244653")
    style.set_border_width_all(1)
    style.set_corner_radius_all(radius)
    style.content_margin_left = 9
    style.content_margin_right = 9
    style.content_margin_top = 7
    style.content_margin_bottom = 7
    return style


func _button(caption: String, callback: Callable, height: float = 40.0) -> Button:
    var b := Button.new()
    b.text = caption
    b.custom_minimum_size.y = height
    b.clip_text = true
    b.focus_mode = Control.FOCUS_NONE
    b.pressed.connect(callback)
    return b


func _build_interface() -> void:
    var background := ColorRect.new()
    background.color = Color("#06121a")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)
    var outer := VBoxContainer.new()
    outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    outer.add_theme_constant_override("separation", 8)
    add_child(outer)

    var header := PanelContainer.new()
    header.custom_minimum_size.y = 52
    header.add_theme_stylebox_override("panel", _panel_style(Color("#10242e"), 10))
    outer.add_child(header)
    var header_row := HBoxContainer.new()
    header.add_child(header_row)
    var title := Label.new()
    title.text = "SPİNAL ANESTEZİ  —  3D OMURGA & KATMAN SİMÜLASYONU"
    title.add_theme_font_size_override("font_size", 17)
    title.add_theme_color_override("font_color", Color("#eaf4f6"))
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header_row.add_child(title)
    header_row.add_child(_button("🦴 3D OMURGA AÇ/KAPA", _toggle_3d_spine, 38.0))
    header_row.add_child(_button("MENÜYE DÖN", _on_back_pressed, 38.0))

    var main_row := HBoxContainer.new()
    main_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
    main_row.add_theme_constant_override("separation", 8)
    outer.add_child(main_row)
    var view_panel := PanelContainer.new()
    view_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    view_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    view_panel.clip_contents = true
    view_panel.add_theme_stylebox_override("panel", _panel_style(Color("#091923"), 10))
    main_row.add_child(view_panel)
    canvas = SpinalCanvas.new()
    canvas.clip_contents = true
    canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
    canvas.custom_minimum_size = Vector2(440, 270)
    canvas.interspace_selected.connect(_on_interspace_selected)
    canvas.layer_entered.connect(_on_layer_entered)
    canvas.bone_contact.connect(_on_bone_contact)
    canvas.needle_notice.connect(_on_needle_notice)
    view_panel.add_child(canvas)

    # Compact live 3D Lumbar Spine anatomy panel (Tuffier line, conus medullaris, lig. flavum, dural sac & live needle!)
    spine_3d_panel = PanelContainer.new()
    spine_3d_panel.custom_minimum_size = Vector2(240, 270)
    spine_3d_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    spine_3d_panel.add_theme_stylebox_override("panel", _panel_style(Color("#07141d"), 10))
    main_row.add_child(spine_3d_panel)
    var vp3_col := VBoxContainer.new()
    vp3_col.add_theme_constant_override("separation", 4)
    spine_3d_panel.add_child(vp3_col)
    vp3_col.add_child(_small_label("3D LOMBER OMURGA\n(L1–S1 • Konus • Tuffier)", Color("#6ee7b7")))
    var vp3_cont := SubViewportContainer.new()
    vp3_cont.stretch = true
    vp3_cont.size_flags_vertical = Control.SIZE_EXPAND_FILL
    vp3_cont.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    vp3_col.add_child(vp3_cont)
    spine_3d_vp = SubViewport.new()
    spine_3d_vp.name = "Spinal3DViewport"
    spine_3d_vp.size = Vector2i(320, 460)
    spine_3d_vp.own_world_3d = true
    spine_3d_vp.msaa_3d = Viewport.MSAA_2X
    spine_3d_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    vp3_cont.add_child(spine_3d_vp)
    vp3_col.add_child(_small_label("Sarı: Lig. flavum • Mavi: Dural kese\nYeşil hat: Tuffier (L4)", Color("#95b4c0")))

    var side := PanelContainer.new()
    side.custom_minimum_size.x = 290
    side.size_flags_vertical = Control.SIZE_EXPAND_FILL
    side.add_theme_stylebox_override("panel", _panel_style(Color("#10242e"), 10))
    main_row.add_child(side)
    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    side.add_child(scroll)
    var col := VBoxContainer.new()
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    col.add_theme_constant_override("separation", 6)
    scroll.add_child(col)

    task_title = Label.new()
    task_title.add_theme_font_size_override("font_size", 16)
    task_title.add_theme_color_override("font_color", Color("#eaf4f6"))
    task_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    col.add_child(task_title)
    task_description = _small_label("", Color("#bfd0d9"))
    col.add_child(task_description)
    status_label = _small_label("", Color("#e6c58c"))
    col.add_child(status_label)
    gauge_label = _small_label("", Color("#7eddb8"))
    col.add_child(gauge_label)
    resistance_bar = ProgressBar.new()
    resistance_bar.min_value = 0.0
    resistance_bar.max_value = 100.0
    resistance_bar.custom_minimum_size.y = 12
    resistance_bar.show_percentage = false
    resistance_bar.visible = false
    col.add_child(resistance_bar)
    col.add_child(HSeparator.new())

    position_box = VBoxContainer.new()
    position_box.add_theme_constant_override("separation", 5)
    col.add_child(position_box)
    position_box.add_child(_button("OTURT VE ÖNE EĞDİR (FLEKSİYON)", _on_flexion_pressed, 44.0))

    needle_box = VBoxContainer.new()
    needle_box.add_theme_constant_override("separation", 5)
    col.add_child(needle_box)
    var hold_row := HBoxContainer.new()
    hold_row.add_theme_constant_override("separation", 5)
    needle_box.add_child(hold_row)
    var advance := Button.new()
    advance.text = "İLERLET ▶"
    advance.custom_minimum_size.y = 48
    advance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    advance.focus_mode = Control.FOCUS_NONE
    advance.button_down.connect(_set_advance.bind(1))
    advance.button_up.connect(_set_advance.bind(0))
    hold_row.add_child(advance)
    var retract := Button.new()
    retract.text = "◀ GERİ ÇEK"
    retract.custom_minimum_size.y = 48
    retract.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    retract.focus_mode = Control.FOCUS_NONE
    retract.button_down.connect(_set_advance.bind(-1))
    retract.button_up.connect(_set_advance.bind(0))
    hold_row.add_child(retract)
    var step_row := HBoxContainer.new()
    step_row.add_theme_constant_override("separation", 5)
    needle_box.add_child(step_row)
    var step_fwd := _button("+3 mm Adım", _on_step_advance.bind(3.0), 34.0)
    step_fwd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    step_row.add_child(step_fwd)
    var step_back := _button("−3 mm Geri", _on_step_advance.bind(-3.0), 34.0)
    step_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    step_row.add_child(step_back)
    needle_box.add_child(_small_label("Sefalad Açı (0°–35°):", Color("#9eb5c0")))
    angle_slider = HSlider.new()
    angle_slider.min_value = 0.0
    angle_slider.max_value = 35.0
    angle_slider.step = 1.0
    angle_slider.value = 12.0
    angle_slider.custom_minimum_size.y = 28
    angle_slider.value_changed.connect(func(v): canvas.try_set_angle(v))
    needle_box.add_child(angle_slider)
    var entry_row := HBoxContainer.new()
    entry_row.add_theme_constant_override("separation", 5)
    needle_box.add_child(entry_row)
    var entry_up := _button("GİRİŞ ▲", _on_entry_pressed.bind(-2.0), 36.0)
    entry_up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    entry_row.add_child(entry_up)
    var entry_down := _button("GİRİŞ ▼", _on_entry_pressed.bind(2.0), 36.0)
    entry_down.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    entry_row.add_child(entry_down)
    needle_box.add_child(_button("MANDRENİ ÇIKAR / TAK (BOS KONTROLÜ)", _on_stylet_pressed, 44.0))
    needle_box.add_child(_small_label("İpucu: Lig. flavum sert direnç verir; hemen ardından dura 'pop' sesi ile BOS boşluğuna geçilir.", Color("#9eb5c0")))

    drug_box = VBoxContainer.new()
    drug_box.add_theme_constant_override("separation", 5)
    col.add_child(drug_box)
    drug_box.add_child(_small_label("Hazırladığın şırıngayı seç:", Color("#9eb5c0")))
    syringe_picker = OptionButton.new()
    syringe_picker.custom_minimum_size.y = 44
    syringe_picker.focus_mode = Control.FOCUS_NONE
    drug_box.add_child(syringe_picker)
    var drug_captions := ["1 • ŞIRINGAYI İĞNEYE TAK", "2 • BOS ASPİRASYONU YAP", "3 • İLACI İNTRATEKAL UYGULA"]
    for idx in range(drug_captions.size()):
        var db := _button(drug_captions[idx], _on_drug_step_pressed.bind(idx), 40.0)
        drug_box.add_child(db)
        drug_buttons.append(db)

    var label_toggle := _button("ETİKETLERİ GÖSTER / GİZLE", _toggle_labels, 32.0)
    col.add_child(label_toggle)
    score_label = _small_label("PUAN: 100", Color("#e6c58c"))
    col.add_child(score_label)
    progress_bar = ProgressBar.new()
    progress_bar.min_value = 0
    progress_bar.max_value = 5
    progress_bar.show_percentage = false
    progress_bar.custom_minimum_size.y = 8
    col.add_child(progress_bar)
    confirm_button = _button("DEVAM", _confirm_step, 46.0)
    col.add_child(confirm_button)
    aux_button = _button("GERİ ADIM", _on_prev_pressed, 36.0)
    col.add_child(aux_button)

    var footer := PanelContainer.new()
    footer.custom_minimum_size.y = 46
    footer.add_theme_stylebox_override("panel", _panel_style(Color("#10242e"), 10))
    outer.add_child(footer)
    feedback_label = Label.new()
    feedback_label.text = "Eğitim oyunudur; gerçek işlem rehberi değildir."
    feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    feedback_label.add_theme_font_size_override("font_size", 11)
    feedback_label.add_theme_color_override("font_color", Color("#c5d8df"))
    footer.add_child(feedback_label)


func _set_task(index: int) -> void:
    task_index = index
    position_box.visible = task_index == 0
    needle_box.visible = task_index == 3
    drug_box.visible = task_index == 4
    gauge_label.visible = task_index == 3
    if resistance_bar != null:
        resistance_bar.visible = task_index == 3
    if spine_3d_panel != null:
        spine_3d_panel.visible = task_index != 2   # hide 3D spine during circular betadine painting for max paint canvas
    aux_button.visible = task_index in [2, 3]
    status_label.text = ""
    confirm_button.disabled = false
    canvas.advance_dir = 0
    progress_bar.value = mini(task_index, 5)
    match task_index:
        0:
            task_title.text = "1  •  HASTA POZİSYONU"
            task_description.text = "Hastayı oturt ve öne eğ: omurlar arası aralık açılır, işlem kolaylaşır."
            confirm_button.text = "SEVİYE SEÇİMİNE GEÇ"
            canvas.view_mode = "overview"
            canvas.input_enabled = false
        1:
            task_title.text = "2  •  SEVİYE SEÇİMİ"
            task_description.text = "İliak krestleri birleştiren hat (Tuffier) yaklaşık L4 hizasındadır. İki omur arasına dokunarak L3–L4 veya L4–L5 aralığını seç."
            confirm_button.text = "SEVİYEYİ ONAYLA"
            canvas.view_mode = "overview"
            canvas.input_enabled = true
        2:
            task_title.text = "3  •  ANTİSEPSİ (BATİKON)"
            task_description.text = "Cildi merkezden dışa doğru dairesel hareketlerle boya. Antiseptiğin kurumasını bekle."
            confirm_button.text = "İĞNE İŞLEMİNE GEÇ"
            canvas.view_mode = "back"
            canvas.input_enabled = true
            canvas.reset_paint()
            confirm_button.disabled = true
        3:
            task_title.text = "4  •  SPİNAL İĞNE"
            task_description.text = "İğneyi sefalad açıyla ilerlet: cilt → deri altı → bağlar → ligamentum flavum → epidural boşluk → dura ('pop') → subaraknoid boşluk. Mandreni çıkarıp BOS'u gör."
            confirm_button.text = "İLAÇ UYGULAMASINA GEÇ"
            canvas.view_mode = "needle"
            canvas.input_enabled = true
            canvas.prepare_needle()
            confirm_button.disabled = true
        4:
            task_title.text = "5  •  İLAÇ UYGULAMA"
            task_description.text = "BOS geldi. Hazırladığın spinal ilaç şırıngasını seç ve tak, aspirasyonla yerleşimi doğrula, ilacı yavaşça uygula."
            confirm_button.text = "İĞNEYİ ÇIKAR VE BİTİR"
            canvas.view_mode = "needle"
            canvas.input_enabled = false
            confirm_button.disabled = true
            _refresh_syringe_picker()
            _refresh_drug_buttons()
        _:
            task_title.text = "İŞLEM TAMAMLANDI"
            confirm_button.disabled = true
    _update_score()


func _build_3d_spine() -> void:
    if spine_3d_vp == null:
        return
    var world := Node3D.new()
    world.name = "Lumbar3DWorld"
    spine_3d_vp.add_child(world)
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("#08161f")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#a8c8d8")
    env.ambient_light_energy = 0.42
    var we := WorldEnvironment.new()
    we.environment = env
    world.add_child(we)
    var key := DirectionalLight3D.new()
    key.rotation_degrees = Vector3(-25.0, 35.0, 0.0)
    key.light_energy = 0.90
    world.add_child(key)
    var fill := DirectionalLight3D.new()
    fill.rotation_degrees = Vector3(15.0, -140.0, 0.0)
    fill.light_energy = 0.65
    fill.light_color = Color("#8ed6e8")
    world.add_child(fill)
    if ResourceLoader.exists(MODEL_LUMBAR_3D):
        var res = load(MODEL_LUMBAR_3D)
        if res is PackedScene:
            spine_3d_root = (res as PackedScene).instantiate() as Node3D
            world.add_child(spine_3d_root)
            spine_3d_needle = spine_3d_root.find_child("Spinal_Needle_3D_Pivot", true, false) as Node3D
    spine_3d_cam = Camera3D.new()
    spine_3d_cam.fov = 44.0
    spine_3d_cam.position = Vector3(1.1, 0.12, 1.6)
    world.add_child(spine_3d_cam)
    spine_3d_cam.look_at(Vector3(0.0, -0.08, 0.05), Vector3.UP)
    _sync_3d_needle()


func _sync_3d_needle() -> void:
    if spine_3d_needle == null or canvas == null:
        return
    spine_3d_needle.visible = (task_index >= 3)
    var level_y := -0.30 if canvas.selected_interspace == 8 else (-0.02 if canvas.selected_interspace == 7 else 0.28)
    var depth_frac := clampf(canvas.depth / 65.0, 0.0, 1.05)
    var z_pos := lerpf(0.62, 0.06, depth_frac)
    spine_3d_needle.position = Vector3(0.0, level_y - 0.06 * (1.0 - depth_frac), z_pos)
    spine_3d_needle.rotation = Vector3(deg_to_rad(canvas.angle_deg), 0.0, 0.0)


func _toggle_3d_spine() -> void:
    if spine_3d_panel != null:
        spine_3d_panel.visible = not spine_3d_panel.visible


func _on_step_advance(mm: float) -> void:
    AudioManagerScript.play_event("click")
    canvas.advance_by(mm)


func _update_score() -> void:
    score_label.text = "PUAN: %d   (kemik teması: %d)" % [current_score, bone_contacts]


func _penalty(amount: int, message: String) -> void:
    current_score = maxi(0, current_score - amount)
    feedback_label.text = message + "  (−%d)" % amount
    _update_score()


func _on_back_pressed() -> void:
    back_requested.emit()


func _toggle_labels() -> void:
    canvas.show_labels = not canvas.show_labels


func _set_advance(direction: int) -> void:
    canvas.advance_dir = direction


func _on_angle_pressed(amount: float) -> void:
    canvas.try_set_angle(canvas.angle_deg + amount)


func _on_entry_pressed(amount_mm: float) -> void:
    canvas.try_move_entry(amount_mm)


func _on_flexion_pressed() -> void:
    flexion_done = true
    canvas.set_flexed(true)
    feedback_label.text = "Hasta oturur ve öne eğik: omurlar arası aralık genişledi."


func _on_prev_pressed() -> void:
    if task_index == 3 and canvas.depth > 0.5:
        redirections += 1
        _penalty(2, "İğne geri alındı; yeniden yönlendirme")
    if task_index > 1:
        _set_task(task_index - 1)


func _on_interspace_selected(index: int) -> void:
    var name_text: String = canvas.interspace_name(index)
    if index == 7 or index == 8:
        feedback_label.text = "%s seçildi: konus medullaris düzeyinin altında, uygun seviye." % name_text
    elif index == 6:
        feedback_label.text = "%s seçildi: kabul edilebilir ama omurilik sonlanmasına yakın; daha aşağı tercih edilir." % name_text
    elif index >= 9:
        feedback_label.text = "%s seçildi: sakruma çok yakın; L3–L4 veya L4–L5 uygundur." % name_text
    else:
        feedback_label.text = "%s seçildi: omuriliğin bulunduğu düzey, risklidir." % name_text


func _on_layer_entered(layer_index: int) -> void:
    match layer_index:
        4:
            feedback_label.text = "Ligamentum flavum: sert direnç hissediliyor. Yavaş ilerle."
            _vibrate(25)
        5:
            feedback_label.text = "Direnç kaybı: epidural boşluğa ulaşıldı."
            AudioManagerScript.play_event("click")
            _vibrate(40)
        6:
            feedback_label.text = "Dura delindi ('pop' hissi)."
            AudioManagerScript.play_event("pop")
            _vibrate(60)
        7:
            feedback_label.text = "Subaraknoid boşluk: mandreni çıkararak BOS'u kontrol et."
        _:
            pass


func _vibrate(ms: int) -> void:
    if OS.has_feature("mobile"):
        Input.vibrate_handheld(ms)


func _on_bone_contact() -> void:
    AudioManagerScript.play_event("thud")
    bone_contacts += 1
    if bone_contacts <= 6:
        _penalty(3, "Kemik temasına dayandı: iğneyi geri çek, açıyı veya giriş noktasını değiştir")
    else:
        feedback_label.text = "Kemik teması (çok tekrar)."
    _update_score()


func _on_needle_notice(text: String) -> void:
    feedback_label.text = text


func _on_stylet_pressed() -> void:
    AudioManagerScript.play_event("click")
    var result: String = canvas.toggle_stylet()
    if result == "csf":
        feedback_label.text = "BOS damlıyor: iğne subaraknoid boşlukta. Yerleşim doğrulandı."
        confirm_button.disabled = false
    elif result == "no_csf":
        feedback_label.text = "BOS gelmiyor: iğne subaraknoid boşlukta değil. Mandreni tak ve biraz daha ilerlet."
    else:
        feedback_label.text = "Mandren yerine takıldı."


func _refresh_syringe_picker() -> void:
    syringe_picker.clear()
    for entry in prepared_syringes:
        var syringe: Dictionary = entry
        syringe_picker.add_item("%s — %.1f mL" % [str(syringe.get("label", "?")), float(syringe.get("volume", 0.0))])
    if prepared_syringes.is_empty():
        syringe_picker.add_item("(hazır şırınga yok)")
    syringe_picker.disabled = syringe_attached or prepared_syringes.is_empty()


func _refresh_drug_buttons() -> void:
    drug_buttons[0].disabled = syringe_attached or prepared_syringes.is_empty()
    drug_buttons[1].disabled = not syringe_attached or aspirated
    drug_buttons[2].disabled = not aspirated or injected
    drug_buttons[0].text = ("✓ " if syringe_attached else "") + "1 • ŞIRINGAYI İĞNEYE TAK"
    drug_buttons[1].text = ("✓ " if aspirated else "") + "2 • BOS ASPİRASYONU YAP"
    drug_buttons[2].text = ("✓ " if injected else "") + "3 • İLACI İNTRATEKAL UYGULA"
    confirm_button.disabled = not injected


func _on_drug_step_pressed(step: int) -> void:
    match step:
        0:
            var picked := syringe_picker.selected
            if picked < 0 or picked >= prepared_syringes.size():
                feedback_label.text = "Önce ilaç dolabından spinal ilacı hazırla."
                return
            var candidate: Dictionary = prepared_syringes[picked]
            if str(candidate.get("drug", "")) != "bupivacaine_spinal":
                _penalty(25, "YANLIŞ İLAÇ: '%s' intratekal verilmez. Doğru şırıngayı seç" % str(candidate.get("label", "?")))
                return
            attached_syringe = candidate
            syringe_attached = true
            feedback_label.text = "Spinal ilaç şırıngası iğne hub'ına takıldı."
        1:
            aspirated = true
            feedback_label.text = "Aspirasyonda BOS görüldü: yerleşim doğru."
        2:
            var amount := float(attached_syringe.get("volume", 0.0)) * float(attached_syringe.get("conc", 0.0))
            var result: Dictionary = {"ok": true, "rating": "uygun", "text": ""}
            if sim_manager != null and sim_manager.has_method("give_drug"):
                result = sim_manager.call("give_drug", "bupivacaine_spinal", amount, "intrathecal")
            injected = true
            var rating := str(result.get("rating", "uygun"))
            if rating == "tehlikeli":
                _penalty(25, "Tehlikeli doz: %.1f mg" % amount)
            elif rating == "yüksek" or rating == "düşük":
                _penalty(5, "Doz aralığın dışında (%s): %.1f mg" % [rating, amount])
            elif rating == "çok düşük":
                _penalty(10, "Doz çok düşük: %.1f mg" % amount)
            else:
                feedback_label.text = "İlaç yavaşça uygulandı: %.1f mg. Blok yükseliyor; soğuk testiyle değerlendir." % amount
            prepared_syringes.erase(attached_syringe)
    _refresh_drug_buttons()


func _confirm_step() -> void:
    match task_index:
        0:
            if not flexion_done:
                _penalty(5, "Hasta öne eğilmeden devam edildi; aralık dar kalır")
                canvas.set_flexed(false)
            _set_task(1)
        1:
            if canvas.selected_interspace < 0:
                feedback_label.text = "Önce bir omur aralığı seç."
                return
            var k := canvas.selected_interspace
            if k < 6:
                _penalty(25, "%s: omurilik düzeyi, hatalı seviye" % canvas.interspace_name(k))
            elif k == 6:
                _penalty(5, "%s: kabul edilebilir ama riskli" % canvas.interspace_name(k))
            elif k >= 9:
                _penalty(10, "%s: seviye uygun değil" % canvas.interspace_name(k))
            else:
                feedback_label.text = "Seviye uygun: %s." % canvas.interspace_name(k)
            level_ok = k == 7 or k == 8
            _set_task(2)
        2:
            if canvas.paint_bad_start:
                _penalty(5, "Antisepsi merkezden başlamadı")
            else:
                feedback_label.text = "Antisepsi tamam."
            _set_task(3)
        3:
            _set_task(4)
        4:
            _finish()


func _finish() -> void:
    task_index = 5
    progress_bar.value = 5
    task_title.text = "İŞLEM TAMAMLANDI"
    feedback_label.text = "Spinal uygulama tamamlandı. Puan: %d / 100  (kemik teması: %d, yeniden yönlendirme: %d)" % [current_score, bone_contacts, redirections]
    confirm_button.disabled = true
    completed.emit(true, current_score)
