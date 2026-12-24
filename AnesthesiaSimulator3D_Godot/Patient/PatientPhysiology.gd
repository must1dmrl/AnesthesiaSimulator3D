extends RefCounted

const DrugDataScript = preload("res://Core/DrugData.gd")

# Simplified educational physiology model. Values are illustrative, not clinical predictions.
var heart_rate: float = 78.0
var systolic_bp: float = 118.0
var diastolic_bp: float = 76.0
var spo2: float = 98.0
var etco2: float = 36.0
var respiratory_rate: float = 14.0
var temperature: float = 36.6

var anesthetic_depth: float = 0.0       # 0..1 abstract effect, not a drug dose
var analgesia_effect: float = 0.0        # 0..1 abstract effect
var neuromuscular_effect: float = 0.0   # 0..1 abstract effect
var oxygen_fraction: float = 0.50       # educational setting, 0..1
var ventilation_rate: float = 14.0
var ventilation_volume: float = 450.0
var surgical_stimulus: float = 0.0      # 0..1
var airway_obstruction: float = 0.0     # 0..1
var hypotension_event: float = 0.0      # 0..1
var hypoventilation_event: float = 0.0  # 0..1

# Airway-lab (induction / apnea) state. Teaching time is accelerated; values are illustrative.
var apnea_active: bool = false
var preoxygenated: bool = false
var vent_mode: String = "none"   # none | mask | tube | esophageal
var apnea_time: float = 0.0

# Drug state (see Core/DrugData.gd). Times are accelerated teaching time.
var weight_kg: float = 80.0
var active_drugs: Array = []            # {"id", "rel", "t", "scale"}
var drug_hypnosis: float = 0.0
var drug_analgesia: float = 0.0
var drug_nmb: float = 0.0
var drug_resp: float = 0.0
var drug_sbp_pct: float = 0.0
var drug_hr_add: float = 0.0
var spinal_level: float = 99.0          # sensory level as a thoracic segment number (lower = higher block); 99 = none
var spinal_target_level: float = 99.0
var spinal_age: float = 0.0
var apnea_from_drugs: bool = false

# Ventilator and volatile maintenance (anaesthesia workstation).
const SEVO_MAC := 2.0
var airway_device: String = "none"     # none | tube | esophageal  (set by the airway lab)
var bag_time_left: float = 0.0         # manual bag ventilation after intubation (teaching seconds)
var vent_on: bool = false
var vent_connected: bool = false       # breathing circuit attached to the tracheal tube
var vent_vt: float = 500.0
var vent_rr: float = 12.0
var vent_peep: float = 5.0
var fgf: float = 2.0                   # fresh gas flow, L/min
var vaporizer: float = 0.0             # % sevoflurane in the fresh gas
var et_agent: float = 0.0              # end-tidal sevoflurane, %
var height_cm: float = 176.0
var awareness_time: float = 0.0
var awareness_flag: bool = false
var _vol_hyp: float = 0.0
var _vol_sbp: float = 0.0
var _vol_hr: float = 0.0
var _vol_resp: float = 0.0
var drug_log: Array = []

# Additional clerkship tracking & emergence / fluid / USG block state
var lowest_spo2: float = 98.0
var fluid_given_ml: float = 0.0
var fluid_sbp_bonus: float = 0.0
var reversal_given: bool = false
var extubated: bool = false
var intubation_seconds: float = 0.0
var auscultation_done: bool = false
var auscultation_result: String = ""
var usg_block_active: bool = false
var usg_block_age: float = 0.0

var _target_hr := 78.0
var _target_sbp := 118.0
var _target_dbp := 76.0
var _target_spo2 := 98.0
var _target_etco2 := 36.0
var _target_rr := 14.0

func reset() -> void:
    heart_rate = 78.0
    systolic_bp = 118.0
    diastolic_bp = 76.0
    spo2 = 98.0
    etco2 = 36.0
    respiratory_rate = 14.0
    temperature = 36.6
    anesthetic_depth = 0.0
    analgesia_effect = 0.0
    neuromuscular_effect = 0.0
    oxygen_fraction = 0.50
    ventilation_rate = 14.0
    ventilation_volume = 450.0
    surgical_stimulus = 0.0
    airway_obstruction = 0.0
    hypotension_event = 0.0
    hypoventilation_event = 0.0
    apnea_active = false
    preoxygenated = false
    vent_mode = "none"
    apnea_time = 0.0
    active_drugs.clear()
    drug_hypnosis = 0.0
    drug_analgesia = 0.0
    drug_nmb = 0.0
    drug_resp = 0.0
    drug_sbp_pct = 0.0
    drug_hr_add = 0.0
    spinal_level = 99.0
    spinal_target_level = 99.0
    spinal_age = 0.0
    apnea_from_drugs = false
    drug_log.clear()
    airway_device = "none"
    bag_time_left = 0.0
    vent_on = false
    vent_connected = false
    vent_vt = 500.0
    vent_rr = 12.0
    vent_peep = 5.0
    fgf = 2.0
    et_agent = 0.0
    vaporizer = 0.0
    awareness_time = 0.0
    awareness_flag = false
    _vol_hyp = 0.0
    _vol_sbp = 0.0
    _vol_hr = 0.0
    _vol_resp = 0.0
    lowest_spo2 = 98.0
    fluid_given_ml = 0.0
    fluid_sbp_bonus = 0.0
    reversal_given = false
    extubated = false
    intubation_seconds = 0.0
    auscultation_done = false
    auscultation_result = ""
    usg_block_active = false
    usg_block_age = 0.0

# Airway state only (used when the airway lab opens): drug effects, spinal block and vitals are kept.
func reset_airway_only() -> void:
    apnea_active = false
    apnea_from_drugs = false
    preoxygenated = false
    vent_mode = "none"
    apnea_time = 0.0
    airway_device = "none"
    bag_time_left = 0.0

func preoxygenate() -> void:
    preoxygenated = true
    oxygen_fraction = 1.0

func begin_apnea() -> void:
    apnea_active = true
    apnea_time = 0.0
    vent_mode = "none"
    anesthetic_depth = maxf(anesthetic_depth, 0.55)
    neuromuscular_effect = maxf(neuromuscular_effect, 0.9)

func tof_ratio() -> float:
    var nmb := clampf(maxf(neuromuscular_effect, drug_nmb), 0.0, 1.0)
    return clampf(1.0 - nmb, 0.0, 1.0)

func give_fluid_bolus(ml: float = 250.0) -> Dictionary:
    fluid_given_ml += ml
    fluid_sbp_bonus = minf(fluid_sbp_bonus + 11.0 * (ml / 250.0), 30.0)
    hypotension_event = maxf(hypotension_event - 0.35 * (ml / 250.0), 0.0)
    var text := "IV kristaloid bolusu verildi: +%d mL (toplam %d mL)." % [roundi(ml), roundi(fluid_given_ml)]
    drug_log.append({"id": "iv_fluid", "amount": ml, "route": "iv", "rating": "uygun"})
    return {"ok": true, "text": text, "total_ml": fluid_given_ml}

func extubate() -> Dictionary:
    var prev_device := airway_device
    vent_on = false
    vent_connected = false
    airway_device = "none"
    vent_mode = "none"
    bag_time_left = 0.0
    apnea_active = false
    apnea_from_drugs = false
    extubated = true
    anesthetic_depth = minf(anesthetic_depth, 0.12)
    oxygen_fraction = 0.80
    var device_label := "LMA çıkarıldı" if prev_device == "lma" else "Endotrakeal tüp çıkarıldı (ekstübasyon)"
    return {"ok": true, "text": "%s; hasta spontan soluyor, yüz maskesi ile O₂ veriliyor." % device_label}

# Gives a drug. amount is in the drug's own unit (mg or mcg). route: "iv", "intrathecal" or "perineural".
# Returns {"ok", "rating", "per_kg", "text", "critical"} for the UI.
func give_drug(id: String, amount: float, route: String = "iv") -> Dictionary:
    var d: Dictionary = DrugDataScript.get_drug(id)
    if d.is_empty() or amount <= 0.0:
        return {"ok": false, "text": "Geçersiz ilaç veya miktar."}
    var rating: String = DrugDataScript.rate_dose(id, amount, weight_kg)
    var needed_route := str(d.get("route", "iv"))
    var critical := false
    var text := "%s uygulandı: %s." % [str(d["short"]), DrugDataScript.describe_amount(id, amount, weight_kg)]
    if needed_route == "intrathecal" and route != "intrathecal":
        critical = true
        hypotension_event = 1.0
        hypoventilation_event = 1.0
        text = "YANLIŞ YOL: spinal lokal anestezik damar içine verildi (sistemik toksisite)!"
    elif needed_route == "perineural" and route != "perineural":
        critical = true
        hypotension_event = 0.9
        hypoventilation_event = 0.8
        text = "YANLIŞ YOL: periferik blok lokal anesteziği damar içine verildi (LAST / toksisite riski)!"
    elif needed_route == "iv" and route != "iv":
        critical = true
        hypotension_event = 0.9
        text = "YANLIŞ YOL: bu ilaç yalnızca damar içi (IV) uygulanır!"
    elif needed_route == "intrathecal":
        spinal_target_level = clampf(13.0 - (amount - 7.5) * 0.6, 3.0, 13.0)
        spinal_age = 0.0
    elif needed_route == "perineural":
        usg_block_active = true
        usg_block_age = 0.0
        analgesia_effect = maxf(analgesia_effect, 0.75)
        text = "%s perinöral enjekte edildi (%s): femoral sinir çevresinde yayılım gözlendi." % [str(d["short"]), DrugDataScript.describe_amount(id, amount, weight_kg)]
    else:
        var ref: float = DrugDataScript.reference_amount(id, weight_kg)
        active_drugs.append({"id": id, "rel": amount / ref, "t": 0.0, "scale": 1.0})
        if d.has("reverses"):
            reversal_given = true
            neuromuscular_effect = 0.0
            for entry in active_drugs:
                var e: Dictionary = entry
                if str(e["id"]) == "rocuronium":
                    e["scale"] = 0.0
            drug_nmb = 0.0
            text += " Nöromusküler blok hızla geri çevriliyor (TOF yükseliyor)."
        if rating == "tehlikeli":
            critical = true
            hypotension_event = maxf(hypotension_event, 0.8)
            hypoventilation_event = maxf(hypoventilation_event, 0.9)
            text += " Tehlikeli doz!"
    var entry := {"id": id, "amount": amount, "route": route, "rating": rating}
    drug_log.append(entry)
    return {"ok": true, "rating": rating, "critical": critical, "text": text,
        "per_kg": amount / weight_kg}

func ideal_body_weight() -> float:
    return 50.0 + 0.91 * (height_cm - 152.4)    # male formula; the teaching cases use male patients

func has_secured_airway() -> bool:
    return airway_device == "tube" or airway_device == "lma"

func machine_ventilating() -> bool:
    return vent_on and vent_connected and has_secured_airway()

func minute_ventilation() -> float:
    if machine_ventilating():
        return vent_vt * vent_rr / 1000.0
    return 500.0 * 12.0 / 1000.0       # manual bag ventilation

func peak_pressure() -> float:
    var resist := 2.5 if airway_device == "lma" else 4.0
    return vent_peep + vent_vt / 50.0 + resist

func plateau_pressure() -> float:
    return vent_peep + vent_vt / 50.0

func mac_fraction() -> float:
    return et_agent / SEVO_MAC

func total_hypnosis() -> float:
    return clampf(drug_hypnosis, 0.0, 1.5)

func bis_like() -> float:
    return clampf(98.0 - total_hypnosis() * 52.0, 25.0, 98.0)

func vent_params() -> Dictionary:
    return {
        "vt": vent_vt, "rr": vent_rr, "peep": vent_peep, "ppeak": peak_pressure(), "pplat": plateau_pressure(),
        "fio2": oxygen_fraction, "mv": minute_ventilation(), "et_agent": et_agent, "mac": mac_fraction(),
        "bis": bis_like(), "tof": tof_ratio(), "on": vent_on, "connected": vent_connected, "device": airway_device,
        "fgf": fgf, "vaporizer": vaporizer, "ibw": ideal_body_weight(), "machine": machine_ventilating()
    }

func _update_agent(delta: float) -> void:
    # Sevoflurane wash-in / wash-out through the circuit (accelerated teaching time).
    var delivering := machine_ventilating() and vaporizer > 0.0
    var target := vaporizer if delivering else 0.0
    var tau := 40.0 / clampf(fgf / 2.0, 0.3, 3.0)
    if not machine_ventilating():
        tau = 70.0
    et_agent += (target - et_agent) * (1.0 - exp(-delta / maxf(tau, 5.0)))
    et_agent = maxf(et_agent, 0.0)
    var mac := mac_fraction()
    _vol_hyp = clampf(mac * 1.1, 0.0, 1.3)
    _vol_sbp = -14.0 * mac
    _vol_hr = -4.0 * mac
    _vol_resp = 0.5 * mac

func _drug_curve(t: float, onset: float, duration: float) -> float:
    if t <= 0.0:
        return 0.0
    var rise := smoothstep(0.0, onset, t)
    var plateau := duration * 0.25
    var after := t - onset - plateau
    if after <= 0.0:
        return rise
    return rise * exp(-after * 0.693 / maxf(duration * 0.3, 1.0))

func _dose_response(rel: float) -> float:
    var r := clampf(rel, 0.0, 3.0)
    return r * r / (r * r + 0.25) * 1.25

func _update_drugs(delta: float) -> void:
    _update_agent(delta)
    var hyp := 0.0
    var analg := 0.0
    var nmb_sum := 0.0
    var resp := 0.0
    var sbp := 0.0
    var hr := 0.0
    var kept: Array = []
    for entry in active_drugs:
        var e: Dictionary = entry
        e["t"] = float(e["t"]) + delta
        var d: Dictionary = DrugDataScript.get_drug(str(e["id"]))
        if d.is_empty():
            continue
        var curve := _drug_curve(float(e["t"]), float(d["onset"]), float(d["duration"]))
        var strength := _dose_response(float(e["rel"])) * float(e["scale"]) * curve
        hyp += float(d["hyp"]) * strength
        analg += float(d["analg"]) * strength
        nmb_sum += float(d["nmb"]) * strength
        resp += float(d["resp"]) * strength
        sbp += float(d["sbp_pct"]) * strength
        hr += float(d["hr_add"]) * strength
        if float(e["t"]) < float(d["onset"]) + float(d["duration"]) * 3.0:
            kept.append(e)
    active_drugs = kept
    drug_hypnosis = clampf(hyp + _vol_hyp, 0.0, 1.5)
    drug_analgesia = clampf(analg, 0.0, 1.3)
    drug_nmb = clampf(nmb_sum, 0.0, 1.0)
    drug_resp = clampf(resp + _vol_resp, 0.0, 1.5)
    # Spinal block rises towards its target level, then stays.
    if spinal_target_level < 90.0:
        spinal_age += delta
        var progress := smoothstep(0.0, 40.0, spinal_age)
        spinal_level = lerpf(14.0, spinal_target_level, progress)
        var sympathectomy := clampf((13.0 - spinal_level) / 9.0, 0.0, 1.0)
        sbp += -30.0 * sympathectomy
        hr += -12.0 * clampf((6.0 - spinal_level) / 4.0, 0.0, 1.0)
    drug_sbp_pct = clampf(sbp + _vol_sbp, -55.0, 45.0)
    drug_hr_add = clampf(hr + _vol_hr, -45.0, 45.0)

func step(delta: float) -> void:
    _update_drugs(delta)
    var depth := clampf(anesthetic_depth, 0.0, 1.0)
    var hypnosis := clampf(maxf(anesthetic_depth, total_hypnosis()), 0.0, 1.0)
    var analgesia := clampf(maxf(analgesia_effect, drug_analgesia), 0.0, 1.0)
    var nmb := clampf(maxf(neuromuscular_effect, drug_nmb), 0.0, 1.0)
    var stimulus := clampf(surgical_stimulus, 0.0, 1.0)

    # Deterministic teaching relationships: anesthetic depth tends to lower pressure/HR;
    # inadequate analgesia or hypnosis with stimulation tends to raise HR/BP.
    var sympathetic := stimulus * (1.0 - analgesia) * (1.0 - hypnosis * 0.35)
    _target_hr = 78.0 - depth * 12.0 + sympathetic * 24.0 - hypotension_event * 7.0
    _target_sbp = 118.0 - depth * 22.0 + sympathetic * 28.0 - hypotension_event * 38.0
    _target_dbp = 76.0 - depth * 15.0 + sympathetic * 16.0 - hypotension_event * 24.0

    _target_sbp = _target_sbp * (1.0 + drug_sbp_pct / 100.0) + fluid_sbp_bonus
    _target_dbp = _target_dbp * (1.0 + drug_sbp_pct / 100.0 * 0.8) + fluid_sbp_bonus * 0.6
    _target_hr += drug_hr_add
    var effective_ventilation := maxf(0.0, ventilation_rate * (1.0 - nmb * 0.85) * (1.0 - hypoventilation_event * 0.65) * (1.0 - clampf(drug_resp, 0.0, 1.0) * 0.95))
    var volume_factor := clampf(ventilation_volume / 450.0, 0.35, 1.5)
    var obstruction := clampf(airway_obstruction, 0.0, 1.0)
    var alveolar_drive := effective_ventilation * volume_factor * (1.0 - obstruction * 0.8)
    _target_etco2 = clampf(36.0 + (14.0 - alveolar_drive) * 1.7 + obstruction * 12.0, 18.0, 85.0)
    _target_rr = effective_ventilation
    _target_spo2 = clampf(97.5 + (oxygen_fraction - 0.5) * 12.0 - obstruction * 25.0 - hypoventilation_event * 12.0, 55.0, 100.0)

    # Secured airway (ETT or LMA): ventilation comes from bag (briefly) or anaesthesia ventilator.
    if has_secured_airway():
        bag_time_left = maxf(0.0, bag_time_left - delta)
        vent_mode = "tube" if (machine_ventilating() or bag_time_left > 0.0) else "none"
        if machine_ventilating() and not apnea_active:
            apnea_active = true            # controlled ventilation replaces spontaneous breathing
            apnea_from_drugs = false
            apnea_time = 0.0
    elif airway_device == "esophageal":
        vent_mode = "esophageal"
    # Awareness risk: paralysed but not deeply enough asleep.
    if nmb >= 0.5 and total_hypnosis() < 0.35 and (has_secured_airway() or apnea_active):
        awareness_time += delta
        if awareness_time > 12.0:
            awareness_flag = true
    else:
        awareness_time = maxf(0.0, awareness_time - delta)
        if awareness_time <= 0.5:
            awareness_flag = false
    # Drugs can stop breathing; spontaneous breathing returns when the effect wears off.
    if not apnea_active and vent_mode == "none" and (drug_resp >= 0.85 or nmb >= 0.7):
        apnea_active = true
        apnea_from_drugs = true
        apnea_time = 0.0
    elif apnea_active and apnea_from_drugs and vent_mode != "tube" and drug_resp < 0.3 and nmb < 0.3:
        apnea_active = false
        apnea_from_drugs = false
    if apnea_active:
        # Without ventilation the oxygen reserve is consumed (longer after preoxygenation);
        # mask or secured-airway ventilation restores SpO2. An esophageal tube gives no gas exchange.
        apnea_time += delta
        var ventilating: bool = vent_mode == "mask" or vent_mode == "tube"
        var reserve_seconds: float = 75.0 if preoxygenated else 18.0
        if ventilating:
            var mv := minute_ventilation() if vent_mode == "tube" else 5.0
            var spo2_cap := 100.0 if (oxygen_fraction >= 0.35 and mv >= 3.0) else 95.0
            if spo2 < spo2_cap:
                spo2 = minf(spo2_cap, spo2 + delta * 2.0)
            else:
                spo2 = maxf(spo2_cap, spo2 - delta * 0.3)
            _target_etco2 = clampf(36.0 * 5.5 / maxf(mv, 0.8), 12.0, 85.0) if vent_mode == "tube" else 30.0
            _target_rr = (vent_rr if machine_ventilating() else 12.0) if vent_mode == "tube" else 10.0
        else:
            if apnea_time > reserve_seconds:
                var fall_rate: float = 0.45 if spo2 > 90.0 else 1.1
                spo2 = maxf(40.0, spo2 - delta * fall_rate)
            _target_etco2 = 0.0
            _target_rr = 0.0
        _target_hr += clampf(90.0 - spo2, 0.0, 40.0) * 1.1

    # Smooth monitor response instead of abrupt value jumps.
    var alpha := 1.0 - exp(-maxf(delta, 0.0) * 0.8)
    heart_rate = lerpf(heart_rate, clampf(_target_hr, 35.0, 160.0), alpha)
    systolic_bp = lerpf(systolic_bp, clampf(_target_sbp, 45.0, 220.0), alpha)
    diastolic_bp = lerpf(diastolic_bp, clampf(_target_dbp, 25.0, 140.0), alpha)
    if not apnea_active:
        spo2 = lerpf(spo2, _target_spo2, alpha * 0.65)
    lowest_spo2 = minf(lowest_spo2, spo2)
    etco2 = lerpf(etco2, _target_etco2, alpha)
    respiratory_rate = lerpf(respiratory_rate, _target_rr, alpha)

    if usg_block_active:
        usg_block_age += delta
    fluid_sbp_bonus = move_toward(fluid_sbp_bonus, 0.0, delta * 0.06)
    hypotension_event = move_toward(hypotension_event, 0.0, delta * 0.018)
    hypoventilation_event = move_toward(hypoventilation_event, 0.0, delta * 0.012)

func get_monitor_values() -> Dictionary:
    return {
        "hr": roundi(heart_rate),
        "spo2": roundi(spo2),
        "systolic": roundi(systolic_bp),
        "diastolic": roundi(diastolic_bp),
        "etco2": roundi(etco2),
        "rr": roundi(respiratory_rate),
        "temperature": snappedf(temperature, 0.1)
    }
