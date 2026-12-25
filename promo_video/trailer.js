import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';

const MODELS_BASE = '/AnesthesiaSimulator3D_Godot/Assets/Models/';
const DURATION = 60.0;

// Helpers
const clamp01 = (x) => Math.max(0, Math.min(1, x));
const lerp = (a, b, t) => a + (b - a) * t;
const smoothstep = (e0, e1, x) => {
  const t = clamp01((x - e0) / Math.max(1e-6, e1 - e0));
  return t * t * (3 - 2 * t);
};
const easeOutCubic = (t) => 1 - Math.pow(1 - clamp01(t), 3);
const easeInOutCubic = (t) => {
  const x = clamp01(t);
  return x < 0.5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2;
};

// Renderer setup: 960x540 WebGL buffer CSS-upscaled smoothly to 1280x720 (crisp 720p vector HTML/ECG overlay, ~5x faster on CPU SwiftShader!)
const canvas = document.getElementById('webgl-canvas');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: false, powerPreference: 'high-performance' });
renderer.setSize(960, 540, false);
renderer.setPixelRatio(1);
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.24;
renderer.shadowMap.enabled = false;

const scene = new THREE.Scene();
scene.background = new THREE.Color(0x030b12);
scene.fog = new THREE.FogExp2(0x05111a, 0.030);

const camera = new THREE.PerspectiveCamera(45, 1280 / 720, 0.05, 60);

// Rich 4-point clinical studio lighting rig (fast & crisp without heavy CPU cubemap IBL)
const hemiLight = new THREE.HemisphereLight(0xe6f7ff, 0x263f52, 1.05);
scene.add(hemiLight);

const keyLight = new THREE.DirectionalLight(0xf8fcff, 1.75);
keyLight.position.set(2.5, 6.5, 4.0);
scene.add(keyLight);

const fillLight = new THREE.DirectionalLight(0x9bd7f0, 0.72);
fillLight.position.set(4.0, 2.2, -2.5);
scene.add(fillLight);

const rimLight = new THREE.DirectionalLight(0x2dd4bf, 1.35);
rimLight.position.set(-4.5, 3.8, -3.5);
scene.add(rimLight);

const spotOR = new THREE.SpotLight(0xfffcf2, 0.0, 14, Math.PI * 0.28, 0.45, 1.1);
spotOR.position.set(0.0, 4.9, 0.0);
spotOR.target.position.set(0.0, 0.9, 0.0);
scene.add(spotOR);
scene.add(spotOR.target);

const spotAccent = new THREE.PointLight(0x38bdf8, 0.0, 10, 1.5);
spotAccent.position.set(1.5, 2.2, 2.0);
scene.add(spotAccent);

// Volumetric light cone mesh for dramatic OR surgical lamp & Finale spotlight
const beamGeo = new THREE.ConeGeometry(2.15, 4.7, 36, 1, true);
const beamMat = new THREE.MeshBasicMaterial({
  color: 0xdff8ff,
  transparent: true,
  opacity: 0.0,
  side: THREE.DoubleSide,
  depthWrite: false,
  blending: THREE.AdditiveBlending,
});
const orBeam = new THREE.Mesh(beamGeo, beamMat);
orBeam.position.set(0.0, 2.75, 0.0);
scene.add(orBeam);

// =========================================================================
// LIVE 2D CANVASES (Patient Monitor, USG Doppler Screen, Bottom ECG Ribbon)
// =========================================================================
const ecgCanvas = document.getElementById('ecg-canvas');
const ecgCtx = ecgCanvas.getContext('2d');

function ecgWave(phase) {
  const p = ((phase % 1) + 1) % 1;
  if (p > 0.08 && p < 0.16) return 0.14 * Math.sin(((p - 0.08) / 0.08) * Math.PI); // P
  if (p >= 0.21 && p < 0.24) return -0.18 * ((p - 0.21) / 0.03); // Q
  if (p >= 0.24 && p < 0.27) return -0.18 + 1.18 * ((p - 0.24) / 0.03); // R up
  if (p >= 0.27 && p < 0.30) return 1.0 - 1.32 * ((p - 0.27) / 0.03); // R down -> S
  if (p >= 0.30 && p < 0.33) return -0.32 * (1 - (p - 0.30) / 0.03); // S recovery
  if (p > 0.42 && p < 0.56) return 0.26 * Math.sin(((p - 0.42) / 0.14) * Math.PI); // T
  return 0.0;
}

function drawEcgRibbon(t) {
  const w = 1280, h = 34;
  ecgCtx.clearRect(0, 0, w, h);
  const sweepX = ((t * 210) % w);
  ecgCtx.lineWidth = 2.0;
  ecgCtx.strokeStyle = 'rgba(52, 211, 153, 0.72)';
  ecgCtx.beginPath();
  for (let x = 0; x < w; x += 3) {
    const dist = (sweepX - x + w) % w;
    if (dist < 26) continue;
    const phase = (x / 170) - t * 1.22;
    const y = h * 0.65 - ecgWave(phase) * 14.5;
    if (x === 0 || dist < 30) ecgCtx.moveTo(x, y);
    else ecgCtx.lineTo(x, y);
  }
  ecgCtx.stroke();
  // Glowing sweep dot
  const dotY = h * 0.65 - ecgWave((sweepX / 170) - t * 1.22) * 14.5;
  const g = ecgCtx.createRadialGradient(sweepX, dotY, 1, sweepX, dotY, 12);
  g.addColorStop(0, 'rgba(134, 239, 172, 1)');
  g.addColorStop(1, 'rgba(52, 211, 153, 0)');
  ecgCtx.fillStyle = g;
  ecgCtx.beginPath();
  ecgCtx.arc(sweepX, dotY, 12, 0, Math.PI * 2);
  ecgCtx.fill();
}

// Patient Monitor Live Texture (512x320)
const monCanvas = document.createElement('canvas');
monCanvas.width = 512;
monCanvas.height = 320;
const monCtx = monCanvas.getContext('2d');
const monTex = new THREE.CanvasTexture(monCanvas);
monTex.colorSpace = THREE.SRGBColorSpace;
monTex.flipY = false;

function updateMonitorTexture(t) {
  const ctx = monCtx;
  ctx.fillStyle = '#030b12';
  ctx.fillRect(0, 0, 512, 320);

  // Subtle grid
  ctx.strokeStyle = 'rgba(30, 64, 88, 0.35)';
  ctx.lineWidth = 1;
  for (let x = 0; x < 512; x += 32) { ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, 320); ctx.stroke(); }
  for (let y = 0; y < 320; y += 32) { ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(512, y); ctx.stroke(); }

  // Header
  ctx.fillStyle = '#0b1e2d';
  ctx.fillRect(0, 0, 512, 34);
  ctx.fillStyle = '#94e2d5';
  ctx.font = 'bold 15px DejaVu Sans, sans-serif';
  ctx.fillText('ANESTEZİ MONİTÖRÜ • CANLI', 14, 22);
  ctx.fillStyle = '#4ade80';
  ctx.fillText('TOF %98', 425, 22);

  // 1. Green ECG waveform
  ctx.strokeStyle = '#4ade80';
  ctx.lineWidth = 2.6;
  ctx.beginPath();
  for (let x = 14; x < 345; x += 2) {
    const y = 92 - ecgWave((x / 90) - t * 1.25) * 34;
    if (x === 14) ctx.moveTo(x, y); else ctx.lineTo(x, y);
  }
  ctx.stroke();

  // 2. Cyan SpO2 Pleth
  ctx.strokeStyle = '#38bdf8';
  ctx.lineWidth = 2.6;
  ctx.beginPath();
  for (let x = 14; x < 345; x += 2) {
    const p = (((x / 90) - t * 1.25) % 1 + 1) % 1;
    const pleth = Math.pow(Math.sin(p * Math.PI), 2) + 0.25 * Math.exp(-Math.pow((p - 0.58) / 0.08, 2));
    const y = 188 - pleth * 34;
    if (x === 14) ctx.moveTo(x, y); else ctx.lineTo(x, y);
  }
  ctx.stroke();

  // 3. Yellow EtCO2 Capnograph
  ctx.strokeStyle = '#fbbf24';
  ctx.lineWidth = 2.6;
  ctx.beginPath();
  for (let x = 14; x < 345; x += 2) {
    const p = (((x / 155) - t * 0.24) % 1 + 1) % 1;
    let cap = 0;
    if (p > 0.15 && p < 0.72) {
      const u = (p - 0.15) / 0.57;
      cap = smoothstep(0, 0.12, u) * (0.85 + 0.15 * u) * (1 - smoothstep(0.90, 1.0, u));
    }
    const y = 282 - cap * 36;
    if (x === 14) ctx.moveTo(x, y); else ctx.lineTo(x, y);
  }
  ctx.stroke();

  // Right numeric column
  const hr = Math.round(74 + Math.sin(t * 0.9) * 2);
  ctx.font = 'bold 13px DejaVu Sans, sans-serif';
  ctx.fillStyle = '#4ade80'; ctx.fillText('HR (bpm)', 366, 62);
  ctx.font = 'bold 42px DejaVu Sans, sans-serif';
  ctx.fillText(String(hr), 366, 106);

  ctx.font = 'bold 13px DejaVu Sans, sans-serif';
  ctx.fillStyle = '#38bdf8'; ctx.fillText('SpO2 (%)', 366, 146);
  ctx.font = 'bold 40px DejaVu Sans, sans-serif';
  ctx.fillText('99', 366, 190);

  ctx.font = 'bold 13px DejaVu Sans, sans-serif';
  ctx.fillStyle = '#fbbf24'; ctx.fillText('EtCO2 (mmHg)', 366, 228);
  ctx.font = 'bold 36px DejaVu Sans, sans-serif';
  ctx.fillText('35', 366, 266);

  ctx.font = 'bold 14px DejaVu Sans, sans-serif';
  ctx.fillStyle = '#f8fafc';
  ctx.fillText('NIBP 118/76 (90)', 366, 302);
  monTex.needsUpdate = true;
}

// Live USG Femoral Block Canvas Texture (640x460)
const usgCanvas = document.createElement('canvas');
usgCanvas.width = 640;
usgCanvas.height = 460;
const usgCtx = usgCanvas.getContext('2d');
const usgTex = new THREE.CanvasTexture(usgCanvas);
usgTex.colorSpace = THREE.SRGBColorSpace;

// Pre-bake deterministic ultrasound speckle texture so B-mode looks ultra authentic!
const speckleCanvas = document.createElement('canvas');
speckleCanvas.width = 640;
speckleCanvas.height = 460;
const spCtx = speckleCanvas.getContext('2d');
const spImg = spCtx.createImageData(640, 460);
let seed = 1337;
const rand = () => { seed = (seed * 16807) % 2147483647; return (seed - 1) / 2147483646; };
for (let y = 0; y < 460; y++) {
  for (let x = 0; x < 640; x++) {
    const idx = (y * 640 + x) * 4;
    const base = 18 + Math.sin(y * 0.14 + Math.sin(x * 0.04) * 1.4) * 8;
    const g = Math.max(0, Math.min(255, Math.floor(base + rand() * 38)));
    spImg.data[idx] = g * 0.92;
    spImg.data[idx + 1] = g * 0.98;
    spImg.data[idx + 2] = Math.min(255, g * 1.06);
    spImg.data[idx + 3] = 255;
  }
}
spCtx.putImageData(spImg, 0, 0);

function updateUsgTexture(t, actU) {
  const ctx = usgCtx;
  ctx.drawImage(speckleCanvas, 0, 0);

  // Depth gradient & top probe bar
  const grad = ctx.createLinearGradient(0, 0, 0, 460);
  grad.addColorStop(0, 'rgba(6, 20, 30, 0.6)');
  grad.addColorStop(0.5, 'rgba(0, 0, 0, 0.05)');
  grad.addColorStop(1, 'rgba(2, 8, 14, 0.85)');
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, 640, 460);

  // Top Linear Probe HUD
  ctx.fillStyle = 'rgba(4, 16, 26, 0.92)';
  ctx.fillRect(0, 0, 640, 44);
  ctx.fillStyle = '#38bdf8';
  ctx.font = 'bold 16px DejaVu Sans, sans-serif';
  ctx.fillText('L12-4 MHz LİNEER • FEMORAL BLOK (NAVEL)', 18, 28);
  ctx.fillStyle = '#ef4444';
  ctx.fillText('● COLOR DOPPLER', 468, 28);

  // Hyperechoic Fascia Lata & Fascia Iliaca bands
  ctx.strokeStyle = 'rgba(215, 240, 255, 0.62)';
  ctx.lineWidth = 4;
  ctx.beginPath();
  ctx.moveTo(20, 145); ctx.quadraticCurveTo(320, 130, 620, 152);
  ctx.stroke();

  ctx.strokeStyle = 'rgba(235, 248, 255, 0.80)';
  ctx.lineWidth = 5;
  ctx.beginPath();
  ctx.moveTo(20, 212); ctx.quadraticCurveTo(220, 194, 340, 232); ctx.quadraticCurveTo(460, 268, 620, 256);
  ctx.stroke();

  // Iliopsoas muscle floor
  ctx.fillStyle = 'rgba(15, 28, 38, 0.45)';
  ctx.fillRect(0, 290, 640, 170);

  // Pulsing arterial phase
  const pulse = Math.pow(Math.max(0, Math.sin(t * Math.PI * 2.35)), 4);

  // 1. Femoral Vein (Medial / Right) — blue Doppler flow
  const vx = 475, vy = 228;
  ctx.save();
  ctx.beginPath();
  ctx.ellipse(vx, vy, 46, 30, 0, 0, Math.PI * 2);
  ctx.fillStyle = '#04090e';
  ctx.fill();
  ctx.lineWidth = 2.5;
  ctx.strokeStyle = 'rgba(180, 210, 230, 0.65)';
  ctx.stroke();
  // Blue venous Doppler
  const vg = ctx.createRadialGradient(vx, vy, 4, vx, vy, 38);
  vg.addColorStop(0, 'rgba(56, 189, 248, 0.88)');
  vg.addColorStop(1, 'rgba(3, 105, 161, 0.15)');
  ctx.fillStyle = vg;
  ctx.fill();
  ctx.restore();

  // 2. Femoral Artery (Center) — bright pulsing Red Color Doppler!
  const ax = 345, ay = 222;
  const ar = 34 + pulse * 4.5;
  ctx.save();
  ctx.beginPath();
  ctx.arc(ax, ay, ar, 0, Math.PI * 2);
  ctx.fillStyle = '#04080c';
  ctx.fill();
  ctx.lineWidth = 3.5;
  ctx.strokeStyle = 'rgba(225, 240, 250, 0.88)';
  ctx.stroke();
  const ag = ctx.createRadialGradient(ax, ay, 3, ax, ay, ar);
  ag.addColorStop(0, `rgba(255, 220, 80, ${0.45 + pulse * 0.50})`);
  ag.addColorStop(0.55, `rgba(239, 68, 68, ${0.65 + pulse * 0.35})`);
  ag.addColorStop(1, 'rgba(153, 27, 27, 0.25)');
  ctx.fillStyle = ag;
  ctx.fill();
  ctx.restore();

  // 3. Femoral Nerve (Lateral / Left) — hyperechoic triangular honeycomb + Anechoic Donut Spread!
  const nx = 212, ny = 244;
  const spread = smoothstep(0.56, 0.90, actU);
  if (spread > 0.01) {
    ctx.save();
    ctx.beginPath();
    ctx.ellipse(nx, ny, 44 + spread * 34, 24 + spread * 24, -0.1, 0, Math.PI * 2);
    const dg = ctx.createRadialGradient(nx, ny, 16, nx, ny, 76);
    dg.addColorStop(0, 'rgba(3, 12, 20, 0.92)');
    dg.addColorStop(0.75, `rgba(14, 116, 144, ${0.45 * spread})`);
    dg.addColorStop(1, 'rgba(56, 189, 248, 0.0)');
    ctx.fillStyle = dg;
    ctx.fill();
    ctx.lineWidth = 2;
    ctx.strokeStyle = `rgba(45, 212, 191, ${0.85 * spread})`;
    ctx.stroke();
    ctx.restore();
  }

  // Honeycomb nerve fascicles
  ctx.save();
  ctx.beginPath();
  ctx.ellipse(nx, ny, 38, 18, -0.1, 0, Math.PI * 2);
  ctx.fillStyle = 'rgba(250, 204, 21, 0.28)';
  ctx.fill();
  ctx.lineWidth = 2.5;
  ctx.strokeStyle = '#fde047';
  ctx.stroke();
  const fascicles = [[-18, -3], [-6, -7], [8, -4], [19, 1], [-10, 6], [4, 7], [15, 7], [-22, 5]];
  for (const [fx, fy] of fascicles) {
    ctx.beginPath();
    ctx.arc(nx + fx, ny + fy, 4.2, 0, Math.PI * 2);
    ctx.fillStyle = '#fef9c3';
    ctx.fill();
  }
  ctx.restore();

  // 4. Bright In-Plane Echogenic Needle advancing cleanly from upper-left to nerve border!
  const needleProg = smoothstep(0.18, 0.56, actU);
  if (needleProg > 0.01) {
    const sx = 34, sy = 76;
    const ex = lerp(sx, nx - 34, needleProg);
    const ey = lerp(sy, ny - 6, needleProg);
    ctx.save();
    ctx.strokeStyle = 'rgba(255, 255, 255, 0.95)';
    ctx.shadowColor = '#38bdf8';
    ctx.shadowBlur = 12;
    ctx.lineWidth = 4;
    ctx.beginPath();
    ctx.moveTo(sx, sy);
    ctx.lineTo(ex, ey);
    ctx.stroke();
    ctx.fillStyle = '#4ade80';
    ctx.beginPath();
    ctx.arc(ex, ey, 5.5, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  }

  // Subtle live B-mode scanline sweep
  const scanX = ((t * 260) % 640);
  const scanGrad = ctx.createLinearGradient(scanX - 38, 0, scanX + 38, 0);
  scanGrad.addColorStop(0, 'rgba(56, 189, 248, 0.0)');
  scanGrad.addColorStop(0.5, 'rgba(186, 230, 253, 0.14)');
  scanGrad.addColorStop(1, 'rgba(56, 189, 248, 0.0)');
  ctx.fillStyle = scanGrad;
  ctx.fillRect(scanX - 38, 44, 76, 336);

  // Crisp anatomical labels
  ctx.font = 'bold 14px DejaVu Sans, sans-serif';
  ctx.fillStyle = '#fde047'; ctx.fillText('FEMORAL SİNİR (N)', nx - 64, ny + 46);
  ctx.fillStyle = '#fca5a5'; ctx.fillText('ARTER (A)', ax - 36, ay + 58);
  ctx.fillStyle = '#7dd3fc'; ctx.fillText('VEN (V)', vx - 28, vy + 52);
  if (spread > 0.25) {
    ctx.fillStyle = '#2dd4bf';
    ctx.font = 'bold 15px DejaVu Sans, sans-serif';
    ctx.fillText('ANEKOİK DONUT YAYILIMI (20 mL)', 140, 368);
  }

  // Depth scale right edge
  ctx.fillStyle = 'rgba(148, 163, 184, 0.8)';
  ctx.font = '12px DejaVu Sans, sans-serif';
  for (let cm = 1; cm <= 4; cm++) {
    const dy = 54 + cm * 74;
    ctx.fillRect(622, dy, 12, 2);
    ctx.fillText(`${cm}cm`, 586, dy + 4);
  }

  // Live scrolling triphasic PW-Doppler spectral waveform strip along bottom
  ctx.fillStyle = 'rgba(2, 10, 18, 0.94)';
  ctx.fillRect(0, 382, 640, 78);
  ctx.strokeStyle = 'rgba(56, 189, 248, 0.35)';
  ctx.lineWidth = 1.5;
  ctx.beginPath();
  ctx.moveTo(0, 382); ctx.lineTo(640, 382);
  ctx.stroke();
  ctx.fillStyle = '#fb923c';
  ctx.font = 'bold 12px DejaVu Sans, sans-serif';
  ctx.fillText('PW DOPPLER • FEMORAL ARTER (TRİFAZİK) • HR 74', 14, 398);

  const baseLine = 442;
  ctx.strokeStyle = 'rgba(148, 163, 184, 0.25)';
  ctx.beginPath();
  ctx.moveTo(10, baseLine); ctx.lineTo(630, baseLine);
  ctx.stroke();

  ctx.strokeStyle = '#fb923c';
  ctx.lineWidth = 2.6;
  ctx.beginPath();
  for (let x = 10; x <= 630; x += 3) {
    const phase = ((x / 175.0) - t * 1.18) % 1.0;
    const p = phase < 0 ? phase + 1.0 : phase;
    let v = 0;
    if (p < 0.14) v = Math.sin((p / 0.14) * Math.PI) * 34.0;          // sharp systolic peak
    else if (p < 0.24) v = -Math.sin(((p - 0.14) / 0.10) * Math.PI) * 11.0; // early diastolic reversal
    else if (p < 0.42) v = Math.sin(((p - 0.24) / 0.18) * Math.PI) * 9.0;   // late forward diastolic
    const y = baseLine - v;
    if (x === 10) ctx.moveTo(x, y);
    else ctx.lineTo(x, y);
  }
  ctx.stroke();

  usgTex.needsUpdate = true;
}

// =========================================================================
// STAGE GROUPS (OR Stage + Studio Macro Stages)
// =========================================================================
const orGroup = new THREE.Group();
scene.add(orGroup);

const studioGroup = new THREE.Group();
studioGroup.visible = false;
scene.add(studioGroup);

// Studio floor glow ring & floating medical dust particles
const ringGeo = new THREE.RingGeometry(0.92, 1.0, 64);
const ringMat = new THREE.MeshBasicMaterial({
  color: 0x2dd4bf,
  transparent: true,
  opacity: 0.45,
  side: THREE.DoubleSide,
});
const studioRing = new THREE.Mesh(ringGeo, ringMat);
studioRing.rotation.x = -Math.PI * 0.5;
studioRing.position.y = -0.95;
studioGroup.add(studioRing);

const pCount = 160;
const pPos = new Float32Array(pCount * 3);
for (let i = 0; i < pCount; i++) {
  pPos[i * 3] = (rand() - 0.5) * 8.0;
  pPos[i * 3 + 1] = (rand() - 0.5) * 4.5;
  pPos[i * 3 + 2] = (rand() - 0.5) * 6.0;
}
const pGeo = new THREE.BufferGeometry();
pGeo.setAttribute('position', new THREE.BufferAttribute(pPos, 3));
const pMat = new THREE.PointsMaterial({ color: 0x5eead4, size: 0.032, transparent: true, opacity: 0.45 });
const studioParticles = new THREE.Points(pGeo, pMat);
studioGroup.add(studioParticles);

const airwayStage = new THREE.Group();
const spineStage = new THREE.Group();
const usgStage = new THREE.Group();
const finaleStage = new THREE.Group();
studioGroup.add(airwayStage, spineStage, usgStage, finaleStage);

// Live 3D floating USG display inside usgStage
const usgScreenMesh = new THREE.Mesh(
  new THREE.PlaneGeometry(2.08, 1.50),
  new THREE.MeshBasicMaterial({ map: usgTex })
);
const usgFrameMesh = new THREE.Mesh(
  new THREE.BoxGeometry(2.20, 1.62, 0.06),
  new THREE.MeshStandardMaterial({ color: 0x0c1c28, roughness: 0.25, metalness: 0.75 })
);
usgFrameMesh.position.z = -0.035;
const usgPanelGroup = new THREE.Group();
usgPanelGroup.add(usgFrameMesh, usgScreenMesh);
usgPanelGroup.position.set(0.68, 0.12, 0.15);
usgPanelGroup.rotation.y = -0.22;
usgStage.add(usgPanelGroup);

// Procedural Spinal Quincke Needle + glowing CSF drop inside spineStage
const needleGroup = new THREE.Group();
const needleShaft = new THREE.Mesh(
  new THREE.CylinderGeometry(0.011, 0.011, 0.78, 16),
  new THREE.MeshStandardMaterial({ color: 0xe2e8f0, metalness: 0.96, roughness: 0.12 })
);
needleShaft.rotation.z = Math.PI * 0.5;
needleShaft.position.x = 0.39;
const needleHub = new THREE.Mesh(
  new THREE.CylinderGeometry(0.036, 0.028, 0.14, 18),
  new THREE.MeshStandardMaterial({ color: 0x38bdf8, roughness: 0.22, metalness: 0.15, transparent: true, opacity: 0.85 })
);
needleHub.rotation.z = Math.PI * 0.5;
needleHub.position.x = 0.82;
const csfGlow = new THREE.Mesh(
  new THREE.SphereGeometry(0.048, 20, 16),
  new THREE.MeshBasicMaterial({ color: 0x67e8f9, transparent: true, opacity: 0.0 })
);
csfGlow.position.x = 0.92;
const csfRing = new THREE.Mesh(
  new THREE.RingGeometry(0.05, 0.08, 32),
  new THREE.MeshBasicMaterial({ color: 0x2dd4bf, transparent: true, opacity: 0.0, side: THREE.DoubleSide })
);
csfRing.rotation.y = Math.PI * 0.5;
csfRing.position.x = 0.93;
needleGroup.add(needleShaft, needleHub, csfGlow, csfRing);
spineStage.add(needleGroup);

// Airway LED dynamic light inside airwayStage
const bladeLedLight = new THREE.PointLight(0xfff4d6, 0.0, 4.0, 1.4);
airwayStage.add(bladeLedLight);
const vocalGlowRing = new THREE.Mesh(
  new THREE.RingGeometry(0.08, 0.11, 32),
  new THREE.MeshBasicMaterial({ color: 0x4ade80, transparent: true, opacity: 0.0, side: THREE.DoubleSide })
);
vocalGlowRing.position.set(0.0, -0.08, 0.12);
airwayStage.add(vocalGlowRing);

// Finale glowing pedestal inside finaleStage
const finPedestal = new THREE.Mesh(
  new THREE.CylinderGeometry(0.95, 1.05, 0.08, 48),
  new THREE.MeshStandardMaterial({ color: 0x0b1f2e, roughness: 0.28, metalness: 0.72 })
);
finPedestal.position.y = -0.04;
const finRim = new THREE.Mesh(
  new THREE.TorusGeometry(0.98, 0.015, 12, 64),
  new THREE.MeshBasicMaterial({ color: 0x2dd4bf })
);
finRim.rotation.x = Math.PI * 0.5;
finRim.position.y = 0.005;
finaleStage.add(finPedestal, finRim);

// =========================================================================
// LOAD ALL REAL .GLB ASSETS FROM THE GAME!
// =========================================================================
const loader = new GLTFLoader();
const loadGLB = (file) => new Promise((resolve, reject) => {
  loader.load(MODELS_BASE + file, (gltf) => resolve(gltf.scene), undefined, reject);
});

function normalizeHero(obj, targetMaxDim) {
  const wrap = new THREE.Group();
  wrap.add(obj);
  const box = new THREE.Box3().setFromObject(obj);
  const size = new THREE.Vector3();
  const center = new THREE.Vector3();
  box.getSize(size);
  box.getCenter(center);
  const maxD = Math.max(size.x, size.y, size.z, 1e-4);
  const s = targetMaxDim / maxD;
  obj.scale.multiplyScalar(s);
  obj.position.sub(center.multiplyScalar(s));
  return wrap;
}

const refs = {};
let voTiming = [];

async function initAll() {
  try {
    const resp = await fetch('/promo_video/vo_timing.json');
    voTiming = await resp.json();
  } catch (_) {}

  const files = [
    'Operating_Room_Shell_opt.glb',
    'Double_Operating_Light_opt.glb',
    'Operating_Table_opt.glb',
    'Patient_AdultMale_opt.glb',
    'Anesthesia_Workstation_opt.glb',
    'Patient_Monitor_opt.glb',
    'Medication_Trolley_opt.glb',
    'IV_Stand_Bag_opt.glb',
    'Mayo_Stand_opt.glb',
    'Oxygen_Cylinder_opt.glb',
    'Suction_Device_opt.glb',
    'USG_Cart_opt.glb',
    'Anesthesiologist_Stool_opt.glb',
    'Airway_Larynx_3D.glb',
    'Laryngoscope_Macintosh_opt.glb',
    'Endotracheal_Tube_Cuffed_opt.glb',
    'Lumbar_Spine_3D.glb',
  ];

  const loaded = await Promise.all(files.map((f) => loadGLB(f)));
  const byName = {};
  files.forEach((f, i) => { byName[f] = loaded[i]; });

  // --- POPULATE STAGE A: REAL 3D OPERATING ROOM (Exact Main.gd coordinates!) ---
  const orShell = byName['Operating_Room_Shell_opt.glb'];
  orGroup.add(orShell);

  const orLight = byName['Double_Operating_Light_opt.glb'];
  orLight.position.set(0.0, 5.6, -0.5);
  orLight.scale.setScalar(1.8);
  orGroup.add(orLight);

  const table = byName['Operating_Table_opt.glb'];
  table.rotation.set(0, -Math.PI * 0.5, 0);
  table.scale.setScalar(1.3);
  orGroup.add(table);

  const patient = byName['Patient_AdultMale_opt.glb'];
  patient.rotation.set(0, -Math.PI * 0.5, 0);
  patient.position.set(-1.38 + 1.135, 1.15, 0.0);
  orGroup.add(patient);
  refs.patientThorax = patient.getObjectByName('Thorax_BREATHING_PART');

  const workstation = byName['Anesthesia_Workstation_opt.glb'];
  workstation.position.set(-3.0, 0.0, 0.2);
  workstation.rotation.set(0, Math.PI, 0);
  workstation.scale.setScalar(1.4);
  orGroup.add(workstation);

  // Pedestal + Patient Monitor with LIVE animated canvas screen!
  const pedestal = new THREE.Mesh(
    new THREE.BoxGeometry(0.8, 1.0, 0.55),
    new THREE.MeshStandardMaterial({ color: 0xcfd9dc, roughness: 0.45, metalness: 0.2 })
  );
  pedestal.position.set(3.0, 0.5, -0.66);
  orGroup.add(pedestal);

  const monitor = byName['Patient_Monitor_opt.glb'];
  monitor.position.set(3.0, 1.0, -0.30);
  monitor.rotation.set(0, Math.PI, 0);
  monitor.scale.setScalar(3.0);
  monitor.traverse((child) => {
    if (child.isMesh && child.name.includes('Monitor_Display_Flat_Surface')) {
      child.material = new THREE.MeshBasicMaterial({ map: monTex });
    }
  });
  orGroup.add(monitor);

  const trolley = byName['Medication_Trolley_opt.glb'];
  trolley.position.set(-1.7, 0.0, 2.0);
  trolley.rotation.set(0, Math.PI, 0);
  trolley.scale.setScalar(1.35);
  orGroup.add(trolley);

  const iv = byName['IV_Stand_Bag_opt.glb'];
  iv.position.set(2.5, 0.0, 1.4);
  iv.scale.setScalar(1.55);
  orGroup.add(iv);

  const mayo = byName['Mayo_Stand_opt.glb'];
  mayo.position.set(1.2, 0.0, 1.55);
  mayo.scale.setScalar(1.15);
  orGroup.add(mayo);

  const oxy = byName['Oxygen_Cylinder_opt.glb'];
  oxy.position.set(-4.5, 0.0, -0.4);
  oxy.rotation.set(0, Math.PI, 0);
  oxy.scale.setScalar(1.3);
  orGroup.add(oxy);

  const suction = byName['Suction_Device_opt.glb'];
  suction.position.set(-4.2, 0.0, 0.9);
  suction.rotation.set(0, Math.PI, 0);
  suction.scale.setScalar(1.3);
  orGroup.add(suction);

  const usgOR = byName['USG_Cart_opt.glb'];
  usgOR.position.set(2.85, 0.0, 2.05);
  usgOR.rotation.set(0, -2.35, 0);
  usgOR.scale.setScalar(1.15);
  orGroup.add(usgOR);

  // THE STAR: Seated Anesthesiologist on 5-caster rolling stool!
  const doctorOR = byName['Anesthesiologist_Stool_opt.glb'];
  orGroup.add(doctorOR);
  refs.doctorOR = doctorOR;
  refs.wheelsOR = doctorOR.getObjectByName('Stool_Base_Wheels');

  // --- POPULATE STAGE B1: 3D AIRWAY & INTUBATION STUDIO ---
  const airwayRaw = byName['Airway_Larynx_3D.glb'];
  const rWall = airwayRaw.getObjectByName('Pharynx_RightWall');
  if (rWall) rWall.visible = false; // crisp 3/4 anatomical cutaway!
  refs.epiglottis = airwayRaw.getObjectByName('Epiglottis_Pivot') || airwayRaw.getObjectByName('Epiglottis');
  const airwayHero = normalizeHero(airwayRaw, 1.75);
  airwayHero.position.set(0.35, -0.05, 0.0);
  airwayStage.add(airwayHero);
  refs.airwayHero = airwayHero;

  const scopeHero = normalizeHero(byName['Laryngoscope_Macintosh_opt.glb'], 0.92);
  airwayStage.add(scopeHero);
  refs.scopeHero = scopeHero;

  const ettHero = normalizeHero(byName['Endotracheal_Tube_Cuffed_opt.glb'], 1.15);
  airwayStage.add(ettHero);
  refs.ettHero = ettHero;

  // --- POPULATE STAGE B2: 3D LUMBAR SPINE STUDIO ---
  const spineHero = normalizeHero(byName['Lumbar_Spine_3D.glb'], 1.68);
  spineHero.position.set(0.22, -0.02, 0.0);
  spineStage.add(spineHero);
  refs.spineHero = spineHero;

  // --- POPULATE STAGE B3: LIVE USG STUDIO ---
  const usgHero = normalizeHero(usgOR.clone(true), 1.65);
  usgHero.position.set(-0.95, -0.18, 0.10);
  usgStage.add(usgHero);
  refs.usgHero = usgHero;

  // --- POPULATE STAGE B4: GRAND FINALE HERO TURNTABLE ---
  const doctorFinale = doctorOR.clone(true);
  doctorFinale.position.set(0.0, 0.0, 0.0);
  finaleStage.add(doctorFinale);
  refs.doctorFinale = doctorFinale;
  refs.wheelsFinale = doctorFinale.getObjectByName('Stool_Base_Wheels');

  // Initialize at t = 0
  updateMonitorTexture(0);
  updateUsgTexture(0, 0);
  window.setTrailerTime(0);
  window.TRAILER_READY = true;
}

// =========================================================================
// UI CHOREOGRAPHY HELPER (Deterministic per exact timestamp t)
// =========================================================================
function setCardState(id, t, start, end, yShift = 22) {
  const el = document.getElementById(id);
  if (!el) return;
  const fadeIn = smoothstep(start, start + 0.55, t);
  const fadeOut = 1 - smoothstep(end - 0.45, end, t);
  const op = fadeIn * fadeOut;
  el.style.opacity = op.toFixed(4);
  if (el.classList.contains('title-center')) {
    const dy = lerp(yShift, 0, easeOutCubic(fadeIn));
    el.style.transform = `translate(-50%, calc(-50% + ${dy.toFixed(1)}px))`;
  } else {
    const dy = lerp(yShift, 0, easeOutCubic(fadeIn));
    el.style.transform = `translateY(${dy.toFixed(1)}px)`;
  }
}

function setCallout(visible, title, body, alpha = 1) {
  const box = document.getElementById('callout-box');
  box.style.opacity = (visible ? alpha : 0).toFixed(4);
  if (visible) {
    document.getElementById('callout-title').textContent = title;
    document.getElementById('callout-body').textContent = body;
  }
}

// =========================================================================
// MASTER TIMELINE CHOREOGRAPHER — window.setTrailerTime(t) [0.00 .. 60.00]
// =========================================================================
window.setTrailerTime = function setTrailerTime(t) {
  const ct = Math.max(0, Math.min(DURATION, t));

  // Progress bar + live ECG ribbon + subtle HUD vitals
  document.getElementById('progress-fill').style.width = `${(ct / DURATION) * 1280}px`;
  drawEcgRibbon(ct);
  document.getElementById('hud-hr').textContent = `HR ${Math.round(74 + Math.sin(ct * 0.9) * 2)}`;

  // Patient gentle breathing
  if (refs.patientThorax) {
    refs.patientThorax.scale.y = 1.0 + 0.035 * Math.sin(ct * 1.45);
  }

  // Update active Turkish subtitle from voTiming
  const subEl = document.getElementById('subtitle');
  let activeSub = '';
  let subAlpha = 0;
  for (const item of voTiming) {
    if (ct >= item.start - 0.15 && ct <= item.end + 0.25) {
      activeSub = item.text;
      subAlpha = smoothstep(item.start - 0.15, item.start + 0.15, ct) * (1 - smoothstep(item.end - 0.05, item.end + 0.25, ct));
      break;
    }
  }
  subEl.textContent = activeSub;
  subEl.style.opacity = subAlpha.toFixed(4);

  // Subtle dark cinema flash on major scene transitions
  const cutTimes = [6.5, 14.5, 22.5, 32.5, 40.5, 48.5, 54.5];
  let flash = 0;
  for (const cut of cutTimes) {
    const d = Math.abs(ct - cut);
    if (d < 0.22) flash = Math.max(flash, 1 - d / 0.22);
  }
  // Intro fade-in & Finale fade-out
  if (ct < 0.55) flash = Math.max(flash, 1 - smoothstep(0, 0.55, ct));
  if (ct > 58.9) flash = Math.max(flash, smoothstep(58.9, 59.95, ct));
  document.getElementById('flash-overlay').style.opacity = clamp01(flash * 0.92).toFixed(4);

  // Title cards
  setCardState('card-act1', ct, 1.35, 6.25);
  setCardState('card-act2', ct, 7.20, 14.20);
  setCardState('card-act3', ct, 14.95, 22.25);
  setCardState('card-act4', ct, 23.00, 32.25);
  setCardState('card-act5', ct, 33.00, 40.25);
  setCardState('card-act6', ct, 41.00, 48.25);
  setCardState('card-act7', ct, 48.90, 54.25);
  setCardState('card-act8', ct, 55.00, 59.85, 14);

  // Staggered case pills in Act 3
  for (let i = 1; i <= 5; i++) {
    const pEl = document.getElementById(`pill-${i}`);
    if (pEl) {
      const pOp = smoothstep(15.3 + i * 0.65, 15.8 + i * 0.65, ct) * (1 - smoothstep(21.9, 22.3, ct));
      pEl.style.opacity = pOp.toFixed(4);
      pEl.style.transform = `translateY(${lerp(14, 0, pOp).toFixed(1)}px)`;
    }
  }

  // Hide all sub-stages first, then activate the current act cleanly
  orGroup.visible = false;
  studioGroup.visible = false;
  airwayStage.visible = false;
  spineStage.visible = false;
  usgStage.visible = false;
  finaleStage.visible = false;
  orBeam.visible = false;
  setCallout(false, '', '');

  // =====================================================================
  // ACT 1 (0.0s – 6.5s): COLD OPEN — OR LIGHTS POWER ON + SLOW PUSH-IN
  // =====================================================================
  if (ct < 6.5) {
    orGroup.visible = true;
    orBeam.visible = true;
    updateMonitorTexture(ct);
    const powerOn = smoothstep(2.25, 3.15, ct);
    scene.background.setHex(0x030a10);
    scene.fog.density = lerp(0.09, 0.028, powerOn);
    hemiLight.intensity = lerp(0.08, 0.85, powerOn);
    keyLight.intensity = lerp(0.12, 1.35, powerOn);
    rimLight.intensity = lerp(0.35, 0.95, powerOn);
    spotOR.intensity = lerp(0.4, 24.0, powerOn);
    spotAccent.intensity = lerp(0.0, 4.0, powerOn);
    beamMat.opacity = 0.085 * powerOn;
    orBeam.position.set(0.0, 2.75, 0.0);

    // Doctor positioned unobtrusively near head of operating table
    if (refs.doctorOR) {
      refs.doctorOR.position.set(-2.35, 0.0, 1.95);
      refs.doctorOR.rotation.set(0, -0.65, 0);
    }

    const u = ct / 6.5;
    camera.fov = 46;
    camera.updateProjectionMatrix();
    camera.position.set(lerp(0.6, 0.0, u), lerp(2.65, 1.92, u), lerp(4.65, 3.15, easeInOutCubic(u)));
    camera.lookAt(0.0, 1.15, -0.15);
  }
  // =====================================================================
  // ACT 2 (6.5s – 14.5s): ANESTHESIA WORKSTATION, DRUG TROLLEY & PREOP!
  // =====================================================================
  else if (ct < 14.5) {
    orGroup.visible = true;
    orBeam.visible = true;
    updateMonitorTexture(ct);
    const u = (ct - 6.5) / 8.0;
    scene.background.setHex(0x071520);
    scene.fog.density = 0.020;
    hemiLight.intensity = 1.0;
    keyLight.intensity = 1.5;
    rimLight.intensity = 1.15;
    spotOR.intensity = 18.0;
    spotAccent.intensity = 5.5;
    spotAccent.position.set(-2.5, 2.3, 2.6);
    beamMat.opacity = 0.045;

    // Keep stool/doctor tucked aside so clinical workstation & medication trolley own the frame
    if (refs.doctorOR) {
      refs.doctorOR.position.set(3.8, 0.0, 3.2);
      refs.doctorOR.rotation.set(0, -2.4, 0);
    }

    // Smooth cinematic tracking glide across Anesthesia Workstation -> Medication Trolley -> Patient & IV Pole
    const glide = easeInOutCubic(u);
    camera.fov = 44;
    camera.updateProjectionMatrix();
    camera.position.set(
      lerp(-2.55, -0.45, glide),
      lerp(1.72, 1.48, glide),
      lerp(3.55, 3.35, glide)
    );
    camera.lookAt(
      lerp(-2.85, -1.25, glide),
      lerp(1.22, 1.05, glide),
      lerp(0.45, 1.25, glide)
    );

    setCallout(true, 'İLAÇ & CİHAZ YÖNETİMİ', 'Propofol • Roküronyum • Sevofluran\nVentilatör, Taze Gaz & IV Kristaloid', smoothstep(0.12, 0.28, u));
  }
  // =====================================================================
  // ACT 3 (14.5s – 22.5s): SWEEPING CRANE OVER FULL 3D OR & 5 CASES
  // =====================================================================
  else if (ct < 22.5) {
    orGroup.visible = true;
    orBeam.visible = true;
    updateMonitorTexture(ct);
    const u = (ct - 14.5) / 8.0;
    scene.fog.density = 0.020;
    hemiLight.intensity = 1.0;
    keyLight.intensity = 1.5;
    rimLight.intensity = 0.95;
    spotOR.intensity = 16.0;
    beamMat.opacity = 0.04;

    if (refs.doctorOR) {
      refs.doctorOR.position.set(-2.15, 0.0, 2.35);
      refs.doctorOR.rotation.set(0, -0.55, 0);
    }

    // Sweeping crane arc from Anesthesia Workstation -> Patient -> Live Monitor & USG Cart
    const ang = lerp(-0.82, 0.72, easeInOutCubic(u));
    camera.fov = 48;
    camera.updateProjectionMatrix();
    camera.position.set(Math.sin(ang) * 4.55, lerp(2.55, 2.05, u), Math.cos(ang) * 4.35);
    camera.lookAt(lerp(-1.2, 1.3, u), 1.05, 0.35);

    setCallout(true, '5 KLİNİK VAKA', 'Preop Kontrol → İndüksiyon →\n3D Müdahale → İdame → Ekstübasyon', smoothstep(0.10, 0.25, u));
  }
  // =====================================================================
  // ACT 4 (22.5s – 32.5s): 3D LARYNGOSCOPY, INTUBATION & AUSCULTATION!
  // =====================================================================
  else if (ct < 32.5) {
    studioGroup.visible = true;
    airwayStage.visible = true;
    const u = (ct - 22.5) / 10.0;
    scene.background.setHex(0x030c14);
    scene.fog.density = 0.030;
    hemiLight.intensity = 0.90;
    keyLight.intensity = 1.55;
    rimLight.intensity = 1.65;
    spotOR.intensity = 0;
    studioRing.position.set(0.32, -0.78, 0.0);
    studioParticles.rotation.y = ct * 0.08;

    // Showcase Airway_Larynx_3D.glb's own complete anatomical cutaway (larynx + tongue + epiglottis + blade + ETT!)
    if (refs.scopeHero) refs.scopeHero.visible = false;
    if (refs.ettHero) refs.ettHero.visible = false;

    if (refs.airwayHero) {
      refs.airwayHero.position.set(0.30, -0.05, 0.0);
      refs.airwayHero.rotation.set(0.14, lerp(-Math.PI * 0.54, -Math.PI * 0.26, easeInOutCubic(u)), 0.0);
    }

    const lift = smoothstep(0.18, 0.48, u);
    bladeLedLight.position.set(0.28, 0.16, 0.45);
    bladeLedLight.intensity = 9.0 * smoothstep(0.10, 0.32, u);

    if (refs.epiglottis) {
      refs.epiglottis.rotation.x = -0.45 * lift;
    }

    // Green confirmation glow ring when airway is secured & auscultated
    const secured = smoothstep(0.68, 0.84, u);
    vocalGlowRing.material.opacity = secured * (0.55 + 0.35 * Math.sin(ct * 8.0));
    vocalGlowRing.scale.setScalar(1.0 + secured * 0.45);
    vocalGlowRing.position.set(0.30, -0.08, 0.42);

    camera.fov = 38;
    camera.updateProjectionMatrix();
    camera.position.set(lerp(-0.10, 0.34, u), lerp(0.32, 0.08, u), lerp(2.15, 1.68, u));
    camera.lookAt(0.24, -0.04, 0.0);

    const statusMsg = u < 0.45
      ? 'Macintosh Blade • Epiglot Kaldırılıyor\nCormack-Lehane Derece I Görüş'
      : u < 0.72
      ? 'Endotrakeal Tüp İlerletiliyor...\nVokal Kordlar Geçildi'
      : '3 Nokta Oskültasyon Doğrulandı\nSağ/Sol Akciğer: Eşit • EtCO₂: Pozitif';
    setCallout(true, '3D LARİNGOSKOPİ & ENTÜBASYON', statusMsg, smoothstep(0.06, 0.18, u));
  }
  // =====================================================================
  // ACT 5 (32.5s – 40.5s): 3D LUMBAR SPINE & SPINAL ANESTHESIA!
  // =====================================================================
  else if (ct < 40.5) {
    studioGroup.visible = true;
    spineStage.visible = true;
    const u = (ct - 32.5) / 8.0;
    scene.background.setHex(0x030b16);
    scene.fog.density = 0.032;
    hemiLight.intensity = 0.75;
    keyLight.intensity = 1.45;
    rimLight.intensity = 1.65;
    spotAccent.intensity = 5.5;
    spotAccent.position.set(1.2, 0.6, 1.5);
    studioRing.position.set(0.22, -0.92, 0.0);
    studioParticles.rotation.y = -ct * 0.09;

    if (refs.spineHero) {
      refs.spineHero.rotation.y = lerp(-0.55, 0.45, easeInOutCubic(u));
    }

    // Spinal Quincke needle advances cleanly into L3-L4 interspace, hits dural click at u=0.54 (t=36.8s!)
    const adv = easeInOutCubic(smoothstep(0.08, 0.54, u));
    needleGroup.position.set(lerp(1.22, 0.40, adv), -0.06, 0.06);
    needleGroup.rotation.set(0.0, -0.12, 0.14);

    // Sparkling cyan CSF drop glow right after dural pop at t = 36.8s!
    const csf = smoothstep(0.54, 0.65, u);
    csfGlow.material.opacity = csf * (0.70 + 0.30 * Math.sin(ct * 10.0));
    csfRing.material.opacity = csf * Math.max(0, 1 - ((ct * 1.4) % 1));
    csfRing.scale.setScalar(1.0 + ((ct * 1.4) % 1) * 2.8);

    camera.fov = 40;
    camera.updateProjectionMatrix();
    camera.position.set(lerp(0.10, 0.62, u), lerp(0.32, 0.08, u), lerp(2.55, 2.05, u));
    camera.lookAt(0.32, -0.02, 0.0);

    const layerMsg = u < 0.28
      ? 'Seviye: L3–L4 İnterspinöz Aralık\nKatman: Supraspinöz Ligament'
      : u < 0.54
      ? 'Ligamentum Flavum Direnci Hissediliyor...\nSubaraknoid Aralık Hedefleniyor'
      : 'Dural Geçiş Hissedildi\nBerrak BOS Akışı Pozitif • Bupivakain Hazır';
    setCallout(true, '3D LOMBER OMURGA • SPİNAL LAB', layerMsg, smoothstep(0.06, 0.18, u));
  }
  // =====================================================================
  // ACT 6 (40.5s – 48.5s): LIVE USG FEMORAL NERVE BLOCK + COLOR & PW DOPPLER!
  // =====================================================================
  else if (ct < 48.5) {
    studioGroup.visible = true;
    usgStage.visible = true;
    const u = (ct - 40.5) / 8.0;
    updateUsgTexture(ct, u);
    scene.background.setHex(0x020912);
    scene.fog.density = 0.025;
    hemiLight.intensity = 0.85;
    keyLight.intensity = 1.45;
    rimLight.intensity = 1.55;
    spotAccent.intensity = 4.5;
    spotAccent.position.set(-0.8, 1.0, 1.8);
    studioRing.position.set(-0.95, -1.02, 0.10);
    studioParticles.rotation.y = ct * 0.06;

    if (refs.usgHero) {
      refs.usgHero.rotation.y = lerp(-0.55, 0.25, u);
    }
    // Live holographic USG display tilts smoothly toward camera
    usgPanelGroup.position.set(lerp(0.82, 0.42, easeInOutCubic(u)), 0.08, 0.18);
    usgPanelGroup.rotation.y = lerp(-0.34, -0.08, easeInOutCubic(u));

    camera.fov = 42;
    camera.updateProjectionMatrix();
    camera.position.set(lerp(-0.25, 0.25, easeInOutCubic(u)), lerp(0.28, 0.10, u), lerp(3.35, 2.42, easeInOutCubic(u)));
    camera.lookAt(lerp(0.05, 0.34, u), 0.06, 0.12);

    const usgMsg = u < 0.35
      ? 'Renkli & PW Doppler: Femoral Arter Pulsatil\nNAVEL Dizilimi Doğrulandı'
      : u < 0.62
      ? 'İn-Plane Ekojenik İğne Görüşte\nNegatif Aspirasyon: Kan Gelmedi'
      : 'Perinöral Enjeksiyon Tamamlandı\nAnekoik Donut İşareti Pozitif';
    setCallout(true, 'CANLI USG • FEMORAL SİNİR BLOĞU', usgMsg, smoothstep(0.06, 0.18, u));
  }
  // =====================================================================
  // ACT 7 (48.5s – 54.5s): BACK TO OR — LIVE MONITOR & SAFE EMERGENCE!
  // =====================================================================
  else if (ct < 54.5) {
    orGroup.visible = true;
    orBeam.visible = true;
    updateMonitorTexture(ct);
    const u = (ct - 48.5) / 6.0;
    scene.background.setHex(0x061622);
    scene.fog.density = 0.018;
    hemiLight.intensity = 1.05;
    keyLight.intensity = 1.55;
    rimLight.intensity = 1.15;
    spotOR.intensity = 18.0;
    beamMat.opacity = 0.04;

    if (refs.doctorOR) {
      refs.doctorOR.position.set(-2.35, 0.0, 2.05);
      refs.doctorOR.rotation.set(0, -0.65, 0);
    }

    // Crisp push-in toward the live glowing Patient Monitor & breathing patient (clear of IV pole!)
    const glide = easeInOutCubic(u);
    camera.fov = 42;
    camera.updateProjectionMatrix();
    camera.position.set(lerp(1.25, 2.05, glide), lerp(1.75, 1.54, glide), lerp(2.35, 1.32, glide));
    camera.lookAt(lerp(2.35, 2.95, glide), lerp(1.42, 1.52, glide), lerp(-0.05, -0.32, glide));

    setCallout(true, 'UYANDIRMA & EKSTÜBASYON', 'Sevofluran: %0 • %100 O₂ Yıkama\nSugammadeks → TOF %98 • Güvenli Ekstübasyon', smoothstep(0.08, 0.25, u));
  }
  // =====================================================================
  // ACT 8 (54.5s – 60.0s): GRAND FINALE — WIDE LUMINOUS 3D OR PULLBACK!
  // =====================================================================
  else {
    orGroup.visible = true;
    orBeam.visible = true;
    updateMonitorTexture(ct);
    const u = (ct - 54.5) / 5.5;
    scene.background.setHex(0x030c14);
    scene.fog.density = 0.022;
    hemiLight.intensity = 0.78;
    keyLight.intensity = 1.30;
    rimLight.intensity = 1.25;
    spotOR.intensity = 22.0;
    spotOR.position.set(0.0, 4.9, 0.0);
    spotOR.target.position.set(0.0, 1.0, 0.0);
    orBeam.position.set(0.0, 2.75, 0.0);
    beamMat.opacity = 0.075 * (1 - smoothstep(0.85, 1.0, u));

    if (refs.doctorOR) {
      refs.doctorOR.position.set(-2.25, 0.0, 2.25);
      refs.doctorOR.rotation.set(0, -0.6, 0);
    }

    // Majestic slow wide crane pullback over the complete 3D operating room
    camera.fov = 48;
    camera.updateProjectionMatrix();
    camera.position.set(lerp(-0.45, 0.35, easeInOutCubic(u)), lerp(2.05, 2.55, u), lerp(3.45, 4.75, easeOutCubic(u)));
    camera.lookAt(0.0, 1.15, -0.15);
  }

  renderer.render(scene, camera);
};

initAll().catch((err) => {
  console.error('TRAILER_INIT_ERROR:', err);
  window.TRAILER_ERROR = String(err);
});
