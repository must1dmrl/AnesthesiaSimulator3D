<div align="center">

# Anestezi Simülatörü 3D

**Tıp Fakültesi Öğrencileri için Etkileşimli 3D Anestezi Eğitim Simülatörü**

[![Sürüm](https://img.shields.io/badge/S%C3%BCr%C3%BCm-v3.3-10b981?style=for-the-badge)](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/tag/latest-android)
[![Godot](https://img.shields.io/badge/Godot-4.4-478cbf?style=for-the-badge&logo=godot-engine&logoColor=white)](https://godotengine.org/)
[![Tarayıcıda Oyna](https://img.shields.io/badge/Taray%C4%B1c%C4%B1da%20Oyna-WebGL2-0d9488?style=for-the-badge)](https://must1dmrl.github.io/AnesthesiaSimulator3D/)
[![Android APK](https://img.shields.io/badge/Android-arm64--v8a%20APK-3ddc84?style=for-the-badge&logo=android&logoColor=white)](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/download/latest-android/AnesthesiaSimulator3D-v3.3-android-arm64.apk)
[![Windows EXE](https://img.shields.io/badge/Windows-64--bit%20EXE-0078d4?style=for-the-badge&logo=windows&logoColor=white)](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/download/latest-android/AnesthesiaSimulator3D-v3.3-windows-x64.exe)
[![macOS Universal](https://img.shields.io/badge/macOS-Apple%20Silicon%20%2B%20Intel-111827?style=for-the-badge&logo=apple&logoColor=white)](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/download/latest-android/AnesthesiaSimulator3D-v3.3-macos-universal.zip)

[Tarayıcıda Oyna (İndirmeden)](https://must1dmrl.github.io/AnesthesiaSimulator3D/) •
[Android APK İndir](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/download/latest-android/AnesthesiaSimulator3D-v3.3-android-arm64.apk) •
[Windows EXE İndir](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/download/latest-android/AnesthesiaSimulator3D-v3.3-windows-x64.exe) •
[macOS App İndir](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/download/latest-android/AnesthesiaSimulator3D-v3.3-macos-universal.zip) •
[60s Tanıtım Videosu (YouTube)](https://youtu.be/fxAGcAnRYdI) •
[Değişiklik Geçmişi](#değişiklik-geçmişi-changelog)

<br/>

<img src="docs/screenshots/hero_or.jpg" alt="Anestezi Simülatörü 3D — Ameliyathane 1. Şahıs Görünümü" width="92%" />

</div>

---

## Projenin Amacı

**Anestezi Simülatörü 3D**, tıp fakültesi öğrencilerinin temel ameliyathane akışını, havayolu yönetimini, spinal anesteziyi, USG eşliğinde periferik sinir bloğunu ve canlı hasta monitörizasyonunu güvenli bir sanal ortamda rahatça deneyimleyebilmesi için geliştirilmiştir.

- Öğrencilerin klinik sırayı, cihaz ve ekipman kullanımını, ilaç yönetimini ve karar alma basamaklarını görsel ve uygulamalı olarak kavramasını hedefler.
- Gerçekçi 3D ameliyathane ortamında dolaşarak preoperatif hazırlıktan güvenli ekstübasyona kadar tüm anestezi yönetimini adım adım uygulama imkânı sunar.

> [!IMPORTANT]
> **Eğitim Amaçlı Feragatname:** Bu uygulama yalnızca tıp eğitimi ve klinik pratik desteği amacıyla hazırlanmış kurgusal bir simülasyondur. İlaç dozları, fizyoloji zaman sabitleri ve klinik senaryolar eğitim için sadeleştirilmiş/hızlandırılmıştır; **gerçek hasta bakımı, tanı veya klinik karar desteği için kullanılamaz.**

---

## İndirme ve Kurulum (İndirecek Kişinin Bilmesi Gerekenler)

Masaüstü ve mobil sürümler **Godot veya ek program kurulumu gerektirmez** ve **%100 çevrimdışı** çalışır. Hiçbir dosya indirmeden doğrudan denemek isteyenler için tarayıcı sürümü de mevcuttur.

| Platform | Direkt Erişim / İndirme (v3.3) | Açıklama |
| :--- | :--- | :--- |
| **Web (Tarayıcı)** | [**Tarayıcıda Hemen Oyna**](https://must1dmrl.github.io/AnesthesiaSimulator3D/) | Hiçbir dosya indirmeden doğrudan tarayıcıda denemek isteyenler için |
| **Android (Telefon / Tablet)** | [**AnesthesiaSimulator3D-v3.3-android-arm64.apk**](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/download/latest-android/AnesthesiaSimulator3D-v3.3-android-arm64.apk) (~42 MB) | İndirip dokunarak kur (`arm64-v8a`, Android 8.0+) |
| **Windows PC (64-bit)** | [**AnesthesiaSimulator3D-v3.3-windows-x64.exe**](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/download/latest-android/AnesthesiaSimulator3D-v3.3-windows-x64.exe) (~110 MB) | Kurulum gerekmez — doğrudan çift tıklayıp çalıştır |
| **macOS (Apple Silicon M1–M4 + Intel)** | [**AnesthesiaSimulator3D-v3.3-macos-universal.zip**](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/download/latest-android/AnesthesiaSimulator3D-v3.3-macos-universal.zip) (~72 MB) | ZIP'i aç, `Anestezi Simülatörü 3D.app` dosyasını çalıştır |

*(Tüm sürüm dosyaları için: [GitHub Releases Sayfası](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/tag/latest-android))*

### Android Kurulum Adımları
1. Yukarıdaki `.apk` dosyasını telefonuna indir ve aç.
2. Google Play dışından kurulan bağımsız bir eğitim uygulaması olduğu için Android standart güvenlik uyarısı gösterecektir — **Ayarlar > "Bu kaynaktan izin ver / Bilinmeyen uygulamalara izin ver"** seçeneğini aç.
3. **Yükle** düğmesine dokun ve yatay (**Landscape**) ekranda başlat.

### Windows PC Çalıştırma Adımları (Godot Gerekmez)
1. Yukarıdaki tek parça `.exe` dosyasını bilgisayarına indir (tüm 3D modeller ve veriler `.exe` içine gömülüdür, yanında başka dosya gerekmez).
2. Dosyaya çift tıkla. Bağımsız ve ücretsiz bir uygulama olduğu için Windows Defender SmartScreen *"Windows kişisel bilgisayarınızı korudu"* ekranı çıkarırsa — **"Ek bilgi (More info)" > "Yine de çalıştır (Run anyway)"** seçeneğine tıkla.
3. Tam ekran için oyun içinde **`F11`** tuşuna basabilirsin.

### macOS (MacBook / iMac) Çalıştırma Adımları (Godot Gerekmez)
1. `AnesthesiaSimulator3D-v3.3-macos-universal.zip` (~72 MB) dosyasını indir ve çift tıklayarak aç (**`Anestezi Simülatörü 3D.app`** çıkacaktır — **Apple Silicon M1/M2/M3/M4** ve **Intel** Mac'lerin ikisinde de yerel çalışır).
2. Uygulama App Store dışından indirildiği ve ücretli Apple geliştirici sertifikasıyla imzalanmadığı için macOS ilk açılışta güvenlik uyarısı verir. Açmak için:
   - **Yöntem 1 (Ayarlar):** Uygulamayı açmayı dene > uyarıyı kapat > **Sistem Ayarları > Gizlilik ve Güvenlik** sayfasında en altta **"Yine de Aç (Open Anyway)"** düğmesine tıkla.
   - **Yöntem 2 (Tek satır Terminal):** Uygulama `İndirilenler` klasöründeyse Terminal'de şu komutu çalıştırıp doğrudan çift tıklayabilirsin:
     ```bash
     xattr -cr ~/Downloads/"Anestezi Simülatörü 3D.app"
     ```
3. Tam ekran için **`Cmd + F`** (veya pencere yeşil düğmesi) kullanabilirsin.

### İndirmeden Önce Bilmen Gerekenler
- **İnternet / Üyelik:** İndirilebilir sürümler tamamen çevrimdışı çalışır, hesap istemez, veri toplamaz.
- **Telefon Yazı ve Menü Boyutu:** Küçük veya büyük ekranlara göre oyun içindeki **`MENÜ > Arayüz Boyutu (%90 / %100 / %115 / %128)`** ayarından tek dokunuşla büyütüp küçültebilirsin.
- **İlk Defa Açanlar İçin:** İlk açılışta kısa **Hoş Geldin Rehberi** açılır; üst çubuktaki **`GÖREVLER`** düğmesi o vakada sıradaki adımları canlı olarak gösterir.
- **Kaynak Koddan Geliştirmek İçin:** İstersen [Godot Engine 4.4](https://godotengine.org/download/) ile `AnesthesiaSimulator3D_Godot/project.godot` dosyasını açıp düzenleyebilirsin.

---

## 60 Saniyelik Tanıtım Videosu

Simülatörün gerçek 3D sahneleriyle hazırlanmış 60 saniyelik tanıtım videosunu doğrudan YouTube'da izleyebilirsin:

<div align="center">
  <a href="https://youtu.be/fxAGcAnRYdI" target="_blank">
    <img src="docs/screenshots/video_thumbnail.jpg" alt="Anestezi Simülatörü 3D — 60s Tanıtım Videosu (YouTube)" width="78%" />
  </a>
  <br/>
  <sub><a href="https://youtu.be/fxAGcAnRYdI">YouTube'da İzle: https://youtu.be/fxAGcAnRYdI</a></sub>
</div>

---

## Ekran Görüntüleri

| 1. Şahıs Ameliyathane ve Canlı Monitör | 3D Laringoskopi ve Entübasyon (Cormack-Lehane) |
| :---: | :---: |
| <img src="docs/screenshots/hero_or.jpg" alt="Ameliyathane 1. Şahıs" width="100%" /> | <img src="docs/screenshots/airway_3d.jpg" alt="3D Laringoskopi ve Entübasyon" width="100%" /> |
| **Dinamik Canlı USG + Renkli ve PW Doppler** | **3D Lomber Spinal Anestezi Laboratuvarı** |
| <img src="docs/screenshots/usg_dynamic.jpg" alt="Dinamik Canlı USG Femoral Sinir Bloğu" width="100%" /> | <img src="docs/screenshots/spinal_3d.jpg" alt="3D Spinal Anestezi" width="100%" /> |
| **3. Şahıs Ameliyathane Görünümü** | **Mobil Canlı Görev Listesi ve Ölçeklenebilir UI** |
| <img src="docs/screenshots/stool_3rd_person.jpg" alt="3. Şahıs Ameliyathane Görünümü" width="100%" /> | <img src="docs/screenshots/checklist_mobile.jpg" alt="Canlı Görevler Listesi" width="100%" /> |

---

## 5 Klasik Anestezi Klinik Vakası

| Vaka | Klinik Senaryo | Anestezi Planı | Temel Uygulama Adımları |
| :---: | :--- | :--- | :--- |
| **001** | **Yetersiz Spinal Blok sonrası Genel Anesteziye Dönüş** | Spinal Değerlendirme -> 3D Entübasyon (GA) | Preop ve ekipman kontrolü, dermatom değerlendirmesi, IV indüksiyon, 3D entübasyon + oskültasyon, sevofluran idame, Sugammadeks ve ekstübasyon |
| **002** | **Spinal Anestezi Uygulaması** | Rejyonal (Subaraknoid Blok) | 3D lomber omurgada fleksiyon, interspace seçimi, steril boyama, doku katmanı direnç hissi, BOS gelişi, hiperbarik bupivakain, IV sıvı/vazopresör yönetimi |
| **003** | **Elektif Genel Anestezi (Laparoskopik Kolesistektomi)** | Standart Endotrakeal GA | Preoksijenizasyon, Propofol/Roküronyum, 3D laringoskopi ve ETT doğrulama, ventilatör ve sevofluran ayarı, Neostigmin + Atropin ile reversal ve ekstübasyon |
| **004** | **Kısa Girişimde Supraglottik Havayolu** | Kas Gevşeticisiz 3D LMA | NMB kullanmadan indüksiyon, 3D Laringeal Maske yerleştirme ve kaf şişirme, 3 nokta oskültasyon, ventilatör idamesi ve LMA çıkarılması |
| **005** | **USG Eşliğinde Femoral Sinir Bloğu** | Periferik Sinir Bloğu (USG) | Lineer prob taraması, NAVEL anatomisi, canlı Renkli ve PW Doppler, ven kompresyon testi, in-plane ekojenik iğne, negatif aspirasyon, anekoik Donut yayılımı (ve IV yanlış yol / LAST uyarısı) |

---

## Öne Çıkan Özellikler

- **Gerçek 3D Havayolu Yönetimi (Entübasyon ve LMA):** Anatomik 3D larinks, epiglot, vokal kordlar ve LED laringoskop ışığı; Cormack-Lehane görüş derecelendirmesi, özofageal entübasyon tespiti ve 3 nokta (sağ/sol akciğer + epigastrium) sentezlenmiş stetoskop oskültasyonu.
- **Dinamik Canlı USG Ekranı:** 4 kareli gerçekçi Rayleigh benek (speckle) titremesi, nabız ve solunumla senkron doku hareketi, Renkli Doppler + altta akan trifazik PW-Doppler spektral dalga bandı, posterior akustik güçlenme, kemik gölgesi, Fasya İliaka çadırlaşması (tenting), anekoik Donut yayılımı, **Derinlik (3.5 / 4.5 / 6.0 cm)** ve **Dondur** kontrolleri.
- **3D Lomber Spinal Laboratuvarı:** Fleksiyon pozisyonu, L3–L4 / L4–L5 palpasyonu, steril hazırlık, katman katman iğne direnç grafiği, BOS damlası ve hemodinamik takip.
- **İlaç İstasyonu, Ventilatör ve Uyandırma:** Şırınga hazırlama/etiketleme, IV bolus ve kristaloid sıvı (`+250 / +500 mL`), hacim kontrollü ventilatör ve sevofluran vaporizörü, `%100 O2` yıkama ve TOF >= `%90` kontrolüyle güvenli ekstübasyon.
- **1. Şahıs ve 3. Şahıs Ameliyathane Gezintisi:** Yüksek 1. şahıs başlangıç açısı ve üst çubuktan tek dokunuşla 3. şahıs kamera geçişi.
- **Öğrenci Dostu Eğitim Arayüzü:** İlk açılış rehberi, **Nasıl Oynanır**, canlı **`GÖREVLER`** kontrol listesi, tek dokunuşla **Tam Ekran Canlı Monitör**, **İpucu Aç/Kapa** ve adım adım **Vaka Özeti**.

---

## Kontroller

| **Eylem** | **Mobil (Dokunmatik)** | **Bilgisayar (Windows `.exe` / macOS `.app`)** |
| :--- | :--- | :--- |
| **Hareket Etme** | Sol alt sanal joystick | `W` `A` `S` `D` veya Ok tuşları |
| **Etrafa Bakma** | Ekranın sağ tarafını sürükle | Sol veya sağ tık basılı sürükle (Trackpad uyumlu) |
| **Cihaz / Hasta Etkileşimi** | Yaklaş ve nesneye dokun | Nesneye tıkla veya `E` |
| **Kamera Değiştir (1. / 3. Şahıs)** | Üst çubuk `1. ŞAHIS / 3. ŞAHIS` | `V` veya üst çubuk düğmesi |
| **Görevler / Monitör / Tam Ekran** | Üst çubuk `GÖREVLER` • `MONİTÖR` • `MENÜ` | `G` (Görevler) • `M` (Monitör) • `F11` / `Cmd+F` (Tam Ekran) • `Esc` |

---

## Proje Yapısı

```text
AnesthesiaSimulator3D/
├── AnesthesiaSimulator3D_Godot/   # Godot 4.4 proje kaynak kodları ve 3D PBR modeller (.glb)
│   ├── Core/                      # Vaka verileri (CaseData), ilaçlar (DrugData), ayarlar, ses
│   ├── Patient/                   # Eğitimsel fizyoloji ve farmakokinetik modeli
│   ├── Simulation/                # 3D Havayolu, 3D Spinal, Dinamik USG, Canlı Monitör
│   ├── UI/                        # Ön değerlendirme, İlaç İstasyonu, Ventilatör, Görevler, Rehber
│   └── Assets/Models/             # Optimize edilmiş PBR ameliyathane, hasta, cihaz ve ekipman modelleri
├── docs/screenshots/              # GitHub README ekran görüntüleri
├── promo_video/                   # Three.js tabanlı 60 sn tanıtım videosu üretim stüdyosu
├── .github/workflows/             # Otomatik Godot 4.4 Android APK, Windows EXE ve macOS App CI
├── CHANGELOG.md                   # Tüm sürümlerin ayrıntılı değişiklik günlüğü
└── README.md
```

---

## Değişiklik Geçmişi (Changelog)

Tüm sürümlerin tam dökümü için [`CHANGELOG.md`](./CHANGELOG.md) dosyasına da göz atabilirsin.

### v3.3 (Güncel Sürüm — 25 Aralık 2026)
- **Windows `.exe` ve macOS Universal `.app` Desteği:** Godot kurulumu gerektirmeyen tek parça 64-bit Windows `.exe` ve Apple Silicon (M1–M4) + Intel uyumlu macOS Universal uygulaması + bilgisayar/trackpad kısayolları (`WASD`, sol/sağ sürükle bakış, `E`, `V`, `M`, `G`, `F11` / `Cmd+F`) eklendi.
- **Menü Alt Kesilme Düzeltmeleri:** Alt HUD görev kartı yukarı doğru genişleyecek şekilde düzeltildi; `PreopPanel`, `DrugStation`, `VentilatorPanel`, `EmergencePanel`, `CaseFileOverlay`, `UltrasoundBlockLab` ve etkileşim pencereleri kaydırılabilir (`ScrollContainer`) + alt boşluklu hale getirildi.
- **Hasta / Ekipman Kontrolünde Başa Atma Düzeltildi:** Ön değerlendirme ve ekipman kontrolünde madde işaretlendiğinde artık arka plandaki Hasta Dosyası öne atlamıyor ve liste kaydırma konumu korunuyor.
- **Daha Dinamik Canlı USG:** 4 kareli Rayleigh benek (speckle) animasyonu, nabız ve solunuma senkron doku salınımı, Renkli Doppler + altta akan trifazik **PW-Doppler spektral dalga bandı**, posterior akustik güçlenme, kemik gölgesi, dinamik Fasya İliaka çadırlaşması (tenting), halkalı Donut yayılımı ve üst çubukta **Derinlik (3.5/4.5/6.0 cm)** + **Dondur** kontrolleri eklendi.
- **Yüksek 1. Şahıs Başlangıç ve Temiz Model:** Oyun doğrudan yüksek 1. şahıs açısıyla başlıyor; 1. şahısta hareket ederken oluşan üst gövde/omuz/stetoskop çakışması ve sallanma giderildi.

<details>
<summary><strong>v3.2 — Mobil UX, Arayüz Ölçeği, Rehber ve Dokunma Önceliği</strong></summary>

- Üst üste açılan pencerelerde dokunmanın alttaki menüye geçmesi (`z_index` / SceneTree sırası) hatası çözüldü.
- Canlı **Arayüz Boyutu (`%90`, `%100`, `%115`, `%128`)** ayarı eklendi (telefonda varsayılan `%115`).
- İlk açılış **Hoş Geldin Rehberi**, **Nasıl Oynanır**, **Canlı Görevler** ve oyun içi hızlı ayar menüsü eklendi.

</details>

<details>
<summary><strong>v3.1 — 3D Anestezici Karakteri ve Kamera Geçişi</strong></summary>

- 3D ameliyathane karakteri (`Anesthesiologist_Stool_opt.glb`), yumuşak hareket fiziği ve `SpringArm3D` duvar korumalı 3. şahıs ve 1. şahıs kamera geçişi eklendi.
- 60 saniyelik Three.js tanıtım videosu eklendi.

</details>

<details>
<summary><strong>v3.0 — 3D Entübasyon, 3D LMA, 3D Spinal, USG Bloğu ve 5 Vaka</strong></summary>

- Gerçek 3D laringoskopi/entübasyon ve 3D LMA laboratuvarı + 3 nokta stetoskop oskültasyonu eklendi.
- 3D lomber omurga görselleştirmeli Spinal Anestezi laboratuvarı geliştirildi.
- USG eşliğinde Femoral Sinir Bloğu (Vaka 005) ve LAST güvenlik uyarısı eklendi.
- Uyandırma / reversal (Sugammadeks, Neostigmin + Atropin) / ekstübasyon, IV sıvı bolusu, Tam Ekran Monitör ve 5 tam klinik vaka tamamlandı.

</details>

<details>
<summary><strong>v2.5 — İlk PBR 3D Yenileme ve Otomatik Android APK CI</strong></summary>

- Temel geometrik şekiller yerine gerçekçi PBR 3D ameliyathane, anestezi cihazı, hasta monitörü, hasta ve ekipman modelleri eklendi.
- Kritik oynanış ve arayüz hataları temizlendi.
- GitHub Actions üzerinden otomatik Godot 4.4 Android (`arm64-v8a`) APK derleme ve Release akışı kuruldu.

</details>

---

<div align="center">
  <sub>Mustafa Demirel tarafından tıp fakültesi öğrencilerinin pratik eğitimi amacıyla geliştirilmiştir.</sub>
</div>
