#!/usr/bin/env python3
"""Synthesise the prototype's placeholder music and SFX (no samples, no licences needed).

Usage: python3 tools/gen_audio.py assets/audio

The Karen and Reality music loops share tempo and length so the Reality Lens can crossfade
between them in sync.
"""
import sys
import wave
from pathlib import Path

import numpy as np

SR = 22050
BPM = 116
BEAT = 60.0 / BPM
rng = np.random.default_rng(7)


def midi_hz(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def pluck(freq, dur, decay=0.996, bright=0.5):
    """Karplus-Strong plucked string (ukulele-ish)."""
    n = int(SR * dur)
    period = max(2, int(SR / freq))
    buf = rng.uniform(-1, 1, period) * bright + rng.uniform(-1, 1, period) * (1 - bright) * 0.3
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % period]
        buf[i % period] = decay * 0.5 * (buf[i % period] + buf[(i + 1) % period])
    return out


def tone(freq, dur, kind="sine", attack=0.01, release=0.1, vibrato=0.0):
    t = np.arange(int(SR * dur)) / SR
    f = freq * (1 + vibrato * np.sin(2 * np.pi * 5.5 * t))
    phase = 2 * np.pi * np.cumsum(f) / SR
    if kind == "sine":
        w = np.sin(phase)
    elif kind == "bell":
        w = np.sin(phase) + 0.4 * np.sin(phase * 2.76) + 0.2 * np.sin(phase * 5.4)
        w *= np.exp(-t * 4)
    elif kind == "saw":
        w = 2 * ((phase / (2 * np.pi)) % 1) - 1
    else:
        raise ValueError(kind)
    env = np.minimum(1, t / attack) * np.minimum(1, np.maximum(0, (dur - t) / release))
    return w * env


def lowpass(x, alpha):
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += alpha * (v - acc)
        y[i] = acc
    return y


def mix_into(track, sound, at, gain=1.0):
    start = int(at * SR)
    end = min(len(track), start + len(sound))
    track[start:end] += sound[: end - start] * gain


def echo(x, delay=0.23, fb=0.35, taps=4):
    y = x.copy()
    d = int(delay * SR)
    for k in range(1, taps + 1):
        y[d * k:] += x[: len(x) - d * k] * (fb ** k)
    return y


def save(path, x, peak=0.85):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    data = (x * 32767).astype(np.int16)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


# Melody as (scale degree, beats). Degrees index into the scale below; None is a rest.
MELODY = [
    (0, .5), (2, .5), (4, .5), (7, .5), (5, 1), (4, .5), (2, .5),
    (3, .5), (5, .5), (4, .5), (2, .5), (1, 1), (None, 1),
    (0, .5), (2, .5), (4, .5), (7, .5), (9, 1), (7, .5), (5, .5),
    (4, .5), (2, .5), (1, .5), (2, .5), (0, 1.5), (None, .5),
]
CHORDS = [0, 5, 3, 4, 0, 5, 3, 4]  # one per bar, scale degrees of the root
MAJOR = [0, 2, 4, 5, 7, 9, 11, 12, 14, 16, 17, 19]
MINOR = [0, 2, 3, 5, 7, 8, 10, 12, 14, 15, 17, 19]
BARS = 8
LOOP_SECONDS = BARS * 4 * BEAT


def degree_note(scale, root, degree):
    octave, idx = divmod(degree, 7)
    return root + scale[idx] + 12 * octave


def music(scale, reality=False):
    track = np.zeros(int(LOOP_SECONDS * SR) + SR)
    root = 60 if not reality else 55
    t = 0.0
    for degree, beats in MELODY:
        dur = beats * BEAT
        if degree is not None:
            note = degree_note(scale, root, degree)
            if reality:
                mix_into(track, tone(midi_hz(note), dur * 1.8, "saw", attack=0.15, release=0.6, vibrato=0.004), t, 0.12)
            else:
                mix_into(track, pluck(midi_hz(note), dur + 0.3, bright=0.9), t, 0.55)
                mix_into(track, tone(midi_hz(note + 12), 0.6, "bell"), t, 0.18)
        t += dur
    for bar, chord in enumerate(CHORDS):
        start = bar * 4 * BEAT
        triad = [degree_note(scale, root - 12, chord + k) for k in (0, 2, 4)]
        if reality:
            for n in triad:
                mix_into(track, tone(midi_hz(n), 4 * BEAT, "sine", attack=0.8, release=0.8, vibrato=0.003), start, 0.18)
            mix_into(track, tone(midi_hz(triad[0] - 12), 4 * BEAT, "saw", attack=0.5, release=0.5), start, 0.08)
        else:
            for beat in range(4):
                strum = start + beat * BEAT + (0.5 * BEAT if beat % 2 else 0)
                for k, n in enumerate(triad):
                    mix_into(track, pluck(midi_hz(n + 12), 0.5, decay=0.99, bright=0.6), strum + k * 0.012, 0.16)
            clap = rng.uniform(-1, 1, int(0.05 * SR)) * np.exp(-np.arange(int(0.05 * SR)) / SR * 80)
            for beat in (1, 3):
                mix_into(track, clap, start + beat * BEAT, 0.25)
    if reality:
        track = lowpass(track, 0.12)
        track = echo(track, 0.37, 0.45, 5)
        noise = lowpass(rng.uniform(-1, 1, len(track)), 0.02) * 0.6
        track += noise
    loop = track[: int(LOOP_SECONDS * SR)]
    tail = track[int(LOOP_SECONDS * SR):]
    loop[: len(tail)] += tail  # wrap the release tail so the loop is seamless
    return loop


def sfx():
    out = {}
    t = np.arange(int(0.16 * SR)) / SR
    out["blip_karen"] = np.sin(2 * np.pi * (520 + 900 * t) * t) * np.exp(-t * 18)
    out["blip_npc"] = np.sign(np.sin(2 * np.pi * 300 * t)) * np.exp(-t * 25) * 0.5
    out["click"] = tone(1200, 0.05, "sine", attack=0.001, release=0.04)
    chime = np.zeros(int(1.2 * SR))
    for k, n in enumerate([72, 76, 79, 84]):
        mix_into(chime, tone(midi_hz(n), 0.9, "bell"), k * 0.07)
    out["impact"] = chime
    n = int(1.0 * SR)
    tt = np.arange(n) / SR
    crack = rng.uniform(-1, 1, n) * np.exp(-tt * 9)
    crack += np.sin(2 * np.pi * 55 * tt) * np.exp(-tt * 5) * 1.5
    crack[: int(0.02 * SR)] *= 3
    out["crack"] = crack
    stab = np.zeros(int(0.9 * SR))
    for n_ in (55, 59, 62, 66):
        mix_into(stab, lowpass(tone(midi_hz(n_), 0.8, "saw", attack=0.005, release=0.4), 0.3), 0)
    out["objection"] = stab
    tt = np.arange(int(2.2 * SR)) / SR
    glide = np.concatenate([np.full(int(0.5 * SR), f) for f in (233, 220, 208)] + [208 - 20 * np.arange(int(0.7 * SR)) / SR])
    phase = 2 * np.pi * np.cumsum(glide[: len(tt)]) / SR
    tt = tt[: len(phase)]
    out["sad_trombone"] = lowpass(2 * ((phase / (2 * np.pi)) % 1) - 1, 0.15) * (1 + 0.3 * np.sin(2 * np.pi * 6 * tt))
    grass = np.zeros(int(1.6 * SR))
    for k, n_ in enumerate([79, 83, 86, 91]):
        mix_into(grass, tone(midi_hz(n_), 1.2, "bell"), k * 0.12)
    out["grass"] = echo(grass, 0.2, 0.4)
    nn = int(0.5 * SR)
    out["whoosh"] = lowpass(rng.uniform(-1, 1, nn), 0.25) * np.sin(np.linspace(0, np.pi, nn))
    out["ring"] = np.concatenate([tone(1400, 0.08) + tone(1750, 0.08) for _ in range(6)])
    nn = int(0.35 * SR)
    tt = np.arange(nn) / SR
    out["stamp"] = lowpass(rng.uniform(-1, 1, nn), 0.4) * np.exp(-tt * 30) + np.sin(2 * np.pi * 80 * tt) * np.exp(-tt * 14) * 1.6
    nn = int(0.55 * SR)
    tt = np.arange(nn) / SR
    sweep = 2 * np.pi * np.cumsum(900 - 1500 * np.abs(np.sin(np.pi * tt / 0.55 * 1.5))) / SR
    out["scratch"] = (np.sin(sweep) * 0.4 + lowpass(rng.uniform(-1, 1, nn), 0.5)) * np.sin(np.linspace(0, np.pi, nn))
    out["buzzer"] = lowpass(tone(110, 0.45, "saw", attack=0.005, release=0.08) + tone(116, 0.45, "saw", attack=0.005, release=0.08), 0.35)
    combo = np.zeros(int(0.45 * SR))
    for k, n_ in enumerate([76, 81, 88]):
        mix_into(combo, tone(midi_hz(n_), 0.25, "bell"), k * 0.06)
    out["combo"] = combo
    tt = np.arange(int(1.6 * SR)) / SR
    wail = 2 * np.pi * np.cumsum(700 + 250 * np.sin(2 * np.pi * 2.5 * tt)) / SR
    out["siren"] = np.sin(wail) * np.minimum(1, (1.6 - tt) / 0.3)
    choir = np.zeros(int(2.6 * SR))
    for n_ in (60, 64, 67, 72, 76):
        mix_into(choir, tone(midi_hz(n_), 2.4, "saw", attack=0.25, release=0.9, vibrato=0.006), 0.0, 0.16)
    out["choir"] = lowpass(choir, 0.18)
    out["mmhmm"] = mmhmm()
    dong = np.zeros(int(1.5 * SR))
    mix_into(dong, tone(midi_hz(76), 0.9, "bell"), 0.0)
    mix_into(dong, tone(midi_hz(72), 1.1, "bell"), 0.42)
    out["doorbell"] = dong
    out["beep"] = tone(1800, 0.09, "sine", attack=0.002, release=0.02)
    return out


def mmhmm():
    """Karen's signature closed-mouth, nasal 'mm-HMM' and a pen click."""
    local = np.random.default_rng(11)
    first = int(0.09 * SR)
    second = int(0.25 * SR)
    gap = int(0.04 * SR)
    f = np.concatenate([np.full(first, 220.0), np.full(gap, 220.0), 220.0 * 2 ** (5 / 12 * np.minimum(1, np.arange(second) / (0.12 * SR)))])
    t = np.arange(len(f)) / SR
    f = f * (1 + 0.015 * np.sin(2 * np.pi * 6 * t) * (t > (first + gap) / SR))
    phase = 2 * np.pi * np.cumsum(f) / SR
    saw = 2 * ((phase / (2 * np.pi)) % 1.0) - 1
    env = np.ones(len(f))
    env[first:first + gap] = 0.0
    env[:first] *= np.minimum(1, np.arange(first) / (0.01 * SR)) * 0.7
    env[first + gap:] *= np.minimum(1, np.arange(second) / (0.015 * SR)) * np.minimum(1, (second - np.arange(second)) / (0.06 * SR))
    hum = lowpass(lowpass(saw * env, 0.35), 0.5)
    hum = hum - lowpass(hum, 0.05)
    out = np.zeros(len(hum) + int(0.16 * SR))
    mix_into(out, hum, 0.0, 1.0)
    burst = local.uniform(-1, 1, int(0.002 * SR) + 1)
    click = burst - lowpass(burst, 0.2)
    mix_into(out, click, len(hum) / SR + 0.02, 0.8)
    mix_into(out, click, len(hum) / SR + 0.08, 0.6)
    return out


def pileon_track(lead=2.5, beats=70, beat=0.5, father=16):
    """Pile-On backing track at 120 bpm. Beat 0 of the chart lands at `lead` seconds; the father's
    post (chart beat `father`) brings in warm organ chords under the drums."""
    total = lead + (beats + 4) * beat
    track = np.zeros(int(total * SR) + SR)
    kick_t = np.arange(int(0.25 * SR)) / SR
    kick = np.sin(2 * np.pi * np.cumsum(55 + 90 * np.exp(-kick_t * 30)) / SR) * np.exp(-kick_t * 14)
    snare = lowpass(rng.uniform(-1, 1, int(0.18 * SR)), 0.5) * np.exp(-np.arange(int(0.18 * SR)) / SR * 22)
    hat = rng.uniform(-1, 1, int(0.04 * SR)) * np.exp(-np.arange(int(0.04 * SR)) / SR * 120)
    bass = [45, 45, 48, 50, 41, 41, 43, 47]
    organ = [[57, 61, 64], [54, 57, 61], [50, 54, 57], [52, 56, 59]]
    for i in range(4):
        mix_into(track, hat, lead - (4 - i) * beat, 0.35)
    for b in range(beats + 2):
        t = lead + b * beat
        mix_into(track, kick, t, 0.9)
        if b % 2 == 1:
            mix_into(track, snare, t, 0.45)
        mix_into(track, hat, t + beat / 2, 0.2)
        mix_into(track, pluck(midi_hz(bass[(b // 2) % len(bass)]), beat * 0.9, decay=0.995, bright=0.4), t, 0.5)
        if b >= father and b % 4 == 0:
            for n in organ[(b // 4) % len(organ)]:
                mix_into(track, tone(midi_hz(n), 4 * beat, "sine", attack=0.05, release=0.3, vibrato=0.002), t, 0.12)
    return track


def main():
    dest = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/audio")
    dest.mkdir(parents=True, exist_ok=True)
    save(dest / "music_karen.wav", music(MAJOR), 0.7)
    save(dest / "music_reality.wav", music(MINOR, reality=True), 0.7)
    for name, data in sfx().items():
        save(dest / f"{name}.wav", data)
    save(dest / "pileon_track.wav", pileon_track(), 0.8)
    print("wrote", sorted(p.name for p in dest.iterdir()))


if __name__ == "__main__":
    main()
