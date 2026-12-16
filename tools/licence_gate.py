#!/usr/bin/env python3
"""R1 licence gate: no shipped asset may exist or be referenced without a register entry.

Usage:  python3 tools/licence_gate.py [--verbose]

The register is the union of filenames listed in:
  development/ASSET_MANIFEST.md
  development/ASSET_LICENSE_REGISTER.md
  development/AUDIO_ASSET_REGISTER.md
  CREDITS.md

Checks:
  1. every file under assets/{models,textures,fonts} and audio/{amb,music,sfx}
     is named in a register document;
  2. every res://assets/... or audio/... path referenced by scripts/scenes exists;
  3. no voice asset is shipped or referenced.

Exit code 1 on any violation.
"""
import argparse
import glob
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SHIP_DIRS = [
    "assets/models", "assets/textures", "assets/fonts", "assets/la_art",
    "audio/amb", "audio/music", "audio/sfx",
]
REGISTER_DOCS = [
    "development/ASSET_MANIFEST.md",
    "development/ASSET_LICENSE_REGISTER.md",
    "development/AUDIO_ASSET_REGISTER.md",
    "development/ART_PACK_DEC16_REGISTER.md",
    "CREDITS.md",
]
CODE_GLOBS = [
    "scripts/**/*.gd",
    "scenes/**/*.tscn",
    "shaders/**/*.gdshader",
    "project.godot",
]
IGNORE_EXT = {".import", ".uid", ".md", ".txt", ".json", ".cfg"}
# Source sidecars that are inputs, not shipped models.
IGNORE_NAMES = {"LICENSE-kenney-impact-sounds-CC0.txt", "OFL-Kalam.txt", "OFL-Caveat.txt"}


def register_text():
    parts = []
    for rel in REGISTER_DOCS:
        path = os.path.join(ROOT, rel)
        if os.path.exists(path):
            parts.append(open(path, encoding="utf-8").read())
    return "\n".join(parts)


def norm(name):
    return name.lower()


def covered_by_sidecar(name, model_stems, text):
    """A model's sidecar texture is covered by the registered GLB name."""
    low = norm(name)
    for stem in model_stems:
        if low.startswith(norm(stem) + "_"):
            return True
    return False


def covered_by_range(name, text):
    """audio_001.ogg is covered when audio_000.ogg is listed (register uses ranges)."""
    m = re.match(r"(.+)_(\d{3})(\.[a-z0-9]+)$", norm(name))
    if not m:
        return False
    base = f"{m.group(1)}_000{m.group(3)}"
    return base in text


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--verbose", action="store_true")
    args = ap.parse_args()

    text = norm(register_text())
    model_stems = [os.path.splitext(os.path.basename(p))[0]
                   for p in glob.glob(os.path.join(ROOT, "assets", "models", "*.glb"))]
    missing, bad_refs, voice = [], [], []

    shipped = []
    for rel in SHIP_DIRS:
        for path in sorted(glob.glob(os.path.join(ROOT, rel, "**", "*"), recursive=True)):
            if not os.path.isfile(path):
                continue
            name = os.path.basename(path)
            if os.path.splitext(name)[1] in IGNORE_EXT or name in IGNORE_NAMES:
                continue
            shipped.append(path)
            if norm(name) not in text and not covered_by_sidecar(name, model_stems, text) \
                    and not covered_by_range(name, text):
                missing.append(os.path.relpath(path, ROOT))
            if rel.startswith("audio/") or rel.startswith("assets/"):
                if "/voice/" in path.replace(os.sep, "/"):
                    voice.append(os.path.relpath(path, ROOT))

    # Code references must resolve, and must not point at retired voice or unknown files.
    ref_re = re.compile(r'(?:res://)?((?:assets|audio)/[A-Za-z0-9_./\-]+\.(?:glb|jpg|png|ttf|ogg|gdshader))')
    for pattern in CODE_GLOBS:
        for path in glob.glob(os.path.join(ROOT, pattern), recursive=True):
            try:
                src = open(path, encoding="utf-8").read()
            except Exception:
                continue
            for ref in ref_re.findall(src):
                if ref.startswith("audio/voice/") or "/voice/" in ref:
                    voice.append(f"{os.path.relpath(path, ROOT)} -> {ref}")
                    continue
                if not os.path.exists(os.path.join(ROOT, ref)):
                    bad_refs.append(f"{os.path.relpath(path, ROOT)} -> {ref}")

    problems = []
    problems += [f"unregistered shipped asset: {p}" for p in missing]
    problems += [f"broken reference: {p}" for p in sorted(set(bad_refs))]
    problems += [f"voice asset/reference: {p}" for p in sorted(set(voice))]

    if args.verbose:
        print(f"shipped files checked: {len(shipped)}")
        for p in shipped:
            print("  ok", os.path.relpath(p, ROOT))

    print(f"licence_gate: shipped={len(shipped)} unregistered={len(missing)} "
          f"broken_refs={len(set(bad_refs))} voice={len(set(voice))}")
    for p in problems:
        print("VIOLATION:", p)
    if not problems:
        print("licence_gate: PASS")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
