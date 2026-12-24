# v2.3.2 - İlaç uygulama aşamasındaki takılma

**Olası neden:** Hacim kaydırıcısının yanındaki metin kutuları (uygulanacak miktar, doz değerlendirmesi, ventilatör değerleri) sarılan (autowrap) etiketlerdi.
Kaydırıcı sürüklenirken metin her değerde farklı sayıda satıra sarılınca panelin yüksekliği değişiyor, kaydırıcı parmağın altından kayıyor ve değer yeniden
değişiyordu (kendini besleyen yerleşim döngüsü: ekran kilitlenmiş gibi görünür).

**Düzeltme:** Değişen tüm metinler artık sabit boyutlu bir kutunun içinde (Control, clip_contents). Yükseklikleri sürükleme sırasında değişemez.
Uygulanan yerler: ilaç istasyonu (çekilen doz, doz değerlendirmesi, ilaç kartı, uygulama özeti, alt bilgi satırı, üst satırlar) ve ventilatör paneli
(kaydırıcı değer etiketleri, okuma alanı, uyarılar).

Not: Godot burada çalıştırılamadı; nedenin bu olduğu kod incelemesiyle çıkarıldı. Hâlâ donarsa Godot'taki "Hata Ayıklayıcı" sekmesinde kırmızı bir hata
mesajı olup olmadığına bak (çalışma zamanı hatasında oyun orada durur) ve ekran görüntüsünü gönder.
