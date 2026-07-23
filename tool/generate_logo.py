# -*- coding: utf-8 -*-
"""生成应用 Logo：圆角方形渐变背景（电蓝→青色）+ 白色闪电 + 环绕循环箭头。

输出：
  assets/logo.png                     512x512 应用内使用
  windows/runner/resources/app_icon.ico  Windows 图标
"""
import math
import os

from PIL import Image, ImageDraw

SS = 4  # 超采样倍数
SIZE = 512
S = SIZE * SS
RADIUS = int(112 * SS)

TOP_LEFT = (30, 136, 255)    # 电蓝 #1E88FF
BOTTOM_RIGHT = (0, 229, 255)  # 青色 #00E5FF

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def make_gradient(size, c1, c2):
    """对角线（左上→右下）线性渐变。"""
    img = Image.new("RGB", (size, size))
    px = img.load()
    for y in range(size):
        row_t = y / (size - 1)
        row_color = lerp(c1, c2, row_t)
        for x in range(size):
            # 沿对角线方向混合，让色彩更有方向感
            t = (x / (size - 1) + row_t) / 2.0
            px[x, y] = lerp(row_color, c2, t * 0.6)
    return img


def rounded_mask(size, radius):
    mask = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(mask)
    d.rounded_rectangle([0, 0, size - 1, size - 1], radius=radius, fill=255)
    return mask


def bolt_points(cx, cy, w, h):
    """以 (cx, cy) 为中心、宽 w 高 h 的闪电多边形。"""
    return [
        (cx + w * 0.18, cy - h * 0.50),
        (cx - w * 0.32, cy + h * 0.08),
        (cx - w * 0.02, cy + h * 0.08),
        (cx - w * 0.18, cy + h * 0.50),
        (cx + w * 0.34, cy - h * 0.10),
        (cx + w * 0.02, cy - h * 0.10),
    ]


def draw_arc_arrow(draw, cx, cy, r, start_deg, end_deg, width, color, arrow_len):
    """画一段圆弧并在终点加箭头（顺时针方向）。"""
    bbox = [cx - r, cy - r, cx + r, cy + r]
    draw.arc(bbox, start=start_deg, end=end_deg, fill=color, width=width)
    # 终点箭头：沿切线方向
    a = math.radians(end_deg)
    tip = (cx + r * math.cos(a), cy + r * math.sin(a))
    # 顺时针运动时切线方向 = ( -sin(a), cos(a) ) 的反向？这里取顺时针切向
    tx, ty = math.sin(a), -math.cos(a)
    # 两个翼点
    back = (tip[0] - tx * arrow_len, tip[1] - ty * arrow_len)
    nx, ny = math.cos(a), math.sin(a)  # 径向
    wing = arrow_len * 0.55
    p1 = (back[0] + nx * wing, back[1] + ny * wing)
    p2 = (back[0] - nx * wing, back[1] - ny * wing)
    draw.polygon([tip, p1, p2], fill=color)


def render(size):
    base = make_gradient(size, TOP_LEFT, BOTTOM_RIGHT)
    mask = rounded_mask(size, int(size * 112 / 512))
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    img.paste(base, (0, 0), mask)

    overlay = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)

    cx = cy = size / 2
    # 环绕循环箭头（两段带箭头的圆弧，象征"自动续"循环）
    ring_r = size * 0.335
    ring_w = int(size * 0.045)
    arrow_len = size * 0.10
    white_soft = (255, 255, 255, 200)
    # 上半弧：从 -160° 到 -55°（顺时针）
    draw_arc_arrow(d, cx, cy, ring_r, -160, -40, ring_w, white_soft, arrow_len)
    # 下半弧：从 20° 到 140°
    draw_arc_arrow(d, cx, cy, ring_r, 20, 140, ring_w, white_soft, arrow_len)

    # 白色闪电
    bolt = bolt_points(cx, cy, size * 0.34, size * 0.52)
    d.polygon(bolt, fill=(255, 255, 255, 255))

    # 圆角裁切 overlay
    overlay.putalpha(Image.composite(overlay.getchannel("A"), Image.new("L", (size, size), 0), mask))
    img = Image.alpha_composite(img, overlay)
    return img


def main():
    img = render(S).resize((SIZE, SIZE), Image.LANCZOS)

    assets_dir = os.path.join(ROOT, "assets")
    os.makedirs(assets_dir, exist_ok=True)
    png_path = os.path.join(assets_dir, "logo.png")
    img.save(png_path)
    print("saved:", png_path)

    ico_path = os.path.join(ROOT, "windows", "runner", "resources", "app_icon.ico")
    img.save(ico_path, sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    print("saved:", ico_path)


if __name__ == "__main__":
    main()
