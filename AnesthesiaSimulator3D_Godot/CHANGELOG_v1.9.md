# v1.9.0 - Ana menü ve vaka tanıtımı

Oyun artık doğrudan ameliyathanede değil, ana menüde (MainMenu.tscn) açılır.

## Ana menü (UI/MainMenu.gd)
- Başlık: ANESTEZİ SİMÜLATÖRÜ 3D, altında "by Mustafa Demirel".
- Arka plan: yavaş dönen sinematik kamera; ameliyat masası, çift ameliyat lambası, anestezi cihazı (ventilatör ekranı canlı) ve
  hasta monitörü (EKG, pleth, kapnografi canlı) 3D modellerle kurulu; karanlık ameliyathane aydınlatması, vinyet.
- Butonlar: YENİ VAKA, VAKALAR, EĞİTİM MODU (GELİŞTİRME AŞAMASINDA; devre dışı ve açıkça işaretli), AYARLAR, OYUNDAN ÇIK.
- Dokunmatik için büyük butonlar (62 px), kademeli giriş animasyonu, geçişlerde solma efektleri.

## Vakalar
- Vaka 001 seçilebilir; Vaka 002/003 "GELİŞTİRME AŞAMASINDA" kartı olarak görünür (tıklanamaz).

## Vaka tanıtım ekranı
- Hasta, operasyon ve anestezi planı, hava yolu değerlendirmesi, laboratuvar, öğrenme hedefleri ve vaka akışı.
- Veriler Core/CaseData.gd içinde (kurgusal eğitim verisi, ilaç dozu yok). Ameliyat öncesi değerlendirme ekranında yeniden kullanılacak.
- "AMELİYATHANEYE GEÇ" yükleme ekranıyla Main.tscn'i açar.

## Ayarlar (Core/GameSettings.gd, user://settings.cfg)
- Ana ses seviyesi (ses efektleri sonraki sürümde; ayar şimdiden kaydedilir), grafik kalitesi (3D kenar yumuşatma ve canlı ekran çözünürlüğü),
  dokunmatik bakış hassasiyeti (oyunda uygulanır), varsayılana dön. Oyun sahnesi ayarları açılışta uygular.

## Oyun içi
- HUD'a MENÜ butonu eklendi (iki dokunuşla onay; yanlışlıkla çıkışı önler). Başlık Türkçeleştirildi.
- Proje adı ve stretch ayarı (aspect=expand) güncellendi.

Doğrulama: söz dizimi ve parantez dengesi kontrol edildi. Godot bu ortamda çalıştırılamadı; menünün görünümü ve yerleşimi
Godot'ta gözle kontrol edilmeli.
