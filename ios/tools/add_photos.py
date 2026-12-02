#!/usr/bin/env python3
"""Add your own meal photos to Mimi. Run on a Mac, from the repo root:

    python3 ios/tools/add_photos.py

1. Put photos in ios/photos-inbox/, named after the meal: black-bean-tacos.jpg,
   egg-edamame-rice-bowl.heic, and so on. The names are in ios/photos/SHOTLIST.md.
   JPEG, HEIC (straight from an iPhone) and PNG all work.
2. Run the script. For each photo it crops the centre to a 2:3 portrait, resizes it to
   1080 × 1620, saves it into the meal's image set, and marks the meal as a real photo so
   the "Illustrative photo" label goes away. Originals move to ios/photos-inbox/done/.

Uses `sips`, which comes with macOS. Nothing to install.
"""
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
INBOX = ROOT / "photos-inbox"
ASSETS = ROOT / "Mimi/Resources/Assets.xcassets"
FIXTURES = ROOT / "MimiCore/Sources/MimiCore/Fixtures.swift"
REAL = ROOT / "Mimi/App/RealPhotos.swift"
OUT_W, OUT_H = 1080, 1620
EXTENSIONS = {".jpg", ".jpeg", ".heic", ".png"}


def meal_assets() -> dict[str, str]:
    """Meal id -> its photo asset name, read from the meal data."""
    text = FIXTURES.read_text()
    found = re.findall(r'id: "([^"]+)", name: "[^"]+",.*?photo: \.asset\("([^"]+)"\)', text, re.S)
    return dict(found)


def size(path: Path) -> tuple[int, int]:
    out = subprocess.run(["sips", "-g", "pixelWidth", "-g", "pixelHeight", str(path)],
                         capture_output=True, text=True, check=True).stdout
    w = int(re.search(r"pixelWidth: (\d+)", out).group(1))
    h = int(re.search(r"pixelHeight: (\d+)", out).group(1))
    return w, h


def convert(src: Path, dest: Path) -> tuple[int, int]:
    tmp = dest.with_suffix(".tmp.jpg")
    subprocess.run(["sips", "-s", "format", "jpeg", str(src), "--out", str(tmp)], capture_output=True, check=True)
    w, h = size(tmp)
    # Centre-crop to 2:3 portrait.
    if w * 3 > h * 2:
        cw, ch = h * 2 // 3, h
    else:
        cw, ch = w, w * 3 // 2
    subprocess.run(["sips", "--cropToHeightWidth", str(ch), str(cw), str(tmp)], capture_output=True, check=True)
    subprocess.run(["sips", "--resampleHeightWidth", str(OUT_H), str(OUT_W), "-s", "formatOptions", "82",
                    str(tmp), "--out", str(dest)], capture_output=True, check=True)
    tmp.unlink(missing_ok=True)
    return w, h


def write_real(names: set[str]) -> None:
    body = ",\n".join(f'        "{n}"' for n in sorted(names))
    REAL.write_text(
        "// Updated by ios/tools/add_photos.py. Do not edit by hand.\n\n"
        "/// Meal photos taken by a person (not AI illustrations). These meals don't get the\n"
        "/// \"Illustrative photo\" label.\n"
        "enum RealPhotos {\n"
        f"    static let assetNames: Set<String> = [{chr(10) + body + ',' + chr(10) + '    ' if names else ''}]\n"
        "}\n"
    )


def main() -> int:
    if shutil.which("sips") is None:
        print("This needs macOS (it uses sips). Run it on your Mac.")
        return 1
    INBOX.mkdir(exist_ok=True)
    assets = meal_assets()
    real = set(re.findall(r'"([^"]+)"', REAL.read_text().split("assetNames", 1)[1])) if REAL.exists() else set()
    added, skipped = [], []
    for photo in sorted(INBOX.iterdir()):
        if photo.is_dir() or photo.suffix.lower() not in EXTENSIONS:
            continue
        meal_id = photo.stem.lower().strip().replace(" ", "-").replace("_", "-")
        asset = assets.get(meal_id)
        if asset is None:
            skipped.append(f"{photo.name}: no meal with the id '{meal_id}' (see SHOTLIST.md)")
            continue
        imageset = ASSETS / f"{asset}.imageset"
        dest = imageset / f"{asset}.jpg"
        w, h = convert(photo, dest)
        if min(w, h) < 1000:
            print(f"  note: {photo.name} is only {w}×{h}; it may look soft full-screen")
        (imageset / "Contents.json").write_text(
            '{\n  "images" : [ { "filename" : "%s.jpg", "idiom" : "universal" } ],\n'
            '  "info" : { "author" : "xcode", "version" : 1 }\n}\n' % asset
        )
        for old in imageset.iterdir():
            if old.name not in {f"{asset}.jpg", "Contents.json"}:
                old.unlink()
        real.add(asset)
        (INBOX / "done").mkdir(exist_ok=True)
        shutil.move(str(photo), str(INBOX / "done" / photo.name))
        added.append(meal_id)
    write_real(real)
    print(f"Added {len(added)} photo(s): {', '.join(added) or 'none'}")
    for line in skipped:
        print("  skipped " + line)
    print(f"{len(real)} of {len(assets)} meals now have real photos.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
