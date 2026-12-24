#!/usr/bin/env python3
"""
Builds the 60.00-second stereo cinematic audio master for Anestezi Simülatörü 3D (v3.1) Promo Video:
  1. Generates 8 studio-quality Turkish neural voiceover lines via edge-tts (tr-TR-AhmetNeural)
  2. Synthesizes a 60s 48kHz stereo cinematic medical-tech electronic score (pads, pulse arpeggio, heartbeat kick, risers, drops)
  3. Synthesizes authentic clinical SFX synced to the storyboard (SpO2 monitor chimes, surgical light click,
     rolling stool rubber casters, UI chimes, lung auscultation breath, spinal dural pop + CSF shimmer,
     pulsatile Color Doppler arterial whoosh)
  4. Applies smooth automatic voiceover sidechain ducking + gentle broadcast limiter -> master_audio.wav
"""
import asyncio
import json
import math
import os
import subprocess
import wave
import numpy as np

SR = 48000
DURATION = 60.0
N = int(SR * DURATION)
OUT_DIR = "/home/antigravity/AnesthesiaSimulator3D/promo_video"
VO_DIR = os.path.join(OUT_DIR, "vo_clips")
os.makedirs(VO_DIR, exist_ok=True)

# 8 storyboard acts with crisp, punchy Turkish trailer script
VO_LINES = [
    # (id, start_sec, max_end_sec, text)
    ("act1", 1.15, 6.20, "Ameliyathanenin ışıkları yandığında... bütün kritik kararlar senin elinde."),
    ("act2", 7.30, 14.10, "Önce tekerlekli taburene otur. Çünkü gerçek bir anestezici, ameliyathaneyi taburesinden yönetir."),
    ("act3", 15.10, 22.10, "Beş farklı klinik staj vakası. Preoperatif değerlendirmeden, güvenli uyandırmaya kadar gerçek akış."),
    ("act4", 23.20, 32.10, "Üç boyutlu laringoskopiyle vokal kordları gör, tüpü güvenle ilerlet ve üç nokta oskültasyonla doğrula."),
    ("act5", 33.15, 40.10, "Üç boyutlu lomber omurgada katman direncini hisset, beyin omurilik sıvısını yakala ve bloğu yönet."),
    ("act6", 41.20, 48.10, "Canlı ultrason ve Renkli Doppler rehberliğinde femoral siniri hedefle, iğneni görerek anekoik yayılımı izle."),
    ("act7", 49.05, 54.15, "Puan baskısı olmadan, hoca gözetiminde pratik yap. Hastanı güvenle uyandır."),
    ("act8", 55.20, 59.40, "Anestezi Simülatörü 3D. Şimdi cebinde."),
]


async def generate_vo_clips():
    import edge_tts
    meta = []
    for cid, start_s, max_end_s, text in VO_LINES:
        mp3_path = os.path.join(VO_DIR, f"{cid}.mp3")
        wav_path = os.path.join(VO_DIR, f"{cid}.wav")
        comm = edge_tts.Communicate(text, voice="tr-TR-AhmetNeural", rate="+4%", pitch="-3Hz")
        await comm.save(mp3_path)
        # Convert to 48kHz mono PCM wav, trim trailing silence slightly
        subprocess.run([
            "ffmpeg", "-y", "-loglevel", "error", "-i", mp3_path,
            "-af", "silenceremove=start_periods=1:start_silence=0.05:start_threshold=-45dB,areverse,silenceremove=start_periods=1:start_silence=0.08:start_threshold=-45dB,areverse,highpass=f=75,acompressor=threshold=-16dB:ratio=3:attack=8:release=80",
            "-ar", str(SR), "-ac", "1", "-c:a", "pcm_s16le", wav_path
        ], check=True)
        with wave.open(wav_path, "rb") as wf:
            dur = wf.getnframes() / float(wf.getframerate())
        avail = max_end_s - start_s
        # If slightly longer than window, apply subtle atempo so it fits cleanly!
        if dur > avail:
            tempo = min(1.22, (dur / avail) * 1.03)
            tmp_wav = wav_path + ".spd.wav"
            subprocess.run([
                "ffmpeg", "-y", "-loglevel", "error", "-i", wav_path,
                "-af", f"atempo={tempo:.4f}",
                "-ar", str(SR), "-ac", "1", "-c:a", "pcm_s16le", tmp_wav
            ], check=True)
            os.replace(tmp_wav, wav_path)
            with wave.open(wav_path, "rb") as wf:
                dur = wf.getnframes() / float(wf.getframerate())
        print(f"VO {cid}: start={start_s:.2f}s dur={dur:.2f}s end={start_s+dur:.2f}s (max {max_end_s:.2f}s)")
        meta.append({"id": cid, "start": start_s, "end": start_s + dur, "text": text, "wav": wav_path})
    return meta


def load_wav_mono(path):
    with wave.open(path, "rb") as wf:
        raw = wf.readframes(wf.getnframes())
    return np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0


def add_stereo(buf_l, buf_r, start_sec, sig_l, sig_r=None, gain=1.0):
    if sig_r is None:
        sig_r = sig_l
    i0 = int(start_sec * SR)
    if i0 >= N:
        return
    i1 = min(N, i0 + len(sig_l))
    if i1 <= i0:
        return
    ln = i1 - i0
    buf_l[i0:i1] += sig_l[:ln] * gain
    buf_r[i0:i1] += sig_r[:ln] * gain


def midi_to_hz(m):
    return 440.0 * (2.0 ** ((m - 69.0) / 12.0))


def synth_pad_chord(notes_midi, dur, detune=0.0035):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    env = np.minimum(1.0, t / 0.65) * np.minimum(1.0, (dur - t) / 0.85)
    env = env * env * (3.0 - 2.0 * env)
    sig_l = np.zeros_like(t)
    sig_r = np.zeros_like(t)
    for idx, m in enumerate(notes_midi):
        f = midi_to_hz(m)
        w1 = np.sin(2 * np.pi * f * (1.0 - detune) * t)
        w2 = np.sin(2 * np.pi * f * (1.0 + detune) * t)
        w3 = 0.35 * np.sin(2 * np.pi * f * 2.0 * t + idx)
        w4 = 0.14 * np.sin(2 * np.pi * f * 3.0 * t + 0.5)
        sig_l += (w1 + 0.6 * w2 + w3 + w4) / len(notes_midi)
        sig_r += (0.6 * w1 + w2 + w3 - w4) / len(notes_midi)
    # Gentle slow shimmer LFO
    lfo = 0.86 + 0.14 * np.sin(2 * np.pi * 0.35 * t)
    return sig_l * env * lfo, sig_r * env * lfo


def synth_kick(dur=0.28):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    freq = 44.0 + 115.0 * np.exp(-t * 34.0)
    phase = 2.0 * np.pi * np.cumsum(freq) / SR
    env = np.exp(-t * 11.5)
    click = np.exp(-t * 160.0) * 0.35
    return np.tanh((np.sin(phase) + click) * 1.4) * env


def synth_sub_drop(dur=1.9, f_start=92.0, f_end=34.0):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    freq = f_end + (f_start - f_end) * np.exp(-t * 2.6)
    phase = 2.0 * np.pi * np.cumsum(freq) / SR
    env = np.minimum(1.0, t / 0.015) * np.exp(-t * 1.85)
    return np.tanh(np.sin(phase) * 1.55) * env


def synth_riser(dur=1.8):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    u = t / dur
    rng = np.random.default_rng(42)
    noise = rng.standard_normal(len(t)).astype(np.float32)
    # Moving resonant sine + filtered air sweep
    freq = 160.0 * (2.0 ** (u * 3.2))
    phase = 2.0 * np.pi * np.cumsum(freq) / SR
    tone = np.sin(phase) * 0.25 + np.sin(phase * 1.5) * 0.12
    # Simple moving average HP/LP difference for whoosh
    k = np.ones(12, dtype=np.float32) / 12.0
    smooth = np.convolve(noise, k, mode="same")
    air = (noise - smooth) * 0.22 * (u ** 2.2)
    env = (u ** 2.1) * np.minimum(1.0, (dur - t) / 0.04)
    return (tone + air) * env


def synth_spo2_beep(freq=760.0, dur=0.14):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    env = np.minimum(1.0, t / 0.008) * np.exp(-t * 26.0)
    return (np.sin(2 * np.pi * freq * t) + 0.18 * np.sin(4 * np.pi * freq * t)) * env


def synth_chime(midi_note, dur=0.45):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    f = midi_to_hz(midi_note)
    env = np.minimum(1.0, t / 0.006) * np.exp(-t * 7.5)
    return (0.7 * np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * f * 2.0 * t) + 0.1 * np.sin(2 * np.pi * f * 3.0 * t)) * env


def synth_stool_roll(dur=3.8):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    rng = np.random.default_rng(77)
    n = rng.standard_normal(len(t)).astype(np.float32)
    # Lowpass rubber rolling rumble + floor tile seams
    k = np.hanning(95).astype(np.float32)
    k /= k.sum()
    rumble = np.convolve(n, k, mode="same") * 2.8
    swivel = 0.20 * np.sin(2 * np.pi * (48.0 + 18.0 * np.sin(2 * np.pi * 1.4 * t)) * t)
    seams = 0.30 * (np.maximum(0.0, np.sin(2 * np.pi * 2.4 * t)) ** 18) * np.sin(2 * np.pi * 115.0 * t)
    env = np.minimum(1.0, t / 0.45) * np.minimum(1.0, (dur - t) / 0.65)
    sig = (rumble + swivel + seams) * env
    # Subtle stereo pan from left to right as doctor rolls across frame!
    pan = np.linspace(0.25, 0.85, len(t), dtype=np.float32)
    return sig * np.sqrt(1.0 - pan), sig * np.sqrt(pan)


def synth_breath(dur=1.15):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    rng = np.random.default_rng(99)
    n = rng.standard_normal(len(t)).astype(np.float32)
    # Bandpass soft vesicular lung sound
    k1 = np.hanning(45).astype(np.float32); k1 /= k1.sum()
    k2 = np.hanning(180).astype(np.float32); k2 /= k2.sum()
    bp = np.convolve(n, k1, mode="same") - np.convolve(n, k2, mode="same")
    env = np.sin(np.pi * (t / dur)) ** 1.6
    return bp * env * 2.2


def synth_dural_pop():
    dur = 0.55
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    # Tactile pop at t=0 + crystalline CSF drop chime at t=0.14
    pop = np.sin(2 * np.pi * (160.0 * np.exp(-t * 24.0)) * t) * np.exp(-t * 36.0)
    t2 = np.maximum(0.0, t - 0.14)
    chime = (t >= 0.14) * np.sin(2 * np.pi * 1318.5 * t2) * np.exp(-t2 * 10.0) * 0.45
    chime2 = (t >= 0.24) * np.sin(2 * np.pi * 1760.0 * np.maximum(0.0, t - 0.24)) * np.exp(-np.maximum(0.0, t - 0.24) * 9.0) * 0.35
    return pop * 0.9 + chime + chime2


def synth_doppler_pulse(dur=0.82):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    rng = np.random.default_rng(123)
    n = rng.standard_normal(len(t)).astype(np.float32)
    k = np.hanning(24).astype(np.float32); k /= k.sum()
    whoosh_noise = np.convolve(n, k, mode="same") * 1.9
    # Arterial triphasic systolic + diastolic envelope
    sys_env = np.exp(-((t - 0.14) / 0.085) ** 2)
    dia_env = 0.45 * np.exp(-((t - 0.38) / 0.12) ** 2)
    env = sys_env + dia_env
    # Pitch-swept Doppler tone
    freq = 210.0 + 340.0 * sys_env + 110.0 * dia_env
    phase = 2.0 * np.pi * np.cumsum(freq) / SR
    tone = np.sin(phase) * 0.28 + whoosh_noise * 0.72
    return tone * env


def build_master_audio(vo_meta):
    music_l = np.zeros(N, dtype=np.float32)
    music_r = np.zeros(N, dtype=np.float32)
    sfx_l = np.zeros(N, dtype=np.float32)
    sfx_r = np.zeros(N, dtype=np.float32)
    vo_l = np.zeros(N, dtype=np.float32)
    vo_r = np.zeros(N, dtype=np.float32)

    # 1. CINEMATIC PAD CHORD PROGRESSION (Dm -> Bb -> F -> C -> Gm -> Dm -> Bb -> C -> Dm/D5 Finale)
    chords = [
        (0.4,  6.5,  [50, 57, 62, 65], 0.22),  # Act 1: Dm atmospheric mystery
        (6.4,  8.3,  [46, 53, 58, 62], 0.24),  # Act 2: Bbmaj7 warm stride
        (14.4, 8.3,  [48, 53, 57, 64], 0.25),  # Act 3: Fmaj7 uplifting clinical
        (22.4, 10.3, [48, 55, 60, 62], 0.26),  # Act 4: Csus2 focus/precision (3D intubation)
        (32.4, 8.3,  [43, 50, 55, 58], 0.26),  # Act 5: Gm7 precision (3D spine)
        (40.4, 8.3,  [46, 53, 58, 65], 0.27),  # Act 6: Bbadd9 high-tech (USG Doppler)
        (48.4, 6.4,  [48, 55, 60, 64], 0.29),  # Act 7: C major inspiring lift
        (54.4, 5.5,  [50, 57, 62, 66, 69], 0.30),  # Act 8: D major triumphant resolve!
    ]
    for s0, d, notes, g in chords:
        pl, pr = synth_pad_chord(notes, d)
        add_stereo(music_l, music_r, s0, pl, pr, gain=g)

    # 2. DRIVING MEDICAL-TECH PULSE ARPEGGIO & HEARTBEAT KICK (110 BPM, beat = 0.54545s)
    beat = 60.0 / 110.0
    arp_scales = [
        (6.5,  14.5, [62, 65, 69, 70, 69, 65, 62, 58]),
        (14.5, 22.5, [65, 69, 72, 74, 72, 69, 65, 60]),
        (22.5, 32.5, [60, 62, 67, 72, 67, 62, 60, 55]),
        (32.5, 40.5, [55, 58, 62, 67, 62, 58, 55, 50]),
        (40.5, 48.5, [58, 62, 65, 70, 65, 62, 58, 53]),
        (48.5, 54.5, [60, 64, 67, 72, 74, 72, 67, 64]),
    ]
    kick = synth_kick()
    step = beat * 0.5  # eighth notes
    for t_start, t_end, pattern in arp_scales:
        t_cur = t_start
        idx = 0
        while t_cur < t_end - 0.05:
            # Subtle plucky synth arp alternating stereo L/R
            note = pattern[idx % len(pattern)]
            pl = synth_chime(note, dur=0.22)
            pan = 0.35 if (idx % 2 == 0) else 0.65
            add_stereo(music_l, music_r, t_cur, pl * (1.0 - pan), pl * pan, gain=0.115)
            # Deep heartbeat double-kick every 2 beats
            if idx % 4 == 0:
                add_stereo(music_l, music_r, t_cur, kick, kick, gain=0.34)
                add_stereo(music_l, music_r, t_cur + 0.16, kick, kick, gain=0.17)
            t_cur += step
            idx += 1

    # 3. CINEMATIC TRANSITION RISERS & SUB-BASS DROPS AT ACT CUTS
    drops = [2.4, 6.5, 14.5, 22.5, 32.5, 40.5, 48.5, 54.5]
    riser_short = synth_riser(1.4)
    drop_wave = synth_sub_drop(1.7)
    for dt in drops:
        if dt >= 6.0:
            add_stereo(music_l, music_r, dt - 1.4, riser_short, riser_short, gain=0.24)
        add_stereo(music_l, music_r, dt, drop_wave, drop_wave, gain=0.38 if dt in (6.5, 22.5, 54.5) else 0.28)

    # 4. AUTHENTIC CLINICAL SOUND EFFECTS (Synced to 3D Actions!)
    # Act 1: Cold open monitor pulse beeps + surgical light relay click
    for bt in [0.45, 1.25, 2.05]:
        add_stereo(sfx_l, sfx_r, bt, synth_spo2_beep(760.0), gain=0.30)
    # Surgical light power-on crisp click at 2.40s
    t_clk = np.linspace(0, 0.06, int(SR * 0.06), endpoint=False, dtype=np.float32)
    clk = np.sin(2 * np.pi * 880.0 * t_clk) * np.exp(-t_clk * 95.0)
    add_stereo(sfx_l, sfx_r, 2.38, clk, gain=0.35)

    # Act 2: Rolling stool rubber casters gliding across glossy OR floor!
    sr_l, sr_r = synth_stool_roll(4.2)
    add_stereo(sfx_l, sfx_r, 6.85, sr_l, sr_r, gain=0.42)

    # Act 3: 4 subtle UI badge chimes for the 5 cases
    for i, ct in enumerate([16.0, 17.2, 18.4, 19.6]):
        add_stereo(sfx_l, sfx_r, ct, synth_chime(74 + i * 2, dur=0.32), gain=0.18)

    # Act 4: Ventilator / lung auscultation breaths as ETT secures trachea!
    br = synth_breath(1.1)
    add_stereo(sfx_l, sfx_r, 28.4, br, gain=0.34)
    add_stereo(sfx_l, sfx_r, 30.1, br, gain=0.30)
    add_stereo(sfx_l, sfx_r, 31.4, synth_chime(79, dur=0.4), gain=0.22)

    # Act 5: Spinal needle ligamentum flavum / dural tactile pop + CSF shimmer!
    add_stereo(sfx_l, sfx_r, 36.8, synth_dural_pop(), gain=0.40)

    # Act 6: Live Color Doppler arterial pulsing whooshes!
    dp = synth_doppler_pulse(0.80)
    for dt in [41.6, 42.45, 43.3, 44.15, 45.0, 45.85, 46.7]:
        add_stereo(sfx_l, sfx_r, dt, dp, gain=0.26)
    add_stereo(sfx_l, sfx_r, 47.4, synth_chime(81, dur=0.45), gain=0.20)

    # Act 7: Stool glide to monitor + reassuring SpO2 chime
    sr2_l, sr2_r = synth_stool_roll(2.4)
    add_stereo(sfx_l, sfx_r, 48.9, sr2_l, sr2_r, gain=0.26)
    add_stereo(sfx_l, sfx_r, 52.8, synth_spo2_beep(790.0), gain=0.24)

    # Act 8: Final reassuring double pulse chime & grand fadeout
    add_stereo(sfx_l, sfx_r, 57.6, synth_spo2_beep(785.0), gain=0.22)
    add_stereo(sfx_l, sfx_r, 58.45, synth_spo2_beep(810.0), gain=0.18)

    # 5. PLACE TURKISH NEURAL VOICEOVER & BUILD SMOOTH SIDECHAIN DUCKING ENVELOPE
    vo_activity = np.zeros(N, dtype=np.float32)
    for item in vo_meta:
        w = load_wav_mono(item["wav"])
        # Normalize each voice clip cleanly
        peak = np.max(np.abs(w)) + 1e-6
        w = w / peak * 0.86
        add_stereo(vo_l, vo_r, item["start"], w, w, gain=1.0)
        i0 = max(0, int((item["start"] - 0.12) * SR))
        i1 = min(N, int((item["end"] + 0.18) * SR))
        vo_activity[i0:i1] = 1.0

    # Smooth sidechain envelope (~150ms attack/release) so music ducks smoothly by -6.5 dB under voiceover
    win = np.hanning(int(SR * 0.28)).astype(np.float32)
    win /= win.sum()
    smooth_act = np.convolve(vo_activity, win, mode="same")
    duck = 1.0 - 0.52 * np.clip(smooth_act, 0.0, 1.0)

    mix_l = music_l * duck + sfx_l * (0.75 + 0.25 * duck) + vo_l
    mix_r = music_r * duck + sfx_r * (0.75 + 0.25 * duck) + vo_r

    # Clean fade-in (0.2s) and fade-out (1.6s at end of 60s)
    fi = int(0.20 * SR)
    fo = int(1.60 * SR)
    mix_l[:fi] *= np.linspace(0.0, 1.0, fi, dtype=np.float32)
    mix_r[:fi] *= np.linspace(0.0, 1.0, fi, dtype=np.float32)
    mix_l[-fo:] *= np.linspace(1.0, 0.0, fo, dtype=np.float32)
    mix_r[-fo:] *= np.linspace(1.0, 0.0, fo, dtype=np.float32)

    # Warm broadcast soft-clip limiter & -1 dB ceiling
    mix_l = np.tanh(mix_l * 1.12) * 0.90
    mix_r = np.tanh(mix_r * 1.12) * 0.90

    stereo = np.empty(N * 2, dtype=np.int16)
    stereo[0::2] = np.clip(mix_l * 32767.0, -32767, 32767).astype(np.int16)
    stereo[1::2] = np.clip(mix_r * 32767.0, -32767, 32767).astype(np.int16)

    wav_out = os.path.join(OUT_DIR, "master_audio.wav")
    with wave.open(wav_out, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(stereo.tobytes())
    print(f"Master audio saved: {wav_out} ({os.path.getsize(wav_out) / (1024*1024):.2f} MB, 60.00s)")

    with open(os.path.join(OUT_DIR, "vo_timing.json"), "w", encoding="utf-8") as f:
        json.dump(vo_meta, f, ensure_ascii=False, indent=2)


if __name__ == "__main__":
    meta = asyncio.run(generate_vo_clips())
    build_master_audio(meta)
