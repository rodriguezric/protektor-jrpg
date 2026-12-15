#!/usr/bin/env python3
"""Add an export preset to export_presets.cfg if it isn't there.
    python3 tools/ensure_preset.py "<preset name>" windows|linux|web|android
export_presets.cfg is gitignored, so the export scripts create what they need.
New presets copy the settings this project uses (embedded pack, x86_64, icon,
product name); tools/preset_features.sh then sets their tags and excludes,
and the export script keeps the version fields in step."""
import os, re, sys

name, platform = sys.argv[1], sys.argv[2]
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
path = os.path.join(root, "export_presets.cfg")
text = open(path).read() if os.path.exists(path) else ""
if re.search(r'^name="%s"$' % re.escape(name), text, re.M):
    sys.exit(0)
n = len(re.findall(r"^\[preset\.\d+\]$", text, re.M))
if platform == "android":
    # Android presets carry ~200 SDK/package options, so copy the site build's
    # "Android" preset (set up once in Project > Export) instead of writing them
    blocks = re.split(r"(?m)^(?=\[preset\.\d+(?:\.options)?\]$)", text)
    src = [i for i, b in enumerate(blocks) if re.search(r'^name="Android"$', b, re.M)]
    if not src or src[0] + 1 >= len(blocks):
        sys.exit('No "Android" preset in export_presets.cfg to copy: add one in Project > Export.')
    main, opts = blocks[src[0]], blocks[src[0] + 1]
    main = re.sub(r"^\[preset\.\d+\]", f"[preset.{n}]", main)
    main = re.sub(r'(?m)^name=".*"$', f'name="{name}"', main)
    main = re.sub(r"(?m)^runnable=.*$", "runnable=false", main)
    main = re.sub(r'(?m)^export_path=".*"$', 'export_path=""', main)
    opts = re.sub(r"^\[preset\.\d+\.options\]", f"[preset.{n}.options]", opts)
    open(path, "a").write("\n" + main.rstrip("\n") + "\n\n" + opts.rstrip("\n") + "\n")
    print("added preset", name)
    sys.exit(0)
plat = {"windows": "Windows Desktop", "linux": "Linux", "web": "Web"}[platform]
head = f'''
[preset.{n}]

name="{name}"
platform="{plat}"
runnable=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter="tools/*, exports/*"
export_path=""
patches=PackedStringArray()
encryption_include_filters=""
encryption_exclude_filters=""
seed=0
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.{n}.options]

custom_template/debug=""
custom_template/release=""
'''
if platform == "web":
    # itch.io: single-threaded (no SharedArrayBuffer / cross-origin headers
    # needed), the canvas fills the iframe, no PWA service worker (it only
    # caches stale builds inside itch's iframe)
    head += '''variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=false
html/export_icon=true
html/custom_html_shell=""
html/head_include=""
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
html/experimental_virtual_keyboard=false
progressive_web_app/enabled=false
progressive_web_app/ensure_cross_origin_isolation_headers=false
progressive_web_app/background_color=Color(0.086, 0.075, 0.122, 1)
'''
else:
    head += '''debug/export_console_wrapper=0
binary_format/embed_pck=true
texture_format/s3tc_bptc=true
texture_format/etc2_astc=false
binary_format/architecture="x86_64"
'''
if platform == "windows":
    head += '''codesign/enable=false
application/modify_resources=true
application/icon="res://icon.ico"
application/icon_interpolation=4
application/file_version="0.0.0.0"
application/product_version="0.0.0.0"
application/company_name="Bayerian"
application/product_name="Protektor: Children of the Void"
application/file_description="Protektor: Children of the Void"
application/copyright=""
application/trademarks=""
application/export_angle=0
application/export_d3d12=0
'''
open(path, "a").write(head)
print("added preset", name)
