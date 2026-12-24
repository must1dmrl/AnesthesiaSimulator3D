# Android dışa aktarma (APK) rehberi

Bu ortamda APK üretilemedi (Godot ve Android SDK yok). Aşağıdaki adımlar Godot 4.4+ ile tablet için APK üretir.

1. Godot > Editör > Editör Ayarları > Dışa Aktarma > Android: JDK ve Android SDK yollarını göster.
2. Proje > Dışa Aktar > Preset ekle > Android. Önerilen:
   - Paket adı: `com.mustafademirel.anestezisimulatoru3d` (benzersiz olmalı), Ad: Anestezi Simülatörü 3D
   - Mimari: yalnızca `arm64-v8a` (tabletlerin çoğu)
   - Ekran yönü: yatay (proje ayarında zaten yatay), Dokunmatik emülasyon: açık
   - Debug için "Debug keystore" yeterli; yayın için kendi keystore'unu oluştur.
3. Dışa aktarma şablonlarını yükle (Editör > Dışa Aktarma Şablonlarını Yönet).
4. Render: Compatibility (GL) zaten seçili; MSAA ayarlardan düşük/yüksek seçilir.
5. Performans için: Ayarlar > Grafik kalitesi "DÜŞÜK" (canlı ekran çözünürlüğü %60, MSAA kapalı). İlk açılışta GLB'lerin içe aktarılması editörde birkaç dakika sürebilir.

Test listesi (tablette): menü yerleşimi, joystick ve dokunmatik bakış, ilaç istasyonu, spinal iğne sürükleme, ventilatör paneli, ses ve titreşim.
