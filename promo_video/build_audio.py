#!/usr/bin/env python3
"""
Builds a pure, voice-free 60.00-second stereo cinematic music + clinical SFX master
for Anestezi Simülatörü 3D (v3.1) Promo Video (Apple Keynote / AAA Trailer style — zero AI voice!):
  - Lush stereo cinematic synth-orchestral pads & harmonic progression
  - Driving 110 BPM medical-tech groove (deep sub-bassline, heartbeat kick, crisp snare/hats, crystalline arpeggio, lead motif)
  - Subtle stereo shimmer delay/reverb for wide cinema depth
  - Authentic clinical SFX synced to exact 3D visual beats:
      * SpO2 monitor chimes, surgical lamp relay click, stereo-panned 5-caster rolling stool glide,
        5 ascending case-pill chimes, vesicular lung auscultation breaths, spinal dural pop + CSF crystal shimmer,
        pulsatile arterial Color Doppler whoosh
  - Broadcast mastering limiter (~ -13.5 dB LUFS equivalent, zero clipping) -> master_audio.wav
"""
import os
import wave
import numpy as np

SR = 48000
DURATION = 60.0
N = int(SR * DURATION)
OUT_DIR = "/home/antigravity/AnesthesiaSimulator3D/promo_video"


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


def apply_stereo_shimmer_reverb(sig_l, sig_r, wet=0.26):
    """Lightweight multi-tap stereo reverb/delay for lush cinema width."""
    out_l = sig_l.copy()
    out_r = sig_r.copy()
    taps = [
        (0.083, 0.34, True),
        (0.149, 0.25, False),
        (0.241, 0.19, True),
        (0.373, 0.13, False),
        (0.541, 0.08, True),
    ]
    for delay_s, g, cross in taps:
        d = int(delay_s * SR)
        if d < len(sig_l):
            if cross:
                out_l[d:] += sig_r[:-d] * (g * wet)
                out_r[d:] += sig_l[:-d] * (g * wet)
            else:
                out_l[d:] += sig_l[:-d] * (g * wet)
                out_r[d:] += sig_r[:-d] * (g * wet)
    return out_l, out_r


def synth_lush_pad(notes_midi, dur, detune=0.0042):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    env = np.minimum(1.0, t / 0.70) * np.minimum(1.0, (dur - t) / 0.90)
    env = env * env * (3.0 - 2.0 * env)
    sig_l = np.zeros_like(t)
    sig_r = np.zeros_like(t)
    for idx, m in enumerate(notes_midi):
        f = midi_to_hz(m)
        # Warm analog strings/pad harmonics (soft saw approximation)
        w1 = np.sin(2 * np.pi * f * (1.0 - detune) * t)
        w2 = np.sin(2 * np.pi * f * (1.0 + detune) * t)
        w3 = 0.42 * np.sin(2 * np.pi * f * 2.0 * t + idx * 0.7)
        w4 = 0.18 * np.sin(2 * np.pi * f * 3.0 * t + idx * 1.1)
        w5 = 0.08 * np.sin(2 * np.pi * f * 4.0 * t)
        sig_l += (w1 + 0.55 * w2 + w3 + w4 + w5) / len(notes_midi)
        sig_r += (0.55 * w1 + w2 + w3 - w4 + w5) / len(notes_midi)
    lfo = 0.88 + 0.12 * np.sin(2 * np.pi * 0.40 * t)
    return sig_l * env * lfo, sig_r * env * lfo


def synth_bass_note(midi_note, dur):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    f = midi_to_hz(midi_note)
    env = np.minimum(1.0, t / 0.012) * np.exp(-t * 3.2) * np.minimum(1.0, (dur - t) / 0.03)
    # Deep sub + warm punchy octave harmonic
    sig = 0.78 * np.sin(2 * np.pi * f * t) + 0.32 * np.sin(2 * np.pi * f * 2.0 * t) + 0.10 * np.sin(2 * np.pi * f * 3.0 * t)
    return np.tanh(sig * 1.35) * env


def synth_lead_bell(midi_note, dur=0.55):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    f = midi_to_hz(midi_note)
    env = np.minimum(1.0, t / 0.008) * np.exp(-t * 4.2)
    sig = (
        0.65 * np.sin(2 * np.pi * f * t)
        + 0.28 * np.sin(2 * np.pi * f * 2.0 * t) * np.exp(-t * 6.0)
        + 0.12 * np.sin(2 * np.pi * f * 3.0 * t) * np.exp(-t * 9.0)
    )
    return sig * env


def synth_kick(dur=0.28):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    freq = 44.0 + 125.0 * np.exp(-t * 36.0)
    phase = 2.0 * np.pi * np.cumsum(freq) / SR
    env = np.exp(-t * 11.0)
    click = np.exp(-t * 170.0) * 0.40
    return np.tanh((np.sin(phase) + click) * 1.45) * env


def synth_hihat(dur=0.055, open_hat=False):
    d = 0.14 if open_hat else dur
    t = np.linspace(0, d, int(SR * d), endpoint=False, dtype=np.float32)
    rng = np.random.default_rng(101 if open_hat else 202)
    n = rng.standard_normal(len(t)).astype(np.float32)
    # Highpass crisp metallic shimmer
    hp = n - np.convolve(n, np.ones(6, dtype=np.float32) / 6.0, mode="same")
    env = np.exp(-t * (18.0 if open_hat else 68.0))
    return hp * env


def synth_snare_clap(dur=0.18):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    rng = np.random.default_rng(303)
    n = rng.standard_normal(len(t)).astype(np.float32)
    k = np.hanning(18).astype(np.float32); k /= k.sum()
    bp = n - np.convolve(n, k, mode="same")
    body = np.sin(2 * np.pi * 195.0 * np.exp(-t * 12.0) * t) * np.exp(-t * 28.0) * 0.45
    env = np.exp(-t * 22.0)
    return (bp * 0.65 + body) * env


def synth_sub_drop(dur=1.9, f_start=96.0, f_end=33.0):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    freq = f_end + (f_start - f_end) * np.exp(-t * 2.5)
    phase = 2.0 * np.pi * np.cumsum(freq) / SR
    env = np.minimum(1.0, t / 0.012) * np.exp(-t * 1.75)
    return np.tanh(np.sin(phase) * 1.6) * env


def synth_riser(dur=1.55):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    u = t / dur
    rng = np.random.default_rng(42)
    noise = rng.standard_normal(len(t)).astype(np.float32)
    freq = 155.0 * (2.0 ** (u * 3.3))
    phase = 2.0 * np.pi * np.cumsum(freq) / SR
    tone = np.sin(phase) * 0.28 + np.sin(phase * 1.5) * 0.14
    smooth = np.convolve(noise, np.ones(10, dtype=np.float32) / 10.0, mode="same")
    air = (noise - smooth) * 0.28 * (u ** 2.0)
    env = (u ** 2.0) * np.minimum(1.0, (dur - t) / 0.035)
    return (tone + air) * env


def synth_spo2_beep(freq=765.0, dur=0.14):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    env = np.minimum(1.0, t / 0.007) * np.exp(-t * 25.0)
    return (np.sin(2 * np.pi * freq * t) + 0.18 * np.sin(4 * np.pi * freq * t)) * env


def synth_chime(midi_note, dur=0.40):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    f = midi_to_hz(midi_note)
    env = np.minimum(1.0, t / 0.005) * np.exp(-t * 7.2)
    return (0.72 * np.sin(2 * np.pi * f * t) + 0.24 * np.sin(2 * np.pi * f * 2.0 * t) + 0.10 * np.sin(2 * np.pi * f * 3.0 * t)) * env


def synth_stool_roll(dur=4.0):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    rng = np.random.default_rng(77)
    n = rng.standard_normal(len(t)).astype(np.float32)
    k = np.hanning(95).astype(np.float32); k /= k.sum()
    rumble = np.convolve(n, k, mode="same") * 3.0
    swivel = 0.22 * np.sin(2 * np.pi * (48.0 + 18.0 * np.sin(2 * np.pi * 1.4 * t)) * t)
    seams = 0.34 * (np.maximum(0.0, np.sin(2 * np.pi * 2.5 * t)) ** 18) * np.sin(2 * np.pi * 118.0 * t)
    env = np.minimum(1.0, t / 0.40) * np.minimum(1.0, (dur - t) / 0.60)
    sig = (rumble + swivel + seams) * env
    pan = np.linspace(0.20, 0.82, len(t), dtype=np.float32)
    return sig * np.sqrt(1.0 - pan), sig * np.sqrt(pan)


def synth_breath(dur=1.15):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    rng = np.random.default_rng(99)
    n = rng.standard_normal(len(t)).astype(np.float32)
    k1 = np.hanning(45).astype(np.float32); k1 /= k1.sum()
    k2 = np.hanning(180).astype(np.float32); k2 /= k2.sum()
    bp = np.convolve(n, k1, mode="same") - np.convolve(n, k2, mode="same")
    env = np.sin(np.pi * (t / dur)) ** 1.5
    return bp * env * 2.5


def synth_dural_pop():
    dur = 0.65
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    pop = np.sin(2 * np.pi * (165.0 * np.exp(-t * 24.0)) * t) * np.exp(-t * 34.0)
    t2 = np.maximum(0.0, t - 0.13)
    t3 = np.maximum(0.0, t - 0.23)
    t4 = np.maximum(0.0, t - 0.33)
    c1 = (t >= 0.13) * np.sin(2 * np.pi * 1174.7 * t2) * np.exp(-t2 * 9.5) * 0.42
    c2 = (t >= 0.23) * np.sin(2 * np.pi * 1480.0 * t3) * np.exp(-t3 * 9.0) * 0.38
    c3 = (t >= 0.33) * np.sin(2 * np.pi * 1760.0 * t4) * np.exp(-t4 * 8.0) * 0.34
    return pop * 0.95 + c1 + c2 + c3


def synth_doppler_pulse(dur=0.80):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
    rng = np.random.default_rng(123)
    n = rng.standard_normal(len(t)).astype(np.float32)
    k = np.hanning(24).astype(np.float32); k /= k.sum()
    whoosh_noise = np.convolve(n, k, mode="same") * 2.1
    sys_env = np.exp(-((t - 0.14) / 0.085) ** 2)
    dia_env = 0.45 * np.exp(-((t - 0.38) / 0.12) ** 2)
    env = sys_env + dia_env
    freq = 210.0 + 350.0 * sys_env + 115.0 * dia_env
    phase = 2.0 * np.pi * np.cumsum(freq) / SR
    return (np.sin(phase) * 0.30 + whoosh_noise * 0.75) * env


def build_pure_cinema_audio():
    dry_l = np.zeros(N, dtype=np.float32)
    dry_r = np.zeros(N, dtype=np.float32)
    wet_l = np.zeros(N, dtype=np.float32)
    wet_r = np.zeros(N, dtype=np.float32)
    sfx_l = np.zeros(N, dtype=np.float32)
    sfx_r = np.zeros(N, dtype=np.float32)

    # 1. LUSH STEREO CINEMATIC CHORD PADS (Richer now with no voiceover to duck around!)
    chords = [
        (0.3,  6.5,  [50, 57, 62, 65],     0.28),  # Act 1: Dm dark atmospheric intro
        (6.4,  8.3,  [46, 53, 58, 62, 69], 0.32),  # Act 2: Bbmaj9 confident stride
        (14.4, 8.3,  [48, 53, 57, 64, 72], 0.33),  # Act 3: Fmaj7 bright clinical sweep
        (22.4, 10.3, [48, 55, 60, 62, 67], 0.33),  # Act 4: Csus2 laser focus (3D airway)
        (32.4, 8.3,  [43, 50, 55, 58, 65], 0.33),  # Act 5: Gm7 precision (3D spine)
        (40.4, 8.3,  [46, 53, 58, 65, 70], 0.34),  # Act 6: Bbadd9 high-tech (USG Doppler)
        (48.4, 6.4,  [48, 55, 60, 64, 72], 0.37),  # Act 7: C major inspiring lift
        (54.4, 5.5,  [50, 57, 62, 66, 69, 74], 0.42),  # Act 8: D major grand finale bloom!
    ]
    for s0, d, notes, g in chords:
        pl, pr = synth_lush_pad(notes, d)
        add_stereo(wet_l, wet_r, s0, pl, pr, gain=g)

    # 2. DRIVING 110 BPM MEDICAL-TECH GROOVE (Deep bassline + heartbeat kick + soft clap + crisp hats + arpeggio!)
    beat = 60.0 / 110.0  # 0.54545s
    step = beat * 0.5    # eighth notes
    kick = synth_kick()
    snare = synth_snare_clap()
    hat_c = synth_hihat(open_hat=False)
    hat_o = synth_hihat(open_hat=True)

    sections = [
        # (t_start, t_end, bass_root_midi, arp_notes, lead_melody_notes)
        (6.5,  14.5, 34, [62, 65, 69, 70, 69, 65, 62, 58], [74, 0, 77, 0, 74, 72, 70, 0]),
        (14.5, 22.5, 41, [65, 69, 72, 74, 72, 69, 65, 60], [77, 0, 81, 0, 79, 77, 74, 0]),
        (22.5, 32.5, 36, [60, 62, 67, 72, 67, 62, 60, 55], [72, 0, 74, 0, 79, 77, 74, 0]),
        (32.5, 40.5, 31, [55, 58, 62, 67, 62, 58, 55, 50], [70, 0, 74, 0, 77, 74, 70, 0]),
        (40.5, 48.5, 34, [58, 62, 65, 70, 65, 62, 58, 53], [74, 0, 77, 0, 82, 79, 77, 0]),
        (48.5, 54.5, 36, [60, 64, 67, 72, 74, 72, 67, 64], [79, 0, 84, 0, 81, 79, 76, 0]),
    ]

    for t_start, t_end, bass_m, arp_pat, lead_pat in sections:
        t_cur = t_start
        idx = 0
        while t_cur < t_end - 0.05:
            # Crystalline stereo arpeggio
            arp_n = arp_pat[idx % len(arp_pat)]
            pl = synth_chime(arp_n, dur=0.26)
            pan = 0.28 if (idx % 2 == 0) else 0.72
            add_stereo(wet_l, wet_r, t_cur, pl * (1.0 - pan), pl * pan, gain=0.17)

            # Driving pulsing bassline on beats
            if idx % 2 == 0:
                bm = bass_m if (idx % 8 < 6) else bass_m + 2
                bn = synth_bass_note(bm, dur=step * 1.8)
                add_stereo(dry_l, dry_r, t_cur, bn, bn, gain=0.28)

            # Heartbeat kick + crisp electronic snare/hat groove
            if idx % 4 == 0:
                add_stereo(dry_l, dry_r, t_cur, kick, kick, gain=0.40)
                add_stereo(dry_l, dry_r, t_cur + 0.16, kick, kick, gain=0.18)
            if idx % 4 == 2:
                add_stereo(dry_l, dry_r, t_cur, snare, snare, gain=0.16)
            if idx % 2 == 1:
                add_stereo(dry_l, dry_r, t_cur, hat_o if (idx % 8 == 7) else hat_c, gain=0.075)

            # Expressive melodic synth bell motif every 2 steps (carries the emotional arc cleanly without voiceover!)
            if idx % 2 == 0:
                lm = lead_pat[(idx // 2) % len(lead_pat)]
                if lm > 0:
                    ln = synth_lead_bell(lm, dur=0.62)
                    add_stereo(wet_l, wet_r, t_cur, ln * 0.55, ln * 0.45, gain=0.21)

            t_cur += step
            idx += 1

    # Grand Finale triumphant melodic resolve (54.5s - 59.0s)
    for dt, note in [(54.55, 74), (55.05, 78), (55.55, 81), (56.10, 86)]:
        add_stereo(wet_l, wet_r, dt, synth_lead_bell(note, dur=1.4), gain=0.26)

    # 3. CINEMATIC TRANSITION RISERS & SUB-BASS DROPS AT EVERY ACT CUT
    drops = [2.4, 6.5, 14.5, 22.5, 32.5, 40.5, 48.5, 54.5]
    riser_w = synth_riser(1.55)
    drop_w = synth_sub_drop(1.85)
    for dt in drops:
        if dt >= 6.0:
            add_stereo(wet_l, wet_r, dt - 1.55, riser_w, riser_w, gain=0.30)
        add_stereo(dry_l, dry_r, dt, drop_w, drop_w, gain=0.44 if dt in (6.5, 22.5, 54.5) else 0.34)

    # 4. AUTHENTIC CLINICAL SOUND EFFECTS (Crystal clear & prominent!)
    # Act 1: Cold open SpO2 monitor pulse chimes + overhead surgical light relay click
    for bt in [0.45, 1.25, 2.05]:
        add_stereo(sfx_l, sfx_r, bt, synth_spo2_beep(765.0), gain=0.36)
    t_clk = np.linspace(0, 0.06, int(SR * 0.06), endpoint=False, dtype=np.float32)
    clk = np.sin(2 * np.pi * 880.0 * t_clk) * np.exp(-t_clk * 95.0)
    add_stereo(sfx_l, sfx_r, 2.38, clk, gain=0.40)

    # Act 2: Crisp anesthesia workstation / syringe prep telemetry clicks & ventilator breath!
    for ct in [7.2, 8.6, 10.1, 11.7]:
        add_stereo(sfx_l, sfx_r, ct, synth_chime(76, dur=0.18), gain=0.22)
    add_stereo(sfx_l, sfx_r, 12.6, synth_breath(1.10), gain=0.26)

    # Act 3: 5 crisp ascending glassy chimes synced to the 5 case pills appearing!
    for i, ct in enumerate([15.95, 16.60, 17.25, 17.90, 18.55]):
        add_stereo(sfx_l, sfx_r, ct, synth_chime(74 + i * 2, dur=0.36), gain=0.22)

    # Act 4: Soft vesicular lung auscultation breaths + EtCO2 confirmation chime!
    br = synth_breath(1.15)
    add_stereo(sfx_l, sfx_r, 28.2, br, gain=0.40)
    add_stereo(sfx_l, sfx_r, 30.0, br, gain=0.36)
    add_stereo(sfx_l, sfx_r, 31.3, synth_chime(81, dur=0.50), gain=0.26)

    # Act 5: Tactile dural "pop" + crystalline CSF shimmer!
    add_stereo(sfx_l, sfx_r, 36.8, synth_dural_pop(), gain=0.48)

    # Act 6: Rhythmic pulsatile arterial Color Doppler whoosh synced to pulsing red artery!
    dp = synth_doppler_pulse(0.80)
    for dt in [41.5, 42.35, 43.2, 44.05, 44.9, 45.75, 46.6]:
        add_stereo(sfx_l, sfx_r, dt, dp, gain=0.32)
    add_stereo(sfx_l, sfx_r, 47.4, synth_chime(82, dur=0.50), gain=0.25)

    # Act 7: Live monitor vital chimes & emergence confirmation
    add_stereo(sfx_l, sfx_r, 49.4, synth_spo2_beep(770.0), gain=0.26)
    add_stereo(sfx_l, sfx_r, 51.1, synth_spo2_beep(780.0), gain=0.26)
    add_stereo(sfx_l, sfx_r, 52.8, synth_spo2_beep(795.0), gain=0.28)
    add_stereo(sfx_l, sfx_r, 53.5, synth_chime(84, dur=0.55), gain=0.26)

    # Act 8: Final reassuring double cardiac monitor chime
    add_stereo(sfx_l, sfx_r, 57.5, synth_spo2_beep(785.0), gain=0.26)
    add_stereo(sfx_l, sfx_r, 58.35, synth_spo2_beep(815.0), gain=0.22)

    # Apply lush stereo shimmer reverb to pads/melody/arps & mix cleanly with punchy dry rhythm + crisp SFX
    rev_l, rev_r = apply_stereo_shimmer_reverb(wet_l, wet_r, wet=0.30)
    mix_l = dry_l + rev_l + sfx_l
    mix_r = dry_r + rev_r + sfx_r

    # Clean fade-in (0.18s) and grand fade-out (1.8s at end of 60s)
    fi = int(0.18 * SR)
    fo = int(1.80 * SR)
    mix_l[:fi] *= np.linspace(0.0, 1.0, fi, dtype=np.float32)
    mix_r[:fi] *= np.linspace(0.0, 1.0, fi, dtype=np.float32)
    mix_l[-fo:] *= np.linspace(1.0, 0.0, fo, dtype=np.float32)
    mix_r[-fo:] *= np.linspace(1.0, 0.0, fo, dtype=np.float32)

    # Smooth broadcast mastering limiter
    mix_l = np.tanh(mix_l * 1.15) * 0.90
    mix_r = np.tanh(mix_r * 1.15) * 0.90

    stereo = np.empty(N * 2, dtype=np.int16)
    stereo[0::2] = np.clip(mix_l * 32767.0, -32767, 32767).astype(np.int16)
    stereo[1::2] = np.clip(mix_r * 32767.0, -32767, 32767).astype(np.int16)

    wav_out = os.path.join(OUT_DIR, "master_audio.wav")
    with wave.open(wav_out, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(stereo.tobytes())
    print(f"Pure cinema audio master saved: {wav_out} ({os.path.getsize(wav_out) / (1024*1024):.2f} MB, 60.00s, ZERO AI voice!)")


if __name__ == "__main__":
    build_pure_cinema_audio()
