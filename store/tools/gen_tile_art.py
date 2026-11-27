#!/usr/bin/env python3
"""Generate PS5 Store tile artwork (pic0.png 1920x1080) from upstream's icon.svg."""
import os
import re
import shutil
import subprocess
import sys
import tempfile


def main():
    if len(sys.argv) != 3:
        sys.exit("Usage: gen_tile_art.py <input-icon.svg> <output-pic0.png>")
    svg_in, png_out = sys.argv[1], sys.argv[2]

    if not shutil.which("rsvg-convert"):
        sys.exit("Error: rsvg-convert not found (run inside Dockerfile.builder).")

    with open(svg_in, "r", encoding="utf-8") as f:
        master_src = f.read()

    defs = re.search(r"<defs>(.*?)</defs>", master_src, re.S)
    art = re.search(r"</defs>(.*?)</svg>", master_src, re.S)
    if not defs or not art:
        sys.exit("Error: could not parse master icon.svg (defs/art not found).")

    # Render a 1920x1080 dark gradient banner with the 1024x1024 icon centered nicely.
    scale = 0.48
    tx = (1920.0 - 1024.0 * scale) / 2.0
    ty = (1080.0 - 1024.0 * scale) / 2.0

    banner_svg = (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<svg xmlns="http://www.w3.org/2000/svg" '
        'xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 1920 1080">\n'
        '  <defs>\n'
        '    <radialGradient id="storeBg" cx="50%" cy="48%" r="72%">\n'
        '      <stop offset="0%" stop-color="#101d35"/>\n'
        '      <stop offset="100%" stop-color="#050811"/>\n'
        '    </radialGradient>\n'
        f'    {defs.group(1).strip()}\n'
        '  </defs>\n'
        '  <rect width="1920" height="1080" fill="url(#storeBg)"/>\n'
        f'  <g transform="translate({tx:.2f} {ty:.2f}) scale({scale:.4f})">\n'
        f'    {art.group(1).strip()}\n'
        '  </g>\n'
        '</svg>\n'
    )

    os.makedirs(os.path.dirname(os.path.abspath(png_out)), exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="store-art-") as tmp:
        tmp_svg = os.path.join(tmp, "pic0.svg")
        with open(tmp_svg, "w", encoding="utf-8") as f:
            f.write(banner_svg)
        subprocess.run(
            ["rsvg-convert", "-w", "1920", "-h", "1080", "-o", png_out, tmp_svg],
            check=True,
        )
    print(f"Generated {png_out} ({os.path.getsize(png_out)} bytes)")


if __name__ == "__main__":
    main()
