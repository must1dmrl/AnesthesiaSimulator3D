# v1.6.0 - Gerçekçilik geçişi (anatomi, hareket, fizik)

## Kök neden düzeltmeleri
- Aletler (laringoskop/tüp) `draw_set_transform` ile çiziliyordu; bu çağrı letter-box ölçek/kaydırmasını ezdiği için
  aletler anatomiyle hizalanmıyordu. Artık tüm noktalar açıkça dünya koordinatına çevriliyor.
- Eski sürümde blade ucunu vallekulaya oturtup aynı anda kaldırma açısını sağlamak, el konumu sınırları yüzünden
  fiilen imkânsızdı. Mekanik baştan kuruldu.

## 2D hava yolu mini oyunu (Simulation/AirwayTrainingLab.gd)
- Tek tutarlı sagittal kesit: sert/yumuşak damak, dil, vallekula, epiglot, hiyoid, larinks, trakea, arkada özofagus, omurga.
- Laringoskop: blade dili ezer (doku yer değiştirir), damağa giremez, üst dişe temas -15 puan.
  Kaldırma ayrı bir hareket (yukarı sürükle / KALDIR); epiglot yalnızca uç vallekulada oturuyken kalkar.
  Cormack-Lehane görüş derecesi canlı gösterilir; sniffing pozisyonu verilmezse görüş sınırlı kalır.
- Tüp: ucu yalnızca hava boşluklarında ilerler, gövde ucun izlediği yolu takip eder (doku içinden geçmez),
  epiglot kapalıyken larinkse girilemez, özofagusa körlemesine girilebilir. Derinlik (cm) canlı gösterilir.
- Akış: Hazırlık (preoksijenasyon / pozisyon / indüksiyon) -> Laringoskopi -> Tüp -> Doğrulama (kaf, ventilasyon, EtCO2).
  Özofagal entübasyon doğrulamada yakalanır (EtCO2 yok), tüp çıkarılıp yeniden denenir.
- Laringoskopik görüş penceresi ve kapnografi dalga formu eklendi. Yan panel butonları taşmıyor.

## Fizyoloji
- Apne/preoksijenasyon/ventilasyon modları: SpO2 rezerv süresinden sonra düşer, maske veya doğru tüp ile toparlanır,
  özofagal tüpte toparlanma yok; EtCO2 ve HR buna göre değişir (süreler eğitim için hızlandırılmıştır).

## 3D sahne (Main.gd)
- Monitör artık canlı: HR, SpO2, NIBP, EtCO2 etiketleri güncellenir, EKG ve kapnografi animasyonludur, yazılar üst üste binmez.
- Anestezi cihazının ekran/akış ölçerleri oyuncu tarafına (+z) alındı; çalışma ekranındaki beyaz dikdörtgen sorunu giderildi.
- Elde tutulan endotrakeal tüp dik çubuk yerine eğri tüp olarak görünür.
- Hastaya boyun, yastık, burun, omuz eklendi; solunum hareketi solunum hızını izler; başarılı entübasyonda tüp hastada görünür.

Not: Bu ortamda Godot çalıştırılamadı; geometri ve mekanik sayısal olarak Python'da doğrulandı, GDScript derlemesi test edilemedi.
E�itim amaçlı stilize oyundur, klinik rehber değildir.
