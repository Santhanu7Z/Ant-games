"""Minimal skinned GLB writer (positions, normals, colours, 2 UV sets, 4 weights, morphs, clips)."""
import json
import struct
import numpy as np


def octahedral(n):
    q = n / np.maximum(np.abs(n).sum(1, keepdims=True), 1e-9)
    s = np.where(q[:, :2] >= 0, 1.0, -1.0)
    return np.where(q[:, 2:] >= 0, q[:, :2], (1 - np.abs(q[:, [1, 0]])) * s)


class Glb:
    def __init__(self):
        self.blob = bytearray()
        self.j = dict(asset=dict(version="2.0", generator="Ant Games character kit"), scene=0, scenes=[dict(nodes=[])],
                      nodes=[], meshes=[], skins=[], accessors=[], bufferViews=[], buffers=[], materials=[], animations=[])

    def acc(self, a, kind, comp, target=None, norm=False, bounds=False):
        a = np.ascontiguousarray(a)
        while len(self.blob) % 4:
            self.blob.append(0)
        view = dict(buffer=0, byteOffset=len(self.blob), byteLength=a.nbytes)
        if target:
            view["target"] = target
        self.blob += a.tobytes()
        self.j["bufferViews"].append(view)
        d = dict(bufferView=len(self.j["bufferViews"]) - 1, componentType=comp, count=len(a), type=kind)
        if norm:
            d["normalized"] = True
        if bounds:
            m = a.reshape(len(a), -1)
            d["min"], d["max"] = [float(x) for x in m.min(0)], [float(x) for x in m.max(0)]
        self.j["accessors"].append(d)
        return len(self.j["accessors"]) - 1

    def material(self, name):
        self.j["materials"].append(dict(name=name, pbrMetallicRoughness=dict(metallicFactor=0)))
        return len(self.j["materials"]) - 1

    def skeleton(self, bones):
        """bones: ordered list of (name, parent or None, position)."""
        self.bones = [b[0] for b in bones]
        pos = {b[0]: np.asarray(b[2], float) for b in bones}
        base = len(self.j["nodes"])
        self.bone_node = {n: base + i for i, n in enumerate(self.bones)}
        for name, parent, p in bones:
            local = p - (pos[parent] if parent else 0)
            self.j["nodes"].append(dict(name=name, translation=[float(x) for x in local]))
        for name, parent, _ in bones:
            if parent:
                self.j["nodes"][self.bone_node[parent]].setdefault("children", []).append(self.bone_node[name])
            else:
                self.j["scenes"][0]["nodes"].append(self.bone_node[name])
        ibm = np.tile(np.eye(4, dtype=np.float32), (len(bones), 1, 1))
        for i, b in enumerate(bones):
            ibm[i, 3, :3] = -pos[b[0]]
        self.j["skins"].append(dict(joints=[self.bone_node[n] for n in self.bones],
                                    inverseBindMatrices=self.acc(ibm, "MAT4", 5126)))

    def mesh(self, name, parts, material, morphs=None):
        off = 0
        V, N, C, U0, U1, U2, U3, J, W, F = ([] for _ in range(10))
        for p in parts:
            m = len(p.v)
            V.append(p.v); N.append(p.n); C.append(np.clip(p.c, 0, 1)); F.append(p.f + off)
            U0.append(p.uv if p.uv is not None else p.rest[:, :2])
            U1.append(np.stack([p.rest[:, 2], p.kind + 0.05 + 0.9 * np.clip(p.wear, 0, 1)], 1))
            U2.append(p.suv)
            U3.append(octahedral(p.rest_n))
            full = np.zeros((m, len(self.bones)))
            for b, w in p.weights:
                full[:, self.bones.index(b)] += w
            idx = np.argsort(-full, axis=1)[:, :4]
            w = np.take_along_axis(full, idx, 1)
            J.append(np.where(w > 0, idx, 0)); W.append(w / w.sum(1, keepdims=True))
            off += m
        V, N, C, U0, U1, U2, U3, J, W, F = map(np.concatenate, (V, N, C, U0, U1, U2, U3, J, W, F))
        prim = dict(material=material, indices=self.acc(F.astype(np.uint32).ravel(), "SCALAR", 5125, 34963), attributes=dict(
            POSITION=self.acc(V.astype(np.float32), "VEC3", 5126, 34962, bounds=True),
            NORMAL=self.acc(N.astype(np.float32), "VEC3", 5126, 34962),
            COLOR_0=self.acc((C * 65535).astype(np.uint16), "VEC4", 5123, 34962, True),
            TEXCOORD_0=self.acc(U0.astype(np.float32), "VEC2", 5126, 34962),
            TEXCOORD_1=self.acc(U1.astype(np.float32), "VEC2", 5126, 34962),
            TEXCOORD_2=self.acc(U2.astype(np.float32), "VEC2", 5126, 34962),
            TEXCOORD_3=self.acc(U3.astype(np.float32), "VEC2", 5126, 34962),
            JOINTS_0=self.acc(J.astype(np.uint16), "VEC4", 5123, 34962),
            WEIGHTS_0=self.acc(W.astype(np.float32), "VEC4", 5126, 34962)))
        mesh = dict(name=name, primitives=[prim])
        if morphs:
            prim["targets"] = []
            for dv, dn in morphs.values():
                prim["targets"].append(dict(POSITION=self.acc(dv.astype(np.float32), "VEC3", 5126, 34962, bounds=True),
                                            NORMAL=self.acc(dn.astype(np.float32), "VEC3", 5126, 34962)))
            mesh["extras"] = dict(targetNames=list(morphs))
            mesh["weights"] = [0.0] * len(morphs)
        self.j["meshes"].append(mesh)
        self.j["nodes"].append(dict(name=name, mesh=len(self.j["meshes"]) - 1, skin=0))
        self.j["scenes"][0]["nodes"].append(len(self.j["nodes"]) - 1)
        return len(F)

    def clip(self, name, times, rotations, translations):
        """rotations: {bone: Nx4 xyzw}; translations: {bone: Nx3 local}."""
        an = dict(name=name, samplers=[], channels=[])
        t_all = self.acc(np.asarray(times, np.float32), "SCALAR", 5126, bounds=True)
        t_one = self.acc(np.asarray(times[:1], np.float32), "SCALAR", 5126, bounds=True)
        for table, path, kind in ((rotations, "rotation", "VEC4"), (translations, "translation", "VEC3")):
            for bone, v in table.items():
                v = np.asarray(v, np.float32)
                still = np.abs(v - v[0]).max() < 1e-4
                an["samplers"].append(dict(input=t_one if still else t_all, interpolation="LINEAR",
                                           output=self.acc(v[:1] if still else v, kind, 5126)))
                an["channels"].append(dict(sampler=len(an["samplers"]) - 1, target=dict(node=self.bone_node[bone], path=path)))
        self.j["animations"].append(an)

    def save(self, path):
        while len(self.blob) % 4:
            self.blob.append(0)
        self.j["buffers"] = [dict(byteLength=len(self.blob))]
        text = json.dumps({k: v for k, v in self.j.items() if v != []}, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(text) + 8 + len(self.blob)))
            f.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
            f.write(struct.pack("<II", len(self.blob), 0x004E4942) + self.blob)
