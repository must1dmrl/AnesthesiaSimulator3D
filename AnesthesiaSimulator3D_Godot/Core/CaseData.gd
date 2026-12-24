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

const CASE_003 := {
    "id": "case_003",
    "number": 3,
    "title": "Standart elektif genel anestezi ve uyandırma",
    "subtitle": "Elektif laparoskopik kolesistektomi",
    "weight_kg": 76.0,
    "height_cm": 174.0,
    "summary": "Sıfırdan planlı genel anestezi: preoperatif değerlendirme, ilaç hazırlığı, 3D laringoskopi-entübasyon, 3 nokta oskültasyon, idame ve güvenli uyandırma-ekstübasyon.",
    "tags": "ASA I  •  3D Entübasyon  •  Oskültasyon  •  Uyandırma & Ekstübasyon",
    "patient": [
        ["Hasta", "S.D. (kurgusal)"],
        ["Yaş / cinsiyet", "42  /  Erkek"],
        ["Boy / kilo", "174 cm  /  76 kg  (VKİ 25,1)"],
        ["ASA sınıfı", "ASA I"],
        ["Bilinen hastalık", "Semptomatik kolelitiazis"],
        ["Kullandığı ilaç", "Yok"],
        ["Alerji", "Bilinen ilaç alerjisi yok"],
        ["Açlık süresi", "Katı: 9 saat  •  Berrak sıvı: 3 saat"],
    ],
    "operation": [
        ["Operasyon", "Laparoskopik kolesistektomi"],
        ["Planlanan anestezi", "Genel anestezi (endotrakeal entübasyon)"],
        ["İdame", "Sevofluran + kontrollü mekanik ventilasyon"],
        ["Uyandırma", "Gaz kesilmesi, NMB geri çevirme (TOF ≥ %90), ekstübasyon"],
        ["Monitörizasyon", "EKG, SpO₂, NIBP, EtCO₂, sıcaklık"],
    ],
    "airway": [
        ["Mallampati", "Sınıf I"],
        ["Ağız açıklığı", "4,5 cm"],
        ["Tiromental mesafe", "7 cm"],
        ["Boyun hareketi", "Normal"],
        ["Diş yapısı", "Tam ve sağlam"],
        ["Zor hava yolu", "Belirgin risk öngörülmüyor"],
    ],
    "labs": [
        ["Hemoglobin", "14,4 g/dL"],
        ["Trombosit", "270 ×10³/µL"],
        ["Kreatinin", "0,8 mg/dL"],
        ["ALT / AST", "28 / 24 U/L"],
        ["Glukoz", "94 mg/dL"],
        ["Potasyum", "4,1 mmol/L"],
    ],
    "preop": {
        "airway": [
            {"id": "mallampati", "title": "Mallampati sınıfı", "prompt": "Ağız içi yapılara göre Mallampati sınıfını seç.", "draw": "mallampati", "value": 1.0,
             "options": ["Sınıf I", "Sınıf II", "Sınıf III", "Sınıf IV"], "correct": 0, "explain": "Yumuşak damak, uvula ve tonsil kolonları tamamen görünüyor: Mallampati I."},
            {"id": "mouth", "title": "Ağız açıklığı", "prompt": "Kesici dişler arası mesafeyi oku.", "draw": "mouth", "value": 4.5,
             "options": ["2,5 cm", "3,5 cm", "4,5 cm", "6 cm"], "correct": 2, "explain": "4,5 cm: laringoskopi için yeterli açıklık."},
            {"id": "tmd", "title": "Tiromental mesafe", "prompt": "Tiromental mesafeyi değerlendir.", "draw": "tmd", "value": 7.0,
             "options": ["4,5 cm", "5,5 cm", "7 cm", "9 cm"], "correct": 2, "explain": "7 cm (>6 cm): normal."},
            {"id": "neck", "title": "Boyun hareketi", "prompt": "Baş-boyun ekstansiyonunu değerlendir.", "draw": "neck", "value": 35.0,
             "options": ["Normal", "Kısıtlı", "Tamamen sabit"], "correct": 0, "explain": "Ekstansiyon normal; koklama pozisyonuna uygun."},
            {"id": "risk", "title": "Zor havayolu riski", "prompt": "Genel zor havayolu riskini değerlendir.", "draw": "none", "value": 0.0,
             "options": ["Belirgin risk yok", "Orta risk", "Yüksek risk"], "correct": 0, "explain": "Tüm hava yolu göstergeleri normal: düşük risk."},
        ],
        "equipment": [
            {"id": "o2", "title": "Oksijen kaynağı", "ok_text": "Duvar O₂ hattı ve yedek tüp hazır.", "fault_text": "", "fix_text": ""},
            {"id": "circuit", "title": "Solunum devresi", "ok_text": "Devre sızıntı testi geçti.", "fault_text": "", "fix_text": ""},
            {"id": "suction", "title": "Aspirasyon", "ok_text": "Aspiratör çalışıyor, kateter hazır.", "fault_text": "Vakum hortumu gevşek, emiş yok!", "fix_text": "Hortum bağlantısı sıkıldı, vakum yeterli."},
            {"id": "laryngoscope", "title": "Laringoskop ve ışık", "ok_text": "Macintosh #3 blade ve LED ışık güçlü.", "fault_text": "", "fix_text": ""},
            {"id": "ett", "title": "Endotrakeal tüp", "ok_text": "7,5 ve 8,0 mm ETT kaf sağlam.", "fault_text": "", "fix_text": ""},
            {"id": "monitor", "title": "Monitörizasyon", "ok_text": "EKG, SpO₂, NIBP ve kapnografi bağlı.", "fault_text": "", "fix_text": ""},
        ],
    },
    "goals": [
        "İndüksiyon (uyutucu + opioid + kas gevşetici) hazırlığını kilo bazlı yap",
        "3D laringoskopi ile vokal kordları görüp entübasyon yap ve 3 nokta oskültasyonla doğrula",
        "Ventilatör ve sevofluran idamesini sağla",
        "Ameliyat sonunda gazı kes, NMB geri çevir (Sugammadeks/Neostigmin) ve güvenle ekstübe et",
    ],
    "flow": [
        "Preoperatif değerlendirme",
        "İndüksiyon hazırlığı",
        "3D Entübasyon & Oskültasyon",
        "İntraoperatif idame",
        "Uyandırma & Ekstübasyon",
    ],
}


const CASE_004 := {
    "id": "case_004",
    "number": 4,
    "title": "LMA (Laringeal Maske) ile havayolu yönetimi",
    "subtitle": "Elektif sağ diz artroskopisi (kısa girişim)",
    "weight_kg": 72.0,
    "height_cm": 172.0,
    "summary": "Kısa ve aç elektif girişimde kas gevşetici kullanmadan supraglottik havayolu (3D LMA) yerleştirme, ventilasyon ve uyanmada LMA çıkarılması.",
    "tags": "ASA I  •  Supraglottik Havayolu (3D LMA)  •  Kısa Girişim",
    "patient": [
        ["Hasta", "E.T. (kurgusal)"],
        ["Yaş / cinsiyet", "31  /  Erkek"],
        ["Boy / kilo", "172 cm  /  72 kg  (VKİ 24,3)"],
        ["ASA sınıfı", "ASA I"],
        ["Bilinen hastalık", "Menisküs yırtığı"],
        ["Kullandığı ilaç", "Yok"],
        ["Alerji", "Yok"],
        ["Açlık süresi", "Katı: 8 saat  •  Berrak sıvı: 2 saat"],
    ],
    "operation": [
        ["Operasyon", "Sağ diz artroskopisi (~30 dk)"],
        ["Planlanan anestezi", "Genel anestezi + Laringeal Maske (LMA #4)"],
        ["Neden LMA?", "Aç hasta, kısa yüzeyel girişim, düşük aspirasyon riski"],
        ["Uyandırma", "Gaz kesilmesi, spontan solunum, LMA çıkarılması"],
        ["Monitörizasyon", "EKG, SpO₂, NIBP, EtCO₂"],
    ],
    "airway": [
        ["Mallampati", "Sınıf I"],
        ["Ağız açıklığı", "5 cm"],
        ["Tiromental mesafe", "7 cm"],
        ["Reflü / dolu mide", "Yok (LMA için uygun)"],
    ],
    "labs": [
        ["Hemoglobin", "15,1 g/dL"],
        ["Trombosit", "240 ×10³/µL"],
        ["Kreatinin", "0,85 mg/dL"],
        ["Glukoz", "89 mg/dL"],
    ],
    "preop": {
        "airway": [
            {"id": "mallampati", "title": "Mallampati sınıfı", "prompt": "Ağız içi muayenesine göre sınıfı seç.", "draw": "mallampati", "value": 1.0,
             "options": ["Sınıf I", "Sınıf II", "Sınıf III", "Sınıf IV"], "correct": 0, "explain": "Mallampati sınıf I."},
            {"id": "mouth", "title": "Ağız açıklığı", "prompt": "Ağız açıklığını değerlendir.", "draw": "mouth", "value": 5.0,
             "options": ["2 cm", "3 cm", "5 cm", "7 cm"], "correct": 2, "explain": "5 cm: LMA yerleştirilmesi için rahat açıklık."},
            {"id": "risk", "title": "LMA uygunluğu", "prompt": "Aç, reflüsü olmayan, kısa ortopedik girişim geçirecek bu hastada LMA uygun mudur?", "draw": "none", "value": 0.0,
             "options": ["Uygun (düşük aspirasyon riski)", "Uygun değil (mutlak kontrendike)"], "correct": 0, "explain": "Aç, reflüsü olmayan elektif kısa girişimler LMA için idealdir."},
        ],
        "equipment": [
            {"id": "o2", "title": "Oksijen ve devre", "ok_text": "Oksijen hattı ve solunum devresi hazır.", "fault_text": "", "fix_text": ""},
            {"id": "lma_set", "title": "LMA #4 ve kaf kontrolü", "ok_text": "LMA kafı sağlam, kayganlaştırıcı jel hazır.", "fault_text": "LMA kafında küçük kaçak tespit edildi!", "fix_text": "Yeni steril LMA #4 açıldı, kaf sağlam."},
            {"id": "backup_ett", "title": "Yedek entübasyon seti", "ok_text": "Laringoskop ve ETT yedek olarak hazır.", "fault_text": "", "fix_text": ""},
            {"id": "monitor", "title": "Monitör bağlantıları", "ok_text": "EKG, SpO₂, NIBP ve EtCO₂ aktif.", "fault_text": "", "fix_text": ""},
        ],
    },
    "goals": [
        "LMA endikasyonlarını ve entübasyondan farkını kavra",
        "Kas gevşetici olmadan yeterli hipnoz (Propofol) ile 3D LMA yerleştir",
        "Oskültasyon ve düşük tepe basıncı (<20 cmH₂O) ile ventilasyonu doğrula",
        "Operasyon sonunda gazı kapatıp LMA'yı güvenle çıkar",
    ],
    "flow": [
        "Preoperatif değerlendirme",
        "İndüksiyon hazırlığı (Propofol)",
        "3D LMA Yerleştirme & Oskültasyon",
        "İntraoperatif takip",
        "LMA Çıkarılması & Uyanma",
    ],
}


const CASE_005 := {
    "id": "case_005",
    "number": 5,
    "title": "USG eşliğinde femoral sinir bloğu",
    "subtitle": "Diz cerrahisi için ultrason rehberli periferik sinir bloğu",
    "weight_kg": 79.0,
    "height_cm": 175.0,
    "summary": "Lineer USG probu ile kasık bölgesinde NAVEL (Sinir-Arter-Ven) anatomisini tanı, Renkli Doppler ve ven kompresyonu yap, in-plane iğne ile perinöral 'Donut' yayılımını izle.",
    "tags": "ASA II  •  USG Periferik Blok  •  Doppler & In-Plane İğne",
    "patient": [
        ["Hasta", "H.K. (kurgusal)"],
        ["Yaş / cinsiyet", "54  /  Erkek"],
        ["Boy / kilo", "175 cm  /  79 kg  (VKİ 25,8)"],
        ["ASA sınıfı", "ASA II"],
        ["Bilinen hastalık", "Gonartroz, hafif hipertansiyon"],
        ["Kullandığı ilaç", "Ramipril"],
        ["Alerji", "Yok"],
        ["Koagülasyon", "Normal (antikoagülan kullanımı yok)"],
    ],
    "operation": [
        ["İşlem", "USG eşliğinde sağ femoral sinir bloğu"],
        ["Prob", "Yüksek frekanslı lineer prob (12 MHz)"],
        ["Lokal anestezik", "Bupivakain %0,25 (15–20 mL, perinöral)"],
        ["Hedef anatomi", "Fasya iliaka altında, femoral arterin lateralinde femoral sinir"],
        ["Monitörizasyon", "EKG, SpO₂, NIBP (LAST güvenliği için zorunlu)"],
    ],
    "airway": [
        ["Mallampati", "Sınıf II"],
        ["Ağız açıklığı", "4,5 cm"],
        ["Kasık muayenesi", "Enfeksiyon yok, femoral nabız palpe ediliyor"],
    ],
    "labs": [
        ["Hemoglobin", "13,9 g/dL"],
        ["Trombosit", "255 ×10³/µL"],
        ["INR", "1,0"],
        ["Kreatinin", "0,9 mg/dL"],
    ],
    "preop": {
        "airway": [
            {"id": "navel", "title": "Femoral üçgen dizilimi", "prompt": "Kasıkta lateralden mediale anatomik sıralama (NAVEL) nasıldır?", "draw": "none", "value": 0.0,
             "options": ["Sinir – Arter – Ven", "Ven – Arter – Sinir", "Arter – Sinir – Ven"], "correct": 0, "explain": "Lateralden mediale NAVEL: Nerve (Sinir) – Artery (Arter) – Vein (Ven)."},
            {"id": "last", "title": "LAST (Lokal Anestezik Toksisitesi) önlemi", "prompt": "Periferik sinir bloğunda damar içi enjeksiyonu önlemek için ne yapılır?", "draw": "none", "value": 0.0,
             "options": ["USG ile iğne ucunu izleme + negatif aspirasyon", "Sadece hızlı enjeksiyon", "Monitörsüz uygulama"], "correct": 0, "explain": "İğne ucunu in-plane izlemek ve enjeksiyon öncesi negatif aspirasyon yapmak esastır."},
        ],
        "equipment": [
            {"id": "usg", "title": "USG cihazı ve lineer prob", "ok_text": "12 MHz lineer prob ve steril kılıf hazır.", "fault_text": "Prob kablosu gevşek, görüntü parazitli!", "fix_text": "Prob bağlantısı sabitlendi, B-mod görüntü net."},
            {"id": "block_needle", "title": "Ekojenik blok iğnesi", "ok_text": "50 mm künt uçlu ekojenik sinir bloğu iğnesi hazır.", "fault_text": "", "fix_text": ""},
            {"id": "monitor", "title": "Monitör ve IV damar yolu", "ok_text": "EKG, SpO₂, NIBP bağlı ve IV yol açık.", "fault_text": "", "fix_text": ""},
            {"id": "lipid", "title": "Acil set ve %20 Lipid emülsiyonu", "ok_text": "LAST protokolü için lipid ve acil ilaçlar hazır.", "fault_text": "", "fix_text": ""},
        ],
    },
    "goals": [
        "USG'de femoral arter (pulsatil + Doppler), femoral ven (komprese olur) ve hiperekoik femoral siniri ayırt et",
        "In-plane yaklaşımla iğne ucunu kaybetmeden Fasya İliaka'yı geç",
        "Negatif aspirasyon sonrası perinöral 'Donut' yayılımını gör",
        "Blok sonrası duyu kontrolü ve hemodinami takibini tamamla",
    ],
    "flow": [
        "Preoperatif değerlendirme",
        "Lokal anestezik hazırlığı & USG blok",
        "Duyu kontrolü & Monitör takibi",
        "Vaka özeti",
    ],
}


static func all_cases() -> Array:
    return [CASE_001, CASE_002, CASE_003, CASE_004, CASE_005]


static func get_case(case_id: String) -> Dictionary:
    for c in all_cases():
        var entry: Dictionary = c
        if str(entry.get("id", "")) == case_id:
            return entry
    return CASE_001

