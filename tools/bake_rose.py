"""部屋のロゼの素材（base.webp、faces.webp、weight_a〜c.png）を作る。

    python tools/bake_rose.py <元絵.png> <表情の差分のフォルダ> [出力先]

表情の差分は、元絵の顔だけを部分修正した同じサイズの画像で、EXPRESSIONS の名前の png にしておく。
出力先を省くと assets/room/rose に上書きする。手順は docs/development.md。
座標はこの元絵（1216×832）に合わせた値なので、絵を差し替えたら指定し直す。
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

EXPRESSIONS = ["blink", "happy", "troubled", "scheme", "tipsy", "drunk", "passed_out"]
# 通常の目の赤いアイラインがある範囲（上まぶたと目尻。瞳と頬の赤みは外す）
EYELINE = [(448, 332), (470, 315), (520, 306), (572, 318), (570, 350), (548, 366),
           (536, 358), (536, 342), (505, 336), (478, 342), (462, 356), (448, 352)]
# 重みの画像は元絵の半分の大きさ
WEIGHT_SIZE = (608, 416)


def load(path):
    return np.array(Image.open(path).convert("RGBA")).astype(float)


def clean_alpha(a):
    alpha = a[..., 3].astype(np.uint8)
    out = alpha | 1
    out[alpha <= 1] = 0
    out[alpha >= 254] = 255
    a = a.copy()
    a[..., 3] = out
    return a


def save_webp(a, path):
    Image.fromarray(a.round().astype(np.uint8), "RGBA").save(path, lossless=True, quality=100, exact=True)


def bake_faces(base, expressions):
    """表情ごとに変わった画素だけを元絵へ重ね、顔の範囲を横一列に並べる"""
    opaque = base[..., 3] > 200
    union = np.zeros(opaque.shape, bool)
    for image in expressions:
        union |= (np.abs(image - base).max(axis=2) > 12) & opaque
    ys, xs = np.where(union)
    left, top = int(xs.min()) - 8, int(ys.min()) - 8
    right, bottom = int(xs.max()) + 9, int(ys.max()) + 9
    frames = [base[top:bottom, left:right]]
    for image in expressions:
        changed = (np.abs(image - base).max(axis=2) > 3) & opaque
        mask = Image.fromarray((changed * 255).astype(np.uint8))
        mask = mask.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(1.2))
        mask = np.array(mask)[..., None] / 255.0
        frame = base.copy()
        frame[..., :3] = base[..., :3] * (1 - mask) + image[..., :3] * mask
        frames.append(frame[top:bottom, left:right].round())
    return np.concatenate(frames, axis=1), (left, top, right - left, bottom - top)


def replace_red_eyeliner(base, atlas, rect):
    """通常の目の赤いアイラインを、他の表情に合わせてまつ毛の濃い茶色に置き換える"""
    height, width = base.shape[:2]
    mask = Image.new("L", (width, height), 0)
    ImageDraw.Draw(mask).polygon(EYELINE, fill=255)
    region = np.array(mask.filter(ImageFilter.GaussianBlur(0.8))) / 255.0
    r, g, b = base[..., 0], base[..., 1], base[..., 2]
    red = r - (g + b) / 2
    amount = np.clip((red - 28) / 90, 0, 1) * np.clip((42 - (b - g)) / 20, 0, 1) * region
    lum = 0.3 * r + 0.6 * g + 0.1 * b
    # 赤の濃い所ほど濃いまつ毛色。縁は肌との中間色にする
    lash = np.stack([np.clip(52 + lum * 0.42, 0, 150), np.clip(30 + lum * 0.28, 0, 110),
                     np.clip(38 + lum * 0.30, 0, 115)], axis=-1)
    skin = np.array([246, 218, 218], float)
    t = np.clip((red - 28) / 110, 0, 1)[..., None]
    target = skin * (1 - t) + lash * t
    weight = np.clip(amount * 3, 0, 1)[..., None]
    new = base.copy()
    new[..., :3] = base[..., :3] * (1 - weight) + target * weight
    new = new.round()
    # 顔のコマも、元絵のままの画素は置き換え後の画素にする
    x, y, w, h = rect
    before, after = base[y:y + h, x:x + w], new[y:y + h, x:x + w]
    atlas = atlas.copy()
    for k in range(len(EXPRESSIONS) + 1):
        frame = atlas[:, k * w:(k + 1) * w]
        same = np.abs(frame - before).max(axis=2) < 6
        frame[same] = after[same]
    return new, atlas


def bake_weights(width, height, out):
    """揺らす部位ごとの重み。3部位ずつを1枚の RGB にまとめる。"""
    yy, xx = np.mgrid[0:height, 0:width].astype(float)

    def step(a, b, v):
        t = np.clip((v - a) / (b - a), 0, 1)
        return t * t * (3 - 2 * t)

    def region(polygon, blur):
        image = Image.new("L", (width, height), 0)
        ImageDraw.Draw(image).polygon(polygon, fill=255)
        return np.array(image.filter(ImageFilter.GaussianBlur(blur))) / 255.0

    def along(root, tip, low, high):
        """付け根から先へ向かって強くなる"""
        d = np.array(tip, float) - root
        t = ((xx - root[0]) * d[0] + (yy - root[1]) * d[1]) / d.dot(d)
        return step(low, high, t)

    parts = {
        "leg_near": region([(960, 60), (1175, 60), (1175, 610), (1060, 610), (960, 330)], 6) * step(595, 450, yy),
        "leg_far": region([(715, 60), (885, 60), (885, 300), (850, 480), (710, 480)], 5) * step(468, 370, yy),
        "ear_l": region([(80, 0), (220, 10), (335, 120), (325, 185), (290, 265), (215, 235), (90, 170)], 7)
        * along((262, 232), (158, 62), 0.05, 0.55),
        "ear_r": region([(770, 0), (760, 130), (640, 222), (560, 225), (490, 150), (500, 95), (580, 0)], 7)
        * along((548, 190), (662, 20), 0.05, 0.55),
        "tail_l": region([(150, 270), (235, 270), (240, 440), (150, 440)], 8) * step(270, 420, yy),
        "tail_r": region([(600, 250), (705, 250), (705, 430), (615, 430)], 8) * step(250, 420, yy),
        "hair_l": region([(0, 520), (215, 540), (185, 700), (215, 832), (0, 832)], 10) * step(240, 40, xx),
        "hair_r": region([(850, 660), (1216, 660), (1216, 832), (780, 832)], 10) * step(790, 1100, xx),
    }
    for name, keys in (("weight_a", ["leg_near", "leg_far", "ear_l"]),
                       ("weight_b", ["ear_r", "tail_l", "tail_r"]),
                       ("weight_c", ["hair_l", "hair_r", None])):
        channels = [Image.fromarray((parts[k] * 255).round().astype(np.uint8)) if k
                    else Image.new("L", (width, height)) for k in keys]
        Image.merge("RGB", channels).resize(WEIGHT_SIZE, Image.BILINEAR).save(out / (name + ".png"))


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    source, folder = Path(sys.argv[1]), Path(sys.argv[2])
    out = Path(sys.argv[3]) if len(sys.argv) > 3 else Path(__file__).resolve().parent.parent / "assets/room/rose"
    out.mkdir(parents=True, exist_ok=True)
    base = clean_alpha(load(source))
    expressions = [load(folder / (name + ".png")) for name in EXPRESSIONS]
    atlas, rect = bake_faces(base, expressions)
    base, atlas = replace_red_eyeliner(base, atlas, rect)
    save_webp(base, out / "base.webp")
    save_webp(atlas, out / "faces.webp")
    bake_weights(base.shape[1], base.shape[0], out)
    print("scripts/room_character.gd の FACE_RECT: Vector4(%.1f, %.1f, %.1f, %.1f)" % rect)


if __name__ == "__main__":
    main()
