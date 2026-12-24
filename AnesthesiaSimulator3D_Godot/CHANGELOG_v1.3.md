# v1.3 changes

- Replaced the old static airway preview with a standalone interactive 3D airway lab.
- Added multi-part stylized anatomy and labeled landmarks.
- Added 3D laryngoscope and endotracheal-tube models.
- Added touch/mouse drag movement, directional fine controls, angle control and camera orbit.
- Added CharacterBody3D movement, capsule collision, static mouth boundaries and dental collision obstacles.
- Added contact penalties, tip-to-target distance checks and a four-objective progression.
- Kept the v1.2 project flow and corrected the explicit `bool` declaration for the physiology warning flag.

## v1.3.1 visual rebuild

- Replaced the front-on orthographic camera with a perspective 3/4 view.
- Replaced the flattened pharynx/epiglottis primitives with smooth lofted anatomical surfaces.
- Added true anterior/posterior depth separation between tongue, airway, trachea and esophagus.
- Added laryngeal cartilage framework, curved vocal-fold bands and deeper posterior structures.
- Improved cinematic lighting, shadows and material response.

## v1.3.2 — Oral cavity and instrument revision

- Added a mouth-first view with upper/lower dental arches, lips, buccal walls, hard/soft palate and uvula.
- Rebuilt the tongue as a tapered volume and separated the epiglottis, laryngeal inlet, glottic opening, trachea and esophagus in depth.
- Replaced the primitive straight scope with a curved blade, handle and blade light.
- Replaced segmented-looking tube rods with a continuous curved ETT mesh, connector and cuff.
- Added advance/retract controls for instrument depth; adjusted the training targets to the new model.
- Hid floating anatomy labels by default to keep the model readable.


## v1.4.0 — 2D Pixel-Art Airway Lab

- Removed the 3D airway viewport, 3D anatomy mesh, camera and collision-based equipment interaction from the airway mini-game.
- Added a low-resolution pixel-art sagittal airway scene drawn at a fixed logical resolution and scaled with nearest-neighbor filtering.
- Added mouse and touchscreen drag interaction for the laryngoscope and endotracheal tube.
- Added touch-friendly directional nudge buttons, equipment selection, anatomy label toggle, progress and score feedback.
- Preserved the existing parent integration signals; the operating room remains 3D.


## v1.4.1 — Simplified flow and separate medicine cabinet
- Added a dedicated medicine cabinet interaction and separate medication-class inventory.
- Removed medication-card selection as a mandatory step before the airway game.
- Removed the patient checklist as a blocking requirement; it is now optional.
- Airway training opens directly into the 2D pixel-art game to reduce repetitive protocol screens.


## v1.4.2 — Sagittal airway and side-profile instruments
- Rebuilt the airway artwork as a sagittal side cutaway with clearer palate, dental profile, tongue, epiglottis, glottic inlet, tracheal rings and posterior esophagus.
- Redrew both instruments in side profile aligned to the sagittal anatomy.
- Added a curved flexible ETT sprite with adjustable visual bend and straighten controls.
- Improved touch hitboxes for instrument dragging.

## v1.4.5 – Laringoskop hedef halkası ve blade yenilemesi
- Laringoskop çizimi sagittal profilde daha belirgin Macintosh tipi kaşık blade, distal ışık penceresi, topuk/menteşe ve tırtıklı sapla yenilendi.
- Epiglotun üzerinden geçme hedefi kaldırıldı. Blade ucunun sanal hedef halkasının merkezinden geçmesi gerekiyor.
- Başarı kontrolü artık laringoskop gövdesinin genel konumuna değil, blade ucunun hedef halkasına olan mesafesine bakıyor.
- Hedef halkası oyun mekaniğidir; gerçek anatomik yapı veya klinik uygulama talimatı değildir.
