"""Extract only the supplied Backgrounds Store artwork; all UI is live Godot UI."""
from pathlib import Path
import argparse
from PIL import Image


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("reference", type=Path, help="830 × 1894 supplied Store reference")
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    art = Image.open(args.reference).convert("RGB")
    if art.size != (830, 1894):
        parser.error("expected the original 830 × 1894 reference")
    args.output.mkdir(exist_ok=True, parents=True)
    for skin, bounds in {
        "classic": (44, 351, 388, 674), "jungle": (441, 351, 785, 674),
        "space": (44, 872, 388, 1162), "ocean": (441, 872, 785, 1162),
        "rainbow": (44, 1361, 388, 1677), "india": (441, 1361, 785, 1677),
    }.items():
        preview = art.crop(bounds)
        preview.thumbnail((340, 321), Image.Resampling.LANCZOS)
        preview.save(args.output / f"{skin}.webp", quality=88, method=6)


if __name__ == "__main__":
    main()
