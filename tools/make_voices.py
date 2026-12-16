#!/usr/bin/env python3
"""DEPRECATED - DO NOT RUN.

Owner policy (confirmed): LAST-ATTENDANCE has NO spoken voice acting. All dialogue is
subtitle-only. The previously generated clips were archived outside the project
(~/games/last-attendance-checkpoints/voice-archive-2026-12-10/) and the runtime can no
longer play them: AudioDirector.play_voice() is a no-op and the Voice bus is muted.

This script is kept only as a record of how the retired assets were produced. It exits
immediately so it can never reintroduce speech into the game. Subtitles and sound
captions are the only audio text carriers.
"""
import sys

print("DEPRECATED: voice generation is disabled by owner policy (subtitle-only game).")
print("Nothing was generated. See development/DECISIONS.md and AUDIO_ASSET_REGISTER.md.")
sys.exit(0)
import glob, json, os, shutil, subprocess, sys, tempfile

HOME = os.path.expanduser("~")
PIPER = f"{HOME}/apps/piper/venv/bin/piper"
VOICES = f"{HOME}/apps/piper/voices"
# Only commercially usable models: joe = CC0, alba = CC BY 4.0, norman/john = public domain (LibriVox).
MODEL = {
    "thought": "en_US-joe-medium",
    "pa": "en_GB-alba-medium",
    "kavin": "en_US-norman-medium",
    "guard": "en_US-john-medium",
    "pa_whisper": "en_GB-alba-medium",
}
# speaking speed (Piper length-scale; >1 = slower)
SPEED = {"thought": 1.08, "pa": 1.12, "kavin": 1.2, "guard": 1.25, "pa_whisper": 1.45}
ENC = ["-c:a", "libvorbis", "-q:a", "4", "-ac", "1", "-ar", "32000"]


def ff(*args):
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *args], check=True)


def duration(path):
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path],
                         capture_output=True, text=True, check=True).stdout
    return float(out.strip())


TARGET_LUFS = -16.0   # DESIGN_V2 §10: every voice clip ends at about -16 LUFS (audible on a phone speaker)


def measure(path):
    """Integrated loudness (LUFS) and true peak of a file, via ffmpeg loudnorm analysis."""
    r = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af",
                        f"loudnorm=I={TARGET_LUFS}:TP=-1.5:LRA=11:print_format=json", "-f", "null", "-"],
                       capture_output=True, text=True)
    txt = r.stderr[r.stderr.rindex("{"):]
    return json.loads(txt[:txt.index("}") + 1])


def normalize(path):
    """Bring a clip to TARGET_LUFS: apply the missing gain, catch peaks with a limiter at -1.5 dBFS, repeat
    until within 0.5 dB (short peaky clips need the limiter; plain loudnorm would stop short). Rewrites in place."""
    for _ in range(4):
        cur = float(measure(path)["input_i"])
        gain = TARGET_LUFS - cur
        if abs(gain) < 0.5:
            break
        with tempfile.TemporaryDirectory() as td:
            tmp = os.path.join(td, "n.ogg")
            ff("-i", path, "-af", f"volume={gain:.2f}dB,alimiter=limit=0.84:attack=3:release=60:level=false", *ENC, tmp)
            shutil.move(tmp, path)
    # final clean re-encode through WAV: fixes Ogg headers that report the wrong length after resampling
    with tempfile.TemporaryDirectory() as td:
        w = os.path.join(td, "c.wav")
        ff("-i", path, "-ar", "32000", w)
        ff("-i", w, *ENC, path + ".c.ogg")
        shutil.move(path + ".c.ogg", path)
    return float(measure(path)["input_i"])


def treat(speaker, src, dst):
    if speaker == "thought":
        # close, slightly low-passed, light reverb, low volume
        ff("-i", src, "-af",
           "highpass=f=90,lowpass=f=5200,aecho=0.8:0.6:35|70:0.18|0.10,loudnorm=I=-20:TP=-3:LRA=7",
           *ENC, dst)
    elif speaker == "pa":
        # tannoy: band-pass 300-3000 Hz, crackle/noise, slight bitcrush, room echo
        ff("-i", src, "-f", "lavfi", "-i", "anoisesrc=d=20:c=white:a=0.03:r=22050",
           "-f", "lavfi", "-i", "aevalsrc='0.35*(random(0)-0.5)*gt(random(1),0.985)':s=22050:d=20",
           "-filter_complex",
           "[0]aresample=22050,highpass=f=300,lowpass=f=3000,acrusher=bits=7:mode=log:aa=1:mix=0.7,"
           "compand=attacks=0.002:decays=0.1:points=-80/-80|-20/-10|0/-3,aecho=0.8:0.75:140|260:0.35|0.2[v];"
           "[1]highpass=f=500,lowpass=f=3500[n];[2]lowpass=f=4000[c];"
           "[v][n][c]amix=inputs=3:duration=first:normalize=0,loudnorm=I=-18:TP=-2:LRA=7",
           *ENC, dst)
    elif speaker == "kavin":
        # down ~3 semitones (tempo kept), slow echo, faint reversed tail
        with tempfile.TemporaryDirectory() as td:
            low = os.path.join(td, "low.wav")
            ff("-i", src, "-af",
               "asetrate=22050*0.8409,aresample=22050,atempo=1.1892,lowpass=f=5000,"
               "aecho=0.8:0.8:520:0.38,loudnorm=I=-20:TP=-3:LRA=7", low)
            d = duration(low)
            ff("-i", low, "-filter_complex",
               f"[0]asplit[a][b];[b]atrim=start={max(0.0, d - 1.1):.2f},areverse,lowpass=f=1800,volume=0.16,"
               "afade=t=in:d=0.5[t];[a][t]concat=n=2:v=0:a=1", *ENC, dst)
    elif speaker == "guard":
        # mostly clean, slight room tone
        ff("-i", src, "-f", "lavfi", "-i", "anoisesrc=d=20:c=brown:a=0.02:r=22050",
           "-filter_complex",
           "[0]aresample=22050,highpass=f=80,aecho=0.7:0.5:28:0.12,loudnorm=I=-20:TP=-3:LRA=7[v];"
           "[1]lowpass=f=900,volume=0.5[n];[v][n]amix=inputs=2:duration=first:normalize=0",
           *ENC, dst)
    elif speaker == "pa_whisper":
        # whisper (phase-randomised spectrum = no voicing), then a quieter tannoy band + long echo
        ff("-i", src, "-filter_complex",
           "[0]aresample=22050,afftfilt=real='hypot(re,im)*cos((random(0)*2-1)*3.14)':"
           "imag='hypot(re,im)*sin((random(1)*2-1)*3.14)':win_size=512:overlap=0.75,"
           "highpass=f=500,lowpass=f=4000,aecho=0.8:0.8:180|400:0.4|0.25,loudnorm=I=-20:TP=-3:LRA=7",
           *ENC, dst)
    else:
        raise SystemExit(f"unknown speaker {speaker}")


def main():
    if "--normalize-only" in sys.argv:
        for f in sorted(glob.glob("audio/voice/*.ogg")):
            print(f"{f}: {normalize(f):.1f} LUFS")
        return
    force = "--force" in sys.argv
    os.makedirs("audio/voice", exist_ok=True)
    made = 0
    for path in sorted(glob.glob("data/dialogue/*.json")):
        data = json.load(open(path))
        for ev, lines in data["events"].items():
            for ln in lines:
                audio = ln.get("audio", "")
                if not audio:
                    continue
                if "{name}" in ln["text"]:
                    print(f"SKIP (contains player name, subtitle-only): {ev}")
                    continue
                out = audio.replace("res://", "")
                if os.path.exists(out) and not force:
                    continue
                spk = ln["speaker"]
                with tempfile.TemporaryDirectory() as td:
                    # Piper is random: some takes babble extra syllables. Make 4 takes, keep the one whose
                    # length best matches the text (about 0.4 s per word at our speeds).
                    expect = len(ln["text"].split()) * 0.4 * SPEED[spk] + 0.5
                    best, best_err = None, 1e9
                    for take in range(4):
                        raw = os.path.join(td, f"raw{take}.wav")
                        subprocess.run([PIPER, "-m", f"{VOICES}/{MODEL[spk]}.onnx", "--length-scale", str(SPEED[spk]), "-f", raw],
                                       input=ln["text"], text=True, check=True, capture_output=True)
                        err = abs(duration(raw) - expect)
                        if err < best_err:
                            best, best_err = raw, err
                    treat(spk, best, out)
                lufs = normalize(out)
                secs = duration(out)
                words = len(ln["text"].split())
                warn = "  <-- TOO LONG for the text: rephrase (Piper babbles on some short phrases)" \
                    if secs > words * 0.75 + 3.0 else ""
                print(f"made {out}  [{spk}]  {secs:.1f}s  {lufs:.1f} LUFS{warn}")
                made += 1
    print(f"done, {made} clip(s) generated")


if __name__ == "__main__":
    main()
