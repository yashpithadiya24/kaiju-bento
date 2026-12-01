#!/usr/bin/env python3
"""Generates 3 borderless RGB CrazyGames covers (1920x1080, 800x1200, 800x800)."""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

SPRITES_DIR = Path("assets/sprites")
OUT_DIR = Path("store/crazygames")

FONT_CANDIDATES = [
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
    "/usr/share/fonts/truetype/freefont/FreeSansBold.ttf",
]


def _load_bold_font(size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    for p in FONT_CANDIDATES:
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def _cover_crop(img: Image.Image, target_w: int, target_h: int) -> Image.Image:
    src_ratio = img.width / img.height
    dst_ratio = target_w / target_h
    if src_ratio > dst_ratio:
        new_w = int(img.height * dst_ratio)
        left = (img.width - new_w) // 2
        img = img.crop((left, 0, left + new_w, img.height))
    else:
        new_h = int(img.width / dst_ratio)
        top = (img.height - new_h) // 2
        img = img.crop((0, top, img.width, top + new_h))
    return img.resize((target_w, target_h), Image.Resampling.LANCZOS)


def _draw_title(canvas: Image.Image, w: int, h: int) -> None:
    draw = ImageDraw.Draw(canvas)
    title = "KAIJU BENTO"
    font_size = max(56, int(round(min(w, h) * (0.145 if w >= h else 0.135))))
    font = _load_bold_font(font_size)
    bbox = draw.textbbox((0, 0), title, font=font)
    tw = bbox[2] - bbox[0]
    tx = (w - tw) // 2
    ty = int(round(h * 0.065))
    stroke_w = max(4, int(round(font_size * 0.08)))
    shadow_off = max(4, int(round(font_size * 0.06)))
    draw.text((tx + shadow_off, ty + shadow_off), title, font=font, fill=(14, 12, 26, 230))
    draw.text(
        (tx, ty),
        title,
        font=font,
        fill=(255, 222, 72, 255),
        stroke_width=stroke_w,
        stroke_fill=(24, 16, 40, 255),
    )


def build_cover(out_name: str, w: int, h: int) -> None:
    canvas = Image.new("RGBA", (w, h), (20, 22, 34, 255))
    road_y = int(round(h * 0.72))

    sky = _cover_crop(Image.open(SPRITES_DIR / "bg/tokyo_sunset_sky.png").convert("RGBA"), w, road_y + 12)
    canvas.paste(sky, (0, 0))

    skyline = Image.open(SPRITES_DIR / "bg/tokyo_skyline_far.png").convert("RGBA")
    sky_h = int(round(w * (skyline.height / skyline.width)))
    skyline_scaled = skyline.resize((w, sky_h), Image.Resampling.LANCZOS)
    canvas.paste(skyline_scaled, (0, road_y - sky_h), skyline_scaled)

    draw = ImageDraw.Draw(canvas)
    draw.rectangle((0, road_y, w, h), fill=(33, 38, 54, 255))
    draw.rectangle((0, road_y, w, road_y + max(5, h // 120)), fill=(245, 173, 61, 255))
    lane_y = road_y + (h - road_y) // 2
    dash_w = max(56, w // 12)
    dash_gap = max(110, w // 6)
    dash_h = max(8, h // 90)
    for dx in range(24, w, dash_gap):
        draw.rectangle((dx, lane_y, dx + dash_w, lane_y + dash_h), fill=(240, 240, 248, 215))

    truck_raw = Image.open(SPRITES_DIR / "actors/mech_truck.png").convert("RGBA")
    truck_w = int(round(w * (0.37 if w > h else 0.44)))
    truck_h = int(round(truck_w * (truck_raw.height / truck_raw.width)))
    truck = truck_raw.resize((truck_w, truck_h), Image.Resampling.LANCZOS)
    canvas.paste(truck, (int(round(w * 0.04)), road_y - int(round(truck_h * 0.56))), truck)

    kaiju_raw = Image.open(SPRITES_DIR / "kaiju/noodle_rex_hangry.png").convert("RGBA")
    kaiju_size = int(round(min(w * (0.40 if w > h else 0.50), h * 0.56)))
    kaiju = kaiju_raw.resize((kaiju_size, kaiju_size), Image.Resampling.LANCZOS)
    kx = w - kaiju_size - int(round(w * 0.03))
    ky = road_y - int(round(kaiju_size * 0.64))
    canvas.paste(kaiju, (kx, ky), kaiju)

    bowl_size = int(round(min(w, h) * 0.16))
    bowl = Image.open(SPRITES_DIR / "actors/ramen_bowl.png").convert("RGBA").resize((bowl_size, bowl_size), Image.Resampling.LANCZOS)
    bowl = bowl.rotate(18, resample=Image.Resampling.BICUBIC, expand=True)
    bx = int(round(w * 0.42)) - bowl.width // 2
    by = int(round(road_y * 0.46)) - bowl.height // 2
    canvas.paste(bowl, (bx, by), bowl)

    _draw_title(canvas, w, h)
    canvas.convert("RGB").save(OUT_DIR / out_name, optimize=True)
    print(f"OK -> store/crazygames/{out_name} ({w}x{h})")


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    build_cover("cover_16x9_1920x1080.png", 1920, 1080)
    build_cover("cover_2x3_800x1200.png", 800, 1200)
    build_cover("cover_1x1_800x800.png", 800, 800)


if __name__ == "__main__":
    main()
