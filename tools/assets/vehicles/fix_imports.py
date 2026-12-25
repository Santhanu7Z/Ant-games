"""Turn on mipmaps and VRAM compression for the vehicle textures."""
import glob, os, re
for f in glob.glob(os.path.join(os.path.dirname(__file__), "../../../assets/models/vehicles/*.png.import")):
    s = open(f).read()
    n = s.replace("mipmaps/generate=false", "mipmaps/generate=true").replace("compress/mode=0", "compress/mode=2").replace("detect_3d/compress_to=1", "detect_3d/compress_to=0")
    if f.endswith("_n.png.import"):
        n = n.replace("compress/normal_map=0", "compress/normal_map=1").replace("compress/high_quality=false", "compress/high_quality=true")
    if n != s:
        open(f, "w").write(n)
