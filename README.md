# Anestezi Simülatörü 3D (Godot 4.4)

3D ameliyathane ortamında çalışan, mobil/tablet ve masaüstü uyumlu eğitim amaçlı anestezi simülasyonu.

> **Uyarı:** Bu proje kurgusal eğitim verileriyle hazırlanmış etkileşimli bir öğrenme simülasyonudur; gerçek hasta bakımı veya klinik karar desteği için kullanılamaz.

## Özellikler (v2.5)
- **Gerçekçi PBR 3D Ameliyathane:** Anti-statik terrazzo/vinil zemin, yuvarlatılmış hijyenik süpürgelik, modüler antibakteriyel duvar panelleri, camlı otomatik sürgülü çelik kapı, gömme malzeme dolabı, çift ekranlı PACS & ortam telemetri konsolu, HEPA laminar hava akışı tavanı, gömme LED armatürler, eklemli tavan pendantı ve 5 tekerlekli mobil monitör standı.
- **PBR Dokulu Medikal Ekipmanlar:** Fırçalanmış paslanmaz çelik, koyu hafızalı köpük ameliyat masası, saydam serum torbası ve aspiratör, parlayan ameliyat lambaları, anestezi iş istasyonu (hareketli körük + canlı ventilatör ekranı), canlı EKG/SpO₂/EtCO₂ monitörü, laringoskop, endotrakeal tüp, BVM Ambu, yüz maskesi, Y-devre, flakonlar, ampuller ve şırıngalar.
- **Anatomik Hasta Modeli:** MakeHuman (CC0) tabanlı yetişkin erkek anatomisi, cerrahi bone, kıvrımlı mavi cerrahi örtü, nefes alan göğüs (`Thorax_BREATHING_PART`), 3'lü EKG elektrot/kabloları, NIBP manşonu, SpO₂ parmak probu ve önkol IV kanülü.
- **İki Oynanabilir Vaka:**
  - **Vaka 001:** Yetersiz spinal blok sonrası genel anesteziye geçiş, ilaç hazırlama/IV uygulama, 2D sagittal entübasyon laboratuvarı ve ventilatör/sevofluran idamesi.
  - **Vaka 002:** Spinal anestezi uygulaması (pozisyon/fleksiyon, Tuffier hattı ile seviye seçimi, merkezden dışa batikon, doku direnç katmanları, BOS kontrolü, intratekal bupivakain ve hemodinami takibi).
- **Ameliyat Öncesi Değerlendirme & Ekipman Kontrolü:** Çizimli hava yolu muayenesi (Mallampati, ağız açıklığı, tiromental mesafe, boyun ekstansiyonu, diş yapısı) ve arızalı ekipman tespiti.
- **Prosedürel Ses Sistemi:** Harici ses dosyası olmadan SpO₂'ye göre perdesi değişen monitör bipi, alarmlar, ventilatör nefesi ve etkileşim sesleri.

## Android APK İndirme
Bu repo her `main` güncellemesinde **GitHub Actions** üzerinden Godot 4.4 ile Android (`arm64-v8a`) APK dosyasını otomatik derler:
- Reponun **Releases** sekmesindeki **Latest (`latest-android`)** sürümünden `AnesthesiaSimulator3D-v2.5-android-arm64.apk` dosyasını doğrudan telefonuna/tabletine indirip kurabilirsin.

## Godot Editöründe Açma
1. Godot `4.4+` aç.
2. `AnesthesiaSimulator3D_Godot/project.godot` dosyasını içe aktar ve çalıştır.

## Varlık Lisans Notu
- Hasta temel insan anatomisi **MakeHuman** açık kaynak projesinin **CC0** (Kamu Malı) `base.obj` ve hedef morfları kullanılarak türetilmiştir.
- Diğer 3D modeller ve PBR dokular bu proje için prosedürel olarak üretilmiştir.
