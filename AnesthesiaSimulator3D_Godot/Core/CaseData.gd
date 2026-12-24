extends RefCounted

# Scenario data shown on the case introduction screen (and reused by the pre-operative assessment).
# All patient data are fictional teaching data. No drug names with doses are listed here.

const CASE_001 := {
    "id": "case_001",
    "number": 1,
    "title": "Yetersiz spinal blok ve genel anesteziye geçiş",
    "subtitle": "Elektif sağ diz total artroplastisi",
    "weight_kg": 82.0,
    "height_cm": 176.0,
    "summary": "Spinal anestezi planlanan hastada blok cerrahi için yetersiz kalır; hava yolu planı yapılıp genel anesteziye geçilir.",
    "tags": "ASA II  •  Spinal → Genel anestezi  •  Hava yolu yönetimi",
    "patient": [
        ["Hasta", "M.K. (kurgusal)"],
        ["Yaş / cinsiyet", "58  /  Erkek"],
        ["Boy / kilo", "176 cm  /  82 kg  (VKİ 26,5)"],
        ["ASA sınıfı", "ASA II"],
        ["Bilinen hastalık", "Hipertansiyon (kontrollü)"],
        ["Kullandığı ilaç", "Antihipertansif (amlodipin)"],
        ["Alerji", "Penisilin (deri döküntüsü)"],
        ["Açlık süresi", "Katı: 10 saat  •  Berrak sıvı: 2 saat"],
    ],
    "operation": [
        ["Operasyon", "Sağ diz total artroplastisi"],
        ["Planlanan anestezi", "Spinal (subaraknoid) blok"],
        ["Senaryo gelişmesi", "Blok cerrahi için yetersiz → genel anesteziye geçiş"],
        ["Hava yolu planı", "Endotrakeal entübasyon, kontrollü ventilasyon"],
        ["Monitörizasyon", "EKG, SpO₂, NIBP, EtCO₂, sıcaklık"],
    ],
    "airway": [
        ["Mallampati", "Sınıf II"],
        ["Ağız açıklığı", "4 cm (3 parmak)"],
        ["Tiromental mesafe", "6,5 cm"],
        ["Boyun hareketi", "Normal"],
        ["Diş yapısı", "Tam diş, üst kesiciler sağlam"],
        ["Zor hava yolu", "Belirgin risk öngörülmüyor"],
    ],
    "labs": [
        ["Hemoglobin", "13,8 g/dL"],
        ["Trombosit", "245 ×10³/µL"],
        ["Kreatinin", "0,9 mg/dL"],
        ["INR", "1,0"],
        ["Glukoz", "98 mg/dL"],
        ["Potasyum", "4,2 mmol/L"],
    ],
    "block_check": {
        "title": "BLOK DEĞERLENDİRMESİ",
        "level": "Soğuk testi: L1 seviyesi",
        "target": "Cerrahi (turnike dahil) için hedef seviye: T10",
        "finding": "Hasta diz bölgesinde ağrı hissediyor; motor blok eksik.",
        "decision": "Blok cerrahi için yetersiz. Genel anesteziye geçiş planlanır.",
    },
    "preop": {
        "airway": [
            {"id": "mallampati", "title": "Mallampati sınıfı", "prompt": "Hastaya ağzını açıp dilini çıkarttır. Ağız içinde gördüğün yapılara göre sınıfı seç.", "draw": "mallampati", "value": 2.0,
             "options": ["Sınıf I", "Sınıf II", "Sınıf III", "Sınıf IV"], "correct": 1, "explain": "Yumuşak damak ve uvulanın tabanı görünüyor: Mallampati sınıf II."},
            {"id": "mouth", "title": "Ağız açıklığı", "prompt": "Üst ve alt kesici dişler arasındaki mesafeyi cetvelden oku.", "draw": "mouth", "value": 4.0,
             "options": ["2 cm", "3 cm", "4 cm", "6 cm"], "correct": 2, "explain": "4 cm (yaklaşık 3 parmak): yeterli ağız açıklığı."},
            {"id": "tmd", "title": "Tiromental mesafe", "prompt": "Çene ucu ile tiroid çentiği arasındaki mesafeyi oku (boyun ekstansiyonda).", "draw": "tmd", "value": 6.5,
             "options": ["4,5 cm", "5,5 cm", "6,5 cm", "8,5 cm"], "correct": 2, "explain": "6,5 cm: normal (6 cm üzeri)."},
            {"id": "neck", "title": "Boyun hareketi", "prompt": "Baş-boyun ekstansiyonunu değerlendir.", "draw": "neck", "value": 35.0,
             "options": ["Normal", "Kısıtlı", "Tamamen sabit"], "correct": 0, "explain": "Ekstansiyon yeterli (yaklaşık 35°)."},
            {"id": "teeth", "title": "Diş yapısı", "prompt": "Dişleri incele.", "draw": "teeth", "value": 0.0,
             "options": ["Tam ve sağlam", "Gevşek diş var", "Protez", "Belirgin çıkıntı"], "correct": 0, "explain": "Tam diş, üst kesiciler sağlam."},
            {"id": "risk", "title": "Zor havayolu riski", "prompt": "Bulguları birleştirerek genel riski seç.", "draw": "none", "value": 0.0,
             "options": ["Belirgin risk yok", "Orta risk", "Yüksek risk"], "correct": 0, "explain": "Mallampati II, ağız açıklığı ve tiromental mesafe normal: belirgin zor havayolu öngörülmüyor."},
        ],
        "equipment": [
            {"id": "o2", "title": "Oksijen kaynağı", "ok_text": "Duvar çıkışı ve yedek tüp basıncı yeterli.", "fault_text": "", "fix_text": ""},
            {"id": "circuit", "title": "Solunum devresi sızıntı testi", "ok_text": "Devre 30 cmH₂O'da basınç tuttu, sızıntı yok.", "fault_text": "", "fix_text": ""},
            {"id": "bvm", "title": "Balon-maske", "ok_text": "Balon, valf ve maske çalışıyor.", "fault_text": "", "fix_text": ""},
            {"id": "suction", "title": "Aspirasyon", "ok_text": "Vakum yeterli, kateter hazır.", "fault_text": "", "fix_text": ""},
            {"id": "laryngoscope", "title": "Laringoskop ve ışık", "ok_text": "Işık güçlü yanıyor.", "fault_text": "Işık zayıf yanıyor!", "fix_text": "Yedek blade ile değiştirildi, ışık güçlü."},
            {"id": "ett", "title": "Endotrakeal tüp ve kaf", "ok_text": "Kaf şişti, sızıntı yok; yedek bir boy hazır.", "fault_text": "", "fix_text": ""},
            {"id": "monitor", "title": "Monitör bağlantıları", "ok_text": "EKG, SpO₂ ve NIBP bağlı, dalga formları net.", "fault_text": "", "fix_text": ""},
            {"id": "emergency", "title": "Acil ilaçlar", "ok_text": "Atropin ve efedrin hazır.", "fault_text": "", "fix_text": ""},
        ],
    },
    "goals": [
        "Ameliyat öncesi değerlendirmeyi ve hava yolu riskini yorumla",
        "Yetersiz bloğu tanı ve genel anestezi planını güvenle kur",
        "Laringoskopi ve entübasyonu yap, tüp yerleşimini doğrula",
        "İntraoperatif monitör değişikliklerini yorumla",
    ],
    "flow": [
        "Preoperatif değerlendirme",
        "Spinal anestezi",
        "Genel anesteziye geçiş",
        "Hava yolu yönetimi",
        "İntraoperatif takip",
        "Operasyon sonu",
    ],
}


const CASE_002 := {
    "id": "case_002",
    "number": 2,
    "title": "Spinal anestezi uygulaması",
    "subtitle": "Elektif sağ inguinal herni onarımı",
    "weight_kg": 78.0,
    "height_cm": 178.0,
    "summary": "Hastayı oturtup öne eğ, L3–L4 veya L4–L5 aralığını seç, cildi temizle ve iğneyi katmanlardan geçirerek subaraknoid boşluğa ulaş.",
    "tags": "ASA I  •  Spinal anestezi  •  Omurga anatomisi",
    "patient": [
        ["Hasta", "A.Y. (kurgusal)"],
        ["Yaş / cinsiyet", "45  /  Erkek"],
        ["Boy / kilo", "178 cm  /  78 kg  (VKİ 24,6)"],
        ["ASA sınıfı", "ASA I"],
        ["Bilinen hastalık", "Yok"],
        ["Kullandığı ilaç", "Yok"],
        ["Alerji", "Bilinen ilaç alerjisi yok"],
        ["Açlık süresi", "Katı: 8 saat  •  Berrak sıvı: 2 saat"],
    ],
    "operation": [
        ["Operasyon", "Sağ inguinal herni onarımı"],
        ["Planlanan anestezi", "Spinal (subaraknoid) blok"],
        ["Uygulama", "Oturur, öne eğik pozisyon; L3–L4 veya L4–L5"],
        ["Antisepsi", "Povidon-iyot (batikon), merkezden dışa"],
        ["Monitörizasyon", "EKG, SpO₂, NIBP, sıcaklık"],
    ],
    "airway": [
        ["Mallampati", "Sınıf I"],
        ["Ağız açıklığı", "5 cm"],
        ["Tiromental mesafe", "7 cm"],
        ["Boyun hareketi", "Normal"],
        ["Diş yapısı", "Tam"],
        ["Sırt muayenesi", "Omurga hatları seçilebiliyor, deformite yok"],
    ],
    "labs": [
        ["Hemoglobin", "14,6 g/dL"],
        ["Trombosit", "262 ×10³/µL"],
        ["Kreatinin", "0,9 mg/dL"],
        ["INR", "1,0"],
        ["Glukoz", "92 mg/dL"],
        ["Potasyum", "4,1 mmol/L"],
    ],
    "block_check": {
        "title": "BLOK DEĞERLENDİRMESİ",
        "level": "Soğuk testi: T10 seviyesi",
        "target": "Cerrahi için hedef seviye: T10",
        "finding": "Duyusal blok hedef seviyede; motor blok tam (bacaklar kaldırılamıyor).",
        "decision": "Blok cerrahi için yeterli. Hemodinamiği izle.",
    },
    "preop": {
        "airway": [
            {"id": "mallampati", "title": "Mallampati sınıfı", "prompt": "Hastaya ağzını açıp dilini çıkarttır. Ağız içinde gördüğün yapılara göre sınıfı seç.", "draw": "mallampati", "value": 1.0,
             "options": ["Sınıf I", "Sınıf II", "Sınıf III", "Sınıf IV"], "correct": 0, "explain": "Yumuşak damak, uvula ve tonsil kolonları görünüyor: Mallampati sınıf I."},
            {"id": "mouth", "title": "Ağız açıklığı", "prompt": "Üst ve alt kesici dişler arasındaki mesafeyi cetvelden oku.", "draw": "mouth", "value": 5.0,
             "options": ["3 cm", "4 cm", "5 cm", "7 cm"], "correct": 2, "explain": "5 cm: yeterli ağız açıklığı."},
            {"id": "tmd", "title": "Tiromental mesafe", "prompt": "Çene ucu ile tiroid çentiği arasındaki mesafeyi oku (boyun ekstansiyonda).", "draw": "tmd", "value": 7.0,
             "options": ["5 cm", "6 cm", "7 cm", "9 cm"], "correct": 2, "explain": "7 cm: normal."},
            {"id": "neck", "title": "Boyun hareketi", "prompt": "Baş-boyun ekstansiyonunu değerlendir.", "draw": "neck", "value": 35.0,
             "options": ["Normal", "Kısıtlı", "Tamamen sabit"], "correct": 0, "explain": "Ekstansiyon yeterli (yaklaşık 35°)."},
            {"id": "teeth", "title": "Diş yapısı", "prompt": "Dişleri incele.", "draw": "teeth", "value": 0.0,
             "options": ["Tam ve sağlam", "Gevşek diş var", "Protez", "Belirgin çıkıntı"], "correct": 0, "explain": "Tam diş, üst kesiciler sağlam."},
            {"id": "risk", "title": "Zor havayolu riski", "prompt": "Bulguları birleştirerek genel riski seç (spinal yetersiz kalırsa genel anestezi gerekebilir).", "draw": "none", "value": 0.0,
             "options": ["Belirgin risk yok", "Orta risk", "Yüksek risk"], "correct": 0, "explain": "Tüm bulgular normal: belirgin risk yok."},
        ],
        "equipment": [
            {"id": "o2", "title": "Oksijen kaynağı ve maske", "ok_text": "Oksijen çıkışı ve yüz maskesi hazır.", "fault_text": "", "fix_text": ""},
            {"id": "suction", "title": "Aspirasyon", "ok_text": "Vakum yeterli.", "fault_text": "", "fix_text": ""},
            {"id": "spinal_set", "title": "Spinal set (iğne ve introduser)", "ok_text": "Paket sağlam, son kullanma tarihi uygun.", "fault_text": "Son kullanma tarihi geçmiş paket!", "fix_text": "Yeni, tarihi uygun spinal set açıldı."},
            {"id": "antiseptic", "title": "Antiseptik (batikon) ve steril eldiven", "ok_text": "Batikon, sünger forseps ve steril eldiven hazır.", "fault_text": "", "fix_text": ""},
            {"id": "monitor", "title": "Monitör bağlantıları", "ok_text": "EKG, SpO₂ ve NIBP bağlı.", "fault_text": "", "fix_text": ""},
            {"id": "emergency", "title": "Acil ilaçlar (hipotansiyon)", "ok_text": "Efedrin ve atropin hazır.", "fault_text": "", "fix_text": ""},
        ],
    },
    "goals": [
        "Omurga seviyelerini (T8–L5) ve Tuffier hattını tanı",
        "Hastayı doğru pozisyona getir ve cildi antiseptikle hazırla",
        "İğneyi bağ katmanlarından geçirip subaraknoid boşluğa ulaş",
        "BOS ile yerleşimi doğrula ve bloğu değerlendir",
    ],
    "flow": [
        "Preoperatif değerlendirme",
        "Spinal anestezi uygulaması",
        "Blok takibi",
        "Operasyon sonu",
    ],
}

static func all_cases() -> Array:
    return [CASE_001, CASE_002]


static func get_case(case_id: String) -> Dictionary:
    for c in all_cases():
        var entry: Dictionary = c
        if str(entry.get("id", "")) == case_id:
            return entry
    return CASE_001
