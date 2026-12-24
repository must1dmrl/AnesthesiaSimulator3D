extends RefCounted

# Teaching formulary used by the drug station and the physiology model.
#
# * Concentrations are the usual ready-to-use concentrations (diluted syringes where that is common practice).
# * Dose ranges are typical ADULT ranges taken from anaesthesia teaching material (induction agents, neuromuscular
#   blockers, vasopressors, hyperbaric spinal bupivacaine for lower-abdominal / lower-limb surgery). They are
#   teaching values for this game, not clinical recommendations. Have an anaesthesiologist verify them before the
#   game is used for anything but fictional training.
# * Time constants (onset, duration) are accelerated for gameplay (roughly 4-6x faster than real life).
#
# amount unit: "mg" or "mcg" (per drug).  dose_mode: "per_kg" (range per kg) or "fixed" (range per dose).
#   ref  = typical dose used as 1.0 in the dose-response model, min/max = usual range, danger = clearly unsafe above.
#   hyp / analg / nmb / resp = effects at ref dose (0..1), sbp_pct = % change of systolic pressure, hr_add = bpm change.

const DRUGS := {
    "propofol": {
        "name": "Propofol %1", "short": "Propofol", "class": "İndüksiyon ajanı",
        "unit": "mg", "conc": 10.0, "vial_ml": 20.0, "conc_text": "10 mg/mL",
        "dose_mode": "per_kg", "ref": 2.0, "min": 1.0, "max": 2.5, "danger": 3.5, "dose_unit": "mg/kg",
        "hyp": 1.0, "analg": 0.0, "nmb": 0.0, "resp": 0.9, "sbp_pct": -22.0, "hr_add": -6.0,
        "onset": 12.0, "duration": 240.0,
        "note": "Hipotansiyon ve apne yapar; yaşlıda ve kararsız hastada doz azaltılır."
    },
    "etomidate": {
        "name": "Etomidat 2 mg/mL", "short": "Etomidat", "class": "İndüksiyon ajanı",
        "unit": "mg", "conc": 2.0, "vial_ml": 10.0, "conc_text": "2 mg/mL",
        "dose_mode": "per_kg", "ref": 0.3, "min": 0.2, "max": 0.4, "danger": 0.6, "dose_unit": "mg/kg",
        "hyp": 1.0, "analg": 0.0, "nmb": 0.0, "resp": 0.35, "sbp_pct": -4.0, "hr_add": 0.0,
        "onset": 10.0, "duration": 200.0,
        "note": "Hemodinamik olarak stabil; geçici adrenal baskılanma yapabilir."
    },
    "ketamine": {
        "name": "Ketamin 10 mg/mL", "short": "Ketamin", "class": "İndüksiyon ajanı",
        "unit": "mg", "conc": 10.0, "vial_ml": 5.0, "conc_text": "10 mg/mL (seyreltilmiş)",
        "dose_mode": "per_kg", "ref": 1.5, "min": 1.0, "max": 2.0, "danger": 4.0, "dose_unit": "mg/kg",
        "hyp": 1.0, "analg": 0.6, "nmb": 0.0, "resp": 0.1, "sbp_pct": 15.0, "hr_add": 14.0,
        "onset": 12.0, "duration": 220.0,
        "note": "Disosiyatif; kan basıncını ve kalp hızını artırır."
    },
    "fentanyl": {
        "name": "Fentanil 50 mcg/mL", "short": "Fentanil", "class": "Opioid",
        "unit": "mcg", "conc": 50.0, "vial_ml": 5.0, "conc_text": "50 mcg/mL",
        "dose_mode": "per_kg", "ref": 1.5, "min": 1.0, "max": 3.0, "danger": 7.0, "dose_unit": "mcg/kg",
        "hyp": 0.0, "analg": 1.0, "nmb": 0.0, "resp": 0.6, "sbp_pct": -6.0, "hr_add": -8.0,
        "onset": 20.0, "duration": 200.0,
        "note": "Solunum depresyonu yapar; bradikardi ve hafif hipotansiyon olabilir."
    },
    "remifentanil": {
        "name": "Remifentanil 50 mcg/mL", "short": "Remifentanil", "class": "Opioid",
        "unit": "mcg", "conc": 50.0, "vial_ml": 20.0, "conc_text": "50 mcg/mL (1 mg / 20 mL)",
        "dose_mode": "per_kg", "ref": 0.75, "min": 0.5, "max": 1.0, "danger": 2.0, "dose_unit": "mcg/kg",
        "hyp": 0.0, "analg": 1.0, "nmb": 0.0, "resp": 0.8, "sbp_pct": -12.0, "hr_add": -12.0,
        "onset": 10.0, "duration": 45.0,
        "note": "Bolus olarak modellendi (infüzyon sonraki sürümde); çok kısa etkili, belirgin bradikardi yapabilir."
    },
    "rocuronium": {
        "name": "Rokuronyum 10 mg/mL", "short": "Rokuronyum", "class": "Kas gevşetici",
        "unit": "mg", "conc": 10.0, "vial_ml": 5.0, "conc_text": "10 mg/mL",
        "dose_mode": "per_kg", "ref": 0.6, "min": 0.6, "max": 1.2, "danger": 2.0, "dose_unit": "mg/kg",
        "hyp": 0.0, "analg": 0.0, "nmb": 1.0, "resp": 0.0, "sbp_pct": 0.0, "hr_add": 0.0,
        "onset": 25.0, "duration": 360.0,
        "note": "Nondepolarizan blokör; hastanın solunumu durur, ventilasyon gerekir."
    },
    "succinylcholine": {
        "name": "Süksinilkolin 20 mg/mL", "short": "Süksinilkolin", "class": "Kas gevşetici",
        "unit": "mg", "conc": 20.0, "vial_ml": 5.0, "conc_text": "20 mg/mL",
        "dose_mode": "per_kg", "ref": 1.0, "min": 1.0, "max": 1.5, "danger": 3.0, "dose_unit": "mg/kg",
        "hyp": 0.0, "analg": 0.0, "nmb": 1.0, "resp": 0.0, "sbp_pct": 0.0, "hr_add": 0.0,
        "onset": 10.0, "duration": 90.0,
        "note": "Depolarizan blokör; hızlı ve kısa etkili. Hiperkalemi ve malign hipertermi riski."
    },
    "atropine": {
        "name": "Atropin 0,5 mg/mL", "short": "Atropin", "class": "Antikolinerjik",
        "unit": "mg", "conc": 0.5, "vial_ml": 1.0, "conc_text": "0,5 mg/mL",
        "dose_mode": "fixed", "ref": 0.5, "min": 0.4, "max": 1.0, "danger": 3.0, "dose_unit": "mg",
        "hyp": 0.0, "analg": 0.0, "nmb": 0.0, "resp": 0.0, "sbp_pct": 3.0, "hr_add": 28.0,
        "onset": 8.0, "duration": 100.0,
        "note": "Bradikardide kalp hızını artırır."
    },
    "ephedrine": {
        "name": "Efedrin 5 mg/mL", "short": "Efedrin", "class": "Vazopresör",
        "unit": "mg", "conc": 5.0, "vial_ml": 10.0, "conc_text": "5 mg/mL (seyreltilmiş)",
        "dose_mode": "fixed", "ref": 7.5, "min": 5.0, "max": 10.0, "danger": 25.0, "dose_unit": "mg",
        "hyp": 0.0, "analg": 0.0, "nmb": 0.0, "resp": 0.0, "sbp_pct": 22.0, "hr_add": 10.0,
        "onset": 5.0, "duration": 70.0,
        "note": "Karışık alfa/beta etki: tansiyonu ve kalp hızını artırır."
    },
    "phenylephrine": {
        "name": "Fenilefrin 100 mcg/mL", "short": "Fenilefrin", "class": "Vazopresör",
        "unit": "mcg", "conc": 100.0, "vial_ml": 10.0, "conc_text": "100 mcg/mL (seyreltilmiş)",
        "dose_mode": "fixed", "ref": 75.0, "min": 50.0, "max": 100.0, "danger": 300.0, "dose_unit": "mcg",
        "hyp": 0.0, "analg": 0.0, "nmb": 0.0, "resp": 0.0, "sbp_pct": 26.0, "hr_add": -8.0,
        "onset": 4.0, "duration": 50.0,
        "note": "Saf alfa agonist: tansiyonu artırır, refleks bradikardi yapabilir."
    },
    "ondansetron": {
        "name": "Ondansetron 2 mg/mL", "short": "Ondansetron", "class": "Antiemetik",
        "unit": "mg", "conc": 2.0, "vial_ml": 2.0, "conc_text": "2 mg/mL",
        "dose_mode": "fixed", "ref": 4.0, "min": 4.0, "max": 8.0, "danger": 24.0, "dose_unit": "mg",
        "hyp": 0.0, "analg": 0.0, "nmb": 0.0, "resp": 0.0, "sbp_pct": 0.0, "hr_add": 0.0,
        "onset": 10.0, "duration": 120.0,
        "note": "Bulantı-kusma profilaksisi; hemodinamik etkisi belirgin değil."
    },
    "bupivacaine_spinal": {
        "name": "Bupivakain %0,5 spinal (hiperbarik)", "short": "Bupivakain spinal", "class": "Lokal anestezik (intratekal)",
        "unit": "mg", "conc": 5.0, "vial_ml": 4.0, "conc_text": "5 mg/mL (%0,5 hiperbarik)",
        "dose_mode": "fixed", "ref": 12.5, "min": 10.0, "max": 15.0, "danger": 20.0, "dose_unit": "mg",
        "hyp": 0.0, "analg": 0.0, "nmb": 0.0, "resp": 0.0, "sbp_pct": 0.0, "hr_add": 0.0,
        "onset": 30.0, "duration": 3600.0, "route": "intrathecal",
        "note": "Yalnızca intratekal verilir; damar içine verilmesi yaşamı tehdit eder."
    },
    "sugammadex": {
        "name": "Sugammadeks 100 mg/mL", "short": "Sugammadeks", "class": "NMB geri çevirici",
        "unit": "mg", "conc": 100.0, "vial_ml": 2.0, "conc_text": "100 mg/mL",
        "dose_mode": "per_kg", "ref": 2.0, "min": 2.0, "max": 4.0, "danger": 16.0, "dose_unit": "mg/kg",
        "hyp": 0.0, "analg": 0.0, "nmb": 0.0, "resp": 0.0, "sbp_pct": 0.0, "hr_add": 0.0,
        "onset": 6.0, "duration": 600.0, "reverses": "rocuronium",
        "note": "Rokuronyumu hızla enkapsüle ederek kas gevşemesini geri çevirir."
    },
    "neostigmine": {
        "name": "Neostigmin 0,5 mg/mL", "short": "Neostigmin", "class": "NMB geri çevirici",
        "unit": "mg", "conc": 0.5, "vial_ml": 5.0, "conc_text": "0,5 mg/mL",
        "dose_mode": "per_kg", "ref": 0.04, "min": 0.03, "max": 0.07, "danger": 0.12, "dose_unit": "mg/kg",
        "hyp": 0.0, "analg": 0.0, "nmb": 0.0, "resp": 0.0, "sbp_pct": -4.0, "hr_add": -16.0,
        "onset": 14.0, "duration": 300.0, "reverses": "nondepolarizing",
        "note": "Antikolinesteraz; kas gevşemesini geri çevirir. Bradikardi önlemi için atropinle birlikte verilir."
    },
    "bupivacaine_block": {
        "name": "Bupivakain %0,25 (Periferik Blok)", "short": "Bupivakain %0,25", "class": "Lokal anestezik (perinöral)",
        "unit": "mg", "conc": 2.5, "vial_ml": 20.0, "conc_text": "2,5 mg/mL (%0,25)",
        "dose_mode": "fixed", "ref": 50.0, "min": 35.0, "max": 60.0, "danger": 150.0, "dose_unit": "mg",
        "hyp": 0.0, "analg": 0.0, "nmb": 0.0, "resp": 0.0, "sbp_pct": 0.0, "hr_add": 0.0,
        "onset": 20.0, "duration": 3600.0, "route": "perineural",
        "note": "USG eşliğinde sinir çevresine (perinöral) uygulanır; damar içine enjeksiyon toksiktir."
    },
}

const SYRINGE_SIZES := [2.0, 5.0, 10.0, 20.0]

# Drug groups: only ONE drug per group can be chosen for the case (e.g. a single hypnotic for induction).
const GROUP_OF := {
    "propofol": "hypnotic", "etomidate": "hypnotic", "ketamine": "hypnotic",
    "fentanyl": "opioid", "remifentanil": "opioid",
    "rocuronium": "nmb", "succinylcholine": "nmb",
    "sugammadex": "reversal", "neostigmine": "reversal",
    "atropine": "anticholinergic", "ephedrine": "vasopressor", "phenylephrine": "vasopressor",
    "ondansetron": "antiemetic", "bupivacaine_spinal": "local_anesthetic",
    "bupivacaine_block": "nerve_block",
}
const GROUP_ORDER := ["hypnotic", "opioid", "nmb", "reversal", "vasopressor", "anticholinergic", "antiemetic", "local_anesthetic", "nerve_block"]
const GROUP_TITLES := {
    "hypnotic": "UYUTUCU AJANLAR (indüksiyon) — birini seç",
    "opioid": "OPİOİDLER — birini seç",
    "nmb": "KAS GEVŞETİCİLER — birini seç",
    "reversal": "NMB GERİ ÇEVİRİCİLER (uyanma / ekstübasyon)",
    "vasopressor": "VAZOPRESÖRLER — aynı anda tek ilaç",
    "anticholinergic": "ANTİKOLİNERJİK",
    "antiemetic": "ANTİEMETİK",
    "local_anesthetic": "SPİNAL LOKAL ANESTEZİK",
    "nerve_block": "USG PERİFERİK BLOK LOKAL ANESTEZİĞİ",
}


static func group_of(id: String) -> String:
    return str(GROUP_OF.get(id, ""))


static func ids_in_group(group: String) -> Array:
    var out: Array = []
    for id in GROUP_OF.keys():
        if str(GROUP_OF[id]) == group:
            out.append(str(id))
    return out


static func all_ids() -> Array:
    return DRUGS.keys()


static func get_drug(id: String) -> Dictionary:
    if DRUGS.has(id):
        var entry: Dictionary = DRUGS[id]
        return entry
    return {}


static func reference_amount(id: String, weight_kg: float) -> float:
    var d: Dictionary = get_drug(id)
    if d.is_empty():
        return 1.0
    var ref := float(d["ref"])
    return ref * weight_kg if str(d["dose_mode"]) == "per_kg" else ref


# Dose rating in Turkish for the UI: "çok düşük", "düşük", "uygun", "yüksek", "tehlikeli".
static func rate_dose(id: String, amount: float, weight_kg: float) -> String:
    var d: Dictionary = get_drug(id)
    if d.is_empty():
        return "bilinmiyor"
    var per := amount / weight_kg if str(d["dose_mode"]) == "per_kg" else amount
    if per > float(d["danger"]):
        return "tehlikeli"
    if per > float(d["max"]) * 1.15:
        return "yüksek"
    if per >= float(d["min"]) * 0.9:
        return "uygun"
    if per >= float(d["min"]) * 0.5:
        return "düşük"
    return "çok düşük"


static func describe_amount(id: String, amount: float, weight_kg: float) -> String:
    var d: Dictionary = get_drug(id)
    if d.is_empty():
        return "%.2f" % amount
    var text := "%s %s" % [_trim(amount), str(d["unit"])]
    if str(d["dose_mode"]) == "per_kg":
        text += "  (%s %s)" % [_trim(amount / weight_kg), str(d["dose_unit"])]
    return text


static func _trim(value: float) -> String:
    if absf(value - roundf(value)) < 0.005:
        return "%d" % int(roundf(value))
    if value >= 10.0:
        return "%.1f" % value
    return "%.2f" % value
