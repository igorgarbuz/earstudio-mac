#!/usr/bin/env python3
"""Generate the shared ES100 catalogue from a clean, pinned AutoEq checkout."""
import argparse
import json
import re
import subprocess
from collections import defaultdict
from pathlib import Path
from urllib.parse import unquote

RESOURCES = Path(__file__).resolve().parents[1] / "Packages/EarStudioKit/Sources/EarStudioCore/Resources"
CENTERS = [31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
GAIN = r"(-?\d+(?:\.\d)?)"


def checked_file(root, path):
    # Even a clean Git checkout can contain symlinks to private files outside it.
    if path.is_symlink() or root.resolve() not in path.resolve().parents or not path.is_file():
        raise ValueError(f"Expected a regular file inside the AutoEq checkout: {path}")
    return path


def index(results, filename):
    rows = {}
    for line in checked_file(results.parent, results / filename).read_text().splitlines():
        if line.startswith("- "):
            match = re.fullmatch(r"- \[(.+)\]\(\./(.+)\)(?: by .+)?", line)
            if not match:
                raise ValueError(f"Unrecognized index entry: {line}")
            name, path = match.groups()
            path = unquote(path)
            if path in rows or Path(path).is_absolute() or ".." in Path(path).parts:
                raise ValueError(f"Invalid or duplicate path: {path}")
            rows[path] = name
    if not rows:
        raise ValueError(f"Empty index: {filename}")
    return rows


def read_gains(file):
    lines = file.read_text().strip().splitlines()
    patterns = [rf"Preamp: {GAIN} dB"] + [
        rf"Filter {i}: ON PK Fc {hz} Hz Gain {GAIN} dB Q 1\.41"
        for i, hz in enumerate(CENTERS, 1)
    ]
    if len(patterns) != len(lines):
        raise ValueError(f"Unexpected filter count in {file}")
    gains = []
    for pattern, line in zip(patterns, lines):
        match = re.fullmatch(pattern, line)
        if not match:
            raise ValueError(f"Unexpected filter format in {file}: {line}")
        gains.append(float(match[1]))
    return gains


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("checkout", type=Path)
    parser.add_argument("revision", help="full AutoEq commit SHA")
    args = parser.parse_args()
    def git(*command):
        return subprocess.check_output(["git", "-C", args.checkout, *command], text=True).strip()
    if git("rev-parse", "HEAD") != args.revision or git("status", "--porcelain"):
        parser.error("Use a clean checkout at the requested full commit SHA.")
    results = args.checkout / "results"
    recommended = index(results, "README.md")
    profiles = index(results, "INDEX.md")
    if not recommended.items() <= profiles.items():
        raise ValueError("Recommended entries missing from full index")
    models = defaultdict(list)
    skipped = 0
    for path, name in profiles.items():
        directory = results / path
        profile = directory / (directory.name + " FixedBandEQ.txt")
        preamp, *bands = read_gains(checked_file(args.checkout, profile))
        if any(abs(value) > 12 for value in [preamp, *bands]):
            print(f"Skipped (outside ±12 dB): {path}")
            skipped += 1
            continue
        models[name].append(dict(source=str(Path(path).parent), recommended=path in recommended,
                                 preamp=preamp, bands=bands))
    if not models:
        raise ValueError("No compatible profiles")
    entries = [dict(name=name, profiles=sorted(models[name], key=lambda p: (not p["recommended"], p["source"])))
               for name in sorted(models, key=lambda n: (n.casefold(), n))]
    # One model per line keeps changes reviewable and output deterministic.
    rows = [json.dumps(entry, ensure_ascii=False, separators=(",", ":")) for entry in entries]
    content = '{"revision":"' + args.revision + '","models":[\n' + ",\n".join(rows) + '\n]}\n'
    license_text = checked_file(args.checkout, args.checkout / "LICENSE").read_bytes()
    (RESOURCES / "HeadphoneCatalog.json").write_text(content, encoding="utf-8")
    (RESOURCES / "AutoEq-LICENSE.txt").write_bytes(license_text)
    print(f"{len(models)} models, {len(profiles) - skipped} profiles included, {skipped} skipped")


if __name__ == "__main__":
    main()
