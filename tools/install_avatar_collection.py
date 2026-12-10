#!/usr/bin/env python3
"""Validate the approved V5 avatar export; optionally install without overwrites.

Run from the Natter checkout. Default mode is read-only.
    python3 tools/install_avatar_collection.py assets/Natter-Avatar-Assets-V5.zip
    python3 tools/install_avatar_collection.py assets/Natter-Avatar-Assets-V5.zip --install
"""
from __future__ import annotations

import argparse
import io
import json
import math
from pathlib import Path
import zipfile

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
BASE = "assets/avatar_prototype/"
MANIFEST = BASE + "avatar_manifest.json"
ROSTER = {
    "brim": ("brim_v1", ("violet", "blue", "mint")),
    "zeev": ("zeev_v3", ("blue", "emerald", "coral")),
    "lumo": ("lumo_v6", ("sapphire", "amethyst", "amber")),
    "pixl": ("pixl_v10", ("moongold", "rosewood", "midnight")),
    "miri": ("miri_v4", ("blush", "lilac", "apricot")),
    "croft": ("croft_v4", ("moss", "earth", "lantern")),
}
EXPRESSIONS = ("friendly", "playful", "cheeky")
ACCESSORIES = ("none", "scarf", "satchel")


def require(condition, message):
    if not condition:
        raise ValueError(message)


def validate(archive):
    files = {}
    with zipfile.ZipFile(archive) as z:
        members = z.infolist()
        require(len(members) == 163 and len({m.filename for m in members}) == 163,
                "Expected exactly 162 images and one manifest, without duplicate entries.")
        require(all(not m.is_dir() and 0 < m.file_size <= 4 * 1024 * 1024 for m in members),
                "Unexpected ZIP entry size or directory.")
        require(sum(m.file_size for m in members) <= 180 * 1024 * 1024,
                "Archive exceeds expected size.")
        manifest_bytes = z.read(MANIFEST)
        manifest = json.loads(manifest_bytes)
        require(manifest["schemaVersion"] == 1 and manifest["artworkCount"] == 162,
                "Unexpected manifest version or artwork count.")
        require(set(manifest["characters"]) == set(ROSTER), "Incorrect character roster.")
        for character, (prefix, colours) in ROSTER.items():
            record = manifest["characters"][character]
            require(record["name"].lower() == character, f"Incorrect name: {character}")
            require([c["id"] for c in record["colours"]] == list(colours),
                    f"Incorrect colour catalogue: {character}")
            require(record["defaultColour"] == colours[0], f"Incorrect default: {character}")
            crop = record["portrait"]
            require(all(isinstance(crop[k], (float, int)) and math.isfinite(crop[k])
                        for k in ("scale", "left", "top"))
                    and 1 <= crop["scale"] <= 3
                    and -2 <= crop["left"] <= 0 and -2 <= crop["top"] <= 0,
                    f"Invalid portrait crop: {character}")
            expected = {f"{c}_{e}_{a}" for c in colours for e in EXPRESSIONS for a in ACCESSORIES}
            require(set(record["assets"]) == expected, f"Incomplete selections: {character}")
            seen = set()
            for key, name in record["assets"].items():
                colour, expression, accessory = key.split("_")
                face = "gentle" if character == "brim" and expression == "friendly" else expression
                stem = BASE + f"{prefix}_{colour}_{face}_{accessory}"
                allowed = {stem + ".webp"} if character == "brim" else {stem + ".webp", stem + ".png"}
                require(name in allowed and name not in files, f"Invalid or duplicate path: {name}")
                raw = z.read(name)
                with Image.open(io.BytesIO(raw)) as image:
                    require(image.format == ("WEBP" if name.endswith(".webp") else "PNG")
                            and image.size == (512, 512) and not getattr(image, "is_animated", False),
                            f"Invalid format, dimensions or frame count: {name}")
                    rgba = image.convert("RGBA")
                    require(rgba.getchannel("A").getextrema() == (0, 255),
                            f"Missing transparent background: {name}")
                    rgba.load()
                require(raw not in seen, f"Duplicate artwork: {name}")
                seen.add(raw)
                files[name] = raw
            print(f"{record['name']}: 27 / 27 valid")
        files[MANIFEST] = manifest_bytes
        require(set(z.namelist()) == set(files), "Unexpected files in export.")
    return files


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("zip", type=Path)
    parser.add_argument("--install", action="store_true", help="Write missing files only.")
    args = parser.parse_args()
    try:
        require("    - assets/avatar_prototype/" in (ROOT / "pubspec.yaml").read_text(),
                "Avatar asset directory is not registered in pubspec.yaml.")
        files = validate(args.zip)
        missing, identical, conflicts = [], [], []
        directory = ROOT / BASE
        require(directory.resolve() == directory and directory.is_dir(),
                "Expected existing non-symlink avatar directory.")
        for name, raw in files.items():
            path = ROOT / name
            if path.is_symlink() or (path.exists() and not path.is_file()):
                conflicts.append(name)
            elif not path.exists():
                missing.append(name)
            elif path.read_bytes() == raw:
                identical.append(name)
            else:
                conflicts.append(name)
        print(f"Existing identical: {len(identical)}; new files: {len(missing)}; conflicts: {len(conflicts)}")
        if conflicts:
            for name in conflicts:
                print("CONFLICT (not overwritten):", name)
            raise ValueError("Resolve differences before installation.")
        if args.install:
            created = []
            try:
                for name in missing:
                    path = ROOT / name
                    with path.open("xb") as f:
                        created.append(path)
                        f.write(files[name])
            except BaseException:
                for path in reversed(created):
                    path.unlink(missing_ok=True)
                raise
            print(f"PASS: installed {len(created)} new files; existing files unchanged.")
        else:
            print("PASS: 162 images and manifest validated. No files changed.")
        return 0
    except (OSError, ValueError, KeyError, TypeError, AttributeError, zipfile.BadZipFile) as exc:
        print(f"STOP: {exc}")
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
