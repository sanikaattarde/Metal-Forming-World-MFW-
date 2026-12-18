"""Makes the app's Android and iOS icons from MFW's logo.

The source is `assets/brand/mfw_logo.png`, the copy of the logo file MFW
supplied (`Documentation/BRAND_REFERENCE.md` section 8, item 3). The logo is
used whole: it is scaled into a white square and never cropped, redrawn or
recoloured, as the admin panel's tab icon is. White is the logo's own
background on MFW's website header.

Writes:
- Android: `mipmap-*/ic_launcher.png` (the legacy square icon) and
  `mipmap-*/ic_launcher_foreground.png` (the foreground of the adaptive icon
  in `mipmap-anydpi-v26/ic_launcher.xml`, inside its 66 dp safe zone).
- iOS: every file listed in `AppIcon.appiconset/Contents.json`, at its size
  times its scale, with no transparency.

Run from `app/` with Python 3 and Pillow:

    python3 tool/make_app_icons.py
"""

import json
from pathlib import Path

from PIL import Image

APP = Path(__file__).resolve().parent.parent
LOGO = APP / "assets" / "brand" / "mfw_logo.png"
ANDROID_RES = APP / "android" / "app" / "src" / "main" / "res"
IOS_ICONS = APP / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"

WHITE = (255, 255, 255)

# The share of the square icon's width that the logo fills.
SQUARE_LOGO_WIDTH = 0.90

# The adaptive icon is 108 dp, of which a launcher's mask may keep only the
# central 66 dp circle. A logo 62 dp wide keeps its corners inside it.
ADAPTIVE_SIZE_DP = 108
ADAPTIVE_LOGO_WIDTH_DP = 62

# Android's density buckets: pixels per dp.
DENSITIES = {
    "mdpi": 1.0,
    "hdpi": 1.5,
    "xhdpi": 2.0,
    "xxhdpi": 3.0,
    "xxxhdpi": 4.0,
}

# The legacy launcher icon is 48 dp.
LEGACY_SIZE_DP = 48


def load_logo() -> Image.Image:
    return Image.open(LOGO).convert("RGBA")


def place_logo(logo: Image.Image, canvas: Image.Image, logo_width: int) -> None:
    """Scales [logo] to [logo_width] and centres it on [canvas]."""
    logo_height = round(logo.height * logo_width / logo.width)
    scaled = logo.resize((logo_width, logo_height), Image.Resampling.LANCZOS)
    left = (canvas.width - logo_width) // 2
    top = (canvas.height - logo_height) // 2
    canvas.alpha_composite(scaled, (left, top))


def square_icon(logo: Image.Image, size: int) -> Image.Image:
    """The whole logo on a white square, with no transparency."""
    canvas = Image.new("RGBA", (size, size), WHITE + (255,))
    place_logo(logo, canvas, round(size * SQUARE_LOGO_WIDTH))
    return canvas.convert("RGB")


def adaptive_foreground(logo: Image.Image, scale: float) -> Image.Image:
    """The logo on a clear 108 dp square, for the adaptive icon's foreground."""
    size = round(ADAPTIVE_SIZE_DP * scale)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    place_logo(logo, canvas, round(ADAPTIVE_LOGO_WIDTH_DP * scale))
    return canvas


def write_android(logo: Image.Image) -> None:
    for bucket, scale in DENSITIES.items():
        folder = ANDROID_RES / f"mipmap-{bucket}"
        folder.mkdir(parents=True, exist_ok=True)
        square_icon(logo, round(LEGACY_SIZE_DP * scale)).save(
            folder / "ic_launcher.png", optimize=True
        )
        adaptive_foreground(logo, scale).save(
            folder / "ic_launcher_foreground.png", optimize=True
        )


def write_ios(logo: Image.Image) -> None:
    contents = json.loads((IOS_ICONS / "Contents.json").read_text())
    for entry in contents["images"]:
        points = float(entry["size"].split("x")[0])
        scale = float(entry["scale"].rstrip("x"))
        pixels = round(points * scale)
        square_icon(logo, pixels).save(
            IOS_ICONS / entry["filename"], optimize=True
        )


def main() -> None:
    logo = load_logo()
    write_android(logo)
    write_ios(logo)


if __name__ == "__main__":
    main()
