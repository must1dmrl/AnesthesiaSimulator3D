# Anestezi Simülatörü 3D (Godot 4.4 — v3.1 Staj Sürümü)

Tıp fakültesi anestezi stajında öğretim üyesi gözetiminde klinik akışı, 3D havayolu yönetimini, spinal anesteziyi ve USG eşliğinde periferik sinir bloğunu sanal ortamda deneyimlemek için geliştirilmiş etkileşimli 3D anestezi eğitim simülatörü.

## Android APK İndir
En son otomatik derlenen Android (`arm64-v8a`) kurulum dosyasını **Releases** sekmesinden doğrudan indirebilirsin:
- **[Son Sürüm Android APK (Releases)](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/tag/latest-android)**

## v3.1 Öne Çıkan Özellikler
- **Tekerlekli Taburede Oturan 3D Anestezici:** 5 tekerlekli klasik yuvarlak ameliyathane taburesinde oturan (scrubs, bone, cerrahi maske, stetoskop, yaka kartı, ameliyathane terliği) 3D anestezici karakteriyle yumuşak kayma fiziği, tekerlek dönüşü, zemin tekerlek sesi ve üst çubuktan tek dokunuşla **`🪑 3. ŞAHIS` / `👁 1. ŞAHIS`** kamera geçişi!
- **5 Klasik Anestezi Staj Vakası:**
  1. **Vaka 001:** Yetersiz spinal blok → Genel anesteziye geçiş (3D entübasyon + idame + uyandırma/ekstübasyon)
  2. **Vaka 002:** Spinal anestezi uygulaması (3D lomber omurga + katman direnç hissi + IV sıvı/vazopresör + blok takibi)
  3. **Vaka 003:** Standart elektif genel anestezi — Laparoskopik kolesistektomi (baştan sona 3D entübasyon, oskültasyon, sevofluran, NMB reversal ve ekstübasyon)
  4. **Vaka 004:** Kısa girişimde 3D LMA (Laringeal Maske) — kas gevşeticisiz supraglottik havayolu yönetimi
  5. **Vaka 005:** USG eşliğinde Femoral Sinir Bloğu (NAVEL anatomisi, canlı Renkli Doppler, ven kompresyonu, in-plane ekojenik iğne, negatif aspirasyon ve anekoik Donut yayılımı)
- **Gerçek 3D Laringoskopi, Entübasyon ve 3D LMA:** Blender PBR anatomik larinks/epiglot/vokal kord modeli, dinamik LED laringoskop ışığı, Cormack-Lehane görüş derecelendirmesi, Laringoskop Bakışı + Yan Anatomik Kesit 3D kameraları.
- **3 Nokta Stetoskop Oskültasyonu & Kapnografi:** Sağ akciğer, sol akciğer ve epigastriumda sentezlenmiş gerçekçi solunum / mide gurultusu sesleri ve canlı EtCO₂ dalga formu.
- **Uyandırma & Güvenli Ekstübasyon:** Sevofluran kesme, `%100 O₂` yıkama, **Sugammadeks / Neostigmin + Atropin** ile TOF ≥ `%90` kontrolü ve ekstübasyon / LMA çıkarılması.
- **IV Kristaloid Sıvı Yönetimi:** 3D serum askısından veya İlaç İstasyonu'ndan `+250 / +500 mL` bolus.
- **Hoca-Öğrenci Konforu:** Üst çubuktan tek dokunuşla **Tam Ekran Canlı Monitör**, **İpucu Aç/Kapa**, ve vaka sonunda puan baskısı olmadan sohbet odaklı **Klinik Vaka Özeti**.

## Uyarı
Bu proje eğitim ve staj tanıtım amaçlı bir simülasyondur; gerçek hasta bakımı veya klinik karar desteği için kullanılmaz.
