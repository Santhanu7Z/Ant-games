"""Packs the rendered interface art: every .png in the folder becomes a .webp."""
import glob, os, sys
from PIL import Image

for path in glob.glob(os.path.join(sys.argv[1], "*.png")):
    image = Image.open(path).convert("RGBA")
    if os.path.basename(path).startswith("wash"):
        # Faint colour does not survive compression; give the whole wash one tone.
        shade = Image.new("RGBA", image.size, "#170e07")
        shade.putalpha(image.getchannel("A"))
        shade.save(path[:-4] + ".webp", lossless=True, exact=True)
    else:
        image.save(path[:-4] + ".webp", quality=93, alpha_quality=100, method=6)
    os.remove(path)
