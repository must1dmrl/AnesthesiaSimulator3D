# v1.10.0 - Senaryo aşama kilidi ve hasta dosyası

## Sağ alttaki senaryo butonu artık bir sonraki aşamaya geçmek için koşul arar
1. Preoperatif değerlendirme -> hasta kontrol listesi 3/3 ve hasta dosyasını okumak
2. Spinal anestezi -> buton önce BLOK DEĞERLENDİRMESİ açar (soğuk testi L1, hedef T10, blok yetersiz); kaydedince "genel anesteziye geçmeye karar ver"
3. Genel anesteziye geçiş -> laringoskop ve endotrakeal tüpü arabadan envantere almak
4. Hava yolu yönetimi -> hastayı entübe etmek (2D mini oyunu başarıyla bitirmek)
5. İntraoperatif takip -> hasta monitörünü incelemek
6. Operasyon sonu -> vaka özeti (ana menüye dön / yeniden başlat)
Eksikler aşama metninde "▸ Gerekli: ..." satırı olarak ve butona basınca üst bilgi satırında gösterilir.

## Entübasyon kilidi
2D entübasyon eğitimi, aşama "Hava yolu yönetimi"ne gelmeden açılmaz (buton kilitli ve nedenini yazar).

## Hasta dosyası
Mayo standının üstünde bir kağıt (pano) var. Tıklayınca vaka bilgileri oyun içinde yeniden açılır; üstte mevcut durum
(kontrol listesi, blok, hava yolu) görünür. Dosya açılınca ilk aşamanın "dosyayı oku" koşulu da sağlanır.

## Diğer
- Vakayı yeniden başlat tüm ilerleme bayraklarını, envanteri ve hastadaki tüpü sıfırlar.
- Dosya açıkken hareket ve bakış girdileri engellenir.

Doğrulama: söz dizimi ve parantez dengesi. Godot'ta çalıştırılmadı.
