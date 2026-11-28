"""Clean splash logo: solid red SOS, white figure, transparent background."""

from __future__ import annotations

from collections import deque
from pathlib import Path

from PIL import Image, ImageFilter

SRC = Path(
    r"C:\DNS\Work Space\Courses\Y4\1st Sem\APT3065 MIDTERM\mlinzi_sos\assets\brand\mlinzi_sos_mark.jpg"
)
OUTS = [
    Path(r"C:\DNS\Work Space\Courses\Y4\1st Sem\APT3065 MIDTERM\mlinzi_sos\assets\brand\splash_logo.png"),
    Path(r"C:\DNS\Work Space\Courses\Y4\1st Sem\APT3065 MIDTERM\mlinzi_sos\web\splash_logo.png"),
    Path(r"C:\DNS\Work Space\Courses\Y4\1st Sem\APT3065 MIDTERM\mlinzi_sos\android\app\src\main\res\drawable\splash_logo.png"),
    Path(r"C:\DNS\Work Space\Courses\Y4\1st Sem\APT3065 MIDTERM\mlinzi_sos\android\app\src\main\res\drawable-xxhdpi\splash_logo.png"),
]

RED = (229, 57, 53, 255)
WHITE = (255, 255, 255, 255)
CLEAR = (0, 0, 0, 0)


def keep_large_red(mask: Image.Image, min_area: int = 2260) -> Image.Image:
    w, h = mask.size
    px = mask.load()
    seen = [[False] * w for _ in range(h)]
    kept = Image.new("L", (w, h), 0)
    kp = kept.load()
    for y in range(h):
        for x in range(w):
            if px[x, y] < 128 or seen[y][x]:
                continue
            q = deque([(x, y)])
            seen[y][x] = True
            cells = []
            while q:
                cx, cy = q.popleft()
                cells.append((cx, cy))
                for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                    if 0 <= nx < w and 0 <= ny < h and not seen[ny][nx] and px[nx, ny] >= 128:
                        seen[ny][nx] = True
                        q.append((nx, ny))
            if len(cells) >= min_area:
                for cx, cy in cells:
                    kp[cx, cy] = 255
    return kept


def classify(r: int, g: int, b: int) -> str:
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    # Dark navy figure → white.
    if r < 55 and g < 70 and b < 95 and lum < 72 and b >= r:
        return "W"
    # Solid SOS red only (exclude pink haze in the O).
    if r >= 170 and (r - g) >= 95 and (r - b) >= 90 and g < 105 and b < 115:
        return "R"
    return "N"


def main() -> None:
    src = Image.open(SRC).convert("RGBA")
    w, h = src.size
    px = src.load()

    red = Image.new("L", (w, h), 0)
    white = Image.new("L", (w, h), 0)
    rp, wp = red.load(), white.load()
    for y in range(h):
        for x in range(w):
            label = classify(*px[x, y][:3])
            if label == "R":
                rp[x, y] = 255
            elif label == "W":
                wp[x, y] = 255

    # Smooth letter edges without filling the O (keep radius tiny).
    red = red.filter(ImageFilter.MedianFilter(3))
    red = keep_large_red(red)
    white = white.filter(ImageFilter.MedianFilter(3))
    rp, wp = red.load(), white.load()

    out = Image.new("RGBA", (w, h), CLEAR)
    op = out.load()
    for y in range(h):
        for x in range(w):
            if wp[x, y] > 128:
                op[x, y] = WHITE
            elif rp[x, y] > 128:
                op[x, y] = RED

    bbox = out.getbbox()
    if bbox:
        out = out.crop(bbox)
    pad = 24
    canvas = Image.new("RGBA", (out.width + pad * 2, out.height + pad * 2), CLEAR)
    canvas.paste(out, (pad, pad), out)

    for dest in OUTS:
        dest.parent.mkdir(parents=True, exist_ok=True)
        image = canvas
        if "android" in str(dest):
            image = canvas.copy()
            image.thumbnail((640, 640), Image.Resampling.LANCZOS)
        image.save(dest, "PNG")
        print("wrote", dest, image.size)

    preview = Image.new("RGBA", canvas.size, (16, 24, 40, 255))
    preview.alpha_composite(canvas)
    preview_path = Path(
        r"C:\DNS\Work Space\Courses\Y4\1st Sem\APT3065 MIDTERM\mlinzi_sos\tools\_preview\splash_on_navy.png"
    )
    preview_path.parent.mkdir(parents=True, exist_ok=True)
    preview.save(preview_path, "PNG")
    print("preview", preview_path, preview.size)


if __name__ == "__main__":
    main()
