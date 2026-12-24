extends Node

signal monitor_updated(values: Dictionary)
signal simulation_event(message: String)

const PatientModel = preload("res://Patient/PatientPhysiology.gd")
var patient
var case_stage := 0
var simulation_time := 0.0
var paused := false

func _ready() -> void:
    patient = PatientModel.new()
    patient.reset()

func _process(delta: float) -> void:
    if paused or patient == null:
        return
    simulation_time += delta
    patient.step(delta)
    monitor_updated.emit(patient.get_monitor_values())

func set_case_stage(stage: int) -> void:
    case_stage = stage
    match stage:
        0:
            patient.surgical_stimulus = 0.0
            patient.anesthetic_depth = 0.0
        1:
            patient.surgical_stimulus = 0.0
        2:
            # Illustrative induction-state transition, not a drug administration instruction.
            patient.anesthetic_depth = 0.45
            patient.analgesia_effect = 0.35
        3:
            patient.anesthetic_depth = 0.55
            patient.analgesia_effect = 0.45
        4:
            patient.surgical_stimulus = 0.45
            patient.hypotension_event = 0.25
            simulation_event.emit("Eğitim olayı: hemodinamik değişiklik gözleniyor.")
        5:
            patient.surgical_stimulus = 0.0
            patient.anesthetic_depth = 0.15
            patient.neuromuscular_effect = 0.0

func reset_case() -> void:
    simulation_time = 0.0
    case_stage = 0
    patient.reset()
    monitor_updated.emit(patient.get_monitor_values())

# Equipment screens can call these abstract controls in later iterations.
func set_ventilation(rate_bpm: float, tidal_volume_ml: float) -> void:
    patient.ventilation_rate = clampf(rate_bpm, 4.0, 35.0)
    patient.ventilation_volume = clampf(tidal_volume_ml, 150.0, 900.0)

func set_oxygen_fraction(value: float) -> void:
    patient.oxygen_fraction = clampf(value, 0.21, 1.0)

func set_anesthetic_state(depth: float, analgesia: float, neuromuscular_effect_value: float) -> void:
    patient.anesthetic_depth = clampf(depth, 0.0, 1.0)
    patient.analgesia_effect = clampf(analgesia, 0.0, 1.0)
    patient.neuromuscular_effect = clampf(neuromuscular_effect_value, 0.0, 1.0)

func trigger_hypoventilation(severity: float = 0.5) -> void:
    patient.hypoventilation_event = clampf(severity, 0.0, 1.0)
    simulation_event.emit("Eğitim olayı: ventilasyon azalması simüle ediliyor.")

func trigger_airway_obstruction(severity: float = 0.5) -> void:
    patient.airway_obstruction = clampf(severity, 0.0, 1.0)
    simulation_event.emit("Eğitim olayı: hava yolu açıklığı azaldı.")

func trigger_hypotension(severity: float = 0.5) -> void:
    patient.hypotension_event = clampf(severity, 0.0, 1.0)
    simulation_event.emit("Eğitim olayı: kan basıncı düşüşü simüle ediliyor.")


# --- Airway lab hooks (abstract teaching states, not clinical instructions) ---
func airway_reset() -> void:
    patient.reset_airway_only()
    monitor_updated.emit(patient.get_monitor_values())

func airway_ensure_apnea() -> void:
    # Drug-induced apnea starts by itself; this only covers the case where the effect is present but not yet flagged.
    if not patient.apnea_active:
        patient.apnea_active = true
        patient.apnea_from_drugs = true
        patient.apnea_time = 0.0

func airway_preoxygenate() -> void:
    patient.preoxygenate()
    simulation_event.emit("Eğitim olayı: preoksijenasyon — oksijen rezervi arttı.")

func airway_begin_apnea() -> void:
    patient.begin_apnea()
    simulation_event.emit("Eğitim olayı: indüksiyon durumu simüle edildi; hasta apneik, SpO₂ süresi işliyor.")

func airway_set_ventilation(mode: String) -> void:
    patient.vent_mode = mode
    if mode == "tube":
        patient.airway_device = "tube"
        patient.bag_time_left = 45.0       # manual bag ventilation; then the machine must take over
    elif mode == "lma":
        patient.airway_device = "lma"
        patient.bag_time_left = 45.0
    elif mode == "esophageal":
        patient.airway_device = "esophageal"
    elif mode == "none":
        patient.airway_device = "none"


# --- Drug & fluid system hooks ---
func set_patient_weight(kg: float) -> void:
    patient.weight_kg = kg

func give_drug(id: String, amount: float, route: String = "iv") -> Dictionary:
    var result: Dictionary = patient.give_drug(id, amount, route)
    if bool(result.get("ok", false)):
        simulation_event.emit(str(result.get("text", "")))
    return result

func give_fluid_bolus(ml: float = 250.0) -> Dictionary:
    var result: Dictionary = patient.give_fluid_bolus(ml)
    if bool(result.get("ok", false)):
        simulation_event.emit(str(result.get("text", "")))
    return result

func extubate_patient() -> Dictionary:
    var result: Dictionary = patient.extubate()
    if bool(result.get("ok", false)):
        simulation_event.emit(str(result.get("text", "")))
    monitor_updated.emit(patient.get_monitor_values())
    return result


# --- Ventilator / anaesthesia machine hooks ---
func set_vent(settings: Dictionary) -> void:
    patient.vent_on = bool(settings.get("on", patient.vent_on))
    patient.vent_connected = bool(settings.get("connected", patient.vent_connected))
    patient.vent_vt = clampf(float(settings.get("vt", patient.vent_vt)), 100.0, 1000.0)
    patient.vent_rr = clampf(float(settings.get("rr", patient.vent_rr)), 4.0, 40.0)
    patient.vent_peep = clampf(float(settings.get("peep", patient.vent_peep)), 0.0, 20.0)
    patient.fgf = clampf(float(settings.get("fgf", patient.fgf)), 0.3, 10.0)
    patient.vaporizer = clampf(float(settings.get("vaporizer", patient.vaporizer)), 0.0, 8.0)
    patient.oxygen_fraction = clampf(float(settings.get("fio2", patient.oxygen_fraction)), 0.21, 1.0)

func set_patient_height(cm: float) -> void:
    patient.height_cm = cm

