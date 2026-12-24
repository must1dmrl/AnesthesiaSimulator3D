extends Control

# Anesthesia Simulator 3D - Airway Lab v3.0 (True 3D Laryngoscopy, LMA & 3-Point Stethoscope Auscultation)
# Supports two modes via `airway_mode`:
#   * "intubation": Preparation -> 3D Direct Laryngoscopy -> 3D ETT Placement & Cuff -> 3-Point Auscultation & EtCO2
#   * "lma":        Preparation -> 3D LMA Insertion & Cuff -> 3-Point Auscultation & EtCO2
# Uses Blender-built Assets/Models/Airway_Larynx_3D.glb with real-time dynamic laryngoscope LED lighting,
# moving tongue & epiglottis, Cormack-Lehane grading, tracheal vs. esophageal ETT placement, and synthesized lung sounds.

const AudioManagerScript = preload("res://Core/AudioManager.gd")
const MODEL_AIRWAY_3D := "res://Assets/Models/Airway_Larynx_3D.glb"

signal completed(success: bool, score: int)
signal back_requested
signal drug_station_requested

# Assigned by Main.gd before entering tree.
var sim_manager: Node = null
var airway_mode: String = "intubation"   # "intubation" | "lma"
var guided_hints: bool = true

# UI references
var header_status: Label
var vitals_label: Label
var grade_label: Label
var callout_label: Label
var task_title: Label
var task_description: Label
var feedback_label: Label
var progress_bar: ProgressBar
var confirm_button: Button
var aux_button: Button
var rescue_button: Button
var cam_pov_btn: Button
var cam_side_btn: Button

var prep_box: VBoxContainer
var scope_box: VBoxContainer
var tube_box: VBoxContainer
var lma_box: VBoxContainer
var ausc_box: VBoxContainer
var prep_buttons: Array[Button] = []

var scope_adv_slider: HSlider
var scope_lift_slider: HSlider
var scope_tilt_slider: HSlider
var scope_readout: Label

var tube_adv_slider: HSlider
var tube_aim_slider: HSlider
var tube_cuff_btn: Button
var tube_readout: Label

var lma_adv_slider: HSlider
var lma_cuff_btn: Button
var lma_readout: Label

var ausc_right_btn: Button
var ausc_left_btn: Button
var ausc_stomach_btn: Button
var ausc_result_label: Label
var capno_strip: CapnoStrip

# 3D Viewport nodes
var viewport_3d: SubViewport
var cam_pov: Camera3D
var cam_side: Camera3D
var airway_root: Node3D
var tongue_pivot: Node3D
var epi_pivot: Node3D
var scope_pivot: Node3D
var scope_spot: SpotLight3D
var scope_omni: OmniLight3D
var ett_pivot: Node3D
var ett_cuff: Node3D
var lma_pivot: Node3D
var lma_cuff: Node3D

# Procedure state
var task_index := 0
var current_score := 100
var teeth_hits := 0
var task_complete := false
var prep_preox := false
var prep_position := false
var prep_induced := false

var scope_advance := 0.0        # 0..1
var scope_lift := 0.0           # 0..1
var scope_tilt := 0.0           # -1..1 (negative = levering back on upper incisors!)
var blade_seated := false
var epiglottis_open := 0.0      # 0..1

var tube_advance := 0.0         # 0..1
var tube_aim := 0.15            # -1 (posterior/esophagus) .. +1 (anterior/trachea)
var cuff_inflated := false
var tube_verdict := ""          # "trachea" | "esophageal" | "lma" | ""

var lma_advance := 0.0          # 0..1
var lma_cuff_inflated := false

var ausc_checked := {"right": false, "left": false, "stomach": false}
var mask_time_left := 0.0
var elapsed_airway_sec := 0.0
var vitals_timer := 0.0
var warned_85 := false
var warned_70 := false
var teeth_cooldown := 0.0
var active_cam_mode := "pov"    # "pov" | "side"
var drag_active := false
var last_drag_pos := Vector2.ZERO


# Compact live capnogram waveform strip shown during auscultation/confirmation.
class CapnoStrip extends Control:
    var etco2_value := 0.0
    var active_vent := false
    var t_clock := 0.0

    func _process(delta: float) -> void:
        t_clock += delta
        queue_redraw()

    func _draw() -> void:
        draw_rect(Rect2(Vector2.ZERO, size), Color("#040b10"))
        draw_rect(Rect2(Vector2.ZERO, size), Color("#1f4552"), false, 1.5)
        var mid_y := size.y * 0.82
        draw_line(Vector2(6, mid_y), Vector2(size.x - 6, mid_y), Color(0.2, 0.35, 0.4, 0.45), 1.0)
        var pts := PackedVector2Array()
        var steps := 96
        for i in range(steps):
            var u := float(i) / float(steps - 1)
            var x := 8.0 + u * (size.x - 16.0)
            var v := 0.0
            if active_vent and etco2_value > 8.0:
                var phase := fposmod(t_clock * 0.42 + u * 2.2, 1.0)
                if phase >= 0.12 and phase < 0.20:
                    v = (phase - 0.12) / 0.08
                elif phase >= 0.20 and phase < 0.62:
                    v = 0.92 + 0.10 * ((phase - 0.20) / 0.42)
                elif phase >= 0.62 and phase < 0.70:
                    v = 1.02 * (1.0 - (phase - 0.62) / 0.08)
            var y := mid_y - v * (size.y * 0.64) * clampf(etco2_value / 42.0, 0.0, 1.1)
            pts.append(Vector2(x, y))
        var col := Color("#f5d15b") if (active_vent and etco2_value > 10.0) else Color("#ff6b6b")
        if pts.size() >= 2:
            draw_polyline(pts, col, 2.5, true)
        var lbl := "EtCO₂: %d mmHg — Düzenli kapnografi dalgası ✓" % roundi(etco2_value) if (active_vent and etco2_value > 10.0) else "EtCO₂: 0 mmHg — Kapnografi dalgası YOK!"
        draw_string(ThemeDB.fallback_font, Vector2(10, 16), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col)


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _build_ui()
    _build_3d_scene()
    if sim_manager != null and sim_manager.has_method("airway_reset"):
        sim_manager.call("airway_reset")
    _check_existing_drugs()
    _enter_task(0)


func _build_ui() -> void:
    var root_box := VBoxContainer.new()
    root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root_box.add_theme_constant_override("separation", 8)
    add_child(root_box)

    # Top bar
    var top_bar := HBoxContainer.new()
    top_bar.add_theme_constant_override("separation", 10)
    root_box.add_child(top_bar)

    header_status = _make_label(
        "3D LMA YERLEŞTİRME & DOĞRULAMA" if airway_mode == "lma" else "3D LARİNGOSKOPİ, ENTÜBASYON & OSKÜLTASYON",
        16, Color("#5bf0b5"))
    header_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top_bar.add_child(header_status)

    vitals_label = _make_label("SpO₂ 98%  •  HR 78  •  EtCO₂ 36", 15, Color("#8ceec2"))
    top_bar.add_child(vitals_label)

    var back_btn := Button.new()
    back_btn.text = "GERİ"
    back_btn.custom_minimum_size = Vector2(96, 36)
    back_btn.focus_mode = Control.FOCUS_NONE
    back_btn.pressed.connect(func(): back_requested.emit())
    top_bar.add_child(back_btn)

    progress_bar = ProgressBar.new()
    progress_bar.min_value = 0.0
    progress_bar.max_value = 100.0
    progress_bar.custom_minimum_size.y = 14
    progress_bar.show_percentage = false
    root_box.add_child(progress_bar)

    # Main split: Left = 3D viewport (+ camera toggle + Cormack-Lehane badge), Right = Controls
    var main_row := HBoxContainer.new()
    main_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
    main_row.add_theme_constant_override("separation", 12)
    root_box.add_child(main_row)

    # Left column: 3D view frame
    var left_panel := _make_panel(Color("#07131a"))
    left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    left_panel.size_flags_stretch_ratio = 1.45
    main_row.add_child(left_panel)

    var left_col := VBoxContainer.new()
    left_col.add_theme_constant_override("separation", 6)
    left_panel.add_child(left_col)

    var cam_bar := HBoxContainer.new()
    cam_bar.add_theme_constant_override("separation", 8)
    left_col.add_child(cam_bar)

    cam_pov_btn = _make_button("🎥 Laringoskop Bakışı (3D)", _set_camera_mode.bind("pov"), 34.0)
    cam_pov_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cam_bar.add_child(cam_pov_btn)

    cam_side_btn = _make_button("📐 Yan Anatomik Kesit (3D)", _set_camera_mode.bind("side"), 34.0)
    cam_side_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cam_bar.add_child(cam_side_btn)

    grade_label = _make_label("Görüş: Hazırlık", 13, Color("#ffd166"))
    grade_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    grade_label.custom_minimum_size.x = 185
    cam_bar.add_child(grade_label)

    # 3D SubViewport Container (supports touch/mouse drag for gentle scope/tube adjustment)
    var vp_holder := Control.new()
    vp_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
    vp_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    vp_holder.custom_minimum_size = Vector2(460, 290)
    vp_holder.mouse_filter = Control.MOUSE_FILTER_STOP
    vp_holder.gui_input.connect(_on_viewport_gui_input)
    left_col.add_child(vp_holder)

    var vp_container := SubViewportContainer.new()
    vp_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    vp_container.stretch = true
    vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
    vp_holder.add_child(vp_container)

    viewport_3d = SubViewport.new()
    viewport_3d.name = "AirwayViewport3D"
    viewport_3d.size = Vector2i(760, 480)
    viewport_3d.own_world_3d = true
    viewport_3d.msaa_3d = Viewport.MSAA_2X
    viewport_3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    vp_container.add_child(viewport_3d)

    callout_label = _make_label("", 12, Color("#cde8ee"))
    callout_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    left_col.add_child(callout_label)

    # Right column: Task instructions & controls
    var right_panel := _make_panel(Color("#0b1c26"))
    right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right_panel.size_flags_stretch_ratio = 1.0
    right_panel.custom_minimum_size.x = 340
    main_row.add_child(right_panel)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    right_panel.add_child(scroll)

    var rcol := VBoxContainer.new()
    rcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    rcol.add_theme_constant_override("separation", 8)
    scroll.add_child(rcol)

    task_title = _make_label("", 17, Color("#eaf5f7"))
    rcol.add_child(task_title)

    task_description = _make_label("", 13, Color("#b8ced6"))
    task_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    rcol.add_child(task_description)

    rcol.add_child(HSeparator.new())

    # --- Prep Box ---
    prep_box = VBoxContainer.new()
    prep_box.add_theme_constant_override("separation", 7)
    rcol.add_child(prep_box)

    var p1 := _make_button("1. Preoksijenasyon (%100 O₂ ver)", _on_prep_preox, 42.0)
    var p2 := _make_button("2. Koklama Pozisyonu (Baş-Boyun Ekstansiyonu)", _on_prep_position, 42.0)
    var p3_text := "3. İndüksiyon (İlaç İstasyonunu Aç)" if airway_mode == "lma" else "3. İndüksiyon & Kas Gevşetici (İlaç İstasyonu)"
    var p3 := _make_button(p3_text, _on_prep_drugs, 42.0)
    var p4 := _make_button("↳ Hızlı Eğitim İndüksiyonu (İlaç hazır değilse)", _on_prep_quick_induce, 36.0)
    prep_buttons = [p1, p2, p3, p4]
    for b in prep_buttons:
        prep_box.add_child(b)

    # --- 3D Laryngoscopy Box ---
    scope_box = VBoxContainer.new()
    scope_box.add_theme_constant_override("separation", 7)
    rcol.add_child(scope_box)

    scope_box.add_child(_make_label("Laringoskop İlerletme (Ağız → Vallekula)", 13, Color("#8ceec2")))
    scope_adv_slider = _make_slider(0.0, 1.0, 0.01, 0.0, _on_scope_slider)
    scope_box.add_child(scope_adv_slider)

    scope_box.add_child(_make_label("Yukarı-İleri Kaldırma (Epiglotu Kaldır)", 13, Color("#8ceec2")))
    scope_lift_slider = _make_slider(0.0, 1.0, 0.01, 0.0, _on_scope_slider)
    scope_box.add_child(scope_lift_slider)

    scope_box.add_child(_make_label("Sap Açısı (Geriye Kaldıraç Yapma!)", 12, Color("#f2c86b")))
    scope_tilt_slider = _make_slider(-1.0, 1.0, 0.02, 0.15, _on_scope_slider)
    scope_box.add_child(scope_tilt_slider)

    scope_readout = _make_label("", 12, Color("#d4e6ec"))
    scope_readout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    scope_box.add_child(scope_readout)

    # --- 3D ETT Placement Box ---
    tube_box = VBoxContainer.new()
    tube_box.add_theme_constant_override("separation", 7)
    rcol.add_child(tube_box)

    tube_box.add_child(_make_label("Tüp Hedef Yönü (Özofagus ◀ ━━ ▶ Trakea / Vokal Kordlar)", 13, Color("#8ceec2")))
    tube_aim_slider = _make_slider(-1.0, 1.0, 0.02, 0.10, _on_tube_slider)
    tube_box.add_child(tube_aim_slider)

    tube_box.add_child(_make_label("Endotrakeal Tüpü İlerlet", 13, Color("#8ceec2")))
    tube_adv_slider = _make_slider(0.0, 1.0, 0.01, 0.0, _on_tube_slider)
    tube_box.add_child(tube_adv_slider)

    tube_cuff_btn = _make_button("Kafı Şişir (5–8 mL hava)", _on_inflate_cuff, 42.0)
    tube_cuff_btn.disabled = true
    tube_box.add_child(tube_cuff_btn)

    tube_readout = _make_label("", 12, Color("#d4e6ec"))
    tube_readout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    tube_box.add_child(tube_readout)

    # --- 3D LMA Placement Box (Case 4) ---
    lma_box = VBoxContainer.new()
    lma_box.add_theme_constant_override("separation", 8)
    rcol.add_child(lma_box)

    lma_box.add_child(_make_label("LMA'yı Sert Damak Boyunca Hipofarenkse İlerlet", 13, Color("#8ceec2")))
    lma_adv_slider = _make_slider(0.0, 1.0, 0.01, 0.0, _on_lma_slider)
    lma_box.add_child(lma_adv_slider)

    lma_cuff_btn = _make_button("LMA Kafını Şişir (Glottis Üzerine Oturt)", _on_inflate_lma_cuff, 44.0)
    lma_cuff_btn.disabled = true
    lma_box.add_child(lma_cuff_btn)

    lma_readout = _make_label("", 12, Color("#d4e6ec"))
    lma_readout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    lma_box.add_child(lma_readout)

    # --- 3-Point Stethoscope Auscultation & Capnography Box ---
    ausc_box = VBoxContainer.new()
    ausc_box.add_theme_constant_override("separation", 7)
    rcol.add_child(ausc_box)

    ausc_box.add_child(_make_label("🩺 3 NOKTA STETOSKOP OSKÜLTASYONU", 13, Color("#5bf0b5")))
    var lung_row := HBoxContainer.new()
    lung_row.add_theme_constant_override("separation", 8)
    ausc_box.add_child(lung_row)

    ausc_right_btn = _make_button("🩺 Sağ Akciğer", _on_auscultate.bind("right"), 44.0)
    ausc_right_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    lung_row.add_child(ausc_right_btn)

    ausc_left_btn = _make_button("🩺 Sol Akciğer", _on_auscultate.bind("left"), 44.0)
    ausc_left_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    lung_row.add_child(ausc_left_btn)

    ausc_stomach_btn = _make_button("🩺 Epigastrium (Mide)", _on_auscultate.bind("stomach"), 42.0)
    ausc_box.add_child(ausc_stomach_btn)

    capno_strip = CapnoStrip.new()
    capno_strip.custom_minimum_size = Vector2(280, 68)
    ausc_box.add_child(capno_strip)

    ausc_result_label = _make_label("Her üç bölgeye dokunarak solunum seslerini ve kapnografiyi doğrula.", 12, Color("#d8eaef"))
    ausc_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    ausc_box.add_child(ausc_result_label)

    # Feedback & primary action buttons
    feedback_label = _make_label("", 13, Color("#ffd166"))
    feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    rcol.add_child(feedback_label)

    confirm_button = _make_button("DEVAM ET", _on_confirm_pressed, 46.0)
    rcol.add_child(confirm_button)

    aux_button = _make_button("Tüpü Çek & Tekrar Dene", _on_aux_pressed, 40.0)
    aux_button.visible = false
    rcol.add_child(aux_button)

    rescue_button = _make_button("🫁 Balon-Maske ile Oksijenle (SpO₂ Kurtar)", _on_rescue_mask, 38.0)
    rescue_button.visible = false
    rcol.add_child(rescue_button)


func _build_3d_scene() -> void:
    var world_root := Node3D.new()
    world_root.name = "Airway3DWorld"
    viewport_3d.add_child(world_root)

    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("#12090d")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#f0b5bc")
    env.ambient_light_energy = 0.42
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_exposure = 1.05
    var we := WorldEnvironment.new()
    we.environment = env
    world_root.add_child(we)

    # Soft external fill so side cutaway is bright & readable
    var dir_light := DirectionalLight3D.new()
    dir_light.rotation_degrees = Vector3(-28.0, 52.0, 0.0)
    dir_light.light_color = Color("#fff2ee")
    dir_light.light_energy = 0.85
    world_root.add_child(dir_light)

    # Load Blender anatomical 3D airway model
    if ResourceLoader.exists(MODEL_AIRWAY_3D):
        var res = load(MODEL_AIRWAY_3D)
        if res is PackedScene:
            airway_root = (res as PackedScene).instantiate() as Node3D
            airway_root.name = "AirwayLarynxModel"
            world_root.add_child(airway_root)

    if airway_root != null:
        tongue_pivot = airway_root.find_child("Tongue_Pivot", true, false) as Node3D
        epi_pivot = airway_root.find_child("Epiglottis_Pivot", true, false) as Node3D
        scope_pivot = airway_root.find_child("Laryngoscope_3D_Pivot", true, false) as Node3D
        ett_pivot = airway_root.find_child("ETT_3D_Pivot", true, false) as Node3D
        ett_cuff = airway_root.find_child("ETT_Cuff_Mesh", true, false) as Node3D
        lma_pivot = airway_root.find_child("LMA_3D_Pivot", true, false) as Node3D
        lma_cuff = airway_root.find_child("LMA_Cuff_Mesh", true, false) as Node3D

        # Mount real dynamic LED lights on the Macintosh blade!
        if scope_pivot != null:
            scope_spot = SpotLight3D.new()
            scope_spot.name = "BladeLED_Spot"
            scope_spot.position = Vector3(-0.04, 0.05, 0.94)
            scope_spot.rotation_degrees = Vector3(4.0, 180.0, 0.0)   # shine along +Z toward glottis
            scope_spot.light_color = Color("#fff8e8")
            scope_spot.light_energy = 1.65
            scope_spot.spot_range = 2.6
            scope_spot.spot_angle = 44.0
            scope_spot.spot_attenuation = 0.85
            scope_pivot.add_child(scope_spot)

            scope_omni = OmniLight3D.new()
            scope_omni.name = "BladeLED_Fill"
            scope_omni.position = Vector3(0.0, 0.04, 1.02)
            scope_omni.light_color = Color("#ffeed8")
            scope_omni.light_energy = 0.45
            scope_omni.omni_range = 1.4
            scope_pivot.add_child(scope_omni)

    # Camera 1: Direct Laryngoscopy POV (looking from oral opening straight down +Z at epiglottis & vocal cords!)
    cam_pov = Camera3D.new()
    cam_pov.name = "LaryngoscopyPOVCam"
    cam_pov.fov = 52.0
    cam_pov.near = 0.03
    cam_pov.position = Vector3(0.0, 0.05, -0.35)
    world_root.add_child(cam_pov)
    cam_pov.look_at(Vector3(0.0, 0.01, 1.62), Vector3.UP)

    # Camera 2: Lateral 3D Cutaway (looking from +X into the open sagittal cutaway!)
    cam_side = Camera3D.new()
    cam_side.name = "SideCutawayCam"
    cam_side.fov = 42.0
    cam_side.near = 0.05
    cam_side.position = Vector3(2.85, 0.14, 0.98)
    world_root.add_child(cam_side)
    cam_side.look_at(Vector3(0.0, 0.02, 1.05), Vector3.UP)

    _set_camera_mode("side" if airway_mode == "lma" else "pov")
    _update_3d_poses()


func _set_camera_mode(mode_name: String) -> void:
    active_cam_mode = mode_name
    if cam_pov != null and cam_side != null:
        cam_pov.current = (mode_name == "pov")
        cam_side.current = (mode_name == "side")
    if airway_root != null:
        var rwall := airway_root.find_child("Pharynx_RightWall", true, false) as Node3D
        if rwall != null:
            rwall.visible = (mode_name == "pov")
    if cam_pov_btn != null and cam_side_btn != null:
        cam_pov_btn.modulate = Color("#7cf5c4") if mode_name == "pov" else Color(0.8, 0.85, 0.88)
        cam_side_btn.modulate = Color("#7cf5c4") if mode_name == "side" else Color(0.8, 0.85, 0.88)


func _on_viewport_gui_input(event: InputEvent) -> void:
    # Touch / mouse drag on 3D view directly drives active instrument sliders!
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        drag_active = event.pressed
        last_drag_pos = event.position
    elif event is InputEventScreenTouch:
        drag_active = event.pressed
        last_drag_pos = event.position
    elif (event is InputEventMouseMotion or event is InputEventScreenDrag) and drag_active:
        var delta: Vector2 = event.position - last_drag_pos
        last_drag_pos = event.position
        if airway_mode == "intubation":
            if task_index == 1:
                scope_adv_slider.value = clampf(scope_adv_slider.value + delta.x * 0.003, 0.0, 1.0)
                scope_lift_slider.value = clampf(scope_lift_slider.value - delta.y * 0.0035, 0.0, 1.0)
            elif task_index == 2 and not cuff_inflated:
                tube_adv_slider.value = clampf(tube_adv_slider.value + delta.x * 0.003, 0.0, 1.0)
                tube_aim_slider.value = clampf(tube_aim_slider.value - delta.y * 0.004, -1.0, 1.0)
        elif airway_mode == "lma" and task_index == 1 and not lma_cuff_inflated:
            lma_adv_slider.value = clampf(lma_adv_slider.value + delta.x * 0.003, 0.0, 1.0)


func _update_3d_poses() -> void:
    if airway_root == null:
        return
    # Slight head/neck sniffing alignment tilts the model smoothly when positioned
    var target_pitch := deg_to_rad(-8.0) if prep_position else deg_to_rad(5.0)
    airway_root.rotation.x = target_pitch

    var show_scope := (airway_mode == "intubation") and (task_index == 1 or task_index == 2)
    var show_ett := (airway_mode == "intubation") and (task_index >= 2)
    var show_lma := (airway_mode == "lma") and (task_index >= 1)

    if scope_pivot != null:
        scope_pivot.visible = show_scope
        # Advance z from -0.85 (mouth entry) to +0.02 (blade tip at vallecula z=1.18..1.25)
        var sz := lerpf(-0.92, 0.04, scope_advance)
        var sy := -0.02 + scope_lift * 0.22
        var tilt_rad := deg_to_rad(scope_tilt * 18.0)
        scope_pivot.position = Vector3(0.0, sy, sz)
        scope_pivot.rotation = Vector3(tilt_rad, 0.0, 0.0)
        if scope_spot != null:
            scope_spot.visible = show_scope
        if scope_omni != null:
            scope_omni.visible = show_scope

    # Blade seated in vallecula when advanced enough & not levering backward onto teeth
    blade_seated = (scope_advance >= 0.72 and scope_advance <= 1.0 and scope_tilt > -0.35)
    var lift_eff := scope_lift if blade_seated else scope_lift * 0.28
    if prep_position:
        lift_eff = minf(1.0, lift_eff * 1.08)
    epiglottis_open = clampf(lift_eff, 0.0, 1.0)

    if tongue_pivot != null:
        var tongue_y := 0.14 + scope_advance * 0.06 + epiglottis_open * 0.14
        tongue_pivot.position = Vector3(0.0, tongue_y, 0.55)

    if epi_pivot != null:
        # Rotate epiglottis upward (+Y) around X axis to expose pearly-white vocal cords!
        # Wait: in Godot space, +Z is forward and +Y is up -> negative X rotation lifts +Z tips UPWARD (+Y)!
        var open_deg := -46.0 * epiglottis_open
        if airway_mode == "lma" and lma_advance > 0.55:
            open_deg = -14.0
        epi_pivot.rotation = Vector3(deg_to_rad(open_deg), 0.0, 0.0)

    # Dynamic POV camera subtly moves slightly closer as blade opens the line of sight
    if cam_pov != null:
        var cam_z := lerpf(-0.35, 0.36, scope_advance * 0.85) if airway_mode == "intubation" else -0.25
        var cam_y := lerpf(0.04, 0.10, epiglottis_open)
        cam_pov.position = Vector3(0.0, cam_y, cam_z)
        cam_pov.look_at(Vector3(0.0, 0.02, 1.62), Vector3.UP)

    if ett_pivot != null:
        ett_pivot.visible = show_ett
        var tx := lerpf(0.16, 0.0, clampf(tube_advance * 1.4, 0.0, 1.0))
        var tz := lerpf(0.18, 2.02, tube_advance)
        # If epiglottis is not lifted sufficiently, tube deflects posteriorly toward esophagus (-Y)!
        var target_y := 0.03 if (tube_aim >= 0.18 and epiglottis_open >= 0.52) else -0.20
        var ty := lerpf(0.02, target_y, smoothstep(0.35, 0.82, tube_advance))
        ett_pivot.position = Vector3(tx, ty, tz)
        ett_pivot.rotation = Vector3(deg_to_rad(clampf(-tube_aim * 10.0, -12.0, 12.0)), 0.0, 0.0)
        if ett_cuff != null:
            var cs := 2.05 if cuff_inflated else 1.0
            ett_cuff.scale = Vector3(cs, 1.05 if cuff_inflated else 1.0, cs)

    if lma_pivot != null:
        lma_pivot.visible = show_lma
        var lz := lerpf(0.10, 1.56, lma_advance)
        var ly := lerpf(0.04, -0.05, smoothstep(0.25, 0.90, lma_advance))
        lma_pivot.position = Vector3(0.0, ly, lz)
        lma_pivot.rotation = Vector3(deg_to_rad(lerpf(12.0, -4.0, lma_advance)), 0.0, 0.0)
        if lma_cuff != null:
            var ls := 1.24 if lma_cuff_inflated else 1.0
            lma_cuff.scale = Vector3(ls, ls, ls)


func _check_existing_drugs() -> void:
    if sim_manager == null or sim_manager.get("patient") == null:
        return
    var p = sim_manager.patient
    var has_hyp := float(p.drug_hypnosis) >= 0.35 or float(p.anesthetic_depth) >= 0.4
    var has_nmb := float(p.drug_nmb) >= 0.45 or float(p.neuromuscular_effect) >= 0.5
    if airway_mode == "lma":
        prep_induced = has_hyp
    else:
        prep_induced = has_hyp and has_nmb


func _enter_task(index: int) -> void:
    task_index = index
    prep_box.visible = false
    scope_box.visible = false
    tube_box.visible = false
    lma_box.visible = false
    ausc_box.visible = false
    aux_button.visible = false
    rescue_button.visible = (index >= 1 and not task_complete)

    if airway_mode == "lma":
        _enter_lma_task(index)
    else:
        _enter_intubation_task(index)
    _update_3d_poses()
    _refresh_hints_and_labels()


func _enter_intubation_task(index: int) -> void:
    progress_bar.value = float(index) * 25.0
    match index:
        0:
            prep_box.visible = true
            task_title.text = "1 / 4  •  İNDÜKSİYON HAZIRLIĞI"
            task_description.text = "Preoksijenasyon yap, hastayı koklama pozisyonuna al ve indüksiyon + kas gevşetici uygulandığını doğrula."
            confirm_button.text = "3D LARİNGOSKOPİYE GEÇ"
            _refresh_prep_buttons()
        1:
            scope_box.visible = true
            task_title.text = "2 / 4  •  3D DOĞRUDAN LARİNGOSKOPİ"
            task_description.text = "Macintosh blade'i vallekulaya kadar ilerlet ve sap doğrultusunda yukarı kaldırarak epiglotu aç, vokal kordları gör."
            confirm_button.text = "VOKAL KORDLARI GÖRDÜM → TÜP YERLEŞTİR"
            _set_camera_mode("pov")
            _on_scope_slider(0.0)
        2:
            tube_box.visible = true
            task_title.text = "3 / 4  •  3D ENDOTRAKEAL TÜP (ETT)"
            task_description.text = "Tüpü bembeyaz vokal kordlar arasından trakeaya ilerlet ve kafı şişir (özofagusa kaymamasına dikkat et)."
            confirm_button.text = "OSKÜLTASYON & KAPNOGRAFİ DOĞRULAMASI"
            confirm_button.disabled = true
            _on_tube_slider(0.0)
        3:
            ausc_box.visible = true
            task_title.text = "4 / 4  •  STETOSKOP OSKÜLTASYONU & EtCO₂"
            task_description.text = "Sağ akciğer, sol akciğer ve mideyi dinle; düzenli kapnografi dalgasını görerek tüpün trakeada olduğunu doğrula."
            ausc_checked = {"right": false, "left": false, "stomach": false}
            _reset_ausc_buttons()
            confirm_button.text = "HAVAYOLUNU ONAYLA VE TAMAMLA"
            confirm_button.disabled = true
            aux_button.visible = (tube_verdict == "esophageal")
            if tube_verdict == "trachea":
                capno_strip.active_vent = true
                capno_strip.etco2_value = 36.0
                if sim_manager != null:
                    sim_manager.call("airway_set_ventilation", "tube")
            else:
                capno_strip.active_vent = false
                capno_strip.etco2_value = 0.0
                if sim_manager != null:
                    sim_manager.call("airway_set_ventilation", "esophageal")


func _enter_lma_task(index: int) -> void:
    progress_bar.value = float(index) * 33.3
    match index:
        0:
            prep_box.visible = true
            task_title.text = "1 / 3  •  LMA HAZIRLIĞI"
            task_description.text = "LMA (Laringeal Maske) için preoksijenasyon, koklama pozisyonu ve yeterli hipnoz (Propofol) yeterlidir; rutin kas gevşetici gerekmez."
            confirm_button.text = "3D LMA YERLEŞTİRMEYE GEÇ"
            _refresh_prep_buttons()
        1:
            lma_box.visible = true
            task_title.text = "2 / 3  •  3D LMA YERLEŞTİRME"
            task_description.text = "LMA'yı sert damak boyunca hipofarenkse ilerletip glottis üzerine oturt ve kafı şişir."
            confirm_button.text = "OSKÜLTASYON & KAPNOGRAFİ DOĞRULAMASI"
            confirm_button.disabled = true
            _set_camera_mode("side")
            _on_lma_slider(0.0)
        2:
            ausc_box.visible = true
            task_title.text = "3 / 3  •  STETOSKOP OSKÜLTASYONU & EtCO₂"
            task_description.text = "İki akciğerde eşit solunum sesi ve düzenli kapnografi dalgası ile LMA yerleşimini doğrula."
            tube_verdict = "lma"
            ausc_checked = {"right": false, "left": false, "stomach": false}
            _reset_ausc_buttons()
            capno_strip.active_vent = true
            capno_strip.etco2_value = 35.0
            if sim_manager != null:
                sim_manager.call("airway_set_ventilation", "lma")
            confirm_button.text = "LMA YERLEŞİMİNİ ONAYLA VE TAMAMLA"
            confirm_button.disabled = true


func _refresh_prep_buttons() -> void:
    _check_existing_drugs()
    prep_buttons[0].text = ("✓ " if prep_preox else "○ ") + "1. Preoksijenasyon (%100 O₂)"
    prep_buttons[1].text = ("✓ " if prep_position else "○ ") + "2. Koklama Pozisyonu (Ekstansiyon)"
    var d_lbl := "3. Uyutucu İndüksiyon (Propofol)" if airway_mode == "lma" else "3. İndüksiyon + Kas Gevşetici"
    prep_buttons[2].text = ("✓ " if prep_induced else "○ ") + d_lbl
    prep_buttons[3].visible = not prep_induced
    confirm_button.disabled = not (prep_preox and prep_position and prep_induced)


func _on_prep_preox() -> void:
    AudioManagerScript.play_event("click")
    prep_preox = true
    if sim_manager != null and sim_manager.has_method("airway_preoxygenate"):
        sim_manager.call("airway_preoxygenate")
    feedback_label.text = "Preoksijenasyon tamamlandı: oksijen rezervi artırıldı."
    _refresh_prep_buttons()


func _on_prep_position() -> void:
    AudioManagerScript.play_event("click")
    prep_position = true
    feedback_label.text = "Koklama pozisyonu verildi: oral-faringeal-laringeal eksenler hizalandı."
    _update_3d_poses()
    _refresh_prep_buttons()


func _on_prep_drugs() -> void:
    AudioManagerScript.play_event("click")
    drug_station_requested.emit()


func _on_prep_quick_induce() -> void:
    AudioManagerScript.play_event("inject")
    prep_induced = true
    if sim_manager != null and sim_manager.get("patient") != null:
        var p = sim_manager.patient
        p.anesthetic_depth = maxf(float(p.anesthetic_depth), 0.65)
        if airway_mode == "intubation":
            p.neuromuscular_effect = maxf(float(p.neuromuscular_effect), 0.92)
    feedback_label.text = "Eğitim indüksiyonu tamamlandı (gerçek vakada İlaç İstasyonu'ndan doz hesabı yapabilirsin)."
    _refresh_prep_buttons()


func _on_scope_slider(_v: float) -> void:
    scope_advance = scope_adv_slider.value
    scope_lift = scope_lift_slider.value
    scope_tilt = scope_tilt_slider.value
    _update_3d_poses()

    if scope_advance > 0.25 and scope_tilt < -0.35 and teeth_cooldown <= 0.0:
        teeth_hits += 1
        current_score = maxi(40, current_score - 8)
        teeth_cooldown = 1.6
        AudioManagerScript.play_event("thud")
        feedback_label.text = "⚠ Üst kesici dişlere kaldıraç baskısı! Blade'i geriye yaslama, sap doğrultusunda yukarı kaldır."
    elif blade_seated and epiglottis_open >= 0.65:
        feedback_label.text = "✓ Mükemmel görüş (Cormack-Lehane Grade I): Vokal kordlar ve trakeal halkalar net görünüyor!"
    elif blade_seated and epiglottis_open >= 0.35:
        feedback_label.text = "Vallekuladasın (Grade II) — biraz daha yukarı kaldırarak kordları tamamen aç."
    elif scope_advance >= 0.72:
        feedback_label.text = "Blade ucu vallekulaya ulaştı — şimdi 'Yukarı-İleri Kaldırma' ile epiglotu kaldır."
    else:
        feedback_label.text = "Blade'i dil üzerinden nazikçe vallekulaya ilerlet."

    var cl := "CL Grade I ✓" if (blade_seated and epiglottis_open >= 0.65) else (
        "CL Grade II" if (blade_seated and epiglottis_open >= 0.35) else "CL Grade III"
    )
    grade_label.text = "Görüş: " + cl
    scope_readout.text = "Derinlik: %d%%   •   Kaldırma: %d%%   •   %s" % [
        roundi(scope_advance * 100.0), roundi(scope_lift * 100.0), cl
    ]
    confirm_button.disabled = not (blade_seated and epiglottis_open >= 0.55)
    _refresh_hints_and_labels()


func _on_tube_slider(_v: float) -> void:
    if cuff_inflated:
        return
    tube_advance = tube_adv_slider.value
    tube_aim = tube_aim_slider.value
    _update_3d_poses()

    var aimed_trachea := (tube_aim >= 0.18 and epiglottis_open >= 0.52)
    if tube_advance >= 0.80:
        tube_cuff_btn.disabled = false
        if aimed_trachea:
            tube_readout.text = "Tüp ucu vokal kordları geçti (~21 cm derinlik). Kafı şişirebilirsin."
            feedback_label.text = "Tüp trakeal eksende ilerliyor — şimdi kafı şişir ve oskültasyonla doğrula."
        else:
            tube_readout.text = "Tüp ucu arka hatta (özofagus tarafına) ilerledi! Yine de kafı şişirip dinleyebilir veya yönü yukarı çekebilirsin."
            feedback_label.text = "⚠ Tüp arka tarafa kayıyor — hedef yönünü Trakea (sağa) çek."
    else:
        tube_cuff_btn.disabled = true
        tube_readout.text = "Tüp ilerleme: %d%%  •  Hedef: %s" % [
            roundi(tube_advance * 100.0), "Trakea (vokal kordlar)" if aimed_trachea else "Arka / Özofagus"
        ]


func _on_inflate_cuff() -> void:
    AudioManagerScript.play_event("pop")
    cuff_inflated = true
    tube_adv_slider.editable = false
    tube_aim_slider.editable = false
    tube_cuff_btn.disabled = true
    tube_cuff_btn.text = "✓ Kaf Şişirildi"
    var aimed_trachea := (tube_aim >= 0.18 and epiglottis_open >= 0.52)
    tube_verdict = "trachea" if aimed_trachea else "esophageal"
    _update_3d_poses()
    confirm_button.disabled = false
    feedback_label.text = "Kaf şişirildi! Şimdi stetoskop ile 3 noktayı dinleyip EtCO₂ dalgasını doğrula."


func _on_lma_slider(_v: float) -> void:
    if lma_cuff_inflated:
        return
    lma_advance = lma_adv_slider.value
    _update_3d_poses()
    if lma_advance >= 0.82:
        lma_cuff_btn.disabled = false
        lma_readout.text = "LMA hipofarenkse oturdu (direnç hissedildi). Şimdi kafı şişir."
        feedback_label.text = "✓ LMA doğru derinlikte — kafı şişirerek sızdırmazlık sağla."
    else:
        lma_cuff_btn.disabled = true
        lma_readout.text = "LMA ilerleme: %d%%" % roundi(lma_advance * 100.0)


func _on_inflate_lma_cuff() -> void:
    AudioManagerScript.play_event("pop")
    lma_cuff_inflated = true
    lma_adv_slider.editable = false
    lma_cuff_btn.disabled = true
    lma_cuff_btn.text = "✓ LMA Kafı Şişirildi"
    _update_3d_poses()
    confirm_button.disabled = false
    feedback_label.text = "LMA yerleşti! Şimdi stetoskop ile akciğerleri dinle ve kapnografiyi doğrula."


func _reset_ausc_buttons() -> void:
    ausc_right_btn.text = "🩺 Sağ Akciğer"
    ausc_left_btn.text = "🩺 Sol Akciğer"
    ausc_stomach_btn.text = "🩺 Epigastrium (Mide)"
    ausc_result_label.text = "Sağ akciğer, sol akciğer ve mideye dokunarak solunum seslerini dinle."


func _on_auscultate(site: String) -> void:
    ausc_checked[site] = true
    var is_good := (tube_verdict == "trachea" or tube_verdict == "lma")
    if site == "right":
        if is_good:
            AudioManagerScript.play_event("lung_normal")
            ausc_right_btn.text = "✓ Sağ Akciğer (Net ses)"
            ausc_result_label.text = "Sağ akciğerde temiz, eşit veziküler solunum sesi duyuldu."
        else:
            AudioManagerScript.play_event("lung_absent")
            ausc_right_btn.text = "✕ Sağ Akciğer (Ses yok)"
            ausc_result_label.text = "⚠ Sağ akciğerde solunum sesi alınamıyor!"
    elif site == "left":
        if is_good:
            AudioManagerScript.play_event("lung_normal")
            ausc_left_btn.text = "✓ Sol Akciğer (Net ses)"
            ausc_result_label.text = "Sol akciğerde temiz, eşit veziküler solunum sesi duyuldu."
        else:
            AudioManagerScript.play_event("lung_absent")
            ausc_left_btn.text = "✕ Sol Akciğer (Ses yok)"
            ausc_result_label.text = "⚠ Sol akciğerde solunum sesi alınamıyor!"
    elif site == "stomach":
        if is_good:
            AudioManagerScript.play_event("lung_absent")
            ausc_stomach_btn.text = "✓ Mide (Hava sesi yok)"
            ausc_result_label.text = "Epigastriumda hava giriş sesi yok — özofageal yerleştirme dışlandı ✓"
        else:
            AudioManagerScript.play_event("lung_stomach")
            ausc_stomach_btn.text = "⚠ Mide (GURULTU!)"
            ausc_result_label.text = "⚠ EPİGASTRİUMDA GURULTU SESİ + EtCO₂ = 0! Tüp özofagusta — hemen tüpü çekip tekrar dene!"

    var all_done := bool(ausc_checked["right"]) and bool(ausc_checked["left"]) and bool(ausc_checked["stomach"])
    if all_done and is_good:
        confirm_button.disabled = false
        feedback_label.text = "✓ 3 nokta oskültasyon + düzenli kapnografi ile havayolu doğrulandı!"
        if sim_manager != null and sim_manager.get("patient") != null:
            sim_manager.patient.auscultation_done = true
            sim_manager.patient.auscultation_result = "Bilateral eşit solunum sesi, mide sesi yok, EtCO₂ düzenli"
    elif not is_good:
        confirm_button.disabled = true
        aux_button.visible = true
        aux_button.text = "Tüpü Çek & Tekrar Entübe Et"


func _on_confirm_pressed() -> void:
    AudioManagerScript.play_event("click")
    if airway_mode == "lma":
        if task_index == 0:
            if sim_manager != null and sim_manager.has_method("airway_ensure_apnea"):
                sim_manager.call("airway_ensure_apnea")
            _enter_task(1)
        elif task_index == 1:
            _enter_task(2)
        elif task_index == 2:
            _finish_lab(true)
        return

    match task_index:
        0:
            if sim_manager != null and sim_manager.has_method("airway_ensure_apnea"):
                sim_manager.call("airway_ensure_apnea")
            _enter_task(1)
        1:
            _enter_task(2)
        2:
            _enter_task(3)
        3:
            if tube_verdict == "trachea":
                _finish_lab(true)


func _on_aux_pressed() -> void:
    # Pull esophageal tube and retry cleanly!
    AudioManagerScript.play_event("click")
    cuff_inflated = false
    tube_verdict = ""
    tube_adv_slider.editable = true
    tube_aim_slider.editable = true
    tube_adv_slider.value = 0.0
    tube_aim_slider.value = 0.45
    tube_cuff_btn.text = "Kafı Şişir (5–8 mL hava)"
    tube_cuff_btn.disabled = true
    if sim_manager != null:
        sim_manager.call("airway_set_ventilation", "none")
    feedback_label.text = "Özofageal tüp çıkarıldı. Vokal kordları görerek trakeaya yeniden ilerlet."
    _enter_task(2)


func _on_rescue_mask() -> void:
    AudioManagerScript.play_event("breath")
    mask_time_left = 7.0
    if sim_manager != null:
        sim_manager.call("airway_set_ventilation", "mask")
    feedback_label.text = "Balon-maske (BVM) ile oksijenleniyor — SpO₂ hızla yükseliyor."


func _finish_lab(success: bool) -> void:
    task_complete = true
    progress_bar.value = 100.0
    if sim_manager != null and sim_manager.get("patient") != null:
        sim_manager.patient.intubation_seconds = elapsed_airway_sec
    completed.emit(success, current_score)


func _refresh_hints_and_labels() -> void:
    if not guided_hints:
        callout_label.text = "3D Görünüm — Sürükleyerek veya sağdaki kaydırıcılarla kontrol edebilirsin."
        return
    if airway_mode == "lma":
        callout_label.text = "İpucu: LMA'yı %85+ ilerletip hipofarenkse oturt, kafı şişir ve 3 noktadan oskültasyonla doğrula."
    else:
        match task_index:
            0:
                callout_label.text = "İpucu: 3 hazırlık adımını tamamla (Preoksijenasyon, Koklama Pozisyonu, İndüksiyon)."
            1:
                callout_label.text = "İpucu: Blade'i %80 ilerlet → Vallekulaya oturt → Yukarı Kaldır (%70+) → Bembeyaz V-şekilli vokal kordları gör."
            2:
                callout_label.text = "İpucu: Hedefi sağa (Trakea) tut, tüpü %85+ ilerletip vokal kordlardan geçir ve kafı şişir."
            3:
                callout_label.text = "İpucu: Sağ akciğer, sol akciğer ve epigastriuma dokunarak solunum seslerini ve sarı EtCO₂ dalgasını doğrula."


func _process(delta: float) -> void:
    if teeth_cooldown > 0.0:
        teeth_cooldown -= delta
    if task_index >= 1 and not task_complete:
        elapsed_airway_sec += delta
    if mask_time_left > 0.0:
        mask_time_left -= delta
        if mask_time_left <= 0.0 and sim_manager != null and tube_verdict == "":
            sim_manager.call("airway_set_ventilation", "none")

    vitals_timer -= delta
    if vitals_timer <= 0.0:
        vitals_timer = 0.25
        _refresh_vitals()
        if task_index == 0:
            _refresh_prep_buttons()


func _refresh_vitals() -> void:
    if sim_manager == null or sim_manager.get("patient") == null:
        return
    var v: Dictionary = sim_manager.patient.get_monitor_values()
    var spo2 := int(v.get("spo2", 98))
    var hr := int(v.get("hr", 78))
    var etco2 := int(v.get("etco2", 0))
    vitals_label.text = "SpO₂ %d%%   •   HR %d   •   EtCO₂ %d" % [spo2, hr, etco2]
    if spo2 < 85:
        vitals_label.add_theme_color_override("font_color", Color("#ff6b6b"))
        if not warned_85:
            warned_85 = true
            feedback_label.text = "⚠ SpO₂ %85'in altına düştü! Balon-maske ile kurtarma ventilasyonu düşünebilirsin."
    elif spo2 < 92:
        vitals_label.add_theme_color_override("font_color", Color("#ffd166"))
    else:
        vitals_label.add_theme_color_override("font_color", Color("#8ceec2"))
    if spo2 < 70 and not warned_70:
        warned_70 = true
        current_score = maxi(40, current_score - 10)


# --- UI helpers ---
func _make_label(txt: String, sz: int, col: Color) -> Label:
    var l := Label.new()
    l.text = txt
    l.add_theme_font_size_override("font_size", sz)
    l.add_theme_color_override("font_color", col)
    return l


func _make_button(txt: String, cb: Callable, h: float) -> Button:
    var b := Button.new()
    b.text = txt
    b.custom_minimum_size.y = h
    b.focus_mode = Control.FOCUS_NONE
    b.pressed.connect(cb)
    return b


func _make_slider(min_v: float, max_v: float, step_v: float, val: float, cb: Callable) -> HSlider:
    var s := HSlider.new()
    s.min_value = min_v
    s.max_value = max_v
    s.step = step_v
    s.value = val
    s.custom_minimum_size.y = 32
    s.value_changed.connect(cb)
    return s


func _make_panel(bg: Color) -> PanelContainer:
    var p := PanelContainer.new()
    var st := StyleBoxFlat.new()
    st.bg_color = bg
    st.border_color = Color("#1e4452")
    st.set_border_width_all(1)
    st.set_corner_radius_all(10)
    st.content_margin_left = 10
    st.content_margin_right = 10
    st.content_margin_top = 8
    st.content_margin_bottom = 8
    p.add_theme_stylebox_override("panel", st)
    return p
