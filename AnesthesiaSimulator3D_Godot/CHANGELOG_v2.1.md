# v2.1.0 - İlaç hazırlama ve uygulama sistemi

- **Formüler** (Core/DrugData.gd): propofol, etomidat, ketamin, fentanil, remifentanil, rokuronyum, süksinilkolin, atropin, efedrin, fenilefrin,
  ondansetron, spinal bupivakain; konsantrasyon, tipik doz aralığı, etkiler ve süreler (bkz. docs/DRUG_SYSTEM.md).
- **İlaç istasyonu** (UI/DrugStation.gd): ilaç dolabında şırınga hazırlama (flakon seç, şırınga boyutu, hacim çek, mg/mcg/mg/kg hesabı,
  doz değerlendirmesi, etiket); damar yolundan uygulama (hacim ayarlı, etiket onayı).
- **Fizyoloji**: ilaçlar tansiyonu, kalp hızını, solunumu (apne) ve kas gevşemesini gerçekten değiştirir; spinal blok seviyesi dozdan hesaplanır.
- **Vaka 1**: 3. aşama için uyutucu ajan ve kas gevşetici şırıngası gerekir; 2D entübasyonun hazırlık adımı artık ilaç etkisini doğrular
  (uyku + kas gevşemesi); kas gevşemeden çene gevşemez ve laringoskopi görüşü sınırlı kalır. Lab'dan ilaç istasyonu açılabilir.
- **Vaka 2**: spinal ilaç önceden hazırlanmalı; iğne adımında şırınga seçilir (yanlış ilaç engellenir), doz intratekal uygulanır, blok seviyesi
  değerlendirmesi simüle edilen seviyeye göre yapılır (blok henüz yükselmediyse beklenir); tansiyon < 90 ise tedavi gerekir (efedrin/fenilefrin).
- Hasta ağırlığı vaka verisinden gelir (82 kg / 78 kg).
- İlaç dolabı modeli (Medication_Tray_Cabinet) odaya yerleştirildi.

Doğrulama: söz dizimi, formüler tutarlılığı (doz aralığı sıralaması, her tipik dozun şırıngaya sığması) ve ilaç etki zaman eğrisi Python'da sınandı.
Godot'ta çalıştırılmadı.
