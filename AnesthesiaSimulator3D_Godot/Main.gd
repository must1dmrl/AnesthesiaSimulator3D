extends Node3D

const SimulationManagerScript = preload("res://Core/SimulationManager.gd")
const AirwayTrainingLabScript = preload("res://Simulation/AirwayTrainingLab.gd")
const UltrasoundBlockLabScript = preload("res://Simulation/UltrasoundBlockLab.gd")
const GameSettingsScript = preload("res://Core/GameSettings.gd")
const GameSessionScript = preload("res://Core/GameSession.gd")
const CaseDataScript = preload("res://Core/CaseData.gd")
const CaseFileOverlayScript = preload("res://UI/CaseFileOverlay.gd")
const SpinalLabScript = preload("res://Simulation/SpinalLab.gd")
const DrugStationScript = preload("res://UI/DrugStation.gd")
const VentilatorPanelScript = preload("res://UI/VentilatorPanel.gd")
const EmergencePanelScript = preload("res://UI/EmergencePanel.gd")
const MonitorFullscreenScript = preload("res://UI/MonitorFullscreenOverlay.gd")
const CaseSummaryScript = preload("res://UI/CaseSummaryOverlay.gd")
const AudioManagerScript = preload("res://Core/AudioManager.gd")
const PreopPanelScript = preload("res://UI/PreopPanel.gd")
const GuideOverlayScript = preload("res://UI/GuideOverlay.gd")
const ChecklistOverlayScript = preload("res://UI/ChecklistOverlay.gd")
const DrugDataScript = preload("res://Core/DrugData.gd")
const MODEL_MED_CABINET := "res://Assets/Models/Medication_Tray_Cabinet_opt.glb"

const STAGES := [
    {"title":"PREOPERATİF DEĞERLENDİRME","body":"Hasta ameliyathaneye alındı. Kimlik, öykü, alerji ve başlangıç bulgularını değerlendir.","button":"Değerlendirmeyi tamamla"},
    {"title":"SPİNAL ANESTEZİ","body":"Spinal uygulama sonrası blok seviyesi değerlendiriliyor. Eğitim senaryosunda blok cerrahi için yetersiz.","button":"Blok seviyesini değerlendir"},
    {"title":"GENEL ANESTEZİYE GEÇİŞ","body":"Blok yetersiz. Hava yolu ekipmanlarını al ve indüksiyon ilaçlarını hazırla.","button":"Genel anestezi planını onayla"},
    {"title":"3D HAVA YOLU YÖNETİMİ","body":"Hasta üzerinden 3D laringoskopi-entübasyon ve 3 nokta oskültasyonu yap, ardından ventilatöre bağla.","button":"Hava yolu kontrolünü tamamla"},
    {"title":"İNTRAOPERATİF TAKİP","body":"Anestezi idamesini (sevofluran) sağla ve hasta monitöründeki değişiklikleri değerlendir.","button":"Uyandırma aşamasına geç"},
    {"title":"UYANDIRMA VE EKSTÜBASYON","body":"Cerrahi tamamlandı. Gazı kapat, kas gevşemesini geri çevir (TOF ≥ %90) ve güvenle ekstübe et.","button":"Uyandırma & Ekstübasyonu Aç"}
]

const SPINAL_STAGES := [
    {"title": "PREOPERATİF DEĞERLENDİRME", "body": "Hasta spinal anestezi için hazırlanıyor. Kimlik, alerji, pıhtılaşma sonuçları ve sırt muayenesini kontrol et.", "button": "Değerlendirmeyi tamamla"},
    {"title": "SPİNAL ANESTEZİ UYGULAMASI", "body": "Hastayı oturt ve öne eğ, seviyeyi seç, cildi antiseptikle hazırla ve iğneyi subaraknoid boşluğa ulaştır (hasta → spinal uygulamayı başlat).", "button": "Blok takibine geç"},
    {"title": "BLOK TAKİBİ", "body": "Blok seviyesini soğuk testiyle değerlendir ve hemodinamiği izle (hipotansiyonda IV sıvı / vazopresör).", "button": "Operasyon sonuna geç"},
    {"title": "OPERASYON SONU", "body": "Operasyon tamamlandı. Klinik özeti incele.", "button": "Vaka özetini aç"},
]

const GA_STAGES := [
    {"title": "PREOPERATİF DEĞERLENDİRME", "body": "Laparoskopik kolesistektomi için hasta ameliyathanede. Dosya, hava yolu ve ekipman kontrolünü tamamla.", "button": "Değerlendirmeyi tamamla"},
    {"title": "İNDÜKSİYON HAZIRLIĞI", "body": "Laringoskop ve ETT'yi al; ilaç dolabından uyutucu ajan ve kas gevşetici şırıngalarını hazırla.", "button": "İndüksiyon hazırlığını onayla"},
    {"title": "3D ENTÜBASYON & OSKÜLTASYON", "body": "Hasta üzerinden 3D laringoskopi-entübasyon ve 3 nokta stetoskop oskültasyonunu tamamla, ventilatörü başlat.", "button": "İntraoperatif idameye geç"},
    {"title": "İNTRAOPERATİF İDAME", "body": "Sevofluran ile anestezi derinliğini koru ve canlı monitörü kontrol et.", "button": "Uyandırma aşamasına geç"},
    {"title": "UYANDIRMA VE EKSTÜBASYON", "body": "Cerrahi bitti. Gazı kes, NMB geri çevir (Sugammadeks/Neostigmin) ve güvenle ekstübe et.", "button": "Uyandırma & Ekstübasyonu Aç"},
]

const LMA_STAGES := [
    {"title": "PREOPERATİF DEĞERLENDİRME", "body": "Kısa elektif diz artroskopisi için LMA planlandı. Dosya, uygunluk ve ekipman kontrolünü tamamla.", "button": "Değerlendirmeyi tamamla"},
    {"title": "İNDÜKSİYON HAZIRLIĞI (LMA)", "body": "İlaç dolabından uyutucu ajan (Propofol) hazırla. LMA için rutin kas gevşetici gerekmez.", "button": "LMA yerleştirme aşamasına geç"},
    {"title": "3D LMA YERLEŞTİRME & DOĞRULAMA", "body": "Hasta üzerinden 3D LMA yerleştir, 3 nokta oskültasyonla doğrula ve ventilatöre bağla (Ppeak <20 cmH₂O).", "button": "İntraoperatif takibe geç"},
    {"title": "İNTRAOPERATİF TAKİP", "body": "Sevofluran idamesini sürdür ve hasta monitörünü kontrol et.", "button": "Uyandırma aşamasına geç"},
    {"title": "LMA ÇIKARILMASI VE UYANMA", "body": "Girişim bitti. Anestezi gazını kapat, %100 O₂ ver ve LMA'yı güvenle çıkar.", "button": "Uyandırma & LMA Çıkarmayı Aç"},
]

const USG_STAGES := [
    {"title": "PREOPERATİF DEĞERLENDİRME", "body": "USG eşliğinde femoral sinir bloğu planlandı. Dosya, NAVEL bilgisi ve ekipman kontrolünü tamamla.", "button": "Değerlendirmeyi tamamla"},
    {"title": "USG FEMORAL SİNİR BLOĞU", "body": "İlaç dolabından Bupivakain %0,25 hazırla; USG cihazına veya hastaya dokunarak canlı USG bloğunu uygula.", "button": "Blok & monitör takibine geç"},
    {"title": "BLOK VE HEMODİNAMİ TAKİBİ", "body": "Anterior uyluk/diz duyu kontrolünü yap ve LAST güvenliği açısından monitörü incele.", "button": "Operasyon sonuna geç"},
    {"title": "VAKA SONU", "body": "USG periferik sinir bloğu tamamlandı. Klinik özeti incele.", "button": "Vaka özetini aç"},
]
var stage_index := 0
var camera_pivot: Node3D
var camera: Camera3D
var hud: CanvasLayer
var stage_label: Label
var body_label: Label
var action_button: Button
var status_label: Label
var selected_label: Label
var hr_label: Label
var spo2_label: Label
var bp_label: Label
var etco2_label: Label
var rr_label: Label
var temperature_label: Label
var simulation_manager
var dragging := false
var last_touch := Vector2.ZERO
var orbit_yaw := 0.0
var orbit_pitch := -0.20
var camera_distance := 8.5
var selected_object := ""
var monitor_mesh: MeshInstance3D
var ecg_line: MeshInstance3D
var time_passed := 0.0

# First-person character controller
var player: CharacterBody3D
var joystick_base: Panel
var joystick_knob: Panel
var joystick_vector := Vector2.ZERO
var has_joystick_touch := false
var joystick_touch_id := -1
var has_look_touch := false
var look_touch_id := -1
var look_last := Vector2.ZERO
var look_start := Vector2.ZERO
var look_moved := false
var look_sensitivity := 0.004
var mouse_left_down := false
var mouse_left_start := Vector2.ZERO
var touch_device_active := false
var last_touch_msec := -10000
var game_quality := 1
var guided_hints := true
var hints_toggle_btn: Button
# Scenario progress flags: used to gate the stage button and procedures.
var case_id := "case_001"
var stages: Array = STAGES
var spinal_done := false
var usg_block_done := false
var usg_final_score := 0
var extubation_done := false
var prepared_syringes: Array = []
var drug_choices: Dictionary = {}
var drug_locked: Dictionary = {}
var drug_station: Control
var vent_panel: Control
var preop_panel: Control
var emergence_panel: Control
var monitor_overlay: Control
var summary_overlay: Control
var usg_overlay: Control
var guide_overlay: Control
var checklist_overlay: Control
var pause_menu_overlay: Control
var _overlay_top_z := 120
var _pause_scale_buttons: Array[Button] = []
var preop_state: Dictionary = {"airway": {}, "equipment": {}, "wrong": 0}
var screen_viewports: Array = []
var screen_timer := 0.0
var audio: Node
var awareness_events := 0
var awareness_reported := false
var spinal_final_score := 0
var spinal_overlay: Control
var patient_file_opened := false
var block_assessed := false
var monitor_inspected := false
var airway_final_score := 0
var file_overlay: Control
var debug_collisions := false
var menu_confirm_until := 0.0
var move_speed := 2.35
var move_acceleration := 9.0
var gravity_strength := 18.0
var camera_pitch := -0.04
var interaction_range := 2.7
var interaction_panel: PanelContainer
var interaction_title: Label
var interaction_description: Label
var inventory_label: Label
var inventory_items: Array[String] = []
var airway_checklist_done := false
var held_item_root: Node3D
var held_item_name := ""
var equipment_screen: Control
var equipment_screen_title: Label
var equipment_screen_description: Label
var equipment_screen_status: Label
var equipment_screen_object := ""
var patient_workspace_inventory_open := false
var patient_check_states: Array[bool] = [false, false, false]
var patient_check_buttons: Array[Button] = []
var patient_check_status_label: Label
var patient_checklist_row: HBoxContainer
var patient_inventory_row: HBoxContainer
var induction_overlay: Control
var induction_body: VBoxContainer
var induction_status_label: Label
var induction_stage := 0
var airway_score := 0
var airway_path_correct := false
var equipment_preview_viewport: SubViewport
# ---- Imported GLB models (Assets/Models). Scales map real-world metres to the stylised room.
const MODEL_PATIENT := "res://Assets/Models/Patient_AdultMale_opt.glb"
const MODEL_WORKSTATION := "res://Assets/Models/Anesthesia_Workstation_opt.glb"
const MODEL_MONITOR := "res://Assets/Models/Patient_Monitor_opt.glb"
const MonitorScreenScript := preload("res://Simulation/MonitorScreen.gd")
const MODEL_DIR := "res://Assets/Models/"
const MODEL_ROOM_SHELL := MODEL_DIR + "Operating_Room_Shell_opt.glb"
const MODEL_TABLE := MODEL_DIR + "Operating_Table_opt.glb"
const MODEL_LIGHT := MODEL_DIR + "Double_Operating_Light_opt.glb"
const MODEL_TROLLEY := MODEL_DIR + "Medication_Trolley_opt.glb"
const MODEL_MAYO := MODEL_DIR + "Mayo_Stand_opt.glb"
const MODEL_IV := MODEL_DIR + "IV_Stand_Bag_opt.glb"
const MODEL_SUCTION := MODEL_DIR + "Suction_Device_opt.glb"
const MODEL_GAS := MODEL_DIR + "Wall_Gas_Outlets_opt.glb"
const MODEL_CYLINDER := MODEL_DIR + "Oxygen_Cylinder_opt.glb"
const MODEL_LARYNGOSCOPE := MODEL_DIR + "Laryngoscope_Macintosh_opt.glb"
const MODEL_ETT := MODEL_DIR + "Endotracheal_Tube_Cuffed_opt.glb"
const MODEL_BVM := MODEL_DIR + "BVM_Ambu_Bag_Mask_opt.glb"
const MODEL_FACE_MASK := MODEL_DIR + "Anesthesia_Face_Mask_opt.glb"
const MODEL_CIRCUIT := MODEL_DIR + "Breathing_Circuit_Y_Piece_opt.glb"
const MODEL_VIAL := MODEL_DIR + "Medication_Vial_opt.glb"
const MODEL_AMPOULE := MODEL_DIR + "Medication_Ampoule_opt.glb"
const MODEL_SYRINGE := MODEL_DIR + "Syringe_10mL_Scalable_opt.glb"
const MODEL_IV_CANNULA := MODEL_DIR + "IV_Cannula_Extension_3Way_opt.glb"
const MODEL_USG_CART := MODEL_DIR + "USG_Cart_opt.glb"
const MODEL_ANESTHESIOLOGIST_STOOL := MODEL_DIR + "Anesthesiologist_Stool_opt.glb"
var third_person_stool := false
var camera_rig: Node3D
var anesth_stool_model: Node3D
var anesth_head_node: Node3D
var stool_wheels_node: Node3D
var stool_roll_phase := 0.0
var camera_view_btn: Button
const TABLE_MODEL_SCALE := 1.3
const TABLE_PAD_TOP_Y := 1.15           # pad top is 1.20; the model's back is 5 cm above its lowest point (pelvis), so rest it 5 cm lower
const TABLE_HEAD_TOP_X := -1.38
const PATIENT_MODEL_SCALE := 1.0
const WORKSTATION_MODEL_SCALE := 1.4
const MONITOR_MODEL_SCALE := 3.0
const TABLE_TOP_Y := 1.10
const PATIENT_HEAD_TOP_X := -1.62

var models_loaded := false
var table_model_installed := false
var table_top_y := 1.10
var patient_head_top_x := -1.62
var patient_model: Node3D
var thorax_node: MeshInstance3D
var thorax_center := Vector3.ZERO
var bellows_top_cap: MeshInstance3D
var bellows_ribs: Array[MeshInstance3D] = []
var bellows_rib_frac: Array[float] = []
var monitor_screen_node: Control
var vent_screen_node: Control
var monitor_screen_material: StandardMaterial3D
var vent_screen_material: StandardMaterial3D
var monitor_hr_3d: Label3D
var monitor_spo2_3d: Label3D
var monitor_bp_3d: Label3D
var monitor_etco2_3d: Label3D
var ecg_bars: Array[MeshInstance3D] = []
var capno_bars: Array[MeshInstance3D] = []
var monitor_hr_value := 78.0
var monitor_rr_value := 14.0
var monitor_etco2_value := 36.0
var patient_chest: MeshInstance3D
var patient_tube_node: Node3D

func _ready() -> void:
    case_id = GameSessionScript.current_case_id
    match case_id:
        "case_002":
            stages = SPINAL_STAGES
        "case_003":
            stages = GA_STAGES
        "case_004":
            stages = LMA_STAGES
        "case_005":
            stages = USG_STAGES
        _:
            stages = STAGES
    var user_settings: Dictionary = GameSettingsScript.load_settings()
    GameSettingsScript.apply_settings(user_settings, get_viewport())
    look_sensitivity *= float(user_settings.get("look_sensitivity", 1.0))
    game_quality = int(user_settings.get("quality", 1))
    debug_collisions = bool(user_settings.get("debug_collisions", false))
    guided_hints = bool(user_settings.get("guided_hints", true))
    simulation_manager = SimulationManagerScript.new()
    simulation_manager.name = "SimulationManager"
    add_child(simulation_manager)
    simulation_manager.set_patient_weight(float(CaseDataScript.get_case(case_id).get("weight_kg", 80.0)))
    simulation_manager.set_patient_height(float(CaseDataScript.get_case(case_id).get("height_cm", 176.0)))
    audio = AudioManagerScript.new()
    audio.name = "AudioManager"
    add_child(audio)
    audio.call("start_monitoring")
    simulation_manager.monitor_updated.connect(_on_monitor_updated)
    simulation_manager.simulation_event.connect(_on_simulation_event)
    _setup_lighting_and_environment()
    _build_room()
    _build_patient()
    _build_equipment()
    _install_models()
    _build_drug_objects()
    _build_hud()
    call_deferred("_prebuild_overlays")
    _build_case_file_overlay()
    _build_case_file_object()
    if debug_collisions:
        _set_debug_collisions(true)
    _build_camera()
    _update_stage()
    if not bool(user_settings.get("onboarding_seen", false)):
        user_settings["onboarding_seen"] = true
        GameSettingsScript.save_settings(user_settings)
        call_deferred("_open_welcome_guide")

func _setup_lighting_and_environment() -> void:
    # Clinical IBL reflection sky + ACES tonemapping gives brushed steel, glass and epoxy floor natural highlights.
    var world_env := WorldEnvironment.new()
    world_env.name = "OperatingRoomEnvironment"
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color("#eef6f8")
    sky_mat.sky_horizon_color = Color("#c3d6de")
    sky_mat.ground_horizon_color = Color("#7d949f")
    sky_mat.ground_bottom_color = Color("#3b4f59")
    sky_mat.sun_angle_max = 30.0
    sky.sky_material = sky_mat
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_sky_contribution = 0.65
    env.ambient_light_energy = 0.34
    env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_exposure = 0.82
    env.glow_enabled = true
    env.glow_intensity = 0.28
    env.glow_bloom = 0.05
    env.glow_hdr_threshold = 1.65
    world_env.environment = env
    add_child(world_env)

    # Primary surgical overhead spotlight directly under the operating light heads.
    var surgical_spot := SpotLight3D.new()
    surgical_spot.name = "SurgicalTableSpotLight"
    surgical_spot.position = Vector3(0.0, 4.35, -0.45)
    surgical_spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
    surgical_spot.light_color = Color("#f8fcff")
    surgical_spot.light_energy = 2.6
    surgical_spot.spot_range = 7.5
    surgical_spot.spot_angle = 52.0
    surgical_spot.spot_attenuation = 0.7
    surgical_spot.shadow_enabled = true
    surgical_spot.shadow_bias = 0.03
    surgical_spot.shadow_blur = 2.0
    add_child(surgical_spot)

    # Cool clinical ceiling LED fill lights (left workstation side and right monitor/door side).
    var fill_left := OmniLight3D.new()
    fill_left.name = "OperatingRoomFillLeft"
    fill_left.position = Vector3(-3.3, 4.75, 0.6)
    fill_left.light_color = Color("#e6f4ff")
    fill_left.light_energy = 0.65
    fill_left.omni_range = 11.5
    fill_left.omni_attenuation = 0.85
    add_child(fill_left)

    var fill_right := OmniLight3D.new()
    fill_right.name = "OperatingRoomFillRight"
    fill_right.position = Vector3(3.3, 4.75, -0.6)
    fill_right.light_color = Color("#eaf6ff")
    fill_right.light_energy = 0.65
    fill_right.omni_range = 11.5
    fill_right.omni_attenuation = 0.85
    add_child(fill_right)

    # Soft front fill so equipment faces towards the player stay legible without harsh black shadows.
    var fill_front := OmniLight3D.new()
    fill_front.name = "OperatingRoomFillFront"
    fill_front.position = Vector3(0.0, 3.6, 3.8)
    fill_front.light_color = Color("#dceef7")
    fill_front.light_energy = 0.42
    fill_front.omni_range = 10.0
    add_child(fill_front)

func _physics_process(delta: float) -> void:
    _process_movement(delta)

func _process(delta: float) -> void:
    time_passed += delta
    _update_interaction_focus()
    if ecg_line:
        ecg_line.rotation.z = 0.0
    _animate_monitor_traces()
    _animate_breathing()
    _animate_bellows()
    _update_screen_viewports(delta)

func _check_awareness() -> void:
    if simulation_manager == null:
        return
    var flagged := bool(simulation_manager.patient.awareness_flag)
    if flagged and not awareness_reported:
        awareness_reported = true
        awareness_events += 1
        if selected_label:
            selected_label.text = "UYARI: farkındalık riski! Hasta felçli ama yeterince uyutulmamış (sevofluran aç veya uyutucu ver)."
    elif not flagged:
        awareness_reported = false

func _on_monitor_updated(values: Dictionary) -> void:
    _check_awareness()
    if audio != null:
        audio.call("update_vitals", values)
        var vent_rate := 0.0
        if simulation_manager != null and bool(simulation_manager.patient.machine_ventilating()):
            vent_rate = float(simulation_manager.patient.vent_rr)
        audio.call("set_ventilation", vent_rate)
    if not is_instance_valid(hr_label):
        return
    hr_label.text = "HR  %d" % values.hr
    spo2_label.text = "SpO₂  %d%%" % values.spo2
    bp_label.text = "NIBP  %d/%d" % [values.systolic, values.diastolic]
    etco2_label.text = "EtCO₂  %d" % values.etco2
    if is_instance_valid(rr_label):
        rr_label.text = "RR  %d" % values.rr
    if is_instance_valid(temperature_label):
        temperature_label.text = "T  %.1f°C" % values.temperature
    _push_screen_values(values)
    monitor_hr_value = float(values.hr)
    monitor_rr_value = float(values.rr)
    monitor_etco2_value = float(values.etco2)
    if is_instance_valid(monitor_hr_3d):
        monitor_hr_3d.text = "HR %d" % values.hr
    if is_instance_valid(monitor_spo2_3d):
        monitor_spo2_3d.text = "SpO₂ %d%%" % values.spo2
        monitor_spo2_3d.modulate = Color("#ff7a6a") if values.spo2 < 90 else Color("#63c9ff")
    if is_instance_valid(monitor_bp_3d):
        monitor_bp_3d.text = "NIBP %d/%d" % [values.systolic, values.diastolic]
    if is_instance_valid(monitor_etco2_3d):
        monitor_etco2_3d.text = "EtCO₂ %d" % values.etco2
    var unstable: bool = values.spo2 < 92 or values.systolic < 90 or values.hr > 120 or values.hr < 50 or values.etco2 > 55
    status_label.text = "FİZYOLOJİK UYARI" if unstable else ("VAKA DEVAM EDİYOR" if stage_index > 0 else "EĞİTİM MODU")
    status_label.add_theme_color_override("font_color", Color("#ff8b78") if unstable else Color("#63e6aa"))

func _unhandled_key_input(event: InputEvent) -> void:
    if not (event is InputEventKey) or not event.pressed or event.echo:
        return
    var key_ev := event as InputEventKey
    if key_ev.keycode == KEY_F9:
        debug_collisions = not debug_collisions
        _set_debug_collisions(debug_collisions)
    elif key_ev.keycode == KEY_F11 or (key_ev.meta_pressed and key_ev.keycode == KEY_F):
        var mode := DisplayServer.window_get_mode()
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mode == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
    elif not _any_overlay_open() and (interaction_panel == null or not interaction_panel.visible):
        if key_ev.keycode == KEY_V:
            _toggle_camera_view_mode()
        elif key_ev.keycode == KEY_E:
            _pick_object(get_viewport().get_visible_rect().size * 0.5)
        elif key_ev.keycode == KEY_M:
            _open_monitor_fullscreen()
        elif key_ev.keycode == KEY_G:
            _open_checklist()

# Draws every collision box (blue = solid, orange = interaction area) for finding invisible walls.
func _set_debug_collisions(enabled: bool) -> void:
    for old in find_children("DebugBox", "MeshInstance3D", true, false):
        old.queue_free()
    if not enabled:
        return
    for node in find_children("*", "CollisionShape3D", true, false):
        var shape_node := node as CollisionShape3D
        if shape_node == null or not (shape_node.shape is BoxShape3D):
            continue
        var mesh := BoxMesh.new()
        mesh.size = (shape_node.shape as BoxShape3D).size
        var debug_box := MeshInstance3D.new()
        debug_box.name = "DebugBox"
        debug_box.mesh = mesh
        var material := StandardMaterial3D.new()
        material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        material.cull_mode = BaseMaterial3D.CULL_DISABLED
        material.albedo_color = Color(1.0, 0.55, 0.15, 0.22) if shape_node.get_parent() is Area3D else Color(0.2, 0.55, 1.0, 0.22)
        debug_box.material_override = material
        shape_node.add_child(debug_box)

func _bring_overlay_to_front(overlay: Control) -> void:
    if overlay == null or not is_instance_valid(overlay) or hud == null:
        return
    if overlay.get_parent() == hud:
        hud.move_child(overlay, hud.get_child_count() - 1)
    _overlay_top_z += 1
    overlay.z_index = _overlay_top_z
    overlay.mouse_filter = Control.MOUSE_FILTER_STOP

func _on_menu_pressed(_button: Button = null) -> void:
    AudioManagerScript.play_event("click")
    _open_pause_menu()

func _open_pause_menu() -> void:
    if pause_menu_overlay == null or not is_instance_valid(pause_menu_overlay):
        _build_pause_menu()
    _refresh_pause_menu_ui()
    pause_menu_overlay.visible = true
    _bring_overlay_to_front(pause_menu_overlay)

func _build_pause_menu() -> void:
    pause_menu_overlay = Control.new()
    pause_menu_overlay.name = "InGamePauseMenu"
    pause_menu_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    pause_menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    pause_menu_overlay.visible = false
    hud.add_child(pause_menu_overlay)

    var scrim := ColorRect.new()
    scrim.color = Color(0.01, 0.025, 0.04, 0.78)
    scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    scrim.mouse_filter = Control.MOUSE_FILTER_STOP
    pause_menu_overlay.add_child(scrim)

    var card := PanelContainer.new()
    card.anchor_left = 0.14
    card.anchor_right = 0.86
    card.anchor_top = 0.06
    card.anchor_bottom = 0.94
    var st := StyleBoxFlat.new()
    st.bg_color = Color(0.03, 0.065, 0.09, 0.98)
    st.border_color = Color("#4cf0b0")
    st.set_border_width_all(2)
    st.set_corner_radius_all(16)
    st.content_margin_left = 20
    st.content_margin_right = 20
    st.content_margin_top = 16
    st.content_margin_bottom = 16
    card.add_theme_stylebox_override("panel", st)
    pause_menu_overlay.add_child(card)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    card.add_child(scroll)

    var col := VBoxContainer.new()
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    col.add_theme_constant_override("separation", 10)
    scroll.add_child(col)

    var head := HBoxContainer.new()
    col.add_child(head)
    var title := Label.new()
    title.text = "☰  OYUN MENÜSÜ VE HIZLI AYARLAR"
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.add_theme_font_size_override("font_size", 20)
    title.add_theme_color_override("font_color", Color("#edf6f8"))
    head.add_child(title)
    var resume_btn := Button.new()
    resume_btn.text = "▶  DEVAM ET"
    resume_btn.custom_minimum_size = Vector2(140, 42)
    resume_btn.focus_mode = Control.FOCUS_NONE
    resume_btn.add_theme_font_size_override("font_size", 15)
    resume_btn.pressed.connect(func(): pause_menu_overlay.visible = false)
    head.add_child(resume_btn)

    col.add_child(HSeparator.new())

    var quick_row := HBoxContainer.new()
    quick_row.add_theme_constant_override("separation", 10)
    col.add_child(quick_row)

    var chk_btn := Button.new()
    chk_btn.text = "📋  YAPILACAKLAR (GÖREVLER)"
    chk_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    chk_btn.custom_minimum_size = Vector2(0, 48)
    chk_btn.focus_mode = Control.FOCUS_NONE
    chk_btn.add_theme_font_size_override("font_size", 15)
    chk_btn.pressed.connect(func():
        pause_menu_overlay.visible = false
        _open_checklist())
    quick_row.add_child(chk_btn)

    var help_btn := Button.new()
    help_btn.text = "❓  NASIL OYNANIR?"
    help_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    help_btn.custom_minimum_size = Vector2(0, 48)
    help_btn.focus_mode = Control.FOCUS_NONE
    help_btn.add_theme_font_size_override("font_size", 15)
    help_btn.pressed.connect(func():
        pause_menu_overlay.visible = false
        _open_how_to_play())
    quick_row.add_child(help_btn)

    var scale_hdr := Label.new()
    scale_hdr.text = "🔠 ARAYÜZ & YAZI BOYUTU (TELEFON OPTİMİZASYONU)"
    scale_hdr.add_theme_font_size_override("font_size", 13)
    scale_hdr.add_theme_color_override("font_color", Color("#4cf0b0"))
    col.add_child(scale_hdr)

    var scale_row := HBoxContainer.new()
    scale_row.add_theme_constant_override("separation", 8)
    col.add_child(scale_row)
    var sgroup := ButtonGroup.new()
    _pause_scale_buttons.clear()
    for preset in GameSettingsScript.UI_SCALE_PRESETS:
        var p: Dictionary = preset
        var sb := Button.new()
        sb.text = str(p["label"])
        sb.toggle_mode = true
        sb.button_group = sgroup
        sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        sb.custom_minimum_size = Vector2(0, 44)
        sb.focus_mode = Control.FOCUS_NONE
        sb.add_theme_font_size_override("font_size", 13)
        sb.toggled.connect(func(pressed: bool):
            if pressed:
                var s := GameSettingsScript.load_settings()
                s["ui_scale"] = float(p["value"])
                GameSettingsScript.apply_settings(s, get_viewport())
                GameSettingsScript.save_settings(s))
        scale_row.add_child(sb)
        _pause_scale_buttons.append(sb)

    var hints_btn := Button.new()
    hints_btn.name = "PauseHintsBtn"
    hints_btn.custom_minimum_size = Vector2(0, 44)
    hints_btn.focus_mode = Control.FOCUS_NONE
    hints_btn.add_theme_font_size_override("font_size", 14)
    hints_btn.pressed.connect(func():
        _toggle_guided_hints()
        _refresh_pause_menu_ui())
    col.add_child(hints_btn)

    col.add_child(HSeparator.new())

    var nav_row := HBoxContainer.new()
    nav_row.add_theme_constant_override("separation", 10)
    col.add_child(nav_row)

    var restart_btn := Button.new()
    restart_btn.text = "🔄  VAKAYI YENİDEN BAŞLAT"
    restart_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    restart_btn.custom_minimum_size = Vector2(0, 46)
    restart_btn.focus_mode = Control.FOCUS_NONE
    restart_btn.add_theme_font_size_override("font_size", 14)
    restart_btn.pressed.connect(func():
        pause_menu_overlay.visible = false
        _restart_case())
    nav_row.add_child(restart_btn)

    var home_btn := Button.new()
    home_btn.text = "🏠  ANA MENÜYE DÖN"
    home_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    home_btn.custom_minimum_size = Vector2(0, 46)
    home_btn.focus_mode = Control.FOCUS_NONE
    home_btn.add_theme_font_size_override("font_size", 14)
    home_btn.pressed.connect(_go_to_main_menu)
    nav_row.add_child(home_btn)

func _refresh_pause_menu_ui() -> void:
    if pause_menu_overlay == null:
        return
    var hb := pause_menu_overlay.find_child("PauseHintsBtn", true, false) as Button
    if hb != null:
        hb.text = "💡  KLİNİK İPUÇLARI: AÇIK (Kapatmak için dokun)" if guided_hints else "💡  KLİNİK İPUÇLARI: KAPALI (Açmak için dokun)"
    var s := GameSettingsScript.load_settings()
    var cur_scale := float(s.get("ui_scale", 1.15))
    var best_i := 2
    var best_d := 99.0
    for i in range(GameSettingsScript.UI_SCALE_PRESETS.size()):
        var d := absf(float(GameSettingsScript.UI_SCALE_PRESETS[i]["value"]) - cur_scale)
        if d < best_d:
            best_d = d
            best_i = i
    for i in range(_pause_scale_buttons.size()):
        _pause_scale_buttons[i].set_pressed_no_signal(i == best_i)

func _ensure_guide_overlay() -> void:
    if guide_overlay != null and is_instance_valid(guide_overlay):
        return
    guide_overlay = GuideOverlayScript.new()
    guide_overlay.name = "GuideOverlay"
    guide_overlay.connect("checklist_requested", _open_checklist)
    hud.add_child(guide_overlay)

func _open_welcome_guide() -> void:
    _ensure_guide_overlay()
    var info: Dictionary = CaseDataScript.get_case(case_id)
    guide_overlay.call("open_welcome", str(info.get("title", "")))
    _bring_overlay_to_front(guide_overlay)

func _open_how_to_play() -> void:
    _ensure_guide_overlay()
    guide_overlay.call("open_how_to_play", true)
    _bring_overlay_to_front(guide_overlay)

func _open_checklist() -> void:
    AudioManagerScript.play_event("click")
    if checklist_overlay == null or not is_instance_valid(checklist_overlay):
        checklist_overlay = ChecklistOverlayScript.new()
        checklist_overlay.name = "ChecklistOverlay"
        checklist_overlay.connect("quick_action_requested", _on_checklist_quick_action)
        hud.add_child(checklist_overlay)
    var info: Dictionary = CaseDataScript.get_case(case_id)
    checklist_overlay.call("open_checklist", str(info.get("title", "Aktif Vaka")), _build_case_checklist())
    _bring_overlay_to_front(checklist_overlay)

func _on_checklist_quick_action(action_id: String) -> void:
    match action_id:
        "open_patient":
            _open_equipment_screen("Hasta")
        "open_file":
            _open_case_file()
        "open_preop":
            _open_preop_panel()
        "open_drugs":
            _open_drug_station("prep")
        "open_trolley":
            _open_interaction("Malzeme arabası")
        "open_procedure":
            _on_procedure_button_pressed()
        "open_vent":
            _open_ventilator_panel()
        "open_monitor":
            _open_monitor_fullscreen()
        "open_block":
            _show_block_assessment()
        "open_emergence":
            _open_emergence_panel()
        "advance":
            _advance_stage()

func _build_case_checklist() -> Array:
    var tasks: Array = []
    var checked := patient_check_states.count(true)
    tasks.append({
        "stage": "AŞAMA 1  •  PREOPERATİF DEĞERLENDİRME",
        "title": "3'lü Hasta Kontrol Listesini İşaretle (%d/3)" % checked,
        "hint": "Ameliyat masasındaki hastaya dokun → Kimlik, alerji ve açlık maddelerini işaretle.",
        "done": checked >= 3,
        "active": stage_index == 0,
        "action_id": "open_patient",
        "action_label": "🛏 Hastayı Aç",
    })
    tasks.append({
        "stage": "AŞAMA 1  •  PREOPERATİF DEĞERLENDİRME",
        "title": "Hasta Dosyasını Oku",
        "hint": "Mayo masasındaki beyaz Hasta Dosyası'na dokunarak öykü ve laboratuvarı incele.",
        "done": patient_file_opened,
        "active": stage_index == 0,
        "action_id": "open_file",
        "action_label": "📄 Dosyayı Aç",
    })
    tasks.append({
        "stage": "AŞAMA 1  •  PREOPERATİF DEĞERLENDİRME",
        "title": "Ön Değerlendirme & Ekipman Kontrolünü Tamamla",
        "hint": "Hasta dosyası içinden «Ön Değerlendirme» sekmesine girip havayolu ve cihaz kontrollerini bitir.",
        "done": _preop_complete(),
        "active": stage_index == 0,
        "action_id": "open_preop",
        "action_label": "✅ Ön Değ. Aç",
    })

    if case_id == "case_002":
        tasks.append({
            "stage": "AŞAMA 2  •  3D SPİNAL ANESTEZİ",
            "title": "Spinal İlacı Hazırla (Bupivakain Spinal)",
            "hint": "İlaç Dolabı'ndan Bupivakain %0,5 (2–3 mL) şırıngasını çek.",
            "done": _has_syringe_of(["bupivacaine_spinal"]),
            "active": stage_index >= 1,
            "action_id": "open_drugs",
            "action_label": "💊 İlaç Dolabı",
        })
        tasks.append({
            "stage": "AŞAMA 2  •  3D SPİNAL ANESTEZİ",
            "title": "3D Spinal Anestezi Uygulamasını Tamamla",
            "hint": "Hastaya dokun → 3D Lomber Omurga ekranında L3–L4'ten BOS akışını yakalayıp ilacı ver.",
            "done": spinal_done,
            "active": stage_index >= 1,
            "action_id": "open_procedure",
            "action_label": "💉 3D Spinal Aç",
        })
        tasks.append({
            "stage": "AŞAMA 3  •  BLOK & HEMODİNAMİ TAKİBİ",
            "title": "Blok Seviyesini Değerlendir ve Monitörü İncele",
            "hint": "Soğuk testiyle T10 seviyesini doğrula, monitörü kontrol et (tansiyon düşerse IV sıvı / efedrin ver).",
            "done": block_assessed and monitor_inspected,
            "active": stage_index >= 2,
            "action_id": "open_monitor" if block_assessed else "open_block",
            "action_label": "🖥 Monitör Aç" if block_assessed else "❄ Blok Testi",
        })
    elif case_id == "case_005":
        tasks.append({
            "stage": "AŞAMA 2  •  USG FEMORAL SİNİR BLOĞU",
            "title": "Perinöral Lokal Anestezik Hazırla (Bupivakain %0,25)",
            "hint": "İlaç Dolabı'ndan Bupivakain %0,25 (15–20 mL) hazırla (DİKKAT: IV verme!).",
            "done": _has_syringe_of(["bupivacaine_block"]),
            "active": stage_index >= 1,
            "action_id": "open_drugs",
            "action_label": "💊 İlaç Dolabı",
        })
        tasks.append({
            "stage": "AŞAMA 2  •  USG FEMORAL SİNİR BLOĞU",
            "title": "Canlı USG Eşliğinde Femoral Bloğu Uygula",
            "hint": "USG Cihazı'na dokun → Renkli Doppler & ven kompresyonu yap, iğneyi in-plane ilerlet, negatif aspirasyon sonrası Donut yayılımını izle.",
            "done": usg_block_done,
            "active": stage_index >= 1,
            "action_id": "open_procedure",
            "action_label": "📡 USG Bloğu Aç",
        })
        tasks.append({
            "stage": "AŞAMA 3  •  DUYU & MONİTÖR KONTROLÜ",
            "title": "Duyu Kontrolü (LAST Güvenliği) ve Monitörü Tamamla",
            "hint": "Femoral dermatom duyu kontrolünü kaydet ve monitörü incele.",
            "done": block_assessed and monitor_inspected,
            "active": stage_index >= 2,
            "action_id": "open_monitor" if block_assessed else "open_block",
            "action_label": "🖥 Monitör Aç" if block_assessed else "❄ Duyu Testi",
        })
    else:
        if case_id == "case_001":
            tasks.append({
                "stage": "AŞAMA 2  •  SPİNAL BLOK DEĞERLENDİRMESİ",
                "title": "Yetersiz Spinal Bloğu Değerlendir",
                "hint": "Aşağıdaki butona basıp blok seviyesini değerlendir ve genel anesteziye geçiş kararı ver.",
                "done": block_assessed,
                "active": stage_index >= 1,
                "action_id": "open_block",
                "action_label": "❄ Blok Testi",
            })
        var prep_stage := "AŞAMA 3  •  İNDÜKSİYON HAZIRLIĞI" if case_id == "case_001" else "AŞAMA 2  •  İNDÜKSİYON HAZIRLIĞI"
        if case_id != "case_004":
            tasks.append({
                "stage": prep_stage,
                "title": "Laringoskop ve Endotrakeal Tüpü Al",
                "hint": "Malzeme Arabası'na dokunup Laringoskop ve ETT'yi envanterine ekle.",
                "done": ("Laringoskop" in inventory_items) and ("Endotrakeal tüp" in inventory_items),
                "active": stage_index >= (2 if case_id == "case_001" else 1),
                "action_id": "open_trolley",
                "action_label": "🧰 Malzeme Al",
            })
        var need_nmb := case_id != "case_004"
        var drugs_ok := _has_syringe_of(["propofol", "etomidate", "ketamine"]) and (not need_nmb or _has_syringe_of(["rocuronium", "succinylcholine"]))
        tasks.append({
            "stage": prep_stage,
            "title": "İndüksiyon İlaçlarını Hazırla" + (" (Propofol + Roküronyum)" if need_nmb else " (Propofol — LMA)"),
            "hint": "İlaç Dolabı'ndan gerekli şırıngaları hazırla.",
            "done": drugs_ok,
            "active": stage_index >= (2 if case_id == "case_001" else 1),
            "action_id": "open_drugs",
            "action_label": "💊 İlaç Dolabı",
        })
        var aw_stage := "AŞAMA 4  •  3D HAVAYOLU & VENTİLATÖR" if case_id == "case_001" else "AŞAMA 3  •  3D HAVAYOLU & VENTİLATÖR"
        tasks.append({
            "stage": aw_stage,
            "title": ("3D LMA Yerleştir ve 3 Nokta Oskültasyon Yap" if case_id == "case_004" else "3D Laringoskopi-Entübasyon ve Oskültasyon Yap"),
            "hint": "Hastaya dokun → 3D Havayolu Laboratuvarı'nı aç, adım adım havayolunu güvene al.",
            "done": airway_path_correct,
            "active": _procedure_unlocked(),
            "action_id": "open_procedure",
            "action_label": "🫁 3D Havayolu",
        })
        tasks.append({
            "stage": aw_stage,
            "title": "Ventilatörü Bağla ve Sevofluran İdamesini Başlat",
            "hint": "Anestezi Cihazı ekranını aç → Devreyi bağla, ventilatörü aç ve Sevofluran'ı %2–3 ayarla.",
            "done": _machine_ventilating(),
            "active": airway_path_correct,
            "action_id": "open_vent",
            "action_label": "💨 Ventilatör",
        })
        tasks.append({
            "stage": "İNTRAOPERATİF TAKİP & UYANDIRMA",
            "title": "Tam Ekran Canlı Monitörü Kontrol Et",
            "hint": "Üstteki «🖥 MONİTÖR» tuşuyla vitalleri (HR, SpO₂, NIBP, EtCO₂) incele.",
            "done": monitor_inspected,
            "active": _machine_ventilating(),
            "action_id": "open_monitor",
            "action_label": "🖥 Monitör Aç",
        })
        tasks.append({
            "stage": "İNTRAOPERATİF TAKİP & UYANDIRMA",
            "title": "Hastayı Güvenle Uyandır ve Ekstübe Et / LMA Çıkar",
            "hint": "Son aşamada gazı kes (%100 O₂), gerekirse Sugammadeks/Neostigmin ile TOF ≥ %90 yap ve ekstübe et.",
            "done": extubation_done,
            "active": _is_emergence_stage(),
            "action_id": "open_emergence",
            "action_label": "🌅 Uyandırma",
        })

    return tasks

func _on_simulation_event(message: String) -> void:
    if is_instance_valid(selected_label):
        selected_label.text = message

func _mat(color: Color, roughness := 0.72, metallic := 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    m.metallic = metallic
    return m

func _box(parent: Node3D, name: String, pos: Vector3, size: Vector3, material: Material, interactive := false, action_name := "") -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var node := MeshInstance3D.new()
    node.name = name
    node.set_meta("base_name", name)
    node.mesh = mesh
    node.material_override = material
    node.position = pos
    parent.add_child(node)

    # Solid collision for room geometry, furniture and equipment.
    var body := StaticBody3D.new()
    body.name = name + "Physics"
    body.position = pos
    var collision := CollisionShape3D.new()
    var box_shape := BoxShape3D.new()
    box_shape.size = size
    collision.shape = box_shape
    body.add_child(collision)
    parent.add_child(body)

    if interactive:
        _add_hit_area(parent, name + "HitArea", pos, size * 1.18, action_name if action_name != "" else name)
    return node

func _sphere(parent: Node3D, name: String, pos: Vector3, radius: float, material: Material) -> MeshInstance3D:
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    var node := MeshInstance3D.new()
    node.name = name
    node.set_meta("base_name", name)
    node.mesh = mesh
    node.material_override = material
    node.position = pos
    parent.add_child(node)
    return node

func _cylinder(parent: Node3D, name: String, pos: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    var node := MeshInstance3D.new()
    node.name = name
    node.set_meta("base_name", name)
    node.mesh = mesh
    node.material_override = material
    node.position = pos
    parent.add_child(node)
    return node

func _add_hit_area(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, action_name: String) -> void:
    var area := Area3D.new()
    area.name = node_name
    area.position = pos
    area.set_meta("action_name", action_name)
    var shape_node := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    shape_node.shape = shape
    area.add_child(shape_node)
    parent.add_child(area)

func _build_room() -> void:
    var room := Node3D.new()
    room.name = "OperatingRoom"
    add_child(room)
    var floor_mat = _mat(Color("#263844"))
    var wall_mat = _mat(Color("#526975"))
    var trim_mat = _mat(Color("#9fb4bc"))
    _box(room, "Floor", Vector3(0,-0.18,0), Vector3(14,0.35,11), floor_mat)
    _box(room, "BackWall", Vector3(0,2.8,-5.4), Vector3(14,5.6,0.25), wall_mat)
    _box(room, "LeftWall", Vector3(-7,2.8,0), Vector3(0.25,5.6,11), wall_mat)
    _box(room, "RightWall", Vector3(7,2.8,0), Vector3(0.25,5.6,11), wall_mat)
    # Fourth wall: closes the open side so the player cannot leave the room.
    _box(room, "FrontWall", Vector3(0,2.8,5.4), Vector3(14,5.6,0.25), wall_mat)
    _box(room, "Ceiling", Vector3(0,5.7,0), Vector3(14,0.18,11), _mat(Color("#d5e0e2")))
    # Ceiling surgical light
    _cylinder(room, "SurgicalLightMount", Vector3(0,5.25,-0.5), 0.13, 0.75, trim_mat)
    _box(room, "SurgicalLight", Vector3(0,4.86,-0.5), Vector3(2.2,0.18,1.25), _mat(Color("#eaf2f2"),0.35))
    for x in [-0.7,-0.25,0.25,0.7]:
        _sphere(room, "LightBulb", Vector3(x,4.75,-0.5), 0.10, _mat(Color("#fff2c2"),0.25))
    # wall cabinets and door
    _box(room, "Cabinet", Vector3(-4.7,2.5,-5.18), Vector3(2.6,2.1,0.18), _mat(Color("#c5d2d4")), true, "İlaç dolabı")
    _box(room, "Door", Vector3(5.1,1.6,-5.18), Vector3(2.0,3.2,0.12), _mat(Color("#344b57")), true, "Ameliyathane kapısı")

func _build_patient() -> void:
    var patient := Node3D.new()
    patient.name = "Patient"
    add_child(patient)
    var skin = _mat(Color("#c98f79"),0.82)
    var gown = _mat(Color("#3b8c91"),0.9)
    var sheet = _mat(Color("#d7e2e2"),0.9)
    var dark = _mat(Color("#344650"))
    # Table platform
    _box(patient, "OperatingTable", Vector3(0,0.88,0), Vector3(3.8,0.22,1.45), dark, true, "Ameliyat masası")
    _box(patient, "Mattress", Vector3(0,1.04,0), Vector3(3.65,0.12,1.34), sheet)
    for x in [-1.45,1.45]:
        _box(patient, "TableLeg", Vector3(x,0.46,0), Vector3(0.16,0.80,0.16), dark)
    var torso_node := _box(patient, "PatientTorso", Vector3(-0.15,1.33,0), Vector3(1.65,0.40,0.62), gown, true, "Hasta")
    patient_chest = torso_node
    _box(patient, "Pillow", Vector3(-1.33,1.17,0), Vector3(0.50,0.14,0.50), sheet)
    _cylinder(patient, "PatientNeck", Vector3(-1.02,1.30,0), 0.12, 0.26, skin).rotation = Vector3(0, 0, PI * 0.5)
    _box(patient, "PatientShoulders", Vector3(-0.78,1.33,0), Vector3(0.30,0.34,0.86), gown)
    _sphere(patient, "PatientHead", Vector3(-1.30,1.38,0), 0.27, skin)
    _sphere(patient, "PatientNose", Vector3(-1.30,1.45,0.0), 0.05, skin).position += Vector3(0.0, 0.02, 0.0)
    _add_hit_area(patient, "PatientHeadHitArea", Vector3(-1.30,1.38,0), Vector3(0.72,0.72,0.72), "Hastanın başı")
    _box(patient, "PatientPelvis", Vector3(0.85,1.31,0), Vector3(0.62,0.38,0.62), gown)
    # arms resting at sides
    _make_limb(patient, "LeftArm", Vector3(-0.55,1.31,-0.48), Vector3(0.65,1.24,-0.82), 0.13, skin)
    _make_limb(patient, "RightArm", Vector3(-0.55,1.31,0.48), Vector3(0.65,1.24,0.82), 0.13, skin)
    # legs
    _make_limb(patient, "LeftLeg", Vector3(1.12,1.24,-0.20), Vector3(2.15,1.18,-0.22), 0.17, gown)
    _make_limb(patient, "RightLeg", Vector3(1.12,1.24,0.20), Vector3(2.15,1.18,0.22), 0.17, gown)
    _sphere(patient, "LeftFoot", Vector3(2.27,1.16,-0.22), 0.14, skin)
    _sphere(patient, "RightFoot", Vector3(2.27,1.16,0.22), 0.14, skin)
    # modest chest monitor lead dots
    _sphere(patient, "ECGElectrode", Vector3(-0.35,1.55,-0.12), 0.045, _mat(Color("#e9e9e9")))
    _sphere(patient, "ECGElectrode", Vector3(-0.35,1.55,0.12), 0.045, _mat(Color("#e9e9e9")))

func _make_limb(parent: Node3D, node_name: String, a: Vector3, b: Vector3, radius: float, material: Material) -> void:
    var mid = (a+b)*0.5
    var length = a.distance_to(b)
    var mesh = CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = length
    var limb = MeshInstance3D.new()
    limb.name = node_name
    limb.mesh = mesh
    limb.material_override = material
    limb.position = mid
    limb.look_at_from_position(mid, b, Vector3.UP)
    limb.rotate_object_local(Vector3.RIGHT, PI/2.0)
    parent.add_child(limb)

func _build_equipment() -> void:
    var equipment := Node3D.new()
    equipment.name = "AnesthesiaEquipment"
    add_child(equipment)
    var white = _mat(Color("#d8e2e4"),0.42)
    var blue = _mat(Color("#4c7786"),0.5)
    var black = _mat(Color("#101a20"),0.35)
    var metal = _mat(Color("#8ea2aa"),0.3,0.65)
    # Anesthesia workstation left of patient
    _box(equipment, "AnesthesiaWorkstation", Vector3(-3.0,1.25,0.2), Vector3(1.0,2.0,0.8), white, true, "Anestezi cihazı")
    # Controls face +z (towards the player). The old version put them on the back side.
    _box(equipment, "MachineDisplay", Vector3(-3.0,2.0,0.62), Vector3(0.72,0.48,0.06), black)
    _box(equipment, "MachineScreenGlow", Vector3(-3.0,2.0,0.655), Vector3(0.62,0.38,0.015), _mat(Color("#2f7f86"),0.2))
    for i in range(5):
        _box(equipment, "MachineScreenBar", Vector3(-3.22 + i * 0.11, 1.93 + (i % 3) * 0.05, 0.668), Vector3(0.06, 0.12 + (i % 3) * 0.05, 0.01), _mat(Color("#9ff0d2"),0.2))
    _box(equipment, "FlowmeterPanel", Vector3(-3.0,1.42,0.62), Vector3(0.72,0.52,0.06), blue)
    for i in range(3):
        _cylinder(equipment, "FlowTube", Vector3(-3.18 + i * 0.18, 1.42, 0.665), 0.035, 0.36, _mat(Color("#dff3f5"),0.15))
    _cylinder(equipment, "Absorber", Vector3(-2.62,0.95,0.66), 0.19, 0.42, _mat(Color("#b8c8c9")))
    _box(equipment, "VentilatorBellowsHousing", Vector3(-3.38,0.95,0.66), Vector3(0.24,0.5,0.24), _mat(Color("#c9dde0"),0.25))
    _cylinder(equipment, "WorkstationWheel1", Vector3(-3.35,0.22,0.48), 0.12, 0.08, black)
    _cylinder(equipment, "WorkstationWheel2", Vector3(-2.65,0.22,0.48), 0.12, 0.08, black)
    # Patient monitor on right
    _box(equipment, "PatientMonitorStand", Vector3(3.0,1.0,-0.1), Vector3(0.12,1.6,0.12), metal)
    _box(equipment, "PatientMonitor", Vector3(3.0,2.0,-0.1), Vector3(1.45,1.05,0.18), black, true, "Hasta monitörü")
    _box(equipment, "MonitorScreen", Vector3(3.0,2.0,0.005), Vector3(1.25,0.78,0.025), _mat(Color("#071116"),0.2))
    # Live monitor read-outs: left-aligned in fixed rows, inside the screen (screen spans x 2.375 .. 3.625).
    monitor_hr_3d = _monitor_label(equipment, "MonitorHR", "HR 78", Vector3(2.42, 2.27, 0.03), Color("#55e6a5"), 0.15)
    monitor_spo2_3d = _monitor_label(equipment, "MonitorSPO2", "SpO₂ 98%", Vector3(2.42, 2.09, 0.03), Color("#63c9ff"), 0.15)
    monitor_bp_3d = _monitor_label(equipment, "MonitorBP", "NIBP 118/76", Vector3(2.42, 1.91, 0.03), Color("#f3d36c"), 0.15)
    monitor_etco2_3d = _monitor_label(equipment, "MonitorEtCO2", "EtCO₂ 36", Vector3(3.02, 2.27, 0.03), Color("#f0c674"), 0.15)
    # ECG and capnography traces: animated bars (no collision bodies).
    var trace_mat := _mat(Color("#55e6a5"), 0.2)
    var capno_mat := _mat(Color("#f0c674"), 0.2)
    for i in range(14):
        ecg_bars.append(_trace_bar(equipment, Vector3(2.45 + i * 0.045, 1.70, 0.035), trace_mat))
        capno_bars.append(_trace_bar(equipment, Vector3(3.00 + i * 0.045, 1.70, 0.035), capno_mat))
    # IV stand and fluid bag
    _cylinder(equipment, "IVPole", Vector3(2.5,1.7,1.4), 0.035, 3.0, metal)
    _box(equipment, "IVBag", Vector3(2.5,2.95,1.4), Vector3(0.36,0.48,0.12), _mat(Color("#b9dce1"),0.2), true, "Serum askısı")
    # instrument trolley
    _box(equipment, "TrolleyTop", Vector3(-1.7,1.25,2.0), Vector3(1.5,0.12,0.8), metal, true, "Malzeme arabası")
    _cylinder(equipment, "TrolleyLeg1", Vector3(-2.3,0.65,1.7), 0.035, 1.1, metal)
    _cylinder(equipment, "TrolleyLeg2", Vector3(-1.1,0.65,1.7), 0.035, 1.1, metal)
    _box(equipment, "LaryngoscopeHandle", Vector3(-1.95,1.38,1.95), Vector3(0.12,0.34,0.12), _mat(Color("#252d31"),0.3), true, "Laringoskop")
    _box(equipment, "TubePack", Vector3(-1.48,1.38,2.0), Vector3(0.30,0.12,0.22), _mat(Color("#d6e5df")), true, "Endotrakeal tüp")
    # overhead equipment boom
    _box(equipment, "BoomArm", Vector3(1.8,3.9,-1.6), Vector3(2.8,0.12,0.12), metal)

func _monitor_label(parent: Node3D, node_name: String, text_value: String, pos: Vector3, color: Color, size: float) -> Label3D:
    var label := Label3D.new()
    label.name = node_name
    label.text = text_value
    label.position = pos
    label.font_size = 32
    label.pixel_size = size / 32.0
    label.modulate = color
    label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    label.no_depth_test = false
    parent.add_child(label)
    return label

func _trace_bar(parent: Node3D, pos: Vector3, material: Material) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = Vector3(0.032, 0.02, 0.012)
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.material_override = material
    node.position = pos
    parent.add_child(node)
    return node

func _animate_monitor_traces() -> void:
    if ecg_bars.is_empty():
        return
    var beat_period := 60.0 / maxf(monitor_hr_value, 30.0)
    var phase := fmod(time_passed, beat_period) / beat_period
    for i in range(ecg_bars.size()):
        var bar := ecg_bars[i]
        if not is_instance_valid(bar):
            continue
        var local := fposmod(phase - float(i) / float(ecg_bars.size()), 1.0)
        var h := 0.02
        if local < 0.06:
            h = 0.02 + 0.16 * (local / 0.06)
        elif local < 0.12:
            h = 0.02 + 0.16 * (1.0 - (local - 0.06) / 0.06)
        elif local < 0.30:
            h = 0.03
        bar.scale.y = h / 0.02
        bar.position.y = 1.62 + h * 0.5
    var resp_period := 60.0 / maxf(monitor_rr_value, 4.0)
    var has_wave := monitor_etco2_value > 8.0 and monitor_rr_value > 1.0
    var rphase := fmod(time_passed, resp_period) / resp_period
    for i in range(capno_bars.size()):
        var cbar := capno_bars[i]
        if not is_instance_valid(cbar):
            continue
        var h2 := 0.02
        if has_wave:
            var lp := fposmod(rphase - float(i) / float(capno_bars.size()), 1.0)
            if lp < 0.55:
                h2 = 0.02 + 0.13 * clampf(monitor_etco2_value / 40.0, 0.2, 1.1)
        cbar.scale.y = h2 / 0.02
        cbar.position.y = 1.62 + h2 * 0.5

func _update_screen_viewports(delta: float) -> void:
    # The monitor and ventilator screens are re-rendered about 12 times a second, not every frame.
    screen_timer -= delta
    if screen_timer > 0.0:
        return
    screen_timer = 0.08
    for viewport in screen_viewports:
        if is_instance_valid(viewport):
            (viewport as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE

func _animate_breathing() -> void:
    var wave := 0.0
    if monitor_rr_value >= 1.0:
        wave = sin(time_passed * TAU * monitor_rr_value / 60.0)
    if is_instance_valid(thorax_node):
        # The imported mesh has absolute vertex positions: scale about the chest centre.
        var sc := Vector3(1.0 + 0.012 * wave, 1.0 + 0.035 * wave, 1.0 + 0.008 * wave)
        var origin := thorax_center - Vector3(thorax_center.x * sc.x, thorax_center.y * sc.y, thorax_center.z * sc.z)
        thorax_node.transform = Transform3D(Basis.from_scale(sc), origin)
        return
    if not is_instance_valid(patient_chest):
        return
    if monitor_rr_value < 1.0:
        patient_chest.scale = Vector3.ONE
        return
    patient_chest.scale = Vector3(1.0, 1.0 + 0.05 * wave, 1.0 + 0.03 * wave)

func _animate_bellows() -> void:
    if bellows_ribs.is_empty() or not is_instance_valid(bellows_top_cap):
        return
    var ventilating := false
    if simulation_manager != null and simulation_manager.get("patient") != null:
        var vmode: String = str(simulation_manager.patient.vent_mode)
        ventilating = vmode == "mask" or vmode == "tube"
    var drop := 0.0
    if ventilating:
        var bellows_rate := 12.0
        if simulation_manager.patient.machine_ventilating():
            bellows_rate = float(simulation_manager.patient.vent_rr)
        var p := fposmod(time_passed * bellows_rate / 60.0, 1.0)
        drop = 0.05 * (p / 0.33 if p < 0.33 else 1.0 - (p - 0.33) / 0.67)
    bellows_top_cap.position.y = -drop
    for i in range(bellows_ribs.size()):
        if is_instance_valid(bellows_ribs[i]):
            bellows_ribs[i].position.y = -drop * bellows_rib_frac[i]

func _instantiate_model(path: String) -> Node3D:
    if not ResourceLoader.exists(path):
        return null
    var res = load(path)
    if res == null or not (res is PackedScene):
        return null
    return (res as PackedScene).instantiate() as Node3D

func _base_name(node: Node) -> String:
    return str(node.get_meta("base_name", str(node.name)))

func _hide_visuals(parent: Node, names: Array) -> void:
    if parent == null:
        return
    for child in parent.get_children():
        if child is MeshInstance3D and _base_name(child) in names:
            (child as MeshInstance3D).visible = false

func _make_screen_material(screen_mode: String) -> StandardMaterial3D:
    var ref_size := Vector2i(800, 500)
    if screen_mode == "vent":
        ref_size = Vector2i(800, 406)
    var viewport := SubViewport.new()
    viewport.name = "ScreenViewport_" + screen_mode
    # Lower real resolution on mobile; 2D content is stretched to the same logical size.
    var scale_down := 0.65 if OS.has_feature("mobile") else 1.0
    if game_quality == 0:
        scale_down *= 0.6
    viewport.size = Vector2i(int(ref_size.x * scale_down), int(ref_size.y * scale_down))
    viewport.size_2d_override = ref_size
    viewport.size_2d_override_stretch = true
    viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
    screen_viewports.append(viewport)
    var screen: Control = MonitorScreenScript.new()
    screen.set("mode", screen_mode)
    viewport.add_child(screen)
    add_child(viewport)
    if screen_mode == "vent":
        vent_screen_node = screen
    else:
        monitor_screen_node = screen
    var material := StandardMaterial3D.new()
    material.albedo_texture = viewport.get_texture()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    return material

func _apply_screen(model: Node3D, mesh_name: String, material: Material) -> void:
    var node := model.find_child(mesh_name, true, false)
    if node is MeshInstance3D:
        (node as MeshInstance3D).material_override = material

func _push_screen_values(values: Dictionary) -> void:
    var vmode := "none"
    var fio2_now := 0.5
    if simulation_manager != null and simulation_manager.get("patient") != null:
        vmode = str(simulation_manager.patient.vent_mode)
        fio2_now = float(simulation_manager.patient.oxygen_fraction)
    if is_instance_valid(monitor_screen_node):
        monitor_screen_node.call("set_values", values, vmode, fio2_now)
    if is_instance_valid(vent_screen_node):
        vent_screen_node.call("set_values", values, vmode, fio2_now)
        if simulation_manager != null and simulation_manager.get("patient") != null:
            vent_screen_node.call("set_vent_params", simulation_manager.patient.vent_params())

func _install_models() -> void:
    _install_room_shell()
    _install_table_model()
    _install_patient_model()
    _install_workstation_model()
    _install_monitor_model()
    _install_light_model()
    _install_trolley_and_instruments()
    _install_iv_model()
    _install_decor_models()
    # Hide the plain MonitorPedestal visual box now that the OR shell provides a 5-caster monitor roll-stand.
    if get_node_or_null("OperatingRoom/OperatingRoomShellModel") != null:
        _hide_visuals(get_node_or_null("AnesthesiaEquipment"), ["MonitorPedestal"])

func _install_room_shell() -> void:
    var room_root := get_node_or_null("OperatingRoom") as Node3D
    var shell := _place_model(MODEL_ROOM_SHELL, room_root, "OperatingRoomShellModel", Vector3.ZERO, Vector3.ZERO, 1.0)
    if shell == null:
        return
    # Keep all StaticBody3D colliders and HitAreas, but hide the old primitive BoxMesh room visuals.
    _hide_visuals(room_root, ["Floor", "BackWall", "LeftWall", "RightWall", "FrontWall", "Ceiling", "Cabinet", "Door"])
    _hide_visuals(get_node_or_null("AnesthesiaEquipment"), ["BoomArm"])

func _hide_by_name_part(parent: Node, parts: Array) -> void:
    if parent == null:
        return
    for child in parent.get_children():
        if child is MeshInstance3D:
            for part in parts:
                if _base_name(child).contains(str(part)):
                    (child as MeshInstance3D).visible = false

func _remove_named(parent: Node, names: Array) -> void:
    if parent == null:
        return
    for node_name in names:
        var node := parent.get_node_or_null(str(node_name))
        if node != null:
            node.queue_free()

func _model_bounds(model: Node3D) -> AABB:
    # Walk every descendant mesh (the importer may add extra Node3D levels) and express the
    # bounds in the model's parent space.
    var result := AABB()
    var first := true
    var inverse_model: Transform3D = model.global_transform.affine_inverse()
    for node in model.find_children("*", "MeshInstance3D", true, false):
        var mesh_node := node as MeshInstance3D
        if mesh_node == null or mesh_node.mesh == null:
            continue
        var xf: Transform3D = model.transform * (inverse_model * mesh_node.global_transform)
        var box := mesh_node.get_aabb()
        for ix in range(2):
            for iy in range(2):
                for iz in range(2):
                    var corner := box.position + Vector3(box.size.x * float(ix), box.size.y * float(iy), box.size.z * float(iz))
                    var p := xf * corner
                    if first:
                        result = AABB(p, Vector3.ZERO)
                        first = false
                    else:
                        result = result.expand(p)
    return result

# hit_max_y: clip the interaction box below this height (so small items lying on top stay clickable).
# min_hit: minimum interaction box size (small instruments are hard to touch otherwise).
func _add_model_collision(parent: Node3D, node_name: String, model: Node3D, hit_label: String, solid: bool, hit_max_y: float = 1000.0, min_hit: Vector3 = Vector3.ZERO) -> void:
    var box := _model_bounds(model)
    if box.size.length() < 0.001:
        push_warning("Model bounds are empty for " + node_name + "; using a default box.")
        box = AABB(model.position - Vector3(0.25, 0.0, 0.25), Vector3(0.5, 1.0, 0.5))
    var center := box.position + box.size * 0.5
    if solid:
        var body := StaticBody3D.new()
        body.name = node_name + "Physics"
        body.position = center
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = box.size
        collision.shape = shape
        body.add_child(collision)
        parent.add_child(body)
    if hit_label != "":
        var hit_box := box
        var top := hit_box.position.y + hit_box.size.y
        if top > hit_max_y:
            hit_box.size.y = maxf(hit_max_y - hit_box.position.y, 0.05)
        var hit_center := hit_box.position + hit_box.size * 0.5
        var hit_size := hit_box.size * 1.1
        hit_size = Vector3(maxf(hit_size.x, min_hit.x), maxf(hit_size.y, min_hit.y), maxf(hit_size.z, min_hit.z))
        _add_hit_area(parent, node_name + "HitArea", hit_center, hit_size, hit_label)

func _place_model(path: String, parent: Node3D, node_name: String, pos: Vector3, rot: Vector3, scale_value: float) -> Node3D:
    var model := _instantiate_model(path)
    if model == null or parent == null:
        return null
    model.name = node_name
    model.scale = Vector3.ONE * scale_value
    model.rotation = rot
    model.position = pos
    parent.add_child(model)
    return model

func _install_table_model() -> void:
    var patient_root := get_node_or_null("Patient")
    var model := _place_model(MODEL_TABLE, patient_root as Node3D, "TableModel", Vector3.ZERO, Vector3(0.0, -PI * 0.5, 0.0), TABLE_MODEL_SCALE)
    if model == null:
        return
    _hide_visuals(patient_root, ["OperatingTable", "Mattress", "Pillow"])
    _hide_by_name_part(patient_root, ["TableLeg"])
    table_model_installed = true
    table_top_y = TABLE_PAD_TOP_Y
    patient_head_top_x = TABLE_HEAD_TOP_X

func _install_light_model() -> void:
    var room_root := get_node_or_null("OperatingRoom")
    var model := _place_model(MODEL_LIGHT, room_root as Node3D, "SurgicalLightModel", Vector3(0.0, 5.6, -0.5), Vector3.ZERO, 1.8)
    if model == null:
        return
    _hide_visuals(room_root, ["SurgicalLightMount", "SurgicalLight"])
    _hide_by_name_part(room_root, ["LightBulb"])

func _install_trolley_and_instruments() -> void:
    var equipment_root := get_node_or_null("AnesthesiaEquipment") as Node3D
    var trolley := _place_model(MODEL_TROLLEY, equipment_root, "TrolleyModel", Vector3(-1.7, 0.0, 2.0), Vector3(0.0, PI, 0.0), 1.35)
    if trolley == null:
        return
    _remove_named(equipment_root, ["TrolleyTop", "TrolleyTopPhysics", "TrolleyTopHitArea", "TrolleyLeg1", "TrolleyLeg1Physics",
        "TrolleyLeg2", "TrolleyLeg2Physics", "LaryngoscopeHandle", "LaryngoscopeHandlePhysics", "LaryngoscopeHandleHitArea",
        "TubePack", "TubePackPhysics", "TubePackHitArea"])
    _add_model_collision(equipment_root, "TrolleyModel", trolley, "Malzeme arabası", true, 1.20)
    var tray_y := 0.93 * 1.35 + 0.02
    var scope := _place_model(MODEL_LARYNGOSCOPE, equipment_root, "LaryngoscopeModel", Vector3(-1.55, tray_y + 0.01, 2.0), Vector3(0.0, 0.0, PI * 0.5), 1.0)
    if scope != null:
        _add_model_collision(equipment_root, "LaryngoscopeModel", scope, "Laringoskop", false, 1000.0, Vector3(0.22, 0.20, 0.22))
    var tube := _place_model(MODEL_ETT, equipment_root, "EndotrachealTubeModel", Vector3(-1.90, tray_y, 1.85), Vector3.ZERO, 1.0)
    if tube != null:
        _add_model_collision(equipment_root, "EndotrachealTubeModel", tube, "Endotrakeal tüp", false, 1000.0, Vector3(0.22, 0.20, 0.40))
    # Additional airway props resting on the trolley & workstation
    _place_model(MODEL_FACE_MASK, equipment_root, "FaceMaskProp", Vector3(-1.46, tray_y, 2.12), Vector3(0.0, 0.55, 0.0), 0.48)
    _place_model(MODEL_BVM, equipment_root, "BVMProp", Vector3(-1.82, tray_y, 2.15), Vector3(0.0, -0.35, 0.0), 0.45)
    _place_model(MODEL_CIRCUIT, equipment_root, "BreathingCircuitProp", Vector3(-2.62, 1.18, 0.42), Vector3(0.0, 0.4, 0.0), 0.72)

func _install_iv_model() -> void:
    var equipment_root := get_node_or_null("AnesthesiaEquipment") as Node3D
    var iv := _place_model(MODEL_IV, equipment_root, "IVStandModel", Vector3(2.5, 0.0, 1.4), Vector3.ZERO, 1.55)
    if iv == null:
        return
    _remove_named(equipment_root, ["IVPole", "IVPolePhysics", "IVBag", "IVBagPhysics", "IVBagHitArea"])
    _add_model_collision(equipment_root, "IVStandModel", iv, "Serum askısı", false)

func _install_decor_models() -> void:
    var equipment_root := get_node_or_null("AnesthesiaEquipment") as Node3D
    var mayo := _place_model(MODEL_MAYO, equipment_root, "MayoStandModel", Vector3(1.2, 0.0, 1.55), Vector3.ZERO, 1.15)
    if mayo != null:
        _add_model_collision(equipment_root, "MayoStandModel", mayo, "", true)
    var suction := _place_model(MODEL_SUCTION, equipment_root, "SuctionModel", Vector3(-4.2, 0.0, 0.9), Vector3(0.0, PI, 0.0), 1.3)
    if suction != null:
        _add_model_collision(equipment_root, "SuctionModel", suction, "", true)
    var cylinder := _place_model(MODEL_CYLINDER, equipment_root, "OxygenCylinderModel", Vector3(-4.5, 0.0, -0.4), Vector3(0.0, PI, 0.0), 1.3)
    if cylinder != null:
        _add_model_collision(equipment_root, "OxygenCylinderModel", cylinder, "", true)
    # Wall gas panel on the left wall, facing into the room (+X).
    _place_model(MODEL_GAS, equipment_root, "WallGasOutletsModel", Vector3(-6.86, 1.7, 0.2), Vector3(0.0, -PI * 0.5, 0.0), 1.6)
    # Portable Ultrasound Cart (USG) parked near the patient's right side for regional blocks.
    var usg := _place_model(MODEL_USG_CART, equipment_root, "USGCartModel", Vector3(2.85, 0.0, 2.05), Vector3(0.0, -2.35, 0.0), 1.15)
    if usg != null:
        _add_model_collision(equipment_root, "USGCartModel", usg, "USG Cihazı", true, 1000.0, Vector3(0.65, 1.25, 0.65))

func _install_patient_model() -> void:
    var model := _instantiate_model(MODEL_PATIENT)
    var patient_root := get_node_or_null("Patient")
    if model == null or patient_root == null:
        return
    # Hide the procedural body but keep the table, mattress, colliders and hit areas.
    _hide_visuals(patient_root, ["PatientTorso", "PatientNeck", "PatientShoulders", "PatientHead", "PatientNose",
        "PatientPelvis", "LeftArm", "RightArm", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot", "ECGElectrode"])
    model.name = "PatientModel"
    model.scale = Vector3.ONE * PATIENT_MODEL_SCALE
    # Model: head at +Z, face up (+Y), feet at -Z. Room: head towards -X.
    model.rotation = Vector3(0.0, -PI * 0.5, 0.0)
    model.position = Vector3(patient_head_top_x + 1.135 * PATIENT_MODEL_SCALE, table_top_y, 0.0)
    patient_root.add_child(model)
    patient_model = model
    var pillow := patient_root.get_node_or_null("Pillow")
    if pillow is Node3D and not table_model_installed:
        (pillow as Node3D).position = Vector3(patient_head_top_x + 0.225 * PATIENT_MODEL_SCALE, 1.17, 0.0)
    var thorax := model.find_child("Thorax_BREATHING_PART", true, false)
    if thorax is MeshInstance3D:
        thorax_node = thorax as MeshInstance3D
        thorax_center = thorax_node.get_aabb().get_center()
    models_loaded = true

func _install_workstation_model() -> void:
    var model := _instantiate_model(MODEL_WORKSTATION)
    var equipment_root := get_node_or_null("AnesthesiaEquipment")
    if model == null or equipment_root == null:
        return
    _hide_visuals(equipment_root, ["AnesthesiaWorkstation", "MachineDisplay", "MachineScreenGlow", "MachineScreenBar",
        "FlowmeterPanel", "FlowTube", "Absorber", "VentilatorBellowsHousing", "WorkstationWheel1", "WorkstationWheel2"])
    model.name = "WorkstationModel"
    model.scale = Vector3.ONE * WORKSTATION_MODEL_SCALE
    model.rotation = Vector3(0.0, PI, 0.0)    # model front is -Z; the player stands at +Z
    model.position = Vector3(-3.0, 0.0, 0.2)
    equipment_root.add_child(model)
    vent_screen_material = _make_screen_material("vent")
    _apply_screen(model, "Display_Black_Panel", vent_screen_material)
    bellows_top_cap = model.find_child("Bellows_Top_Cap", true, false) as MeshInstance3D
    var base_node := model.find_child("Bellows_Base", true, false) as MeshInstance3D
    if bellows_top_cap != null and base_node != null:
        var y_base := base_node.get_aabb().get_center().y
        var y_top := bellows_top_cap.get_aabb().get_center().y
        for i in range(1, 13):
            var rib := model.find_child("Ventilator_Bellows_Rib_%02d" % i, true, false) as MeshInstance3D
            if rib != null:
                bellows_ribs.append(rib)
                bellows_rib_frac.append(clampf((rib.get_aabb().get_center().y - y_base) / maxf(y_top - y_base, 0.001), 0.0, 1.0))

func _install_monitor_model() -> void:
    var model := _instantiate_model(MODEL_MONITOR)
    var equipment_root := get_node_or_null("AnesthesiaEquipment")
    if model == null or equipment_root == null:
        return
    _hide_visuals(equipment_root, ["PatientMonitorStand", "PatientMonitor", "MonitorScreen"])
    for label in [monitor_hr_3d, monitor_spo2_3d, monitor_bp_3d, monitor_etco2_3d]:
        if is_instance_valid(label):
            (label as Label3D).visible = false
    for bar in ecg_bars + capno_bars:
        if is_instance_valid(bar):
            bar.visible = false
    # Pedestal so the monitor does not float: top at y = 1.0.
    _box(equipment_root, "MonitorPedestal", Vector3(3.0, 0.5, -0.66), Vector3(0.8, 1.0, 0.55), _mat(Color("#cfd9dc"), 0.45))
    model.name = "MonitorModel"
    model.scale = Vector3.ONE * MONITOR_MODEL_SCALE
    model.rotation = Vector3(0.0, PI, 0.0)
    model.position = Vector3(3.0, 1.0, -0.30)   # display plane lands on the old monitor plane (z = -0.1)
    equipment_root.add_child(model)
    monitor_screen_material = _make_screen_material("patient")
    _apply_screen(model, "Monitor_Display_Flat_Surface", monitor_screen_material)

func _label3d(parent: Node3D, node_name: String, text_value: String, pos: Vector3, color: Color, size := 0.18) -> void:
    var label = Label3D.new()
    label.name = node_name
    label.text = text_value
    label.position = pos
    label.font_size = 32
    label.pixel_size = size / 32.0
    label.modulate = color
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    parent.add_child(label)

func _build_camera() -> void:
    player = CharacterBody3D.new()
    player.name = "FirstPersonPlayer"
    player.position = Vector3(-0.25, 0.05, 2.75)
    player.floor_snap_length = 0.25
    player.floor_max_angle = deg_to_rad(48.0)

    var capsule := CollisionShape3D.new()
    capsule.name = "PlayerCapsule"
    var capsule_shape := CapsuleShape3D.new()
    capsule_shape.radius = 0.36
    capsule_shape.height = 1.56
    capsule.shape = capsule_shape
    capsule.position.y = 0.78
    player.add_child(capsule)

    # Seated anesthesiologist on round 5-caster rolling medical stool!
    anesth_stool_model = _instantiate_model(MODEL_ANESTHESIOLOGIST_STOOL)
    if anesth_stool_model != null:
        anesth_stool_model.name = "AnesthesiologistStoolModel"
        anesth_stool_model.position = Vector3(0.0, 0.0, 0.0)
        player.add_child(anesth_stool_model)
        anesth_head_node = anesth_stool_model.find_child("Anesthesiologist_Head", true, false) as Node3D
        stool_wheels_node = anesth_stool_model.find_child("Stool_Base_Wheels", true, false) as Node3D

    # Camera rig mounted at seated eye height (1.33 m) with SpringArm3D so 3rd-person view never clips walls!
    camera_rig = Node3D.new()
    camera_rig.name = "SeatedCameraRig"
    camera_rig.position = Vector3(0.0, 1.33, 0.0)
    player.add_child(camera_rig)

    var spring_arm := SpringArm3D.new()
    spring_arm.name = "CameraSpringArm"
    spring_arm.margin = 0.22
    spring_arm.add_excluded_object(player.get_rid())
    camera_rig.add_child(spring_arm)

    camera = Camera3D.new()
    camera.name = "FirstPersonCamera"
    camera.current = true
    spring_arm.add_child(camera)

    # Camera-relative equipment mount: props only, deliberately no hands/arms.
    held_item_root = Node3D.new()
    held_item_root.name = "HeldEquipmentViewModel"
    held_item_root.position = Vector3(0.34, -0.25, -0.72)
    camera.add_child(held_item_root)

    add_child(player)
    _apply_camera_view_mode()
    _build_touch_controls()

func _set_upper_body_visible(vis: bool) -> void:
    if is_instance_valid(anesth_head_node):
        anesth_head_node.visible = vis
    if not is_instance_valid(anesth_stool_model):
        return
    var upper_names := [
        "Scrub_Tunic", "Scrub_VNeck", "Scrub_Shoulder_L", "Scrub_Shoulder_R",
        "Scrub_Sleeve_L", "Scrub_Sleeve_R", "Scrub_Pocket",
        "Doctor_ID_Badge", "Doctor_ID_Stripe",
        "Stethoscope_Tube", "Stethoscope_Bell",
        "Forearm_Hand_L", "Forearm_Hand_R",
    ]
    for uname in upper_names:
        var n := anesth_stool_model.find_child(uname, true, false) as Node3D
        if n != null:
            n.visible = vis

func _apply_camera_view_mode() -> void:
    if camera == null or camera_rig == null:
        return
    var spring_arm := camera_rig.get_node_or_null("CameraSpringArm") as SpringArm3D
    if third_person_stool:
        camera_rig.position = Vector3(0.0, 1.38, 0.0)
        if spring_arm != null:
            spring_arm.position = Vector3(0.38, 0.34, 0.0)
            spring_arm.rotation = Vector3(deg_to_rad(-11.0), 0.0, 0.0)
            spring_arm.spring_length = 2.08
        camera.position = Vector3.ZERO
        camera.rotation = Vector3.ZERO
        camera.fov = 72.0
        interaction_range = 4.9
        _set_upper_body_visible(true)
        if is_instance_valid(held_item_root):
            held_item_root.position = Vector3(0.32, -0.22, -0.68)
    else:
        # Elevated 1st-person view (1.56 m) with clean sightline over OR table & zero upper-body clipping/wobble!
        camera_rig.position = Vector3(0.0, 1.56, 0.0)
        if spring_arm != null:
            spring_arm.position = Vector3.ZERO
            spring_arm.rotation = Vector3.ZERO
            spring_arm.spring_length = 0.0
        camera.position = Vector3(0.0, 0.02, -0.10)
        camera.rotation = Vector3.ZERO
        camera.fov = 74.0
        interaction_range = 3.2
        _set_upper_body_visible(false)
        if is_instance_valid(anesth_stool_model):
            anesth_stool_model.position.y = 0.0
            anesth_stool_model.rotation = Vector3.ZERO
        if is_instance_valid(held_item_root):
            held_item_root.position = Vector3(0.34, -0.25, -0.72)
    camera_pitch = clampf(camera_pitch, deg_to_rad(-28.0 if third_person_stool else -78.0), deg_to_rad(42.0 if third_person_stool else 78.0))
    camera_rig.rotation.x = camera_pitch
    if camera_view_btn != null:
        camera_view_btn.text = "🪑 3. ŞAHIS" if third_person_stool else "👁 1. ŞAHIS"

func _toggle_camera_view_mode() -> void:
    AudioManagerScript.play_event("click")
    third_person_stool = not third_person_stool
    _apply_camera_view_mode()
    if selected_label != null:
        selected_label.text = "Kamera: Tekerlekli taburede 3. şahıs görünüm" if third_person_stool else "Kamera: Taburede oturur 1. şahıs görünüm (aşağı bak: taburen burada!)"

func _build_touch_controls() -> void:
    # Generous, comfortable thumb joystick in the lower-left corner for mobile & touch web.
    joystick_base = Panel.new()
    joystick_base.name = "MoveJoystickBase"
    joystick_base.anchor_left = 0.0
    joystick_base.anchor_top = 1.0
    joystick_base.anchor_right = 0.0
    joystick_base.anchor_bottom = 1.0
    joystick_base.offset_left = 28.0
    joystick_base.offset_top = -264.0
    joystick_base.offset_right = 268.0
    joystick_base.offset_bottom = -24.0
    joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var base_style := StyleBoxFlat.new()
    base_style.bg_color = Color(0.05, 0.12, 0.17, 0.58)
    base_style.set_corner_radius_all(120)
    base_style.set_border_width_all(3)
    base_style.border_color = Color(0.32, 0.86, 0.78, 0.68)
    joystick_base.add_theme_stylebox_override("panel", base_style)
    hud.add_child(joystick_base)

    # Inner ring guide for tactile visual feedback
    var inner_ring := Panel.new()
    inner_ring.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    inner_ring.offset_left = -60.0
    inner_ring.offset_top = -60.0
    inner_ring.offset_right = 60.0
    inner_ring.offset_bottom = 60.0
    inner_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var ring_style := StyleBoxFlat.new()
    ring_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
    ring_style.set_corner_radius_all(60)
    ring_style.set_border_width_all(1)
    ring_style.border_color = Color(0.65, 0.88, 0.90, 0.28)
    inner_ring.add_theme_stylebox_override("panel", ring_style)
    joystick_base.add_child(inner_ring)

    # Parent knob directly to joystick_base so screen rotations never detach it!
    joystick_knob = Panel.new()
    joystick_knob.name = "MoveJoystickKnob"
    joystick_knob.size = Vector2(92.0, 92.0)
    joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var knob_style := StyleBoxFlat.new()
    knob_style.bg_color = Color(0.42, 0.90, 0.82, 0.88)
    knob_style.set_corner_radius_all(46)
    knob_style.set_border_width_all(2)
    knob_style.border_color = Color(0.92, 1.0, 0.98, 0.90)
    joystick_knob.add_theme_stylebox_override("panel", knob_style)
    joystick_base.add_child(joystick_knob)
    call_deferred("_center_joystick_knob")
    _build_portrait_guard()

func _build_portrait_guard() -> void:
    if hud == null or hud.get_node_or_null("PortraitGuard") != null:
        return
    var guard := ColorRect.new()
    guard.name = "PortraitGuard"
    guard.color = Color(0.02, 0.055, 0.085, 0.98)
    guard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    guard.mouse_filter = Control.MOUSE_FILTER_STOP
    guard.z_index = 4000
    guard.visible = false
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    guard.add_child(center)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 14)
    center.add_child(box)
    var title := Label.new()
    title.text = "LÜTFEN CİHAZINIZI YATAY ÇEVİRİN"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 24)
    title.add_theme_color_override("font_color", Color("#5eead4"))
    box.add_child(title)
    var sub := Label.new()
    sub.text = "Anestezi Simülatörü 3D yalnızca yatay (landscape) ekranda oynanabilir.\nDevam etmek için telefonunuzu yan çevirin."
    sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    sub.custom_minimum_size.x = 340
    sub.add_theme_font_size_override("font_size", 16)
    sub.add_theme_color_override("font_color", Color("#e2eef2"))
    box.add_child(sub)
    hud.add_child(guard)
    if not get_viewport().size_changed.is_connected(_update_portrait_guard):
        get_viewport().size_changed.connect(_update_portrait_guard)
    call_deferred("_update_portrait_guard")

func _update_portrait_guard() -> void:
    if hud == null:
        return
    var guard := hud.get_node_or_null("PortraitGuard") as Control
    if guard == null:
        return
    var sz := get_viewport().get_visible_rect().size
    var is_portrait := sz.y > sz.x * 1.02
    guard.visible = is_portrait
    if is_portrait:
        _reset_joystick()
        has_look_touch = false
        look_touch_id = -1
        mouse_left_down = false
        dragging = false
    call_deferred("_center_joystick_knob")

func _center_joystick_knob() -> void:
    if joystick_base == null or joystick_knob == null:
        return
    joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5

func _update_joystick(touch_position: Vector2) -> void:
    if joystick_base == null or joystick_knob == null:
        return
    var base_center := joystick_base.global_position + joystick_base.size * 0.5
    var offset := touch_position - base_center
    var radius := 84.0
    if offset.length() > radius:
        offset = offset.normalized() * radius
    var norm := offset / radius
    if norm.length() < 0.08:
        joystick_vector = Vector2.ZERO
    else:
        joystick_vector = norm
    joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5 + offset

func _reset_joystick() -> void:
    joystick_vector = Vector2.ZERO
    has_joystick_touch = false
    joystick_touch_id = -1
    _center_joystick_knob()

func _any_overlay_open() -> bool:
    return (equipment_screen != null and equipment_screen.visible) \
        or (induction_overlay != null and induction_overlay.visible) \
        or (file_overlay != null and file_overlay.visible) \
        or (spinal_overlay != null and is_instance_valid(spinal_overlay)) \
        or (usg_overlay != null and is_instance_valid(usg_overlay)) \
        or (drug_station != null and is_instance_valid(drug_station) and drug_station.visible) \
        or (vent_panel != null and is_instance_valid(vent_panel) and vent_panel.visible) \
        or (preop_panel != null and is_instance_valid(preop_panel) and preop_panel.visible) \
        or (emergence_panel != null and is_instance_valid(emergence_panel) and emergence_panel.visible) \
        or (monitor_overlay != null and is_instance_valid(monitor_overlay) and monitor_overlay.visible) \
        or (summary_overlay != null and is_instance_valid(summary_overlay) and summary_overlay.visible) \
        or (guide_overlay != null and is_instance_valid(guide_overlay) and guide_overlay.visible) \
        or (checklist_overlay != null and is_instance_valid(checklist_overlay) and checklist_overlay.visible) \
        or (pause_menu_overlay != null and is_instance_valid(pause_menu_overlay) and pause_menu_overlay.visible)

func _process_movement(delta: float) -> void:
    if player == null or _any_overlay_open():
        if audio != null and audio.has_method("set_stool_speed"):
            audio.call("set_stool_speed", 0.0)
        return

    var keyboard := Vector2.ZERO
    if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
        keyboard.x -= 1.0
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
        keyboard.x += 1.0
    if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
        keyboard.y -= 1.0
    if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
        keyboard.y += 1.0

    var input_vector := joystick_vector
    if keyboard.length() > 0.05:
        input_vector = keyboard.normalized()

    var local_direction := Vector3(input_vector.x, 0.0, input_vector.y)
    var world_direction := player.global_transform.basis * local_direction
    world_direction.y = 0.0
    world_direction = world_direction.normalized()

    # Smooth wheeled OR stool glide physics: responsive kick-off, silky caster coast!
    var stool_max_speed := 2.65
    var target_x := world_direction.x * stool_max_speed * minf(input_vector.length(), 1.0)
    var target_z := world_direction.z * stool_max_speed * minf(input_vector.length(), 1.0)
    var rate := 7.2 if input_vector.length() > 0.05 else 4.6
    player.velocity.x = move_toward(player.velocity.x, target_x, rate * delta)
    player.velocity.z = move_toward(player.velocity.z, target_z, rate * delta)

    if not player.is_on_floor():
        player.velocity.y -= gravity_strength * delta
    elif player.velocity.y < 0.0:
        player.velocity.y = -0.5

    player.move_and_slide()

    # Animate rolling stool casters, subtle foot-scoot bob, lean, and caster floor rumble!
    var horiz_speed := Vector2(player.velocity.x, player.velocity.z).length()
    var speed_norm := clampf(horiz_speed / stool_max_speed, 0.0, 1.0)
    if audio != null and audio.has_method("set_stool_speed"):
        audio.call("set_stool_speed", speed_norm)
    if is_instance_valid(anesth_stool_model):
        if third_person_stool:
            stool_roll_phase += horiz_speed * delta * 4.2
            anesth_stool_model.position.y = sin(stool_roll_phase) * 0.008 * speed_norm
            var local_vel := player.global_transform.basis.inverse() * Vector3(player.velocity.x, 0.0, player.velocity.z)
            var target_pitch_tilt := clampf(local_vel.z * 0.025, -0.06, 0.06)
            var target_roll_tilt := clampf(-local_vel.x * 0.035, -0.08, 0.08)
            anesth_stool_model.rotation.x = lerpf(anesth_stool_model.rotation.x, target_pitch_tilt, clampf(delta * 8.0, 0.0, 1.0))
            anesth_stool_model.rotation.z = lerpf(anesth_stool_model.rotation.z, target_roll_tilt, clampf(delta * 8.0, 0.0, 1.0))
        else:
            anesth_stool_model.position.y = 0.0
            anesth_stool_model.rotation.x = 0.0
            anesth_stool_model.rotation.z = 0.0
    if is_instance_valid(stool_wheels_node) and horiz_speed > 0.05:
        stool_wheels_node.rotation.y += horiz_speed * delta * 1.15

func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var panel = PanelContainer.new()
    panel.anchor_left = 0.02
    panel.anchor_top = 0.02
    panel.anchor_right = 0.98
    panel.offset_bottom = 118
    hud.add_child(panel)
    var style = StyleBoxFlat.new()
    style.bg_color = Color(0.025,0.055,0.075,0.88)
    style.set_corner_radius_all(14)
    style.content_margin_left = 18
    style.content_margin_right = 18
    style.content_margin_top = 12
    style.content_margin_bottom = 12
    panel.add_theme_stylebox_override("panel", style)
    var col = VBoxContainer.new()
    col.add_theme_constant_override("separation", 5)
    panel.add_child(col)
    var top = HBoxContainer.new()
    top.add_theme_constant_override("separation", 8)
    col.add_child(top)
    var title = Label.new()
    title.text = "ANESTEZİ SİMÜLATÖRÜ 3D  •  VAKA %03d" % _case_number()
    title.add_theme_font_size_override("font_size", 18)
    title.add_theme_color_override("font_color", Color("#e7f2f3"))
    top.add_child(title)
    var spacer = Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top.add_child(spacer)
    status_label = Label.new()
    status_label.text = "EĞİTİM"
    status_label.add_theme_font_size_override("font_size", 13)
    status_label.add_theme_color_override("font_color", Color("#63e6aa"))
    top.add_child(status_label)
    var checklist_btn := Button.new()
    checklist_btn.name = "ChecklistHUDButton"
    checklist_btn.text = "📋 GÖREVLER"
    checklist_btn.custom_minimum_size = Vector2(126, 38)
    checklist_btn.focus_mode = Control.FOCUS_NONE
    checklist_btn.add_theme_font_size_override("font_size", 14)
    var chk_st := StyleBoxFlat.new()
    chk_st.bg_color = Color(0.08, 0.30, 0.27, 0.96)
    chk_st.border_color = Color("#4cf0b0")
    chk_st.set_border_width_all(1)
    chk_st.set_corner_radius_all(8)
    checklist_btn.add_theme_stylebox_override("normal", chk_st)
    checklist_btn.add_theme_color_override("font_color", Color.WHITE)
    checklist_btn.pressed.connect(_open_checklist)
    top.add_child(checklist_btn)
    camera_view_btn = Button.new()
    camera_view_btn.text = "🪑 3. ŞAHIS" if third_person_stool else "👁 1. ŞAHIS"
    camera_view_btn.custom_minimum_size = Vector2(114, 38)
    camera_view_btn.focus_mode = Control.FOCUS_NONE
    camera_view_btn.add_theme_font_size_override("font_size", 14)
    camera_view_btn.pressed.connect(_toggle_camera_view_mode)
    top.add_child(camera_view_btn)
    var mon_btn := Button.new()
    mon_btn.text = "🖥 MONİTÖR"
    mon_btn.custom_minimum_size = Vector2(112, 38)
    mon_btn.focus_mode = Control.FOCUS_NONE
    mon_btn.add_theme_font_size_override("font_size", 14)
    mon_btn.pressed.connect(_open_monitor_fullscreen)
    top.add_child(mon_btn)
    var menu_button := Button.new()
    menu_button.text = "☰ MENÜ"
    menu_button.custom_minimum_size = Vector2(102, 38)
    menu_button.focus_mode = Control.FOCUS_NONE
    menu_button.add_theme_font_size_override("font_size", 14)
    menu_button.pressed.connect(_on_menu_pressed.bind(menu_button))
    top.add_child(menu_button)
    var vitals = HBoxContainer.new()
    vitals.add_theme_constant_override("separation", 18)
    col.add_child(vitals)
    hr_label = _make_vital(vitals, "HR  78")
    spo2_label = _make_vital(vitals, "SpO₂  98%")
    bp_label = _make_vital(vitals, "NIBP  118/76")
    etco2_label = _make_vital(vitals, "EtCO₂  36")
    rr_label = _make_vital(vitals, "RR  14")
    temperature_label = _make_vital(vitals, "T  36.6°C")
    var bottom = HBoxContainer.new()
    col.add_child(bottom)
    stage_label = Label.new()
    stage_label.add_theme_font_size_override("font_size", 16)
    stage_label.add_theme_color_override("font_color", Color("#ffffff"))
    bottom.add_child(stage_label)
    var bottom_spacer = Control.new()
    bottom_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    bottom.add_child(bottom_spacer)
    selected_label = Label.new()
    selected_label.text = "Sol joystick: gez • Sağ tarafı sürükle: bak • Yaklaş ve dokun: etkileşim"
    selected_label.add_theme_color_override("font_color", Color("#b8cdd8"))
    selected_label.add_theme_font_size_override("font_size", 13)
    bottom.add_child(selected_label)
    inventory_label = Label.new()
    inventory_label.text = "ENVANTER: boş"
    inventory_label.add_theme_color_override("font_color", Color("#8ed9bd"))
    inventory_label.add_theme_font_size_override("font_size", 13)
    bottom.add_child(inventory_label)

    var reticle := Label.new()
    reticle.name = "InteractionReticle"
    reticle.text = "+"
    reticle.anchor_left = 0.5
    reticle.anchor_top = 0.5
    reticle.anchor_right = 0.5
    reticle.anchor_bottom = 0.5
    reticle.offset_left = -10
    reticle.offset_top = -16
    reticle.offset_right = 10
    reticle.offset_bottom = 16
    reticle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    reticle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    reticle.add_theme_font_size_override("font_size", 22)
    reticle.add_theme_color_override("font_color", Color(0.85,0.96,0.98,0.8))
    reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(reticle)

    var action_panel = PanelContainer.new()
    # Keep the lower-left corner free for the enlarged virtual movement joystick.
    action_panel.anchor_left = 0.30
    action_panel.anchor_right = 0.98
    action_panel.anchor_top = 0.82
    action_panel.anchor_bottom = 0.98
    action_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
    hud.add_child(action_panel)
    var action_style = StyleBoxFlat.new()
    action_style.bg_color = Color(0.025,0.055,0.075,0.93)
    action_style.set_corner_radius_all(14)
    action_style.content_margin_left = 14
    action_style.content_margin_right = 14
    action_style.content_margin_top = 8
    action_style.content_margin_bottom = 8
    action_panel.add_theme_stylebox_override("panel", action_style)
    var action_col = VBoxContainer.new()
    action_col.add_theme_constant_override("separation", 5)
    action_panel.add_child(action_col)
    body_label = Label.new()
    body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body_label.add_theme_color_override("font_color", Color("#c3d2da"))
    body_label.add_theme_font_size_override("font_size", 13)
    action_col.add_child(body_label)
    action_button = Button.new()
    action_button.custom_minimum_size.y = 38
    action_button.add_theme_font_size_override("font_size", 15)
    action_button.focus_mode = Control.FOCUS_NONE
    action_button.pressed.connect(_advance_stage)
    action_col.add_child(action_button)
    var note = Label.new()
    note.text = "Eğitim prototipidir; gerçek hasta yönetimi veya klinik karar desteği için kullanılamaz."
    note.add_theme_font_size_override("font_size", 10)
    note.add_theme_color_override("font_color", Color("#8298a5"))
    action_col.add_child(note)

    interaction_panel = PanelContainer.new()
    interaction_panel.name = "InteractionPanel"
    interaction_panel.anchor_left = 0.16
    interaction_panel.anchor_top = 0.12
    interaction_panel.anchor_right = 0.84
    interaction_panel.anchor_bottom = 0.88
    interaction_panel.visible = false
    interaction_panel.z_index = 20
    var modal_style := StyleBoxFlat.new()
    modal_style.bg_color = Color(0.025, 0.055, 0.075, 0.98)
    modal_style.set_corner_radius_all(18)
    modal_style.set_border_width_all(2)
    modal_style.border_color = Color("#4f8990")
    modal_style.content_margin_left = 20
    modal_style.content_margin_right = 20
    modal_style.content_margin_top = 16
    modal_style.content_margin_bottom = 16
    interaction_panel.add_theme_stylebox_override("panel", modal_style)
    hud.add_child(interaction_panel)

    var modal_col := VBoxContainer.new()
    modal_col.add_theme_constant_override("separation", 10)
    interaction_panel.add_child(modal_col)

    var modal_header := HBoxContainer.new()
    modal_col.add_child(modal_header)
    interaction_title = Label.new()
    interaction_title.add_theme_font_size_override("font_size", 21)
    interaction_title.add_theme_color_override("font_color", Color("#e8f4f5"))
    interaction_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    modal_header.add_child(interaction_title)
    var close_button := Button.new()
    close_button.text = "Kapat  X"
    close_button.focus_mode = Control.FOCUS_NONE
    close_button.pressed.connect(_close_interaction)
    modal_header.add_child(close_button)

    interaction_description = Label.new()
    interaction_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    interaction_description.add_theme_font_size_override("font_size", 15)
    interaction_description.add_theme_color_override("font_color", Color("#c1d2d9"))
    modal_col.add_child(interaction_description)

    var divider := HSeparator.new()
    modal_col.add_child(divider)
    var modal_scroll := ScrollContainer.new()
    modal_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    modal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    modal_col.add_child(modal_scroll)
    var modal_actions := VBoxContainer.new()
    modal_actions.name = "ModalActions"
    modal_actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    modal_actions.add_theme_constant_override("separation", 8)
    modal_scroll.add_child(modal_actions)

func _make_vital(parent: HBoxContainer, value: String) -> Label:
    var label = Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", 16)
    label.add_theme_color_override("font_color", Color("#61e0a5"))
    parent.add_child(label)
    return label

func _update_stage() -> void:
    if simulation_manager != null:
        simulation_manager.set_case_stage(_sim_stage())
    var data = stages[stage_index]
    stage_label.text = "AŞAMA %d / %d   •   %s" % [stage_index+1, stages.size(), data.title]
    status_label.text = "VAKA DEVAM EDİYOR" if stage_index > 0 else "EĞİTİM MODU"
    _refresh_stage_text()
    if equipment_screen != null:
        _refresh_patient_checklist()

func _case_number() -> int:
    var data: Dictionary = CaseDataScript.get_case(case_id)
    return int(data.get("number", 1))

func _is_emergence_case() -> bool:
    return case_id in ["case_001", "case_003", "case_004"]

func _is_emergence_stage() -> bool:
    return _is_emergence_case() and stage_index == stages.size() - 1

func _procedure_unlocked() -> bool:
    match case_id:
        "case_002", "case_005":
            return stage_index >= 1
        "case_003", "case_004":
            return stage_index >= 2
        _:
            return _can_intubate()

func _refresh_procedure_button(button: Button) -> void:
    var unlocked := _procedure_unlocked()
    button.disabled = not unlocked
    match case_id:
        "case_002":
            button.text = "3D SPİNAL ANESTEZİ UYGULAMASINI BAŞLAT" if unlocked else "KİLİTLİ • önce preoperatif değerlendirmeyi tamamla"
        "case_004":
            button.text = "3D LMA YERLEŞTİRME & OSKÜLTASYON" if unlocked else "KİLİTLİ • önce preop ve indüksiyon hazırlığı"
        "case_005":
            button.text = "USG FEMORAL SİNİR BLOĞUNU BAŞLAT" if unlocked else "KİLİTLİ • önce preoperatif değerlendirmeyi tamamla"
        "case_003":
            button.text = "3D ENTÜBASYON & OSKÜLTASYONU AÇ" if unlocked else "KİLİTLİ • önce indüksiyon hazırlığını tamamla"
        _:
            button.text = "3D ENTÜBASYON & OSKÜLTASYONU AÇ" if unlocked else "KİLİTLİ • önce blok değerlendirmesi ve genel anestezi planı"

func _on_procedure_button_pressed() -> void:
    match case_id:
        "case_002":
            _open_spinal_training()
        "case_005":
            _open_usg_training()
        _:
            _open_induction_training()

func _is_block_stage() -> bool:
    return (case_id == "case_001" and stage_index == 1) \
        or (case_id == "case_002" and stage_index == 2) \
        or (case_id == "case_005" and stage_index == 2)

func _sim_stage() -> int:
    match case_id:
        "case_002":
            var mapping := [0, 0, 1, 5]
            return int(mapping[mini(stage_index, mapping.size() - 1)])
        "case_003", "case_004":
            var mapping_ga := [0, 2, 3, 4, 5]
            return int(mapping_ga[mini(stage_index, mapping_ga.size() - 1)])
        "case_005":
            var mapping_usg := [0, 0, 1, 5]
            return int(mapping_usg[mini(stage_index, mapping_usg.size() - 1)])
        _:
            return stage_index

func _can_intubate() -> bool:
    if case_id in ["case_003", "case_004"]:
        return stage_index >= 2
    return stage_index >= 3

func _preop_missing() -> Array:
    var m: Array = []
    var checked := 0
    for state in patient_check_states:
        if state:
            checked += 1
    if checked < 3:
        m.append("hasta kontrol listesi (%d/3)" % checked)
    if not patient_file_opened:
        m.append("hasta dosyasını oku (masadaki kağıt)")
    if not _preop_complete():
        m.append("ön değerlendirme ve ekipman kontrolünü tamamla (hasta dosyası → ön değerlendirme)")
    return m

func _stage_missing() -> Array:
    var missing: Array = []
    if stage_index == 0:
        return _preop_missing()
    match case_id:
        "case_002":
            match stage_index:
                1:
                    if not spinal_done:
                        if not _has_syringe_of(["bupivacaine_spinal"]):
                            missing.append("spinal ilacı hazırla (ilaç dolabı → Bupivakain spinal)")
                        missing.append("spinal uygulamayı tamamla (hasta → spinal uygulamayı başlat)")
                2:
                    if not block_assessed:
                        missing.append("blok seviyesini değerlendir")
                    if not monitor_inspected:
                        missing.append("hasta monitörünü incele (🖥 MONİTÖR veya 3D monitör)")
                    if simulation_manager != null and float(simulation_manager.patient.systolic_bp) < 90.0:
                        missing.append("hipotansiyonu tedavi et (IV sıvı bolusu / efedrin / fenilefrin)")
            return missing
        "case_003":
            match stage_index:
                1:
                    if not ("Laringoskop" in inventory_items):
                        missing.append("laringoskopu al")
                    if not ("Endotrakeal tüp" in inventory_items):
                        missing.append("endotrakeal tüpü al")
                    if not _has_syringe_of(["propofol", "etomidate", "ketamine"]):
                        missing.append("uyutucu ajan şırıngası hazırla (ilaç dolabı)")
                    if not _has_syringe_of(["rocuronium", "succinylcholine"]):
                        missing.append("kas gevşetici şırıngası hazırla (ilaç dolabı)")
                2:
                    if not airway_path_correct:
                        missing.append("hastayı 3D entübe et ve oskültasyon yap (hasta → 3D entübasyon)")
                    elif not _machine_ventilating():
                        missing.append("devreyi tüpe bağla ve ventilatörü başlat (anestezi cihazı ekranı)")
                3:
                    if not monitor_inspected:
                        missing.append("hasta monitörünü incele (🖥 MONİTÖR)")
                    if simulation_manager != null and float(simulation_manager.patient.total_hypnosis()) < 0.5:
                        missing.append("anestezi idamesini sağla: sevofluranı aç (ventilatör paneli)")
            return missing
        "case_004":
            match stage_index:
                1:
                    if not _has_syringe_of(["propofol", "etomidate", "ketamine"]):
                        missing.append("uyutucu ajan (Propofol) şırıngası hazırla (ilaç dolabı)")
                2:
                    if not airway_path_correct:
                        missing.append("3D LMA yerleştir ve oskültasyon yap (hasta → 3D LMA)")
                    elif not _machine_ventilating():
                        missing.append("devreyi LMA'ya bağla ve ventilatörü başlat (ventilatör paneli)")
                3:
                    if not monitor_inspected:
                        missing.append("hasta monitörünü incele (🖥 MONİTÖR)")
                    if simulation_manager != null and float(simulation_manager.patient.total_hypnosis()) < 0.5:
                        missing.append("anestezi idamesini sağla: sevofluranı aç (ventilatör paneli)")
            return missing
        "case_005":
            match stage_index:
                1:
                    if not usg_block_done:
                        if not _has_syringe_of(["bupivacaine_block"]):
                            missing.append("periferik blok ilacı hazırla (ilaç dolabı → Bupivakain %0,25)")
                        missing.append("USG femoral sinir bloğunu uygula (USG cihazı veya hasta)")
                2:
                    if not block_assessed:
                        missing.append("femoral blok duyu kontrolünü yap")
                    if not monitor_inspected:
                        missing.append("hasta monitörünü incele (LAST güvenliği)")
            return missing
        _:
            match stage_index:
                1:
                    if not block_assessed:
                        missing.append("blok seviyesini değerlendir")
                2:
                    if not ("Laringoskop" in inventory_items):
                        missing.append("laringoskopu al")
                    if not ("Endotrakeal tüp" in inventory_items):
                        missing.append("endotrakeal tüpü al")
                    if not _has_syringe_of(["propofol", "etomidate", "ketamine"]):
                        missing.append("uyutucu ajan şırıngası hazırla (ilaç dolabı)")
                    if not _has_syringe_of(["rocuronium", "succinylcholine"]):
                        missing.append("kas gevşetici şırıngası hazırla (ilaç dolabı)")
                3:
                    if not airway_path_correct:
                        missing.append("hastayı 3D entübe et ve oskültasyon yap (hasta → 3D entübasyon)")
                    elif not _machine_ventilating():
                        missing.append("devreyi tüpe bağla ve ventilatörü başlat (anestezi cihazı ekranı)")
                4:
                    if not monitor_inspected:
                        missing.append("hasta monitörünü incele (🖥 MONİTÖR)")
                    if simulation_manager != null and float(simulation_manager.patient.total_hypnosis()) < 0.5:
                        missing.append("anestezi idamesini sağla: sevofluranı aç (anestezi cihazı ekranı)")
            return missing

func _refresh_stage_text() -> void:
    if body_label == null or action_button == null:
        return
    var data = stages[stage_index]
    var text: String = data.body
    var missing := _stage_missing()
    if _is_emergence_stage():
        if extubation_done:
            text += "\n▸ ✓ Uyandırma ve ekstübasyon/çıkarma tamamlandı — klinik vaka özetini açabilirsin."
        elif guided_hints:
            text += "\n▸ Uyandırma panelini açarak gazı kes, TOF kontrol et ve güvenle ekstübe et."
    elif stage_index >= stages.size() - 1:
        text += "\n▸ Son aşama: vakayı tamamlayınca klinik özet açılır."
    elif _is_block_stage() and not block_assessed:
        if guided_hints:
            text += "\n▸ Önce blok değerlendirmesini yap."
    elif not missing.is_empty():
        if guided_hints:
            text += "\n▸ Gerekli: " + "; ".join(PackedStringArray(missing))
    else:
        text += "\n▸ Hazır: sonraki aşamaya geçebilirsin."
    body_label.text = text
    var button_text: String = data.button if stage_index < stages.size() - 1 else "Vaka özetini aç"
    if _is_emergence_stage():
        button_text = "Vaka özetini aç" if extubation_done else str(data.button)
    elif _is_block_stage() and block_assessed:
        if case_id == "case_001":
            button_text = "Genel anesteziye geçmeye karar ver"
        elif case_id == "case_005":
            button_text = "Blok takibini tamamla"
        else:
            button_text = "Blok takibini tamamla"
    action_button.text = button_text
    var blocked := not missing.is_empty() and not _is_block_stage() and stage_index < stages.size() - 1
    action_button.modulate = Color(1.0, 1.0, 1.0, 0.6) if blocked else Color(1.0, 1.0, 1.0, 1.0)

func _modal_actions_cleared() -> VBoxContainer:
    interaction_panel.visible = true
    _bring_overlay_to_front(interaction_panel)
    var actions := interaction_panel.find_child("ModalActions", true, false) as VBoxContainer
    for child in actions.get_children():
        child.queue_free()
    return actions

func _show_spinal_block_assessment() -> void:
    var level := 99.0
    if simulation_manager != null:
        level = float(simulation_manager.patient.spinal_level)
    interaction_title.text = "BLOK DEĞERLENDİRMESİ"
    var actions := _modal_actions_cleared()
    if level > 13.0:
        interaction_description.text = "Soğuk testi: duyusal blok yok.\nİlaç uygulanmadıysa spinal ilaç ver; uygulandıysa blok yükselirken bekle ve tekrar değerlendir."
        _add_modal_button(actions, "Kapat (daha sonra tekrar değerlendir)", _close_interaction)
        return
    var level_text := "T%d" % roundi(level) if level <= 12.0 else "L1"
    var adequate := level <= 10.5
    interaction_description.text = "Soğuk testi: %s seviyesi\nCerrahi için hedef seviye: T10\n\n%s" % [level_text,
        "Blok cerrahi için yeterli. Hemodinamiği izle." if adequate else "Blok henüz yetersiz: yükselmesi için bekle ve tekrar değerlendir."]
    if adequate:
        _add_modal_button(actions, "Değerlendirmeyi kaydet", _on_block_assessment_saved)
    else:
        _add_modal_button(actions, "Kapat (daha sonra tekrar değerlendir)", _close_interaction)

func _show_usg_block_assessment() -> void:
    interaction_title.text = "FEMORAL SİNİR BLOĞU — DUYU DEĞERLENDİRMESİ"
    var actions := _modal_actions_cleared()
    var active := simulation_manager != null and bool(simulation_manager.patient.usg_block_active)
    if not active and not usg_block_done:
        interaction_description.text = "Henüz perinöral lokal anestezik uygulanmadı. Önce USG bloğunu tamamla."
        _add_modal_button(actions, "Kapat", _close_interaction)
        return
    interaction_description.text = "Soğuk & dokunma testi (anterior uyluk ve diz ön yüzü):\n• Femoral sinir dermatomunda belirgin soğuk hissi kaybı var ✓\n• Kuadriseps motor gücü azaldı ✓\n• Hasta uyanık, konuşuyor; kulak çınlaması / metalik tat / nöbet bulgusu (LAST) YOK ✓"
    _add_modal_button(actions, "Duyu kontrolünü kaydet", _on_block_assessment_saved)

func _show_block_assessment() -> void:
    if case_id == "case_002":
        _show_spinal_block_assessment()
        return
    if case_id == "case_005":
        _show_usg_block_assessment()
        return
    var data: Dictionary = CaseDataScript.get_case(GameSessionScript.current_case_id)
    var check: Dictionary = data.get("block_check", {})
    interaction_title.text = str(check.get("title", "BLOK DEĞERLENDİRMESİ"))
    interaction_description.text = "%s\n%s\n\n%s\n\n%s" % [
        str(check.get("level", "")), str(check.get("target", "")), str(check.get("finding", "")), str(check.get("decision", ""))]
    var actions := _modal_actions_cleared()
    _add_modal_button(actions, "Değerlendirmeyi kaydet", _on_block_assessment_saved)

func _on_block_assessment_saved() -> void:
    block_assessed = true
    _close_interaction()
    if case_id == "case_001":
        selected_label.text = "Blok yetersiz. Şimdi genel anesteziye geçmeye karar verebilirsin."
    elif case_id == "case_005":
        selected_label.text = "Femoral sinir bloğu başarılı! Monitörü kontrol edip vaka özetine geçebilirsin."
    else:
        selected_label.text = "Blok hedef seviyede. Hemodinamiği izlemeye devam et."
    _refresh_stage_text()

func _show_case_summary() -> void:
    if summary_overlay == null:
        summary_overlay = CaseSummaryScript.new()
        summary_overlay.name = "CaseSummaryOverlay"
        summary_overlay.connect("main_menu_requested", _go_to_main_menu)
        summary_overlay.connect("restart_requested", _restart_case)
        hud.add_child(summary_overlay)
    var info: Dictionary = CaseDataScript.get_case(case_id)
    summary_overlay.call("open_summary", info, simulation_manager, {
        "awareness_events": awareness_events,
        "airway_score": airway_final_score,
        "spinal_score": spinal_final_score,
        "usg_score": usg_final_score,
    })
    _bring_overlay_to_front(summary_overlay)

func _go_to_main_menu() -> void:
    get_tree().change_scene_to_file("res://MainMenu.tscn")

func _restart_case() -> void:
    _close_interaction()
    if summary_overlay != null:
        summary_overlay.visible = false
    if emergence_panel != null:
        emergence_panel.visible = false
    if monitor_overlay != null:
        monitor_overlay.visible = false
    _close_usg_training()
    _close_spinal_training()
    stage_index = 0
    patient_file_opened = false
    block_assessed = false
    monitor_inspected = false
    airway_path_correct = false
    airway_checklist_done = false
    airway_final_score = 0
    spinal_done = false
    spinal_final_score = 0
    usg_block_done = false
    usg_final_score = 0
    extubation_done = false
    awareness_events = 0
    awareness_reported = false
    preop_state["airway"] = {}
    preop_state["equipment"] = {}
    preop_state["wrong"] = 0
    prepared_syringes.clear()
    drug_choices.clear()
    drug_locked.clear()
    inventory_items.clear()
    _unequip_item()
    for i in range(patient_check_states.size()):
        patient_check_states[i] = false
    if is_instance_valid(patient_tube_node):
        patient_tube_node.queue_free()
    patient_tube_node = null
    if simulation_manager != null:
        simulation_manager.reset_case()
    selected_label.text = "Yeni vaka başladı."
    _update_stage()

func _advance_stage() -> void:
    if _is_block_stage() and not block_assessed:
        _show_block_assessment()
        return
    if _is_emergence_stage() and not extubation_done:
        _open_emergence_panel()
        return
    if stage_index >= stages.size() - 1:
        _show_case_summary()
        return
    var missing := _stage_missing()
    if not missing.is_empty():
        selected_label.text = "Önce tamamla: " + "; ".join(PackedStringArray(missing))
        return
    stage_index += 1
    selected_label.text = "Aşama güncellendi: " + stages[stage_index].title
    _update_stage()

# ---- patient file (paper on the Mayo stand)
func _build_case_file_overlay() -> void:
    file_overlay = CaseFileOverlayScript.new()
    file_overlay.name = "CaseFileOverlay"
    hud.add_child(file_overlay)
    file_overlay.connect("preop_requested", _open_preop_panel)

func _add_plain_box(parent: Node3D, box_name: String, pos: Vector3, box_size: Vector3, material: Material) -> void:
    var mesh := BoxMesh.new()
    mesh.size = box_size
    var node := MeshInstance3D.new()
    node.name = box_name
    node.mesh = mesh
    node.position = pos
    node.material_override = material
    parent.add_child(node)

func _build_case_file_object() -> void:
    var equipment_root := get_node_or_null("AnesthesiaEquipment") as Node3D
    if equipment_root == null:
        return
    var holder := Node3D.new()
    holder.name = "CaseFile"
    holder.position = Vector3(1.2, 1.262, 1.55)   # on the Mayo stand tray
    holder.rotation = Vector3(0.0, 0.35, 0.0)
    equipment_root.add_child(holder)
    _add_plain_box(holder, "ClipboardBoard", Vector3(0.0, 0.006, 0.0), Vector3(0.30, 0.012, 0.42), _mat(Color("#3b3f46"), 0.5))
    _add_plain_box(holder, "ClipboardPaper", Vector3(0.0, 0.0135, 0.015), Vector3(0.27, 0.003, 0.35), _mat(Color("#f2f4f0"), 0.9))
    _add_plain_box(holder, "ClipboardClip", Vector3(0.0, 0.016, -0.185), Vector3(0.10, 0.014, 0.03), _mat(Color("#c5ccd1"), 0.3))
    var title := Label3D.new()
    title.text = "HASTA DOSYASI\nVAKA %03d" % _case_number()
    title.font_size = 40
    title.pixel_size = 0.00055
    title.modulate = Color("#1c2a33")
    title.billboard = BaseMaterial3D.BILLBOARD_DISABLED
    title.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
    title.position = Vector3(0.0, 0.0166, 0.04)
    holder.add_child(title)
    _add_hit_area(holder, "CaseFileHitArea", Vector3(0.0, 0.07, 0.0), Vector3(0.46, 0.2, 0.56), "Hasta dosyası")

func _open_spinal_training() -> void:
    if not _procedure_unlocked():
        selected_label.text = "Spinal uygulama kilitli: önce preoperatif değerlendirmeyi tamamla."
        return
    if spinal_overlay != null and is_instance_valid(spinal_overlay):
        return
    if not _has_syringe_of_prepared(["bupivacaine_spinal"]):
        selected_label.text = "Önce spinal ilacı hazırla: ilaç dolabı → Bupivakain spinal (tipik 2–3 mL)."
        return
    if equipment_screen != null and equipment_screen.visible:
        _close_equipment_screen()
    spinal_overlay = Control.new()
    spinal_overlay.name = "SpinalOverlay"
    spinal_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    spinal_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    spinal_overlay.z_index = 30
    var backdrop := ColorRect.new()
    backdrop.color = Color("#04090d")
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    spinal_overlay.add_child(backdrop)
    var lab: Control = SpinalLabScript.new()
    lab.set("sim_manager", simulation_manager)
    lab.set("prepared_syringes", prepared_syringes)
    lab.set("guided_hints", guided_hints)
    lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    lab.connect("completed", _on_spinal_lab_completed)
    lab.connect("back_requested", _close_spinal_training)
    spinal_overlay.add_child(lab)
    hud.add_child(spinal_overlay)
    _bring_overlay_to_front(spinal_overlay)

func _close_spinal_training() -> void:
    if spinal_overlay != null and is_instance_valid(spinal_overlay):
        spinal_overlay.queue_free()
    spinal_overlay = null

func _on_spinal_lab_completed(success: bool, score: int) -> void:
    AudioManagerScript.play_event("success")
    spinal_done = success
    spinal_final_score = score
    selected_label.text = "Spinal uygulama tamamlandı. Blok takibine geçebilirsin."
    _close_spinal_training()
    _refresh_stage_text()
    if equipment_screen != null:
        _refresh_patient_checklist()

func _open_usg_training() -> void:
    if case_id == "case_005" and not _procedure_unlocked():
        selected_label.text = "USG blok kilitli: önce preoperatif değerlendirmeyi tamamla."
        return
    if usg_overlay != null and is_instance_valid(usg_overlay):
        return
    if equipment_screen != null and equipment_screen.visible:
        _close_equipment_screen()
    usg_overlay = Control.new()
    usg_overlay.name = "USGBlockOverlay"
    usg_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    usg_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    var lab: Control = UltrasoundBlockLabScript.new()
    lab.set("sim_manager", simulation_manager)
    lab.set("prepared_syringes", prepared_syringes)
    lab.set("guided_hints", guided_hints)
    lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    lab.connect("completed", _on_usg_lab_completed)
    lab.connect("back_requested", _close_usg_training)
    usg_overlay.add_child(lab)
    hud.add_child(usg_overlay)
    _bring_overlay_to_front(usg_overlay)

func _close_usg_training() -> void:
    if usg_overlay != null and is_instance_valid(usg_overlay):
        usg_overlay.queue_free()
    usg_overlay = null

func _on_usg_lab_completed(success: bool, score: int) -> void:
    AudioManagerScript.play_event("success")
    usg_block_done = success
    usg_final_score = score
    selected_label.text = "USG femoral sinir bloğu tamamlandı! Duyu ve monitör takibine geçebilirsin."
    _close_usg_training()
    _refresh_stage_text()

func _open_emergence_panel() -> void:
    if emergence_panel == null or not is_instance_valid(emergence_panel):
        emergence_panel = EmergencePanelScript.new()
        emergence_panel.name = "EmergencePanel"
        emergence_panel.set("sim_manager", simulation_manager)
        emergence_panel.connect("extubation_completed", _on_extubation_completed)
        emergence_panel.connect("drug_station_requested", func(): _open_drug_station("prep"))
        emergence_panel.connect("ventilator_requested", _open_ventilator_panel)
        hud.add_child(emergence_panel)
    emergence_panel.call("open_panel")
    _bring_overlay_to_front(emergence_panel)

func _on_extubation_completed() -> void:
    extubation_done = true
    if is_instance_valid(patient_tube_node):
        patient_tube_node.queue_free()
    patient_tube_node = null
    selected_label.text = "✓ Hasta güvenle ekstübe edildi / LMA çıkarıldı. Klinik vaka özetini açabilirsin."
    _refresh_stage_text()

func _open_monitor_fullscreen() -> void:
    AudioManagerScript.play_event("click")
    monitor_inspected = true
    _refresh_stage_text()
    if monitor_overlay == null or not is_instance_valid(monitor_overlay):
        monitor_overlay = MonitorFullscreenScript.new()
        monitor_overlay.name = "MonitorFullscreenOverlay"
        monitor_overlay.set("sim_manager", simulation_manager)
        monitor_overlay.connect("drugs_requested", func(): _open_drug_station("admin"))
        monitor_overlay.connect("vent_requested", _open_ventilator_panel)
        hud.add_child(monitor_overlay)
    monitor_overlay.call("open_monitor")
    _bring_overlay_to_front(monitor_overlay)

func _toggle_guided_hints() -> void:
    AudioManagerScript.play_event("click")
    guided_hints = not guided_hints
    if hints_toggle_btn != null:
        hints_toggle_btn.text = "💡 İPUCU: AÇIK" if guided_hints else "💡 İPUCU: KAPALI"
    var s: Dictionary = GameSettingsScript.load_settings()
    s["guided_hints"] = guided_hints
    GameSettingsScript.save_settings(s)
    _refresh_stage_text()

func _has_syringe_of_prepared(ids: Array) -> bool:
    for entry in prepared_syringes:
        var s: Dictionary = entry
        if str(s.get("drug", "")) in ids:
            return true
    return false

func _drug_weight() -> float:
    return float(CaseDataScript.get_case(case_id).get("weight_kg", 80.0))

func _build_drug_objects() -> void:
    var equipment_root := get_node_or_null("AnesthesiaEquipment") as Node3D
    if equipment_root == null:
        return
    # Medication cabinet with the vials (model if available, otherwise a plain cabinet).
    var cabinet := _place_model(MODEL_MED_CABINET, equipment_root, "MedicationCabinetModel", Vector3(-1.8, 0.555 * 1.6, -1.9), Vector3(0.0, PI, 0.0), 1.6)
    if cabinet != null:
        _add_model_collision(equipment_root, "MedicationCabinetModel", cabinet, "İlaç dolabı", true)
        var cab_box := _model_bounds(cabinet)
        var cab_top := cab_box.position.y + cab_box.size.y
        var cab_cx := cab_box.position.x + cab_box.size.x * 0.5
        var cab_cz := cab_box.position.z + cab_box.size.z * 0.5
        for vx in [-0.24, -0.15, -0.06]:
            _place_model(MODEL_VIAL, equipment_root, "VialProp_%.2f" % vx, Vector3(cab_cx + vx, cab_top, cab_cz - 0.08), Vector3.ZERO, 0.42)
        for ax in [0.06, 0.13]:
            _place_model(MODEL_AMPOULE, equipment_root, "AmpouleProp_%.2f" % ax, Vector3(cab_cx + ax, cab_top, cab_cz - 0.08), Vector3.ZERO, 0.42)
        for sx in [-0.14, 0.02, 0.18]:
            _place_model(MODEL_SYRINGE, equipment_root, "SyringeProp_%.2f" % sx, Vector3(cab_cx + sx, cab_top + 0.02, cab_cz + 0.12), Vector3(PI * 0.5, 0.18, 0.0), 0.55)
    else:
        _box(equipment_root, "MedicationCabinet", Vector3(-1.8, 0.55, -1.9), Vector3(1.0, 1.1, 0.6), _mat(Color("#cfd9dc"), 0.5), true, "İlaç dolabı")
    # Ventilator / vaporizer controls on the workstation display (in front of the machine).
    _add_hit_area(equipment_root, "VentilatorHitArea", Vector3(-3.0, 1.82, 0.62), Vector3(0.75, 0.5, 0.36), "Ventilatör paneli")
    # IV line on the patient's left forearm (opens the drug administration tab).
    var patient_root := get_node_or_null("Patient") as Node3D
    if patient_root != null:
        _add_hit_area(patient_root, "IVLineHitArea", Vector3(-0.52, 1.39, 0.36), Vector3(0.45, 0.28, 0.36), "Damar yolu (IV)")

func _ensure_drug_station() -> void:
    if drug_station != null and is_instance_valid(drug_station):
        return
    drug_station = DrugStationScript.new()
    drug_station.name = "DrugStation"
    drug_station.set("sim_manager", simulation_manager)
    drug_station.set("prepared", prepared_syringes)
    drug_station.set("choices", drug_choices)
    drug_station.set("locked", drug_locked)
    drug_station.connect("drug_given", _on_drug_given)
    hud.add_child(drug_station)

func _ensure_preop_panel() -> void:
    if preop_panel != null and is_instance_valid(preop_panel):
        return
    preop_panel = PreopPanelScript.new()
    preop_panel.name = "PreopPanel"
    preop_panel.set("state", preop_state)
    preop_panel.connect("progress_changed", _on_preop_progress)
    hud.add_child(preop_panel)

func _open_preop_panel() -> void:
    if file_overlay != null and file_overlay.visible:
        file_overlay.visible = false
    _ensure_preop_panel()
    preop_panel.call("open_panel", case_id)
    _bring_overlay_to_front(preop_panel)

func _on_preop_progress() -> void:
    _refresh_stage_text()
    if file_overlay != null and file_overlay.visible and (preop_panel == null or not preop_panel.visible):
        _open_case_file()

func _preop_complete() -> bool:
    var info: Dictionary = PreopPanelScript.completion(preop_state, case_id)
    return bool(info["complete"])

func _ensure_vent_panel() -> void:
    if vent_panel != null and is_instance_valid(vent_panel):
        return
    vent_panel = VentilatorPanelScript.new()
    vent_panel.name = "VentilatorPanel"
    vent_panel.set("sim_manager", simulation_manager)
    vent_panel.connect("settings_changed", _on_vent_settings_changed)
    hud.add_child(vent_panel)

# The two big panels are built once, a moment after the scene starts, so opening them later is instant.
func _prebuild_overlays() -> void:
    if not is_inside_tree():
        return
    await get_tree().process_frame
    if not is_inside_tree():
        return
    await get_tree().process_frame
    if not is_inside_tree():
        return
    var started := Time.get_ticks_msec()
    _ensure_drug_station()
    print("[Oyun] ilaç istasyonu hazır: %d ms" % (Time.get_ticks_msec() - started))
    if not is_inside_tree():
        return
    await get_tree().process_frame
    if not is_inside_tree():
        return
    started = Time.get_ticks_msec()
    _ensure_vent_panel()
    print("[Oyun] ventilatör paneli hazır: %d ms" % (Time.get_ticks_msec() - started))
    if not is_inside_tree():
        return
    await get_tree().process_frame
    if not is_inside_tree():
        return
    started = Time.get_ticks_msec()
    _ensure_preop_panel()
    print("[Oyun] ön değerlendirme paneli hazır: %d ms" % (Time.get_ticks_msec() - started))

func _open_drug_station(start_mode: String) -> void:
    _ensure_drug_station()
    drug_station.set("patient_weight", _drug_weight())
    drug_station.call("open_station", start_mode)
    _bring_overlay_to_front(drug_station)

func _open_ventilator_panel() -> void:
    if equipment_screen != null and equipment_screen.visible:
        _close_equipment_screen()
    _ensure_vent_panel()
    vent_panel.call("open_panel")
    _bring_overlay_to_front(vent_panel)

func _on_vent_settings_changed() -> void:
    _refresh_stage_text()

func _machine_ventilating() -> bool:
    return simulation_manager != null and bool(simulation_manager.patient.machine_ventilating())

func _open_drug_station_admin() -> void:
    _open_drug_station("admin")

func _on_drug_given(_drug_id: String, _amount: float, result: Dictionary) -> void:
    AudioManagerScript.play_event("error" if bool(result.get("critical", false)) else "inject")
    selected_label.text = str(result.get("text", ""))
    _refresh_stage_text()

func _has_syringe_of(ids: Array) -> bool:
    for entry in prepared_syringes:
        var s: Dictionary = entry
        if str(s.get("drug", "")) in ids:
            return true
    if simulation_manager != null and simulation_manager.get("patient") != null:
        for logged in simulation_manager.patient.drug_log:
            var l: Dictionary = logged
            if str(l.get("id", "")) in ids:
                return true
    return false

func _open_case_file() -> void:
    if file_overlay == null:
        return
    patient_file_opened = true
    var lines: Array = []
    lines.append("Hasta kontrol listesi: %d / 3" % patient_check_states.count(true))
    var preop_info: Dictionary = PreopPanelScript.completion(preop_state, case_id)
    lines.append("Ön değerlendirme: %d / %d  •  ekipman kontrolü: %d / %d" % [int(preop_info["airway_done"]), int(preop_info["airway_total"]), int(preop_info["equipment_done"]), int(preop_info["equipment_total"])])
    if case_id == "case_002":
        lines.append("Spinal uygulama: " + ("tamamlandı" if spinal_done else "henüz yapılmadı"))
        lines.append("Blok değerlendirmesi: " + ("yapıldı, blok yeterli" if block_assessed else "henüz yapılmadı"))
    elif case_id == "case_005":
        lines.append("USG femoral sinir bloğu: " + ("tamamlandı" if usg_block_done else "henüz yapılmadı"))
        lines.append("Duyu & LAST kontrolü: " + ("yapıldı" if block_assessed else "henüz yapılmadı"))
    else:
        if case_id == "case_001":
            lines.append("Blok değerlendirmesi: " + ("yapıldı, blok yetersiz" if block_assessed else "henüz yapılmadı"))
        var hw_lbl := "3D LMA" if case_id == "case_004" else "3D Entübasyon"
        lines.append("Hava yolu (%s): %s" % [hw_lbl, "güvene alındı" if airway_path_correct else "henüz yönetilmedi"])
        lines.append("Uyandırma & ekstübasyon: " + ("tamamlandı" if extubation_done else "henüz yapılmadı"))
    file_overlay.call("open_case", case_id, str(stages[stage_index].title), lines)
    _bring_overlay_to_front(file_overlay)
    _refresh_stage_text()

func _is_in_joystick_zone(pos: Vector2) -> bool:
    if joystick_base != null:
        var joy_rect := joystick_base.get_global_rect().grow(64.0)
        if joy_rect.has_point(pos):
            return true
    var view_size := get_viewport().get_visible_rect().size
    return pos.x < view_size.x * 0.36 and pos.y > view_size.y * 0.42

func _input(event: InputEvent) -> void:
    if _any_overlay_open() or (interaction_panel != null and interaction_panel.visible):
        return
    # Process already-claimed multi-touch fingers BEFORE GUI so dragging across HUD never breaks or sticks!
    if event is InputEventScreenDrag:
        touch_device_active = true
        last_touch_msec = Time.get_ticks_msec()
        mouse_left_down = false
        dragging = false
        if has_joystick_touch and event.index == joystick_touch_id:
            _update_joystick(event.position)
            get_viewport().set_input_as_handled()
        elif has_look_touch and event.index == look_touch_id:
            # Never trust event.relative on Web multi-touch (can jump across fingers); compute strictly from look_last!
            var touch_delta: Vector2 = event.position - look_last
            look_last = event.position
            if look_start.distance_to(event.position) >= 14.0:
                look_moved = true
            if touch_delta.length() <= 120.0:
                _apply_look(touch_delta)
            get_viewport().set_input_as_handled()
    elif event is InputEventScreenTouch and not event.pressed:
        touch_device_active = true
        last_touch_msec = Time.get_ticks_msec()
        mouse_left_down = false
        dragging = false
        if has_joystick_touch and event.index == joystick_touch_id:
            _reset_joystick()
            get_viewport().set_input_as_handled()
        elif has_look_touch and event.index == look_touch_id:
            if not look_moved and look_start.distance_to(event.position) < 20.0:
                _pick_object(event.position)
            has_look_touch = false
            look_touch_id = -1
            look_moved = false
            get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
    if _any_overlay_open() or (interaction_panel != null and interaction_panel.visible):
        if has_joystick_touch:
            _reset_joystick()
        has_look_touch = false
        look_touch_id = -1
        look_moved = false
        mouse_left_down = false
        dragging = false
        return
    if event is InputEventScreenTouch:
        touch_device_active = true
        last_touch_msec = Time.get_ticks_msec()
        mouse_left_down = false
        dragging = false
        if event.pressed:
            var in_joy := _is_in_joystick_zone(event.position)
            if in_joy:
                # Touches inside the left joystick zone NEVER hijack camera look!
                if not has_joystick_touch:
                    has_joystick_touch = true
                    joystick_touch_id = event.index
                    _update_joystick(event.position)
                get_viewport().set_input_as_handled()
            elif not has_look_touch and (not has_joystick_touch or event.index != joystick_touch_id):
                has_look_touch = true
                look_touch_id = event.index
                look_last = event.position
                look_start = event.position
                look_moved = false
                get_viewport().set_input_as_handled()
        else:
            if has_joystick_touch and event.index == joystick_touch_id:
                _reset_joystick()
                get_viewport().set_input_as_handled()
            elif has_look_touch and event.index == look_touch_id:
                if not look_moved and look_start.distance_to(event.position) < 20.0:
                    _pick_object(event.position)
                has_look_touch = false
                look_touch_id = -1
                look_moved = false
                get_viewport().set_input_as_handled()
    elif event is InputEventScreenDrag:
        touch_device_active = true
        last_touch_msec = Time.get_ticks_msec()
        mouse_left_down = false
        dragging = false
        if has_joystick_touch and event.index == joystick_touch_id:
            _update_joystick(event.position)
            get_viewport().set_input_as_handled()
        elif has_look_touch and event.index == look_touch_id:
            var touch_delta: Vector2 = event.position - look_last
            look_last = event.position
            if look_start.distance_to(event.position) >= 14.0:
                look_moved = true
            if touch_delta.length() <= 120.0:
                _apply_look(touch_delta)
            get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton:
        if event.device == InputEvent.DEVICE_ID_EMULATION:
            return
        if has_joystick_touch or has_look_touch:
            return
        if touch_device_active and Time.get_ticks_msec() - last_touch_msec < 3000:
            return
        if event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed:
                mouse_left_down = true
                mouse_left_start = event.position
            elif mouse_left_down:
                mouse_left_down = false
                if mouse_left_start.distance_to(event.position) < 12.0:
                    _pick_object(event.position)
        elif event.button_index == MOUSE_BUTTON_RIGHT:
            dragging = event.pressed
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
            camera.fov = clampf(camera.fov - 2.0, 60.0, 88.0)
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            camera.fov = clampf(camera.fov + 2.0, 60.0, 88.0)
    elif event is InputEventMouseMotion:
        if event.device == InputEvent.DEVICE_ID_EMULATION:
            return
        if has_joystick_touch or has_look_touch:
            return
        if touch_device_active and Time.get_ticks_msec() - last_touch_msec < 3000:
            return
        if dragging:
            _apply_look(event.relative)
        elif mouse_left_down and mouse_left_start.distance_to(event.position) >= 12.0:
            _apply_look(event.relative)

func _apply_look(relative_motion: Vector2) -> void:
    if player == null or camera_rig == null:
        return
    player.rotation.y -= relative_motion.x * look_sensitivity
    var min_p := deg_to_rad(-28.0 if third_person_stool else -78.0)
    var max_p := deg_to_rad(42.0 if third_person_stool else 78.0)
    camera_pitch = clampf(camera_pitch - relative_motion.y * look_sensitivity, min_p, max_p)
    camera_rig.rotation.x = camera_pitch

func _update_interaction_focus() -> void:
    if camera == null or selected_label == null or _any_overlay_open() or (interaction_panel and interaction_panel.visible):
        return
    var center := get_viewport().get_visible_rect().size * 0.5
    var ray_from := camera.project_ray_origin(center)
    var ray_dir := camera.project_ray_normal(center)
    var query := PhysicsRayQueryParameters3D.create(ray_from, ray_from + ray_dir * interaction_range)
    query.collide_with_areas = true
    query.collide_with_bodies = false
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty() and hit.collider is Area3D:
        var action_name := str(hit.collider.get_meta("action_name", "Ekipman"))
        selected_label.text = "Etkileşim: " + action_name + " • Dokun"
    elif selected_label.text.begins_with("Etkileşim:"):
        selected_label.text = "Sol joystick: hareket • Sağ tarafı sürükle: bakış • Yaklaş ve dokun: etkileşim"

func _pick_object(screen_pos: Vector2) -> void:
    if interaction_panel and interaction_panel.visible:
        return
    var ray_from := camera.project_ray_origin(screen_pos)
    var ray_direction := camera.project_ray_normal(screen_pos)
    var query := PhysicsRayQueryParameters3D.create(ray_from, ray_from + ray_direction * interaction_range)
    query.collide_with_areas = true
    query.collide_with_bodies = false
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty() or not (hit.collider is Area3D):
        return

    var distance_to_target := camera.global_position.distance_to(hit.position)
    if distance_to_target > interaction_range:
        selected_label.text = "Biraz daha yaklaş • Etkileşim mesafesi %.1f m" % interaction_range
        return

    selected_object = str(hit.collider.get_meta("action_name", "Ekipman"))
    _open_interaction(selected_object)

func _open_interaction(object_name: String) -> void:
    AudioManagerScript.play_event("click")
    if object_name == "İlaç dolabı":
        _open_drug_station("prep")
        return
    if object_name == "Damar yolu (IV)":
        _open_drug_station("admin")
        return
    if object_name == "Ventilatör paneli":
        _open_ventilator_panel()
        return
    if object_name == "Hasta dosyası":
        _open_case_file()
        return
    if object_name == "Hasta monitörü":
        _open_monitor_fullscreen()
        return
    if object_name == "USG Cihazı":
        if case_id == "case_005":
            _open_usg_training()
        else:
            var usg_actions := _modal_actions_cleared()
            interaction_title.text = "PORTATİF USG CİHAZI (12 MHz LİNEER)"
            interaction_description.text = "Rejyonal anestezi (periferik sinir bloğu) ve santral venöz kateterizasyon için taşınabilir ultrason cihazı.\nİstersen USG Femoral Sinir Bloğu eğitim ekranını şimdi de deneyimleyebilirsin."
            _add_modal_button(usg_actions, "USG Femoral Blok Ekranını Aç", func():
                _close_interaction()
                _open_usg_training())
        return
    if object_name in ["Laringoskop", "Endotrakeal tüp", "Anestezi cihazı", "Hastanın başı", "Hasta", "Ameliyat masası"]:
        _open_equipment_screen(object_name)
        return
    if interaction_panel == null:
        return
    interaction_panel.visible = true
    _bring_overlay_to_front(interaction_panel)
    interaction_title.text = object_name
    var actions := interaction_panel.find_child("ModalActions", true, false) as VBoxContainer
    for child in actions.get_children():
        child.queue_free()

    match object_name:
        "Serum askısı":
            var tot := roundi(float(simulation_manager.patient.fluid_given_ml)) if simulation_manager != null else 0
            interaction_description.text = "IV Kristaloid İnfüzyon (%0,9 NaCl / Ringer Laktat).\nBu vakada şu ana kadar verilen sıvı: %d mL." % tot
            _add_modal_button(actions, "💧 +250 mL Kristaloid Bolusu Ver", func():
                if simulation_manager != null:
                    AudioManagerScript.play_event("inject")
                    var r: Dictionary = simulation_manager.call("give_fluid_bolus", 250.0)
                    selected_label.text = str(r.get("text", ""))
                    _refresh_stage_text()
                _close_interaction())
            _add_modal_button(actions, "💧 +500 mL Kristaloid Bolusu Ver", func():
                if simulation_manager != null:
                    AudioManagerScript.play_event("inject")
                    var r: Dictionary = simulation_manager.call("give_fluid_bolus", 500.0)
                    selected_label.text = str(r.get("text", ""))
                    _refresh_stage_text()
                _close_interaction())
        "Malzeme arabası":
            interaction_description.text = "Malzeme arabasındaki temel eğitim ekipmanlarını seçebilirsin."
            _add_modal_button(actions, "Laringoskopu al", _take_inventory_item.bind("Laringoskop"))
            _add_modal_button(actions, "Endotrakeal tüpü al", _take_inventory_item.bind("Endotrakeal tüp"))
        _:
            interaction_description.text = object_name + " inceleniyor. Bu nesne için ayrıntılı etkileşim henüz eklenmedi."
            _add_modal_button(actions, "Envanteri görüntüle / ekipman seç", _show_inventory)

func _open_equipment_screen(object_name: String) -> void:
    equipment_screen_object = object_name
    patient_workspace_inventory_open = false
    if interaction_panel:
        interaction_panel.visible = false
    if equipment_screen == null:
        _build_equipment_screen()
    equipment_screen_title.text = object_name.to_upper()
    equipment_screen_status.text = "EĞİTİM ÇALIŞMA ALANI  •  VAKA %03d" % _case_number()
    var primary_action := equipment_screen.find_child("EquipmentPrimaryAction", true, false) as Button
    if primary_action:
        if object_name in ["Hastanın başı", "Hasta", "Ameliyat masası"]:
            primary_action.text = "KONTROLÜ KAYDET VE GERİ DÖN"
        elif object_name == "Anestezi cihazı":
            primary_action.text = "VENTİLATÖR PANELİNİ AÇ"
        elif object_name == "Hasta monitörü":
            primary_action.text = "AMELİYATHANEYE DÖN"
        else:
            primary_action.text = "ENVANTERE EKLE VE AMELİYATHANEYE DÖN"
    var is_patient_workspace := object_name in ["Hastanın başı", "Hasta", "Ameliyat masası"]
    var secondary_action := equipment_screen.find_child("EquipmentSecondaryAction", true, false) as Button
    if secondary_action:
        secondary_action.text = "ENVANTERİ GÖRÜNTÜLE" if is_patient_workspace else "EKİPMAN BİLGİSİ"
    if patient_checklist_row:
        patient_checklist_row.visible = is_patient_workspace
    if patient_check_status_label:
        patient_check_status_label.visible = is_patient_workspace
    if patient_inventory_row:
        patient_inventory_row.visible = false
    var induction_button := equipment_screen.find_child("InductionTrainingButton", true, false) as Button
    if induction_button:
        induction_button.visible = is_patient_workspace
    _refresh_patient_checklist()
    match object_name:
        "Laringoskop":
            equipment_screen_description.text = "Laringoskop çalışma alanı. Modeli farklı açılardan inceleyebilir, ekipman kartını okuyabilir ve envanterine ekleyebilirsin. Bu ekran klinik işlem adımları öğretmez."
        "Endotrakeal tüp":
            equipment_screen_description.text = "Endotrakeal tüp çalışma alanı. Modeli inceleyebilir ve ekipmanını envanterine ekleyebilirsin. Bu ekran klinik yerleştirme talimatı veya hasta üzerinde işlem simülasyonu sunmaz."
        "Anestezi cihazı":
            equipment_screen_description.text = "Anestezi cihazı çalışma alanı. Temsili bileşenleri incele. Kontroller yalnızca bu eğitim prototipinin görsel durumunu değiştirir."
        "Hasta monitörü":
            equipment_screen_description.text = "Hasta monitörü çalışma alanı. Görüntülenen vital bulgular senaryo için üretilmiş temsili verilerdir; gerçek ölçüm değildir."
        "Hastanın başı", "Hasta", "Ameliyat masası":
            equipment_screen_description.text = "Hasta çalışma alanı. Ekipman hazırlık kontrolünü kaydedebilir veya envanterindeki eğitim ekipmanlarını yönetebilirsin. Bu prototip gerçek hasta üzerinde işlem ya da klinik karar desteği sunmaz."
    _build_equipment_preview(object_name)
    equipment_screen.visible = true
    _bring_overlay_to_front(equipment_screen)

func _build_equipment_screen() -> void:
    equipment_screen = Control.new()
    equipment_screen.name = "FullScreenEquipmentWorkspace"
    equipment_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    equipment_screen.mouse_filter = Control.MOUSE_FILTER_STOP
    equipment_screen.z_index = 100
    hud.add_child(equipment_screen)

    var background := ColorRect.new()
    background.color = Color("#07131b")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    equipment_screen.add_child(background)

    var header := PanelContainer.new()
    header.anchor_left = 0.035
    header.anchor_top = 0.025
    header.anchor_right = 0.965
    header.anchor_bottom = 0.145
    equipment_screen.add_child(header)
    var header_style := StyleBoxFlat.new()
    header_style.bg_color = Color("#10232d")
    header_style.set_corner_radius_all(16)
    header_style.content_margin_left = 22
    header_style.content_margin_right = 18
    header_style.content_margin_top = 12
    header_style.content_margin_bottom = 12
    header.add_theme_stylebox_override("panel", header_style)

    var header_row := HBoxContainer.new()
    header_row.add_theme_constant_override("separation", 14)
    header.add_child(header_row)
    var header_col := VBoxContainer.new()
    header_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header_row.add_child(header_col)

    equipment_screen_title = Label.new()
    equipment_screen_title.text = "EKİPMAN"
    equipment_screen_title.add_theme_font_size_override("font_size", 23)
    equipment_screen_title.add_theme_color_override("font_color", Color("#eaf4f5"))
    header_col.add_child(equipment_screen_title)

    equipment_screen_status = Label.new()
    equipment_screen_status.add_theme_font_size_override("font_size", 12)
    equipment_screen_status.add_theme_color_override("font_color", Color("#66d9a8"))
    header_col.add_child(equipment_screen_status)

    var close_button := Button.new()
    close_button.text = "AMELİYATHANEYE DÖN  ✕"
    close_button.custom_minimum_size = Vector2(190, 48)
    close_button.pressed.connect(_close_equipment_screen)
    header_row.add_child(close_button)

    var preview_frame := PanelContainer.new()
    preview_frame.anchor_left = 0.035
    preview_frame.anchor_top = 0.17
    preview_frame.anchor_right = 0.965
    preview_frame.anchor_bottom = 0.48
    equipment_screen.add_child(preview_frame)
    var preview_style := StyleBoxFlat.new()
    preview_style.bg_color = Color("#0c1b24")
    preview_style.set_corner_radius_all(18)
    preview_style.content_margin_left = 8
    preview_style.content_margin_right = 8
    preview_style.content_margin_top = 8
    preview_style.content_margin_bottom = 8
    preview_frame.add_theme_stylebox_override("panel", preview_style)

    var preview_container := SubViewportContainer.new()
    preview_container.stretch = true
    preview_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    preview_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
    preview_frame.add_child(preview_container)

    equipment_preview_viewport = SubViewport.new()
    equipment_preview_viewport.name = "EquipmentPreviewViewport"
    equipment_preview_viewport.size = Vector2i(1000, 600)
    equipment_preview_viewport.own_world_3d = true
    equipment_preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    preview_container.add_child(equipment_preview_viewport)

    var footer := PanelContainer.new()
    footer.anchor_left = 0.035
    footer.anchor_top = 0.50
    footer.anchor_right = 0.965
    footer.anchor_bottom = 0.98
    equipment_screen.add_child(footer)
    var footer_style := StyleBoxFlat.new()
    footer_style.bg_color = Color("#10232d")
    footer_style.set_corner_radius_all(16)
    footer_style.content_margin_left = 18
    footer_style.content_margin_right = 18
    footer_style.content_margin_top = 12
    footer_style.content_margin_bottom = 12
    footer.add_theme_stylebox_override("panel", footer_style)

    var footer_scroll := ScrollContainer.new()
    footer_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    footer_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    footer.add_child(footer_scroll)

    var footer_col := VBoxContainer.new()
    footer_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer_col.add_theme_constant_override("separation", 8)
    footer_scroll.add_child(footer_col)

    equipment_screen_description = Label.new()
    equipment_screen_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    equipment_screen_description.add_theme_font_size_override("font_size", 14)
    equipment_screen_description.add_theme_color_override("font_color", Color("#c4d5dc"))
    footer_col.add_child(equipment_screen_description)

    patient_check_status_label = Label.new()
    patient_check_status_label.name = "PatientChecklistStatus"
    patient_check_status_label.text = "İSTEĞE BAĞLI ÖN DEĞERLENDİRME: 0 / 3"
    patient_check_status_label.add_theme_font_size_override("font_size", 13)
    patient_check_status_label.add_theme_color_override("font_color", Color("#75dfb3"))
    footer_col.add_child(patient_check_status_label)

    patient_checklist_row = HBoxContainer.new()
    patient_checklist_row.name = "PatientChecklistActions"
    patient_checklist_row.add_theme_constant_override("separation", 8)
    footer_col.add_child(patient_checklist_row)

    patient_inventory_row = HBoxContainer.new()
    patient_inventory_row.name = "PatientInventoryActions"
    patient_inventory_row.add_theme_constant_override("separation", 8)
    patient_inventory_row.visible = false
    footer_col.add_child(patient_inventory_row)

    patient_check_buttons.clear()
    var checklist_captions := [
        "Kimlik kontrol edildi",
        "Alerji bilgisi incelendi",
        "Başlangıç değerlendirmesi"
    ]
    for idx in range(checklist_captions.size()):
        var check_button := Button.new()
        check_button.name = "PatientCheck" + str(idx)
        check_button.text = "○ " + checklist_captions[idx]
        check_button.toggle_mode = true
        check_button.custom_minimum_size = Vector2(0, 42)
        check_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        check_button.add_theme_font_size_override("font_size", 12)
        check_button.pressed.connect(_toggle_patient_check.bind(idx))
        patient_checklist_row.add_child(check_button)
        patient_check_buttons.append(check_button)

    var footer_row := HBoxContainer.new()
    footer_row.add_theme_constant_override("separation", 10)
    footer_col.add_child(footer_row)

    var action := Button.new()
    action.name = "EquipmentPrimaryAction"
    action.text = "ENVANTERE EKLE VE AMELİYATHANEYE DÖN"
    action.custom_minimum_size.y = 48
    action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    action.pressed.connect(_take_equipment_from_workspace)
    footer_row.add_child(action)

    var inspect := Button.new()
    inspect.name = "EquipmentSecondaryAction"
    inspect.text = "EKİPMAN BİLGİSİ"
    inspect.custom_minimum_size = Vector2(170, 48)
    inspect.pressed.connect(_workspace_secondary_action)
    footer_row.add_child(inspect)

    var induction_button := Button.new()
    induction_button.name = "InductionTrainingButton"
    induction_button.text = "İNDÜKSİYON & HAVAYOLU EĞİTİMİ"
    induction_button.custom_minimum_size = Vector2(0, 48)
    induction_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    induction_button.pressed.connect(_on_procedure_button_pressed)
    footer_col.add_child(induction_button)

func _build_equipment_preview(object_name: String) -> void:
    if equipment_preview_viewport == null:
        return
    for child in equipment_preview_viewport.get_children():
        equipment_preview_viewport.remove_child(child)
        child.queue_free()

    var world_root := Node3D.new()
    world_root.name = "EquipmentPreviewWorld"
    equipment_preview_viewport.add_child(world_root)

    var environment_node := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color("#172d39")
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#b8d0d8")
    environment.ambient_light_energy = 0.9
    environment_node.environment = environment
    world_root.add_child(environment_node)

    var key_light := DirectionalLight3D.new()
    key_light.rotation_degrees = Vector3(-32, -28, 0)
    key_light.light_energy = 1.5
    world_root.add_child(key_light)

    var camera_preview := Camera3D.new()
    camera_preview.position = Vector3(0, 0.45, 3.25)
    camera_preview.fov = 52.0 if object_name in ["Hastanın başı", "Hasta", "Ameliyat masası"] else 70.0
    camera_preview.current = true
    world_root.add_child(camera_preview)
    if object_name in ["Hastanın başı", "Hasta", "Ameliyat masası"]:
        camera_preview.look_at(Vector3(0.0, -0.38, 0.0), Vector3.UP)

    var model_root := Node3D.new()
    model_root.name = "EquipmentModel"
    world_root.add_child(model_root)

    match object_name:
        "Laringoskop":
            _build_workspace_laryngoscope(model_root)
        "Endotrakeal tüp":
            _build_workspace_tube(model_root)
        "Anestezi cihazı":
            _build_workspace_machine(model_root)
        "Hasta monitörü":
            _build_workspace_monitor(model_root)
        "Hastanın başı", "Hasta", "Ameliyat masası":
            _build_workspace_patient(model_root)

func _workspace_material(color: Color, metallic: float = 0.0, roughness: float = 0.4) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = metallic
    material.roughness = roughness
    return material

func _workspace_box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> void:
    var mesh_node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_node.mesh = mesh
    mesh_node.material_override = material
    mesh_node.position = pos
    mesh_node.rotation = rot
    parent.add_child(mesh_node)

func _workspace_cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> void:
    var mesh_node := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh.radial_segments = 24
    mesh_node.mesh = mesh
    mesh_node.material_override = material
    mesh_node.position = pos
    mesh_node.rotation = rot
    parent.add_child(mesh_node)

func _build_workspace_laryngoscope(parent: Node3D) -> void:
    var imported := _instantiate_model(MODEL_LARYNGOSCOPE)
    if imported != null:
        imported.scale = Vector3.ONE * 4.6
        imported.rotation = Vector3(0.0, PI * 0.5, 0.0)
        imported.position = Vector3(-0.45, -0.55, 0.0)
        parent.add_child(imported)
        return
    var steel := _workspace_material(Color("#b9c8cf"), 0.82, 0.2)
    var grip := _workspace_material(Color("#17242c"), 0.25, 0.45)
    var glass := _workspace_material(Color("#9fe8d0"), 0.25, 0.18)
    _workspace_cylinder(parent, 0.12, 1.15, Vector3(-0.30, -0.05, 0), grip, Vector3(0, 0, -0.08))
    _workspace_cylinder(parent, 0.135, 0.10, Vector3(-0.30, 0.56, 0), steel)
    _workspace_box(parent, Vector3(0.16, 1.0, 0.12), Vector3(0.0, 0.82, 0), steel, Vector3(0, 0, -0.24))
    _workspace_box(parent, Vector3(0.20, 0.36, 0.14), Vector3(0.16, 1.30, 0), steel, Vector3(0, 0, -0.55))
    _workspace_box(parent, Vector3(0.10, 0.16, 0.08), Vector3(0.25, 1.40, -0.02), glass, Vector3(0, 0, -0.55))

func _build_workspace_tube(parent: Node3D) -> void:
    var imported := _instantiate_model(MODEL_ETT)
    if imported != null:
        imported.scale = Vector3.ONE * 2.9
        imported.rotation = Vector3(0.0, PI * 0.5, 0.0)
        imported.position = Vector3(-0.50, -0.20, 0.0)
        parent.add_child(imported)
        return
    var tube_material := _workspace_material(Color("#e7d9b9"), 0.0, 0.25)
    var cuff_material := _workspace_material(Color("#f4eddf"), 0.0, 0.35)
    _workspace_cylinder(parent, 0.07, 1.45, Vector3(0, 0, 0), tube_material, Vector3(0, 0, PI * 0.5))
    _workspace_cylinder(parent, 0.13, 0.12, Vector3(-0.68, 0, 0), cuff_material, Vector3(0, 0, PI * 0.5))
    _workspace_cylinder(parent, 0.085, 0.08, Vector3(0.72, 0, 0), cuff_material, Vector3(0, 0, PI * 0.5))

func _build_workspace_machine(parent: Node3D) -> void:
    var imported := _instantiate_model(MODEL_WORKSTATION)
    if imported != null:
        imported.scale = Vector3.ONE * 1.15
        imported.rotation = Vector3(0.0, PI, 0.0)
        imported.position = Vector3(0.0, -0.875, 0.0)
        parent.add_child(imported)
        if vent_screen_material != null:
            _apply_screen(imported, "Display_Black_Panel", vent_screen_material)
        return
    var body := _workspace_material(Color("#c6d4d8"), 0.15, 0.35)
    var dark := _workspace_material(Color("#14232b"), 0.1, 0.3)
    var screen := _workspace_material(Color("#163b42"), 0.1, 0.2)
    _workspace_box(parent, Vector3(1.15, 1.65, 0.62), Vector3(0, -0.05, 0), body)
    # Camera looks along -z, so all controls are placed on the +z face.
    var glow := _workspace_material(Color("#3aa6ad"), 0.0, 0.2)
    var flow := _workspace_material(Color("#dff3f5"), 0.0, 0.15)
    _workspace_box(parent, Vector3(0.92, 0.62, 0.08), Vector3(0, 0.48, 0.34), dark)
    _workspace_box(parent, Vector3(0.78, 0.46, 0.025), Vector3(0, 0.50, 0.385), screen)
    for i in range(6):
        _workspace_box(parent, Vector3(0.07, 0.10 + float(i % 3) * 0.06, 0.012), Vector3(-0.28 + i * 0.11, 0.42 + float(i % 3) * 0.03, 0.40), glow)
    _workspace_box(parent, Vector3(0.92, 0.36, 0.06), Vector3(0, 0.02, 0.33), _workspace_material(Color("#4c7786"), 0.1, 0.4))
    for i in range(3):
        _workspace_cylinder(parent, 0.035, 0.24, Vector3(-0.2 + i * 0.2, 0.02, 0.37), flow)
    _workspace_cylinder(parent, 0.18, 0.16, Vector3(-0.32, -0.55, 0.36), dark, Vector3(PI * 0.5, 0, 0))
    _workspace_cylinder(parent, 0.18, 0.16, Vector3(0.32, -0.55, 0.36), dark, Vector3(PI * 0.5, 0, 0))

func _build_workspace_monitor(parent: Node3D) -> void:
    var imported := _instantiate_model(MODEL_MONITOR)
    if imported != null:
        imported.scale = Vector3.ONE * 4.2
        imported.rotation = Vector3(0.0, PI, 0.0)
        imported.position = Vector3(0.0, -0.95, 0.0)
        parent.add_child(imported)
        if monitor_screen_material != null:
            _apply_screen(imported, "Monitor_Display_Flat_Surface", monitor_screen_material)
        return
    var casing := _workspace_material(Color("#101b22"), 0.2, 0.28)
    var display := _workspace_material(Color("#0b3135"), 0.0, 0.2)
    _workspace_box(parent, Vector3(1.7, 1.2, 0.18), Vector3(0, 0.1, 0), casing)
    _workspace_box(parent, Vector3(1.52, 0.92, 0.025), Vector3(0, 0.1, 0.105), display)
    var trace := _workspace_material(Color("#59d9a2"), 0, 0.2)
    for i in range(18):
        var hh := 0.03 if i not in [8, 9, 10] else (0.26 if i == 9 else 0.1)
        _workspace_box(parent, Vector3(0.04, hh, 0.012), Vector3(-0.7 + i * 0.08, 0.05 + hh * 0.5, 0.125), trace)
    _workspace_box(parent, Vector3(1.2, 0.02, 0.012), Vector3(0, -0.2, 0.125), _workspace_material(Color("#f0c674"), 0, 0.2))

func _build_workspace_patient(parent: Node3D) -> void:
    var imported := _instantiate_model(MODEL_PATIENT)
    if imported != null:
        imported.scale = Vector3.ONE * 0.85
        imported.rotation = Vector3(0.0, -PI * 0.5, 0.0)
        imported.position = Vector3(-0.21, -0.55, 0.0)
        parent.add_child(imported)
        return
    var skin := _workspace_material(Color("#c99480"), 0.0, 0.8)
    var gown := _workspace_material(Color("#31858c"), 0.0, 0.8)
    var mattress := _workspace_material(Color("#d5e1e4"), 0.0, 0.85)
    var frame := _workspace_material(Color("#334b59"), 0.15, 0.65)
    # Slightly enlarge the complete model so it is legible on a tablet.
    var model := Node3D.new()
    model.scale = Vector3(1.28, 1.28, 1.28)
    parent.add_child(model)
    _workspace_box(model, Vector3(3.35, 0.14, 1.18), Vector3(0, -0.69, 0), mattress)
    _workspace_box(model, Vector3(3.45, 0.16, 1.28), Vector3(0, -0.83, 0), frame)
    _workspace_box(model, Vector3(1.45, 0.36, 0.56), Vector3(-0.18, -0.40, 0), gown)
    _workspace_box(model, Vector3(0.62, 0.34, 0.56), Vector3(0.86, -0.42, 0), gown)
    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.25
    head_mesh.height = 0.50
    head.mesh = head_mesh
    head.material_override = skin
    head.position = Vector3(-1.20, -0.39, 0)
    model.add_child(head)
    # Arms at the patient's sides.
    _workspace_box(model, Vector3(0.92, 0.20, 0.22), Vector3(0.28, -0.52, -0.43), skin, Vector3(0, 0, -0.04))
    _workspace_box(model, Vector3(0.92, 0.20, 0.22), Vector3(0.28, -0.52, 0.43), skin, Vector3(0, 0, 0.04))
    # Lower limbs and feet, kept simple but clearly visible.
    _workspace_box(model, Vector3(1.02, 0.22, 0.22), Vector3(1.58, -0.52, -0.20), gown)
    _workspace_box(model, Vector3(1.02, 0.22, 0.22), Vector3(1.58, -0.52, 0.20), gown)
    _workspace_box(model, Vector3(0.28, 0.16, 0.20), Vector3(2.18, -0.54, -0.20), skin)
    _workspace_box(model, Vector3(0.28, 0.16, 0.20), Vector3(2.18, -0.54, 0.20), skin)

func _toggle_patient_check(index: int) -> void:
    if index < 0 or index >= patient_check_states.size():
        return
    patient_check_states[index] = not patient_check_states[index]
    _refresh_patient_checklist()

func _refresh_patient_checklist() -> void:
    var completed := 0
    for idx in range(patient_check_states.size()):
        if patient_check_states[idx]:
            completed += 1
        if idx < patient_check_buttons.size():
            var captions := [
                "Kimlik kontrol edildi",
                "Alerji bilgisi incelendi",
                "Başlangıç değerlendirmesi"
            ]
            patient_check_buttons[idx].button_pressed = patient_check_states[idx]
            patient_check_buttons[idx].text = ("✓ " if patient_check_states[idx] else "○ ") + captions[idx]
    if patient_check_status_label:
        patient_check_status_label.text = "İSTEĞE BAĞLI ÖN DEĞERLENDİRME: %d / 3" % completed
    var induction_button := equipment_screen.find_child("InductionTrainingButton", true, false) as Button if equipment_screen else null
    if induction_button:
        _refresh_procedure_button(induction_button)
    var primary := equipment_screen.find_child("EquipmentPrimaryAction", true, false) as Button if equipment_screen else null
    if primary:
        if equipment_screen_object in ["Hastanın başı", "Hasta", "Ameliyat masası"]:
            primary.disabled = completed < 3
            primary.text = "KONTROLÜ KAYDET  ✓" if completed == 3 else "ÖNCE GÖREVLERİ TAMAMLA (%d/3)" % completed
        else:
            primary.disabled = false

func _open_induction_training() -> void:
    if not _can_intubate():
        if selected_label:
            selected_label.text = "Entübasyon kilitli: önce blok değerlendirmesi ve genel anestezi planı tamamlanmalı."
        return
    # Keep the airway game focused: medication review lives in the drug station
    # and is not a mandatory gate before the mini-game.
    induction_stage = 3
    airway_score = 0
    airway_path_correct = false
    if induction_overlay == null:
        _build_induction_overlay()
    induction_overlay.visible = true
    _bring_overlay_to_front(induction_overlay)
    _refresh_induction_overlay()

func _build_induction_overlay() -> void:
    induction_overlay = Control.new()
    induction_overlay.name = "InductionAndAirwayTraining"
    induction_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    induction_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    induction_overlay.z_index = 220
    hud.add_child(induction_overlay)

    var bg := ColorRect.new()
    bg.color = Color("#061019")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    induction_overlay.add_child(bg)

    var shell := PanelContainer.new()
    shell.anchor_left = 0.025
    shell.anchor_top = 0.025
    shell.anchor_right = 0.975
    shell.anchor_bottom = 0.975
    induction_overlay.add_child(shell)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#10232d")
    style.set_corner_radius_all(18)
    style.content_margin_left = 18
    style.content_margin_right = 18
    style.content_margin_top = 14
    style.content_margin_bottom = 14
    shell.add_theme_stylebox_override("panel", style)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 10)
    shell.add_child(col)

    var header := HBoxContainer.new()
    col.add_child(header)
    var title := Label.new()
    title.text = "İNDÜKSİYON & HAVAYOLU LABORATUVARI"
    title.add_theme_font_size_override("font_size", 19)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(title)
    var close := Button.new()
    close.text = "KAPAT ✕"
    close.pressed.connect(func(): induction_overlay.visible = false)
    header.add_child(close)

    induction_status_label = Label.new()
    induction_status_label.add_theme_font_size_override("font_size", 12)
    induction_status_label.add_theme_color_override("font_color", Color("#72ddb3"))
    col.add_child(induction_status_label)

    var divider := HSeparator.new()
    col.add_child(divider)

    induction_body = VBoxContainer.new()
    induction_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    induction_body.add_theme_constant_override("separation", 10)
    col.add_child(induction_body)

func _refresh_induction_overlay() -> void:
    if induction_body == null:
        return
    for child in induction_body.get_children():
        induction_body.remove_child(child)
        child.queue_free()

    if induction_stage == 3:
        var is_lma := (case_id == "case_004")
        induction_status_label.text = "3D LMA YERLEŞTİRME & STETOSKOP OSKÜLTASYONU" if is_lma else "3D LARİNGOSKOPİ, ENTÜBASYON & 3 NOKTA OSKÜLTASYON"
        var airway_lab = AirwayTrainingLabScript.new()
        airway_lab.name = "AirwayTrainingLab"
        airway_lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        airway_lab.size_flags_vertical = Control.SIZE_EXPAND_FILL
        airway_lab.custom_minimum_size = Vector2(760, 440)
        airway_lab.sim_manager = simulation_manager
        airway_lab.airway_mode = "lma" if is_lma else "intubation"
        airway_lab.guided_hints = guided_hints
        airway_lab.connect("completed", Callable(self, "_on_airway_lab_completed"))
        airway_lab.connect("back_requested", Callable(self, "_on_airway_lab_back"))
        airway_lab.connect("drug_station_requested", Callable(self, "_open_drug_station_admin"))
        induction_body.add_child(airway_lab)

    else:
        induction_status_label.text = "HAVAYOLU YÖNETİMİ TAMAMLANDI"
        var result := Label.new()
        var dev_label := "3D LMA yerleşimi" if case_id == "case_004" else "3D Endotrakeal entübasyon"
        var capno_feedback := "3 nokta oskültasyon: bilateral eşit solunum sesi • Kapnografi: düzenli EtCO₂ dalgası ✓" if airway_path_correct else "Kapnografi dalgası doğrulanamadı."
        result.text = "%s TAMAMLANDI\n\n%s\n\nŞimdi ameliyathaneye dönüp devreyi anestezi cihazına bağla ve ventilatörü başlat." % [dev_label, capno_feedback]
        result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        result.add_theme_font_size_override("font_size", 18)
        induction_body.add_child(result)
        var finish := Button.new()
        finish.text = "HASTA ÇALIŞMA ALANINA DÖN"
        finish.custom_minimum_size.y = 48
        finish.pressed.connect(func(): induction_overlay.visible = false)
        induction_body.add_child(finish)

func _on_airway_lab_completed(success: bool, score: int) -> void:
    AudioManagerScript.play_event("success")
    airway_path_correct = success
    if success:
        _show_patient_tube()
    airway_score = roundi(float(score) / 100.0 * 3.0)
    airway_final_score = score
    if selected_label:
        selected_label.text = "Tüp yerleşti; ambu ile ventile ediliyor (kısa süre). Devreyi anestezi cihazına bağla ve ventilatörü başlat."
    induction_stage = 4
    _refresh_induction_overlay()
    _refresh_stage_text()

func _show_patient_tube() -> void:
    if is_instance_valid(patient_tube_node):
        return
    var patient_root := get_node_or_null("Patient")
    if patient_root == null:
        return
    patient_tube_node = Node3D.new()
    patient_tube_node.name = "PatientEndotrachealTube"
    patient_root.add_child(patient_tube_node)
    var tube := _mat(Color("#e2d6b8"), 0.3)
    var conn := _mat(Color("#6b9e78"), 0.5)
    var mouth := Vector3(patient_head_top_x + 0.285, table_top_y + 0.40, 0.0) if models_loaded else Vector3(-1.52, 1.40, 0.0)
    var p1 := mouth + Vector3(-0.08, 0.16, 0.02)
    var p2 := p1 + Vector3(-0.20, 0.10, 0.03)
    _add_tube_segment(patient_tube_node, mouth, p1, 0.016, tube)
    _add_tube_segment(patient_tube_node, p1, p2, 0.016, tube)
    _add_tube_segment(patient_tube_node, p2, p2 + Vector3(-0.08, 0.03, 0.01), 0.022, conn)

func _on_airway_lab_back() -> void:
    if induction_overlay != null:
        induction_overlay.visible = false

func _take_equipment_from_workspace() -> void:
    if equipment_screen_object == "Anestezi cihazı":
        _open_ventilator_panel()
        return
    if equipment_screen_object in ["Laringoskop", "Endotrakeal tüp"]:
        _take_inventory_item(equipment_screen_object)
    elif equipment_screen_object in ["Hastanın başı", "Hasta", "Ameliyat masası"]:
        # The checklist is optional in this prototype; do not block the user
        # from returning to the OR or opening the airway learning game.
        airway_checklist_done = true
        if selected_label:
            selected_label.text = "Hasta çalışma alanından ameliyathaneye döndün."
        if equipment_screen_status:
            equipment_screen_status.text = "ÇALIŞMA ALANI KAPATILDI  •  İSTEĞE BAĞLI KONTROLLER KORUNDU"
    _close_equipment_screen()

func _workspace_secondary_action() -> void:
    if equipment_screen_object in ["Hastanın başı", "Hasta", "Ameliyat masası"]:
        patient_workspace_inventory_open = not patient_workspace_inventory_open
        if patient_checklist_row:
            patient_checklist_row.visible = not patient_workspace_inventory_open
        if patient_check_status_label:
            patient_check_status_label.visible = not patient_workspace_inventory_open
        if patient_inventory_row:
            patient_inventory_row.visible = patient_workspace_inventory_open
            for child in patient_inventory_row.get_children():
                child.queue_free()
            if inventory_items.is_empty():
                var empty_label := Label.new()
                empty_label.text = "Envanter boş. Önce ameliyathanedeki ekipmanları seç."
                empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
                patient_inventory_row.add_child(empty_label)
            else:
                for item in inventory_items:
                    var item_button := Button.new()
                    item_button.text = item + "  •  KUŞAN"
                    item_button.custom_minimum_size.y = 42
                    item_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
                    item_button.pressed.connect(_equip_inventory_from_workspace.bind(item))
                    patient_inventory_row.add_child(item_button)
        var secondary := equipment_screen.find_child("EquipmentSecondaryAction", true, false) as Button
        if secondary:
            secondary.text = "HASTA ÇALIŞMA ALANINA DÖN" if patient_workspace_inventory_open else "ENVANTERİ GÖRÜNTÜLE"
        if patient_workspace_inventory_open and equipment_screen_description:
            equipment_screen_description.text = "Envanterindeki eğitim ekipmanlarından birini seçerek kamera önünde kuşanabilirsin."
        elif equipment_screen_description:
            equipment_screen_description.text = "Hasta çalışma alanı. Aşağıdaki üç eğitim görevini tamamla. Bu prototip gerçek hasta üzerinde işlem ya da klinik karar desteği sunmaz."
    else:
        _show_equipment_info()

func _equip_inventory_from_workspace(item_name: String) -> void:
    _equip_item(item_name)
    if equipment_screen_status:
        equipment_screen_status.text = item_name.to_upper() + " KUŞANILDI  •  EĞİTİM MODU"

func _show_equipment_info() -> void:
    if equipment_screen_description == null:
        return
    match equipment_screen_object:
        "Laringoskop":
            equipment_screen_description.text = "Laringoskop: eğitim amaçlı 3D görsel model. Ekran, model inceleme ve envanter etkileşimi sunar; gerçek uygulama basamakları içermez."
        "Endotrakeal tüp":
            equipment_screen_description.text = "Endotrakeal tüp: eğitim amaçlı 3D görsel model. Bu prototip klinik ölçü, yerleştirme veya doğrulama talimatı vermez."
        "Anestezi cihazı":
            equipment_screen_description.text = "Anestezi cihazı: temsili gövde, ekran ve kontrol parçalarından oluşan 3D model."
        "Hasta monitörü":
            equipment_screen_description.text = "Monitör: senaryoya ait temsili parametreleri gösteren 3D eğitim nesnesi."

func _close_equipment_screen() -> void:
    if equipment_screen:
        equipment_screen.visible = false
    if selected_label and not airway_checklist_done:
        selected_label.text = "Ameliyathaneye döndün • Sol joystick: hareket • Sağa sürükle: bakış"
    elif selected_label and airway_checklist_done:
        selected_label.text = "✓ Ekipman hazırlık kontrolü kaydedildi."

func _add_modal_button(parent: VBoxContainer, caption: String, callback: Callable) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size.y = 42
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(callback)
    parent.add_child(button)

func _close_interaction() -> void:
    if interaction_panel:
        interaction_panel.visible = false

func _take_inventory_item(item_name: String) -> void:
    if not inventory_items.has(item_name):
        inventory_items.append(item_name)
    _update_inventory_label()
    _equip_item(item_name)
    interaction_description.text = item_name + " envantere alındı ve kamera önünde kuşanıldı."

func _update_inventory_label() -> void:
    if inventory_label:
        inventory_label.text = "ENVANTER: " + (str(inventory_items) if not inventory_items.is_empty() else "boş")

func _show_inventory() -> void:
    if inventory_items.is_empty():
        interaction_description.text = "Envanter boş. Malzeme arabasından eğitim ekipmanı alabilirsin."
        return
    interaction_description.text = "Bir ekipman seç. El modeli olmadan kamera önünde gösterilecek."
    var actions := interaction_panel.find_child("ModalActions", true, false) as VBoxContainer
    for child in actions.get_children():
        child.queue_free()
    for item in inventory_items:
        _add_modal_button(actions, item + " kuşan", _equip_item.bind(item))
    _add_modal_button(actions, "Ekipmanı kaldır", _unequip_item)

func _equip_item(item_name: String) -> void:
    if held_item_root == null:
        return
    held_item_name = item_name
    for child in held_item_root.get_children():
        held_item_root.remove_child(child)
        child.queue_free()
    match item_name:
        "Laringoskop":
            _build_laryngoscope_viewmodel()
        "Endotrakeal tüp":
            _build_ett_viewmodel()
        _:
            held_item_name = ""
    if inventory_label:
        inventory_label.text = "ENVANTER: " + str(inventory_items) + "  |  KUŞANILAN: " + held_item_name
    if interaction_description:
        interaction_description.text = item_name + " seçildi. Ekipman kamera önünde görünüyor; el modeli yok."

func _unequip_item() -> void:
    held_item_name = ""
    if held_item_root:
        for child in held_item_root.get_children():
            held_item_root.remove_child(child)
            child.queue_free()
    _update_inventory_label()
    if interaction_description:
        interaction_description.text = "Ekipman kaldırıldı."

func _view_material(color: Color, metallic: float = 0.0, roughness: float = 0.45) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = metallic
    material.roughness = roughness
    return material

func _view_box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> void:
    var item := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    item.mesh = mesh
    item.material_override = material
    item.position = pos
    item.rotation = rot
    parent.add_child(item)

func _view_cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> void:
    var item := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh.radial_segments = 20
    item.mesh = mesh
    item.material_override = material
    item.position = pos
    item.rotation = rot
    parent.add_child(item)

func _build_laryngoscope_viewmodel() -> void:
    var imported := _instantiate_model(MODEL_LARYNGOSCOPE)
    if imported != null:
        imported.scale = Vector3.ONE * 1.9
        imported.rotation = Vector3(-0.25, PI, 0.0)    # blade points away from the camera
        imported.position = Vector3(0.0, -0.16, 0.12)
        held_item_root.add_child(imported)
        return
    var steel := _view_material(Color("#b9c6cc"), 0.82, 0.22)
    var dark := _view_material(Color("#25343c"), 0.2, 0.5)
    var handle := _view_material(Color("#18252b"), 0.12, 0.62)

    # Clearly visible, deliberately oversized first-person prop silhouette.
    _view_cylinder(held_item_root, 0.045, 0.34, Vector3(0.0, -0.02, 0.0), handle, Vector3(0.0, 0.0, -0.08))
    _view_cylinder(held_item_root, 0.052, 0.045, Vector3(0.0, 0.17, 0.0), steel)
    _view_box(held_item_root, Vector3(0.055, 0.28, 0.045), Vector3(0.045, 0.30, -0.015), steel, Vector3(0.0, 0.0, -0.30))
    _view_box(held_item_root, Vector3(0.065, 0.14, 0.055), Vector3(0.105, 0.48, -0.06), steel, Vector3(0.0, 0.0, -0.62))
    _view_box(held_item_root, Vector3(0.035, 0.075, 0.035), Vector3(0.145, 0.54, -0.09), dark, Vector3(0.0, 0.0, -0.62))

func _add_tube_segment(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> void:
    var direction := b - a
    var item := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = direction.length()
    mesh.radial_segments = 14
    item.mesh = mesh
    item.material_override = material
    item.position = (a + b) * 0.5
    item.quaternion = Quaternion(Vector3.UP, direction.normalized())
    parent.add_child(item)

func _build_ett_viewmodel() -> void:
    var imported := _instantiate_model(MODEL_ETT)
    if imported != null:
        imported.scale = Vector3.ONE * 1.35
        imported.rotation = Vector3(0.35, PI, 0.0)     # tip away from the camera, connector near the hand
        imported.position = Vector3(0.0, -0.12, 0.22)
        held_item_root.add_child(imported)
        return
    var tube := _view_material(Color("#e2d6b8"), 0.0, 0.30)
    var cuff := _view_material(Color("#f0eadb"), 0.0, 0.42)
    var marker := _view_material(Color("#6b9e78"), 0.0, 0.5)
    # Magill-style curve: proximal connector near the bottom right, distal tip curving up and away.
    var points := [
        Vector3(0.12, -0.14, 0.06),
        Vector3(0.07, -0.07, 0.00),
        Vector3(0.02, 0.00, -0.05),
        Vector3(-0.04, 0.06, -0.11),
        Vector3(-0.10, 0.10, -0.17),
        Vector3(-0.17, 0.11, -0.24)
    ]
    for i in range(points.size() - 1):
        _add_tube_segment(held_item_root, points[i], points[i + 1], 0.014, tube)
    var cuff_a: Vector3 = (points[4] as Vector3).lerp(points[5], 0.15)
    var cuff_b: Vector3 = (points[4] as Vector3).lerp(points[5], 0.75)
    _add_tube_segment(held_item_root, cuff_a, cuff_b, 0.022, cuff)
    var p0: Vector3 = points[0]
    var p1: Vector3 = points[1]
    _add_tube_segment(held_item_root, p0, p0 + (p0 - p1).normalized() * 0.05, 0.022, marker)
