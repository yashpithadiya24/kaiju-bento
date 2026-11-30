#!/usr/bin/env python3
"""Generates Android adaptive icons, portrait boot splash, and itch.io cover PNGs."""

from pathlib import Path
from PIL import Image, ImageDraw

SPRITES_DIR = Path("assets/sprites")
OUT_DIR = Path("assets/store")


def _lerp_rgb(c0: tuple[int, int, int], c1: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    return (
        int(round(c0[0] + (c1[0] - c0[0]) * t)),
        int(round(c0[1] + (c1[1] - c0[1]) * t)),
        int(round(c0[2] + (c1[2] - c0[2]) * t)),
    )


def _vertical_gradient(w: int, h: int, stops: list[tuple[float, tuple[int, int, int]]]) -> Image.Image:
    img = Image.new("RGB", (w, h))
    px = img.load()
    for y in range(h):
        t = y / max(1, h - 1)
        col = stops[-1][1]
        for idx in range(len(stops) - 1):
            t0, c0 = stops[idx]
            t1, c1 = stops[idx + 1]
            if t0 <= t <= t1:
                local_t = (t - t0) / max(1e-6, t1 - t0)
                col = _lerp_rgb(c0, c1, local_t)
                break
        for x in range(w):
            px[x, y] = col
    return img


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


def build_android_adaptive_fg() -> None:
    canvas = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    chef = Image.open(SPRITES_DIR / "ui/chef_portrait.png").convert("RGBA")
    chef_scaled = chef.resize((276, 276), Image.Resampling.LANCZOS)
    pos = ((432 - 276) // 2, (432 - 276) // 2)
    canvas.paste(chef_scaled, pos, chef_scaled)
    canvas.save(OUT_DIR / "android_adaptive_fg.png", optimize=True)
    print("OK -> assets/store/android_adaptive_fg.png")


def build_android_adaptive_bg() -> None:
    bg = _vertical_gradient(
        432,
        432,
        [
            (0.0, (0x24, 0x17, 0x45)),
            (0.5, (0xC7, 0x4A, 0x4F)),
            (1.0, (0xF2, 0x94, 0x40)),
        ],
    )
    bg.save(OUT_DIR / "android_adaptive_bg.png", optimize=True)
    print("OK -> assets/store/android_adaptive_bg.png")


def build_splash_portrait() -> None:
    splash = _vertical_gradient(
        1080,
        1920,
        [
            (0.0, (0x12, 0x15, 0x1F)),
            (1.0, (0x2B, 0x1E, 0x3D)),
        ],
    ).convert("RGBA")

    sky = Image.open(SPRITES_DIR / "bg/tokyo_sunset_sky.png").convert("RGBA")
    sky_band = _cover_crop(sky, 1080, 560)
    mask = Image.new("L", (1080, 560), 0)
    mpx = mask.load()
    for y in range(560):
        edge = min(y / 140.0, (559 - y) / 140.0, 1.0)
        alpha = int(round(145.0 * max(0.0, edge)))
        for x in range(1080):
            mpx[x, y] = alpha
    splash.paste(sky_band, (0, 680), mask)

    icon = Image.open(SPRITES_DIR / "ui/app_icon.png").convert("RGBA").resize((420, 420), Image.Resampling.LANCZOS)
    round_mask = Image.new("L", (420, 420), 0)
    ImageDraw.Draw(round_mask).rounded_rectangle((0, 0, 419, 419), radius=76, fill=255)
    splash.paste(icon, ((1080 - 420) // 2, (1920 - 420) // 2), round_mask)

    splash.convert("RGB").save(OUT_DIR / "splash_portrait.png", optimize=True)
    print("OK -> assets/store/splash_portrait.png")


def build_itch_cover() -> None:
    cover = Image.new("RGBA", (630, 500), (0x14, 0x16, 0x22, 255))
    road_y = 350

    sky = _cover_crop(Image.open(SPRITES_DIR / "bg/tokyo_sunset_sky.png").convert("RGBA"), 630, road_y + 10)
    cover.paste(sky, (0, 0))

    skyline = Image.open(SPRITES_DIR / "bg/tokyo_skyline_far.png").convert("RGBA")
    sky_h = int(round(630 * (skyline.height / skyline.width)))
    skyline_resized = skyline.resize((630, sky_h), Image.Resampling.LANCZOS)
    cover.paste(skyline_resized, (0, road_y - sky_h), skyline_resized)

    draw = ImageDraw.Draw(cover)
    draw.rectangle((0, road_y, 630, 500), fill=(0x21, 0x26, 0x36, 255))
    draw.rectangle((0, road_y, 630, road_y + 5), fill=(0xF5, 0xAD, 0x3D, 255))
    draw.rectangle((0, 492, 630, 500), fill=(0x42, 0xCC, 0xE8, 255))
    for dx in range(20, 630, 110):
        draw.rectangle((dx, road_y + 68, dx + 56, road_y + 76), fill=(0xEE, 0xEE, 0xF5, 210))

    truck = Image.open(SPRITES_DIR / "actors/mech_truck.png").convert("RGBA").resize((256, 170), Image.Resampling.LANCZOS)
    cover.paste(truck, (22, road_y - 82), truck)

    kaiju = Image.open(SPRITES_DIR / "kaiju/noodle_rex_hangry.png").convert("RGBA").resize((270, 270), Image.Resampling.LANCZOS)
    cover.paste(kaiju, (345, road_y - 165), kaiju)

    bowl = Image.open(SPRITES_DIR / "actors/ramen_bowl.png").convert("RGBA").resize((92, 92), Image.Resampling.LANCZOS)
    bowl = bowl.rotate(18, resample=Image.Resampling.BICUBIC, expand=True)
    cover.paste(bowl, (242, 128), bowl)

    cover.convert("RGB").save(OUT_DIR / "itch_cover_630x500.png", optimize=True)
    print("OK -> assets/store/itch_cover_630x500.png")


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    build_android_adaptive_fg()
    build_android_adaptive_bg()
    build_splash_portrait()
    build_itch_cover()


if __name__ == "__main__":
    main()
