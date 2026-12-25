#!/usr/bin/env python3
"""Render the Hushtap icon set from hushtap-glyph.svg (macOS only: uses qlmanage and sips).

Writes the Icon Composer layers, the in-app icon previews, the Live Activity icons,
the sticker logo and the website icon. Run from the repo root:

  python3 design/make_icons.py
"""

import json
import os
import shutil
import subprocess
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GLYPH = os.path.join(ROOT, "design", "hushtap-glyph.svg")

# icon bundle -> (preview background, cap colour). Backgrounds match the
# original icon.json fills, which are kept as they are (light and dark included).
# Bundle names are internal and kept.
VARIANTS = {
  "foqos-icon": ("#F2F7EB", None),
  "foqos-icon-blue": ("#0433FF", "#FFFFFF"),
  "foqos-icon-cat": ("#D6D6D6", None),
  "foqos-icon-pop": ("#FFFFFF", "#DB34F2"),
  "foqos-icon-original": ("#FFFFFF", None),
}
PREVIEW_SETS = {
  "foqos-icon": "AppIconDefaultPreview",
  "foqos-icon-blue": "AppIconBluePreview",
  "foqos-icon-cat": "AppIconCatPreview",
  "foqos-icon-pop": "AppIconPopPreview",
  "foqos-icon-original": "AppIconOriginalPreview",
}
LIVE_SETS = {
  "foqos-icon-blue": "LiveActivityAppIconBlue",
  "foqos-icon-cat": "LiveActivityAppIconCat",
  "foqos-icon-pop": "LiveActivityAppIconPop",
  "foqos-icon-original": "LiveActivityAppIconOriginal",
}


def glyph_svg(caps=None, background=None):
  svg = open(GLYPH).read()
  if caps:
    svg = svg.replace('stop-color="#A46CC0"', 'stop-color="%s"' % caps)
    svg = svg.replace('stop-color="#7A4596"', 'stop-color="%s"' % caps)
  if background:
    rect = '<rect width="1024" height="1024" rx="230" fill="%s"/>' % background
    svg = svg.replace("<defs>", rect + "<defs>", 1)
  return svg


def render(svg, out_png, size, tmp):
  src = os.path.join(tmp, os.path.basename(out_png) + ".svg")
  with open(src, "w") as f:
    f.write(svg)
  subprocess.run(["qlmanage", "-t", "-s", "1024", "-o", tmp, src],
                 check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
  rendered = src + ".png"
  if size != 1024:
    subprocess.run(["sips", "-z", str(size), str(size), rendered],
                   check=True, stdout=subprocess.DEVNULL)
  shutil.move(rendered, out_png)


def srgb(hex_colour):
  r, g, b = (int(hex_colour[i:i + 2], 16) / 255 for i in (1, 3, 5))
  return "srgb:%.5f,%.5f,%.5f,1.00000" % (r, g, b)


def replace_images(imageset, svg, tmp):
  """Re-render every image in an imageset at its current size, keeping file names."""
  folder = os.path.join(ROOT, imageset)
  contents = json.load(open(os.path.join(folder, "Contents.json")))
  for entry in contents["images"]:
    name = entry.get("filename")
    if not name:
      continue
    path = os.path.join(folder, name)
    size = 500
    if name.endswith(".png") and os.path.exists(path):
      out = subprocess.run(["sips", "-g", "pixelWidth", path], capture_output=True, text=True)
      size = int(out.stdout.split()[-1])
    if not name.endswith(".png"):
      os.remove(path)
      name = os.path.splitext(name)[0] + ".png"
      entry["filename"] = name
    render(svg, os.path.join(folder, name), size, tmp)
  with open(os.path.join(folder, "Contents.json"), "w") as f:
    json.dump(contents, f, indent=2)
    f.write("\n")


def main():
  tmp = tempfile.mkdtemp()
  for bundle, (bg, caps) in VARIANTS.items():
    icon_dir = os.path.join(ROOT, "Foqos", bundle + ".icon")
    assets = os.path.join(icon_dir, "Assets")
    shutil.rmtree(assets, ignore_errors=True)
    os.makedirs(assets)
    render(glyph_svg(caps), os.path.join(assets, "glyph.png"), 1024, tmp)
    original = subprocess.run(
      ["git", "show", "HEAD:Foqos/%s.icon/icon.json" % bundle],
      cwd=ROOT, capture_output=True, text=True, check=True).stdout
    icon = json.loads(original)
    for group in icon.get("groups", []):
      for layer in group.get("layers", []):
        layer["image-name"] = "glyph.png"
        layer["name"] = "glyph"
        layer.pop("position", None)
    with open(os.path.join(icon_dir, "icon.json"), "w") as f:
      json.dump(icon, f, indent=2)
      f.write("\n")

    full = glyph_svg(caps, bg)
    replace_images("Foqos/Assets.xcassets/%s.imageset" % PREVIEW_SETS[bundle], full, tmp)
    if bundle in LIVE_SETS:
      replace_images("Foqos/LiveActivityAssets.xcassets/%s.imageset" % LIVE_SETS[bundle], full, tmp)

  sticker = glyph_svg()
  for s in ("Foqos/Assets.xcassets/FoqosStickerLogo.imageset",
            "FoqosWidget/Assets.xcassets/FoqosStickerLogo.imageset"):
    replace_images(s, sticker, tmp)

  site = os.path.join(ROOT, "..", "mealbuddy", "static_website", "hushtap")
  if os.path.isdir(site):
    render(glyph_svg(None, VARIANTS["foqos-icon"][0]), os.path.join(site, "icon.png"), 512, tmp)
  shutil.rmtree(tmp)
  print("Icons rendered.")


if __name__ == "__main__":
  main()
