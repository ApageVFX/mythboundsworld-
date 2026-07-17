from __future__ import annotations

import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw


def main() -> None:
    source = Path(sys.argv[1])
    pattern = sys.argv[2]
    output = Path(sys.argv[3])
    per_sheet = int(sys.argv[4]) if len(sys.argv) > 4 else 9
    files = sorted(source.glob(pattern), key=lambda p: [int(x) if x.isdigit() else x for x in __import__('re').split(r'(\d+)', p.name)])
    output.mkdir(parents=True, exist_ok=True)
    thumb_w = 280
    for sheet_index in range(math.ceil(len(files) / per_sheet)):
        batch = files[sheet_index * per_sheet:(sheet_index + 1) * per_sheet]
        thumbs = []
        for path in batch:
            image = Image.open(path).convert('RGB')
            image.thumbnail((thumb_w, 390))
            thumbs.append((path, image.copy()))
        cols = 3
        rows = math.ceil(len(thumbs) / cols)
        canvas = Image.new('RGB', (cols * 300, rows * 430), 'white')
        draw = ImageDraw.Draw(canvas)
        for index, (path, image) in enumerate(thumbs):
            x = (index % cols) * 300 + 10
            y = (index // cols) * 430 + 26
            canvas.paste(image, (x + (thumb_w - image.width) // 2, y))
            draw.text((x, 6 + (index // cols) * 430), path.name, fill='black')
        target = output / f'contact_{sheet_index + 1:02d}.png'
        canvas.save(target)
        print(target)


if __name__ == '__main__':
    main()
