"""Build the Commons roof span and its foreground clover in Blender."""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from settlement import bunting
from foliage import clover
from kit import export


def close_tips(mesh):
    """Turn the collapsed end row of a petal or leaf into triangles."""
    for i, face in enumerate(mesh.f):
        if len(face) != 4:
            continue
        for j, vertex in enumerate(face):
            if (mesh.v[vertex] == mesh.v[face[j - 1]]).all():
                mesh.f[i] = face[:j] + face[j + 1:]
                del mesh.uv[i][j]
                break
    return mesh


if __name__ == "__main__":
    export("commons", {
        "garland": close_tips(bunting(5, 15.8, .76, {9: .76, 14: 1.18, 17: 1.25, 22: .73})),
        "clover_rim": close_tips(clover(52, 5.0, 2.3, .55, 119, 41, 4)),
    })
