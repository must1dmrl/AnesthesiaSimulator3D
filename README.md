# Anestezi Simülatörü 3D

Tıp eğitimi ve klinik pratik için Godot 4.4 ile geliştirilmiş etkileşimli 3D anestezi simülatörü.

[![Sürüm](https://img.shields.io/badge/S%C3%BCr%C3%BCm-v3.3-10b981?style=flat-square)](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/tag/latest-android)
[![Godot](https://img.shields.io/badge/Godot-4.4-478cbf?style=flat-square)](https://godotengine.org/)
[![Android](https://img.shields.io/badge/Android-arm64--v8a%20APK-3ddc84?style=flat-square)](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/download/latest-android/AnesthesiaSimulator3D-v3.3-android-arm64.apk)
[![Windows](https://img.shields.io/badge/Windows-x64%20EXE-0078d4?style=flat-square)](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/download/latest-android/AnesthesiaSimulator3D-v3.3-windows-x64.exe)
[![macOS](https://img.shields.io/badge/macOS-Universal-111827?style=flat-square)](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/download/latest-android/AnesthesiaSimulator3D-v3.3-macos-universal.zip)

[Android APK](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/download/latest-android/AnesthesiaSimulator3D-v3.3-android-arm64.apk) | [Windows EXE](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/download/latest-android/AnesthesiaSimulator3D-v3.3-windows-x64.exe) | [macOS App](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/download/latest-android/AnesthesiaSimulator3D-v3.3-macos-universal.zip) | [60s Tanıtım Videosu](https://github.com/must1dmrl/AnesthesiaSimulator3D/raw/promo-media/Anestezi_Simulatoru_3D_Tanitim_60s.mp4) | [Değişiklik Geçmişi](#değişiklik-geçmişi)

<br/>

![Anestezi Simülatörü 3D — Ameliyathane Görünümü](docs/screenshots/hero_or.jpg)

---

## Proje Hakkında

**Anestezi Simülatörü 3D**, 3D bir ameliyathane ortamında preoperatif hazırlıktan güvenli ekstübasyona kadar temel anestezi akışını uygulamalı olarak deneyimlemek için geliştirilmiş açık kaynaklı bir simülasyon projesidir.

Uygulama içinde 5 farklı klinik vaka yer alır: cihaz ve havayolu kontrolü, şırınga hazırlama ve IV ilaç uygulaması, 3D laringoskopi ve entübasyon, 3D LMA yerleştirme, 3D lomber spinal anestezi, canlı ultrason (USG) eşliğinde femoral sinir bloğu, ventilatör / sevofluran idamesi ve nöromüsküler blok geri çevirme adımlarını tek bir akışta birleştirir.

> **Önemli Uyarı:** Bu proje yalnızca tıp eğitimi amaçlı kurgusal bir simülasyondur. İlaç dozları, fizyoloji zaman sabitleri ve klinik senaryolar eğitim için sadeleştirilmiştir; gerçek hasta bakımı, tanı veya klinik karar desteği için kullanılmaz.

---

## İndirme ve Kurulum

Tüm sürümler **Godot veya ek yazılım kurulumu gerektirmez** ve **çevrimdışı** çalışır.

| Platform | İndirme Bağlantısı (v3.3) | Boyut | Gereksinim |
| :--- | :--- | :--- | :--- |
| **Android** | [AnesthesiaSimulator3D-v3.3-android-arm64.apk](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/download/latest-android/AnesthesiaSimulator3D-v3.3-android-arm64.apk) | ~42 MB | Android 8.0+ (`arm64-v8a`), yatay ekran |
| **Windows** | [AnesthesiaSimulator3D-v3.3-windows-x64.exe](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/download/latest-android/AnesthesiaSimulator3D-v3.3-windows-x64.exe) | ~110 MB | 64-bit Windows 10/11 (tek parça dosya) |
| **macOS** | [AnesthesiaSimulator3D-v3.3-macos-universal.zip](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/download/latest-android/AnesthesiaSimulator3D-v3.3-macos-universal.zip) | ~72 MB | macOS 11+ (Apple Silicon M1–M4 ve Intel) |

Tüm sürüm dosyalarına [Releases](https://github.com/must1dmrl/AnesthesiaSimulator3D/releases/tag/latest-android) sayfasından da ulaşılabilir.

### Android Kurulumu
1. `.apk` dosyasını indirip açın.
2. Play Store dışından kurulduğu için Android izin isterse **Ayarlar > Bu kaynaktan izin ver** seçeneğini etkinleştirin ve kurulumu tamamlayın.
3. Ekran boyutuna göre oyun içindeki **MENÜ > Arayüz Boyutu (%90 / %100 / %115 / %128)** ayarıyla yazı ve düğme boyutlarını değiştirebilirsiniz.

### Windows Kurulumu
1. Tek parça `.exe` dosyasını indirin (tüm 3D modeller ve veriler içine gömülüdür, yanında ek dosya gerekmez).
2. Çift tıklayarak çalıştırın. Bağımsız uygulama olduğu için Windows SmartScreen uyarısı çıkarsa **Ek bilgi > Yine de çalıştır** yolunu izleyin.
3. Tam ekran geçişi için `F11` tuşunu kullanabilirsiniz.

### macOS Kurulumu
1. `.zip` arşivini indirip açın (`Anestezi Simülatörü 3D.app` çıkar; Apple Silicon ve Intel işlemcilerde yerel çalışır).
2. App Store dışından indirildiği için ilk açılışta macOS güvenlik uyarısı verirse:
   - **Sistem Ayarları > Gizlilik ve Güvenlik** ekranının en altından **Yine de Aç** seçeneğine tıklayın, veya
   - Uygulama `Downloads` klasöründeyse Terminal'de şu komutu çalıştırın:
     ```bash
     xattr -cr ~/Downloads/"Anestezi Simülatörü 3D.app"
     ```
3. Tam ekran geçişi için `Cmd + F` kullanabilirsiniz.

### İndirmeden Önce Bilinmesi Gerekenler
- **Çevrimdışı Çalışma:** İnternet bağlantısı veya hesap gerektirmez; herhangi bir kullanıcı verisi toplamaz.
- **İlk Kullanım:** İlk açılışta kısa bir kontrol rehberi gösterilir; üst çubuktaki **GÖREVLER** menüsü aktif vakada sıradaki adımları canlı olarak listeler.
- **Kaynak Koddan Çalıştırma:** Projeyi düzenlemek için [Godot 4.4](https://godotengine.org/download/) ile `AnesthesiaSimulator3D_Godot/project.godot` dosyasını açabilirsiniz.

---

## Tanıtım Videosu

Simülatörün gerçek 3D sahneleriyle hazırlanmış 60 saniyelik tanıtım videosu:

- [Anestezi Simülatörü 3D — 60s Tanıtım Videosu (MP4, 720p)](https://github.com/must1dmrl/AnesthesiaSimulator3D/raw/promo-media/Anestezi_Simulatoru_3D_Tanitim_60s.mp4)

---

## Ekran Görüntüleri

| Ameliyathane (1. Şahıs) | 3D Laringoskopi ve Entübasyon |
| :---: | :---: |
| ![Ameliyathane](docs/screenshots/hero_or.jpg) | ![3D Entübasyon](docs/screenshots/airway_3d.jpg) |
| **Dinamik Canlı USG + Renkli ve PW Doppler** | **3D Lomber Spinal Anestezi** |
| ![Canlı USG](docs/screenshots/usg_dynamic.jpg) | ![3D Spinal](docs/screenshots/spinal_3d.jpg) |
| **3. Şahıs Ameliyathane Görünümü** | **Canlı Görev Listesi ve Mobil Arayüz** |
| ![3. Şahıs Görünüm](docs/screenshots/stool_3rd_person.jpg) | ![Görev Listesi](docs/screenshots/checklist_mobile.jpg) |

---

## Klinik Vakalar

| Vaka | Senaryo | Yöntem | Temel Adımlar |
| :---: | :--- | :--- | :--- |
| **001** | Yetersiz Spinal Blok sonrası Genel Anestezi | Spinal Değerlendirme -> 3D Entübasyon | Preop ve ekipman kontrolü, dermatom muayenesi, IV indüksiyon, 3D entübasyon, oskültasyon, sevofluran idamesi, Sugammadeks ve ekstübasyon |
| **002** | Spinal Anestezi Uygulaması | Subaraknoid Blok | 3D lomber omurgada fleksiyon, aralık seçimi, steril hazırlık, katman direnç profili, BOS akışı, hiperbarik bupivakain, IV sıvı ve vazopresör yönetimi |
| **003** | Elektif Genel Anestezi (Laparoskopik Kolesistektomi) | Endotrakeal GA | Preoksijenizasyon, Propofol/Roküronyum, 3D laringoskopi ve ETT doğrulama, ventilatör/sevofluran ayarı, Neostigmin + Atropin ve ekstübasyon |
| **004** | Kısa Girişimde Supraglottik Havayolu | Kas Gevşeticisiz 3D LMA | NMB olmadan indüksiyon, 3D Laringeal Maske yerleştirme ve kaf şişirme, 3 nokta oskültasyon, ventilatör idamesi ve LMA çıkarılması |
| **005** | USG Eşliğinde Femoral Sinir Bloğu | Periferik Sinir Bloğu | Lineer prob taraması, NAVEL anatomisi, canlı Renkli ve PW Doppler, ven kompresyon testi, in-plane ekojenik iğne, negatif aspirasyon ve anekoik Donut yayılımı |

---

## Temel Özellikler

- **3D Havayolu Yönetimi (Entübasyon ve LMA):** 3D larinks, epiglot ve vokal kord modeli, LED laringoskop ışığı, Cormack-Lehane derecelendirmesi, özofageal entübasyon tespiti ve sağ/sol akciğer + epigastrium 3 nokta stetoskop oskültasyonu.
- **Dinamik Canlı USG Ekranı:** 4 kareli animasyonlu B-mod benek (speckle) dokusu, nabız ve solunumla senkron doku hareketi, Renkli Doppler + akan trifazik PW-Doppler spektral dalga şeridi, posterior akustik güçlenme, kemik gölgesi, Fasya İliaka çadırlaşması (tenting), anekoik Donut yayılımı, Derinlik (3.5 / 4.5 / 6.0 cm) ve Dondur kontrolleri.
- **3D Lomber Spinal Laboratuvarı:** Fleksiyon pozisyonu, L3–L4 / L4–L5 aralık seçimi, steril boyama, doku katmanı direnç grafiği, BOS görünümü ve hemodinamik takip.
- **İlaç İstasyonu, Ventilatör ve Uyandırma:** Şırınga hazırlama/etiketleme, IV bolus ve kristaloid sıvı (+250 / +500 mL), hacim kontrollü ventilatör, sevofluran vaporizörü, %100 O2 yıkama, Sugammadeks / Neostigmin + Atropin ile TOF kontrolü ve ekstübasyon.
- **Canlı Monitör ve Arayüz:** Tek dokunuşla tam ekran hasta monitörü (EKG, SpO2, NIBP, EtCO2, RR), 1. ve 3. şahıs kamera geçişi, canlı görev listesi, ölçeklenebilir arayüz (%90–%128) ve vaka sonu özeti.

---

## Kontroller

| Eylem | Mobil (Dokunmatik) | Bilgisayar (Windows / macOS) |
| :--- | :--- | :--- |
| **Hareket** | Sol alt sanal joystick | `W` `A` `S` `D` veya Ok tuşları |
| **Bakış** | Ekranın sağ tarafını sürükle | Sol veya sağ tık basılı sürükle |
| **Etkileşim** | Yaklaş ve nesneye dokun | Nesneye tıkla veya `E` |
| **Kamera (1. / 3. Şahıs)** | Üst çubuk `1. ŞAHIS / 3. ŞAHIS` | `V` |
| **Görevler / Monitör / Tam Ekran** | Üst çubuk `GÖREVLER` / `MONİTÖR` / `MENÜ` | `G` (Görevler), `M` (Monitör), `F11` / `Cmd+F` (Tam Ekran), `Esc` |

---

## Proje Yapısı

```text
AnesthesiaSimulator3D/
├── AnesthesiaSimulator3D_Godot/   # Godot 4.4 proje kaynakları ve PBR 3D modeller (.glb)
│   ├── Core/                      # Vaka verileri, ilaç verileri, ayarlar ve ses sentezi
│   ├── Patient/                   # Eğitimsel fizyoloji ve farmakokinetik modeli
│   ├── Simulation/                # 3D Havayolu, 3D Spinal, Dinamik USG ve Canlı Monitör
│   ├── UI/                        # Preop, İlaç İstasyonu, Ventilatör, Görevler ve Rehber
│   └── Assets/Models/             # Optimize edilmiş 3D ameliyathane ve ekipman modelleri
├── docs/screenshots/              # README ekran görüntüleri
├── promo_video/                   # Three.js tabanlı 60s tanıtım videosu projesi
├── .github/workflows/             # Android APK, Windows EXE ve macOS App otomatik CI derlemesi
├── CHANGELOG.md                   # Tüm sürümlerin ayrıntılı değişiklik günlüğü
└── README.md
```

---

## Değişiklik Geçmişi

Tüm sürümlerin tam listesi için [`CHANGELOG.md`](./CHANGELOG.md) dosyasına bakabilirsiniz.

### v3.3 (25 Aralık 2026)
- **Windows ve macOS Sürümleri:** Godot kurulumu gerektirmeyen tek parça 64-bit Windows `.exe` ve Apple Silicon + Intel uyumlu macOS Universal `.app` sürümleri ile bilgisayar/trackpad kısayolları (`WASD`, sol/sağ sürükle bakış, `E`, `V`, `G`, `M`, `F11`, `Cmd+F`) eklendi.
- **Menü Yerleşim ve Kaydırma Düzeltmeleri:** Alt görev kartı yukarı doğru büyüyecek şekilde güncellendi; `PreopPanel`, `DrugStation`, `VentilatorPanel`, `EmergencePanel`, `CaseFileOverlay`, `UltrasoundBlockLab` ve etkileşim pencereleri kaydırılabilir (`ScrollContainer`) ve alt boşluklu hale getirildi.
- **Preop / Ekipman Kontrolünde Başa Atma Düzeltildi:** Madde işaretlendiğinde arka plandaki Hasta Dosyasının öne gelmesi engellendi ve liste kaydırma konumu korundu.
- **Dinamik Canlı USG:** 4 kareli benek (speckle) animasyonu, nabız/solunum senkron doku hareketi, Renkli Doppler + akan trifazik PW-Doppler dalga şeridi, posterior akustik güçlenme, kemik gölgesi, Fasya İliaka çadırlaşması, halkalı Donut yayılımı ve Derinlik (3.5/4.5/6.0 cm) / Dondur kontrolleri eklendi.
- **1. Şahıs Başlangıç ve Model Görünümü:** Varsayılan kamera yüksek 1. şahıs açısına alındı; 1. şahısta hareket ederken oluşan üst gövde çakışması ve sallanma giderildi.

<details>
<summary><strong>v3.2 — Mobil Arayüz Ölçeği, Rehber ve Dokunma Önceliği</strong></summary>

- Üst üste açılan pencerelerde dokunmanın alttaki menüye geçmesi (`z_index` / SceneTree sırası) hatası çözüldü.
- Canlı arayüz boyutu ayarı (`%90`, `%100`, `%115`, `%128`) eklendi.
- İlk açılış rehberi, Nasıl Oynanır ekranı, canlı Görevler listesi ve oyun içi hızlı ayar menüsü eklendi.

</details>

<details>
<summary><strong>v3.1 — 3D Anestezici Karakteri ve Kamera Geçişi</strong></summary>

- 3D ameliyathane karakteri, yumuşak hareket fiziği ve `SpringArm3D` duvar korumalı 1./3. şahıs kamera geçişi eklendi.
- Three.js tabanlı 60 saniyelik tanıtım videosu eklendi.

</details>

<details>
<summary><strong>v3.0 — 3D Entübasyon, 3D LMA, 3D Spinal, USG Bloğu ve 5 Vaka</strong></summary>

- 3D laringoskopi/entübasyon, 3D LMA ve 3 nokta stetoskop oskültasyonu eklendi.
- 3D lomber omurgalı Spinal Anestezi laboratuvarı geliştirildi.
- USG eşliğinde Femoral Sinir Bloğu (Vaka 005) ve yanlış IV yol / LAST uyarısı eklendi.
- Uyandırma / reversal (Sugammadeks, Neostigmin + Atropin) / ekstübasyon, IV sıvı bolusu, Tam Ekran Monitör ve 5 tam klinik vaka tamamlandı.

</details>

<details>
<summary><strong>v2.5 — PBR 3D Ameliyathane ve Otomatik Android APK CI</strong></summary>

- Temel geometrik şekiller yerine PBR 3D ameliyathane, hasta ve tıbbi cihaz modelleri eklendi.
- Kritik oynanış hataları düzeltildi ve GitHub Actions otomatik APK derleme hattı kuruldu.

</details>

---

Geliştirici: Mustafa Demirel
