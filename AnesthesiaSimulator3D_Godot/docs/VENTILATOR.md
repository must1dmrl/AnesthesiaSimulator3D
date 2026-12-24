# Ventilatör ve idame (v2.2)

Dosyalar: `UI/VentilatorPanel.gd`, `Patient/PatientPhysiology.gd` (ventilatör ve sevofluran modeli), `Simulation/MonitorScreen.gd` (canlı ekran).

## Kullanım
Anestezi cihazının ekranına (ventilatör ekranı) tıkla -> panel açılır.
- **Devre**: solunum devresi hastanın tüpüne bağlı mı. Hava yolu güvende değilse (trakeal tüp yoksa) etkisizdir.
- **Ventilatör**: açık/kapalı (hacim kontrollü). Tüp takıldıktan sonra yalnızca ~45 sn ambu ile ventile edilir, sonra makine devralmalıdır.
- **Vt, solunum sayısı, PEEP, FiO₂**: kaydırıcılar. Vt, ideal vücut ağırlığına göre mL/kg olarak gösterilir.
- **Taze gaz akışı ve sevofluran vaporizörü**: ajan yalnızca devre bağlı ve ventilatör açıkken hastaya ulaşır.

## Model (eğitim için sadeleştirilmiş, zaman hızlandırılmış)
- Dakika ventilasyonu = Vt x solunum sayısı. EtCO₂ ≈ 36 x 5,5 / dakika ventilasyonu (12–85 mmHg).
- Tepe basınç ≈ PEEP + Vt/50 + 4; plato basıncı ≈ PEEP + Vt/50. SpO₂, FiO₂ >= 0,35 ve dakika ventilasyonu >= 3 L/dk ise 100'e çıkar.
- Sevofluran (MAC 2,0 %): vaporizör ayarına doğru yaklaşır, zaman sabiti taze gaz akışıyla kısalır; ajan kesilince yıkanır.
  Her 1 MAC: uyku etkisi ~1,1, tansiyon -%14, kalp hızı -4 bpm, solunum baskılanması ~0,5.
- Derinlik göstergesi (BIS benzeri) = 98 - 52 x toplam uyku etkisi. Hasta felçli (kas gevşemesi >= %50) iken toplam uyku etkisi < 0,35 olursa
  12 sn sonra farkındalık riski uyarısı çıkar.

## Vaka akışı (Vaka 1)
- Hava yolu aşamasından çıkmak için: tüp yerleşmiş ve devre bağlı + ventilatör açık olmalı.
- İntraoperatif takip aşaması için toplam uyku etkisi >= 0,5 olmalı (sevofluran idamesi) ve monitör incelenmeli.
- Vaka özetinde farkındalık riski olayları sayılır.

## Sınırlar
Hacim kontrollü mod tek moddur; basınç kontrollü mod, mekanik hata (kaçak, tıkanma), CO₂ absorber tükenmesi sonraki sürümde.
Hasta ağırlığı ve boyu vaka verisinden gelir. Sayılar eğitim amaçlıdır; klinik doğrulaması yapılmamıştır.
