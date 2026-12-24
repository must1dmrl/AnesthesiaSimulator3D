# Anesthesia Simulator 3D — v1.3 Airway Lab Upgrade

Godot 4 project based on the existing v1.2 Simulation Core project.

## Main upgrade: dedicated interactive 3D airway lab

The old airway screen was a small static mesh preview with sequential buttons. It has been replaced with `Simulation/AirwayTrainingLab.gd`, a dedicated Control module containing its own 3D SubViewport and physics world.

### Visual anatomy model (v1.3.1 visual rebuild)
- Replaced the flat, front-facing primitive layout with a perspective 3/4 camera.
- Added smooth indexed loft meshes for the pharyngeal wall, lumen and tapered epiglottis.
- Rebuilt the tongue and surrounding structures as deeper, high-resolution volumes.
- Added laryngeal cartilage framework, curved vocal-fold bands, posterior esophagus and individually spaced tracheal rings.
- Improved material roughness/specular response, filmic tone mapping, key/fill/rim lighting and shadows.
- Pharyngeal walls and lumen
- Soft palate and uvula
- Tongue and tongue tip
- Epiglottis
- Laryngeal inlet and glottic opening
- Paired vocal-fold landmarks and arytenoid landmarks
- Tracheal lumen and wall with cartilage-ring details
- Separate esophagus
- Dental arch and visible anatomy labels

### Interactive equipment
- 3D laryngoscope model with blade light
- 3D training endotracheal-tube model
- Toggle between instruments
- Drag the instrument in the 3D view on touch screens or with the mouse
- Fine movement using on-screen directional controls
- Instrument angle controls
- Separate camera-orbit mode
- Toggle anatomy labels

### Physics
- Instrument is a `CharacterBody3D` with a capsule collision shape
- Movement is smoothed and constrained by static mouth-boundary and dental collision bodies
- Static dental and airway-boundary collisions produce immediate feedback
- Collision events reduce the simulation score
- Target confirmation measures the instrument tip position, not the center of its body

### Training flow
1. Move the laryngoscope model into the highlighted visual target.
2. Identify the epiglottis landmark.
3. Identify the glottic opening landmark.
4. Switch to the training tube and move its tip into the highlighted virtual route.
5. Complete the lab and return to the case flow with a score.

This is a stylized educational sandbox for anatomy recognition and game interaction. It is not a validated clinical simulator, does not provide real-patient technique instructions, and must not be used to guide patient care. Medication doses and patient-specific treatment instructions are intentionally not included.

## Controls
- **Touch tablet:** drag on the 3D model to move the selected instrument.
- **Directional controls:** fine movement.
- **AÇI ↶ / ↷:** rotate the instrument.
- **KAMERA KONTROLÜ:** toggle camera orbit; drag the 3D view to look around.
- **ANATOMİ ETİKETLERİ:** show or hide anatomical labels.
- **LARİNGOSKOP / ENTÜBASYON TÜPÜ:** switch the active training model.
- Confirm the target only when the actual instrument tip is close to the target ring.

## Installation
1. Extract the ZIP into a new folder.
2. Open Godot 4.
3. Import the `project.godot` file in the extracted `AnesthesiaSimulator3D_Godot` folder.
4. Run the project.

## Notes
- The existing operating-room scene, first-person controller, equipment interactions, and Simulation Core files are retained.
- The v1.2 GDScript type-inference issue around the `unstable` flag is explicitly typed as `bool` in this build.
- The project archive was integrity-checked. The Godot editor/runtime is not installed in the build environment, so an actual Godot import/parse/run test could not be performed here.


### v1.3.2 — Oral cavity and equipment pass
- Rebuilt the airway entry around a recognizable mouth opening with lips, cheeks, palate, uvula, gingiva and curved upper/lower dental arches.
- Replaced the old straight rectangular tooth rows with individually rounded teeth placed along horseshoe-shaped arches.
- Reworked the laryngoscope into a curved metal blade with a handle and distal light.
- Reworked the training ETT as a continuous curved tube with connector and cuff.
- Added explicit advance/retract depth controls so the tool tip can reach targets at different anatomical depths.
- Adjusted the camera framing and made anatomy labels optional by default.


### v1.4.0 — 2D Pixel-Art Airway Lab
- Replaced the experimental 3D airway anatomy scene with a self-contained 2D pixel-art interaction module.
- Kept the 3D operating room and the existing Main.gd integration unchanged.
- Added touch/mouse drag controls for a pixel-art laryngoscope and endotracheal tube, plus directional nudge controls.
- Added simplified mouth, tongue, epiglottis, glottic opening, trachea and esophagus artwork with optional labels.
- Preserved the `completed(success, score)` and `back_requested` signals so the existing induction flow continues to work.
- This is a game-based anatomy learning prototype, not a clinical procedure guide or decision-support tool.


### v1.4.1 — Simplified flow and separate medicine cabinet
- The airway mini-game now opens directly; the medication-class selection and redundant anatomy screens are no longer mandatory gates.
- The wall cabinet in the operating room is now a dedicated medicine cabinet with a separate screen and a small educational drug-class inventory.
- The patient pre-assessment checklist remains available as an optional learning aid; it no longer blocks access to the mini-game or returning to the operating room.
- The 2D pixel-art airway game remains deliberately simple and touch-friendly.


### v1.4.2 — Sagittal airway and side-profile instruments
- Kept the airway anatomy strictly in sagittal side-cutaway orientation.
- Reworked the mouth, tongue, palate, epiglottis, laryngeal inlet, trachea and posterior esophagus as clearer layered pixel-art shapes.
- Redrew the laryngoscope and ETT as side-profile sprites in the same sagittal plane (no frontal instrument view).
- Added a flexible-looking ETT shaft and simple bend/straighten game controls.
- Enlarged touch hit areas for the tools; retained the deliberately lightweight mini-game flow.
- Tool movement and bend are stylized game interactions, not a clinical physics model or procedural instruction.


## v1.4.3 – Head & neck airway visual rebuild
- Replaced the isolated oral cavity with a complete sagittal head-and-neck cutaway, including facial profile, jaw, oral/nasal spaces, pharynx, tongue root, epiglottis, larynx, trachea and posterior oesophagus.
- Reworked the laryngoscope silhouette with a curved blade, mounting block, light window and textured handle.
- Reworked the endotracheal tube with flexible curved shaft, distal bevel, cuff, inflation line, pilot balloon and proximal connector.
- Updated the visual interaction targets to match the revised anatomy. Visuals remain stylised educational game art, not clinical guidance.

### v1.4.6
Laryngoscope angle controls, soft-tissue contact envelope, and proximal tracheal wall visual update.
\n\n## v1.5.1\nHava yolu mini oyunu, sağlanan sagittal anatomi referansı temel alınarak yeniden tasarlandı. Kavisli blade, açı kontrolleri, doku teması, uvula/dil tepkisi ve tüp sürükleme mekaniği güncellendi.\n\n\n## v1.5.1\nÇarpışma alanları ve alet sürükleme davranışı düzeltildi; anatomik diş çizimi ve laringoskop blade silueti iyileştirildi.\n