# Assets/Models

| Dosya | Kaynak | Üçgen | Mesh | Not |
|---|---|---|---|---|
| Patient_AdultMale_opt.glb | Anesthesia_Patient_AdultMale_v2_Optimized.glb | 65.312 | 51 (80) | Tongue_MOVABLE, Mandible_MOVABLE, Thorax_BREATHING_PART ayrı |
| Anesthesia_Workstation_opt.glb | Anesthesia_Workstation_v1.glb | 49.964 | 55 (356) | Display_Black_Panel ekran hedefi; körük/flowmetre/çekmeceler ayrı |
| Patient_Monitor_opt.glb | Patient_Monitor_v1.glb | 1.264 | 9 (36) | Monitor_Display_Flat_Surface ekran hedefi (UV'li) |

Parantez içi: orijinal mesh sayısı. Dosyalar `tools/optimize_glb.py` ile üretilmiştir
(statik parçaları birleştirir, normal hesaplar, ekran yüzeylerine UV ekler, tabanı y=0'a oturtur).
Orijinal dosyaları yeniden işlemek için:

    python3 tools/optimize_glb.py in.glb out.glb --profile patient|workstation|monitor

## Ölçek ve yönelim (Main.gd sabitleri)
- Oda stilize/büyük ölçekli; modeller gerçek metre ölçeğinde. `PATIENT_MODEL_SCALE`, `WORKSTATION_MODEL_SCALE` (1.4),
  `MONITOR_MODEL_SCALE` (3.0) ile ayarlanır.
- Model önü -Z; oyuncu +Z'de durduğu için cihaz ve monitör Y ekseninde 180° çevrilir. Hasta başı -X yönünde yatar.
- GLB bulunamazsa oyun eski ilkel modellere geri döner.

## Bilinen model sorunları (ChatGPT'ye geri bildirim)
- Hasta oranları insana göre bozuk: toplam boy 2,76 m; gövde ve boyun uzun, bacaklar kısa kalıyor (baş 0,29 m geniş).
  Hasta dokusuz düz renk materyal; yüz/ağız çok basit.
- Hastada trakea, larinks, epiglot, özofagus modeli yok (sadece ağız boşluğu ve dil). 3D laringoskopi için ayrı hava yolu modeli gerekir.
- Hiçbir modelde doku (texture) yok; yalnızca düz PBR renk değerleri var, bu yüzden "fotogerçekçi" görünmez.

## Lisans
Üç dosyanın README'sine göre: "original procedural geometry created for this project; no third-party assets."


## Ek model paketi (v1.8)
| Dosya | Üçgen | Mesh (ham→işlenmiş) | Kullanım |
|---|---|---|---|
| Laryngoscope_Macintosh_opt.glb | 6444 | 25 → 9 | Trolley üstünde, elde (viewmodel), çalışma ekranı |
| Endotracheal_Tube_Cuffed_opt.glb | 3744 | 18 → 9 | Trolley üstünde, elde, çalışma ekranı |
| Operating_Table_opt.glb | 848 | 18 → 9 | Odada (hasta altında) |
| Double_Operating_Light_opt.glb | 25964 | 46 → 5 | Tavanda |
| Operating_Room_Shell_opt.glb | 240 | 13 → 13 | Henüz kullanılmıyor (oda yeniden kurulacak) |
| Medication_Trolley_opt.glb | 1160 | 16 → 11 | Odada |
| Mayo_Stand_opt.glb | 1340 | 16 → 6 | Odada (dekor) |
| IV_Stand_Bag_opt.glb | 6700 | 16 → 8 | Odada |
| Suction_Device_opt.glb | 1316 | 11 → 11 | Odada (dekor) |
| Wall_Gas_Outlets_opt.glb | 2652 | 14 → 14 | Sol duvarda |
| Oxygen_Cylinder_opt.glb | 6488 | 13 → 10 | Odada (dekor) |
| BVM_Ambu_Bag_Mask_opt.glb | 21184 | 9 → 9 | Kaydedildi, sonraki özellik için (ilaç/hasta bağlantıları) |
| Breathing_Circuit_Y_Piece_opt.glb | 9336 | 37 → 9 | Kaydedildi, sonraki özellik için (ilaç/hasta bağlantıları) |
| Anesthesia_Face_Mask_opt.glb | 11264 | 7 → 6 | Kaydedildi, sonraki özellik için (ilaç/hasta bağlantıları) |
| ECG_Electrodes_Cables_opt.glb | 4464 | 9 → 3 | Kaydedildi, sonraki özellik için (ilaç/hasta bağlantıları) |
| SpO2_Finger_Probe_opt.glb | 756 | 6 → 6 | Kaydedildi, sonraki özellik için (ilaç/hasta bağlantıları) |
| NIBP_Cuff_Hose_opt.glb | 536 | 28 → 5 | Kaydedildi, sonraki özellik için (ilaç/hasta bağlantıları) |
| IV_Cannula_Extension_3Way_opt.glb | 2048 | 10 → 10 | Kaydedildi, sonraki özellik için (ilaç/hasta bağlantıları) |
| Endotracheal_Tube_Fixation_opt.glb | 328 | 8 → 8 | Kaydedildi, sonraki özellik için (ilaç/hasta bağlantıları) |
| Patient_Drape_Surgical_Gown_opt.glb | 276 | 9 → 9 | Kaydedildi, sonraki özellik için (ilaç/hasta bağlantıları) |
| Medication_Vial_opt.glb | 1868 | 6 → 6 | Kaydedildi, sonraki özellik için (ilaç/hasta bağlantıları) |
| Medication_Ampoule_opt.glb | 3148 | 6 → 6 | Kaydedildi, sonraki özellik için (ilaç/hasta bağlantıları) |
| Syringe_10mL_Scalable_opt.glb | 1060 | 25 → 10 | Kaydedildi, sonraki özellik için (ilaç/hasta bağlantıları) |
| Medication_Tray_Cabinet_opt.glb | 444 | 16 → 8 | Kaydedildi, sonraki özellik için (ilaç/hasta bağlantıları) |

### Ölçek düzeltmeleri (modeller gerçek boyutun yaklaşık 2 katıydı)
- Laringoskop: tümü 0,5 ölçekle küçültüldü (sap 0,29 → 0,145 m, blade ~0,125 m, sap çapı ~3 cm).
- Endotrakeal tüp: boyu yarıya indirildi (0,65 → 0,32 m, kaf 10 → 5 cm). Üzerindeki cm işaretleri 5 cm aralıklıydı ve cm-doğru değil;
  yeniden istenmeli (her 1 cm'de işaret, 5 cm'de uzun işaret).

### İşleme notları
- Silindirik parçaların bir kısmı içi dışına dönük (ters sarım) geliyordu: laringoskop 13, tüp 12, devre 30, gaz paneli 3, ampul 1 parça düzeltildi.
- Monitör: stand soketi ile arka montaj plakası arasındaki 4,3 cm boşluk `Monitor_Stand_Neck` bağlantı parçasıyla kapatıldı.

## v1.9.1: yüzen parçaların bağlanması
Ham modellerde birbirine değmeyen parça grupları vardı. `tools/optimize_glb.py` artık bu grupları küçük destek/ayak parçalarıyla ana gövdeye bağlar
(`components_before → components_after`):
- Hasta: sol el ve SpO₂ probu önkola 2 cm bağlanmıyordu → bileği kapatan parça eklendi.
- Anestezi cihazı: solunum portları ve üst tutamaklar ayrıktı → bağlandı; 8 dekoratif ön vida (gövdenin 3 cm önünde havada) kaldırıldı.
- Ameliyat lambası: yalnız sağ kol vardı, sol baş taşınmıyordu → sol kol aynalandı, başlıklar yoklarla bağlandı.
- Mayo standı: tepsi sütunun 9 cm üstünde havadaydı → bağlandı. Aspiratör: gövde ve kanister arası 8,5 cm → bağlandı. Arabanın çekmece kulpları → bağlandı.
