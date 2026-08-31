from pathlib import Path

from PIL import Image, ImageDraw


PROJECT_ROOT = Path(__file__).resolve().parents[1]
ASSET_DIR = PROJECT_ROOT / "assets" / "battle" / "enemies" / "thornback_crawler"
SHEET_PATH = ASSET_DIR / "thornback_crawler_sheet.png"
OUTPUT_PATH = ASSET_DIR / "thornback_crawler_preview.gif"

FRAME_SIZE = (384, 512)
CANVAS_SIZE = (640, 360)
DISPLAY_SIZE = (200, 267)
SOURCE_GUTTER_START = (16, 2)
SOURCE_GUTTER_END = (32, 2)
WALK_FOOT_BASELINE_Y = 404
ATTACK_FOOT_BASELINE_Y = 344
FRAME_DURATION_MS = 83
WALK_FRAMES = 24
ATTACK_HOLD = 2
ATTACK_LUNGE_BY_FRAME = (0.0, 2.0, 14.0, 6.0)
HIT_STRENGTHS = (1.0, 0.55, 0.0)
HIT_RECOIL_DISTANCE = 4.0
GODOT_DRAW_WIDTH = 104.0


def crop_frame(
    sheet: Image.Image,
    column: int,
    row: int,
) -> tuple[Image.Image, tuple[float, float]]:
    cell_left = column * FRAME_SIZE[0]
    cell_top = row * FRAME_SIZE[1]
    left = cell_left + SOURCE_GUTTER_START[0]
    top = cell_top + SOURCE_GUTTER_START[1]
    right = cell_left + FRAME_SIZE[0] - SOURCE_GUTTER_END[0]
    bottom = cell_top + FRAME_SIZE[1] - SOURCE_GUTTER_END[1]
    frame = sheet.crop((left, top, right, bottom))
    scale_x = DISPLAY_SIZE[0] / FRAME_SIZE[0]
    scale_y = DISPLAY_SIZE[1] / FRAME_SIZE[1]
    resized_size = (
        round(frame.width * scale_x),
        round(frame.height * scale_y),
    )
    frame_offset = [
        SOURCE_GUTTER_START[0] * scale_x,
        SOURCE_GUTTER_START[1] * scale_y,
    ]
    if row == 1:
        frame_offset[1] += (
            WALK_FOOT_BASELINE_Y - ATTACK_FOOT_BASELINE_Y
        ) * scale_y
    return (
        frame.resize(resized_size, Image.Resampling.LANCZOS),
        (frame_offset[0], frame_offset[1]),
    )


def smoothstep(value: float) -> float:
    value = max(0.0, min(1.0, value))
    return value * value * (3.0 - 2.0 * value)


def draw_arena(active_target: int, hit_flash: bool) -> Image.Image:
    canvas = Image.new("RGBA", CANVAS_SIZE, "#08120fff")
    draw = ImageDraw.Draw(canvas, "RGBA")
    draw.ellipse((42, 34, 598, 326), fill="#10201aff", outline="#213a31ff", width=4)
    draw.line((70, 180, 570, 180), fill="#4f332f99", width=26)
    draw.line((70, 180, 570, 180), fill="#a1543f66", width=5)

    for index, x_position in enumerate((70, 570)):
        color = "#ff755eff" if index == active_target and hit_flash else "#5f7467ff"
        draw.ellipse((x_position - 30, 150, x_position + 30, 210), fill="#0a0e0cff")
        draw.ellipse((x_position - 23, 157, x_position + 23, 203), fill=color)
        draw.line((x_position - 13, 167, x_position + 13, 193), fill="#18211cff", width=6)
        draw.line((x_position + 13, 167, x_position - 13, 193), fill="#18211cff", width=6)
    return canvas


def composite_monster(
    canvas: Image.Image,
    sprite: Image.Image,
    frame_offset: tuple[float, float],
    x_position: float,
    facing_left: bool,
) -> None:
    destination_x = -DISPLAY_SIZE[0] * 0.5 + frame_offset[0]
    if facing_left:
        sprite = sprite.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        destination_x = -(destination_x + sprite.width)
    paste_position = (
        round(x_position + destination_x),
        round(180.0 - DISPLAY_SIZE[1] * 0.5 + frame_offset[1]),
    )
    canvas.alpha_composite(sprite, paste_position)


def apply_hit_flash(sprite: Image.Image, strength: float) -> Image.Image:
    if strength <= 0.0:
        return sprite
    flash = Image.new("RGBA", sprite.size, "#ffe2d5ff")
    alpha = sprite.getchannel("A").point(
        lambda value: round(value * min(0.82, strength * 0.82))
    )
    flash.putalpha(alpha)
    return Image.alpha_composite(sprite, flash)


def draw_hit_burst(
    canvas: Image.Image,
    x_position: float,
    facing_left: bool,
    strength: float,
) -> None:
    if strength <= 0.0:
        return
    impact_direction = -1.0 if facing_left else 1.0
    center_x = x_position + impact_direction * 42.0
    center_y = 151.0
    draw = ImageDraw.Draw(canvas, "RGBA")
    ray_directions = (
        (1.0, -0.72),
        (1.0, -0.34),
        (1.0, 0.0),
        (1.0, 0.34),
        (1.0, 0.72),
    )
    for index, (ray_x, ray_y) in enumerate(ray_directions):
        ray_length = (13.0 + float(index % 3) * 3.0) * strength
        start = (
            center_x + impact_direction * ray_x * 3.0,
            center_y + ray_y * 3.0,
        )
        end = (
            start[0] + impact_direction * ray_x * ray_length,
            start[1] + ray_y * ray_length,
        )
        draw.line(
            (start, end),
            fill=(255, 184, 72, round(235 * strength)),
            width=max(1, round(3 * strength)),
        )
    radius = max(1, round(4 * strength))
    draw.ellipse(
        (
            center_x - radius,
            center_y - radius,
            center_x + radius,
            center_y + radius,
        ),
        fill=(255, 240, 192, round(245 * strength)),
    )


def make_walk(sheet: Image.Image, start_x: float, end_x: float, facing_left: bool) -> list[Image.Image]:
    result: list[Image.Image] = []
    active_target = 0 if facing_left else 1
    for index in range(WALK_FRAMES):
        progress = smoothstep(index / float(WALK_FRAMES - 1))
        x_position = start_x + (end_x - start_x) * progress
        canvas = draw_arena(active_target, False)
        sprite, frame_offset = crop_frame(sheet, index % 4, 0)
        composite_monster(canvas, sprite, frame_offset, x_position, facing_left)
        result.append(canvas.convert("RGB"))
    return result


def make_attack(sheet: Image.Image, x_position: float, facing_left: bool) -> list[Image.Image]:
    result: list[Image.Image] = []
    active_target = 0 if facing_left else 1
    for attack_frame in range(4):
        attack_direction = -1.0 if facing_left else 1.0
        lunge_offset = (
            ATTACK_LUNGE_BY_FRAME[attack_frame]
            * DISPLAY_SIZE[0]
            / GODOT_DRAW_WIDTH
            * attack_direction
        )
        for _ in range(ATTACK_HOLD):
            canvas = draw_arena(active_target, attack_frame == 2)
            sprite, frame_offset = crop_frame(sheet, attack_frame, 1)
            composite_monster(
                canvas,
                sprite,
                frame_offset,
                x_position + lunge_offset,
                facing_left,
            )
            result.append(canvas.convert("RGB"))
    return result


def make_hit(
    sheet: Image.Image,
    x_position: float,
    facing_left: bool,
) -> list[Image.Image]:
    result: list[Image.Image] = []
    active_target = 0 if facing_left else 1
    recoil_direction = 1.0 if facing_left else -1.0
    display_scale = DISPLAY_SIZE[0] / GODOT_DRAW_WIDTH
    for strength in HIT_STRENGTHS:
        canvas = draw_arena(active_target, False)
        sprite, frame_offset = crop_frame(sheet, 0, 0)
        sprite = apply_hit_flash(sprite, strength)
        recoil_offset = (
            recoil_direction
            * HIT_RECOIL_DISTANCE
            * display_scale
            * strength
        )
        hit_x_position = x_position + recoil_offset
        composite_monster(
            canvas,
            sprite,
            frame_offset,
            hit_x_position,
            facing_left,
        )
        draw_hit_burst(canvas, hit_x_position, facing_left, strength)
        result.append(canvas.convert("RGB"))
    return result


def main() -> None:
    with Image.open(SHEET_PATH) as source:
        sheet = source.convert("RGBA")
        frames = [
            *make_walk(sheet, 160.0, 480.0, False),
            *make_attack(sheet, 480.0, False),
            *make_hit(sheet, 480.0, False),
            *make_walk(sheet, 480.0, 160.0, True),
            *make_attack(sheet, 160.0, True),
            *make_hit(sheet, 160.0, True),
        ]

    frames[0].save(
        OUTPUT_PATH,
        save_all=True,
        append_images=frames[1:],
        duration=FRAME_DURATION_MS,
        loop=0,
        disposal=2,
        optimize=True,
    )
    print(f"Saved {len(frames)} frames to {OUTPUT_PATH}")


if __name__ == "__main__":
    main()
