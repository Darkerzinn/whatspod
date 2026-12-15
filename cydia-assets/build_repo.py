#!/usr/bin/env python3
"""Build a flat, legacy-compatible APT/Cydia repository without publishing it."""
from __future__ import annotations
import argparse
import bz2
from datetime import datetime, timezone
from email.utils import format_datetime
import gzip
import hashlib
from pathlib import Path
import shutil
import subprocess
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_REPO = ROOT / 'docs' / 'cydia'
PACKAGE_ID = 'com.sixxdesign.ipodwhatsapp'


def digest(name: str, path: Path) -> str:
    h = hashlib.new(name)
    h.update(path.read_bytes())
    return h.hexdigest()


def deb_field(path: Path, field: str) -> str:
    return subprocess.run(['dpkg-deb', '-f', str(path), field], check=True, capture_output=True, text=True).stdout.strip()


def latest_deb(paths: list[Path]) -> Path:
    if not paths:
        raise SystemExit('No WhatsPod .deb packages found')
    latest = paths[0]
    for candidate in paths[1:]:
        newer = subprocess.run(['dpkg', '--compare-versions', deb_field(candidate, 'Version'), 'gt', deb_field(latest, 'Version')])
        if newer.returncode == 0:
            latest = candidate
    return latest


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--base-url', help='Approved public HTTPS URL of the Cydia repo, e.g. https://owner.github.io/repo/')
    parser.add_argument('--deb', type=Path, help='Package to add; defaults to the newest package in native/packages/')
    parser.add_argument('--repo-dir', type=Path, default=DEFAULT_REPO, help='Repository output directory (default: docs/cydia/)')
    args = parser.parse_args()
    base = None
    if args.base_url:
        parsed = urlparse(args.base_url)
        if parsed.scheme != 'https' or not parsed.netloc or parsed.username or parsed.password or parsed.query or parsed.fragment:
            parser.error('--base-url must be an HTTPS URL without credentials, query or fragment')
        base = args.base_url.rstrip('/') + '/'
    if args.deb:
        DEB = args.deb if args.deb.is_absolute() else ROOT / args.deb
    else:
        DEB = latest_deb(list((ROOT / 'native' / 'packages').glob(f'{PACKAGE_ID}_*_iphoneos-arm.deb')))
    REPO = args.repo_dir if args.repo_dir.is_absolute() else ROOT / args.repo_dir
    if not DEB.is_file():
        raise SystemExit(f'Missing package: {DEB}')
    if deb_field(DEB, 'Package') != PACKAGE_ID or deb_field(DEB, 'Architecture') != 'iphoneos-arm':
        raise SystemExit(f'Unexpected package identity or architecture: {DEB}')
    REPO.mkdir(parents=True, exist_ok=True)
    (REPO / 'debs').mkdir(exist_ok=True)
    shutil.copy2(DEB, REPO / 'debs' / DEB.name)
    staged_icon = ROOT / 'docs' / 'cydia' / 'CydiaIcon.png'
    if not (REPO / 'CydiaIcon.png').is_file() and staged_icon.is_file():
        shutil.copy2(staged_icon, REPO / 'CydiaIcon.png')
    if not (REPO / 'CydiaIcon.png').is_file():
        raise SystemExit('Missing CydiaIcon.png; first run cydia-assets/build_icons.py')
    (REPO / '.nojekyll').write_text('', encoding='utf-8')
    result = subprocess.run(['dpkg-scanpackages', '--multiversion', 'debs', '/dev/null'], cwd=REPO, check=True, capture_output=True, text=True)
    package_index = result.stdout
    if not package_index.strip():
        raise SystemExit('Generated empty Packages index')
    if base:
        blocks = []
        for block in package_index.strip().split('\n\n'):
            if not any(line.startswith('Icon: ') for line in block.splitlines()):
                block += f'\nIcon: {base}CydiaIcon.png'
            blocks.append(block)
        package_index = '\n\n'.join(blocks) + '\n'
    packages = REPO / 'Packages'
    packages.write_text(package_index, encoding='utf-8')
    raw = packages.read_bytes()
    (REPO / 'Packages.gz').write_bytes(gzip.compress(raw, compresslevel=9, mtime=0))
    (REPO / 'Packages.bz2').write_bytes(bz2.compress(raw, compresslevel=9))
    files = [REPO / 'Packages', REPO / 'Packages.gz', REPO / 'Packages.bz2']
    newest = latest_deb(list((REPO / 'debs').glob(f'{PACKAGE_ID}_*_iphoneos-arm.deb')))
    release = [
        'Origin: SixxDesign',
        'Label: WhatsPod',
        'Suite: stable',
        'Version: ' + deb_field(newest, 'Version'),
        'Codename: whatspod',
        'Date: ' + format_datetime(datetime.now(timezone.utc), usegmt=True),
        'Architectures: iphoneos-arm',
        'Description: Repositorio Cydia do WhatsPod para iPod touch',
        'MD5Sum:',
    ]
    release += [f' {digest("md5", p)} {p.stat().st_size:>12} {p.name}' for p in files]
    release += ['SHA256:']
    release += [f' {digest("sha256", p)} {p.stat().st_size:>12} {p.name}' for p in files]
    (REPO / 'Release').write_text('\n'.join(release) + '\n', encoding='utf-8')
    print(f'Repository created at {REPO}')
    print(f'Debian package: {DEB.name}')
    print('Package icon URL:', base + 'CydiaIcon.png' if base else 'pending approved public HTTPS base URL')


if __name__ == '__main__':
    main()
