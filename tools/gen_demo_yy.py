"""Writes the demo's .yy files and GMFracture.yyp by hand (never gm-cli resourcetool): python tools/gen_demo_yy.py"""
import os, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
G = os.path.join(ROOT, 'source', 'GMFracture_gml')
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from demo_templates import *

# event file -> (number, type)
EV = {"Create_0": (0, 0), "Step_0": (0, 3), "Draw_0": (0, 8), "Draw_64": (64, 8), "Draw_75": (75, 8), "CleanUp_0": (0, 12), "Other_72": (72, 7)}
d = os.path.join(G, 'objects', 'obj_fr_app')
write(os.path.join(d, 'obj_fr_app.yy'), object_yy('obj_fr_app', [EV[f[:-4]] for f in sorted(os.listdir(d)) if f.endswith('.gml')], None))
SCRIPTS = ["scr_fr_demo", "scr_fr_temple", "scr_fr_sword", "scr_fr_rich", "scr_fr_guardian", "scr_fr_window", "scr_fr_castle", "scr_fr_studio", "scr_fr_pages", "scr_fr_tests"]
for s in SCRIPTS:
    write(os.path.join(G, 'scripts', s, s + '.yy'), script_yy(s))
SHADERS = ["shd_fr_show", "shd_fr_depth", "shd_fr_dust", "shd_fr_rich", "shd_fr_nave", "shd_fr_glass", "shd_fr_glow"]
for s in SHADERS:
    write(os.path.join(G, 'shaders', s, s + '.yy'), shader_yy(s))
write(os.path.join(G, 'rooms', 'rm_fr_demo', 'rm_fr_demo.yy'), room_yy('rm_fr_demo', ['obj_fr_app']))

res = [("ExtensionCore", "extensions/ExtensionCore/ExtensionCore.yy"), ("GMFracture", "extensions/GMFracture/GMFracture.yy"),
       ("GMJolt", "extensions/GMJolt/GMJolt.yy")]  # the demo's physics
res += [(s, f"scripts/{s}/{s}.yy") for s in ["ExtensionCore_api", "ExtensionCore_exports", "GMFracture_API", "GMFracture_Tools", "GMJolt_API", "GMJolt_Tools"] + SCRIPTS]
res += [("obj_fr_app", "objects/obj_fr_app/obj_fr_app.yy"), ("rm_fr_demo", "rooms/rm_fr_demo/rm_fr_demo.yy")]
res += [(f, f"fonts/{f}/{f}.yy") for f in ["fnt_fr", "fnt_fr_mono"]]  # tools/make_fonts.py
res += [(s, f"shaders/{s}/{s}.yy") for s in SHADERS + ["shd_jolt"]]
files = [("", "guardian.bin")]  # tools/make_guardian.py
write(os.path.join(G, 'GMFracture.yyp'), project_yy('GMFracture', res, ['rm_fr_demo'], files))
print('ok', len(res), 'resources')
