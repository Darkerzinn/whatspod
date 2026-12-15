#!/usr/bin/env python3
"""Validate iPod touch 5 full-screen launch assets in an app bundle or Debian package."""
import plistlib
import stat
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

EXPECTED = {
    "Default-568h": {
        "orientation": "Portrait",
        "size": "{320, 568}",
        "pixels": (640, 1136),
    },
    "Default-Landscape-568h": {
        "orientation": "Landscape",
        "size": "{568, 320}",
        "pixels": (1136, 640),
    },
}


def fail(message):
    raise SystemExit("ERRO validação tela cheia: " + message)


def png_size(path):
    with path.open("rb") as stream:
        header = stream.read(24)
    if len(header) != 24 or header[:8] != b"\x89PNG\r\n\x1a\n" or header[12:16] != b"IHDR":
        fail(f"arquivo não é PNG válido: {path.name}")
    return struct.unpack(">II", header[16:24])


def inspect_app(app):
    plist_path = app / "Info.plist"
    if not plist_path.is_file():
        fail(f"Info.plist ausente em {app}")
    if stat.S_IMODE(plist_path.stat().st_mode) != 0o644:
        fail("Info.plist precisa estar em modo 0644 para leitura pelo iOS")
    try:
        info = plistlib.loads(plist_path.read_bytes())
    except Exception as error:
        fail(f"Info.plist ilegível: {error}")

    if info.get("CFBundleIdentifier") != "com.sixxdesign.ipodwhatsapp":
        fail("bundle ID inesperado")
    if 1 not in info.get("UIDeviceFamily", []):
        fail("UIDeviceFamily não inclui iPhone/iPod touch")

    orientations = set(info.get("UISupportedInterfaceOrientations", []))
    needed_orientations = {
        "UIInterfaceOrientationPortrait",
        "UIInterfaceOrientationLandscapeLeft",
        "UIInterfaceOrientationLandscapeRight",
    }
    if not needed_orientations.issubset(orientations):
        fail("plist não declara retrato e as duas orientações de paisagem")

    launches = info.get("UILaunchImages")
    if not isinstance(launches, list):
        fail("UILaunchImages ausente; iOS pode iniciar no modo de compatibilidade de 3,5 polegadas")

    entries = {entry.get("UILaunchImageName"): entry for entry in launches if isinstance(entry, dict)}
    for name, expected in EXPECTED.items():
        entry = entries.get(name)
        if entry is None:
            fail(f"registro de launch image ausente: {name}")
        if entry.get("UILaunchImageOrientation") != expected["orientation"]:
            fail(f"orientação incorreta em {name}")
        if entry.get("UILaunchImageSize") != expected["size"]:
            fail(f"tamanho lógico incorreto em {name}")
        asset = app / f"{name}@2x.png"
        if not asset.is_file():
            fail(f"recurso não foi empacotado: {asset.name}")
        dimensions = png_size(asset)
        if dimensions != expected["pixels"]:
            fail(f"dimensão inválida em {asset.name}: {dimensions}; esperada {expected['pixels']}")

    if info.get("CFBundleShortVersionString") != "0.3.0":
        fail("versão do bundle não é 0.3.0")
    print("OK tela cheia: versão 0.3.0, retrato 640×1136 px, paisagem 1136×640 px.")


def main():
    if len(sys.argv) != 2:
        fail("uso: validate_fullscreen.py <diretório .app ou arquivo .deb>")
    target = Path(sys.argv[1]).resolve()
    if target.is_dir() and target.suffix == ".app":
        inspect_app(target)
        return
    if not target.is_file() or target.suffix != ".deb":
        fail("o caminho deve apontar para um bundle .app ou pacote .deb existente")
    with tempfile.TemporaryDirectory(prefix="whatspod-verify-") as temp:
        subprocess.run(["dpkg-deb", "-x", str(target), temp], check=True)
        app = Path(temp) / "Applications" / "iPodWhatsApp.app"
        inspect_app(app)


if __name__ == "__main__":
    main()
