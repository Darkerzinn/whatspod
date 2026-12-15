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
REPO = ROOT / 'docs' / 'cydia'
CONTROL = ROOT / 'native/control'


def control_field(name: str) -> str:
    for line in CONTROL.read_text(encoding='utf-8').splitlines():
        if line.startswith(f'{name}:'):
            return line.split(':', 1)[1].strip()
    raise SystemExit(f'Missing {name} field in {CONTROL}')


PACKAGE = control_field('Package')
VERSION = control_field('Version')
ARCHITECTURE = control_field('Architecture')
DEB = ROOT / 'native/packages' / f'{PACKAGE}_{VERSION}_{ARCHITECTURE}.deb'


def digest(name: str, path: Path) -> str:
    h = hashlib.new(name)
    h.update(path.read_bytes())
    return h.hexdigest()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--base-url', help='Approved public HTTPS URL of the Cydia repo, e.g. https://owner.github.io/repo/')
    args = parser.parse_args()
    base = None
    if args.base_url:
        parsed = urlparse(args.base_url)
        if parsed.scheme != 'https' or not parsed.netloc or parsed.username or parsed.password or parsed.query or parsed.fragment:
            parser.error('--base-url must be an HTTPS URL without credentials, query or fragment')
        base = args.base_url.rstrip('/') + '/'
    if not DEB.is_file():
        raise SystemExit(f'Missing rebuilt package: {DEB}')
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
        paragraphs = [paragraph.strip() for paragraph in package_index.strip().split('\n\n') if paragraph.strip()]
        package_index = '\n\n'.join(paragraph + f'\nIcon: {base}CydiaIcon.png' for paragraph in paragraphs) + '\n'
    packages = REPO / 'Packages'
    packages.write_text(package_index, encoding='utf-8')
    raw = packages.read_bytes()
    (REPO / 'Packages.gz').write_bytes(gzip.compress(raw, compresslevel=9, mtime=0))
    (REPO / 'Packages.bz2').write_bytes(bz2.compress(raw, compresslevel=9))
    files = [REPO / 'Packages', REPO / 'Packages.gz', REPO / 'Packages.bz2']
    release = [
        'Origin: SixxDesign',
        'Label: WhatsPod',
        'Suite: stable',
        'Version: ' + VERSION,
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
