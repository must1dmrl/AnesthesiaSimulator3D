# v2.3.1 - Donma düzeltmeleri (ilaç istasyonu)

İlaç dolabı açılırken oyun takılıyordu. Tek bir kesin neden bulunamadı (Godot burada çalıştırılamadı); olası üç neden birlikte giderildi:
1. **Arayüz inşası:** İlaç istasyonu ve ventilatör paneli, ağaca bağlandıktan sonra parça parça kuruluyordu; her eklemede yerleşim yeniden hesaplanıyordu.
   Artık tüm alt ağaç önce kurulup en son tek seferde bağlanıyor.
2. **İlk açılış gecikmesi:** İki büyük panel, sahne başladıktan hemen sonra (2 kare sonra) bir kere hazırlanıyor; açınca anında görünür.
   Hazırlık süreleri Çıktı penceresine yazılır: "[İlaç istasyonu] arayüz kuruldu: N ms", "[Oyun] ilaç istasyonu hazır: N ms".
3. **Sürekli çizim yükü:** Monitör ve ventilatör ekranları (SubViewport) her karede çiziliyordu; artık saniyede yaklaşık 12 kez çiziliyor.
   Ses üretimi de 11 kHz'e indirildi (açılışta daha az iş).

Ayrıca: grup başlığı etiketleri tek satır yapıldı, bazı özel karakterler ("KAPAT ✕", eksi işareti) sade karakterlerle değiştirildi.

Hâlâ donarsa: Godot'ta alttaki "Hata Ayıklayıcı" (Debugger) sekmesine bak; çalışma zamanı hatasında oyun orada durur ve kırmızı bir mesaj yazar.
Bu mesajın ekran görüntüsü kesin nedeni gösterir.
