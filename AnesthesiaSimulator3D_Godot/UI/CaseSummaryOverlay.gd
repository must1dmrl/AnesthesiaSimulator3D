extends Control

# Friendly Faculty-Student Case Debrief Summary Overlay
# No harsh exam scores or fail stamps: clearly summarizes drugs, fluids, airway/block steps,
# and clinical talking points for bedside discussion with the supervising instructor.

signal main_menu_requested
signal restart_requested

const DrugDataScript = preload("res://Core/DrugData.gd")

var title_label: Label
var subtitle_label: Label
var summary_text: RichTextLabel


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    visible = false
    mouse_filter = Control.MOUSE_FILTER_STOP
    z_index = 340
    _build()


func _build() -> void:
    var scrim := ColorRect.new()
    scrim.color = Color(0.0, 0.0, 0.0, 0.82)
    scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(scrim)

    var card := PanelContainer.new()
    card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    card.custom_minimum_size = Vector2(880, 610)
    card.grow_horizontal = Control.GROW_DIRECTION_BOTH
    card.grow_vertical = Control.GROW_DIRECTION_BOTH
    var st := StyleBoxFlat.new()
    st.bg_color = Color(0.04, 0.08, 0.11, 0.98)
    st.border_color = Color("#4cf0b0")
    st.set_border_width_all(2)
    st.set_corner_radius_all(16)
    st.content_margin_left = 24
    st.content_margin_right = 24
    st.content_margin_top = 20
    st.content_margin_bottom = 20
    card.add_theme_stylebox_override("panel", st)
    add_child(card)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 10)
    card.add_child(col)

    title_label = Label.new()
    title_label.text = "VAKA ÖZETİ — KLİNİK DEĞERLENDİRME"
    title_label.add_theme_font_size_override("font_size", 22)
    title_label.add_theme_color_override("font_color", Color("#5bf0b5"))
    col.add_child(title_label)

    subtitle_label = Label.new()
    subtitle_label.add_theme_font_size_override("font_size", 14)
    subtitle_label.add_theme_color_override("font_color", Color("#9ec1cc"))
    col.add_child(subtitle_label)

    col.add_child(HSeparator.new())

    summary_text = RichTextLabel.new()
    summary_text.bbcode_enabled = true
    summary_text.fit_content = false
    summary_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
    summary_text.add_theme_font_size_override("normal_font_size", 15)
    summary_text.add_theme_font_size_override("bold_font_size", 16)
    summary_text.add_theme_color_override("default_color", Color("#e5f1f4"))
    col.add_child(summary_text)

    var btn_row := HBoxContainer.new()
    btn_row.add_theme_constant_override("separation", 12)
    col.add_child(btn_row)

    var restart_btn := Button.new()
    restart_btn.text = "VAKAYI YENİDEN BAŞLAT"
    restart_btn.custom_minimum_size.y = 48
    restart_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    restart_btn.focus_mode = Control.FOCUS_NONE
    restart_btn.pressed.connect(func():
        visible = false
        restart_requested.emit())
    btn_row.add_child(restart_btn)

    var menu_btn := Button.new()
    menu_btn.text = "ANA MENÜYE DÖN"
    menu_btn.custom_minimum_size.y = 48
    menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    menu_btn.focus_mode = Control.FOCUS_NONE
    menu_btn.pressed.connect(func():
        visible = false
        main_menu_requested.emit())
    btn_row.add_child(menu_btn)


func open_summary(case_info: Dictionary, sim_manager: Node, extra: Dictionary) -> void:
    visible = true
    var num := int(case_info.get("number", 1))
    title_label.text = "VAKA %03d TAMAMLANDI  —  KLİNİK ÖZET" % num
    subtitle_label.text = "%s  •  %s" % [str(case_info.get("title", "")), str(case_info.get("subtitle", ""))]

    var p = sim_manager.patient if sim_manager != null else null
    var lines: Array[String] = []
    var elapsed := float(sim_manager.simulation_time) if sim_manager != null else 0.0
    var mins := int(elapsed / 60.0)
    var secs := int(elapsed) % 60
    lines.append("[b][color=#5bf0b5]1. Vaka Süresi ve Vital Özet[/color][/b]")
    if p != null:
        lines.append("• Toplam simülasyon süresi: %02d:%02d" % [mins, secs])
        lines.append("• Gözlenen en düşük SpO₂: [b]%%%d[/b]   •   Son TA: [b]%d/%d mmHg[/b]   •   Son KTA: [b]%d /dk[/b]" % [
            roundi(float(p.lowest_spo2)), roundi(float(p.systolic_bp)), roundi(float(p.diastolic_bp)), roundi(float(p.heart_rate))
        ])

    lines.append("\n[b][color=#5bf0b5]2. Uygulanan İlaçlar ve IV Sıvı[/color][/b]")
    if p != null and p.drug_log.size() > 0:
        for entry in p.drug_log:
            var e: Dictionary = entry
            var did := str(e.get("id", ""))
            var amt := float(e.get("amount", 0.0))
            if did == "iv_fluid":
                lines.append("• IV Kristaloid Bolusu: %d mL" % roundi(amt))
            else:
                var d := DrugDataScript.get_drug(did)
                var nm := str(d.get("short", did))
                var desc := DrugDataScript.describe_amount(did, amt, float(p.weight_kg))
                var rating := str(e.get("rating", ""))
                lines.append("• %s: %s  (%s)" % [nm, desc, rating])
    else:
        lines.append("• Kayıtlı ilaç uygulaması yok.")
    if p != null and float(p.fluid_given_ml) > 0.0:
        lines.append("• Toplam IV sıvı: [b]%d mL[/b]" % roundi(float(p.fluid_given_ml)))

    lines.append("\n[b][color=#5bf0b5]3. Uygulanan İşlemler[/color][/b]")
    var cid := str(case_info.get("id", "case_001"))
    if cid == "case_002":
        var lvl := float(p.spinal_level) if p != null else 99.0
        var lvl_txt := "T%d" % roundi(lvl) if lvl <= 12.0 else "Değerlendirilmedi"
        lines.append("• Spinal anestezi tamamlandı — duyusal blok seviyesi: [b]%s[/b]" % lvl_txt)
    elif cid == "case_005":
        lines.append("• USG eşliğinde Femoral Sinir Bloğu (NAVEL + Doppler + In-Plane + Perinöral Donut yayılımı) tamamlandı.")
    else:
        var dev_lbl := "LMA (Laringeal Maske)" if cid == "case_004" else "Endotrakeal Tüp (3D Laringoskopi)"
        var intub_s := roundi(float(p.intubation_seconds)) if p != null else 0
        lines.append("• Havayolu yöntemi: [b]%s[/b] (işlem süresi ~%d sn)" % [dev_lbl, intub_s])
        if p != null and bool(p.auscultation_done):
            lines.append("• Stetoskop oskültasyonu: [b]%s[/b]" % str(p.auscultation_result))
        if p != null and bool(p.extubated):
            lines.append("• Uyandırma ve ekstübasyon/çıkarma: [b]Güvenle tamamlandı (TOF %%%d)[/b]" % roundi(float(p.tof_ratio()) * 100.0))

    lines.append("\n[b][color=#ffd166]4. Hoca ile Değerlendirme Notları[/color][/b]")
    var notes: Array[String] = []
    if p != null and float(p.lowest_spo2) >= 92.0:
        notes.append("• Oksijenizasyon tüm vaka boyunca güvenle korundu (SpO₂ ≥ %92).")
    elif p != null:
        notes.append("• İşlem sırasında SpO₂ %%%d düzeyine geriledi — preoksijenasyon ve erken balon-maske kurtarması konuşulabilir." % roundi(float(p.lowest_spo2)))
    if int(extra.get("awareness_events", 0)) > 0:
        notes.append("• İdame sırasında anestezi derinliği geçici olarak düştü — entübasyon sonrası sevofluranı erken açma alışkanlığı konuşulabilir.")
    if cid == "case_002" and p != null and float(p.fluid_given_ml) > 0.0:
        notes.append("• Spinal sempatik blok sonrası hemodinami IV sıvı desteğiyle yönetildi.")
    if cid == "case_005":
        notes.append("• USG eşliğinde iğne ucunu sürekli görmenin (in-plane) ve negatif aspirasyonun LAST önlemedeki rolü değerlendirilebilir.")
    if notes.is_empty():
        notes.append("• Vaka temel klinik adımlarıyla düzenli ve güvenli biçimde tamamlandı.")
    for n in notes:
        lines.append(n)
    lines.append("\n[i][color=#89a8b5]Eğitim amaçlı klinik simülasyon özetidir; gerçek hasta bakımı için ölçüt değildir.[/color][/i]")
    summary_text.text = "\n".join(PackedStringArray(lines))
