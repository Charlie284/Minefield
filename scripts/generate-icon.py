from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter


SIZE = 1024
image = Image.new("RGBA", (SIZE, SIZE))
shadow = Image.new("RGBA", image.size)
ImageDraw.Draw(shadow).rounded_rectangle(
    (102, 116, 922, 936), radius=184, fill=(9, 22, 37, 110)
)
image.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(22)))

background = Image.new("RGBA", image.size)
gradient = ImageDraw.Draw(background)
for y in range(102, 923):
    progress = (y - 102) / 820
    color = tuple(round(a + (b - a) * progress) for a, b in zip((42, 73, 101), (17, 32, 54)))
    gradient.line((102, y, 922, y), fill=(*color, 255))
mask = Image.new("L", image.size)
ImageDraw.Draw(mask).rounded_rectangle((102, 102, 922, 922), radius=184, fill=255)
background.putalpha(mask)
image.alpha_composite(background)

draw = ImageDraw.Draw(image)
draw.rounded_rectangle((104, 104, 920, 920), radius=182, outline="#55718c", width=3)
draw.rounded_rectangle((211, 211, 813, 813), radius=91, fill="#182c43", outline="#607c96", width=3)

for row in range(3):
    for column in range(3):
        x, y = 255 + 176 * column, 255 + 176 * row
        if (row, column) == (1, 1):
            fill, edge = "#3d526a", "#6d879c"
        elif (row, column) in {(0, 2), (2, 0), (2, 1)}:
            fill, edge = "#263c55", "#48637d"
        else:
            fill, edge = "#52718c", "#7792a8"
        draw.rounded_rectangle((x, y + 5, x + 162, y + 167), radius=28, fill="#102137")
        draw.rounded_rectangle(
            (x, y, x + 162, y + 162), radius=28, fill=fill, outline=edge, width=3
        )

draw.rounded_rectangle((475, 466, 489, 565), radius=7, fill="#f1f4f5")
draw.rounded_rectangle((461, 557, 536, 572), radius=7, fill="#f1f4f5")
draw.polygon([(489, 469), (558, 493), (489, 523)], fill="#ff826d")

output = Path(__file__).resolve().parents[1] / "Support" / "Minefield.icns"
image.save(output, format="ICNS")
