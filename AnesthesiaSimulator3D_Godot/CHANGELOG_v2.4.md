# v2.4.0 - Ameliyat öncesi değerlendirme ve ekipman kontrolü

**Yeni panel** (UI/PreopPanel.gd): hasta dosyasındaki "ÖN DEĞERLENDİRME / EKİPMAN KONTROLÜ" düğmesinden açılır. Veri Core/CaseData.gd içindeki "preop" bölümünden gelir.

## Hava yolu değerlendirmesi (6 bulgu)
Mallampati (ağız içi çizim, sınıf I-IV), ağız açıklığı (cetvelli diş çizimi), tiromental mesafe (cetvelli yan görünüm), boyun ekstansiyonu (açılı çizim),
diş yapısı ve genel zor havayolu riski. Her bulguyu çizimden okuyup seçeneklerden seçersin. Yanlış cevap sayılır; ikinci yanlışta ipucu açıklaması gösterilir.
Vaka 1: Mallampati II, ağız 4 cm, TMD 6,5 cm. Vaka 2: Mallampati I, ağız 5 cm, TMD 7 cm.

## Ekipman kontrolü
Vaka 1: oksijen, devre sızıntı testi, balon-maske, aspirasyon, laringoskop ışığı (ARIZALI: yedek blade ile değiştirilmeli), ETT ve kaf, monitör, acil ilaçlar.
Vaka 2: oksijen/maske, aspirasyon, spinal set (ARIZALI: son kullanma tarihi geçmiş, yenisi açılmalı), antiseptik ve steril eldiven, monitör, acil ilaçlar.
Arızalı kalem kontrol edilince arıza gösterilir; "DEĞİŞTİR / DÜZELT" ile giderilir.

## Akış
- Vaka 1 ve Vaka 2'nin ilk aşaması (preoperatif değerlendirme) artık ön değerlendirme ve ekipman kontrolünün tamamlanmasını da ister.
- Hasta dosyasının "şu anki durum" bölümünde ilerleme (x/6, y/n) görünür. Panel oyun açılırken önceden hazırlanır (anında açılır).
- Ses geri bildirimi (doğru, yanlış, kontrol); tüm değişen metinler sabit boyutlu kutularda (yerleşim kayması yok).

Doğrulama: söz dizimi, veri tutarlılığı (seçenek indeksleri, değerler/cevaplar) Python'da sınandı. Godot'ta çalıştırılmadı.
