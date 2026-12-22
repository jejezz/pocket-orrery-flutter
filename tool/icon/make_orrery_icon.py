#!/usr/bin/env python3
"""Pocket Orrery 아이콘을 그려서 모든 플랫폼 아이콘을 만든다.

    python tool/icon/make_orrery_icon.py

둥근 태양계 원판(궤도 셋 + 태양 + 행성) + 오른쪽 아래 고양이 발자국 도장 (conventions/icons.md "방식 2").
그린 글리프를 assets/icon/source_glyph.png(1024px)에 저장하고, 플랫폼별 크기·모양은 generate_icons.py의
함수를 그대로 쓴다. 판은 크림색 단색이고, Windows·Linux 아이콘은 판 없이 모양만 쓴다.
도장은 모든 앱이 같은 크기(마스터 1024px에서 지름 388px)다.
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import generate_icons as gi  # noqa: E402

SS = 4096            # 그리는 캔버스 (180 단위 좌표 → SS)
K = SS / 180
WHITE = (255, 255, 255, 255)
MAIN = (0x53, 0x4A, 0xB7, 255)        # 원판·도장 색 (앱의 밤 고리 보라)
ORBIT = (0xD8, 0xD5, 0xF2, 255)
CREAM = (0xF3, 0xEE, 0xE8)
STAMP_PX = 388.5     # 도장 바깥 지름(마스터 1024px 기준). daylight-pdf 아이콘의 값이며 모든 앱이 같다

# 태양에서 본 행성: (궤도 반지름, 각도(라디안, 화면 시계 방향), 반지름, 색)
PLANETS = (
    (27, -0.8, 6.5, (0xEC, 0xEA, 0xE2, 255)),
    (44, 2.4, 11, (0x6F, 0xC3, 0xFF, 255)),
    (61, 3.95, 9, (0xF0, 0x7A, 0x4E, 255)),
)


def circle(d, cx, cy, r, **kw) -> None:
    d.ellipse(((cx - r) * K, (cy - r) * K, (cx + r) * K, (cy + r) * K), **kw)


def disc() -> Image.Image:
    """180 단위 캔버스의 둥근 태양계 원판."""
    im = Image.new('RGBA', (SS, SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    circle(d, 90, 90, 72, fill=MAIN)
    for r, *_ in PLANETS:
        circle(d, 90, 90, r, outline=ORBIT, width=round(3.2 * K))
    circle(d, 90, 90, 16, fill=(0xEF, 0x9F, 0x27, 255))
    circle(d, 85, 85, 7, fill=(0xFF, 0xD2, 0x6A, 255))
    for r, a, pr, col in PLANETS:
        circle(d, 90 + r * math.cos(a), 90 + r * math.sin(a), pr, fill=col)
    return im


def ellipse_px(d, cx, cy, rx, ry, rot, fill) -> None:
    a = math.radians(rot)
    poly = []
    for i in range(72):
        t = 2 * math.pi * i / 72
        x, y = rx * math.cos(t), ry * math.sin(t)
        poly.append((cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a)))
    d.polygon(poly, fill=fill)


def paw_px(d, cx, cy, s, fill) -> None:
    ellipse_px(d, cx, cy + 8 * s, 12 * s, 10 * s, 0, fill)
    for dx, dy, rot in ((-15, -4, -20), (-6, -14, 0), (6, -14, 0), (15, -4, 20)):
        ellipse_px(d, cx + dx * s, cy + dy * s, 4.5 * s, 6 * s, rot, fill)


def draw_glyph() -> Image.Image:
    """원판을 -6° 기울이고 오른쪽 아래에 도장을 붙인다. 도장 지름이 STAMP_PX가 되게 배율을 조정한다."""
    base = disc().rotate(6, resample=Image.BICUBIC, center=(SS / 2, SS / 2))
    bb = base.getbbox()
    bw, bh = bb[2] - bb[0], bb[3] - bb[1]
    cx, cy = bb[0] + 0.82 * bw, bb[1] + 0.84 * bh        # 도장 중심: 원판 오른쪽 아래
    sc = 1.0
    for _ in range(6):
        page = base.copy()
        d = ImageDraw.Draw(page)
        s = sc * K
        d.ellipse((cx - 32 * s, cy - 32 * s, cx + 32 * s, cy + 32 * s), fill=MAIN)
        d.ellipse((cx - 28 * s, cy - 28 * s, cx + 28 * s, cy + 28 * s), fill=WHITE)
        paw_px(d, cx, cy + 3 * s, 0.8 * s, MAIN)
        art = page.crop(page.getbbox())
        px = 64 * s * gi.MASTER / max(art.size)
        if abs(px - STAMP_PX) < 0.5:
            break
        sc *= STAMP_PX / px
    return gi.centre(Image.new('RGBA', (gi.MASTER, gi.MASTER), (0, 0, 0, 0)), gi.fit(art, gi.MASTER))


def cream_plate(size: int) -> Image.Image:
    return Image.new('RGB', (size, size), CREAM)


def main() -> None:
    glyph = draw_glyph()
    gi.ICON_DIR.mkdir(parents=True, exist_ok=True)
    glyph.save(gi.ICON_DIR / 'source_glyph.png')
    print('glyph    assets/icon/source_glyph.png')

    gi.gradient = cream_plate      # 판 색: 크림 단색
    gi.MAC_GLYPH = 620
    gi.DESKTOP_GLYPH_FRACTION = 0.80
    gi.WINDOWS_GLYPH_FRACTION = 1.0

    mac = gi.macos_icon(glyph)
    mac.save(gi.ICON_DIR / 'app_icon_1024.png')
    mac.resize((256, 256), Image.LANCZOS).save(gi.ICON_DIR / 'app_icon.png')
    print('master   assets/icon/app_icon_1024.png, app_icon.png (256)')
    gi.write_macos(mac)
    gi.write_windows(glyph)
    gi.write_linux(glyph)


if __name__ == '__main__':
    main()
