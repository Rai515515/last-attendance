#!/usr/bin/env python3
"""Copies web/head_include.html into the Web export preset (html/head_include). Run before a web export."""
import re
head = open("web/head_include.html").read()
esc = head.replace("\\", "\\\\").replace('"', '\\"')
cfg = open("export_presets.cfg").read()
cfg2 = re.sub(r'html/head_include="(?:[^"\\]|\\.)*"', lambda m: 'html/head_include="' + esc + '"', cfg, count=1)
assert cfg2 != cfg or esc in cfg, "head_include key not found"
open("export_presets.cfg", "w").write(cfg2)
print("head_include synced,", len(head), "chars")
