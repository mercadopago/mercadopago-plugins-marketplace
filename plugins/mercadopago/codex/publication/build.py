#!/usr/bin/env python3
"""Rebuild the Codex directory candidate or verify a local ZIP."""

import argparse
import hashlib
import io
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile


PUBLICATION = Path(__file__).resolve().parent
PLUGIN = PUBLICATION.parent
REPOSITORY = PLUGIN.parents[2]
MANIFEST = ".codex-plugin/plugin.json"
SHARED = {
    "LICENSE": REPOSITORY / "LICENSE",
    "NOTICE": REPOSITORY / "NOTICE",
    "assets/mercadopago.svg": REPOSITORY / "docs/assets/mercadopago-logo.svg",
}


def build_archive(staging):
    members = sorted((PUBLICATION / "files.txt").read_text(encoding="utf-8").splitlines())
    if len(set(members)) != len(members):
        raise ValueError("duplicate entry in files.txt")

    for member in members:
        relative = Path(member)
        if relative.is_absolute() or ".." in relative.parts or relative.as_posix() != member:
            raise ValueError(f"invalid archive path: {member!r}")
        source = PUBLICATION / "overrides" / member
        if not source.exists():
            source = SHARED.get(member, PLUGIN / member)
        if not source.is_file() or source.resolve() != source:
            raise ValueError(f"missing or symlinked source: {member}")
        destination = staging / member
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, destination)

    subprocess.run(
        ["git", "apply", "--no-index", "--whitespace=nowarn", str(PUBLICATION / "directory.patch")],
        cwd=staging,
        check=True,
    )
    manifest = json.loads((staging / MANIFEST).read_text(encoding="utf-8"))
    version = manifest["version"]
    runtime_version = json.loads((PLUGIN / MANIFEST).read_text(encoding="utf-8"))["version"]
    if version != runtime_version or not re.fullmatch(r"[0-9][A-Za-z0-9.+-]*", version):
        raise ValueError("directory and runtime manifests must have the same valid version")

    archive = io.BytesIO()
    with zipfile.ZipFile(archive, "w") as output:
        for member in members:
            path = staging / member
            if not path.is_file() or path.resolve() != path:
                raise ValueError(f"missing or symlinked package entry: {member}")
            info = zipfile.ZipInfo(member, date_time=(1980, 1, 1, 0, 0, 0))
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            info.compress_type = zipfile.ZIP_STORED
            output.writestr(info, path.read_bytes())
    return PUBLICATION / f"mercadopago-codex-{version}-candidate.zip", archive.getvalue()


def check_card_numbers(member, content):
    # Card numbers in test guides can use spaces or hyphens between digits.
    for match in re.finditer(r"(?<![0-9])[0-9](?:[ -]?[0-9]){12,18}(?![0-9])", content):
        digits = [int(char) for char in match.group() if char.isdigit()]
        doubled = [digit * 2 for digit in digits[-2::-2]]
        checksum = sum(digits[::-2]) + sum(n - 9 if n > 9 else n for n in doubled)
        if checksum % 10 == 0:
            raise ValueError(f"{member}: possible embedded card number; link to the official test-card page")


def test_package(package):
    with tempfile.TemporaryDirectory() as scratch:
        with zipfile.ZipFile(package) as archive:
            for member in archive.namelist():
                if Path(member).suffix in {".md", ".mjs", ".json", ".yaml", ".yml", ".txt"}:
                    check_card_numbers(member, archive.read(member).decode("utf-8"))
            archive.extractall(scratch)
        for suite in sorted((PLUGIN / "scripts").glob("test-*.mjs")):
            test = Path(scratch) / "scripts" / suite.name
            shutil.copyfile(suite, test)
            subprocess.run(["node", str(test), "--directory-candidate"], check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="verify the candidate without writing it")
    parser.add_argument("--test", action="store_true", help="build the ZIP in memory and run the Node suites on its contents")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as scratch:
        package, data = build_archive(Path(scratch).resolve())
    if args.check:
        if not package.is_file() or package.read_bytes() != data:
            raise ValueError(f"{package.name} is missing or stale; run build.py to regenerate it")
    elif not args.test:
        with tempfile.TemporaryDirectory(dir=PUBLICATION) as scratch:
            replacement = Path(scratch) / package.name
            replacement.write_bytes(data)
            os.replace(replacement, package)
    if args.test:
        test_package(io.BytesIO(data))
    print(f"{hashlib.sha256(data).hexdigest()}  {package.name}")


if __name__ == "__main__":
    try:
        main()
    except (KeyError, OSError, ValueError, subprocess.CalledProcessError) as error:
        sys.exit(f"Package build failed: {error}")
