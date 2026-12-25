# Değişiklik Geçmişi (Changelog)

**Anestezi Simülatörü 3D** projesinin tüm sürüm notları bu dosyada yer alır.

---

## [v3.3] — 2026-12-25

### Eklenenler
- **Windows ve macOS Sürümleri:** Godot kurulumu gerektirmeyen, `.pck` gömülü tek parça 64-bit Windows `.exe` ve Apple Silicon (M1–M4) + Intel uyumlu ad-hoc imzalı macOS Universal `.app` sürümleri.
- **PC ve Trackpad Kontrolleri:** Sol/sağ tık basılı sürükle bakış ve `E` (etkileşim), `V` (kamera), `M` (monitör), `G` (görevler), `F11` / `Cmd+F` (tam ekran) kısayolları.
- **Dinamik Canlı USG Motoru:** 4 kareli animasyonlu B-mod benek (speckle) dokusu, canlı tarama çizgisi, hastanın nabız (`heart_rate`) ve solunum hızına (`respiratory_rate`) senkronize doku hareketi.
- **PW-Doppler ve Akustik Detaylar:** Renkli Doppler aktifken ekran altında akan trifazik femoral arter PW-Doppler dalga şeridi, posterior akustik güçlenme, derin femur korteksi ve akustik gölge.
- **USG Kontrolleri:** Derinlik (`3.5 / 4.5 / 6.0 cm`) ve Dondur/Canlı kontrolleri, dinamik Fasya İliaka çadırlaşması (tenting) ve halkalı anekoik Donut yayılımı.

### Düzeltilenler ve İyileştirilenler
- **Menü Alt Kesilmeleri:** Alt görev kartı yukarı doğru büyüyecek (`GROW_DIRECTION_BEGIN`) şekilde ayarlandı; `PreopPanel`, `DrugStation`, `VentilatorPanel`, `EmergencePanel`, `CaseFileOverlay`, `UltrasoundBlockLab`, ekipman önizleme ekranı ve etkileşim penceresi `ScrollContainer` + alt boşlukla telefonda `%115–%128` ölçeklerde tamamen ulaşılabilir hale getirildi.
- **Preop / Ekipman Kontrolünde Başa Atma:** `PreopPanel` açılırken `CaseFileOverlay` kapatılarak her tıklamada arka pencerenin öne gelmesi engellendi; liste yenilendiğinde kaydırma konumu (`scroll_vertical`) korundu.
- **1. Şahıs Başlangıç ve Model Görünümü:** Uygulama yüksek 1. şahıs görüşüyle (`y = 1.56`, `FOV 74°`) açılacak şekilde güncellendi; 1. şahıs hareket sırasında üst gövde çakışması ve sallanma giderildi.

---

## [v3.2] — 2026-12-25

### Eklenenler
- **Canlı Mobil Arayüz Ölçeği (`GameSettings.gd`):** `%90`, `%100`, `%115` ve `%128` seçenekleriyle tüm menü ve yazı boyutlarını anında ölçekleme.
- **İlk Açılış Rehberi ve Nasıl Oynanır (`GuideOverlay.gd`):** İlk kez açan kullanıcılar için kısa tanıtım ve kontrol rehberi.
- **Canlı Görev Listesi (`ChecklistOverlay.gd`):** Tüm 5 vakada tamamlanan ve sıradaki adımları canlı izleme.
- **Oyun İçi Hızlı Menü:** Arayüz ölçeği, ses, ipucu aç/kapa ve rehbere tek dokunuşla erişim.

### Düzeltilenler
- **Üst Üste Pencere Dokunma Hatası:** Açılan pencerenin yerine alttaki menüye dokunma sorunu `_bring_overlay_to_front()` ile tüm panellerde giderildi.
- **Duyarlı Mobil Yerleşim:** Sabit genişlikli büyük kartlar küçük telefon ekranlarına uyumlu oransal yerleşime geçirildi.

---

## [v3.1] — 2026-12-24

### Eklenenler
- **3D Anestezici Karakteri ve Kamera Geçişi:** 3D karakter modeli (`Anesthesiologist_Stool_opt.glb`), yumuşak hareket fiziği ve `SpringArm3D` duvar korumalı 1./3. şahıs kamera geçişi.
- **60 Saniyelik Tanıtım Videosu (`promo_video/`):** Gerçek oyun `.glb` modelleriyle Three.js tabanlı 1280×720 tanıtım videosu.

---

## [v3.0] — 2026-12-24

### Eklenenler
- **3D Havayolu Laboratuvarı:** PBR larinks/epiglot/vokal kord modeli, LED laringoskop ışığı, Cormack-Lehane derecelendirmesi, Laringoskop Bakışı + Yan Kesit kameraları, özofageal entübasyon tespiti ve 3D LMA modu.
- **3 Nokta Stetoskop Oskültasyonu ve Kapnografi:** Sağ/sol akciğer ve epigastriumda sentezlenmiş solunum/mide sesleri ve canlı EtCO2 dalga formu.
- **3D Lomber Spinal Laboratuvarı:** 3D lomber omurga, fleksiyon, katman direnç profili ve BOS görünümü.
- **USG Eşliğinde Femoral Sinir Bloğu (Vaka 005):** NAVEL anatomisi, Renkli Doppler, ven kompresyonu, in-plane ekojenik iğne, negatif aspirasyon, anekoik Donut yayılımı ve yanlış IV yol / LAST güvenlik uyarısı.
- **5 Tam Klinik Vaka ve Uyandırma:** Elektif GA (Vaka 003), LMA (Vaka 004), USG Blok (Vaka 005), Sugammadeks / Neostigmin + Atropin ile TOF >= %90 ekstübasyon, IV kristaloid sıvı bolusu, Tam Ekran Monitör ve Vaka Özeti.

---

## [v2.5] — 2026-12-24

### Eklenenler ve Düzeltilenler
- **PBR 3D Ameliyathane Yenilemesi:** Ameliyathane, anestezi iş istasyonu, hasta monitörü, ameliyat masası, hasta ve ekipmanlar optimize PBR 3D modellerle yenilendi.
- **Otomatik Android APK CI/CD:** GitHub Actions üzerinden Godot 4.4 + ETC2/ASTC doku sıkıştırma ile otomatik `arm64-v8a` Android APK derleme hattı kuruldu.
- Çeşitli sahne, etkileşim ve başlangıç kararlılık hataları düzeltildi.
