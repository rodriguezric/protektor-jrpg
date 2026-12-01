#!/usr/bin/env python3
"""Add a desktop export preset to export_presets.cfg if it isn't there.
    python3 tools/ensure_preset.py "<preset name>" windows|linux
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
plat = {"windows": "Windows Desktop", "linux": "Linux"}[platform]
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
debug/export_console_wrapper=0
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
