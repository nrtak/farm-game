"""Pack the decorative north walls from the game's original room paintings."""
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

ROOT = Path(__file__).resolve().parents[1]
PAINTED = ROOT / "world" / "painted"
SOURCES = json.loads((PAINTED / "room-wall-sources.json").read_text(encoding="utf-8"))
WIDTH, HEIGHT = 768, 90
RESAMPLE = Image.Resampling.LANCZOS


def barn_prints(panel):
    with Image.open(ROOT / "assets/characters/barn-animals-v1.png") as source:
        animals = source.convert("RGBA")
    draw = ImageDraw.Draw(panel)
    places = [(286, 1), (412, 3)]
    cell = animals.width // 4
    for x, animal in places:
        portrait = animals.crop((cell * animal, 0, cell * (animal + 1), animals.height))
        portrait = portrait.crop(portrait.getbbox())
        portrait.thumbnail((54, 49), RESAMPLE)
        draw.rectangle((x, 17, x + 72, 82), fill="#5d4934", outline="#452f25", width=2)
        draw.rectangle((x + 4, 21, x + 68, 78), fill="#ecd8a3", outline="#c3a378")
        panel.paste(portrait, (x + (72 - portrait.width) // 2, 26 + (49 - portrait.height) // 2), portrait)


def make_panel(room, source):
    if room == "Greenhouse":
        with Image.open(ROOT / "assets/indoor-view-farm.jpg") as image:
            panel = ImageOps.fit(image.convert("RGB"), (WIDTH, HEIGHT), method=RESAMPLE, centering=(.46, .3))
        panel = Image.blend(panel, Image.new("RGB", panel.size, "#d4eae2"), .30)
        draw = ImageDraw.Draw(panel)
        for x in range(0, WIDTH + 1, 64):
            draw.line((x, 0, x, HEIGHT), fill="#4a695d", width=5)
            draw.line((x + 2, 0, x + 2, HEIGHT), fill="#c5d8be", width=2)
        for y in (1, 39, HEIGHT - 2):
            draw.line((0, y, WIDTH, y), fill="#6b8774", width=4)
        return panel
    if source == "ranch-vet-atlas-v1":
        with Image.open(ROOT / "assets/ranch-vet-atlas-v1.png") as image:
            x = 627 if room == "Veterinarian" else 0
            panel = ImageOps.fit(image.crop((x + 16, 599, x + 611, 693)).convert("RGB"), (WIDTH, HEIGHT), method=RESAMPLE)
        if room == "Barn":
            barn_prints(panel)
        return panel
    with Image.open(ROOT / f"assets/interior-{source}.png") as image:
        w, h = image.size
        panel = ImageOps.fit(image.crop((int(w * .018), 0, int(w * .982), int(h * .156))).convert("RGB"), (WIDTH, HEIGHT), method=RESAMPLE)
    return panel


def main():
    rows = (max(item["slot"] for item in SOURCES.values()) // 2) + 1
    atlas = Image.new("RGB", (WIDTH * 2, HEIGHT * rows))
    for room, item in SOURCES.items():
        slot = item["slot"]
        atlas.paste(make_panel(room, item["source"]), (slot % 2 * WIDTH, slot // 2 * HEIGHT))
    atlas.save(PAINTED / "room-walls.jpg", quality=93, subsampling=0)


if __name__ == "__main__":
    main()
