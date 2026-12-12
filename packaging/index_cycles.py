"""Run after bake_cycles.py to avoid GPU readback on first movement."""
from pathlib import Path
import json
from PIL import Image

root = Path("assets/life_actions")
bounds = {}
for path in sorted(root.glob("cycle_*.png")):
    with Image.open(path) as image:
        assert image.size == (8 * 216, 6 * 252)
        alpha = image.getchannel("A")
        boxes = []
        for index in range(48):
            x, y = index % 8 * 216, index // 8 * 252
            left, top, right, bottom = alpha.crop((x, y, x + 216, y + 252)).getbbox()
            assert bottom - top >= 80
            boxes.append([left, top, right - left, bottom - top])
        bounds[path.name] = boxes
(root / "cycle_bounds.json").write_text(json.dumps(bounds, separators=(",", ":")), encoding="utf8")
