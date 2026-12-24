# Ses sistemi (v2.3)

`Core/AudioManager.gd` harici ses dosyası kullanmaz; tüm sesler açılışta kodla üretilir (11,025 kHz, 16 bit).

| Ses | Ne zaman |
|---|---|
| Monitör bipi | Her kalp atımında; perde SpO₂'ye göre (≥97: en tiz, <85: en pes) |
| Orta öncelikli alarm (3 bip) | SpO₂ < 90, KH < 50 veya > 120, sistolik < 90; 4,5 sn'de bir |
| Yüksek öncelikli alarm (5 bip) | SpO₂ < 85, KH < 40 veya > 140, sistolik < 75; 2,6 sn'de bir |
| Ventilatör nefesi | Makine ventilasyonundayken solunum sayısı hızında |
| Oda uğultusu | Sürekli, çok kısık (kesintisiz döngü: 60/120/180 Hz) |
| Tık, enjeksiyon, "pop", kemik teması, başarı, hata | Etkileşim, ilaç uygulama, dura delinmesi, spinöze çarpma, işlem sonu, diş teması / tehlikeli doz |

Ayarlar: ana ses (tüm sesler) ve monitör alarm sesi aç/kapa. Ana menüde de ortam uğultusu ve monitör bipi çalar.
Gerçek kayıtlar daha sonra eklenmek istenirse `_build_effects()` içindeki `AudioStreamWAV` kaynakları `AudioStreamOggVorbis` ile değiştirilebilir.
