#!/usr/bin/env python3
"""Check models and code against docs/SCALE.md (1 unit = 1 cm). Needs only Python.

    tools/check_scale.py [project folder] [--sizes]    --sizes lists every model's size
An unregistered mesh fails the check, including a renamed node in a known GLB.
"""
import fnmatch, json, os, re, struct, sys

args = [a for a in sys.argv[1:] if not a.startswith("--")]
ROOT = args[0] if args else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
# Objects and characters may not be resized here. Shader and material scales are not matched.
CODE = re.compile(r"(?<![\w.])(?:[\w\[\]]+\.)*scale\s*=(?!=)(?!\s*Vector3\.ONE\s*$)|const\s+\w*(?:SIZE|SCALE)\w*\s*:?=\s*[\[\d]|Basis\.from_scale\(|\.scaled\(")
SKIP = re.compile(r"anchor|label|font|texture|uv|process\.|\.material|time|pitch", re.I)


def matmul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]


def local(n):
    if "matrix" in n:
        m = n["matrix"]
        return [[m[c * 4 + r] for c in range(4)] for r in range(4)]
    x, y, z, w = n.get("rotation", (0, 0, 0, 1))
    s, t = n.get("scale", (1, 1, 1)), n.get("translation", (0, 0, 0))
    r = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
         [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
         [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
    return [[r[i][j] * s[j] for j in range(3)] + [t[i]] for i in range(3)] + [[0, 0, 0, 1]]


def sizes(path):
    """Bounding size of each mesh object in a .glb, by node name."""
    data = open(path, "rb").read()
    g = json.loads(data[20:20 + struct.unpack("<I", data[12:16])[0]])
    out = {}

    def walk(i, m):
        n = g["nodes"][i]
        m = matmul(m, local(n))
        if "mesh" in n:
            pts = []
            for p in g["meshes"][n["mesh"]]["primitives"]:
                a = g["accessors"][p["attributes"]["POSITION"]]
                for c in range(8):
                    v = [a["max" if c >> k & 1 else "min"][k] for k in range(3)] + [1]
                    pts.append([sum(m[r][k] * v[k] for k in range(4)) for r in range(3)])
            out[n.get("name", "")] = [max(q[k] for q in pts) - min(q[k] for q in pts) for k in range(3)]
        for c in n.get("children", []):
            walk(c, m)

    for r in g["scenes"][g.get("scene", 0)]["nodes"]:
        walk(r, [[float(i == j) for j in range(4)] for i in range(4)])
    return out


def main():
    rules = json.load(open(os.path.join(HERE, "docs/scale.json")))["models"]
    models, problems, checked, unlisted = os.path.join(ROOT, "assets/models"), [], 0, []
    for folder, _, files in sorted(os.walk(models)):
        for f in sorted(x for x in files if x.endswith(".glb")):
            path = os.path.join(folder, f)
            key = os.path.relpath(path, models)[:-4].replace(os.sep, "/")
            for name, (x, y, z) in sizes(path).items():
                if "--sizes" in sys.argv:
                    print(f"{key:34} {name:26} {x:7.2f} x {y:7.2f} x {z:7.2f}")
                rule = next((r for r in rules if r[0] == key and fnmatch.fnmatch(name, r[1])), None)
                if not rule:
                    unlisted.append(f"{key}:{name}")
                    continue
                checked += 1
                size = {"height": y, "longest": max(x, y, z), "width": max(x, z), "median": sorted((x, y, z))[1]}[rule[2]]
                if not rule[3] <= size <= rule[4]:
                    problems.append(f"SIZE  {key}:{name} {rule[2]} is {size:.2f}, a {rule[5]} is {rule[3]:g} to {rule[4]:g}")
    for folder, _, files in sorted(os.walk(os.path.join(ROOT, "src"))):
        for f in sorted(x for x in files if x.endswith(".gd")):
            path = os.path.join(folder, f)
            for i, line in enumerate(open(path, encoding="utf-8"), 1):
                code = line.split("#")[0]
                if CODE.search(code) and not SKIP.search(code) and "scale-ok" not in line:
                    problems.append(f"CODE  {os.path.relpath(path, ROOT)}:{i} {line.strip()[:110]}")
    print("\n".join(problems))
    print(f"\nSCALE: {len(problems)} problem(s), {checked} models checked, {len(unlisted)} not listed in docs/scale.json")
    if unlisted:
        print("Not listed: " + ", ".join(unlisted))
    sys.exit(1 if problems or unlisted else 0)


if __name__ == "__main__":
    main()
