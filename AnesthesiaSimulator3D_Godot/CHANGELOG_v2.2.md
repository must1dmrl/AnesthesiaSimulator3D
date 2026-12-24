# v2.2.0 - Düzeltmeler, ilaç gruplama, ventilatör ve idame

## Düzeltmeler
- **Entübasyona geçilemiyor / ekran donuyor:** İlaç istasyonu z_index 45 ile açılıyordu, ekipman ekranı ise 100. Entübasyon mini oyunundan istasyonu açınca
  arkada kalıyor, görünmüyor ve hiçbir şey olmuyordu (bu yüzden "donma" gibi görünüyordu). İstasyon artık 300 ile en üstte açılır.
- İndüksiyon kontrolü anlık etkiye bağlıydı ve etki hızla geçtiği için engelleyebiliyordu. Artık uyku >= %30 ve kas gevşemesi >= %60 yeterli;
  eksikse yüzdeleri gösteren açık bir mesaj verir (istasyonu kendiliğinden açmaz, lab'daki düğmeden açılır). Uyutucu ajanların etki süresi uzatıldı.
- Kaydırıcı değeri, şırınga boyutu değişince beklenmedik şekilde değişiyordu; sinyaller kilitlenerek düzeltildi. Metin kutularına en az genişlik verildi.

## İlaç gruplama
- İlaç kutuları gruplara ayrıldı: uyutucu ajanlar, opioidler, kas gevşeticiler, vazopresörler, antikolinerjik, antiemetik, spinal lokal anestezik.
- Her grupta vaka boyunca tek ilaç seçilir (ikinci bir uyutucu seçilemez, düğmeler "bu grupta seçili: ..." diyerek kapanır). Hazır şırıngayı atarsan
  seçim serbest kalır; ilaç uygulandıktan sonra seçim kilitlenir (vazopresörler hariç). Seçilen ilaçlar üstte özetlenir.

## Yeni: ventilatör ve idame (UI/VentilatorPanel.gd)
- Anestezi cihazının ekranına tıklayınca panel: devre bağlantısı, ventilatör açma, Vt/RR/PEEP/FiO₂, taze gaz akışı, sevofluran vaporizörü.
- Fizyoloji: dakika ventilasyonu EtCO₂'yu belirler, basınçlar hesaplanır, sevofluran MAC'e göre uyku derinliği/tansiyon/solunum etkiler,
  derinlik göstergesi ve farkındalık riski uyarısı. Detay: docs/VENTILATOR.md.
- Tüp yerleştikten sonra yalnızca ~45 sn elle ventilasyon vardır; devre bağlanıp ventilatör başlatılmazsa SpO₂ düşmeye başlar.
- Vaka 1 aşama kilitleri: hava yolu aşamasında devre+ventilatör; intraoperatif aşamada idame (uyku etkisi >= 0,5).
- Anestezi cihazı ekranı ve körük gerçek ayarları (Vt, RR, PEEP, Ppeak, FiO₂, sevofluran) gösterir.

Doğrulama: söz dizimi; ventilasyon/EtCO₂/basınç ve sevofluran yıkama-yıkanma sayıları Python'da sınandı. Godot'ta çalıştırılmadı.
