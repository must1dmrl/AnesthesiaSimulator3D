extends Control

# Live screen content for the 3D patient monitor and the anaesthesia workstation display.
# The node is rendered inside a SubViewport whose texture is applied to the flat display mesh
# of the GLB models. Waveforms are generated from the current physiological values; they are
# stylised teaching traces, not measurements.
#
# mode "patient": ECG, plethysmograph, capnogram + numeric blocks (HR, SpO2, NIBP, EtCO2, RR, temp)
# mode "vent":    airway pressure and volume curves + ventilator numbers

const REF_SIZE_PATIENT := Vector2(800.0, 500.0)
const REF_SIZE_VENT := Vector2(800.0, 406.0)   # matches the 1.97 : 1 display of the workstation model
const SWEEP_PX_PER_SEC := 110.0
const VENT_VT_ML := 500.0
const VENT_PEEP := 5.0
const VENT_PPEAK := 18.0
const VENT_RR := 12.0

var mode := "patient"
var values: Dictionary = {
    "hr": 78, "spo2": 98, "systolic": 118, "diastolic": 76, "etco2": 36, "rr": 14, "temperature": 36.6
}
var vent_mode := "none"     # none | mask | tube | esophageal
var vent_params: Dictionary = {}   # vt, rr, peep, ppeak, fio2 ... from the ventilator settings
var fio2 := 0.5
var clock := 0.0
var font: Font


func _ready() -> void:
    font = ThemeDB.fallback_font
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    size = ref_size()


func ref_size() -> Vector2:
    return REF_SIZE_VENT if mode == "vent" else REF_SIZE_PATIENT


func set_vent_params(params: Dictionary) -> void:
    vent_params = params


func _vp(key: String, default_value: float) -> float:
    return float(vent_params.get(key, default_value))


func set_values(new_values: Dictionary, new_vent_mode: String, new_fio2: float) -> void:
    values = new_values
    vent_mode = new_vent_mode
    fio2 = new_fio2


var _redraw_clock := 0.0


func _process(delta: float) -> void:
    clock += delta
    _redraw_clock += delta
    if _redraw_clock >= 0.08:        # about 12 frames per second is plenty for a monitor trace
        _redraw_clock = 0.0
        queue_redraw()


func _g(x: float, mu: float, sigma: float) -> float:
    var z := (x - mu) / sigma
    return exp(-0.5 * z * z)


func _ecg(phase: float) -> float:
    return 0.12 * _g(phase, 0.18, 0.035) - 0.12 * _g(phase, 0.295, 0.010) + 1.0 * _g(phase, 0.32, 0.011) \
        - 0.28 * _g(phase, 0.345, 0.012) + 0.28 * _g(phase, 0.58, 0.06)


func _pleth(phase: float) -> float:
    return 0.9 * _g(phase, 0.50, 0.11) + 0.25 * _g(phase, 0.72, 0.09)


func _capno(phase: float) -> float:
    if phase < 0.08:
        return 0.0
    if phase < 0.14:
        return (phase - 0.08) / 0.06
    if phase < 0.50:
        return 1.0 + 0.10 * (phase - 0.14) / 0.36
    if phase < 0.56:
        return 1.1 * (1.0 - (phase - 0.50) / 0.06)
    return 0.0


func _paw(phase: float) -> float:
    # Airway pressure: rise, plateau, fall to PEEP.
    var peep := _vp("peep", VENT_PEEP)
    var ppeak := _vp("ppeak", VENT_PPEAK)
    if phase < 0.04:
        return peep + (ppeak - peep) * (phase / 0.04)
    if phase < 0.33:
        return ppeak - 1.5 * (phase - 0.04) / 0.29
    var fall := exp(-(phase - 0.33) / 0.05)
    return peep + (ppeak - 1.5 - peep) * fall


func _volume(phase: float) -> float:
    if phase < 0.33:
        return phase / 0.33
    return exp(-(phase - 0.33) / 0.18)


func _draw() -> void:
    var reference := ref_size()
    var scale_factor := minf(size.x / reference.x, size.y / reference.y)
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * scale_factor)
    draw_rect(Rect2(Vector2.ZERO, reference), Color("#02070b"))
    if mode == "vent":
        _draw_vent()
    else:
        _draw_patient()
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _text(value: String, at: Vector2, font_size: int, color: Color) -> void:
    draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _lane_frame(rect: Rect2, label: String, color: Color) -> void:
    draw_line(Vector2(rect.position.x, rect.position.y + rect.size.y), rect.position + rect.size,
        Color(0.2, 0.28, 0.32, 0.8), 1.0)
    _text(label, rect.position + Vector2(4, 16), 16, color)


func _draw_trace(rect: Rect2, color: Color, kind: String) -> void:
    var hr := maxf(float(values.get("hr", 70)), 20.0)
    var rr := float(values.get("rr", 0))
    var etco2 := float(values.get("etco2", 0))
    var spo2 := float(values.get("spo2", 98))
    var perfusion := clampf((spo2 - 55.0) / 40.0, 0.15, 1.0)
    var breaths := rr
    if mode == "vent":
        breaths = _vp("rr", VENT_RR)
    var pts := PackedVector2Array()
    var x := 0.0
    while x <= rect.size.x:
        var tx := clock - (rect.size.x - x) / SWEEP_PX_PER_SEC
        var v := 0.0
        if kind == "ecg":
            v = _ecg(fposmod(tx * hr / 60.0, 1.0))
        elif kind == "pleth":
            v = _pleth(fposmod(tx * hr / 60.0 - 0.12, 1.0)) * perfusion
        elif kind == "capno":
            if breaths > 1.0 and etco2 > 8.0:
                v = _capno(fposmod(tx * breaths / 60.0, 1.0)) * clampf(etco2 / 50.0, 0.0, 1.0) * 1.15
        elif kind == "paw":
            v = (_paw(fposmod(tx * _vp("rr", VENT_RR) / 60.0, 1.0)) / (_vp("ppeak", VENT_PPEAK) + 4.0))
        elif kind == "vol":
            v = _volume(fposmod(tx * _vp("rr", VENT_RR) / 60.0, 1.0)) * 0.85
        pts.append(Vector2(rect.position.x + x, rect.position.y + rect.size.y * (0.9 - 0.8 * v)))
        x += 3.0
    draw_polyline(pts, color, 3.0, true)


func _alarm_text() -> String:
    var spo2 := float(values.get("spo2", 98))
    var hr := float(values.get("hr", 78))
    var sys := float(values.get("systolic", 118))
    if spo2 < 90.0:
        return "SpO2 DUSUK"
    if hr < 45.0:
        return "BRADIKARDI"
    if hr > 130.0:
        return "TAKIKARDI"
    if sys < 85.0:
        return "HIPOTANSIYON"
    return ""


func _draw_patient() -> void:
    var green := Color("#4cf09a")
    var cyan := Color("#5fd0ff")
    var yellow := Color("#f4d35e")
    var white := Color("#e8f1f4")
    _lane_frame(Rect2(10, 20, 550, 140), "II", green)
    _draw_trace(Rect2(10, 20, 550, 140), green, "ecg")
    _lane_frame(Rect2(10, 190, 550, 110), "PLETH", cyan)
    _draw_trace(Rect2(10, 190, 550, 110), cyan, "pleth")
    _lane_frame(Rect2(10, 330, 550, 130), "CO2", yellow)
    _draw_trace(Rect2(10, 330, 550, 130), yellow, "capno")

    var hr := int(values.get("hr", 0))
    var spo2 := int(values.get("spo2", 0))
    var sys := int(values.get("systolic", 0))
    var dia := int(values.get("diastolic", 0))
    var map_value := roundi(float(dia) + float(sys - dia) / 3.0)
    var etco2 := int(values.get("etco2", 0))
    var rr := int(values.get("rr", 0))
    var temp := float(values.get("temperature", 36.6))

    _text("HR  /dk", Vector2(580, 40), 18, green)
    _text(str(hr), Vector2(590, 100), 64, green)
    _text("SpO2  %", Vector2(580, 140), 18, cyan)
    _text(str(spo2), Vector2(590, 200), 64, cyan)
    _text("NIBP  mmHg", Vector2(580, 238), 18, white)
    _text("%d/%d" % [sys, dia], Vector2(585, 285), 40, white)
    _text("(%d)" % map_value, Vector2(690, 320), 24, white)
    _text("EtCO2", Vector2(580, 352), 18, yellow)
    _text(str(etco2), Vector2(590, 405), 48, yellow)
    _text("RR", Vector2(690, 352), 18, yellow)
    _text(str(rr), Vector2(695, 405), 48, yellow)
    _text("T  %.1f C" % temp, Vector2(580, 450), 24, white)

    var alarm := _alarm_text()
    if alarm != "" and int(clock * 2.0) % 2 == 0:
        draw_rect(Rect2(2, 2, 796, 496), Color("#ff3b30"), false, 4.0)
        draw_rect(Rect2(10, 468, 550, 28), Color("#b3261e"))
        _text("ALARM  " + alarm, Vector2(18, 490), 22, Color("#ffffff"))


func _draw_vent() -> void:
    var active := vent_mode == "mask" or vent_mode == "tube"
    var green := Color("#4cf09a")
    var cyan := Color("#5fd0ff")
    var white := Color("#e8f1f4")
    var amber := Color("#f4b942")
    var paw_lane := Rect2(10, 14, 550, 170)
    var vol_lane := Rect2(10, 210, 550, 170)
    _lane_frame(paw_lane, "Paw  cmH2O", green)
    _lane_frame(vol_lane, "VOL  mL", cyan)
    if active:
        _draw_trace(paw_lane, green, "paw")
        _draw_trace(vol_lane, cyan, "vol")
    else:
        draw_line(Vector2(10, 167), Vector2(560, 167), green, 2.0)
        draw_line(Vector2(10, 363), Vector2(560, 363), cyan, 2.0)
    var status := "VENTILASYON: ACIK" if active else "BEKLEME"
    var status_color := green if active else amber
    _text(status, Vector2(580, 34), 22, status_color)
    var dash := "--"
    _text("Vt  mL", Vector2(580, 66), 16, white)
    _text(str(int(_vp("vt", VENT_VT_ML))) if active else dash, Vector2(590, 112), 44, white)
    _text("RR", Vector2(580, 138), 16, white)
    _text(str(int(_vp("rr", VENT_RR))) if active else dash, Vector2(590, 184), 44, white)
    _text("PEEP", Vector2(580, 210), 16, white)
    _text(str(int(_vp("peep", VENT_PEEP))) if active else dash, Vector2(590, 256), 44, white)
    _text("Ppeak", Vector2(580, 282), 16, white)
    _text(str(int(roundf(_vp("ppeak", VENT_PPEAK)))) if active else dash, Vector2(590, 328), 44, white)
    _text("FiO2 %d%%   Sevo %.1f%%" % [roundi(fio2 * 100.0), _vp("et_agent", 0.0)], Vector2(580, 384), 20, amber)
    if vent_mode == "esophageal":
        draw_rect(Rect2(2, 2, 796, 402), Color("#ff3b30"), false, 4.0)
