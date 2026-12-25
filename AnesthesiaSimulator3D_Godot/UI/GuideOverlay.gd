extends Control

# First-time welcome onboarding screen AND full "Nasıl Oynanır?" (How to Play) guide.
# Designed for crisp phone readability at any UI scale with responsive margins & scrolling.

signal closed
signal checklist_requested

const ACCENT := Color("#4cf0b0")
const CYAN := Color("#67d6ff")
const TEXT_COLOR := Color("#edf6f8")
const MUTED := Color("#9db6c1")
const AMBER := Color("#f2c66d")

var title_label: Label
var subtitle_label: Label
var content_box: VBoxContainer
var footer_row: HBoxContainer
var primary_btn: Button
var secondary_btn: Button
var scroll: ScrollContainer


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    visible = false
    _build()


func _unhandled_input(event: InputEvent) -> void:
    if visible and event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        close()


func _box_style(bg: Color, border: Color, bw: int = 1, radius: int = 12, pad_h: int = 16, pad_v: int = 12) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = bg
    s.border_color = border
    s.set_border_width_all(bw)
    s.set_corner_radius_all(radius)
    s.content_margin_left = pad_h
    s.content_margin_right = pad_h
    s.content_margin_top = pad_v
    s.content_margin_bottom = pad_v
    return s


func _lbl(text_val: String, size_px: int, color: Color) -> Label:
    var l := Label.new()
    l.text = text_val
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.add_theme_font_size_override("font_size", size_px)
    l.add_theme_color_override("font_color", color)
    return l


func _card(heading: String, body: String, accent_col: Color) -> PanelContainer:
    var p := PanelContainer.new()
    p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    p.add_theme_stylebox_override("panel", _box_style(Color(0.055, 0.105, 0.138, 0.96), accent_col, 1, 10, 14, 11))
    var v := VBoxContainer.new()
    v.add_theme_constant_override("separation", 5)
    p.add_child(v)
    v.add_child(_lbl(heading, 16, accent_col))
    v.add_child(_lbl(body, 14, TEXT_COLOR))
    return p


func _build() -> void:
    var scrim := ColorRect.new()
    scrim.color = Color(0.01, 0.025, 0.04, 0.84)
    scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    scrim.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(scrim)

    var shell := PanelContainer.new()
    shell.anchor_left = 0.05
    shell.anchor_right = 0.95
    shell.anchor_top = 0.05
    shell.anchor_bottom = 0.95
    shell.add_theme_stylebox_override("panel", _box_style(Color(0.03, 0.065, 0.09, 0.99), ACCENT, 2, 16, 20, 16))
    add_child(shell)

    var root_col := VBoxContainer.new()
    root_col.add_theme_constant_override("separation", 10)
    shell.add_child(root_col)

    var header := HBoxContainer.new()
    header.add_theme_constant_override("separation", 12)
    root_col.add_child(header)

    var h_left := VBoxContainer.new()
    h_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    h_left.add_theme_constant_override("separation", 2)
    header.add_child(h_left)
    title_label = _lbl("HOŞ GELDİN", 21, TEXT_COLOR)
    h_left.add_child(title_label)
    subtitle_label = _lbl("", 13, ACCENT)
    h_left.add_child(subtitle_label)

    var close_btn := Button.new()
    close_btn.text = "KAPAT  ✕"
    close_btn.custom_minimum_size = Vector2(118, 42)
    close_btn.focus_mode = Control.FOCUS_NONE
    close_btn.add_theme_font_size_override("font_size", 14)
    close_btn.pressed.connect(close)
    header.add_child(close_btn)

    var sep := HSeparator.new()
    root_col.add_child(sep)

    scroll = ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    root_col.add_child(scroll)

    content_box = VBoxContainer.new()
    content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content_box.add_theme_constant_override("separation", 10)
    scroll.add_child(content_box)

    footer_row = HBoxContainer.new()
    footer_row.add_theme_constant_override("separation", 12)
    root_col.add_child(footer_row)

    secondary_btn = Button.new()
    secondary_btn.custom_minimum_size = Vector2(210, 46)
    secondary_btn.focus_mode = Control.FOCUS_NONE
    secondary_btn.add_theme_font_size_override("font_size", 14)
    footer_row.add_child(secondary_btn)

    var sp := Control.new()
    sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer_row.add_child(sp)

    primary_btn = Button.new()
    primary_btn.custom_minimum_size = Vector2(240, 46)
    primary_btn.focus_mode = Control.FOCUS_NONE
    primary_btn.add_theme_font_size_override("font_size", 15)
    primary_btn.add_theme_stylebox_override("normal", _box_style(Color(0.08, 0.34, 0.30, 1.0), ACCENT, 2, 10, 16, 8))
    primary_btn.add_theme_stylebox_override("hover", _box_style(Color(0.11, 0.42, 0.37, 1.0), ACCENT, 2, 10, 16, 8))
    primary_btn.add_theme_color_override("font_color", Color.WHITE)
    footer_row.add_child(primary_btn)


func _clear_content() -> void:
    for c in content_box.get_children():
        c.queue_free()
    if scroll != null:
        scroll.scroll_vertical = 0


func _disconnect_all(btn: Button) -> void:
    for conn in btn.pressed.get_connections():
        btn.pressed.disconnect(conn["callable"])


func open_welcome(case_title: String = "") -> void:
    _clear_content()
    title_label.text = "👋 ANESTEZİ SİMÜLATÖRÜ 3D'YE HOŞ GELDİN"
    subtitle_label.text = ("Aktif vaka: " + case_title) if case_title != "" else "İlk defa açanlar için 30 saniyelik hızlı başlangıç rehberi"

    content_box.add_child(_card(
        "1. 🪑 Tekerlekli Taburede Hareket ve Bakış",
        "• Sol alttaki yuvarlak joystick ile tekerlekli taburede ameliyathane içinde dolaş.\n• Ekranın sağ tarafını parmağınla sürükleyerek etrafa bak.\n• Üst çubuktaki «🪑 3. ŞAHIS / 👁 1. ŞAHIS» tuşuyla istediğin an kamera modunu değiştir.",
        ACCENT
    ))
    content_box.add_child(_card(
        "2. 👆 Ekipman ve Hastayla Etkileşim",
        "• Hasta, Mayo masasındaki beyaz Hasta Dosyası, İlaç Dolabı, Malzeme Arabası, Anestezi Cihazı, Monitör, Serum Askısı veya USG cihazına yaklaş.\n• Ortadaki «+» işareti nesneyi gösterdiğinde ekrana dokun — ilgili klinik panel hemen açılır.",
        CYAN
    ))
    content_box.add_child(_card(
        "3. 📋 Ne Yapacağını Unutursan: «GÖREVLER» ve «MENÜ»",
        "• Üst çubuktaki «📋 GÖREVLER» butonuna basarak bu vakada sırayla yapman gereken tüm adımları canlı tik listesiyle görebilirsin.\n• Telefonda yazılar küçük veya büyük gelirse «☰ MENÜ» içinden Arayüz Boyutu'nu (%90 – %128) anında değiştirebilirsin!",
        AMBER
    ))

    _disconnect_all(secondary_btn)
    secondary_btn.visible = true
    secondary_btn.text = "❓ DETAYLI REHBERİ AÇ"
    secondary_btn.pressed.connect(func(): open_how_to_play(true))

    _disconnect_all(primary_btn)
    primary_btn.text = "ANLADIM, VAKAYA BAŞLA  ▶"
    primary_btn.pressed.connect(close)
    visible = true


func open_how_to_play(in_game: bool = true) -> void:
    _clear_content()
    title_label.text = "❓ NASIL OYNANIR?"
    subtitle_label.text = "Ameliyathane kontrolleri, istasyonlar ve vaka yönetim rehberi"

    content_box.add_child(_card(
        "🎮 Kontroller ve Kamera",
        "• Hareket: Sol alt köşedeki joystick (PC'de W/A/S/D) ile 5 tekerlekli taburede kayarak gez.\n• Bakış: Ekranın sağ yarısını parmakla sürükle.\n• Kamera Değiştirme: Üst çubuktan «🪑 3. ŞAHIS» (tabureyi gör) veya «👁 1. ŞAHIS» (oturur göz bakışı) seç.\n• Etkileşim: Nesneye yaklaşıp üzerine dokun.",
        ACCENT
    ))
    content_box.add_child(_card(
        "🏥 Ameliyathanedeki İstasyonlar Ne İşe Yarar?",
        "• 📄 Hasta Dosyası (Mayo Masası): Hasta öyküsü, laboratuvar sonuçları ve Ön Değerlendirme / Ekipman kontrol formu.\n• 💊 İlaç Dolabı / Tezgâhı: Propofol, Fentanil, Roküronyum, Bupivakain, Sugammadeks, Efedrin gibi ilaçlardan şırınga hazırla ve IV uygula (ayrıca IV sıvı bolusu).\n• 🧰 Malzeme Arabası: Laringoskop ve Endotrakeal Tüpü (ETT) envanterine al.\n• 🛏 Hasta / Ameliyat Masası: 3'lü hasta kontrol listesi, 3D Entübasyon / 3D LMA / 3D Spinal Blok / USG Blok ekranlarını açar.\n• 💨 Anestezi Cihazı: Ventilatörü başlat, devre bağlantısı, Sevofluran (%2–3) ve taze gaz akışını ayarla.\n• 🖥 Hasta Monitörü (veya üstteki MONİTÖR tuşu): Tam ekran canlı EKG, SpO₂, NIBP, EtCO₂ ve TOF takibi.\n• 💧 Serum Askısı: Hızlı +250 / +500 mL IV kristaloid sıvı bolusu.\n• 📡 USG Cihazı: Canlı B-mod & Renkli Doppler ile Femoral Sinir Bloğu.",
        CYAN
    ))
    content_box.add_child(_card(
        "🩺 Tipik Bir Vaka Nasıl İlerler?",
        "1) Preoperatif Kontrol: Hastaya dokunup 3'lü kontrol listesini işaretle, Mayo masasındaki Hasta Dosyası'nı oku ve Ön Değerlendirme + Ekipman Kontrolü'nü tamamla.\n2) Hazırlık: Gerekli havayolu malzemelerini (Laringoskop / ETT) ve ilaç şırıngalarını hazırla.\n3) 3D Klinik Uygulama: Vakaya göre 3D Laringoskopi & Entübasyon (+ 3 nokta oskültasyon), 3D LMA, 3D Spinal Blok veya USG Femoral Blok yap.\n4) İdame & Takip: Ventilatörü / Sevofluranı ayarla, canlı monitörden vital bulguları kontrol et.\n5) Uyandırma & Ekstübasyon: Gazı kapat (%100 O₂), gerekirse Sugammadeks/Neostigmin ile TOF ≥ %90 yap ve hastayı güvenle uyandır!",
        AMBER
    ))
    content_box.add_child(_card(
        "📱 Telefon Ekranı ve Yazı Boyutu Optimizasyonu",
        "• Yazılar veya butonlar telefonunda küçük görünüyorsa Ana Menü → «AYARLAR» veya oyun içi «☰ MENÜ» bölümünden «Arayüz & Yazı Boyutu» seçeneğini «Büyük (%115)» veya «Çok Büyük (%128)» yapabilirsin.\n• Değişiklik anında uygulanır ve sonraki açılışlarda hatırlanır.",
        Color("#90e0ef")
    ))

    _disconnect_all(secondary_btn)
    if in_game:
        secondary_btn.visible = true
        secondary_btn.text = "📋 GÖREV LİSTESİNİ AÇ"
        secondary_btn.pressed.connect(func():
            visible = false
            checklist_requested.emit())
    else:
        secondary_btn.visible = false

    _disconnect_all(primary_btn)
    primary_btn.text = "TAMAM, KAPAT"
    primary_btn.pressed.connect(close)
    visible = true


func close() -> void:
    visible = false
    closed.emit()
