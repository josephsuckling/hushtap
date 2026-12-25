#!/usr/bin/env python3
"""Apply the values in brand.json across the project.

Safe to run again: brand.applied.json records the values currently in the code,
so a later run swaps those for whatever brand.json says now.

Usage (from the repo root):
  python3 scripts/rebrand.py           # apply
  python3 scripts/rebrand.py --dry-run # list the files that would change

Internal identifiers (Swift type names, target and folder names, asset names,
UserDefaults keys) are deliberately left alone: users never see them, and
renaming them would break existing installs and the Xcode project.
"""

import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BRAND = os.path.join(ROOT, "brand.json")
APPLIED = os.path.join(ROOT, "brand.applied.json")
PLACEHOLDER_TEAM = "YOUR_TEAM_ID"

ORIGINAL = {
  "appName": "Foqos",
  "wordmark": "foqos",
  "bundlePrefix": "dev.ambitionsoftware.foqos",
  "teamId": "YR54789JNV",
  "domain": "foqos.app",
  "githubRepo": "awaseem/foqos",
}

SKIP_DIRS = {".git", "build", "DerivedData", ".build", "node_modules"}
SKIP_SUFFIXES = (".icon", ".xcassets")  # image bundles: handled by hand
TEXT_EXT = {
  ".swift", ".plist", ".entitlements", ".pbxproj", ".xcscheme", ".xcconfig",
  ".md", ".html", ".css", ".js", ".json", ".yml", ".yaml", ".sh", ".txt", ".xml",
}
EXTRA_FILES = {"Makefile"}
# Files describing the upstream project, kept as attribution.
KEEP_FILES = {"LICENSE", "README.md", "brand.json", "brand.applied.json", "scripts/rebrand.py"}

SWIFT_STRING = re.compile(r'"(?:[^"\\\n]|\\.)*"')
PLIST_STRING = re.compile(r"<string>[^<]*</string>")


def load(path, fallback=None):
  if os.path.exists(path):
    with open(path) as f:
      return json.load(f)
  return fallback


def word(name):
  return re.compile(r"(?<![A-Za-z0-9_])" + re.escape(name) + r"(?![A-Za-z0-9_])")


def domain_re(domain):
  return re.compile(r"(?<![A-Za-z0-9.\-])(?:www\.)?" + re.escape(domain) + r"(?![A-Za-z0-9\-])")


def iter_files():
  for dirpath, dirnames, filenames in os.walk(ROOT):
    dirnames[:] = [
      d for d in dirnames if d not in SKIP_DIRS and not d.endswith(SKIP_SUFFIXES)
    ]
    for name in filenames:
      path = os.path.join(dirpath, name)
      rel = os.path.relpath(path, ROOT)
      if rel in KEEP_FILES:
        continue
      if os.path.splitext(name)[1] in TEXT_EXT or name in EXTRA_FILES:
        yield path, rel


def main():
  dry = "--dry-run" in sys.argv
  new = load(BRAND)
  old = load(APPLIED, ORIGINAL)
  if new["teamId"] == PLACEHOLDER_TEAM:
    print("teamId is still YOUR_TEAM_ID: leaving the Team ID as it is for now.")
    new = dict(new, teamId=old["teamId"])

  old_name, new_name = old["appName"], new["appName"]
  name_re = word(old_name)
  wordmark_lit = '"%s"' % old["wordmark"]
  dom_re = domain_re(old["domain"])
  changed = []

  def swap_name(text):
    return name_re.sub(new_name, text)

  for path, rel in iter_files():
    try:
      with open(path, encoding="utf-8") as f:
        src = f.read()
    except UnicodeDecodeError:
      continue
    out = src
    is_xcodeproj = ".xcodeproj" in rel

    # Bundle IDs, App Group, iCloud store, logger subsystems.
    out = out.replace(old["bundlePrefix"], new["bundlePrefix"])
    out = out.replace(old["teamId"], new["teamId"])
    out = out.replace(old["githubRepo"], new["githubRepo"])
    # Product file names such as "foqos.app" live in the project: not a domain.
    if not is_xcodeproj and rel != "Makefile":
      out = dom_re.sub(new["domain"], out)
    out = out.replace(old["wordmark"] + "://", new["wordmark"] + "://")

    # Visible app name.
    if rel.endswith(".swift"):
      lines, in_multi = [], False
      for line in out.split("\n"):
        if line.count('"""') % 2 == 1:
          in_multi = not in_multi
          lines.append(swap_name(line))
        elif in_multi:
          lines.append(swap_name(line))
        else:
          line = SWIFT_STRING.sub(lambda m: swap_name(m.group(0)), line)
          # Catches literals nested in interpolations, e.g. "\(x ?? "Foqos")".
          line = line.replace('"%s"' % old_name, '"%s"' % new_name)
          lines.append(line.replace(wordmark_lit, '"%s"' % new["wordmark"]))
      out = "\n".join(lines)
    elif rel.endswith((".plist", ".entitlements")):
      out = PLIST_STRING.sub(lambda m: swap_name(m.group(0)), out)
    elif rel.endswith(".pbxproj"):
      out = "\n".join(
        swap_name(l) if ("INFOPLIST_KEY_" in l or "PRODUCT_NAME" in l) else l
        for l in out.split("\n")
      )
    elif rel.endswith(".xcscheme") or rel == "Makefile":
      out = out.replace(old_name + " for Mac", new_name + " for Mac")
    elif rel.startswith("site/"):
      # Lines naming the upstream project are attribution: keep them.
      out = "\n".join(
        l if "Foqos project" in l else swap_name(l) for l in out.split("\n")
      )

    if out != src:
      changed.append(rel)
      if not dry:
        with open(path, "w", encoding="utf-8") as f:
          f.write(out)

  if not dry:
    write_site_files(new)
    with open(APPLIED, "w") as f:
      json.dump(new, f, indent=2)
      f.write("\n")

  print(("Would change" if dry else "Changed") + " %d files:" % len(changed))
  for rel in sorted(changed):
    print("  " + rel)


def write_site_files(brand):
  """Files on the website that are generated from brand.json."""
  site = os.path.join(ROOT, "site")
  wk = os.path.join(site, ".well-known")
  os.makedirs(wk, exist_ok=True)
  app_id = "%s.%s" % (brand["teamId"], brand["bundlePrefix"])
  aasa = {
    "applinks": {
      "details": [
        {
          "appIDs": [app_id],
          "components": [{"/": "/profile/*"}, {"/": "/navigate/*"}],
        }
      ]
    }
  }
  with open(os.path.join(wk, "apple-app-site-association"), "w") as f:
    json.dump(aasa, f, indent=2)
    f.write("\n")
  cname = os.path.join(site, "CNAME")
  if brand.get("useCustomDomain"):
    with open(cname, "w") as f:
      f.write(brand["domain"] + "\n")
  elif os.path.exists(cname):
    os.remove(cname)


if __name__ == "__main__":
  main()
