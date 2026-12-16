#!/usr/bin/env python3
"""R1 asset audit: triangle counts, texture dimensions, per-level usage and budget checks.

Usage:  python3 tools/asset_audit.py [--md path] [--json path]

Reads the shipped asset folders and the level scripts. Emits a Markdown report
(and optionally JSON). Exit code is non-zero if any asset breaks a hard budget.
"""
import argparse
import glob
import json
import os
import re
import struct
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))

# Class budgets from the Blender import contract (MASTER_PLAN R1).
BUDGET = {
    "hero": 8000,
    "monster": 10000,
    "creature": 12000,      # 2026-12-14 owner spec: monsters <= 12k tris, one 1024 material
    "apex": 15000,          # the Roll-Caller (art pass)
    "module": 4000,
    "background": 1000,
    "figure": 4000,
    "detail": 6500,          # external hero-detail props (clock, pipe run, shelving)
}

# Budget class per shipped model (hero prop / module / background / figure).
CLASS = {
    "bag_navy": "background",
    "bag_red": "background",
    "bench_desk": "module",
    "binder_notebook": "background",
    "biometric": "background",
    "book_encyclopedia_set_01": "module",
    "cardboard_box_01": "background",
    "ceiling_fan": "module",
    "clipboard": "background",
    "drawer_cabinet": "module",
    "figure_sit": "figure",
    "figure_stand": "figure",
    "fire_buckets": "module",
    "guard": "figure",
    "korean_fire_extinguisher_01": "background",
    "painted_wooden_table": "module",
    "plastic_monobloc_chair_01": "module",
    "rollershutter_door": "module",
    "security_camera_02": "background",
    "tube_light": "background",
    "turnstile": "background",
    "turnstile_arms": "background",
    "wall_clock": "module",
    "water_cooler": "background",
    "wooden_bookshelf_worn": "module",
    # production expansion
    "bike_rack": "background",
    "canteen_counter": "module",
    "cctv_console": "module",
    "compound_gate": "module",
    "door_leaf": "module",
    "door_leaf_green": "module",
    "dumpster": "background",
    "exit_sign": "background",
    "fire_hose": "background",
    "fluorescent_batten": "background",
    "locker_bank": "hero",
    "night_tree": "background",
    "reception_desk": "module",
    "sign_plate": "background",
    "street_lamp": "module",
    "vent_grille": "background",
    "char_warden": "creature",
    "char_invigilator": "creature",
    "char_kavin": "hero",
    "char_guard": "hero",
    "char_rollcaller": "apex",
    "char_mess_count": "creature",
    "char_student_sit": "hero",
    "mon_backbencher": "creature",
    "mon_drowned_one": "creature",
    "mon_monitor": "creature",
    "char_student_stand": "hero",
    # external CC0 batch (2026-12-13)
    "clock_telephone": "detail",
    "pipes_records": "detail",
    "shelf_steel": "detail",
    "bench_painted": "background",
    "grass_clump": "detail",
    "grass_tuft": "detail",
    "nettle_clump": "detail",
}


def glb_stats(path):
    with open(path, "rb") as fh:
        data = fh.read()
    magic, ver, length = struct.unpack("<III", data[:12])
    if magic != 0x46546C67:
        raise ValueError("not a GLB: " + path)
    off = 12
    js = None
    while off < len(data):
        clen, ctype = struct.unpack("<II", data[off:off + 8])
        off += 8
        chunk = data[off:off + clen]
        off += clen
        if ctype == 0x4E4F534A:
            js = json.loads(chunk.decode("utf-8"))
            break
    tris = 0
    for mesh in js.get("meshes", []):
        for prim in mesh.get("primitives", []):
            acc = prim.get("indices")
            if acc is not None:
                tris += js["accessors"][acc]["count"] // 3
            else:
                tris += js["accessors"][prim["attributes"]["POSITION"]]["count"] // 3
    return {
        "triangles": tris,
        "meshes": len(js.get("meshes", [])),
        "animations": len(js.get("animations", [])),
        "skins": len(js.get("skins", [])),
        "bytes": os.path.getsize(path),
    }


def image_size(path):
    try:
        out = subprocess.check_output(
            ["identify", "-format", "%w %h", path], stderr=subprocess.DEVNULL
        ).decode().strip().split()
        return int(out[0]), int(out[1])
    except Exception:
        return None


# Model names used indirectly through Kit helpers.
HELPER_MODELS = {
    r"kit\.fan\(": "ceiling_fan",
    r"kit\.add_lamp\(": "fluorescent_batten",
    r"\bwall_clock\(": "wall_clock",
}
# Chosen by a variable in level.gd swing_door(); cannot be seen by a literal scan.
INDIRECT_MODELS = {"door_leaf", "door_leaf_green"}
# Superseded but retained (old scenes / saves); not a usage regression.
RETIRED_MODELS = {"tube_light"}


def level_usage():
    """model name -> sorted list of level ids that use it (direct prop, batch, or Kit helper)."""
    usage = {}
    kit_text = open(os.path.join(ROOT, "scripts", "kit.gd"), encoding="utf-8").read()
    for model in re.findall(r'\bprop\([^\n]*?"([a-z0-9_]+)"', kit_text):
        usage.setdefault(model, set()).add("kit")
    for path in sorted(glob.glob(os.path.join(ROOT, "scripts", "levels", "level_*.gd"))):
        lid = os.path.basename(path)[len("level_"):-len(".gd")]
        text = open(path, encoding="utf-8").read()
        for model in re.findall(r'kit\.prop\([^\n]*?"([a-z0-9_]+)"', text):
            usage.setdefault(model, set()).add(lid)
        for model in re.findall(r'kit\.batch_prop\([^\n]*?"([a-z0-9_]+)"', text):
            usage.setdefault(model, set()).add(lid)
        for model in re.findall(r'\bprop\([^\n]*?"([a-z0-9_]+)"', text):
            usage.setdefault(model, set()).add(lid)
        for pattern, model in HELPER_MODELS.items():
            if re.search(pattern, text):
                usage.setdefault(model, set()).add(lid)
    return {k: sorted(v) for k, v in usage.items()}


def texture_usage():
    """texture name (without .jpg) -> levels whose build uses a KINDS entry with that texture."""
    kit = open(os.path.join(ROOT, "scripts", "kit.gd"), encoding="utf-8").read()
    kinds = {}
    kind_to_tex = {}
    for line in kit.splitlines():
        m = re.match(r'\s*"([a-z_]+)":\s*\{[^}]*"tex":\s*"([a-z_]+)"', line)
        if m:
            kinds.setdefault(m.group(2), []).append(m.group(1))
            kind_to_tex[m.group(1)] = m.group(2)
    usage = {}
    for path in glob.glob(os.path.join(ROOT, "scripts", "levels", "level_*.gd")):
        lid = os.path.basename(path)[len("level_"):-len(".gd")]
        text = open(path, encoding="utf-8").read()
        for kind in re.findall(r'"([a-z_]+)"', text):
            tex = kind_to_tex.get(kind)
            if tex:
                usage.setdefault(tex, set()).add(lid)
    return {k: sorted(v) for k, v in usage.items()}, kinds


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--md")
    ap.add_argument("--json")
    args = ap.parse_args()

    problems = []
    models = {}
    for path in sorted(glob.glob(os.path.join(ROOT, "assets", "models", "*.glb"))):
        name = os.path.splitext(os.path.basename(path))[0]
        st = glb_stats(path)
        cls = CLASS.get(name, "module")
        budget = BUDGET[cls]
        st["class"] = cls
        st["budget"] = budget
        st["over_budget"] = st["triangles"] > budget
        if st["over_budget"]:
            problems.append(f"{name}: {st['triangles']} tris > {budget} ({cls})")
        models[name] = st

    textures = {}
    for path in sorted(glob.glob(os.path.join(ROOT, "assets", "textures", "*.jpg"))):
        name = os.path.splitext(os.path.basename(path))[0]
        size = image_size(path)
        textures[name] = {"size": size, "bytes": os.path.getsize(path)}
        if size and max(size) > 1024:
            problems.append(f"texture {name}: {size[0]}x{size[1]} > 1024")

    usage = level_usage()
    tex_usage, kinds = texture_usage()

    # Every model file must be used somewhere (or explicitly whitelisted).
    unused = [m for m in models if m not in usage and not m.startswith("mon_")   # loaded by name in level_campus.gd
              and m not in INDIRECT_MODELS and m not in RETIRED_MODELS]
    if unused:
        problems.append("unused models: " + ", ".join(unused))
    # Every prop() reference must resolve to a file.
    for model in usage:
        if model not in models:
            problems.append(f"level references missing model: {model}")

    data = {"models": models, "textures": textures, "usage": usage,
            "texture_usage": tex_usage, "kinds": kinds, "problems": problems}

    if args.json:
        with open(args.json, "w", encoding="utf-8") as fh:
            json.dump(data, fh, indent=2)

    if args.md:
        lines = ["# ASSET AUDIT (generated by tools/asset_audit.py)", "",
                 "## Models", "",
                 "| Model | Tris | Budget | Class | Meshes | Anim | Skins | Used in | Status |",
                 "|---|---:|---:|---|---:|---:|---:|---|---|"]
        for name, st in models.items():
            used = ", ".join(usage.get(name, [])) or "—"
            status = "OVER" if st["over_budget"] else "OK"
            lines.append(f"| `{name}` | {st['triangles']} | {st['budget']} | {st['class']} | "
                         f"{st['meshes']} | {st['animations']} | {st['skins']} | {used} | {status} |")
        lines += ["", "## Textures", "",
                  "| Texture | Size | Kind(s) | Used in |", "|---|---|---|---|"]
        for name, st in textures.items():
            size = "×".join(str(x) for x in st["size"]) if st["size"] else "?"
            used = ", ".join(tex_usage.get(name, [])) or "—"
            lines.append(f"| `{name}.jpg` | {size} | {', '.join(kinds.get(name, []))} | {used} |")
        lines += ["", "## Problems", ""]
        lines += [f"- {p}" for p in problems] or ["- none"]
        with open(args.md, "w", encoding="utf-8") as fh:
            fh.write("\n".join(lines) + "\n")

    print(f"models={len(models)} textures={len(textures)} problems={len(problems)}")
    for p in problems:
        print("PROBLEM:", p)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
