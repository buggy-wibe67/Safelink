#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: 2026 SafeLink contributors
"""Génère l'identité visuelle provisoire de SafeLink (logo original).

Motif : un bouclier (protection) contenant deux maillons entrelacés (lien).
Toutes les images d'icône de FluffyChat sont remplacées, en conservant leurs
chemins et dimensions pour limiter les modifications de code.

Rendu : Chromium sans interface (aucune dépendance Python externe).
Usage : python3 tools/branding/generate_icons.py client/
"""
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import zlib

TEAL = "#0E8A8A"
NAVY = "#1F3B73"
INK = "#14263F"

CX, CY = 256, 258


def stadium(x, y, w, h):
    r = h / 2
    return (f"M{x + r},{y} H{x + w - r} A{r},{r} 0 0 1 {x + w - r},{y + h} "
            f"H{x + r} A{r},{r} 0 0 1 {x + r},{y} Z")


SHIELD = ("M256,96 L384,142 V250 C384,332 330,388 256,420 "
          "C182,388 128,332 128,250 V142 Z")
LINK_A = stadium(170, 234, 120, 56)
LINK_B = stadium(222, 234, 120, 56)


def glyph(color="#FFFFFF", scale=1.0):
    t = f"translate({CX},{CY}) scale({scale}) translate({-CX},{-CY})"
    return f"""<g transform="{t}" fill="none" stroke="{color}" stroke-linejoin="round" stroke-linecap="round">
  <path d="{SHIELD}" stroke-width="26"/>
  <g transform="rotate(-45 {CX} 262)" stroke-width="22">
    <path d="{LINK_A}"/>
    <path d="{LINK_B}"/>
  </g>
</g>"""


GRADIENT = f"""<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1">
<stop offset="0" stop-color="{TEAL}"/><stop offset="1" stop-color="{NAVY}"/>
</linearGradient></defs>"""


def svg(body, w=512, h=512, vb="0 0 512 512"):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" '
            f'viewBox="{vb}" preserveAspectRatio="xMidYMid meet">{body}</svg>')


VARIANTS = {
    # icône complète, coins arrondis
    "full": svg(GRADIENT + '<rect width="512" height="512" rx="112" fill="url(#g)"/>' + glyph()),
    # carré plein (iOS : pas de transparence)
    "square": svg(GRADIENT + '<rect width="512" height="512" fill="url(#g)"/>' + glyph()),
    # premier plan Android adaptatif / logo_foreground
    "foreground": svg(glyph(scale=0.9)),
    "background": svg(GRADIENT + '<rect width="512" height="512" fill="url(#g)"/>'),
    "mono": svg(glyph(scale=0.9)),
    "mono_dark": svg(glyph(color=INK, scale=0.9)),
    "maskable": svg(GRADIENT + '<rect width="512" height="512" fill="url(#g)"/>' + glyph(scale=0.72)),
}


def wordmark(with_icon, w, h):
    icon = ""
    x = 20
    if with_icon:
        icon = (f'<g transform="translate(0,{(h - 512 * h / 600) / 2}) scale({h / 600})">'
                + GRADIENT + '<rect width="512" height="512" rx="112" fill="url(#g)"/>' + glyph() + "</g>")
        x = int(512 * h / 600) + 40
    fs = int(min(h * 0.62, (w - x - 30) / 4.6))
    return svg(icon + f'<text x="{x}" y="{h / 2 + fs * 0.36}" font-family="Inter, Cantarell, \'DejaVu Sans\', sans-serif" '
               f'font-weight="700" font-size="{fs}" fill="{INK}">Safe<tspan fill="{TEAL}">Link</tspan></text>',
               w=w, h=h, vb=f"0 0 {w} {h}")


def find_browser():
    for b in ("chromium", "chromium-browser", "google-chrome"):
        p = shutil.which(b)
        if p:
            return p
    sys.exit("Chromium introuvable")


BROWSER = find_browser()


def render(svg_text, w, h, out):
    # On redimensionne le SVG à la taille cible pour un rendu net.
    if svg_text.startswith('<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512"'):
        svg_text = svg_text.replace('width="512" height="512"', f'width="{w}" height="{h}"', 1)
    with tempfile.TemporaryDirectory() as d:
        src = os.path.join(d, "i.html")
        with open(src, "w") as f:
            f.write("<!doctype html><html><body style='margin:0;background:transparent'>"
                    + svg_text + "</body></html>")
        png = os.path.join(d, "o.png")
        subprocess.run([BROWSER, "--headless=new", "--disable-gpu", "--no-sandbox",
                        "--hide-scrollbars", "--force-device-scale-factor=1",
                        f"--window-size={w},{h}", "--default-background-color=00000000",
                        f"--screenshot={png}", "file://" + src],
                       check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
        shutil.copyfile(png, out)


def png_size(path):
    with open(path, "rb") as f:
        h = f.read(24)
    if h[:8] != b"\x89PNG\r\n\x1a\n":
        return None
    return struct.unpack(">II", h[16:24])


def write_ico(pngs, out):
    """ICO contenant des images PNG (Vista+)."""
    entries, data = [], b""
    offset = 6 + 16 * len(pngs)
    for size, path in pngs:
        b = open(path, "rb").read()
        entries.append(struct.pack("<BBBBHHII", size % 256, size % 256, 0, 0, 1, 32, len(b), offset))
        offset += len(b)
        data += b
    with open(out, "wb") as f:
        f.write(struct.pack("<HHH", 0, 1, len(pngs)) + b"".join(entries) + data)


def android_vector(color, out):
    """VectorDrawable 108dp du glyphe (premier plan / monochrome)."""
    s = 108 / 512 * 0.9
    tx = 54 - CX * s
    ty = 54 - CY * s
    xml = f"""<?xml version="1.0" encoding="utf-8"?>
<!-- SPDX-License-Identifier: Apache-2.0 — logo SafeLink (généré par tools/branding) -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="108" android:viewportHeight="108">
  <group android:scaleX="{s:.6f}" android:scaleY="{s:.6f}" android:translateX="{tx:.4f}" android:translateY="{ty:.4f}">
    <path android:pathData="{SHIELD}" android:strokeColor="{color}" android:strokeWidth="26"
        android:strokeLineJoin="round" android:fillColor="#00000000"/>
    <group android:rotation="-45" android:pivotX="{CX}" android:pivotY="262">
      <path android:pathData="{LINK_A}" android:strokeColor="{color}" android:strokeWidth="22" android:fillColor="#00000000"/>
      <path android:pathData="{LINK_B}" android:strokeColor="{color}" android:strokeWidth="22" android:fillColor="#00000000"/>
    </group>
  </group>
</vector>
"""
    open(out, "w").write(xml)


def main(root):
    j = lambda *p: os.path.join(root, *p)
    tmp = tempfile.mkdtemp()

    # 1. Remplacement à l'identique (mêmes chemins, mêmes dimensions).
    rules = [
        ("assets/logo/img/logo.png", "full"),
        ("assets/logo/img/logo_standalone.png", "full"),
        ("assets/logo/img/logo_foreground.png", "foreground"),
        ("assets/logo/img/logo_background.png", "background"),
        ("assets/logo/img/logo_mono.png", "mono_dark"),
        ("assets/logo/mini/logo_mini.png", "full"),
        ("assets/logo/mini/logo_mono_mini.png", "mono_dark"),
        ("assets/logo/img/mascot.png", "full"),
        ("assets/logo/mini/mascot.png", "full"),
        ("snap/gui/fluffychat.png", "full"),
        ("web/favicon.png", "full"),
        ("web/icons/Icon-16.png", "full"),
        ("web/icons/Icon-32.png", "full"),
        ("web/icons/Icon-48.png", "full"),
        ("web/icons/Icon-192.png", "full"),
        ("web/icons/Icon-512.png", "full"),
        ("web/icons/Icon-maskable-192.png", "maskable"),
        ("web/icons/Icon-maskable-512.png", "maskable"),
    ]
    for d in ("mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi"):
        rules += [
            (f"android/app/src/main/res/mipmap-{d}/ic_launcher.png", "full"),
            (f"android/app/src/main/res/drawable-{d}/ic_launcher_foreground.png", "foreground"),
            (f"android/app/src/main/res/drawable-{d}/ic_launcher_background.png", "background"),
            (f"android/app/src/main/res/drawable-{d}/ic_launcher_monochrome.png", "mono"),
            (f"android/app/src/main/res/drawable-{d}/notifications_icon.png", "mono"),
            (f"android/app/src/main/res/drawable-{d}/splash.png", "full"),
        ]
    for f in sorted(os.listdir(j("ios/Runner/Assets.xcassets/AppIcon.appiconset"))):
        if f.endswith(".png"):
            rules.append((f"ios/Runner/Assets.xcassets/AppIcon.appiconset/{f}", "square"))
    for f in sorted(os.listdir(j("macos/Runner/Assets.xcassets/AppIcon.appiconset"))):
        if f.endswith(".png"):
            rules.append((f"macos/Runner/Assets.xcassets/AppIcon.appiconset/{f}", "full"))

    done = set()
    if os.environ.get("RESUME"):
        # Reprise : saute les fichiers déjà modifiés par rapport à Git.
        out = subprocess.run(["git", "diff", "--name-only", "--relative"], cwd=root,
                             capture_output=True, text=True).stdout.split()
        done = set(out)
    for path, variant in rules:
        if path in done:
            continue
        p = j(path)
        size = png_size(p)
        if size is None:  # ex. WebP nommé .png côté macOS : taille d'après le nom
            n = int(os.path.basename(p).split("-")[0])
            size = (n, n)
        render(VARIANTS[variant], size[0], size[1], p)
        print(f"{path} {size[0]}x{size[1]} ← {variant}")

    # 2. Logotype et bannières.
    for path, icon, w, h in [
        ("assets/logo/img/logo_font.png", False, 1455, 272),
        ("assets/logo/mini/logo_font_mini.png", False, 624, 117),
        ("assets/logo/img/banner.png", True, 1500, 501),
        ("assets/logo/mini/banner.png", True, 1000, 334),
    ]:
        render(wordmark(icon, w, h), w, h, j(path))
        print(f"{path} {w}x{h} ← wordmark")

    # 3. Vecteurs.
    vec = j("assets/logo/vector")
    for name, variant in [("logo", "full"), ("logo_standalone", "full"),
                          ("logo_foreground", "foreground"), ("logo_background", "background"),
                          ("logo_mono", "mono_dark"), ("logo_notification", "mono"),
                          ("mascot", "full")]:
        open(os.path.join(vec, name + ".svg"), "w").write(VARIANTS[variant] + "\n")
    android_vector("#FFFFFF", j("android/app/src/main/res/drawable/ic_launcher_foreground.xml"))
    android_vector("#FFFFFF", j("android/app/src/main/res/drawable/ic_launcher_monochrome.xml"))

    # 4. Icône Windows.
    sizes = []
    for s in (16, 32, 48, 256):
        p = os.path.join(tmp, f"i{s}.png")
        render(VARIANTS["full"], s, s, p)
        sizes.append((s, p))
    write_ico(sizes, j("windows/runner/resources/app_icon.ico"))
    print("windows/runner/resources/app_icon.ico ← full (16/32/48/256)")

    # 5. Source maître.
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)))
    open(os.path.join(out, "safelink_logo.svg"), "w").write(VARIANTS["full"] + "\n")
    render(VARIANTS["full"], 512, 512, os.path.join(out, "safelink_logo_512.png"))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "client")
