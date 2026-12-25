extends Control

# Anesthesia Simulator 3D - Ultrasound-Guided Femoral Nerve Block Lab (Case 005)
# Realistic B-mode linear ultrasound simulation (12 MHz) with:
#   * Acoustic speckle texture, depth ruler (0-4.5 cm), Gain control, Probe slide
#   * NAVEL anatomy (Lateral -> Medial): Femoral Nerve (hyperechoic honeycomb), Femoral Artery (pulsatile), Femoral Vein (compressible)
#   * Live Color Doppler overlay + synthesized pulsed arterial Doppler audio
#   * Probe compression test (vein flattens, artery stays round)
#   * In-plane echogenic block needle crossing Fascia Iliaca (pop) -> Negative aspiration -> Anechoic "Donut Sign" LA spread

const AudioManagerScript = preload("res://Core/AudioManager.gd")

signal completed(success: bool, score: int)
signal back_requested

var sim_manager: Node = null
var prepared_syringes: Array = []
var guided_hints: bool = true

var usg_canvas: UltrasoundCanvas
var task_title: Label
var task_desc: Label
var status_label: Label
var feedback_label: Label
var progress_bar: ProgressBar
var confirm_btn: Button

var scan_box: VBoxContainer
var needle_box: VBoxContainer
var inject_box: VBoxContainer

var probe_slider: HSlider
var gain_slider: HSlider
var doppler_btn: Button
var compress_btn: Button
var depth_btn: Button
var freeze_btn: Button
var labels_btn: Button

var angle_slider: HSlider
var adv_slider: HSlider
var needle_readout: Label

var syringe_picker: OptionButton
var aspirate_btn: Button
var inject_btn: Button

var task_index := 0
var score := 100
var doppler_used := false
var compress_used := false
var fascia_popped := false
var aspirated_ok := false
var injected_ok := false
var vessel_warnings := 0


class UltrasoundCanvas extends Control:
    signal needle_state_changed(state_name: String)

    var speckle_frames: Array[ImageTexture] = []
    var clock := 0.0
    var heart_rate := 74.0
    var resp_rate := 14.0
    var probe_offset := -0.35      # -1..1 (0.0 = ideal centered femoral triangle)
    var gain := 0.58               # 0.2..1.0
    var depth_cm := 4.5            # 3.5, 4.5, 6.0
    var frozen := false
    var doppler_on := false
    var compressing := false
    var show_labels := true

    var needle_visible := false
    var needle_angle_deg := 40.0   # 24..58 deg from skin surface
    var needle_advance := 0.0      # 0..1
    var la_spread := 0.0           # 0..1 (anechoic donut halo around femoral nerve)
    var target_la_spread := 0.0
    var last_zone := ""
    var drag_active := false
    var last_drag := Vector2.ZERO

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_STOP
        _generate_speckle_frames()

    func _generate_speckle_frames() -> void:
        speckle_frames.clear()
        var w := 220
        var h := 156
        for f_idx in range(4):
            var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
            var rng := RandomNumberGenerator.new()
            rng.seed = 20261224 + f_idx * 7919
            for y in range(h):
                var depth_t := float(y) / float(h)
                var base_v := 0.13 + 0.11 * sin(depth_t * 15.0 + float(f_idx) * 0.25) * 0.5
                for x in range(w):
                    var sp := rng.randf_range(0.0, 1.0)
                    var streak := sin(float(y) * 0.62 + sin(float(x) * 0.09 + float(f_idx) * 0.18) * 1.5) * 0.045
                    var lum := clampf(base_v + (sp * sp) * 0.26 + streak - depth_t * 0.07, 0.02, 0.78)
                    img.set_pixel(x, y, Color(lum * 0.96, lum * 1.01, lum * 1.08, 1.0))
            speckle_frames.append(ImageTexture.create_from_image(img))

    func _process(delta: float) -> void:
        if not frozen:
            clock += delta
        la_spread = move_toward(la_spread, target_la_spread, delta * 0.52)
        queue_redraw()

    func _depth_scale() -> float:
        return 4.5 / maxf(depth_cm, 2.5)

    func _anatomy_centers(rect: Rect2) -> Dictionary:
        var ds := _depth_scale()
        var shift_x := -probe_offset * rect.size.x * 0.26
        var resp_drift := sin(clock * TAU * (resp_rate / 60.0)) * 3.2
        var comp_y := (9.0 if compressing else 0.0) + resp_drift
        var cx := rect.position.x + rect.size.x * 0.50 + shift_x
        var cy := rect.position.y + rect.size.y * (0.44 * ds) + comp_y
        # NAVEL order (Lateral LEFT -> Medial RIGHT): Nerve -> Artery -> Vein
        return {
            "nerve": Vector2(cx - rect.size.x * 0.145 * ds, cy + rect.size.y * 0.02 * ds),
            "artery": Vector2(cx + rect.size.x * 0.02 * ds, cy),
            "vein": Vector2(cx + rect.size.x * 0.17 * ds, cy + rect.size.y * 0.01 * ds),
            "fascia_y": cy - rect.size.y * 0.085 * ds,
            "lata_y": rect.position.y + rect.size.y * (0.20 * ds) + comp_y * 0.55,
            "bone_y": rect.position.y + rect.size.y * minf(0.84 * ds, 0.90) + resp_drift * 0.25,
            "ds": ds,
        }

    func needle_points(rect: Rect2) -> Array:
        # In-plane needle entering from Lateral (left-top) advancing toward Femoral Nerve (aspect-ratio invariant)
        var entry := Vector2(rect.position.x + rect.size.x * 0.05, rect.position.y + rect.size.y * 0.07)
        var rad := deg_to_rad(needle_angle_deg)
        var step_vec := Vector2(cos(rad) * rect.size.x * 0.72, sin(rad) * rect.size.y * 0.88)
        var tip := entry + step_vec * needle_advance
        return [entry, tip]

    func evaluate_needle_zone(rect: Rect2) -> String:
        if not needle_visible or needle_advance < 0.08:
            return "outside"
        var pts := needle_points(rect)
        var tip: Vector2 = pts[1]
        var a := _anatomy_centers(rect)
        var d_art := tip.distance_to(a["artery"])
        var d_vein := tip.distance_to(a["vein"])
        var d_nerve := tip.distance_to(a["nerve"])
        var ref_s := minf(rect.size.x, rect.size.y) * float(a["ds"])
        var r_art := ref_s * 0.068
        var r_nerve_core := ref_s * 0.025
        var r_perineural := ref_s * 0.155
        if d_art < r_art:
            return "artery"
        if d_vein < r_art * 0.95:
            return "vein"
        if d_nerve < r_nerve_core:
            return "intraneural"
        if d_nerve < r_perineural and tip.y >= float(a["fascia_y"]):
            return "perineural_ok"
        if tip.y >= float(a["fascia_y"]):
            return "deep_fascia"
        return "superficial"

    func _draw() -> void:
        var full := Rect2(Vector2.ZERO, size)
        draw_rect(full, Color("#020609"))
        var pad_top := 28.0
        var pad_right := 46.0
        var dop_strip_h := 46.0 if doppler_on else 0.0
        var screen := Rect2(
            Vector2(8.0, pad_top),
            Vector2(maxf(size.x - pad_right - 12.0, 120.0), maxf(size.y - pad_top - 10.0 - dop_strip_h, 110.0))
        )

        # 1. Live animated 4-frame B-mode Rayleigh speckle backdrop modulated by Gain & subtle scan shimmer
        var g_mod := Color(0.54 + gain * 0.92, 0.58 + gain * 0.92, 0.64 + gain * 0.92, 1.0)
        if not speckle_frames.is_empty():
            var frame_i := int(floor(clock * 14.0)) % speckle_frames.size()
            var jitter := Vector2(sin(clock * 31.0) * 1.2, cos(clock * 23.0) * 0.9) if not frozen else Vector2.ZERO
            draw_texture_rect(speckle_frames[frame_i], Rect2(screen.position + jitter * 0.5, screen.size), false, g_mod)

        # Subtle live ultrasound scanline sweep across the sector
        if not frozen:
            var sweep_x := screen.position.x + fmod(clock * 115.0, screen.size.x)
            draw_line(Vector2(sweep_x, screen.position.y), Vector2(sweep_x, screen.end.y), Color(0.70, 0.92, 1.0, 0.08), 3.0)

        var a := _anatomy_centers(screen)
        var nerve_p: Vector2 = a["nerve"]
        var art_p: Vector2 = a["artery"]
        var vein_p: Vector2 = a["vein"]
        var fascia_y: float = a["fascia_y"]
        var lata_y: float = a["lata_y"]
        var bone_y: float = a["bone_y"]
        var ds: float = a["ds"]

        # 2. Subcutaneous lobules + Iliopsoas muscle hypoechoic bed with dynamic breathing striations
        var muscle_rect := Rect2(screen.position.x, fascia_y + 8.0, screen.size.x, maxf(screen.end.y - (fascia_y + 8.0), 4.0))
        draw_rect(muscle_rect, Color(0.05, 0.08, 0.11, 0.42))
        for s_i in range(7):
            var sy := fascia_y + 18.0 + float(s_i) * (muscle_rect.size.y / 7.2)
            if sy < screen.end.y - 6.0:
                var wave := sin(clock * 1.4 + float(s_i) * 0.7) * 2.5
                draw_line(Vector2(screen.position.x + 8.0, sy + wave), Vector2(screen.end.x - 8.0, sy + 7.0 - wave * 0.5),
                    Color(0.60, 0.66, 0.74, 0.18 * gain), 1.6)

        # Deep iliac/femoral bone bright hyperechoic cortex + dark posterior acoustic shadow!
        if bone_y < screen.end.y - 8.0:
            draw_rect(Rect2(screen.position.x, bone_y, screen.size.x, screen.end.y - bone_y), Color(0.01, 0.015, 0.02, 0.82))
            var bone_pts := PackedVector2Array()
            for bi in range(22):
                var bu := float(bi) / 21.0
                bone_pts.append(Vector2(screen.position.x + bu * screen.size.x, bone_y + sin(bu * PI) * -8.0))
            draw_polyline(bone_pts, Color(0.92, 0.96, 1.0, 0.65 * gain), 3.2, true)

        # Posterior acoustic enhancement columns beneath fluid-filled Femoral Artery & Vein
        var enh_w := screen.size.x * 0.095 * ds
        draw_rect(Rect2(art_p.x - enh_w * 0.5, art_p.y + 8.0, enh_w, maxf(bone_y - art_p.y - 8.0, 0.0)), Color(0.75, 0.88, 0.96, 0.09 * gain))
        if not compressing:
            draw_rect(Rect2(vein_p.x - enh_w * 0.5, vein_p.y + 8.0, enh_w, maxf(bone_y - vein_p.y - 8.0, 0.0)), Color(0.70, 0.85, 0.96, 0.06 * gain))

        # 3. Hyperechoic Fascia Lata (superficial bright sheet)
        var lata_pts := PackedVector2Array()
        for i in range(24):
            var u := float(i) / 23.0
            var x := screen.position.x + u * screen.size.x
            var y := lata_y + sin(u * PI * 1.4 + clock * 0.6) * 4.5
            lata_pts.append(Vector2(x, y))
        draw_polyline(lata_pts, Color(0.86, 0.91, 0.96, 0.64 * gain), 2.5, true)

        # 4. Dynamic Fascia Iliaca (visibly TENTS downward when needle tip presses it, snaps back after pop, floats up on LA hydrodissection!)
        var npts_pre := needle_points(screen)
        var tip_pre: Vector2 = npts_pre[1]
        var fi_pts := PackedVector2Array()
        for i in range(30):
            var u := float(i) / 29.0
            var x := screen.position.x + u * screen.size.x
            var dist_from_art := (x - art_p.x) / maxf(screen.size.x, 1.0)
            var dip := 26.0 * ds * smoothstep(-0.04, 0.14, dist_from_art)
            var base_y := fascia_y + dip + sin(u * PI * 2.0) * 3.0
            # Needle tissue tenting right before piercing Fascia Iliaca
            if needle_visible and needle_advance > 0.08:
                var dx_n := absf(x - tip_pre.x)
                var dy_n := tip_pre.y - base_y
                if dx_n < 44.0 and dy_n > -24.0 and dy_n < 14.0:
                    var tent := (1.0 - dx_n / 44.0) * clampf((dy_n + 24.0) / 30.0, 0.0, 1.0) * 14.0
                    base_y += tent
            # Hydrodissection upward lift around Femoral Nerve during LA injection!
            if la_spread > 0.02:
                var dx_la := absf(x - nerve_p.x)
                if dx_la < 64.0:
                    base_y -= (1.0 - dx_la / 64.0) * la_spread * 12.0
            fi_pts.append(Vector2(x, base_y))
        draw_polyline(fi_pts, Color(0.95, 0.98, 1.0, 0.84 * gain), 3.2, true)

        # 5. Local Anesthetic anechoic "Donut Sign" + live animated hydrodissection fluid ripples!
        if la_spread > 0.01:
            var halo_r := screen.size.x * (0.046 + 0.088 * la_spread) * ds
            var wave_r := halo_r + sin(clock * 6.0) * 2.2
            draw_circle(nerve_p, wave_r, Color(0.01, 0.025, 0.04, 0.82))
            draw_arc(nerve_p, wave_r, 0.0, TAU, 36, Color(0.38, 0.88, 0.98, 0.58), 2.0, true)
            # Expanding ripple ring while LA is actively spreading
            if la_spread < 0.98:
                var rip_u := fmod(clock * 1.8, 1.0)
                draw_arc(nerve_p, halo_r * (0.45 + 0.75 * rip_u), 0.0, TAU, 32, Color(0.55, 0.95, 1.0, (1.0 - rip_u) * 0.65), 1.8, true)

        # 6. FEMORAL NERVE (Lateral — hyperechoic triangular honeycomb bundle with subtle respiratory shimmer!)
        var nr := screen.size.x * 0.056 * ds
        var nerve_poly := PackedVector2Array([
            nerve_p + Vector2(-nr * 1.15, nr * 0.42),
            nerve_p + Vector2(nr * 1.10, nr * 0.38),
            nerve_p + Vector2(0.0, -nr * 0.85),
        ])
        draw_colored_polygon(nerve_poly, Color(0.84 * gain + 0.14, 0.88 * gain + 0.11, 0.92 * gain + 0.08, 0.90))
        var fascicles := [
            Vector2(-0.35, 0.10), Vector2(0.0, -0.25), Vector2(0.35, 0.10),
            Vector2(-0.15, 0.22), Vector2(0.20, 0.22), Vector2(0.0, 0.04)
        ]
        for f in fascicles:
            draw_circle(nerve_p + f * nr, nr * 0.17, Color(0.12, 0.16, 0.20, 0.88))
        draw_polyline(PackedVector2Array([nerve_poly[0], nerve_poly[1], nerve_poly[2], nerve_poly[0]]),
            Color(0.98, 0.99, 1.0, 0.90), 1.9, true)

        # 7. FEMORAL ARTERY (Middle — thick echogenic wall, cardiac systolic pulsation + swirling Color Doppler turbulence!)
        var beat_phase := fmod(clock * (heart_rate / 60.0), 1.0)
        var pulse := pow(maxf(0.0, sin(beat_phase * PI)), 3.0) + 0.32 * exp(-pow((beat_phase - 0.42) / 0.11, 2.0))
        pulse = clampf(pulse, 0.0, 1.0)
        var r_art := screen.size.x * (0.052 + 0.0085 * pulse) * ds
        draw_circle(art_p, r_art + 3.2, Color(0.76 * gain + 0.12, 0.80 * gain + 0.12, 0.85 * gain + 0.12, 0.80))
        draw_circle(art_p, r_art, Color(0.012, 0.018, 0.028, 0.97))
        if doppler_on:
            var dop_box := Rect2(art_p - Vector2(r_art * 2.3, r_art * 1.9), Vector2(r_art * 5.4, r_art * 3.8))
            draw_rect(dop_box, Color("#ffd166"), false, 1.8)
            var flow_alpha := 0.45 + 0.52 * pulse
            draw_circle(art_p, r_art * 0.90, Color(0.94, 0.14 + 0.28 * pulse, 0.10, flow_alpha))
            # Animated swirling laminar systolic jet core (bright yellow-orange shifting with blood flow!)
            var swirl := Vector2(cos(clock * 9.0), sin(clock * 7.5)) * (r_art * 0.18)
            draw_circle(art_p + swirl, r_art * (0.38 + 0.22 * pulse), Color(1.0, 0.78, 0.18, flow_alpha * 0.88))
            draw_circle(art_p - swirl * 0.6, r_art * 0.24, Color(1.0, 0.95, 0.55, flow_alpha * 0.65 * pulse))

        # 8. FEMORAL VEIN (Medial — compressible oval with animated swirling blue venous Doppler!)
        var vr_x := screen.size.x * (0.072 if compressing else 0.058) * ds
        var vr_y := screen.size.x * (0.011 if compressing else 0.048) * ds
        var vein_pts := PackedVector2Array()
        for i in range(24):
            var ang := TAU * float(i) / 24.0
            vein_pts.append(vein_p + Vector2(cos(ang) * vr_x, sin(ang) * vr_y))
        draw_colored_polygon(vein_pts, Color(0.018, 0.024, 0.036, 0.96))
        draw_polyline(vein_pts, Color(0.68 * gain, 0.74 * gain, 0.80 * gain, 0.68), 1.6, true)
        if doppler_on and not compressing:
            var v_mod := 0.36 + 0.16 * sin(clock * 2.2)
            var vblue := PackedVector2Array()
            for i in range(20):
                var ang := TAU * float(i) / 20.0
                vblue.append(vein_p + Vector2(cos(ang) * vr_x * 0.82, sin(ang) * vr_y * 0.82))
            draw_colored_polygon(vblue, Color(0.08, 0.42, 0.96, v_mod))
            var vswirl := Vector2(sin(clock * 3.8) * vr_x * 0.22, cos(clock * 3.1) * vr_y * 0.18)
            draw_circle(vein_p + vswirl, minf(vr_x, vr_y) * 0.42, Color(0.32, 0.76, 1.0, v_mod * 0.85))

        # 9. In-Plane Echogenic Block Needle (bright reflective white shaft + bevel flash + acoustic comet-tail!)
        if needle_visible and needle_advance > 0.02:
            var npts := needle_points(screen)
            var n0: Vector2 = npts[0]
            var n1: Vector2 = npts[1]
            # Reverberation shimmer along echogenic needle shaft
            draw_line(n0, n1, Color(0.88, 0.97, 1.0, 0.34), 7.0, true)
            draw_line(n0, n1, Color(1.0, 1.0, 1.0, 0.98), 2.6, true)
            # Subtle comet-tail artifact under bright bevel tip
            draw_line(n1, n1 + Vector2(0.0, 14.0), Color(0.75, 0.95, 1.0, 0.35), 2.0, true)
            draw_circle(n1, 4.2 + sin(clock * 12.0) * 0.6, Color("#7ef5ff"))

            var zone := evaluate_needle_zone(screen)
            if zone != last_zone:
                last_zone = zone
                needle_state_changed.emit(zone)

        # 10. Live Scrolling PW-Doppler Arterial Spectral Strip along bottom when Doppler is ON!
        if doppler_on:
            var strip := Rect2(Vector2(screen.position.x, screen.end.y + 4.0), Vector2(screen.size.x, dop_strip_h - 6.0))
            draw_rect(strip, Color("#040c12"))
            draw_rect(strip, Color("#245163"), false, 1.2)
            var base_y := strip.end.y - 8.0
            draw_line(Vector2(strip.position.x + 2.0, base_y), Vector2(strip.end.x - 2.0, base_y), Color(0.35, 0.6, 0.7, 0.5), 1.0)
            var wpts := PackedVector2Array()
            var segs := 72
            for wi in range(segs):
                var wu := float(wi) / float(segs - 1)
                var wx := strip.position.x + 4.0 + wu * (strip.size.x - 8.0)
                var ph := fmod((clock * (heart_rate / 60.0)) - (1.0 - wu) * 2.6 + 100.0, 1.0)
                # Triphasic peripheral arterial Doppler waveform (sharp systolic peak -> brief early diastolic dip -> forward late wave)
                var sys := exp(-pow((ph - 0.14) / 0.065, 2.0))
                var rev := -0.24 * exp(-pow((ph - 0.30) / 0.045, 2.0))
                var dia := 0.30 * exp(-pow((ph - 0.46) / 0.09, 2.0))
                var wy := clampf(base_y - (sys + rev + dia) * (strip.size.y - 14.0), strip.position.y + 3.0, strip.end.y - 2.0)
                wpts.append(Vector2(wx, wy))
            draw_polyline(wpts, Color("#ff8a5b"), 2.0, true)
            draw_string(ThemeDB.fallback_font, Vector2(strip.position.x + 6.0, strip.position.y + 12.0),
                "PW DOPPLER  •  FEMORAL ARTER (TRİFAZİK)  •  HR %d" % roundi(heart_rate),
                HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#ffd166"))

        # Frame, Live Header & Depth Scale (right edge: 0..depth_cm)
        draw_rect(screen, Color("#244b5a"), false, 2.0)
        var f := ThemeDB.fallback_font
        draw_string(f, Vector2(10, 19), "12 MHz LİNEER • %s • %.1f cm%s%s" % [
            "DONDURULDU" if frozen else "CANLI B-MOD",
            depth_cm,
            " + DOPPLER" if doppler_on else "",
            " • KOMPRESYON" if compressing else ""
        ], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ffd166") if frozen else Color("#7ae8c8"))
        draw_string(f, Vector2(screen.position.x + 8, screen.position.y + 16), "◀ LATERAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#9ad5e6"))
        draw_string(f, Vector2(screen.end.x - 68, screen.position.y + 16), "MEDİAL ▶", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#9ad5e6"))

        var ticks := int(ceil(depth_cm))
        for cm in range(ticks + 1):
            var ty := screen.position.y + (float(cm) / maxf(depth_cm, 1.0)) * screen.size.y
            if ty <= screen.end.y + 2.0:
                draw_line(Vector2(screen.end.x + 2, ty), Vector2(screen.end.x + 10, ty), Color("#6fa6b8"), 1.5)
                draw_string(f, Vector2(screen.end.x + 12, ty + 4), "%d cm" % cm, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#8ab8c7"))

        # Optional anatomical teaching labels (NAVEL) — respects guided_hints / toggle!
        if show_labels:
            draw_string(f, nerve_p + Vector2(-42, -nr - 8), "Femoral Sinir (N)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#6ef7be"))
            draw_string(f, art_p + Vector2(-28, r_art + 15), "Arter (A)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#ff7c7c"))
            draw_string(f, vein_p + Vector2(-20, maxf(vr_y, 12.0) + 15), "Ven (V)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#7ab4ff"))
            draw_string(f, Vector2(screen.position.x + 10, fascia_y - 5), "Fasya İliaka", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#e8eef2"))
            if la_spread > 0.25:
                draw_string(f, nerve_p + Vector2(-44, nr + 22), "Anekoik Donut Yayılımı ✓", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#7ef5ff"))


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _build_ui()
    usg_canvas.show_labels = guided_hints
    _enter_task(0)


func _build_ui() -> void:
    var bg := ColorRect.new()
    bg.color = Color("#051017")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(bg)

    var outer := VBoxContainer.new()
    outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    outer.add_theme_constant_override("separation", 6)
    add_child(outer)

    # Header
    var header := _panel(Color("#0e222c"))
    outer.add_child(header)
    var hrow := HBoxContainer.new()
    hrow.add_theme_constant_override("separation", 8)
    header.add_child(hrow)
    var title := _label("CANLI USG  •  FEMORAL SİNİR BLOĞU (NAVEL)", 16, Color("#62f0bc"))
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    hrow.add_child(title)
    depth_btn = _button("DERİNLİK: 4.5 cm", _on_cycle_depth, 36.0)
    hrow.add_child(depth_btn)
    freeze_btn = _button("❄ DONDUR", _on_toggle_freeze, 36.0)
    hrow.add_child(freeze_btn)
    labels_btn = _button("ETİKET", _on_toggle_labels, 36.0)
    hrow.add_child(labels_btn)
    hrow.add_child(_button("GERİ", func(): back_requested.emit(), 36.0))

    progress_bar = ProgressBar.new()
    progress_bar.min_value = 0.0
    progress_bar.max_value = 100.0
    progress_bar.custom_minimum_size.y = 10
    progress_bar.show_percentage = false
    outer.add_child(progress_bar)

    var body := HBoxContainer.new()
    body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    body.add_theme_constant_override("separation", 10)
    outer.add_child(body)

    # Left: Live Ultrasound Screen
    var left := _panel(Color("#061218"))
    left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    left.size_flags_stretch_ratio = 1.45
    body.add_child(left)
    usg_canvas = UltrasoundCanvas.new()
    usg_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    usg_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
    usg_canvas.custom_minimum_size = Vector2(420, 280)
    usg_canvas.needle_state_changed.connect(_on_needle_zone_changed)
    left.add_child(usg_canvas)

    # Right: Controls (scrollable with extra bottom margin!)
    var right := _panel(Color("#0c1e28"))
    right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right.size_flags_stretch_ratio = 1.0
    right.custom_minimum_size.x = 290
    body.add_child(right)

    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    right.add_child(scroll)
    var col := VBoxContainer.new()
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    col.add_theme_constant_override("separation", 7)
    scroll.add_child(col)

    task_title = _label("", 16, Color("#eef6f8"))
    col.add_child(task_title)
    task_desc = _label("", 13, Color("#bad1da"))
    col.add_child(task_desc)
    status_label = _label("", 12, Color("#7ef0c4"))
    col.add_child(status_label)
    col.add_child(HSeparator.new())

    # Step 0: Probe scanning + Doppler + Compression
    scan_box = VBoxContainer.new()
    scan_box.add_theme_constant_override("separation", 7)
    col.add_child(scan_box)
    scan_box.add_child(_label("Lineer Probu Kasık Kıvrımında Kaydır (Ortala):", 13, Color("#98d9e8")))
    probe_slider = _slider(-0.8, 0.8, 0.02, -0.35, _on_probe_changed)
    scan_box.add_child(probe_slider)
    scan_box.add_child(_label("Kazanç (Gain — Parlaklık):", 12, Color("#98d9e8")))
    gain_slider = _slider(0.25, 0.95, 0.02, 0.58, func(v): usg_canvas.gain = v)
    scan_box.add_child(gain_slider)
    doppler_btn = _button("🔴🔵 Renkli Doppler + PW AÇ", _on_toggle_doppler, 42.0)
    scan_box.add_child(doppler_btn)
    compress_btn = _button("👇 Probla Bastır (Ven Kompresyonu)", _on_toggle_compress, 42.0)
    scan_box.add_child(compress_btn)

    # Step 1: In-plane Needle Guidance
    needle_box = VBoxContainer.new()
    needle_box.add_theme_constant_override("separation", 7)
    col.add_child(needle_box)
    needle_box.add_child(_label("In-Plane İğne Açısı (24°–58°):", 13, Color("#98d9e8")))
    angle_slider = _slider(24.0, 58.0, 1.0, 40.0, _on_needle_changed)
    needle_box.add_child(angle_slider)
    needle_box.add_child(_label("İğneyi Lateralden Mediale İlerlet:", 13, Color("#98d9e8")))
    adv_slider = _slider(0.0, 1.0, 0.01, 0.0, _on_needle_changed)
    needle_box.add_child(adv_slider)
    needle_readout = _label("", 12, Color("#d4e7ee"))
    needle_box.add_child(needle_readout)

    # Step 2: Aspiration & Perineural Local Anesthetic Injection
    inject_box = VBoxContainer.new()
    inject_box.add_theme_constant_override("separation", 7)
    col.add_child(inject_box)
    inject_box.add_child(_label("Hazırlanan Lokal Anestezik Şırıngası:", 12, Color("#98d9e8")))
    syringe_picker = OptionButton.new()
    syringe_picker.custom_minimum_size.y = 40
    syringe_picker.focus_mode = Control.FOCUS_NONE
    inject_box.add_child(syringe_picker)
    aspirate_btn = _button("1 • Negatif Aspirasyon Kontrolü (Kan Yok)", _on_aspirate, 44.0)
    inject_box.add_child(aspirate_btn)
    inject_btn = _button("2 • Perinöral Enjekte Et (Donut Yayılımı)", _on_inject, 46.0)
    inject_btn.disabled = true
    inject_box.add_child(inject_btn)

    feedback_label = _label("", 13, Color("#ffd166"))
    col.add_child(feedback_label)

    confirm_btn = _button("SONRAKİ ADIM", _on_confirm, 46.0)
    col.add_child(confirm_btn)

    var bottom_pad := Control.new()
    bottom_pad.custom_minimum_size = Vector2(0, 18)
    col.add_child(bottom_pad)


func _enter_task(idx: int) -> void:
    task_index = idx
    scan_box.visible = (idx == 0)
    needle_box.visible = (idx == 1)
    inject_box.visible = (idx == 2)
    progress_bar.value = float(idx) * 33.3
    match idx:
        0:
            task_title.text = "1 / 3  •  USG TARAMA & NAVEL ANATOMİSİ"
            task_desc.text = "Lineer probu ortala; lateralden mediale Sinir (N) – Arter (A) – Ven (V) dizilimini tanı. Doppler ile nabız veren arteri, kompresyonla ezilen veni doğrula."
            confirm_btn.text = "IN-PLANE İĞNE GİRİŞİNE GEÇ"
            confirm_btn.disabled = true
            _refresh_scan_status()
        1:
            task_title.text = "2 / 3  •  IN-PLANE İĞNE İLERLETME"
            task_desc.text = "İğneyi lateralden girip Fasya İliaka'yı geçerek femoral sinirin hemen yanına (perinöral) konumla. Artere ve sinir çekirdeğine girme."
            usg_canvas.needle_visible = true
            usg_canvas.compressing = false
            confirm_btn.text = "ASPİRASYON & ENJEKSİYONA GEÇ"
            confirm_btn.disabled = true
            _on_needle_changed(0.0)
        2:
            task_title.text = "3 / 3  •  ASPİRASYON & DONUT ENJEKSİYONU"
            task_desc.text = "Önce negatif aspirasyonla damar içinde olmadığını doğrula; ardından lokal anesteziği verip sinir çevresindeki anekoik yayılımı (Donut işareti) izle."
            _refresh_syringes()
            aspirated_ok = false
            injected_ok = false
            aspirate_btn.disabled = false
            aspirate_btn.text = "1 • Negatif Aspirasyon Kontrolü (Kan Yok)"
            inject_btn.disabled = true
            inject_btn.text = "2 • Perinöral Enjekte Et (Donut Yayılımı)"
            confirm_btn.text = "USG BLOĞUNU TAMAMLA"
            confirm_btn.disabled = true


func _on_cycle_depth() -> void:
    AudioManagerScript.play_event("click")
    var depths := [3.5, 4.5, 6.0]
    var cur_idx := 1
    for i in range(depths.size()):
        if absf(usg_canvas.depth_cm - depths[i]) < 0.2:
            cur_idx = i
            break
    usg_canvas.depth_cm = depths[(cur_idx + 1) % depths.size()]
    if depth_btn != null:
        depth_btn.text = "DERİNLİK: %.1f cm" % usg_canvas.depth_cm
    usg_canvas.queue_redraw()


func _on_toggle_freeze() -> void:
    AudioManagerScript.play_event("click")
    usg_canvas.frozen = not usg_canvas.frozen
    if freeze_btn != null:
        freeze_btn.text = "▶ CANLI" if usg_canvas.frozen else "❄ DONDUR"
    usg_canvas.queue_redraw()


func _on_toggle_labels() -> void:
    AudioManagerScript.play_event("click")
    usg_canvas.show_labels = not usg_canvas.show_labels


func _on_probe_changed(v: float) -> void:
    usg_canvas.probe_offset = v
    _refresh_scan_status()


func _on_toggle_doppler() -> void:
    usg_canvas.doppler_on = not usg_canvas.doppler_on
    doppler_used = true
    if usg_canvas.doppler_on:
        AudioManagerScript.play_event("usg_doppler")
        doppler_btn.text = "✓ Renkli Doppler + PW AÇIK (Arter Nabız Veriyor)"
        feedback_label.text = "Doppler aktif: Femoral arter kırmızı/turuncu pulsatil akım ve altta trifazik PW spektral dalga gösteriyor; sinir lateralde akımsız ve hiperekoik!"
    else:
        doppler_btn.text = "🔴🔵 Renkli Doppler + PW AÇ"
    _refresh_scan_status()


func _on_toggle_compress() -> void:
    AudioManagerScript.play_event("click")
    usg_canvas.compressing = not usg_canvas.compressing
    compress_used = true
    if usg_canvas.compressing:
        compress_btn.text = "✓ Kompresyon AÇIK (Ven Ezildi, Arter Yuvarlak)"
        feedback_label.text = "Kompresyon testi: Medialdeki femoral ven tamamen kollabe oldu, femoral arter yuvarlak kaldı ✓"
    else:
        compress_btn.text = "👇 Probla Bastır (Ven Kompresyonu)"
    _refresh_scan_status()


func _refresh_scan_status() -> void:
    var centered := absf(usg_canvas.probe_offset) <= 0.22
    status_label.text = "Prob hizası: %s  •  Doppler: %s  •  Kompresyon: %s" % [
        "Ortalandı ✓" if centered else "Kaydır (ortala)",
        "Yapıldı ✓" if doppler_used else "Bekliyor",
        "Yapıldı ✓" if compress_used else "Bekliyor"
    ]
    confirm_btn.disabled = not (centered and (doppler_used or compress_used))


func _on_needle_changed(_v: float) -> void:
    usg_canvas.needle_angle_deg = angle_slider.value
    usg_canvas.needle_advance = adv_slider.value
    var rect := Rect2(Vector2(8.0, 28.0), Vector2(maxf(usg_canvas.size.x - 56.0, 120.0), maxf(usg_canvas.size.y - 38.0, 120.0)))
    var zone := usg_canvas.evaluate_needle_zone(rect)
    _update_needle_feedback(zone)


func _on_needle_zone_changed(zone: String) -> void:
    if zone == "perineural_ok" and not fascia_popped:
        fascia_popped = true
        AudioManagerScript.play_event("pop")
    elif zone == "artery" or zone == "vein":
        vessel_warnings += 1
        score = maxi(50, score - 10)
        AudioManagerScript.play_event("error")
    elif zone == "intraneural":
        AudioManagerScript.play_event("thud")
    _update_needle_feedback(zone)


func _update_needle_feedback(zone: String) -> void:
    needle_readout.text = "Açı: %.0f°   •   İlerleme: %d%%" % [usg_canvas.needle_angle_deg, roundi(usg_canvas.needle_advance * 100.0)]
    match zone:
        "artery":
            feedback_label.text = "⚠ DİKKAT: Femoral artere girdin! İğneyi hemen geri çek, açıyı düzelt!"
            confirm_btn.disabled = true
        "vein":
            feedback_label.text = "⚠ DİKKAT: Femoral vene yaklaştın/girdin! Geri çek."
            confirm_btn.disabled = true
        "intraneural":
            feedback_label.text = "⚠ İntranöral (sinir içi) risk! Sinirin merkezine girme, hemen kenarına (perinöral) çekil."
            confirm_btn.disabled = true
        "perineural_ok":
            feedback_label.text = "✓ Fasya İliaka geçildi! İğne ucu femoral sinirin hemen yanında (perinöral hedef alan)."
            confirm_btn.disabled = false
        "deep_fascia":
            feedback_label.text = "Fasya iliaka altındasın — iğne ucunu sinirin hemen kenarına hizala."
            confirm_btn.disabled = true
        _:
            feedback_label.text = "İğneyi lateralden 24°–36° açıyla Fasya İliaka'yı geçip femoral sinir kenarına ilerlet."
            confirm_btn.disabled = true


func _refresh_syringes() -> void:
    syringe_picker.clear()
    for entry in prepared_syringes:
        var s: Dictionary = entry
        syringe_picker.add_item("%s — %.1f mL" % [str(s.get("label", "?")), float(s.get("volume", 0.0))])
    if prepared_syringes.is_empty():
        syringe_picker.add_item("Bupivakain %0,25 — 20.0 mL (Eğitim Şırıngası)")


func _on_aspirate() -> void:
    AudioManagerScript.play_event("click")
    aspirated_ok = true
    aspirate_btn.text = "✓ Aspirasyon Negatif (Kan Gelmedi)"
    aspirate_btn.disabled = true
    inject_btn.disabled = false
    feedback_label.text = "Aspirasyon negatif — damar içinde değilsin. Şimdi lokal anesteziği yavaşça enjekte edebilirsin."


func _on_inject() -> void:
    AudioManagerScript.play_event("inject")
    var amount := 50.0
    var chosen_idx := syringe_picker.selected
    if chosen_idx >= 0 and chosen_idx < prepared_syringes.size():
        var s: Dictionary = prepared_syringes[chosen_idx]
        if str(s.get("drug", "")) != "bupivacaine_block":
            AudioManagerScript.play_event("error")
            feedback_label.text = "⚠ Bu şırınga periferik blok ilacı değil! Bupivakain %0,25 seç."
            return
        amount = float(s.get("volume", 20.0)) * float(s.get("conc", 2.5))
        prepared_syringes.erase(s)
    if sim_manager != null and sim_manager.has_method("give_drug"):
        sim_manager.call("give_drug", "bupivacaine_block", amount, "perineural")
    usg_canvas.target_la_spread = 1.0
    injected_ok = true
    inject_btn.disabled = true
    inject_btn.text = "✓ Perinöral Enjeksiyon Tamamlandı"
    confirm_btn.disabled = false
    feedback_label.text = "✓ Harika! Femoral sinir çevresinde anekoik 'Donut / Halo' yayılımı net görülüyor (%.0f mg Bupivakain %%0,25)." % amount


func _on_confirm() -> void:
    AudioManagerScript.play_event("click")
    if task_index == 0:
        _enter_task(1)
    elif task_index == 1:
        _enter_task(2)
    elif task_index == 2 and injected_ok:
        progress_bar.value = 100.0
        completed.emit(true, score)


func _process(_delta: float) -> void:
    if usg_canvas != null and sim_manager != null and sim_manager.get("patient") != null:
        usg_canvas.heart_rate = clampf(float(sim_manager.patient.heart_rate), 45.0, 145.0)
        usg_canvas.resp_rate = clampf(float(sim_manager.patient.respiratory_rate), 8.0, 26.0)


func _label(txt: String, sz: int, col: Color) -> Label:
    var l := Label.new()
    l.text = txt
    l.add_theme_font_size_override("font_size", sz)
    l.add_theme_color_override("font_color", col)
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    return l


func _button(txt: String, cb: Callable, h: float) -> Button:
    var b := Button.new()
    b.text = txt
    b.custom_minimum_size.y = h
    b.focus_mode = Control.FOCUS_NONE
    b.pressed.connect(cb)
    return b


func _slider(min_v: float, max_v: float, step_v: float, val: float, cb: Callable) -> HSlider:
    var s := HSlider.new()
    s.min_value = min_v
    s.max_value = max_v
    s.step = step_v
    s.value = val
    s.custom_minimum_size.y = 30
    s.value_changed.connect(cb)
    return s


func _panel(bg: Color) -> PanelContainer:
    var p := PanelContainer.new()
    var st := StyleBoxFlat.new()
    st.bg_color = bg
    st.border_color = Color("#1e4552")
    st.set_border_width_all(1)
    st.set_corner_radius_all(10)
    st.content_margin_left = 10
    st.content_margin_right = 10
    st.content_margin_top = 8
    st.content_margin_bottom = 8
    p.add_theme_stylebox_override("panel", st)
    return p
