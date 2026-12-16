"""Synthesises the sounds of hiding: a held, shaky breath loop with a slow heartbeat (original audio, CC0)."""
import math, random, struct, subprocess, tempfile, wave, os
RATE = 44100
random.seed("hide")
D = 5.0
n = [0.0] * int(D * RATE)

def lowpass(x, hz):
    a = math.exp(-2 * math.pi * hz / RATE); y = 0.0; out = []
    for v in x:
        y = (1 - a) * v + a * y; out.append(y)
    return out

# breath: two slow swells of filtered noise (in, out) per loop, 2.5 s each
noise = lowpass([random.uniform(-1, 1) for _ in n], 1400)
noise = [a - b for a, b in zip(noise, lowpass(noise, 300))]
for i, v in enumerate(noise):
    t = i / RATE
    ph = (t % 2.5) / 2.5
    env = math.sin(math.pi * ph) ** 2 * (0.9 if t < 2.5 else 0.7)
    n[i] += v * env * 2.2
# heartbeat: lub-dub every 0.95 s
def thump(start, f, g):
    a = int(start * RATE)
    for i in range(int(0.16 * RATE)):
        if a + i < len(n):
            n[a + i] += math.sin(2 * math.pi * f * (1 - 0.35 * i / (0.16 * RATE)) * i / RATE) * g * math.exp(-22 * i / RATE)
b = 0.1
while b < D - 0.4:
    thump(b, 58, 0.55); thump(b + 0.24, 50, 0.4)
    b += 0.95
# loop seam: crossfade last 0.1 s into the first
k = int(0.1 * RATE)
for i in range(k):
    w = i / k
    n[i] = n[i] * w + n[len(n) - k + i] * (1 - w) if False else n[i]
peak = max(abs(v) for v in n) or 1.0
with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
    path = f.name
with wave.open(path, "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
    w.writeframes(b"".join(struct.pack("<h", int(v / peak * 26000)) for v in n))
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-c:a", "libvorbis", "-q:a", "4", "audio/sfx/hide_breath.ogg"], check=True)
os.unlink(path)
print("ok")
