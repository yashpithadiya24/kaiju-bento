#!/usr/bin/env python3
"""Batch-processes raw Phase 5 AI artwork into exact Godot 4.7.1 sprite specs."""

import argparse
from pathlib import Path
import numpy as np
from PIL import Image
from rembg import remove, new_session
from scipy import ndimage

RAW_DIR = Path("raw_assets")
OUT_DIR = Path("assets/sprites")

# ISNet-anime is tuned specifically for cel-shaded anime outlines on characters/props
SESSION = new_session("isnet-anime")


def ensure_dirs() -> None:
    for sub in ("bg", "actors", "kaiju", "tiles", "ui"):
        (OUT_DIR / sub).mkdir(parents=True, exist_ok=True)


def strip_bg(img: Image.Image) -> Image.Image:
    rgba = remove(img.convert("RGBA"), session=SESSION)
    # Remove ultra-faint alpha noise (< 18) to avoid fuzzy borders in Godot
    arr = np.array(rgba)
    arr[arr[:, :, 3] < 18, 3] = 0
    return Image.fromarray(arr, "RGBA")


def strip_white_outer_bg(img: Image.Image) -> Image.Image:
    """Removes white background connected to image borders while preserving bright tile interiors."""
    rgba = img.convert("RGBA")
    arr = np.array(rgba)
    rgb = arr[:, :, :3].astype(np.int16)
    near_white = (rgb.min(axis=2) >= 220) & ((rgb.max(axis=2) - rgb.min(axis=2)) <= 30)

    labels, _ = ndimage.label(near_white)
    border_labels = np.unique(np.concatenate([
        labels[0, :], labels[-1, :], labels[:, 0], labels[:, -1]
    ]))
    border_labels = border_labels[border_labels != 0]
    bg_mask = np.isin(labels, border_labels)

    # Clean 1px bright anti-aliased fringe touching outer white background
    fringe = ndimage.binary_dilation(bg_mask, iterations=1) & (~bg_mask) & (rgb.min(axis=2) >= 195) & ((rgb.max(axis=2) - rgb.min(axis=2)) <= 35)
    bg_mask = bg_mask | fringe

    arr[bg_mask, 3] = 0
    return Image.fromarray(arr, "RGBA")


def trim_and_fit(img: Image.Image, target_w: int, target_h: int, pad_ratio: float = 0.06) -> Image.Image:
    bbox = img.getbbox()
    if bbox:
        img = img.crop(bbox)
    max_w = int(target_w * (1.0 - pad_ratio * 2))
    max_h = int(target_h * (1.0 - pad_ratio * 2))
    img.thumbnail((max_w, max_h), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    x = (target_w - img.width) // 2
    y = (target_h - img.height) // 2
    canvas.paste(img, (x, y), img)
    return canvas


def cover_resize_opaque(img: Image.Image, target_w: int, target_h: int) -> Image.Image:
    img = img.convert("RGB")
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


def make_seamless_skyline(img: Image.Image, target_w: int = 1080, target_h: int = 320) -> Image.Image:
    """Removes sky/cloud backdrop, cleans corner watermark, anchors to bottom, and mirrors for seamless loop."""
    arr = np.array(img.convert("RGBA"))
    h, w, _ = arr.shape
    # Paint out bottom-right corner sparkle watermark using bottom ground bar color
    ground_col = arr[h - 10, 10].copy()
    arr[int(h * 0.87):, int(w * 0.93):] = ground_col

    rgb = arr[:, :, :3].astype(np.int16)
    chroma = rgb.max(axis=2) - rgb.min(axis=2)
    luma = rgb.mean(axis=2)
    sky_cand = (chroma <= 45) & (luma >= 125)

    labels, num_features = ndimage.label(sky_cand)
    top_labels = set(np.unique(labels[0, :]).tolist()) - {0}
    counts = np.bincount(labels.ravel())
    # Remove main sky (touches top edge) and large enclosed sky regions (e.g. under bridge cables)
    bg_mask = np.isin(labels, list(top_labels))
    for lbl in range(1, num_features + 1):
        if counts[lbl] >= 250 and lbl not in top_labels:
            # Verify it is bright sky (>160 luma) rather than a dark building detail
            if luma[labels == lbl].mean() >= 160:
                bg_mask |= (labels == lbl)

    arr[bg_mask, 3] = 0
    # Drop any disconnected floating cloud specks by keeping only components attached to the bottom ground bar
    fg_labels, _ = ndimage.label(arr[:, :, 3] > 0)
    bottom_fg = np.unique(fg_labels[-1, :])
    bottom_fg = bottom_fg[bottom_fg != 0]
    arr[~np.isin(fg_labels, bottom_fg), 3] = 0
    cut = Image.fromarray(arr, "RGBA")
    bbox = cut.getbbox()
    if bbox:
        cut = cut.crop(bbox)

    half_w = target_w // 2
    scale = min(half_w / cut.width, (target_h * 0.92) / cut.height)
    resized = cut.resize((half_w, max(1, int(cut.height * scale))), Image.Resampling.LANCZOS)
    mirrored = resized.transpose(Image.Transpose.FLIP_LEFT_RIGHT)

    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    y = target_h - resized.height
    canvas.paste(resized, (0, y), resized)
    canvas.paste(mirrored, (half_w, y), mirrored)
    return canvas


def _extract_tile_boxes(sheet: Image.Image) -> list[tuple[int, int, int, int]]:
    """Finds the 6 non-white rounded-square tile bounding boxes ordered row-major (3x2)."""
    arr = np.array(sheet.convert("RGB"))
    non_white = (arr.min(axis=2) < 220) | ((arr.max(axis=2) - arr.min(axis=2)) > 30)
    # Close tiny gaps so each rounded tile forms a single solid component
    closed = ndimage.binary_closing(non_white, iterations=6)
    labels, num = ndimage.label(closed)
    slices = ndimage.find_objects(labels)
    boxes = []
    for idx in range(num):
        sl = slices[idx]
        if sl is None:
            continue
        ys, xs = sl
        area = (ys.stop - ys.start) * (xs.stop - xs.start)
        if area > (sheet.width * sheet.height) * 0.04:
            boxes.append((xs.start, ys.start, xs.stop, ys.stop))
    if len(boxes) != 6:
        cw, ch = sheet.width // 3, sheet.height // 2
        return [(c * cw, r * ch, (c + 1) * cw, (r + 1) * ch) for r in range(2) for c in range(3)]
    # Sort into top row (3) then bottom row (3), each left-to-right
    boxes.sort(key=lambda b: b[1])
    top_row = sorted(boxes[:3], key=lambda b: b[0])
    bot_row = sorted(boxes[3:], key=lambda b: b[0])
    return top_row + bot_row


def slice_tile_sheet(sheet_path: Path) -> None:
    names = [
        "tile_broth.png",
        "tile_tempura.png",
        "tile_chive.png",
        "tile_chili.png",
        "tile_naruto.png",
        "tile_egg.png",
    ]
    sheet = Image.open(sheet_path).convert("RGBA")
    boxes = _extract_tile_boxes(sheet)
    for idx, fname in enumerate(names):
        override = RAW_DIR / fname
        if override.exists():
            tile_raw = Image.open(override)
        else:
            x0, y0, x1, y1 = boxes[idx]
            pad = 8
            tile_raw = sheet.crop((max(0, x0 - pad), max(0, y0 - pad), min(sheet.width, x1 + pad), min(sheet.height, y1 + pad)))
        tile_clean = trim_and_fit(strip_white_outer_bg(tile_raw), 256, 256, pad_ratio=0.03)
        tile_clean.save(OUT_DIR / "tiles" / fname, optimize=True)
        print(f"OK -> tiles/{fname}")


def process_all(only: set[str] | None = None) -> None:
    ensure_dirs()
    run_all = not only

    if run_all or "bg" in only:
        opaque_jobs = [
            ("tokyo_sunset_sky.png", "bg/tokyo_sunset_sky.png", 1080, 500),
            ("app_icon.png", "ui/app_icon.png", 512, 512),
        ]
        for src_name, dst_rel, w, h in opaque_jobs:
            src = RAW_DIR / src_name
            if src.exists():
                out = cover_resize_opaque(Image.open(src), w, h)
                out.save(OUT_DIR / dst_rel, optimize=True)
                print(f"OK -> {dst_rel}")

        skyline_src = RAW_DIR / "tokyo_skyline_far.png"
        if skyline_src.exists():
            out = make_seamless_skyline(Image.open(skyline_src), 1080, 320)
            out.save(OUT_DIR / "bg/tokyo_skyline_far.png", optimize=True)
            print("OK -> bg/tokyo_skyline_far.png")

    if run_all or "actors" in only:
        transparent_jobs = [
            ("mech_truck.png", "actors/mech_truck.png", 512, 340, 0.04),
            ("ramen_bowl.png", "actors/ramen_bowl.png", 256, 256, 0.06),
            ("chef_portrait.png", "ui/chef_portrait.png", 256, 256, 0.03),
        ]
        for boss in ("noodle_rex", "frost_octozilla", "magma_dragon"):
            for expr in ("hangry", "chewing", "starry"):
                fname = f"{boss}_{expr}.png"
                transparent_jobs.append((fname, f"kaiju/{fname}", 512, 512, 0.05))

        for src_name, dst_rel, w, h, pad in transparent_jobs:
            src = RAW_DIR / src_name
            if src.exists():
                cleaned = strip_bg(Image.open(src))
                fitted = trim_and_fit(cleaned, w, h, pad_ratio=pad)
                fitted.save(OUT_DIR / dst_rel, optimize=True)
                print(f"OK -> {dst_rel}")

    if run_all or "tiles" in only:
        sheet_path = RAW_DIR / "tiles_sheet_3x2.png"
        if sheet_path.exists():
            slice_tile_sheet(sheet_path)
        else:
            for fname in (
                "tile_broth.png", "tile_tempura.png", "tile_chive.png",
                "tile_chili.png", "tile_naruto.png", "tile_egg.png",
            ):
                src = RAW_DIR / fname
                if src.exists():
                    cleaned = strip_white_outer_bg(Image.open(src))
                    fitted = trim_and_fit(cleaned, 256, 256, pad_ratio=0.03)
                    fitted.save(OUT_DIR / "tiles" / fname, optimize=True)
                    print(f"OK -> tiles/{fname}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--only", nargs="*", choices=["bg", "actors", "tiles"], default=None)
    args = parser.parse_args()
    process_all(set(args.only) if args.only else None)
