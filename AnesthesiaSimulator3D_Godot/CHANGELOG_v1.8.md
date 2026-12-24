# v1.8.0 - Kalan modellerin entegrasyonu ve monitör düzeltmesi

- Monitör: stand ile ekran gövdesi arasındaki boşluk kapatıldı (bağlantı parçası eklendi).
- 24 yeni model işlendi ve Assets/Models'e eklendi (içi dışına dönük parçalar düzeltildi, normaller hesaplandı, statik parçalar birleştirildi).
- Odaya yerleşenler: ameliyat masası, çift ameliyat lambası, ilaç/malzeme arabası, laringoskop ve endotrakeal tüp (arabanın üstünde),
  serum askısı, Mayo standı, aspiratör, oksijen tüpü, duvar gaz paneli.
- Elde tutulan laringoskop/tüp ve çalışma alanı önizlemeleri artık yeni modelleri kullanır.
- Hasta masaya göre yeniden hizalandı (masa ölçeği 1.3, pad üstü y=1.222); eski ilkel modeller yedek olarak kalır.
- Kaydedilen ama henüz sahneye bağlanmayan modeller: BVM, devre, maske, EKG, SpO2, NIBP, kanül, tüp sabitleme, örtü, flakon, ampul, şırınga, ilaç tepsisi, oda kabuğu.

Doğrulama: Python (üçgen sayısı korunumu, sınırlar, yön, bağlantı zinciri). Godot'ta açılıp görsel olarak kontrol edilmedi.
Bilinen sınırlama: eski çarpışma/etkileşim kutuları (masa 3,8 m) yeni masadan büyük; görünmez engel olarak kalır.
