#!/usr/bin/env python3
"""Create a clean source ZIP that includes the generated native ios/ project."""
from __future__ import annotations

import fnmatch
import os
import sys
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile


def should_exclude(relative_path: Path) -> bool:
    parts = relative_path.parts
    posix = relative_path.as_posix()
    excluded_prefixes = (
        ".git/", "node_modules/", ".npm/", "ios/Pods/", "ios/build/",
        "ios/DerivedData/", "ios/xcuserdata/", "android/.gradle/",
        "android/app/build/", "coverage/",
    )
    if any(posix.startswith(prefix) for prefix in excluded_prefixes):
        return True
    if any(part in {"node_modules", ".git", "Pods", "DerivedData", "xcuserdata"} for part in parts):
        return True

    name = relative_path.name
    if name == ".DS_Store" or name.endswith((".ipa", ".xcarchive", ".dSYM.zip")):
        return True
    if name == ".env" or (name.startswith(".env.") and name != ".env.example"):
        return True
    sensitive_patterns = ("*.p8", "*.p12", "*.mobileprovision", "*.cer", "*.pem", "*.key")
    return any(fnmatch.fnmatch(name, pattern) for pattern in sensitive_patterns)


def main() -> int:
    if len(sys.argv) != 2:
        print("Usage: package-source-with-ios.py OUTPUT.zip", file=sys.stderr)
        return 2

    root = Path.cwd().resolve()
    output = Path(sys.argv[1]).resolve()
    ios = root / "ios"
    if not ios.is_dir() or not (ios / "Podfile").is_file():
        print("ERROR: A generated ios/ directory with ios/Podfile is required.", file=sys.stderr)
        return 1

    xcode_projects = list(ios.glob("*.xcodeproj/project.pbxproj"))
    if len(xcode_projects) != 1:
        print(f"ERROR: Expected exactly one top-level Xcode project; found {len(xcode_projects)}.", file=sys.stderr)
        return 1

    output.parent.mkdir(parents=True, exist_ok=True)
    count = 0
    with ZipFile(output, "w", compression=ZIP_DEFLATED, compresslevel=6) as archive:
        for current_dir, dirnames, filenames in os.walk(root, topdown=True, followlinks=False):
            current = Path(current_dir)
            relative_dir = current.relative_to(root)
            kept_dirs = []
            for dirname in dirnames:
                candidate = relative_dir / dirname
                if not should_exclude(candidate / "__directory_marker__"):
                    kept_dirs.append(dirname)
            dirnames[:] = sorted(kept_dirs)

            for filename in sorted(filenames):
                path = current / filename
                if path.is_symlink() or not path.is_file():
                    continue
                relative = path.relative_to(root)
                if should_exclude(relative):
                    continue
                archive.write(path, relative.as_posix())
                count += 1

    with ZipFile(output, "r") as archive:
        names = set(archive.namelist())
        if "ios/Podfile" not in names:
            print("ERROR: ios/Podfile is missing from the ZIP.", file=sys.stderr)
            return 1
        if not any(name.startswith("ios/") and name.endswith(".xcodeproj/project.pbxproj") for name in names):
            print("ERROR: Xcode project file is missing from the ZIP.", file=sys.stderr)
            return 1
        bad_member = archive.testzip()
        if bad_member:
            print(f"ERROR: Corrupt ZIP member: {bad_member}", file=sys.stderr)
            return 1

    print(f"Created {output} with {count} files, including the generated ios/ project ({output.stat().st_size} bytes).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
