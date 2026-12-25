# Değişiklik Geçmişi (Changelog)

**Anestezi Simülatörü 3D** projesinin tüm önemli sürüm güncellemeleri bu dosyada takip edilir.

---

## [v3.3] — 2026-12-25

### Eklenenler
- **Windows `.exe` & macOS Universal `.app` Sürümleri:** Godot kurulumu gerektirmeyen, `.pck` gömülü tek parça 64-bit Windows `.exe` ve Apple Silicon (M1–M4) + Intel uyumlu ad-hoc imzalı macOS Universal uygulaması + trackpad/PC kısayolları (`E`, `V`, `M`, `G`, `F11` / `Cmd+F`).
- **Dinamik Canlı USG Motoru:** 4 kareli animasyonlu Rayleigh benek (speckle) dokusu, canlı tarama çizgisi, hastanın nabız (`heart_rate`) ve solunum hızına (`respiratory_rate`) senkronize doku salınımı.
- **PW-Doppler & Akustik Detaylar:** Renkli Doppler aktifken ekranın altında akan trifazik femoral arter PW-Doppler spektral dalga şeridi, posterior akustik güçlenme ve derin femur korteksi + akustik gölge.
- **USG Kontrolleri:** Üst çubuğa **Derinlik (`3.5 / 4.5 / 6.0 cm`)** ve **❄ Dondur / ▶ Canlı** düğmeleri, iğne ilerletmede dinamik Fasya İliaka çadırlaşması (tenting) ve halkalı anekoik Donut yayılımı eklendi.

### Düzeltilenler & İyileştirilenler
- **Menülerde Alt Kesilme Giderildi:** Alt HUD görev kartına yukarı doğru büyüme (`GROW_DIRECTION_BEGIN`) eklendi; `PreopPanel`, `DrugStation`, `VentilatorPanel`, `EmergencePanel`, `CaseFileOverlay`, `UltrasoundBlockLab`, ekipman önizleme ekranı ve etkileşim penceresi `ScrollContainer` + alt boşlukla telefonda `%115–%128` ölçeklerde tamamen ulaşılabilir hale getirildi.
- **Hasta / Ekipman Kontrolünde Başa Atma Düzeltildi:** `PreopPanel` açılırken `CaseFileOverlay` kapatılarak her tıklamada arka pencerenin öne gelmesi önlendi ve liste yenilendiğinde kaydırma konumu (`scroll_vertical`) korundu.
- **Yüksek 1. Şahıs Başlangıç & Model Temizliği:** Uygulama artık doğrudan yüksek 1. şahıs görüşüyle (`y = 1.56`, `FOV 74°`) açılıyor; 1. şahısta üst gövde/omuz/kol/stetoskop gizlenip tabure sallanması kapatılarak hareket sırasındaki görüntü bozulmaları giderildi.

---

## [v3.2] — 2026-12-25

### Eklenenler
- **Canlı Mobil Arayüz Ölçeği (`GameSettings.gd`):** `%90`, `%100`, `%115 (Telefon Varsayılanı)` ve `%128` seçenekleriyle tüm menü ve yazı boyutlarını anında büyütme/küçültme.
- **İlk Açılış Rehberi & Nasıl Oynanır (`GuideOverlay.gd`):** Simülatörü ilk kez açan öğrenciler için adım adım tanıtım ve kontrol rehberi.
- **Canlı Görev Listesi (`ChecklistOverlay.gd`):** Üst çubuktaki `📋 GÖREVLER` düğmesiyle tüm 5 vakada tamamlanan ve sıradaki klinik adımları canlı izleme.
- **Oyun İçi Hızlı Menü (`☰ MENÜ`):** Arayüz ölçeği, ses, ipucu aç/kapa ve rehbere tek dokunuşla erişim.

### Düzeltilenler
- **Üst Üste Pencere Dokunma Hatası:** Açılan pencerenin yerine alttaki menüye dokunma (input routing / `z_index`) sorunu `_bring_overlay_to_front()` ile tüm panellerde giderildi.
- **Duyarlı Mobil Yerleşim:** Sabit genişlikli büyük kartlar küçük telefon ekranlarına uyumlu oransal yerleşime geçirildi.

---

## [v3.1] — 2026-12-24

### Eklenenler
- **Tekerlekli Taburede Oturan 3D Anestezici:** 5 tekerlekli ameliyathane taburesinde oturan scrubs, bone, maske, stetoskop ve yaka kartlı 3D anestezici modeli (`Anesthesiologist_Stool_opt.glb`).
- **Tabure Fiziği & Kamera:** Yumuşak kayma ivmesi, hareket yönüne göre tekerlek dönüşü, sentezlenmiş tekerlek sesi ve `SpringArm3D` duvar korumalı `3. ŞAHIS / 1. ŞAHIS` geçişi.
- **60 Saniyelik Tanıtım Videosu (`promo_video/`):** Gerçek oyun `.glb` modelleriyle Three.js tabanlı 1280×720 sinematik tanıtım videosu (müzik + klinik efektler).

---

## [v3.0] — 2026-12-24

### Eklenenler
- **Gerçek 3D Havayolu Laboratuvarı:** Blender PBR larinks/epiglot/vokal kord modeli, dinamik LED laringoskop ışığı, Cormack-Lehane derecelendirmesi, Laringoskop Bakışı + Yan Kesit kameraları, özofageal entübasyon tespiti ve 3D LMA modu.
- **3 Nokta Stetoskop Oskültasyonu & Kapnografi:** Sağ/sol akciğer ve epigastriumda sentezlenmiş solunum/mide sesleri + canlı EtCO₂ dalgası.
- **3D Lomber Spinal Laboratuvarı:** 3D lomber omurga, fleksiyon, katman direnç profili ve BOS görünümü.
- **USG Eşliğinde Femoral Sinir Bloğu (Vaka 005):** NAVEL anatomisi, Renkli Doppler, ven kompresyonu, in-plane ekojenik iğne, negatif aspirasyon, anekoik Donut yayılımı ve yanlış IV yol / LAST güvenlik uyarısı.
- **5 Tam Anestezi Staj Vakası & Uyandırma:** Elektif GA (Vaka 003), LMA (Vaka 004), USG Blok (Vaka 005), Sugammadeks / Neostigmin + Atropin ile TOF ≥ `%90` ekstübasyon, IV kristaloid sıvı bolusu, Tam Ekran Monitör ve sohbet odaklı Vaka Özeti.

---

## [v2.5] — 2026-12-24

### Eklenenler & Düzeltilenler
- **Gerçekçi PBR 3D Ameliyathane Yenilemesi:** Ameliyathane, anestezi iş istasyonu, hasta monitörü, ameliyat masası, hasta ve ekipmanlar optimize PBR 3D modellerle yenilendi.
- **Otomatik Android APK CI/CD:** GitHub Actions üzerinden Godot 4.4 + ETC2/ASTC doku sıkıştırma ile otomatik `arm64-v8a` Android APK derleme ve GitHub Release yayınlama hattı kuruldu.
- Çeşitli sahne, etkileşim ve başlangıç kararlılık hataları temizlendi.
