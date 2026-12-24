extends Control

# Anesthesia Simulator 3D - Airway Lab v1.6
# Stylised 2D sagittal airway mini game. This is an educational game, not a validated
# clinical simulator and not a procedure guide. No drug names or doses are used.
#
# v1.6 highlights
#  - Anatomy rebuilt as one consistent sagittal cutaway (palate, tongue, vallecula, epiglottis,
#    larynx, trachea, posterior oesophagus, cervical spine).
#  - Instruments are drawn with explicit world-space points (the old draw_set_transform call
#    replaced the letter-box transform and mis-aligned the tools with the anatomy).
#  - Laryngoscope: blade displaces the tongue, cannot enter the palate, teeth contact is penalised,
#    lifting is a separate gesture that raises the epiglottis only when the blade tip is seated in
#    the vallecula (Cormack-Lehane style view grade).
#  - Tube: tip is constrained to the air spaces, the tube body follows the path the tip travelled,
#    the larynx is only passable when the epiglottis is lifted, the oesophagus is reachable.
#  - Procedure flow: preparation -> laryngoscopy -> tube -> confirmation, with live apnea / SpO2.

const AudioManagerScript = preload("res://Core/AudioManager.gd")

signal completed(success: bool, score: int)
signal back_requested
signal drug_station_requested

const LOGICAL_SIZE := Vector2(480.0, 270.0)

# Assigned by Main.gd before the node enters the tree (optional; the lab also works standalone).
var sim_manager: Node = null

var header_status: Label
var task_title: Label
var task_description: Label
var feedback_label: Label
var score_label: Label
var vitals_label: Label
var status_label: Label
var progress_bar: ProgressBar
var confirm_button: Button
var aux_button: Button
var rescue_button: Button
var prep_box: VBoxContainer
var scope_box: VBoxContainer
var tube_box: VBoxContainer
var nudge_grid: GridContainer
var prep_buttons: Array[Button] = []
var pixel_canvas: PixelAirwayCanvas

var task_index := 0
var current_score := 100
var contact_count := 0
var task_complete := false
var prep_preox := false
var prep_position := false
var prep_induced := false
var cuff_inflated := false
var post_step := 0
var tube_verdict := ""
var mask_time_left := 0.0
var rescue_count := 0
var vitals_timer := 0.0
var warned_85 := false
var warned_70 := false


class PixelAirwayCanvas extends Control:
    signal tool_released(tool_name: String)
    signal scope_contact(kind: String)
    signal tube_contact(kind: String)

    const LOGICAL_SIZE := Vector2(480.0, 270.0)
    const UPPER_INCISOR := Vector2(44.0, 114.0)
    const VALLECULA := Vector2(312.0, 204.0)
    const EPI_BASE := Vector2(326.0, 212.0)
    const TIP_LOCAL := Vector2(246.0, 68.0)
    const LIFT_VECTOR := Vector2(-8.0, -11.0)
    const SEAT_RADIUS := 16.0
    const TEETH_CONTACT := 7.0
    const MAX_TONGUE_PUSH := 40.0
    const TUBE_VISIBLE_LENGTH := 340.0
    const LIPS_TO_CORDS_PX := 352.0
    const SCOPE_START := Vector2(30.0, 134.0)

    var active_tool := "scope"
    var input_enabled := true
    var scope_position := Vector2(30.0, 134.0)
    var scope_angle := 0.0
    var scope_lift := 0.0
    var scope_locked := false
    var tube_tip := Vector2(24.0, 132.0)
    var tube_trail := PackedVector2Array()
    var tube_locked := false
    var cuff_inflated := false
    var show_labels := true
    var head_positioned := false
    var epiglottis_lift := 0.0
    var blade_seated := false
    var dragging := false
    var drag_offset := Vector2.ZERO
    var last_drag_point := Vector2.ZERO
    var contact_kind := ""
    var contact_timer := 0.0
    var contact_point := Vector2.ZERO
    var event_cooldown := 0.0
    var etco2_now := 0.0
    var tongue_push_now := 0.0
    var jaw_relaxed := true
    var prep_status := ""
    var anatomy: Dictionary = {}
    var palette: Dictionary = {}

    # Blade in local coordinates (heel joint at the origin, distal beak at about (246, 68)).
    var blade_upper := PackedVector2Array([
        Vector2(-4, -7), Vector2(10, -11), Vector2(27, -10), Vector2(48, -4), Vector2(72, 7),
        Vector2(98, 20), Vector2(125, 34), Vector2(151, 47), Vector2(178, 58), Vector2(205, 65),
        Vector2(229, 67), Vector2(243, 64), Vector2(248, 69)
    ])
    var blade_lower := PackedVector2Array([
        Vector2(-4, 5), Vector2(10, 3), Vector2(27, 4), Vector2(48, 10), Vector2(72, 20),
        Vector2(98, 32), Vector2(124, 45), Vector2(151, 58), Vector2(178, 68), Vector2(204, 75),
        Vector2(226, 79), Vector2(242, 77), Vector2(248, 69)
    ])
    # Under-surface of the hard and soft palate (left to right).
    var palate_under := PackedVector2Array([
        Vector2(46, 112), Vector2(120, 104), Vector2(200, 107), Vector2(240, 115),
        Vector2(288, 136), Vector2(300, 150)
    ])
    var tongue_top_src := PackedVector2Array([
        Vector2(44, 152), Vector2(100, 150), Vector2(160, 157), Vector2(220, 171),
        Vector2(270, 187), Vector2(300, 200), Vector2(314, 210)
    ])
    var tongue_bottom_desc := PackedVector2Array([
        Vector2(318, 226), Vector2(296, 232), Vector2(240, 226), Vector2(160, 212),
        Vector2(90, 192), Vector2(52, 172)
    ])
    var tongue_bottom_asc := PackedVector2Array([
        Vector2(52, 172), Vector2(90, 192), Vector2(160, 212), Vector2(240, 226),
        Vector2(296, 232), Vector2(318, 226)
    ])
    var tongue_top_base := PackedVector2Array()
    var epiglottis_src := PackedVector2Array([
        Vector2(326, 212), Vector2(321, 196), Vector2(320, 180), Vector2(324, 164), Vector2(334, 158),
        Vector2(341, 166), Vector2(341, 184), Vector2(338, 204), Vector2(336, 214)
    ])
    var uvula_poly := PackedVector2Array([
        Vector2(294, 134), Vector2(304, 140), Vector2(307, 156), Vector2(300, 160), Vector2(294, 150)
    ])

    # Air spaces that the tube tip may occupy.
    var zone_outside := PackedVector2Array([
        Vector2(0, 116), Vector2(50, 116), Vector2(50, 148), Vector2(0, 148)
    ])
    var zone_oral := PackedVector2Array([
        Vector2(44, 118), Vector2(120, 110), Vector2(200, 110), Vector2(240, 118), Vector2(288, 134),
        Vector2(300, 148), Vector2(312, 164), Vector2(340, 158), Vector2(350, 128), Vector2(358, 214),
        Vector2(336, 214), Vector2(316, 206), Vector2(298, 198), Vector2(268, 184), Vector2(220, 168),
        Vector2(160, 154), Vector2(100, 147), Vector2(46, 146)
    ])
    var zone_larynx := PackedVector2Array([
        Vector2(326, 208), Vector2(354, 208), Vector2(350, 226), Vector2(345, 233), Vector2(345, 238),
        Vector2(333, 238), Vector2(333, 233), Vector2(328, 226)
    ])
    var zone_trachea := PackedVector2Array([
        Vector2(326, 236), Vector2(350, 236), Vector2(352, 270), Vector2(324, 270)
    ])
    var zone_esophagus := PackedVector2Array([
        Vector2(352, 208), Vector2(366, 208), Vector2(366, 248), Vector2(380, 248), Vector2(380, 270),
        Vector2(364, 270), Vector2(356, 248)
    ])

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_STOP
        mouse_default_cursor_shape = Control.CURSOR_CROSS
        texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        anatomy = _build_anatomy()
        palette = {
            "head": Color("#9b5b65"), "spine": Color("#c9ad83"), "post_wall": Color("#c77b83"),
            "nasal_cavity": Color("#160f1b"), "oral_cavity": Color("#160f1b"),
            "airway_lower": Color("#160f1b"), "hard_palate": Color("#e8c5a2"),
            "soft_palate": Color("#d98591"), "tongue": Color("#c85c76"), "mandible": Color("#c9ad83"),
            "upper_lip": Color("#d98591"), "lower_lip": Color("#d98591"), "hyoid": Color("#d8b27e"),
            "thyroid": Color("#e8b18d"), "esophagus": Color("#713846")
        }
        _prepare_tongue()
        reset_tube()

    func _build_anatomy() -> Dictionary:
        # Pixel coordinates in the 480 x 270 logical canvas. Face to the left, spine to the right.
        return {
            "head": PackedVector2Array([
                Vector2(80, 22), Vector2(64, 42), Vector2(48, 60), Vector2(30, 80), Vector2(38, 86),
                Vector2(32, 98), Vector2(34, 106), Vector2(40, 112), Vector2(40, 150), Vector2(34, 158),
                Vector2(40, 170), Vector2(50, 186), Vector2(80, 206), Vector2(170, 216), Vector2(256, 228),
                Vector2(290, 238), Vector2(296, 270), Vector2(448, 270), Vector2(440, 200), Vector2(430, 120),
                Vector2(408, 62), Vector2(336, 24), Vector2(200, 12), Vector2(122, 14)
            ]),
            "spine": PackedVector2Array([
                Vector2(402, 90), Vector2(436, 92), Vector2(440, 270), Vector2(406, 270), Vector2(400, 200)
            ]),
            "post_wall": PackedVector2Array([
                Vector2(356, 112), Vector2(368, 112), Vector2(372, 214), Vector2(376, 246), Vector2(388, 270),
                Vector2(370, 270), Vector2(362, 248), Vector2(358, 214), Vector2(354, 130)
            ]),
            "nasal_cavity": PackedVector2Array([
                Vector2(46, 86), Vector2(130, 82), Vector2(250, 90), Vector2(330, 108), Vector2(346, 124),
                Vector2(322, 122), Vector2(250, 102), Vector2(130, 92), Vector2(52, 94)
            ]),
            "oral_cavity": PackedVector2Array([
                Vector2(40, 112), Vector2(52, 112), Vector2(120, 104), Vector2(200, 107), Vector2(240, 115),
                Vector2(288, 136), Vector2(300, 150), Vector2(310, 162), Vector2(336, 150), Vector2(356, 124),
                Vector2(360, 214), Vector2(336, 216), Vector2(314, 208), Vector2(300, 203), Vector2(270, 190),
                Vector2(220, 172), Vector2(160, 158), Vector2(100, 151), Vector2(44, 150), Vector2(40, 150)
            ]),
            "airway_lower": PackedVector2Array([
                Vector2(322, 214), Vector2(358, 214), Vector2(354, 234), Vector2(352, 246), Vector2(354, 270),
                Vector2(322, 270), Vector2(322, 240), Vector2(320, 226)
            ]),
            "hard_palate": PackedVector2Array([
                Vector2(46, 102), Vector2(120, 94), Vector2(200, 97), Vector2(240, 106), Vector2(240, 114),
                Vector2(200, 107), Vector2(120, 104), Vector2(52, 112)
            ]),
            "soft_palate": PackedVector2Array([
                Vector2(236, 105), Vector2(272, 112), Vector2(298, 126), Vector2(308, 144), Vector2(300, 150),
                Vector2(288, 136), Vector2(262, 124), Vector2(236, 115)
            ]),
            "tongue": PackedVector2Array([
                Vector2(44, 152), Vector2(100, 150), Vector2(160, 157), Vector2(220, 171), Vector2(270, 187),
                Vector2(300, 200), Vector2(314, 210), Vector2(318, 226), Vector2(296, 232), Vector2(240, 226),
                Vector2(160, 212), Vector2(90, 192), Vector2(52, 172)
            ]),
            "mandible": PackedVector2Array([
                Vector2(34, 160), Vector2(46, 152), Vector2(60, 172), Vector2(100, 196), Vector2(170, 216),
                Vector2(80, 206), Vector2(50, 186), Vector2(40, 170)
            ]),
            "upper_lip": PackedVector2Array([
                Vector2(30, 92), Vector2(38, 86), Vector2(48, 92), Vector2(48, 104), Vector2(40, 112),
                Vector2(34, 106)
            ]),
            "lower_lip": PackedVector2Array([
                Vector2(34, 158), Vector2(40, 150), Vector2(50, 152), Vector2(52, 170), Vector2(42, 172),
                Vector2(36, 166)
            ]),
            "hyoid": PackedVector2Array([
                Vector2(286, 226), Vector2(296, 222), Vector2(306, 228), Vector2(304, 238), Vector2(292, 240)
            ]),
            "thyroid": PackedVector2Array([
                Vector2(298, 222), Vector2(318, 214), Vector2(322, 236), Vector2(316, 252), Vector2(300, 248)
            ]),
            "esophagus": PackedVector2Array([
                Vector2(360, 248), Vector2(378, 248), Vector2(382, 270), Vector2(362, 270)
            ])
        }

    func _prepare_tongue() -> void:
        tongue_top_base = PackedVector2Array()
        for i in range(tongue_top_src.size() - 1):
            var a: Vector2 = tongue_top_src[i]
            var b: Vector2 = tongue_top_src[i + 1]
            var steps: int = maxi(1, int(a.distance_to(b) / 8.0))
            for s in range(steps):
                tongue_top_base.append(a.lerp(b, float(s) / float(steps)))
        tongue_top_base.append(tongue_top_src[tongue_top_src.size() - 1])

    # ------------------------------------------------------------------ geometry helpers

    func _polyline_y_at(poly: PackedVector2Array, x: float) -> float:
        var best := -1.0
        for i in range(poly.size() - 1):
            var a: Vector2 = poly[i]
            var b: Vector2 = poly[i + 1]
            if (x >= a.x and x <= b.x) or (x >= b.x and x <= a.x):
                var y: float = 0.0
                if absf(b.x - a.x) < 0.001:
                    y = maxf(a.y, b.y)
                else:
                    y = a.y + (x - a.x) / (b.x - a.x) * (b.y - a.y)
                best = maxf(best, y)
        return best

    func _blade_world(local_points: PackedVector2Array, pos: Vector2, angle: float, lift: float) -> PackedVector2Array:
        var result := PackedVector2Array()
        var offset: Vector2 = pos + LIFT_VECTOR * lift
        for p in local_points:
            result.append(offset + p.rotated(angle))
        return result

    func _wp(p: Vector2) -> Vector2:
        return scope_position + LIFT_VECTOR * scope_lift + p.rotated(scope_angle)

    func _wpoly(local_points: PackedVector2Array) -> PackedVector2Array:
        var out := PackedVector2Array()
        for p in local_points:
            out.append(_wp(p))
        return out

    func _tip_unlifted(pos: Vector2, angle: float) -> Vector2:
        return pos + TIP_LOCAL.rotated(angle)

    func is_seated() -> bool:
        return _tip_unlifted(scope_position, scope_angle).distance_to(VALLECULA) < SEAT_RADIUS

    func _max_tongue_push(lower: PackedVector2Array) -> float:
        var push := 0.0
        for t in tongue_top_base:
            var ly := _polyline_y_at(lower, t.x)
            if ly > 0.0 and ly + 3.0 > t.y:
                push = maxf(push, ly + 3.0 - t.y)
        return push

    func _tongue_polygon(lower: PackedVector2Array) -> PackedVector2Array:
        var poly := PackedVector2Array()
        for t in tongue_top_base:
            var y: float = t.y
            var ly := _polyline_y_at(lower, t.x)
            if ly > 0.0 and ly + 3.0 > y:
                y = ly + 3.0
            var floor_y := _polyline_y_at(tongue_bottom_asc, t.x)
            if floor_y > 0.0:
                y = minf(y, floor_y - 5.0)
            poly.append(Vector2(t.x, y))
        for b in tongue_bottom_desc:
            poly.append(b)
        return poly

    # 0 = free, 1 = palate, 2 = tongue cannot be compressed further, 3 = upper incisors
    func _scope_status(pos: Vector2, angle: float, lift: float) -> int:
        var upper := _blade_world(blade_upper, pos, angle, lift)
        var lower := _blade_world(blade_lower, pos, angle, lift)
        for i in range(upper.size() - 1):
            var nearest := Geometry2D.get_closest_point_to_segment(UPPER_INCISOR, upper[i], upper[i + 1])
            if nearest.distance_to(UPPER_INCISOR) < TEETH_CONTACT:
                return 3
        for p in upper:
            var py := _polyline_y_at(palate_under, p.x)
            if py > 0.0 and p.y < py + 1.0:
                return 1
        if _max_tongue_push(lower) > MAX_TONGUE_PUSH:
            return 2
        return 0

    # ------------------------------------------------------------------ simulation

    func _process(delta: float) -> void:
        if event_cooldown > 0.0:
            event_cooldown -= delta
        if contact_timer > 0.0:
            contact_timer -= delta
        blade_seated = is_seated()
        if not scope_locked:
            if not blade_seated:
                scope_lift = move_toward(scope_lift, 0.0, delta * 1.6)
            var view_cap := 1.0 if (head_positioned and jaw_relaxed) else 0.55
            var target := minf(scope_lift, view_cap) if blade_seated else 0.0
            epiglottis_lift = move_toward(epiglottis_lift, target, delta * 2.0)
        tongue_push_now = _max_tongue_push(_blade_world(blade_lower, scope_position, scope_angle, scope_lift))
        queue_redraw()

    func reset_scope() -> void:
        scope_position = SCOPE_START
        scope_angle = 0.0
        scope_lift = 0.0
        scope_locked = false
        epiglottis_lift = 0.0

    func reset_tube() -> void:
        tube_tip = Vector2(24.0, 132.0)
        tube_trail = PackedVector2Array()
        var start := Vector2(-130.0, 96.0)
        var finish := Vector2(24.0, 132.0)
        var n: int = maxi(2, int(start.distance_to(finish) / 3.0))
        for i in range(n + 1):
            tube_trail.append(start.lerp(finish, float(i) / float(n)))
        cuff_inflated = false

    func _flash_contact(kind: String, point: Vector2) -> void:
        contact_kind = kind
        contact_point = point
        contact_timer = 0.6
        if event_cooldown <= 0.0:
            event_cooldown = 0.9
            scope_contact.emit(kind)

    func _status_name(status: int) -> String:
        match status:
            1:
                return "roof"
            2:
                return "tongue"
            3:
                return "teeth"
        return ""

    func _try_move_scope(proposal: Vector2) -> void:
        var clamped := Vector2(clampf(proposal.x, 24.0, 150.0), clampf(proposal.y, 100.0, 176.0))
        var options := PackedVector2Array([
            clamped, Vector2(clamped.x, scope_position.y), Vector2(scope_position.x, clamped.y)
        ])
        var last_status := 0
        for option in options:
            var status := _scope_status(option, scope_angle, scope_lift)
            if status == 0:
                scope_position = option
                return
            last_status = status
        var where := UPPER_INCISOR if last_status == 3 else _tip_unlifted(scope_position, scope_angle)
        _flash_contact(_status_name(last_status), where)

    func set_scope_lift(value: float) -> void:
        if scope_locked:
            return
        var new_lift := clampf(value, 0.0, 1.0)
        var status := _scope_status(scope_position, scope_angle, new_lift)
        if status == 3 or status == 1:
            _flash_contact(_status_name(status), UPPER_INCISOR if status == 3 else scope_position)
            return
        scope_lift = new_lift

    func lift_scope(amount: float) -> void:
        set_scope_lift(scope_lift + amount)

    func change_scope_angle(amount: float) -> void:
        if scope_locked:
            return
        var new_angle := clampf(scope_angle + amount, -0.18, 0.18)
        var status := _scope_status(scope_position, new_angle, scope_lift)
        if status == 0:
            scope_angle = new_angle
        else:
            _flash_contact(_status_name(status), scope_position)

    func nudge_tool(direction: Vector2) -> void:
        if not input_enabled:
            return
        if active_tool == "scope":
            if not scope_locked:
                _try_move_scope(scope_position + direction * 6.0)
        elif not tube_locked:
            _advance_tube(tube_tip + direction * 6.0)

    # ------------------------------------------------------------------ tube

    func _zone_at(p: Vector2, view_open: bool) -> String:
        if Geometry2D.is_point_in_polygon(p, zone_outside):
            return "outside"
        if Geometry2D.is_point_in_polygon(p, zone_oral):
            return "oral"
        if view_open:
            if Geometry2D.is_point_in_polygon(p, zone_larynx):
                return "larynx"
            if Geometry2D.is_point_in_polygon(p, zone_trachea):
                return "trachea"
        if Geometry2D.is_point_in_polygon(p, zone_esophagus):
            return "esophagus"
        return ""

    func view_is_open() -> bool:
        return epiglottis_lift >= 0.5

    func tube_zone() -> String:
        return _zone_at(tube_tip, true)

    func _commit_tube_tip(p: Vector2) -> void:
        var count := tube_trail.size()
        var start_index: int = maxi(0, count - 60)
        for i in range(count - 2, start_index - 1, -1):
            var existing: Vector2 = tube_trail[i]
            if existing.distance_to(p) < 2.2:
                tube_trail.resize(i + 1)
                tube_trail[i] = p
                tube_tip = p
                return
        var last: Vector2 = tube_trail[count - 1]
        if last.distance_to(p) >= 3.0:
            tube_trail.append(p)
        else:
            tube_trail[count - 1] = p
        tube_tip = p

    func _advance_tube(target: Vector2) -> void:
        var safe_target := Vector2(clampf(target.x, 6.0, 470.0), clampf(target.y, 20.0, 268.0))
        var stopped_by_epiglottis := false
        var guard := 0
        while guard < 120:
            guard += 1
            var to_target := safe_target - tube_tip
            var dist := to_target.length()
            if dist < 0.6:
                break
            var step := to_target / dist * minf(3.0, dist)
            var options := PackedVector2Array([
                step, Vector2(step.x, 0.0), Vector2(0.0, step.y), step.rotated(0.7), step.rotated(-0.7)
            ])
            var moved := false
            var epiglottis_flag := false
            for option in options:
                if option.length() < 0.2:
                    continue
                var candidate: Vector2 = tube_tip + option
                if candidate.distance_to(safe_target) >= dist - 0.05:
                    continue
                if _zone_at(candidate, view_is_open()) != "":
                    _commit_tube_tip(candidate)
                    moved = true
                    break
                if _zone_at(candidate, true) != "":
                    epiglottis_flag = true
            if not moved:
                stopped_by_epiglottis = epiglottis_flag
                break
        if stopped_by_epiglottis and event_cooldown <= 0.0:
            event_cooldown = 0.9
            tube_contact.emit("epiglottis")

    func tube_depth_cm() -> float:
        # Path length from the lips plane (x = 46) to the tip, measured along the travelled path.
        var length := 0.0
        var started := false
        for i in range(1, tube_trail.size()):
            var a: Vector2 = tube_trail[i - 1]
            var b: Vector2 = tube_trail[i]
            if b.x >= 46.0:
                started = true
            if started:
                length += a.distance_to(b)
        if not started:
            return 0.0
        var depth := 19.0 * minf(length, LIPS_TO_CORDS_PX) / LIPS_TO_CORDS_PX
        if length > LIPS_TO_CORDS_PX:
            depth += (length - LIPS_TO_CORDS_PX) * 0.14
        return depth

    func _tube_body_points() -> PackedVector2Array:
        var pts := PackedVector2Array()
        var remaining := TUBE_VISIBLE_LENGTH
        var i := tube_trail.size() - 1
        pts.append(tube_trail[i])
        while i > 0 and remaining > 0.0:
            var a: Vector2 = tube_trail[i]
            var b: Vector2 = tube_trail[i - 1]
            var seg := a.distance_to(b)
            if seg >= remaining:
                pts.append(a.lerp(b, remaining / maxf(seg, 0.001)))
                remaining = 0.0
            else:
                pts.append(b)
                remaining -= seg
            i -= 1
        return pts

    func _point_along(pts: PackedVector2Array, dist: float) -> Vector2:
        var remaining := dist
        for i in range(pts.size() - 1):
            var a: Vector2 = pts[i]
            var b: Vector2 = pts[i + 1]
            var seg := a.distance_to(b)
            if seg >= remaining:
                return a.lerp(b, remaining / maxf(seg, 0.001))
            remaining -= seg
        return pts[pts.size() - 1]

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
                _begin_drag(_logical_point(event.position))
            else:
                _end_drag()
            accept_event()
        elif event is InputEventMouseMotion and dragging:
            _drag_to(_logical_point(event.position))
            accept_event()
        elif event is InputEventScreenTouch:
            if event.pressed:
                _begin_drag(_logical_point(event.position))
            else:
                _end_drag()
            accept_event()
        elif event is InputEventScreenDrag and dragging:
            _drag_to(_logical_point(event.position))
            accept_event()

    func _begin_drag(point: Vector2) -> void:
        if active_tool == "scope":
            if scope_locked:
                return
            if _hit_scope(point):
                dragging = true
                drag_offset = scope_position - point
                last_drag_point = point
        else:
            if tube_locked:
                return
            if _hit_tube(point):
                dragging = true
                drag_offset = tube_tip - point
                last_drag_point = point

    func _end_drag() -> void:
        if dragging:
            dragging = false
            tool_released.emit(active_tool)

    func _drag_to(point: Vector2) -> void:
        var delta := point - last_drag_point
        last_drag_point = point
        if active_tool == "scope":
            _drag_scope(point, delta)
        else:
            _advance_tube(point + drag_offset)

    func _drag_scope(point: Vector2, delta: Vector2) -> void:
        # With the blade tip seated in the vallecula a mostly vertical drag lifts the handle
        # (up and forward along the handle axis); otherwise the drag moves the blade.
        if blade_seated and absf(delta.y) > absf(delta.x) * 1.2 and (delta.y < 0.0 or scope_lift > 0.0):
            set_scope_lift(scope_lift - delta.y / 55.0)
            drag_offset = scope_position - point
            return
        _try_move_scope(point + drag_offset)

    func _hit_scope(point: Vector2) -> bool:
        var tip := _wp(TIP_LOCAL)
        var mid1 := _wp(Vector2(80, 20))
        var mid2 := _wp(Vector2(165, 48))
        var handle_end := _wp(Vector2(-50, 98))
        if point.distance_to(scope_position) < 40.0 or point.distance_to(tip) < 30.0:
            return true
        var segments := [[scope_position, mid1], [mid1, mid2], [mid2, tip], [scope_position, handle_end]]
        for seg in segments:
            var a: Vector2 = seg[0]
            var b: Vector2 = seg[1]
            if Geometry2D.get_closest_point_to_segment(point, a, b).distance_to(point) < 22.0:
                return true
        return false

    func _hit_tube(point: Vector2) -> bool:
        if point.distance_to(tube_tip) < 30.0:
            return true
        var pts := _tube_body_points()
        for i in range(pts.size() - 1):
            var a: Vector2 = pts[i]
            var b: Vector2 = pts[i + 1]
            if Geometry2D.get_closest_point_to_segment(point, a, b).distance_to(point) < 18.0:
                return true
        return false

    # ------------------------------------------------------------------ drawing

    func _draw() -> void:
        var scale_factor := minf(size.x / LOGICAL_SIZE.x, size.y / LOGICAL_SIZE.y)
        var origin := (size - LOGICAL_SIZE * scale_factor) * 0.5
        draw_set_transform(origin, 0.0, Vector2.ONE * scale_factor)
        _draw_background()
        _draw_anatomy()
        _draw_scope(0.42 if scope_locked else 1.0)
        _draw_tube()
        _draw_overlays()
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    func _outline(poly: PackedVector2Array, color: Color, width: float) -> void:
        var closed: PackedVector2Array = poly.duplicate()
        closed.append(poly[0])
        draw_polyline(closed, color, width, false)

    func _draw_background() -> void:
        draw_rect(Rect2(Vector2.ZERO, LOGICAL_SIZE), Color("#07131d"))
        for x in range(0, 481, 16):
            draw_line(Vector2(x, 0), Vector2(x, 270), Color(0.12, 0.25, 0.31, 0.14), 1.0)
        for y in range(0, 271, 16):
            draw_line(Vector2(0, y), Vector2(480, y), Color(0.12, 0.25, 0.31, 0.14), 1.0)
        draw_rect(Rect2(2, 2, 476, 266), Color("#0c202b"), false, 2.0)

    func _draw_anatomy() -> void:
        var order: Array[String] = [
            "head", "spine", "post_wall", "nasal_cavity", "oral_cavity", "airway_lower", "hard_palate",
            "soft_palate", "tongue", "mandible", "upper_lip", "lower_lip", "hyoid", "thyroid", "esophagus"
        ]
        var lower_world := _blade_world(blade_lower, scope_position, scope_angle, scope_lift)
        for layer_name in order:
            var poly: PackedVector2Array = anatomy[layer_name]
            if layer_name == "tongue":
                poly = _tongue_polygon(lower_world)
            var fill: Color = palette[layer_name]
            draw_colored_polygon(poly, fill)
            _outline(poly, Color("#301d2a"), 1.5)

        # Teeth (upper and lower incisors).
        for x in [42, 48, 54]:
            draw_rect(Rect2(x, 106, 4, 12), Color("#f4efe4"))
            draw_rect(Rect2(x, 106, 4, 12), Color("#7a6a6a"), false, 1.0)
        for x in [40, 46, 52]:
            draw_rect(Rect2(x, 146, 4, 12), Color("#f4efe4"))
            draw_rect(Rect2(x, 146, 4, 12), Color("#7a6a6a"), false, 1.0)

        # Nasal turbinates.
        for i in range(2):
            var ty := 87.0 + i * 5.0
            draw_polyline(PackedVector2Array([
                Vector2(70, ty + 2), Vector2(120, ty), Vector2(180, ty + 2), Vector2(240, ty + 6)
            ]), Color("#e58a8e"), 1.5, false)

        # Uvula and epiglottis (rotates forward around its base when lifted).
        draw_colored_polygon(uvula_poly, Color("#ef9da5"))
        _outline(uvula_poly, Color("#301d2a"), 1.0)
        var epi_angle := -0.62 * epiglottis_lift
        var epi_poly := PackedVector2Array()
        for p in epiglottis_src:
            epi_poly.append(EPI_BASE + (p - EPI_BASE).rotated(epi_angle))
        draw_colored_polygon(epi_poly, Color("#e8b18d"))
        _outline(epi_poly, Color("#301d2a"), 1.5)

        # Vocal folds, tracheal rings, vertebral bodies, oesophageal lumen.
        draw_line(Vector2(328, 232), Vector2(335, 233), Color("#f2b4ae"), 3.0)
        draw_line(Vector2(352, 232), Vector2(345, 233), Color("#f2b4ae"), 3.0)
        for y in range(248, 272, 9):
            draw_arc(Vector2(338, y), 14.0, deg_to_rad(205), deg_to_rad(335), 10, Color("#efb0b5"), 2.0, false)
        draw_polyline(PackedVector2Array([
            Vector2(366, 250), Vector2(369, 258), Vector2(370, 270)
        ]), Color("#4b2330"), 2.0, false)
        for y in [100, 128, 156, 184, 212, 240]:
            draw_rect(Rect2(408, y, 24, 20), Color("#d7bd95"))
            draw_rect(Rect2(411, y + 3, 18, 13), Color("#b59672"))
            draw_rect(Rect2(408, y + 20, 24, 5), Color("#7c91a0"))

        if show_labels:
            _pixel_text("BURUN BOSLUGU", Vector2(100, 78), Color("#ffd3c4"))
            _pixel_text("SERT DAMAK", Vector2(104, 91), Color("#ffe0bd"))
            _pixel_text("YUMUSAK DAMAK", Vector2(232, 98), Color("#ffd0c8"))
            _pixel_text("UVULA", Vector2(312, 140), Color("#ffd0c2"))
            _pixel_text("DIL", Vector2(120, 182), Color("#ffe0e2"))
            _pixel_text("VALLEKULA", Vector2(250, 214), Color("#e9c9f5"))
            _pixel_text("EPIGLOT", Vector2(343, 172), Color("#f5c6a6"))
            _pixel_text("HIYOID", Vector2(262, 244), Color("#f2d19b"))
            _pixel_text("GLOTTIS", Vector2(356, 236), Color("#9ce4d0"))
            _pixel_text("TRAKEA", Vector2(282, 264), Color("#9ce4d0"))
            _pixel_text("OZOFAGUS", Vector2(384, 262), Color("#e1a6b5"))
            _pixel_text("SERVIKAL OMURGA", Vector2(372, 84), Color("#e6d2ac"))

    func _pixel_text(value: String, at: Vector2, color: Color) -> void:
        draw_string(ThemeDB.fallback_font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)

    func _draw_scope(alpha: float) -> void:
        # All points are mapped to world space explicitly (no nested draw_set_transform).
        var outline := PackedVector2Array()
        for p in blade_upper:
            outline.append(p)
        for i in range(blade_lower.size() - 1, -1, -1):
            outline.append(blade_lower[i])
        var blade_world := _wpoly(outline)
        draw_colored_polygon(blade_world, Color(0.44, 0.52, 0.54, alpha))
        _outline(blade_world, Color(0.89, 0.91, 0.89, alpha), 1.5)
        draw_polyline(_wpoly(PackedVector2Array([
            Vector2(13, -7), Vector2(42, -1), Vector2(73, 12), Vector2(105, 28),
            Vector2(139, 45), Vector2(174, 59), Vector2(211, 69), Vector2(241, 68)
        ])), Color(0.77, 0.82, 0.81, alpha), 1.5, false)
        draw_colored_polygon(_wpoly(PackedVector2Array([
            Vector2(237, 63), Vector2(250, 66), Vector2(251, 73), Vector2(243, 79), Vector2(234, 75)
        ])), Color(0.6, 0.66, 0.65, alpha))
        draw_circle(_wp(Vector2(241, 69)), 2.5, Color(1.0, 0.95, 0.77, alpha))
        # Heel joint and handle.
        draw_colored_polygon(_wpoly(PackedVector2Array([
            Vector2(-9, -10), Vector2(11, -15), Vector2(25, -8), Vector2(24, 9), Vector2(7, 15), Vector2(-8, 7)
        ])), Color(0.68, 0.74, 0.73, alpha))
        draw_circle(_wp(Vector2(8, 0)), 4.0, Color(0.86, 0.9, 0.87, alpha))
        draw_circle(_wp(Vector2(8, 0)), 1.6, Color(0.26, 0.35, 0.39, alpha))
        var handle := _wpoly(PackedVector2Array([
            Vector2(-7, 8), Vector2(13, 8), Vector2(17, 25), Vector2(9, 43), Vector2(-5, 62), Vector2(-20, 83),
            Vector2(-35, 99), Vector2(-50, 102), Vector2(-58, 92), Vector2(-47, 76), Vector2(-31, 55),
            Vector2(-17, 31)
        ]))
        draw_colored_polygon(handle, Color(0.21, 0.29, 0.34, alpha))
        draw_polyline(_wpoly(PackedVector2Array([
            Vector2(-3, 12), Vector2(1, 29), Vector2(-13, 50), Vector2(-29, 75), Vector2(-47, 96)
        ])), Color(0.76, 0.81, 0.79, alpha), 1.5, false)
        for i in range(7):
            var yy := 48.0 + i * 5.0
            draw_line(_wp(Vector2(-18.0 - i * 3.0, yy)), _wp(Vector2(-8.0 - i * 3.0, yy + 3.0)),
                Color(0.56, 0.63, 0.64, alpha), 1.5)

    func _draw_tube() -> void:
        var pts := _tube_body_points()
        if pts.size() < 2:
            return
        draw_polyline(pts, Color(0.33, 0.41, 0.37), 7.0, false)
        draw_polyline(pts, Color(0.66, 0.73, 0.66), 5.0, false)
        draw_polyline(pts, Color(0.94, 0.95, 0.85), 1.5, false)
        # Cuff just behind the distal tip.
        var cuff_a := _point_along(pts, 9.0)
        var cuff_b := _point_along(pts, 27.0)
        if cuff_inflated:
            draw_line(cuff_a, cuff_b, Color(0.93, 0.8, 0.66), 12.0)
            draw_line(cuff_a, cuff_b, Color(1.0, 0.94, 0.84), 8.0)
        else:
            draw_line(cuff_a, cuff_b, Color(0.78, 0.68, 0.56), 8.0)
        # Bevelled distal tip.
        var dir := (pts[0] - pts[1]).normalized()
        var side := dir.orthogonal()
        draw_colored_polygon(PackedVector2Array([
            pts[0] + side * 3.5, pts[0] + dir * 3.0, pts[0] - side * 3.5, pts[0] - dir * 2.0
        ]), Color(0.91, 0.92, 0.85))
        # Proximal connector (visible only when the end is inside the canvas).
        var last_point := pts[pts.size() - 1]
        var prev_point := pts[pts.size() - 2]
        var back_dir := (last_point - prev_point).normalized()
        draw_line(last_point, last_point + back_dir * 12.0, Color(0.45, 0.53, 0.49), 10.0)
        draw_line(last_point, last_point + back_dir * 12.0, Color(0.85, 0.88, 0.8), 6.0)

    func _draw_overlays() -> void:
        # Contact markers.
        if contact_timer > 0.0:
            draw_circle(contact_point, 5.0, Color("#ffb06b"))
            draw_circle(contact_point, 10.0, Color(1.0, 0.55, 0.35, 0.2))
        if blade_seated and not scope_locked:
            draw_arc(VALLECULA, 9.0, 0.0, TAU, 20, Color(0.45, 0.9, 0.7, 0.85), 1.5, false)

        # Preparation status (top-left).
        if prep_status != "":
            var line_y := 12.0
            for line in prep_status.split("\n"):
                _pixel_text(line, Vector2(6, line_y), Color("#9edbc6"))
                line_y += 10.0

        # Tube depth read-out near the lips.
        if active_tool == "tube" or tube_locked:
            _pixel_text("%.1f cm" % tube_depth_cm(), Vector2(6, 166), Color("#f2d9a0"))

        _draw_view_inset()
        _draw_capnography()

    func _draw_view_inset() -> void:
        # Simplified laryngoscopic view (anterior at the top).
        var c := Vector2(444.0, 40.0)
        var r := 27.0
        draw_circle(c, r + 2.0, Color("#0b1a22"))
        draw_circle(c, r, Color("#3a1a24"))
        var open := epiglottis_lift
        var vis := clampf((open - 0.25) / 0.6, 0.0, 1.0)
        # Oesophageal inlet and arytenoids at the bottom.
        draw_circle(c + Vector2(0, 17), 5.0, Color("#1a0d14"))
        draw_circle(c + Vector2(-6, 8), 3.0, Color("#d98a8a"))
        draw_circle(c + Vector2(6, 8), 3.0, Color("#d98a8a"))
        # Glottic opening and cords become visible as the epiglottis lifts.
        if vis > 0.0:
            var gap := lerpf(1.0, 4.0, vis)
            draw_line(c + Vector2(-gap, 6), c + Vector2(-gap - 5.0, -8), Color(0.95, 0.8, 0.78, vis), 2.0)
            draw_line(c + Vector2(gap, 6), c + Vector2(gap + 5.0, -8), Color(0.95, 0.8, 0.78, vis), 2.0)
            draw_colored_polygon(PackedVector2Array([
                c + Vector2(-gap, 6), c + Vector2(gap, 6), c + Vector2(gap + 4.0, -7), c + Vector2(-gap - 4.0, -7)
            ]), Color(0.06, 0.03, 0.05, 0.9 * vis))
        if tube_zone() == "trachea" or tube_zone() == "larynx":
            draw_circle(c + Vector2(0, -1), 3.5, Color(0.9, 0.93, 0.82))
        # Epiglottis (pink arch) moves up and out of the view as it is lifted.
        var epi_y := lerpf(-2.0, -21.0, open)
        draw_colored_polygon(PackedVector2Array([
            c + Vector2(-15, epi_y + 7), c + Vector2(-9, epi_y - 3), c + Vector2(9, epi_y - 3),
            c + Vector2(15, epi_y + 7), c + Vector2(0, epi_y + 14)
        ]), Color("#e8b18d"))
        draw_arc(c, r, 0.0, TAU, 32, Color("#7fa6b3"), 1.5, false)

    func _draw_capnography() -> void:
        var origin := Vector2(416.0, 72.0)
        draw_rect(Rect2(origin, Vector2(58.0, 14.0)), Color("#071116"))
        draw_rect(Rect2(origin, Vector2(58.0, 14.0)), Color("#244653"), false, 1.0)
        _pixel_text("EtCO2", origin + Vector2(2, 8), Color(0.4, 0.8, 0.9, 0.7))
        var points := PackedVector2Array()
        var scroll := float(Time.get_ticks_msec()) * 0.02
        var amplitude := clampf(etco2_now / 40.0, 0.0, 1.2) * 9.0
        for i in range(30):
            var x := origin.x + 26.0 + float(i)
            var y := origin.y + 12.0
            if etco2_now > 5.0:
                var ph := fmod(float(i) * 1.0 + scroll, 24.0)
                if ph < 3.0:
                    y -= amplitude * (ph / 3.0)
                elif ph < 15.0:
                    y -= amplitude * (1.0 + 0.08 * (ph - 3.0) / 12.0)
                elif ph < 18.0:
                    y -= amplitude * (1.0 - (ph - 15.0) / 3.0)
            points.append(Vector2(x, y))
        draw_polyline(points, Color(0.95, 0.85, 0.35), 1.2, false)


# ====================================================================== lab UI and flow

func _ready() -> void:
    custom_minimum_size = Vector2(760.0, 440.0)
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    _build_interface()
    _sim_call("airway_reset")
    _set_task(0)


func _process(delta: float) -> void:
    vitals_timer -= delta
    if mask_time_left > 0.0:
        mask_time_left -= delta
        if mask_time_left <= 0.0:
            var keep_tube: bool = post_step >= 2 and tube_verdict == "trachea"
            _sim_set_ventilation("tube" if keep_tube else "none")
    if vitals_timer > 0.0:
        return
    vitals_timer = 0.2
    _refresh_vitals()
    if task_index == 1:
        _refresh_scope_status()


func _sim_call(method_name: String) -> void:
    if sim_manager != null and sim_manager.has_method(method_name):
        sim_manager.call(method_name)


func _sim_set_ventilation(mode: String) -> void:
    if sim_manager != null and sim_manager.has_method("airway_set_ventilation"):
        sim_manager.call("airway_set_ventilation", mode)


func _read_vitals() -> Dictionary:
    if sim_manager != null:
        var patient_obj = sim_manager.get("patient")
        if patient_obj != null:
            return {
                "ok": true,
                "spo2": float(patient_obj.spo2),
                "etco2": float(patient_obj.etco2),
                "hr": float(patient_obj.heart_rate),
                "apnea_time": float(patient_obj.apnea_time),
                "apnea": bool(patient_obj.apnea_active),
                "hypnosis": float(patient_obj.drug_hypnosis),
                "nmb": float(patient_obj.drug_nmb)
            }
    return {"ok": false}


func _refresh_vitals() -> void:
    var v: Dictionary = _read_vitals()
    if not bool(v.get("ok", false)):
        vitals_label.text = "Monitör bağlı değil (bağımsız mod)"
        return
    var spo2_now: float = v["spo2"]
    var etco2_now: float = v["etco2"]
    pixel_canvas.etco2_now = etco2_now
    pixel_canvas.jaw_relaxed = float(v["nmb"]) >= 0.6
    var text := "SpO₂ %d%%   EtCO₂ %d   HR %d" % [roundi(spo2_now), roundi(etco2_now), roundi(float(v["hr"]))]
    if bool(v["apnea"]):
        text += "\nApne süresi: %d sn (hızlandırılmış)" % roundi(float(v["apnea_time"]))
    vitals_label.text = text
    var color := Color("#72ddb3")
    if spo2_now < 90.0:
        color = Color("#ff8b78")
    elif spo2_now < 94.0:
        color = Color("#f0c674")
    vitals_label.add_theme_color_override("font_color", color)
    if spo2_now < 85.0 and not warned_85:
        warned_85 = true
        current_score = maxi(0, current_score - 10)
        feedback_label.text = "UYARI: SpO₂ 85'in altına düştü. Maske ile ventile ederek oksijenasyonu geri kazan (kurtarma düğmesi)."
        _update_score()
    if spo2_now < 70.0 and not warned_70:
        warned_70 = true
        current_score = maxi(0, current_score - 25)
        feedback_label.text = "KRİTİK HİPOKSİ: hava yolunu kontrol altına almak için daha fazla bekleme; önce oksijenasyonu sağla."
        _update_score()


func _refresh_scope_status() -> void:
    var lift_pct := roundi(pixel_canvas.epiglottis_lift * 100.0)
    var seat_text := "vallekulada ✓" if pixel_canvas.blade_seated else "vallekulada değil"
    status_label.text = "Blade ucu: %s\nKaldırma etkisi: %%%d\nGörüş: %s" % [seat_text, lift_pct, _view_grade_text(pixel_canvas.epiglottis_lift)]


func _view_grade_text(lift: float) -> String:
    if lift >= 0.85:
        return "Cormack-Lehane I (glottis tam görünür)"
    if lift >= 0.6:
        return "Cormack-Lehane IIa (glottisin arka kısmı görünür)"
    if lift >= 0.3:
        return "Cormack-Lehane IIb (yalnızca aritenoidler)"
    return "Cormack-Lehane III (yalnızca epiglot)"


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
    var title_col := VBoxContainer.new()
    title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header_row.add_child(title_col)
    var title := Label.new()
    title.text = "AIRWAY LAB  /  2D PIXEL-ART ENTÜBASYON EĞİTİMİ"
    title.add_theme_font_size_override("font_size", 17)
    title.add_theme_color_override("font_color", Color("#eaf4f6"))
    title_col.add_child(title)
    header_status = Label.new()
    header_status.text = "ETKİLEŞİMLİ EĞİTİM MODU  •  VAKA 001"
    header_status.add_theme_font_size_override("font_size", 10)
    header_status.add_theme_color_override("font_color", Color("#71d9b0"))
    title_col.add_child(header_status)
    var back_button := Button.new()
    back_button.text = "EĞİTİM MENÜSÜNE DÖN"
    back_button.custom_minimum_size = Vector2(165, 40)
    back_button.pressed.connect(_on_back_pressed)
    header_row.add_child(back_button)

    var main_row := HBoxContainer.new()
    main_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
    main_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    main_row.add_theme_constant_override("separation", 8)
    outer.add_child(main_row)

    var view_panel := PanelContainer.new()
    view_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    view_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    view_panel.add_theme_stylebox_override("panel", _panel_style(Color("#091923"), 10))
    main_row.add_child(view_panel)
    pixel_canvas = PixelAirwayCanvas.new()
    pixel_canvas.name = "PixelAirwayCanvas"
    pixel_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    pixel_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
    pixel_canvas.custom_minimum_size = Vector2(480, 270)
    pixel_canvas.tool_released.connect(_on_tool_released)
    pixel_canvas.scope_contact.connect(_on_scope_contact)
    pixel_canvas.tube_contact.connect(_on_tube_contact)
    view_panel.add_child(pixel_canvas)

    var side := PanelContainer.new()
    side.custom_minimum_size.x = 270
    side.size_flags_vertical = Control.SIZE_EXPAND_FILL
    side.add_theme_stylebox_override("panel", _panel_style(Color("#10242e"), 10))
    main_row.add_child(side)
    var side_scroll := ScrollContainer.new()
    side_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    side_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    side.add_child(side_scroll)
    var side_col := VBoxContainer.new()
    side_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    side_col.add_theme_constant_override("separation", 6)
    side_scroll.add_child(side_col)

    task_title = Label.new()
    task_title.add_theme_font_size_override("font_size", 16)
    task_title.add_theme_color_override("font_color", Color("#eaf4f6"))
    task_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    task_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    side_col.add_child(task_title)
    task_description = Label.new()
    task_description.add_theme_font_size_override("font_size", 12)
    task_description.add_theme_color_override("font_color", Color("#bfd0d9"))
    task_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    task_description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    side_col.add_child(task_description)

    vitals_label = _small_label("", Color("#72ddb3"))
    side_col.add_child(vitals_label)
    side_col.add_child(HSeparator.new())

    # Task 0: preparation.
    prep_box = VBoxContainer.new()
    prep_box.add_theme_constant_override("separation", 5)
    side_col.add_child(prep_box)
    var prep_captions := ["1 • PREOKSİJENASYON", "2 • BAŞ POZİSYONU (SNIFFING)", "3 • İNDÜKSİYON İLAÇLARINI DOĞRULA"]
    for idx in range(prep_captions.size()):
        var b := Button.new()
        b.text = prep_captions[idx]
        b.custom_minimum_size.y = 38
        b.clip_text = true
        b.pressed.connect(_on_prep_pressed.bind(idx))
        prep_box.add_child(b)
        prep_buttons.append(b)
    var station_button := Button.new()
    station_button.text = "İLAÇ İSTASYONUNU AÇ"
    station_button.custom_minimum_size.y = 42
    station_button.clip_text = true
    station_button.pressed.connect(_on_station_pressed)
    prep_box.add_child(station_button)

    # Task 1: laryngoscope controls.
    scope_box = VBoxContainer.new()
    scope_box.add_theme_constant_override("separation", 5)
    side_col.add_child(scope_box)
    scope_box.add_child(_small_label("LARİNGOSKOP", Color("#7eddb8")))
    var scope_hint := Label.new()
    scope_hint.text = "Sapı sürükleyerek blade'i dil üzerinde ilerlet. Uç vallekulaya oturunca yukarı sürükle ya da KALDIR kullan."
    scope_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    scope_hint.add_theme_font_size_override("font_size", 11)
    scope_hint.add_theme_color_override("font_color", Color("#9eb5c0"))
    scope_box.add_child(scope_hint)
    var lift_row := HBoxContainer.new()
    lift_row.add_theme_constant_override("separation", 5)
    scope_box.add_child(lift_row)
    lift_row.add_child(_row_button("KALDIR ▲", _on_lift_pressed.bind(0.12)))
    lift_row.add_child(_row_button("BIRAK ▼", _on_lift_pressed.bind(-0.12)))
    var angle_row := HBoxContainer.new()
    angle_row.add_theme_constant_override("separation", 5)
    scope_box.add_child(angle_row)
    angle_row.add_child(_row_button("AÇI −", _on_angle_pressed.bind(-0.04)))
    angle_row.add_child(_row_button("AÇI +", _on_angle_pressed.bind(0.04)))
    status_label = _small_label("", Color("#e6c58c"))
    scope_box.add_child(status_label)

    # Task 2/3: tube controls.
    tube_box = VBoxContainer.new()
    tube_box.add_theme_constant_override("separation", 5)
    side_col.add_child(tube_box)
    tube_box.add_child(_small_label("ENDOTRAKEAL TÜP", Color("#7eddb8")))
    var tube_hint := Label.new()
    tube_hint.text = "Tüpü gövdesinden ya da ucundan tutup sürükle. Uç yalnızca hava boşluklarında ilerler; gövde ucun izlediği yolu takip eder."
    tube_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    tube_hint.add_theme_font_size_override("font_size", 11)
    tube_hint.add_theme_color_override("font_color", Color("#9eb5c0"))
    tube_box.add_child(tube_hint)

    nudge_grid = GridContainer.new()
    nudge_grid.columns = 3
    nudge_grid.add_theme_constant_override("h_separation", 4)
    nudge_grid.add_theme_constant_override("v_separation", 4)
    side_col.add_child(nudge_grid)
    _add_spacer(nudge_grid)
    _add_nudge(nudge_grid, "▲", Vector2(0, -1))
    _add_spacer(nudge_grid)
    _add_nudge(nudge_grid, "◀", Vector2(-1, 0))
    _add_nudge(nudge_grid, "▼", Vector2(0, 1))
    _add_nudge(nudge_grid, "▶", Vector2(1, 0))

    var label_toggle := Button.new()
    label_toggle.text = "ETİKETLERİ GÖSTER / GİZLE"
    label_toggle.custom_minimum_size.y = 32
    label_toggle.clip_text = true
    label_toggle.pressed.connect(_toggle_labels)
    side_col.add_child(label_toggle)

    score_label = _small_label("TEMAS: 0  •  PUAN: 100", Color("#e6c58c"))
    side_col.add_child(score_label)
    progress_bar = ProgressBar.new()
    progress_bar.min_value = 0
    progress_bar.max_value = 4
    progress_bar.value = 0
    progress_bar.show_percentage = false
    progress_bar.custom_minimum_size.y = 8
    side_col.add_child(progress_bar)

    confirm_button = Button.new()
    confirm_button.text = "ADIMI KONTROL ET"
    confirm_button.custom_minimum_size.y = 44
    confirm_button.clip_text = true
    confirm_button.pressed.connect(_confirm_step)
    side_col.add_child(confirm_button)

    aux_button = Button.new()
    aux_button.text = "TÜPÜ GERİ ÇEK"
    aux_button.custom_minimum_size.y = 36
    aux_button.clip_text = true
    aux_button.pressed.connect(_on_aux_pressed)
    side_col.add_child(aux_button)

    rescue_button = Button.new()
    rescue_button.text = "MASKE İLE VENTİLE ET (KURTARMA)"
    rescue_button.custom_minimum_size.y = 36
    rescue_button.clip_text = true
    rescue_button.pressed.connect(_on_rescue_pressed)
    side_col.add_child(rescue_button)

    var footer := PanelContainer.new()
    footer.custom_minimum_size.y = 46
    footer.add_theme_stylebox_override("panel", _panel_style(Color("#10242e"), 10))
    outer.add_child(footer)
    feedback_label = Label.new()
    feedback_label.text = "Önce hazırlık adımlarını tamamla. Bu oyun eğitim amaçlıdır; gerçek işlem rehberi değildir."
    feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    feedback_label.add_theme_font_size_override("font_size", 11)
    feedback_label.add_theme_color_override("font_color", Color("#c5d8df"))
    footer.add_child(feedback_label)


func _small_label(value: String, color: Color) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", 11)
    label.add_theme_color_override("font_color", color)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    return label


func _row_button(caption: String, callback: Callable) -> Button:
    var b := Button.new()
    b.text = caption
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    b.custom_minimum_size.y = 34
    b.clip_text = true
    b.pressed.connect(callback)
    return b


func _add_spacer(parent: GridContainer) -> void:
    var spacer := Control.new()
    spacer.custom_minimum_size = Vector2(48, 34)
    parent.add_child(spacer)


func _add_nudge(parent: GridContainer, caption: String, direction: Vector2) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(48, 34)
    button.pressed.connect(_on_nudge_pressed.bind(direction))
    parent.add_child(button)


func _set_task(index: int) -> void:
    task_index = index
    prep_box.visible = task_index == 0
    scope_box.visible = task_index == 1
    tube_box.visible = task_index == 2 or task_index == 3
    nudge_grid.visible = task_index == 1 or task_index == 2
    aux_button.visible = task_index == 2
    status_label.text = ""
    confirm_button.disabled = false
    match task_index:
        0:
            task_title.text = "1  •  HAZIRLIK"
            task_description.text = "Preoksijenasyon ve baş pozisyonu isteğe bağlıdır ama sonucu etkiler: hazırlık yoksa SpO₂ daha hızlı düşer ve görüş sınırlı kalır. İndüksiyon zorunludur ve apne süresini başlatır."
            confirm_button.text = "LARİNGOSKOPİYE GEÇ"
            pixel_canvas.input_enabled = false
            pixel_canvas.active_tool = "scope"
        1:
            task_title.text = "2  •  LARİNGOSKOPİ"
            task_description.text = "Blade'i dilin üzerinde ilerlet, ucu vallekulaya oturt ve sapı yukarı-öne kaldır. Üst dişlere dayanma. Epiglot kalkınca glottis görünür."
            confirm_button.text = "GÖRÜŞÜ DOĞRULA"
            pixel_canvas.input_enabled = true
            pixel_canvas.active_tool = "scope"
        2:
            task_title.text = "3  •  TÜPÜ İLERLET"
            task_description.text = "Tüp ucunu glottisten geçirip kafı vokal kordların altına getir. Tüp doku içinden geçemez; arka tarafta özofagus girişi de vardır."
            confirm_button.text = "TÜP YERLEŞİMİNİ KONTROL ET"
            pixel_canvas.scope_locked = true
            pixel_canvas.tube_locked = false
            pixel_canvas.input_enabled = true
            pixel_canvas.active_tool = "tube"
        3:
            task_title.text = "4  •  DOĞRULAMA"
            task_description.text = "Kafı şişir, ambu ile ventile et ve kapnografi / göğüs hareketi ile yerleşimi doğrula."
            confirm_button.text = "KAFI ŞİŞİR"
            pixel_canvas.tube_locked = true
            pixel_canvas.input_enabled = false
        _:
            task_title.text = "EĞİTİM TAMAMLANDI"
            task_description.text = "Bu oturumun etkileşimli adımları tamamlandı."
            confirm_button.text = "SONUÇLARI KAPAT"
            confirm_button.disabled = true
    rescue_button.visible = prep_induced and not (post_step >= 2 and tube_verdict == "trachea")
    progress_bar.value = mini(task_index, 4)
    header_status.text = "GÖREV %d / 4  •  ETKİLEŞİMLİ PIXEL-ART EĞİTİM" % mini(task_index + 1, 4)
    _refresh_prep_ui()
    _update_score()


func _refresh_prep_ui() -> void:
    var done := [prep_preox, prep_position, prep_induced]
    var captions := ["1 • PREOKSİJENASYON", "2 • BAŞ POZİSYONU (SNIFFING)", "3 • İNDÜKSİYON İLAÇLARINI DOĞRULA"]
    for idx in range(prep_buttons.size()):
        var finished: bool = done[idx]
        prep_buttons[idx].text = ("✓ " if finished else "") + String(captions[idx])
        prep_buttons[idx].disabled = finished
    var p1 := "✓" if prep_preox else "–"
    var p2 := "✓" if prep_position else "–"
    var p3 := "✓" if prep_induced else "–"
    pixel_canvas.prep_status = "PREOKS %s  POZİSYON %s\nİNDÜKSİYON %s" % [p1, p2, p3]


func _on_prep_pressed(step: int) -> void:
    match step:
        0:
            if prep_preox:
                return
            prep_preox = true
            _sim_call("airway_preoxygenate")
            feedback_label.text = "Preoksijenasyon: oksijen rezervi arttı. Apne sırasında SpO₂ daha geç düşecek (süre eğitim için hızlandırıldı)."
        1:
            if prep_position:
                return
            prep_position = true
            pixel_canvas.head_positioned = true
            feedback_label.text = "Baş-boyun sniffing pozisyonunda: ağız, farenks ve larinks eksenleri hizalandı; glottik görüş tam açılabilir."
        2:
            if prep_induced:
                return
            var v: Dictionary = _read_vitals()
            if bool(v.get("ok", false)):
                var hypnosis_pct := roundi(float(v["hypnosis"]) * 100.0)
                var nmb_pct := roundi(float(v["nmb"]) * 100.0)
                if float(v["hypnosis"]) < 0.3 or float(v["nmb"]) < 0.6:
                    feedback_label.text = "İndüksiyon etkisi yetersiz: uyku %%%d (en az %%30), kas gevşemesi %%%d (en az %%60). İlaç istasyonundan şırıngaları hazırla, damar yolundan uygula ve etkinin başlamasını bekle." % [hypnosis_pct, nmb_pct]
                    return
                _sim_call("airway_ensure_apnea")
            else:
                _sim_call("airway_begin_apnea")
            prep_induced = true
            feedback_label.text = "İndüksiyon ilaçları etki ediyor: hasta uyudu ve apneik. SpO₂ süresi işliyor; gerekirse maske ile ventile et."
    rescue_button.visible = prep_induced
    _refresh_prep_ui()


func _on_station_pressed() -> void:
    drug_station_requested.emit()


func _on_lift_pressed(amount: float) -> void:
    pixel_canvas.lift_scope(amount)


func _on_angle_pressed(amount: float) -> void:
    pixel_canvas.change_scope_angle(amount)


func _on_nudge_pressed(direction: Vector2) -> void:
    pixel_canvas.nudge_tool(direction)


func _on_aux_pressed() -> void:
    if task_index == 2:
        pixel_canvas.reset_tube()
        feedback_label.text = "Tüp geri çekildi. Ucu tekrar ağız girişinden başlat."


func _on_rescue_pressed() -> void:
    if not prep_induced:
        return
    rescue_count += 1
    current_score = maxi(0, current_score - 4)
    mask_time_left = 7.0
    _sim_set_ventilation("mask")
    feedback_label.text = "Maske ile ventilasyon: SpO₂ toparlanıyor. Güvenli ama süre ve puan kaybı (−4)."
    _update_score()


func _on_scope_contact(kind: String) -> void:
    match kind:
        "teeth":
            AudioManagerScript.play_event("error")
            current_score = maxi(0, current_score - 15)
            contact_count += 1
            feedback_label.text = "HATA: Blade üst kesici dişlere dayandı / kaldıraç yapıldı. Diş travması riski (−15). Sapı dişlerden uzak tut."
        "roof":
            feedback_label.text = "Blade damağa dayandı. Elini biraz indir ya da açıyı azalt."
        "tongue":
            feedback_label.text = "Dil dokusu bu kadar bastırılamıyor. Blade'i biraz yukarı al; dili aşağı değil öne-yukarı kaldır."
    _update_score()


func _on_tube_contact(kind: String) -> void:
    if kind == "epiglottis":
        feedback_label.text = "Epiglot glottisi örtüyor; tüp larinkse giremiyor. Önce laringoskopla görüşü aç."


func _on_tool_released(tool_name: String) -> void:
    if tool_name == "scope" and task_index == 1:
        if pixel_canvas.blade_seated:
            feedback_label.text = "Blade ucu vallekulada. Şimdi sapı yukarı-öne kaldır; epiglot kalkınca glottis görünür."
        else:
            feedback_label.text = "Blade ucunu dil kökü boyunca vallekulaya (yeşil halka) getir."
    elif tool_name == "tube" and task_index == 2:
        var zone: String = pixel_canvas.tube_zone()
        if zone == "trachea":
            feedback_label.text = "Tüp ucu trakeada (%.1f cm). Hazırsan yerleşimi kontrol et." % pixel_canvas.tube_depth_cm()
        elif zone == "esophagus":
            feedback_label.text = "Tüp arka tarafta, özofagus yönünde ilerledi."
        else:
            feedback_label.text = "Tüpü glottise doğru ilerlet."


func _toggle_labels() -> void:
    pixel_canvas.show_labels = not pixel_canvas.show_labels


func _confirm_step() -> void:
    match task_index:
        0:
            if not prep_induced:
                feedback_label.text = "Önce indüksiyon adımını tamamla (3)."
                return
            var skipped := 0
            if not prep_preox:
                skipped += 1
            if not prep_position:
                skipped += 1
            if skipped > 0:
                current_score = maxi(0, current_score - 5 * skipped)
                feedback_label.text = "Hazırlık eksik geçildi (−%d). Preoksijenasyon yok: hızlı desatürasyon; pozisyon yok: görüş sınırlı." % (5 * skipped)
            else:
                feedback_label.text = "Hazırlık tamam. Laringoskopiye geç."
            _set_task(1)
        1:
            var lift := pixel_canvas.epiglottis_lift
            if lift >= 0.6:
                pixel_canvas.scope_locked = true
                feedback_label.text = "Görüş yeterli: %s. Blade sabit; tüpü ilerlet." % _view_grade_text(lift)
                _set_task(2)
            else:
                current_score = maxi(0, current_score - 5)
                if not pixel_canvas.blade_seated:
                    feedback_label.text = "Blade ucu vallekulada değil. Dil kökü boyunca ilerleterek yeşil halkaya getir."
                elif not pixel_canvas.jaw_relaxed and lift >= 0.5:
                    feedback_label.text = "Çene gevşemedi: kas gevşetici etkisi yetersiz, görüş sınırlı (%s)." % _view_grade_text(lift)
                elif not prep_position and lift >= 0.5:
                    feedback_label.text = "Pozisyon verilmediği için görüş sınırlı kaldı (%s). Hazırlık adımı eksikti." % _view_grade_text(lift)
                else:
                    feedback_label.text = "Epiglot yeterince kalkmadı (%s). Sapı yukarı-öne kaldır; dişlere dayanma." % _view_grade_text(lift)
                _update_score()
        2:
            var zone: String = pixel_canvas.tube_zone()
            var depth: float = pixel_canvas.tube_depth_cm()
            if zone == "trachea" and depth >= 20.5 and depth <= 25.5:
                tube_verdict = "trachea"
                feedback_label.text = "Tüp trakeada (%.1f cm). Şimdi doğrulama adımlarına geç." % depth
                _set_task(3)
            elif zone == "trachea":
                current_score = maxi(0, current_score - 3)
                if depth < 20.5:
                    feedback_label.text = "Uç trakeada ama kaf vokal kord seviyesinde kalabilir (%.1f cm). Biraz daha ilerlet." % depth
                else:
                    feedback_label.text = "Tüp çok derinde (%.1f cm). Biraz geri çek." % depth
                _update_score()
            elif zone == "esophagus":
                tube_verdict = "esophagus"
                feedback_label.text = "Tüp yerleşti sayıldı; yerleşimi doğrulama adımıyla sına."
                _set_task(3)
            else:
                current_score = maxi(0, current_score - 3)
                feedback_label.text = "Tüp ucu henüz glottisten geçmedi."
                _update_score()
        3:
            _confirm_verification()
        _:
            back_requested.emit()


func _confirm_verification() -> void:
    match post_step:
        0:
            cuff_inflated = true
            pixel_canvas.cuff_inflated = true
            post_step = 1
            confirm_button.text = "AMBU İLE VENTİLE ET + EtCO₂ KONTROL"
            feedback_label.text = "Kaf şişirildi. Şimdi ventile edip kapnografi ve göğüs hareketine bak."
        1:
            if tube_verdict == "trachea":
                _sim_set_ventilation("tube")
                post_step = 2
                confirm_button.text = "TÜPÜ SABİTLE VE BİTİR"
                rescue_button.visible = false
                feedback_label.text = "EtCO₂ dalga formu oluştu, göğüs iki yanlı kalkıyor, SpO₂ toparlanıyor: tüp trakeada."
            else:
                _sim_set_ventilation("esophageal")
                current_score = maxi(0, current_score - 20)
                post_step = 9
                confirm_button.text = "TÜPÜ ÇIKAR VE YENİDEN DENE"
                feedback_label.text = "EtCO₂ dalga formu YOK, SpO₂ düşmeye devam ediyor: ÖZOFAGAL ENTÜBASYON (−20). Tüpü çıkar, gerekirse maske ile ventile et ve yeniden dene."
                _update_score()
        2:
            _finish_scenario()
        9:
            post_step = 0
            cuff_inflated = false
            pixel_canvas.cuff_inflated = false
            tube_verdict = ""
            pixel_canvas.reset_tube()
            _sim_set_ventilation("none")
            feedback_label.text = "Tüp çıkarıldı. Blade hâlâ yerinde; tüpü bu kez glottise doğru yönlendir."
            _set_task(2)


func _finish_scenario() -> void:
    if tube_verdict == "trachea":
        _sim_set_ventilation("tube")    # make sure the tracheal tube is registered (manual bagging starts)
    task_complete = true
    progress_bar.value = 4
    task_index = 4
    task_title.text = "EĞİTİM TAMAMLANDI"
    task_description.text = "Etkileşimli hava yolu eğitim senaryosu tamamlandı. Sonuçlar yalnızca oyun içi geri bildirimdir."
    confirm_button.text = "SONUÇLARI KAPAT"
    confirm_button.disabled = true
    header_status.text = "SENARYO TAMAMLANDI"
    feedback_label.text = "Tüp sabitlendi. Puan: %d / 100  (kurtarma ventilasyonu: %d, diş teması: %d). Devreyi anestezi cihazına bağla." % [current_score, rescue_count, contact_count]
    completed.emit(true, current_score)


func _update_score() -> void:
    score_label.text = "TEMAS: %d  •  PUAN: %d" % [contact_count, current_score]
    progress_bar.value = mini(task_index, 4)


func _on_back_pressed() -> void:
    back_requested.emit()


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
