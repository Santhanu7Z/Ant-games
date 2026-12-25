"""Packs the rendered interface art: every .png in the folder becomes a .webp."""
import glob, os, sys
from PIL import Image

for path in glob.glob(os.path.join(sys.argv[1], "*.png")):
    Image.open(path).convert("RGBA").save(path[:-4] + ".webp", quality=93, alpha_quality=100, method=6)
    os.remove(path)
