"""Synthesises one footfall sound per monster (original audio, no licence needed)."""
import math, random, struct, subprocess, tempfile, wave, os

RATE = 44100

def lowpass(x, hz):
    a = math.exp(-2 * math.pi * hz / RATE); y = 0.0; out = []
    for v in x:
        y = (1 - a) * v + a * y; out.append(y)
    return out

def burst(n, start, dur, hz, gain, decay):
    a, m = int(start * RATE), int(dur * RATE)
    noise = lowpass([random.uniform(-1, 1) for _ in range(m)], hz)
    for i, v in enumerate(noise):
        if a + i < len(n):
            n[a + i] += v * gain * math.exp(-decay * i / RATE)

def tone(n, start, dur, f, gain, decay, fall=0.0):
    a = int(start * RATE); ph = 0.0
    for i in range(int(dur * RATE)):
        if a + i < len(n):
            ph += 2 * math.pi * f * (1 - fall * i / (dur * RATE)) / RATE
            n[a + i] += math.sin(ph) * gain * math.exp(-decay * i / RATE)

def make(name, build):
    random.seed(name)
    n = [0.0] * int(0.6 * RATE); build(n)
    for d, g in ((0.09, 0.22), (0.19, 0.11)):            # corridor echo
        k = int(d * RATE)
        for i in range(len(n) - 1, k, -1):
            n[i] += n[i - k] * g
    peak = max(abs(v) for v in n) or 1.0
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
        path = f.name
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(v / peak * 30000)) for v in n))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-c:a", "libvorbis", "-q:a", "4",
                    f"audio/sfx/steps/{name}.ogg"], check=True)
    os.unlink(path)

# hard heel, sharp and ringing
make("rollcaller", lambda n: (burst(n, 0, 0.03, 5000, 1.0, 120), tone(n, 0, 0.12, 190, 0.7, 35), tone(n, 0.005, 0.05, 1400, 0.25, 90)))
# heavy wet thud
make("messcount", lambda n: (tone(n, 0, 0.28, 62, 1.0, 14, 0.4), burst(n, 0, 0.2, 500, 2.2, 22), burst(n, 0.06, 0.16, 2200, 0.45, 25)))
# boot and keys
make("warden", lambda n: (tone(n, 0, 0.18, 95, 0.9, 22), burst(n, 0, 0.08, 1200, 1.6, 45),
                          [tone(n, 0.05 + 0.018 * i, 0.12, f, 0.12, 40) for i, f in enumerate((3100, 4200, 3650, 4900))]))
# slow drag, then a tap
make("invigilator", lambda n: ([burst(n, 0.01 * i, 0.03, 1800, 0.5 * math.sin(math.pi * i / 26), 10) for i in range(26)],
                               tone(n, 0.3, 0.12, 120, 0.8, 30), burst(n, 0.3, 0.05, 900, 1.2, 60)))
# bare wet slap
make("monitor", lambda n: (burst(n, 0, 0.05, 3500, 1.4, 90), burst(n, 0.03, 0.12, 700, 1.5, 30), tone(n, 0, 0.1, 140, 0.4, 40)))
print("ok")
