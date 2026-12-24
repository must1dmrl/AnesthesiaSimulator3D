# v1.9.1 - Düzeltmeler

- **Aletler alınamıyor / masalardan geçiliyor:** Model sınırlarını hesaplayan fonksiyon yalnızca modelin doğrudan çocuklarına bakıyordu;
  içe aktarılan sahnede ek bir katman varsa sınır boş çıkıp çarpışma kutusu ve tıklama alanı hiç oluşmuyordu. Artık tüm alt meshler taranır,
  sınır yine boşsa uyarı yazılır ve yedek kutu kullanılır.
- **Tıklama önceliği:** Arabanın tıklama alanı aletlerinkini örtüyordu. Araba alanı tepsinin altına kırpıldı; laringoskop ve tüp için
  büyütülmüş, birbirinden ayrı dokunma kutuları eklendi (tüp x=-1.90'a kaydırıldı).
- **Yüzen parçalar:** Hasta eli, cihaz portları/tutamakları, ameliyat lambası, Mayo standı, aspiratör ve araba kulpları bağlandı
  (bkz. Assets/Models/README_MODELS.md).
- **Geliştirici aracı:** Ayarlar > "çarpışma kutularını göster" (veya oyunda F9). Mavi kutu katı çarpışma, turuncu kutu tıklama alanıdır.
  Ekran görüntüsüyle hata bildirmek için kullanılır.

Bilinen: Godot bu ortamda çalıştırılamadı. Nedenler kodda/model ölçümlerinde bulundu, çalışma zamanında doğrulanmadı.
Sırada (v1.10): senaryo aşama kilidi (spinal -> blok yetersiz -> entübasyon) ve hasta dosyası.
