"""Compose the home-page Mlinzi SOS wordmark from the cleaned splash mark."""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(r"C:\DNS\Work Space\Courses\Y4\1st Sem\APT3065 MIDTERM\mlinzi_sos")
SPLASH = ROOT / "assets" / "brand" / "splash_logo.png"
OUT = ROOT / "assets" / "brand" / "mlinzi_home_logo.png"
PREVIEW = ROOT / "tools" / "_home_logo_preview.png"

WHITE = (249, 250, 251, 255)
NAVY = (16, 24, 40, 255)
FONT = Path(r"C:\Windows\Fonts\segoeuib.ttf")


def load_sos() -> Image.Image:
    src = Image.open(SPLASH).convert("RGBA")
    box = src.getbbox()
    if box:
        src = src.crop(box)
    # Keep hard edges while giving the type enough pixels to sit beside.
    scale = 2
    return src.resize((src.width * scale, src.height * scale), Image.Resampling.NEAREST)


def letter_band(sos: Image.Image) -> tuple[int, int]:
    px = sos.load()
    w, h = sos.size
    top = None
    bottom = 0
    for y in range(h):
        red = 0
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 80 and r > 200 and g < 120:
                red += 1
        if red > w * 0.18:
            if top is None:
                top = y
            bottom = y
    if top is None:
        return 0, h
    return top, bottom


def main() -> None:
    sos = load_sos()
    top, bottom = letter_band(sos)
    letter_h = max(bottom - top, 1)

    font = ImageFont.truetype(str(FONT), size=int(letter_h * 0.84))
    probe = ImageDraw.Draw(Image.new("RGBA", (8, 8)))
    tb = probe.textbbox((0, 0), "Mlinzi", font=font, anchor="lt")
    text_w, text_h = tb[2] - tb[0], tb[3] - tb[1]

    gap = int(letter_h * 0.12)
    pad = int(letter_h * 0.08)
    width = pad + text_w + gap + sos.width + pad
    height = sos.height + pad * 2

    canvas = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    sos_x = pad + text_w + gap
    sos_y = pad
    canvas.alpha_composite(sos, (sos_x, sos_y))

    # Align "Mlinzi" to the SOS letter band, not the signal arcs.
    text_y = sos_y + top + (letter_h - text_h) // 2 - tb[1]
    text_x = pad - tb[0]
    draw = ImageDraw.Draw(canvas)
    draw.text((text_x, text_y), "Mlinzi", font=font, fill=WHITE)

    box = canvas.getbbox()
    if box:
        canvas = canvas.crop(box)
    outer = 18
    final = Image.new(
        "RGBA",
        (canvas.width + outer * 2, canvas.height + outer * 2),
        (0, 0, 0, 0),
    )
    final.paste(canvas, (outer, outer), canvas)
    # Crisp output at a practical asset size.
    max_w = 1600
    if final.width > max_w:
        ratio = max_w / final.width
        final = final.resize(
            (max_w, int(final.height * ratio)),
            Image.Resampling.LANCZOS,
        )

    OUT.parent.mkdir(parents=True, exist_ok=True)
    final.save(OUT, "PNG")
    print("wrote", OUT, final.size)

    preview = Image.new("RGBA", final.size, NAVY)
    preview.alpha_composite(final)
    preview.save(PREVIEW, "PNG")
    print("preview", PREVIEW)


if __name__ == "__main__":
    main()
