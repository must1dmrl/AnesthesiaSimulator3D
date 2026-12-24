# İlaç sistemi (v2.1)

Dosyalar: `Core/DrugData.gd` (formüler), `UI/DrugStation.gd` (ilaç istasyonu), `Patient/PatientPhysiology.gd` (etki motoru).

## Kullanım
1. **İlaç dolabı** (arka sağda) -> "İLAÇ HAZIRLA": ilaç kutusunu seç, şırınga boyutunu seç, hacmi çek. Ekranda çekilen hacim, mg/mcg ve mg/kg karşılığı,
   doz değerlendirmesi (çok düşük / düşük / uygun / yüksek / tehlikeli) görünür. Şırınga etiketlenerek hazır listeye girer.
2. **Hastanın kolundaki damar yolu** -> "İLAÇ UYGULA": hazır şırıngayı seç, hacmi ayarla (parça parça verilebilir), etiketi okudun onay kutusunu işaretle, uygula.
3. Spinal vakada bupivakain spinal şırıngası spinal iğne adımında kullanılır (intratekal). Yanlış ilaç seçilirse işlem durur ve puan kırılır.

## Etki modeli
- Doz-yanıt: tipik doz = 1,0; yarı doz ≈ %62, çeyrek doz ≈ %25, çift doz ≈ %118 etki (doygunluk).
- Zaman eğrisi: başlangıç (onset) -> plato -> üstel azalma. Süreler eğitim için yaklaşık 4–6 kat hızlandırılmıştır.
- Etkiler: uyku, analjezi, nöromüsküler blok, solunum baskılanması, tansiyon (%), kalp hızı (bpm).
  Solunum baskılanması ≥ 0,85 veya nöromüsküler blok ≥ 0,7 olunca hasta apneik olur; etki geçince spontan solunum döner (tüp yoksa).
- Spinal: dozdan hedef duyusal seviye hesaplanır (12,5 mg ≈ T10, 15 mg ≈ T8–T9); ~40 sn'de seviyeye çıkar, seviye yükseldikçe tansiyon düşer.
- Yanlış yol: spinal lokal anestezik IV verilirse veya IV ilaç intratekal verilirse ağır hipotansiyon/hipoventilasyon.
- Tehlikeli dozda (formülerdeki "danger" üstünde) ağır hipotansiyon ve hipoventilasyon.

## Doz ve konsantrasyon kaynakları
Tipik yetişkin ders-kitabı aralıkları (indüksiyon ajanları, opioidler, kas gevşeticiler, vazopresörler, hiperbarik spinal bupivakain):
anestezi eğitim kartları ve ders notlarıyla çapraz kontrol edildi (propofol 1–2,5 mg/kg, etomidat 0,2–0,4 mg/kg, ketamin 1–2 mg/kg,
fentanil 1–3 mcg/kg, rokuronyum 0,6–1,2 mg/kg, süksinilkolin 1–1,5 mg/kg, efedrin 5–10 mg, fenilefrin 50–100 mcg, ondansetron 4 mg,
hiperbarik bupivakain %0,5 ile alt batın/alt ekstremite cerrahisinde 10–15 mg). Kaynaklar birincil kitap değildir.
**Bu değerler eğitim oyunu içindir; bir anestezi uzmanı doğrulamadan klinik amaçla kullanılmamalıdır.**

## Sınırlar
- Seyreltme adımı yok (efedrin, fenilefrin, ketamin hazır seyreltik olarak modellendi).
- Remifentanil yalnızca bolus; infüzyon sonraki sürümde.
- Flakon stoğu sınırsızdır. Hipnotik etki zamanla geçer; idame için sevofluran vardır (docs/VENTILATOR.md).
- Gruplama: aynı gruptan (uyutucu, opioid, kas gevşetici, spinal lokal anestezik...) vaka boyunca tek ilaç seçilir; vazopresörlerde uygulandıktan sonra ilaç değiştirilebilir.
