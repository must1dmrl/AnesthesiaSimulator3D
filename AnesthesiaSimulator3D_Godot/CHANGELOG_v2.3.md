# v2.3.0 - Ses ve atmosfer

- **AudioManager** (Core/AudioManager.gd): kodla üretilen sesler (monitör bipi SpO₂'ye göre perdeli, orta/yüksek alarm, ventilatör nefesi,
  oda uğultusu, tık/enjeksiyon/pop/kemik/başarı/hata). Ayrıntı: docs/AUDIO.md.
- Oyunda: monitör ve alarmlar canlı fizyolojiyi izler; ilaç uygulama, dura delinmesi, kemik teması, işlem sonu, diş teması ve tehlikeli doz sesleri.
- Ana menüde ortam uğultusu, monitör bipi ve tuş sesleri.
- Ayarlar: ana ses artık gerçekten çalışır; "Monitör alarm sesi" aç/kapa eklendi.
- docs/ANDROID_EXPORT.md: tablet için APK dışa aktarma adımları (APK bu ortamda üretilemedi).

Doğrulama: sentezlenen dalga biçimlerinin tepe değerleri (kırpılma yok), süreleri ve uğultu döngüsünün sürekliliği Python'da sınandı. Godot'ta çalıştırılmadı.
