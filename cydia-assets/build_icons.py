#!/usr/bin/env python3
"""Compose WhatsPod artwork and export legacy iOS/Cydia icon files."""
from pathlib import Path
import numpy as np
from PIL import Image
from psd_tools import PSDImage
from psd_tools.api.layers import PixelLayer

ROOT = Path(__file__).resolve().parents[1]
ASSET_DIR = Path(__file__).resolve().parent
SOURCE = ASSET_DIR / "whatspod-symbol.png"
MASTER = ASSET_DIR / "whatspod-icon-1024.png"
PSD_PATH = ASSET_DIR / "whatspod-icon-editable.psd"
SIZE = 1024


def gradient_background(size: int = SIZE) -> Image.Image:
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    t = (y / max(size - 1, 1))[..., None]
    top = np.array([30, 18, 45], dtype=np.float32)
    bottom = np.array([7, 11, 20], dtype=np.float32)
    rgb = top[None, None, :] * (1 - t) + bottom[None, None, :] * t
    # Soft violet halo behind the icon, kept subtle so tiny sizes stay legible.
    cx, cy = size * 0.50, size * 0.42
    radius = np.sqrt(((x - cx) / (size * 0.72)) ** 2 + ((y - cy) / (size * 0.72)) ** 2)
    glow = np.clip(1.0 - radius, 0.0, 1.0) ** 2 * 0.24
    violet = np.array([86, 43, 123], dtype=np.float32)
    rgb = rgb * (1 - glow[..., None]) + violet[None, None, :] * glow[..., None]
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")


def build_symbol_layer() -> Image.Image:
    source = Image.open(SOURCE).convert("RGBA")
    alpha = source.getchannel("A")
    # Ignore nearly invisible stray alpha pixels from the transparent render.
    thresholded = alpha.point(lambda v: 255 if v >= 16 else 0)
    bbox = thresholded.getbbox()
    if not bbox:
        raise RuntimeError("The generated symbol has no visible pixels")
    symbol = source.crop(bbox)
    symbol_alpha = symbol.getchannel("A").point(lambda v: v if v >= 8 else 0)
    symbol.putalpha(symbol_alpha)

    max_height, max_width = 900, 760
    scale = min(max_height / symbol.height, max_width / symbol.width)
    out_size = (round(symbol.width * scale), round(symbol.height * scale))
    symbol = symbol.resize(out_size, Image.Resampling.LANCZOS)
    layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    x = (SIZE - symbol.width) // 2
    y = (SIZE - symbol.height) // 2
    layer.alpha_composite(symbol, (x, y))
    return layer


def save_png(image: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, format="PNG", optimize=True, compress_level=9)


def export_psd(background: Image.Image, symbol: Image.Image) -> None:
    doc = PSDImage.new("RGB", (SIZE, SIZE), color=(7, 11, 20), depth=8)
    bg_layer = PixelLayer.frompil(background, doc, name="Background — purple gradient")
    symbol_layer = PixelLayer.frompil(symbol, doc, name="WhatsPod — player and chat symbol")
    # The first root layer is topmost in psd-tools; append artwork above background.
    doc.append(bg_layer)
    doc.append(symbol_layer)
    doc.save(PSD_PATH)


def main() -> None:
    if not SOURCE.is_file():
        raise FileNotFoundError(SOURCE)
    background = gradient_background()
    symbol = build_symbol_layer()
    composite = background.convert("RGBA")
    composite.alpha_composite(symbol)
    master = composite.convert("RGB")

    save_png(master, MASTER)
    export_psd(background, symbol)

    resource_dir = ROOT / "native" / "Resources"
    sizes = {
        "AppIcon29x29.png": 29,
        "AppIcon29x29@2x.png": 58,
        "AppIcon29x29@3x.png": 87,
        "AppIcon40x40.png": 40,
        "AppIcon40x40@2x.png": 80,
        "AppIcon40x40@3x.png": 120,
        "AppIcon50x50.png": 50,
        "AppIcon50x50@2x.png": 100,
        "AppIcon57x57.png": 57,
        "AppIcon57x57@2x.png": 114,
        "AppIcon57x57@3x.png": 171,
        "AppIcon60x60.png": 60,
        "AppIcon60x60@2x.png": 120,
        "AppIcon60x60@3x.png": 180,
        "AppIcon72x72.png": 72,
        "AppIcon72x72@2x.png": 144,
        "AppIcon76x76.png": 76,
        "AppIcon76x76@2x.png": 152,
    }
    for filename, pixels in sizes.items():
        icon = master.resize((pixels, pixels), Image.Resampling.LANCZOS)
        save_png(icon, resource_dir / filename)

    cydia_icon = master.resize((128, 128), Image.Resampling.LANCZOS)
    save_png(cydia_icon, ROOT / "cydia-repo" / "CydiaIcon.png")
    print(f"Created {MASTER}")
    print(f"Created {PSD_PATH}")
    print(f"Created {len(sizes)} app icon sizes and CydiaIcon.png")


if __name__ == "__main__":
    main()
