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

    var speckle_tex: ImageTexture
    var clock := 0.0
    var heart_rate := 74.0
    var probe_offset := -0.35      # -1..1 (0.0 = ideal centered femoral triangle)
    var gain := 0.55               # 0.2..1.0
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
        _generate_speckle()

    func _generate_speckle() -> void:
        var w := 240
        var h := 170
        var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
        var rng := RandomNumberGenerator.new()
        rng.seed = 20261224
        for y in range(h):
            var depth_t := float(y) / float(h)
            var base_v := 0.14 + 0.10 * sin(depth_t * 14.0) * 0.5
            for x in range(w):
                var sp := rng.randf_range(0.0, 1.0)
                # Rayleigh-like ultrasound speckle grain + subtle horizontal tissue striations
                var streak := sin(float(y) * 0.65 + sin(float(x) * 0.08) * 1.4) * 0.04
                var lum := clampf(base_v + (sp * sp) * 0.24 + streak - depth_t * 0.06, 0.02, 0.72)
                img.set_pixel(x, y, Color(lum, lum * 1.03, lum * 1.08, 1.0))
        speckle_tex = ImageTexture.create_from_image(img)

    func _process(delta: float) -> void:
        clock += delta
        la_spread = move_toward(la_spread, target_la_spread, delta * 0.55)
        queue_redraw()

    func _anatomy_centers(rect: Rect2) -> Dictionary:
        var shift_x := -probe_offset * rect.size.x * 0.26
        var comp_y := 8.0 if compressing else 0.0
        var cx := rect.position.x + rect.size.x * 0.50 + shift_x
        var cy := rect.position.y + rect.size.y * 0.44 + comp_y
        # NAVEL order (Lateral LEFT -> Medial RIGHT): Nerve -> Artery -> Vein
        return {
            "nerve": Vector2(cx - rect.size.x * 0.145, cy + rect.size.y * 0.02),
            "artery": Vector2(cx + rect.size.x * 0.02, cy),
            "vein": Vector2(cx + rect.size.x * 0.17, cy + rect.size.y * 0.01),
            "fascia_y": cy - rect.size.y * 0.085,
            "lata_y": rect.position.y + rect.size.y * 0.20 + comp_y * 0.5,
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
        var ref_s := minf(rect.size.x, rect.size.y)
        var r_art := ref_s * 0.068
        var r_nerve_core := ref_s * 0.025
        var r_perineural := ref_s * 0.145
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
        draw_rect(full, Color("#03070a"))
        var pad_top := 28.0
        var pad_right := 44.0
        var screen := Rect2(Vector2(8.0, pad_top), Vector2(maxf(size.x - pad_right - 12.0, 120.0), maxf(size.y - pad_top - 10.0, 120.0)))

        # B-mode acoustic speckle backdrop modulated by Gain
        var g_mod := Color(0.55 + gain * 0.9, 0.58 + gain * 0.9, 0.62 + gain * 0.9, 1.0)
        if speckle_tex != null:
            draw_texture_rect(speckle_tex, screen, false, g_mod)

        var a := _anatomy_centers(screen)
        var nerve_p: Vector2 = a["nerve"]
        var art_p: Vector2 = a["artery"]
        var vein_p: Vector2 = a["vein"]
        var fascia_y: float = a["fascia_y"]
        var lata_y: float = a["lata_y"]

        # Iliopsoas muscle hypoechoic bed deep to fascia iliaca
        var muscle_rect := Rect2(screen.position.x, fascia_y + 10.0, screen.size.x, screen.end.y - (fascia_y + 10.0))
        draw_rect(muscle_rect, Color(0.06, 0.08, 0.10, 0.38))
        # Subtle fibrillar echogenic muscle striations
        for s_i in range(6):
            var sy := fascia_y + 26.0 + float(s_i) * (muscle_rect.size.y / 6.5)
            if sy < screen.end.y - 6.0:
                draw_line(Vector2(screen.position.x + 8.0, sy), Vector2(screen.end.x - 8.0, sy + 6.0),
                    Color(0.55, 0.60, 0.66, 0.16 * gain), 1.5)

        # Hyperechoic Fascia Lata (superficial bright sheet)
        var lata_pts := PackedVector2Array()
        for i in range(24):
            var u := float(i) / 23.0
            var x := screen.position.x + u * screen.size.x
            var y := lata_y + sin(u * PI * 1.4) * 5.0
            lata_pts.append(Vector2(x, y))
        draw_polyline(lata_pts, Color(0.86, 0.90, 0.94, 0.62 * gain), 2.5, true)

        # Hyperechoic Fascia Iliaca (distinct curved white sheet arching over nerve, passing under vessels)
        var fi_pts := PackedVector2Array()
        for i in range(28):
            var u := float(i) / 27.0
            var x := screen.position.x + u * screen.size.x
            var dist_from_art := (x - art_p.x) / maxf(screen.size.x, 1.0)
            var dip := 26.0 * smoothstep(-0.04, 0.14, dist_from_art)
            var y := fascia_y + dip + sin(u * PI * 2.0) * 3.0
            fi_pts.append(Vector2(x, y))
        draw_polyline(fi_pts, Color(0.95, 0.97, 1.0, 0.78 * gain), 3.0, true)

        # Local Anesthetic anechoic spread ("Donut / Halo Sign") around femoral nerve!
        if la_spread > 0.01:
            var halo_r := screen.size.x * (0.045 + 0.085 * la_spread)
            draw_circle(nerve_p, halo_r, Color(0.01, 0.02, 0.03, 0.78))
            draw_arc(nerve_p, halo_r, 0.0, TAU, 36, Color(0.55, 0.85, 0.95, 0.45), 1.8, true)

        # FEMORAL NERVE (Lateral — hyperechoic triangular honeycomb bundle!)
        var nr := screen.size.x * 0.056
        var nerve_poly := PackedVector2Array([
            nerve_p + Vector2(-nr * 1.15, nr * 0.42),
            nerve_p + Vector2(nr * 1.10, nr * 0.38),
            nerve_p + Vector2(0.0, -nr * 0.85),
        ])
        draw_colored_polygon(nerve_poly, Color(0.84 * gain + 0.12, 0.87 * gain + 0.10, 0.90 * gain + 0.08, 0.88))
        # Honeycomb hypoechoic fascicle dots inside bright epineurium
        var fascicles := [
            Vector2(-0.35, 0.10), Vector2(0.0, -0.25), Vector2(0.35, 0.10),
            Vector2(-0.15, 0.22), Vector2(0.20, 0.22), Vector2(0.0, 0.04)
        ]
        for f in fascicles:
            draw_circle(nerve_p + f * nr, nr * 0.17, Color(0.14, 0.17, 0.20, 0.85))
        draw_polyline(PackedVector2Array([nerve_poly[0], nerve_poly[1], nerve_poly[2], nerve_poly[0]]),
            Color(0.98, 0.98, 1.0, 0.85), 1.8, true)

        # FEMORAL ARTERY (Middle — pulsating anechoic circle, thick echogenic wall!)
        var pulse := pow(maxf(0.0, sin(clock * TAU * (heart_rate / 60.0))), 3.0)
        var r_art := screen.size.x * (0.052 + 0.006 * pulse)
        draw_circle(art_p, r_art + 3.0, Color(0.75 * gain + 0.1, 0.78 * gain + 0.1, 0.82 * gain + 0.1, 0.75))
        draw_circle(art_p, r_art, Color(0.015, 0.02, 0.03, 0.96))
        if doppler_on:
            # Color Doppler box + pulsatile red/orange arterial turbulence
            var dop_box := Rect2(art_p - Vector2(r_art * 2.2, r_art * 1.9), Vector2(r_art * 5.2, r_art * 3.8))
            draw_rect(dop_box, Color("#ffd166"), false, 1.8)
            var flow_alpha := 0.55 + 0.42 * pulse
            draw_circle(art_p, r_art * 0.88, Color(0.95, 0.18 + 0.25 * pulse, 0.12, flow_alpha))
            draw_circle(art_p + Vector2(-2.0, -2.0), r_art * 0.45, Color(1.0, 0.72, 0.18, flow_alpha * 0.8))

        # FEMORAL VEIN (Medial — compressible oval; flattens dramatically when compressing!)
        var vr_x := screen.size.x * (0.068 if compressing else 0.056)
        var vr_y := screen.size.x * (0.012 if compressing else 0.048)
        var vein_pts := PackedVector2Array()
        for i in range(24):
            var ang := TAU * float(i) / 24.0
            vein_pts.append(vein_p + Vector2(cos(ang) * vr_x, sin(ang) * vr_y))
        draw_colored_polygon(vein_pts, Color(0.02, 0.025, 0.035, 0.95))
        draw_polyline(vein_pts, Color(0.65 * gain, 0.70 * gain, 0.75 * gain, 0.65), 1.6, true)
        if doppler_on and not compressing:
            # Subtle slow venous blue tint
            var vblue := PackedVector2Array()
            for i in range(20):
                var ang := TAU * float(i) / 20.0
                vblue.append(vein_p + Vector2(cos(ang) * vr_x * 0.78, sin(ang) * vr_y * 0.78))
            draw_colored_polygon(vblue, Color(0.10, 0.38, 0.92, 0.42))

        # In-Plane Echogenic Block Needle (bright reflective white shaft + bevel tip!)
        if needle_visible and needle_advance > 0.02:
            var npts := needle_points(screen)
            var n0: Vector2 = npts[0]
            var n1: Vector2 = npts[1]
            # Soft acoustic reverberation glow along needle
            draw_line(n0, n1, Color(0.90, 0.98, 1.0, 0.30), 6.5, true)
            draw_line(n0, n1, Color(1.0, 1.0, 1.0, 0.96), 2.5, true)
            draw_circle(n1, 3.8, Color("#7ef5ff"))

            var zone := evaluate_needle_zone(screen)
            if zone != last_zone:
                last_zone = zone
                needle_state_changed.emit(zone)

        # Frame & Depth Scale (right edge: 0..4.5 cm)
        draw_rect(screen, Color("#244b5a"), false, 2.0)
        var f := ThemeDB.fallback_font
        draw_string(f, Vector2(10, 19), "12 MHz LİNEER   •   B-MOD%s%s" % [
            "  +  DOPPLER" if doppler_on else "",
            "  •  KOMPRESYON" if compressing else ""
        ], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#7ae8c8"))
        draw_string(f, Vector2(screen.position.x + 8, screen.position.y + 16), "◀ LATERAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#9ad5e6"))
        draw_string(f, Vector2(screen.end.x - 68, screen.position.y + 16), "MEDİAL ▶", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#9ad5e6"))

        for cm in range(5):
            var ty := screen.position.y + (float(cm) / 4.5) * screen.size.y
            draw_line(Vector2(screen.end.x + 2, ty), Vector2(screen.end.x + 10, ty), Color("#6fa6b8"), 1.5)
            draw_string(f, Vector2(screen.end.x + 12, ty + 4), "%d cm" % cm, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#8ab8c7"))

        # Optional anatomical teaching labels (NAVEL) — respects guided_hints / toggle!
        if show_labels:
            draw_string(f, nerve_p + Vector2(-38, -nr - 8), "Femoral Sinir (N)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#6ef7be"))
            draw_string(f, art_p + Vector2(-28, r_art + 15), "Arter (A)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#ff7c7c"))
            draw_string(f, vein_p + Vector2(-20, maxf(vr_y, 12.0) + 15), "Ven (V)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#7ab4ff"))
            draw_string(f, Vector2(screen.position.x + 10, fascia_y - 5), "Fasya İliaka", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#e8eef2"))
            if la_spread > 0.25:
                draw_string(f, nerve_p + Vector2(-36, nr + 22), "Lokal Anestezik (Donut)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#7ef5ff"))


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
    outer.add_theme_constant_override("separation", 8)
    add_child(outer)

    # Header
    var header := _panel(Color("#0e222c"))
    outer.add_child(header)
    var hrow := HBoxContainer.new()
    hrow.add_theme_constant_override("separation", 10)
    header.add_child(hrow)
    var title := _label("USG EŞLİĞİNDE FEMORAL SİNİR BLOĞU  (NAVEL ANATOMİSİ)", 17, Color("#62f0bc"))
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    hrow.add_child(title)
    labels_btn = _button("ETİKET AÇ/KAPA", _on_toggle_labels, 36.0)
    hrow.add_child(labels_btn)
    hrow.add_child(_button("GERİ", func(): back_requested.emit(), 36.0))

    progress_bar = ProgressBar.new()
    progress_bar.min_value = 0.0
    progress_bar.max_value = 100.0
    progress_bar.custom_minimum_size.y = 12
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
    usg_canvas.custom_minimum_size = Vector2(480, 320)
    usg_canvas.needle_state_changed.connect(_on_needle_zone_changed)
    left.add_child(usg_canvas)

    # Right: Controls
    var right := _panel(Color("#0c1e28"))
    right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right.size_flags_stretch_ratio = 1.0
    right.custom_minimum_size.x = 320
    body.add_child(right)

    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    right.add_child(scroll)
    var col := VBoxContainer.new()
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    col.add_theme_constant_override("separation", 8)
    scroll.add_child(col)

    task_title = _label("", 17, Color("#eef6f8"))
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
    gain_slider = _slider(0.25, 0.95, 0.02, 0.55, func(v): usg_canvas.gain = v)
    scan_box.add_child(gain_slider)
    doppler_btn = _button("🔴🔵 Renkli Doppler AÇ (Arteri Doğrula)", _on_toggle_doppler, 42.0)
    scan_box.add_child(doppler_btn)
    compress_btn = _button("👇 Probla Bastır (Ven Kompresyon Testi)", _on_toggle_compress, 42.0)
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
        doppler_btn.text = "✓ Renkli Doppler AÇIK (Arter Nabız Veriyor)"
        feedback_label.text = "Doppler aktif: Femoral arter kırmızı/turuncu pulsatil akım gösteriyor; sinir lateralde akımsız ve hiperekoik!"
    else:
        doppler_btn.text = "🔴🔵 Renkli Doppler AÇ (Arteri Doğrula)"
    _refresh_scan_status()


func _on_toggle_compress() -> void:
    AudioManagerScript.play_event("click")
    usg_canvas.compressing = not usg_canvas.compressing
    compress_used = true
    if usg_canvas.compressing:
        compress_btn.text = "✓ Kompresyon AÇIK (Ven Ezildi, Arter Yuvarlak)"
        feedback_label.text = "Kompresyon testi: Medialdeki femoral ven tamamen kollabe oldu, femoral arter yuvarlak kaldı ✓"
    else:
        compress_btn.text = "👇 Probla Bastır (Ven Kompresyon Testi)"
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
    if sim_manager != null and sim_manager.get("patient") != null:
        usg_canvas.heart_rate = float(sim_manager.patient.heart_rate)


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
