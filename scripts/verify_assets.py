#!/usr/bin/env python3
"""Verify Kojaya Android artwork against docs/plan/android-assets.sha256.

Usage:
  python scripts/verify_assets.py --source /path/to/kojayaapp
  python scripts/verify_assets.py --source /path/to/kojayaapp --output build/LocalAssets

This script never modifies the Android checkout and fails with a non-zero exit
code if any required file is missing or its SHA-256 differs from the manifest.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import pathlib
import shutil
import subprocess
import sys


DEFAULT_MANIFEST = (
    pathlib.Path(__file__).resolve().parent.parent
    / "docs"
    / "plan"
    / "android-assets.sha256"
)


def parse_manifest(manifest_path: pathlib.Path) -> list[tuple[str, str]]:
    if not manifest_path.is_file():
        raise FileNotFoundError(f"Manifest not found: {manifest_path}")

    entries: list[tuple[str, str]] = []
    for line_no, raw_line in enumerate(
        manifest_path.read_text(encoding="utf-8").splitlines(), start=1
    ):
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split(None, 1)
        if len(parts) != 2:
            raise ValueError(f"Invalid manifest line {line_no}: {raw_line!r}")
        expected_hash, rel_path = parts[0].lower(), parts[1].strip()
        if len(expected_hash) != 64 or any(
            ch not in "0123456789abcdef" for ch in expected_hash
        ):
            raise ValueError(
                f"Invalid SHA-256 digest on line {line_no}: {expected_hash!r}"
            )
        entries.append((expected_hash, rel_path))
    return entries


def sha256_file(path: pathlib.Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest()


def build_xcassets(
    source_root: pathlib.Path,
    entries: list[tuple[str, str]],
    xcassets_dir: pathlib.Path,
) -> list[str]:
    """Generate an Xcode asset catalog containing verified logo and home artwork.

    Prepare PNG resources in the ignored build tree, never in the Android source.
    """
    if xcassets_dir.resolve() != DEFAULT_MANIFEST.parents[2] / "build/Brand/Kojaya.xcassets":
        raise ValueError("Use the project build/Brand/Kojaya.xcassets directory")
    xcassets_dir.mkdir(parents=True, exist_ok=True)
    (xcassets_dir / "Contents.json").write_text(
        json.dumps({"info": {"author": "xcode", "version": 1}}, indent=2) + "\n",
        encoding="utf-8",
    )

    created: list[str] = []
    for _, rel_path in entries:
        filename = pathlib.Path(rel_path).name
        stem = pathlib.Path(filename).stem
        icon = filename == "logo_k.png"
        imageset_dir = xcassets_dir / ("AppIcon.appiconset" if icon else f"{stem}.imageset")
        imageset_dir.mkdir(parents=True, exist_ok=True)
        src = source_root / pathlib.PurePosixPath(rel_path)
        filename = stem + ".png"
        target = imageset_dir / filename
        if icon:
            subprocess.run(["xcrun", "swift", "scripts/launcher.swift", str(src), str(target)], check=True)
        elif src.suffix == ".webp":
            subprocess.run(["sips", "-s", "format", "png", str(src), "--out", str(target)], check=True)
        else:
            shutil.copy2(src, target)
        contents = {
            "images": [
                {
                    "filename": filename,
                    "idiom": "universal",
                    **({"platform": "ios", "size": "1024x1024"} if icon else {"scale": "1x"}),
                }
            ],
            "info": {"author": "xcode", "version": 1},
        }
        (imageset_dir / "Contents.json").write_text(
            json.dumps(contents, indent=2) + "\n",
            encoding="utf-8",
        )
        created.append(stem)
    return created


def verify_assets(
    source_root: pathlib.Path,
    manifest_path: pathlib.Path = DEFAULT_MANIFEST,
    output_dir: pathlib.Path | None = None,
    xcassets_dir: pathlib.Path | None = None,
) -> tuple[list[str], list[str], list[str]]:
    entries = parse_manifest(manifest_path)
    matched: list[str] = []
    missing: list[str] = []
    mismatched: list[str] = []

    if not source_root.is_dir():
        raise NotADirectoryError(f"Source directory not found: {source_root}")

    for expected_hash, rel_path in entries:
        candidate = source_root / pathlib.PurePosixPath(rel_path)
        if not candidate.is_file():
            missing.append(rel_path)
            continue
        actual_hash = sha256_file(candidate)
        if actual_hash != expected_hash:
            mismatched.append(rel_path)
            continue
        matched.append(rel_path)

    if not missing and not mismatched:
        if output_dir is not None:
            output_dir.mkdir(parents=True, exist_ok=True)
            for _, rel_path in entries:
                src = source_root / pathlib.PurePosixPath(rel_path)
                dst = output_dir / pathlib.Path(rel_path).name
                shutil.copy2(src, dst)
        if xcassets_dir is not None:
            build_xcassets(source_root, entries, xcassets_dir)

    return matched, missing, mismatched


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Verify Kojaya Android artwork SHA-256 digests."
    )
    parser.add_argument(
        "--source",
        required=True,
        type=pathlib.Path,
        help="Path to the local kojayaapp repository root.",
    )
    parser.add_argument(
        "--manifest",
        type=pathlib.Path,
        default=DEFAULT_MANIFEST,
        help="Path to SHA-256 manifest file.",
    )
    parser.add_argument(
        "--output",
        type=pathlib.Path,
        default=None,
        help="Optional ignored build directory to copy verified files into.",
    )
    parser.add_argument(
        "--xcassets",
        type=pathlib.Path,
        default=None,
        help="Optional temporary directory to generate a verified .xcassets catalog into.",
    )
    args = parser.parse_args(argv)

    try:
        matched, missing, mismatched = verify_assets(
            source_root=args.source,
            manifest_path=args.manifest,
            output_dir=args.output,
            xcassets_dir=args.xcassets,
        )
    except (FileNotFoundError, NotADirectoryError, ValueError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 2

    total = len(matched) + len(missing) + len(mismatched)
    for rel_path in missing:
        print(f"MISSING: {rel_path}", file=sys.stderr)
    for rel_path in mismatched:
        print(f"MISMATCH: {rel_path}", file=sys.stderr)

    print(f"Verified {len(matched)}/{total} assets.")
    if missing or mismatched:
        return 1
    if args.output is not None:
        print(f"Copied verified assets to {args.output}")
    if args.xcassets is not None:
        print(f"Generated verified asset catalog at {args.xcassets}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
