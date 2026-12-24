# v1.7.0 - 3D modellerin entegrasyonu

- Eklenen modeller: hasta, anestezi cihazı, hasta monitörü (Assets/Models, bkz. README_MODELS.md).
- Ham dosyalar işlendi: 356 -> 55 (cihaz), 80 -> 51 (hasta), 36 -> 9 (monitör) mesh; üçgen sayıları değişmedi;
  normaller hesaplandı (ham dosyalarda yoktu); ekran yüzeylerine UV eklendi; monitörün opak cam yüzeyi kaldırıldı
  (ekranı örtüyordu).
- Monitör ve ventilatör ekranları canlı: Simulation/MonitorScreen.gd bir SubViewport içinde EKG, pleth, kapnografi,
  NIBP, EtCO2, RR, ısı ve alarmları çizer; ventilatör ekranı Paw/hacim eğrilerini ve bekleme/ventilasyon durumunu gösterir.
  Değerler simülasyondan gelir (apne, maske/tüp ventilasyonu, özofagal tüp -> düz kapnografi).
- Hasta göğsü (Thorax_BREATHING_PART) solunum hızını izler; körük solunum sırasında hareket eder.
- Çalışma alanı önizlemeleri (cihaz, monitör, hasta) artık aynı modelleri ve aynı canlı ekranları kullanır.
- Eski ilkel modeller yedek olarak kalır (GLB yoksa devreye girer); çarpışma ve etkileşim alanları değişmedi.

Doğrulama: Python ile üçgen sayısı, sınırlar, normal uzunluğu, UV yönü ve dünya yerleşimi kontrol edildi.
Godot bu ortamda çalıştırılamadı: GLB içe aktarımı, ekran kaplaması ve animasyonlar Godot'ta görsel olarak doğrulanmalı.
