#!/usr/bin/env python3
"""Synthesises the game's music (DESIGN_V2 §11) from scratch with numpy - original work, released CC0.
  audio/music/drone_ch1.ogg  .. drone_ch3.ogg   low chapter drones (seamless loops)
  audio/music/loop_tone.ogg                      the single soft tone of the Look Again corridor (seamless loop)
  audio/music/chase_loop.ogg                     chase percussion tied to the chopping (seamless loop, 120 BPM)
  audio/music/sting_1.ogg .. sting_3.ogg         scare stingers
  audio/sfx/chime.ogg, audio/sfx/wrong_tone.ogg, audio/sfx/chop.ogg, audio/sfx/mag_lock.ogg  (game events)
Run from the project root:  python3 tools/make_music.py
"""
import os, subprocess, tempfile, wave
import numpy as np

SR = 32000
PRESENCE = 1.0           # upper-partial level for the drones (0 = the original deep-only drones, inaudible on phones)
rng = np.random.default_rng(1138)


def t_axis(sec):
    return np.arange(int(sec * SR)) / SR


def env_adsr(n, a, r):
    e = np.ones(n)
    na, nr = int(a * SR), int(r * SR)
    if na:
        e[:na] = np.linspace(0, 1, na)
    if nr:
        e[-nr:] *= np.linspace(1, 0, nr)
    return e


def lowpass(x, cutoff):
    """One-pole low-pass (cheap, fine for noise colouring)."""
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


def fft_filter(x, lo, hi):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    X[(f < lo) | (f > hi)] = 0
    return np.fft.irfft(X, len(x))


def resonate(x, freq, q=30.0):
    """Two-pole resonator (gives noise bursts a wooden / metallic body)."""
    w = 2 * np.pi * freq / SR
    r = np.exp(-w / (2 * q))
    a1, a2 = -2 * r * np.cos(w), r * r
    y = np.zeros_like(x)
    for i in range(len(x)):
        y[i] = x[i] - a1 * (y[i - 1] if i > 0 else 0) - a2 * (y[i - 2] if i > 1 else 0)
    return y / (np.max(np.abs(y)) + 1e-9)


def loopify(st, xf=2.5):
    """Make a seamless loop: crossfade the last xf seconds into the start, drop the tail."""
    n = int(xf * SR)
    head, body, tail = st[:n], st[n:-n], st[-n:]
    fade = np.linspace(0, 1, n)[:, None] if st.ndim == 2 else np.linspace(0, 1, n)
    mixed = head * fade + tail * (1 - fade)
    return np.concatenate([body, mixed])


def norm(x, peak=0.8):
    return x / (np.max(np.abs(x)) + 1e-9) * peak


def write(path, x, q=3):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    x = np.clip(x, -1, 1)
    ch = 2 if x.ndim == 2 else 1
    with tempfile.TemporaryDirectory() as td:
        w = os.path.join(td, "a.wav")
        with wave.open(w, "wb") as f:
            f.setnchannels(ch)
            f.setsampwidth(2)
            f.setframerate(SR)
            f.writeframes((x * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", str(q), path], check=True)
    print(f"{path}: {len(x) / SR:.1f} s, {os.path.getsize(path) // 1024} KB")


def drone(freqs, sec, detune=0.35, lfo=0.05, noise_band=(60, 400), noise_amt=0.15, beat_pair=None, presence=0.0):
    t = t_axis(sec)
    L = np.zeros_like(t)
    R = np.zeros_like(t)
    for k, f in enumerate(freqs):
        amp = 1.0 / (k + 1)
        ph = rng.uniform(0, 2 * np.pi)
        sway = 1 + 0.004 * np.sin(2 * np.pi * (lfo * (k + 1) * 0.7) * t + ph)
        L += amp * np.sin(2 * np.pi * f * sway * t + ph)
        R += amp * np.sin(2 * np.pi * (f + detune) * sway * t + ph * 1.3)
        # soft 2nd harmonic for body
        L += 0.15 * amp * np.sin(4 * np.pi * f * t + ph)
        R += 0.15 * amp * np.sin(4 * np.pi * (f + detune) * t + ph)
        # "presence": quiet upper partials (2x..4x, ~200-700 Hz) so a phone speaker - which plays almost nothing
        # below ~200 Hz - still carries the drone. Deterministic (no rng), so the other generated files are unchanged.
        for h, w in ((2, 1.0), (3, 0.8), (4, 0.6), (6, 0.4)):
            L += presence * w * amp * np.sin(2 * np.pi * h * f * sway * t + ph * h)
            R += presence * w * amp * np.sin(2 * np.pi * h * (f + detune) * sway * t + ph * h * 1.3)
    if beat_pair:
        f1, f2 = beat_pair
        L += 0.25 * np.sin(2 * np.pi * f1 * t)
        R += 0.25 * np.sin(2 * np.pi * f2 * t)
    nz = fft_filter(rng.standard_normal(len(t)), *noise_band)
    nz = norm(nz, 1.0) * noise_amt
    swell = 0.6 + 0.4 * np.sin(2 * np.pi * lfo * t) ** 2
    L = (L / len(freqs) + nz) * swell
    R = (R / len(freqs) + np.roll(nz, 977)) * swell
    st = np.stack([L, R], axis=1)
    return norm(loopify(st), 0.55)


def tom(freq, dur=0.45, amp=1.0):
    t = t_axis(dur)
    f = freq * (1 + 0.8 * np.exp(-t * 30))
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9)
    x += 0.3 * rng.standard_normal(len(t)) * np.exp(-t * 60)
    return x * amp


def chop(dur=0.22, amp=1.0, body=310.0):
    """Knife on a wooden board: short bright noise click + wooden resonance."""
    t = t_axis(dur)
    click = rng.standard_normal(len(t)) * np.exp(-t * 140)
    wood = resonate(rng.standard_normal(len(t)) * np.exp(-t * 90), body, 12) * np.exp(-t * 28)
    return norm(0.55 * fft_filter(click, 1500, 9000) + 0.8 * wood, amp)


def place(buf, x, at):
    i = int(at * SR)
    n = min(len(x), len(buf) - i)
    if n > 0:
        buf[i:i + n] += x[:n]


def main():
    # ---- chapter drones
    write("audio/music/drone_ch1.ogg", drone([55.0, 82.4, 110.0], 42, detune=0.25, lfo=0.04, noise_amt=0.10,
                                             presence=PRESENCE))
    write("audio/music/drone_ch2.ogg", drone([73.4, 103.8, 146.8], 42, detune=0.6, lfo=0.06, noise_band=(200, 1200),
                                             noise_amt=0.12, beat_pair=(207.6, 209.1), presence=PRESENCE))
    write("audio/music/drone_ch3.ogg", drone([41.2, 61.7, 87.3, 123.5], 42, detune=0.45, lfo=0.03,
                                             noise_band=(40, 260), noise_amt=0.2, beat_pair=(233.1, 246.9),
                                             presence=PRESENCE))
    # ---- the corridor loop's single tone: a pure, slightly breathing sine (almost silence)
    t = t_axis(30)
    tone = np.sin(2 * np.pi * 196.0 * t) * (0.75 + 0.25 * np.sin(2 * np.pi * 0.11 * t))
    tone += 0.12 * np.sin(2 * np.pi * 392.3 * t)
    write("audio/music/loop_tone.ogg", norm(loopify(np.stack([tone, tone], 1), 2.0), 0.35))
    # ---- chase percussion, 120 BPM, 8 bars of 2 s = 16 s, chopping on 8ths with accents, low toms on beats
    sec = 16.0
    buf = np.zeros(int(sec * SR) + SR)
    beat = 0.5
    for b in range(int(sec / beat)):
        at = b * beat
        place(buf, tom(58 if b % 4 == 0 else 52, 0.5, 1.0 if b % 2 == 0 else 0.6), at)
        place(buf, chop(amp=0.7 if b % 2 else 0.95, body=300 + 25 * (b % 3)), at)
        place(buf, chop(amp=0.45, body=340), at + beat / 2)
        if b % 8 == 7:
            for k in range(3):
                place(buf, chop(amp=0.5, body=360), at + beat / 2 + 0.08 * (k + 1))
    buf = buf[:int(sec * SR)]
    write("audio/music/chase_loop.ogg", norm(buf, 0.8), q=4)
    # ---- stingers
    t = t_axis(3.2)
    cl = sum(np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) for f in (311.1, 329.6, 349.2, 466.2, 493.9))
    cl *= np.linspace(0, 1, len(t)) ** 3 * env_adsr(len(t), 0.0, 0.05)
    write("audio/music/sting_1.ogg", norm(cl + 0.2 * fft_filter(rng.standard_normal(len(t)), 2000, 7000) * np.linspace(0, 1, len(t)) ** 4, 0.85))
    t = t_axis(3.0)
    boom = np.sin(2 * np.pi * 38 * t) * np.exp(-t * 1.6) + 0.5 * rng.standard_normal(len(t)) * np.exp(-t * 18)
    screech = np.sin(2 * np.pi * (1800 + 400 * np.sin(2 * np.pi * 6 * t)) * t) * np.exp(-t * 2.5) * 0.18
    write("audio/music/sting_2.ogg", norm(lowpass(boom, 400) + screech, 0.9))
    t = t_axis(2.4)
    rev = fft_filter(rng.standard_normal(len(t)), 300, 5000) * np.linspace(0, 1, len(t)) ** 4
    hit = np.zeros_like(t)
    place(hit, tom(45, 0.6, 1.5), 2.0)
    write("audio/music/sting_3.ogg", norm(rev * 0.6 + hit, 0.9))
    # ---- event sfx
    t = t_axis(1.6)
    chime = sum(np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, d in ((1046.5, 3.0), (1568.0, 4.0), (2093.0, 6.0)))
    write("audio/sfx/chime.ogg", norm(chime * env_adsr(len(t), 0.005, 0.1), 0.5))
    t = t_axis(1.4)
    wrong = (np.sin(2 * np.pi * 61.7 * t) + 0.6 * np.sin(2 * np.pi * 65.4 * t)) * env_adsr(len(t), 0.02, 0.5)
    write("audio/sfx/wrong_tone.ogg", norm(wrong, 0.8))
    write("audio/sfx/chop.ogg", np.concatenate([chop(0.25), np.zeros(int(0.05 * SR))]))
    t = t_axis(1.8)
    clunk = resonate(rng.standard_normal(len(t)) * np.exp(-t * 40), 95, 20) * np.exp(-t * 4)
    clunk += 0.6 * np.sin(2 * np.pi * 52 * t) * np.exp(-t * 6)
    echo = np.zeros_like(clunk)
    for k, d in enumerate((0.21, 0.47, 0.83)):
        place(echo, clunk * (0.45 / (k + 1)), d)
    write("audio/sfx/mag_lock.ogg", norm(lowpass(clunk + echo, 900), 0.85))


if __name__ == "__main__":
    main()
