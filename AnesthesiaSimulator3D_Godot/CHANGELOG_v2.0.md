# v2.0.0 - Spinal anestezi modu (iskelet) ve düzeltmeler

## Düzeltmeler
- **Cihazın önünde havada duran çubuklar ve tüpler:** eski ilkel modelin aynı adı taşıyan kopyaları (Godot ikinci ve sonraki
  kopyaları yeniden adlandırıyor) gizlenmemişti. Düğümlere kalıcı bir "base_name" etiketi eklendi; gizleme bu etikete göre yapılır.
- **Hasta masada yüksekte duruyordu:** modelin sırtı en alçak noktasından (leğen) 5 cm yukarıdaydı, baş ise yastığın 8 cm üstündeydi.
  Hasta 5 cm indirildi (sırt ve baş artık pedle ve yastıkla temas eder).
- **Hasta dosyası yazısı** kağıda sığacak boyuta küçültüldü.

## Yeni oyun modu: Vaka 002 - Spinal anestezi uygulaması
- Ana menüde Vaka 002 seçilebilir (tanıtım ekranı, hasta ve laboratuvar verileri Core/CaseData.gd içinde).
- Aşamalar: preoperatif değerlendirme -> spinal anestezi uygulaması -> blok takibi -> operasyon sonu; aşama kilitleri ve hasta dosyası vaka 1 ile aynı sistemi kullanır.
- Hasta ekranındaki buton bu vakada "Spinal anestezi uygulamasını başlat" olur (kilitli: önce preoperatif değerlendirme).

### 2D spinal uygulama (Simulation/SpinalLab.gd)
1. **Pozisyon:** oturt ve öne eğ. Eğilince omurlar arası aralık açılır (fleksiyonsuz aralık dardır).
2. **Seviye seçimi:** T8-L5 ve S1 şeffaf, etiketli omurlar; iliak krest (Tuffier) hattı ≈ L4. L3-L4 ve L4-L5 uygun, L2-L3 riskli, daha yukarısı omurilik düzeyi (puan kırılır).
3. **Antisepsi (batikon):** cilt üzerinde merkezden dışa boyama (%90 kapsama), sonra antiseptiğin kuruması beklenir.
4. **İğne:** sagittal kesitte iğne giriş noktası ve sefalad açı ayarlanır, basılı tutularak ilerletilir.
   Dirençli katmanlar: cilt, deri altı, supraspinöz bağ, interspinöz bağ, ligamentum flavum (sert), epidural boşluk (direnç kaybı), dura ("pop"), subaraknoid boşluk.
   Spinöz çıkıntılara çarpınca ilerleme durur (kemik teması, puan kırılır). Açı iğne derindeyken kilitlidir (geri çekmek gerekir).
   Mandren çıkarılınca iğne subaraknoid boşluktaysa BOS damlar. Titreşim geri bildirimi (Android).
5. **İlaç uygulama (yer tutucu):** şırınga tak, aspirasyon, uygula; ilaç hazırlama sistemi sonraki sürümde bağlanacak.

Geometri Python'da sayısal olarak sınandı (doğru açıyla katmanlar sırayla geçilir, 0° açıyla interspinöz bağda kemiğe çarpılır).

## Henüz yok (sonraki adımlar)
- Oturur, öne eğik hasta 3D modeli ve spinal iğne/antisepsi seti modelleri (sen hazırlayınca giydirilecek).
- İlaç hazırlama ve doz sistemi, blok seviyesinin fizyolojiye etkisi (hipotansiyon).
Doğrulama: söz dizimi ve geometri; Godot'ta çalıştırılmadı.
