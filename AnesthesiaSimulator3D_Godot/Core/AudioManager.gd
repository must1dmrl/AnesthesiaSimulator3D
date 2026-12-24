extends Node

# Procedural sound effects: no audio files are needed, every sound is synthesised at start-up.
#   * monitor beep on every heartbeat (pitch follows SpO2, like a real pulse oximeter)
#   * medium / high priority alarms (low SpO2, abnormal heart rate or blood pressure)
#   * ventilator breath, room hum, interaction sounds (click, inject, pop, success, error)
# Master volume comes from the settings (GameSettings applies it to the Master bus).

const GameSettingsScript = preload("res://Core/GameSettings.gd")
const MIX_RATE := 11025

static var instance: Node = null

var alarms_enabled := true
var hr := 78.0
var spo2 := 98.0
var sbp := 118.0
var monitoring := false
var vent_rate := 0.0

var _effects: Dictionary = {}
var _players: Dictionary = {}
var _beat_clock := 0.0
var _alarm_clock := 0.0
var _vent_clock := 0.0
var _ambient: AudioStreamPlayer
var _stool_player: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
    instance = self
    _rng.seed = 20240611
    var settings: Dictionary = GameSettingsScript.load_settings()
    alarms_enabled = bool(settings.get("alarm_sound", true))
    _build_effects()
    for effect_name in _effects.keys():
        if str(effect_name) in ["hum", "stool_roll"]:
            continue
        var player := AudioStreamPlayer.new()
        player.stream = _effects[effect_name]
        player.bus = "Master"
        player.volume_db = _base_volume(str(effect_name))
        add_child(player)
        _players[effect_name] = player
    _ambient = AudioStreamPlayer.new()
    _ambient.stream = _effects["hum"]
    _ambient.volume_db = -26.0
    add_child(_ambient)
    _ambient.play()
    if _effects.has("stool_roll"):
        _stool_player = AudioStreamPlayer.new()
        _stool_player.stream = _effects["stool_roll"]
        _stool_player.volume_db = -60.0
        add_child(_stool_player)


func _exit_tree() -> void:
    if instance == self:
        instance = null
    if is_instance_valid(_ambient):
        _ambient.stop()
        _ambient.stream = null
    if is_instance_valid(_stool_player):
        _stool_player.stop()
        _stool_player.stream = null
    for player in _players.values():
        if is_instance_valid(player):
            (player as AudioStreamPlayer).stop()
            (player as AudioStreamPlayer).stream = null
    _players.clear()
    _effects.clear()


func set_stool_speed(speed_norm: float) -> void:
    if not is_instance_valid(_stool_player):
        return
    var s := clampf(speed_norm, 0.0, 1.0)
    if s > 0.08:
        if not _stool_player.playing:
            _stool_player.play()
        _stool_player.volume_db = lerpf(-34.0, -16.0, s)
        _stool_player.pitch_scale = lerpf(0.85, 1.25, s)
    elif _stool_player.playing:
        _stool_player.stop()


static func play_event(effect_name: String) -> void:
    if instance != null:
        instance.call("play", effect_name)


func play(effect_name: String) -> void:
    if _players.has(effect_name):
        var player: AudioStreamPlayer = _players[effect_name]
        player.play()


func _base_volume(effect_name: String) -> float:
    if effect_name.begins_with("beep"):
        return -9.0
    match effect_name:
        "alarm_med":
            return -6.0
        "alarm_high":
            return -3.0
        "breath":
            return -16.0
        "hum":
            return -26.0
        "click":
            return -12.0
    return -8.0


# ---------------------------------------------------------------- live monitor feed
func start_monitoring() -> void:
    monitoring = true


func update_vitals(values: Dictionary) -> void:
    hr = float(values.get("hr", hr))
    spo2 = float(values.get("spo2", spo2))
    sbp = float(values.get("systolic", sbp))


func set_ventilation(rate_per_min: float) -> void:
    vent_rate = rate_per_min


func _alarm_level() -> int:
    if not alarms_enabled or not monitoring:
        return 0
    if spo2 < 85.0 or hr < 40.0 or hr > 140.0 or sbp < 75.0:
        return 2
    if spo2 < 90.0 or hr < 50.0 or hr > 120.0 or sbp < 90.0:
        return 1
    return 0


func _beep_for_spo2() -> String:
    if spo2 >= 97.0:
        return "beep_4"
    if spo2 >= 94.0:
        return "beep_3"
    if spo2 >= 90.0:
        return "beep_2"
    if spo2 >= 85.0:
        return "beep_1"
    return "beep_0"


func _process(delta: float) -> void:
    if monitoring and hr > 20.0:
        _beat_clock += delta
        var interval := 60.0 / hr
        if _beat_clock >= interval:
            _beat_clock = fmod(_beat_clock, interval)
            play(_beep_for_spo2())
    var level := _alarm_level()
    if level > 0:
        _alarm_clock -= delta
        if _alarm_clock <= 0.0:
            play("alarm_high" if level == 2 else "alarm_med")
            _alarm_clock = 2.6 if level == 2 else 4.5
    else:
        _alarm_clock = 0.0
    if vent_rate > 1.0:
        _vent_clock += delta
        var breath_interval := 60.0 / vent_rate
        if _vent_clock >= breath_interval:
            _vent_clock = fmod(_vent_clock, breath_interval)
            play("breath")
    else:
        _vent_clock = 0.0


# ---------------------------------------------------------------- synthesis
func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
    var bytes := PackedByteArray()
    bytes.resize(samples.size() * 2)
    for i in range(samples.size()):
        var value := clampi(int(samples[i] * 32767.0), -32768, 32767)
        bytes.encode_s16(i * 2, value)
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = MIX_RATE
    wav.stereo = false
    wav.data = bytes
    if loop:
        wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
        wav.loop_begin = 0
        wav.loop_end = samples.size()
    return wav


func _tone(freq: float, duration: float, amp: float, decay: float) -> PackedFloat32Array:
    var count := int(duration * MIX_RATE)
    var out := PackedFloat32Array()
    out.resize(count)
    for i in range(count):
        var t := float(i) / float(MIX_RATE)
        var attack := minf(t / 0.004, 1.0)
        var release := minf((duration - t) / 0.01, 1.0)
        out[i] = sin(TAU * freq * t) * amp * attack * release * exp(-t * decay)
    return out


func _silence(duration: float) -> PackedFloat32Array:
    var out := PackedFloat32Array()
    out.resize(int(duration * MIX_RATE))
    return out


func _join(parts: Array) -> PackedFloat32Array:
    var out := PackedFloat32Array()
    for part in parts:
        out.append_array(part)
    return out


func _noise_burst(duration: float, amp: float, decay: float, smooth: float) -> PackedFloat32Array:
    var count := int(duration * MIX_RATE)
    var out := PackedFloat32Array()
    out.resize(count)
    var state := 0.0
    for i in range(count):
        var t := float(i) / float(MIX_RATE)
        state += (_rng.randf_range(-1.0, 1.0) - state) * smooth
        out[i] = state * amp * exp(-t * decay)
    return out


func _build_effects() -> void:
    # Pulse oximeter beeps: higher pitch for higher SpO2.
    var pitches := [600.0, 680.0, 760.0, 840.0, 920.0]
    for i in range(pitches.size()):
        _effects["beep_%d" % i] = _make_wav(_tone(float(pitches[i]), 0.09, 0.45, 14.0))
    # Alarms: medium = three beeps, high = five beeps in two tones.
    var a := _tone(660.0, 0.11, 0.5, 4.0)
    var gap := _silence(0.09)
    _effects["alarm_med"] = _make_wav(_join([a, gap, a, gap, a]))
    var hi := _tone(880.0, 0.09, 0.55, 3.0)
    var lo := _tone(740.0, 0.09, 0.55, 3.0)
    var short_gap := _silence(0.05)
    _effects["alarm_high"] = _make_wav(_join([hi, short_gap, hi, short_gap, hi, _silence(0.12), lo, short_gap, lo]))
    # Interaction sounds.
    _effects["click"] = _make_wav(_tone(1800.0, 0.03, 0.4, 90.0))
    _effects["inject"] = _make_wav(_join([_tone(1500.0, 0.025, 0.4, 80.0), _silence(0.06), _tone(1100.0, 0.035, 0.4, 70.0)]))
    var thump := _tone(140.0, 0.18, 0.7, 22.0)
    var crackle := _noise_burst(0.18, 0.5, 55.0, 0.35)
    var pop := PackedFloat32Array()
    pop.resize(thump.size())
    for i in range(thump.size()):
        pop[i] = thump[i] + crackle[mini(i, crackle.size() - 1)]
    _effects["pop"] = _make_wav(pop)
    _effects["thud"] = _make_wav(_tone(95.0, 0.14, 0.7, 28.0))
    _effects["success"] = _make_wav(_join([_tone(660.0, 0.12, 0.5, 6.0), _tone(880.0, 0.2, 0.5, 6.0)]))
    _effects["error"] = _make_wav(_join([_tone(220.0, 0.12, 0.55, 5.0), _silence(0.04), _tone(180.0, 0.18, 0.55, 5.0)]))
    # Ventilator breath: soft filtered noise, rising then falling.
    var breath_count := int(0.9 * MIX_RATE)
    var breath := PackedFloat32Array()
    breath.resize(breath_count)
    var state := 0.0
    for i in range(breath_count):
        var t := float(i) / float(breath_count)
        state += (_rng.randf_range(-1.0, 1.0) - state) * 0.08
        var envelope := pow(sin(PI * t), 2.0)
        breath[i] = state * envelope * 1.6
    _effects["breath"] = _make_wav(breath)
    # Room hum: whole numbers of cycles per second so the loop is seamless.
    var hum_count := int(1.0 * MIX_RATE)
    var hum := PackedFloat32Array()
    hum.resize(hum_count)
    for i in range(hum_count):
        var t := float(i) / float(MIX_RATE)
        hum[i] = sin(TAU * 60.0 * t) * 0.30 + sin(TAU * 120.0 * t) * 0.15 + sin(TAU * 180.0 * t) * 0.06 + sin(TAU * 3.0 * t) * 0.10
    _effects["hum"] = _make_wav(hum, true)
    # Stethoscope vesicular breath sound: clear soft inspiratory whoosh + brief gentle expiration.
    var lung_count := int(1.35 * MIX_RATE)
    var lung := PackedFloat32Array()
    lung.resize(lung_count)
    var lp := 0.0
    var lp2 := 0.0
    for i in range(lung_count):
        var t := float(i) / float(MIX_RATE)
        var raw := _rng.randf_range(-1.0, 1.0)
        lp += (raw - lp) * 0.14
        lp2 += (lp - lp2) * 0.22
        var env := 0.0
        if t < 0.72:
            env = pow(sin(PI * t / 0.72), 1.4) * 1.35
        elif t > 0.80 and t < 1.28:
            env = pow(sin(PI * (t - 0.80) / 0.48), 1.6) * 0.55
        lung[i] = clampf(lp2 * env * 2.2, -0.9, 0.9)
    _effects["lung_normal"] = _make_wav(lung)
    # Epigastric gurgle (esophageal intubation): low bubbly resonant bursts.
    var gut_count := int(1.15 * MIX_RATE)
    var gut := PackedFloat32Array()
    gut.resize(gut_count)
    var gs := 0.0
    for i in range(gut_count):
        var t := float(i) / float(MIX_RATE)
        gs += (_rng.randf_range(-1.0, 1.0) - gs) * 0.05
        var bubble := sin(TAU * (115.0 + 65.0 * sin(TAU * 7.5 * t)) * t) * 0.42
        var bubble2 := sin(TAU * (190.0 + 95.0 * sin(TAU * 11.0 * t + 1.1)) * t) * 0.24
        var env := pow(sin(PI * clampf(t / 1.15, 0.0, 1.0)), 1.2) * (0.55 + 0.45 * absf(sin(TAU * 4.5 * t)))
        gut[i] = clampf((bubble + bubble2 + gs * 0.9) * env * 0.85, -0.9, 0.9)
    _effects["lung_stomach"] = _make_wav(gut)
    # Diminished / absent breath sound (faint muffled room tone).
    _effects["lung_absent"] = _make_wav(_noise_burst(0.8, 0.07, 1.8, 0.05))
    # Ultrasound pulsed arterial Doppler whoosh (double systolic beat).
    var dop_count := int(1.0 * MIX_RATE)
    var dop := PackedFloat32Array()
    dop.resize(dop_count)
    var ds := 0.0
    for i in range(dop_count):
        var t := float(i) / float(MIX_RATE)
        ds += (_rng.randf_range(-1.0, 1.0) - ds) * 0.18
        var p1 := exp(-pow((t - 0.18) / 0.09, 2.0))
        var p2 := exp(-pow((t - 0.68) / 0.09, 2.0))
        var env := (p1 + p2) * 0.95
        var tone := sin(TAU * (310.0 + 140.0 * env) * t) * 0.28
        dop[i] = clampf((ds * 1.6 + tone) * env, -0.85, 0.85)
    _effects["usg_doppler"] = _make_wav(dop)
    # Soft rolling rubber casters on smooth epoxy OR floor (seamless loop).
    var roll_count := int(0.8 * MIX_RATE)
    var roll := PackedFloat32Array()
    roll.resize(roll_count)
    var rs := 0.0
    var rs2 := 0.0
    for i in range(roll_count):
        var t := float(i) / float(MIX_RATE)
        rs += (_rng.randf_range(-1.0, 1.0) - rs) * 0.045
        rs2 += (rs - rs2) * 0.08
        var rumble := sin(TAU * 42.0 * t) * 0.14 + sin(TAU * 85.0 * t) * 0.07
        var wheel_tick := sin(TAU * 5.0 * t) * 0.04
        roll[i] = clampf((rs2 * 2.4 + rumble + wheel_tick) * 0.65, -0.7, 0.7)
    _effects["stool_roll"] = _make_wav(roll, true)

