"""Procedural carapace in Cycles, baked to one set of maps per creature:
  <name>_albedo.webp, <name>_normal.webp, <name>_orm.webp (AO, roughness, translucency)
The sculpt supplies two vertex colours: Col (base paint) and Mask
(membrane/translucency, granulation, polish).
"""
import os
import bpy
import numpy as np

SIZE = 2048


def pack(obj):
    """Lay every part out in one atlas. Hair and eyes keep their own small corner."""
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    mesh = obj.data
    # Hair is coloured per vertex, so it takes no texture space.
    uv = mesh.uv_layers[0].data
    for poly in mesh.polygons:
        if poly.material_index == 2:
            for li in poly.loop_indices:
                uv[li].uv = (0.0005 * (li % 3), 0.0005 * (li % 2))
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='DESELECT')
    bpy.ops.object.mode_set(mode='OBJECT')
    for poly in mesh.polygons:
        poly.select = poly.material_index != 2
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.context.scene.tool_settings.use_uv_select_sync = True
    bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method='FRACTION', margin=0.0022, shape_method='AABB')
    bpy.ops.object.mode_set(mode='OBJECT')
    obj.select_set(False)
    # How many atlas units one game unit covers; the fur shader needs it.
    ratios, uv = [], mesh.uv_layers[0].data
    for poly in mesh.polygons:
        if poly.material_index == 0 and poly.area > 1e-5 and len(ratios) < 4000:
            pts = [uv[li].uv for li in poly.loop_indices]
            flat = abs(sum(a.x * b.y - b.x * a.y for a, b in zip(pts, pts[1:] + pts[:1]))) / 2
            ratios.append((flat / poly.area) ** .5)
    print("BUILT atlas scale %.4f" % float(np.median(ratios)))


class Nodes:
    def __init__(self, tree):
        self.t = tree
        tree.nodes.clear()

    def add(self, kind, inputs=None, **props):
        n = self.t.nodes.new(kind)
        for k, v in props.items():
            setattr(n, k, v)
        for k, v in (inputs or {}).items():
            self.link(v, n.inputs[k])
        return n

    def link(self, v, socket):
        if hasattr(v, "links"):
            self.t.links.new(v, socket)
        elif hasattr(v, "outputs"):
            self.t.links.new(v.outputs[0], socket)
        else:
            socket.default_value = v

    def math(self, op, a, b=0.0, c=None, clamp=False):
        n = self.add("ShaderNodeMath", {0: a, 1: b}, operation=op, use_clamp=clamp)
        if c is not None:
            self.link(c, n.inputs[2])
        return n.outputs[0]

    def ramp(self, v, lo, hi, a=0.0, b=1.0):
        return self.add("ShaderNodeMapRange", {0: v, 1: lo, 2: hi, 3: a, 4: b}, interpolation_type='SMOOTHSTEP').outputs[0]

    def mix(self, f, a, b, mode='MIX'):
        n = self.add("ShaderNodeMix", data_type='RGBA', blend_type=mode)
        for name, v in (("Factor_Float", f), ("A_Color", a), ("B_Color", b)):
            self.link(v, next(s for s in n.inputs if s.identifier == name))
        return next(s for s in n.outputs if s.identifier == "Result_Color")


def graph(tree, look):
    g = Nodes(tree)
    pos = g.add("ShaderNodeAttribute", attribute_name="Rest").outputs["Vector"]
    col = g.add("ShaderNodeVertexColor", layer_name="Col").outputs[0]
    mask = g.add("ShaderNodeSeparateColor", {0: g.add("ShaderNodeVertexColor", layer_name="Mask").outputs[0]})
    skin, gran, polish = mask.outputs[0], mask.outputs[1], mask.outputs[2]

    def noise(scale, detail=6.0, rough=0.55, warp=0.0, vec=pos):
        return g.add("ShaderNodeTexNoise", {"Vector": vec, "Scale": scale, "Detail": detail, "Roughness": rough, "Distortion": warp}).outputs[0]

    broad, mid, fine = noise(2.2, 4, .6, .6), noise(9, 7, .62, .4), noise(60, 5, .6)
    # Granules: rounded cells of two sizes, denser where the broad noise says so.
    warped = g.add("ShaderNodeVectorMath", {0: pos, 1: g.add("ShaderNodeVectorMath", {0: g.add("ShaderNodeTexNoise", {"Vector": pos, "Scale": 14.0}).outputs[1], "Scale": .035}, operation='SCALE').outputs[0]}, operation='ADD').outputs[0]
    v1 = g.add("ShaderNodeTexVoronoi", {"Vector": warped, "Scale": look.get("granule", 26.0)}).outputs[0]
    v2 = g.add("ShaderNodeTexVoronoi", {"Vector": warped, "Scale": look.get("granule", 26.0) * 2.6}).outputs[0]
    big = g.ramp(v1, .42, .06)
    small = g.ramp(v2, .45, .05)
    patch = g.ramp(mid, .40, .62)
    grains = g.math('MULTIPLY', g.math('ADD', g.math('MULTIPLY', big, patch), g.math('MULTIPLY', small, .42)), gran)
    # Growth lines and hairline scratches.
    stretch = g.add("ShaderNodeMapping", {0: pos, 3: (8.0, 3.6, 8.0)}).outputs[0]
    lines = noise(5.0, 8, .7, .3, stretch)
    scratch = g.ramp(noise(16.0, 3, .5, 2.4, stretch), .705, .74)
    pits = g.ramp(g.add("ShaderNodeTexVoronoi", {"Vector": pos, "Scale": 15.0}).outputs[0], .13, .03)
    # Membrane folds.
    folds = g.add("ShaderNodeTexWave", {"Vector": pos, "Scale": 18.0, "Distortion": 3.5, "Detail": 3.0}).outputs[1]

    h = g.math('MULTIPLY', grains, .85)
    h = g.math('ADD', h, g.math('MULTIPLY', lines, .35))
    h = g.math('ADD', h, g.math('MULTIPLY', mid, .55))
    h = g.math('ADD', h, g.math('MULTIPLY', fine, .10))
    h = g.math('SUBTRACT', h, g.math('MULTIPLY', pits, .35))
    h = g.math('SUBTRACT', h, g.math('MULTIPLY', scratch, .20))
    h = g.math('ADD', h, g.math('MULTIPLY', g.math('MULTIPLY', folds, g.ramp(skin, .7, 1.0)), .7))
    h = g.math('MULTIPLY', h, g.ramp(polish, .6, 1.0, 1.0, .30))
    bump = g.add("ShaderNodeBump", {"Strength": 1.0, "Distance": look.get("relief", .013), "Height": h})

    ao_near = g.add("ShaderNodeAmbientOcclusion", {"Distance": .10}, samples=8).outputs[1]
    ao_wide = g.add("ShaderNodeAmbientOcclusion", {"Distance": .45}, samples=8).outputs[1]
    point = g.add("ShaderNodeNewGeometry").outputs["Pointiness"]
    edge = g.ramp(point, .515, .60)
    up = g.add("ShaderNodeSeparateXYZ", {0: g.add("ShaderNodeNewGeometry").outputs["Normal"]}).outputs[2]

    dark, warm = look.get("dark", (.010, .0035, .003, 1)), look.get("warm", (.62, .19, .035, 1))
    c = g.mix(g.math('MULTIPLY', g.ramp(broad, .40, .72), .22), col, dark)
    c = g.mix(g.math('MULTIPLY', g.ramp(mid, .52, .78), .30), c, warm, 'OVERLAY')
    c = g.mix(g.math('MULTIPLY', g.ramp(lines, .50, .72), .20), c, dark)
    c = g.mix(g.math('MULTIPLY', grains, .20), c, warm)                      # worn granule tips
    c = g.mix(g.math('MULTIPLY', pits, .55), c, dark)
    c = g.mix(g.math('MULTIPLY', edge, look.get("edge", .35)), c, warm)     # thin translucent plate edges
    c = g.mix(g.math('MULTIPLY', scratch, .22), c, (.55, .36, .22, 1))
    c = g.mix(g.math('MULTIPLY', g.ramp(ao_near, .95, .35), .82), c, dark)   # grime in the seams
    dust = g.math('MULTIPLY', g.math('MULTIPLY', g.ramp(noise(5.5, 8, .7), .50, .72), g.ramp(up, .2, .95)), look.get("dust", .07))
    c = g.mix(dust, c, (.42, .30, .18, 1))
    c = g.mix(g.math('MULTIPLY', g.ramp(skin, .7, 1.0), .75), c, g.mix(g.ramp(folds, .2, .8), col, g.mix(.28, col, dark)))

    r = g.math('SUBTRACT', .47, g.math('MULTIPLY', polish, .30))
    r = g.math('ADD', r, g.math('MULTIPLY', g.math('SUBTRACT', mid, .5), .38))
    r = g.math('ADD', r, g.math('MULTIPLY', g.math('SUBTRACT', fine, .5), .16))
    r = g.math('ADD', r, g.math('MULTIPLY', g.ramp(ao_near, .95, .4), .26))
    r = g.math('ADD', r, g.math('MULTIPLY', dust, .9))
    r = g.math('ADD', r, g.math('MULTIPLY', scratch, .12))
    r = g.math('MAXIMUM', g.math('MINIMUM', r, .95), .12)
    return g, bump, c, ao_wide, r, skin


def bake(obj, name, out, look):
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.use_denoising = False
    scene.render.bake.margin = 6
    if scene.world is None:
        scene.world = bpy.data.worlds.new("w")
    size = int(os.environ.get("BAKE", look.get("size", SIZE)))
    originals = [s.material for s in obj.material_slots]
    mat = bpy.data.materials.new("bake")
    mat.use_nodes = True
    g, bump, albedo, ao, rough, skin = graph(mat.node_tree, look)
    out_node = g.add("ShaderNodeOutputMaterial")
    emit = g.add("ShaderNodeEmission")
    diffuse = g.add("ShaderNodeBsdfDiffuse", {"Normal": bump.outputs[0]})
    blank = bpy.data.materials.new("skip")
    blank.use_nodes = True
    target = g.add("ShaderNodeTexImage")
    skip_target = blank.node_tree.nodes.new("ShaderNodeTexImage")
    waste = bpy.data.images.new("waste", 8, 8)
    skip_target.image = waste
    blank.node_tree.nodes.active = skip_target
    for i, slot in enumerate(obj.material_slots):
        slot.material = mat if i == 0 else blank
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)

    def run(kind, source, samples, srgb):
        img = bpy.data.images.new("t", size, size, float_buffer=True, is_data=not srgb)
        target.image = img
        mat.node_tree.nodes.active = target
        scene.cycles.samples = samples
        if kind == 'NORMAL':
            g.link(diffuse.outputs[0], out_node.inputs[0])
        else:
            g.link(source, emit.inputs[0])
            g.link(emit.outputs[0], out_node.inputs[0])
        bpy.ops.object.bake(type=kind)
        px = np.empty(size * size * 4, dtype=np.float32)
        img.pixels.foreach_get(px)
        bpy.data.images.remove(img)
        return px.reshape(size, size, 4)[::-1, :, :3].copy()

    from PIL import Image
    alb = np.clip(run('EMIT', albedo, 4, True), 0, 1)
    # Emission bakes are scene linear; encode for an sRGB texture.
    alb = np.where(alb <= .0031308, alb * 12.92, 1.055 * np.power(np.maximum(alb, 1e-6), 1 / 2.4) - .055)
    nrm = run('NORMAL', None, 2, False)
    occ, rgh, trn = run('EMIT', ao, 6, False), run('EMIT', rough, 4, False), run('EMIT', skin, 1, False)
    orm = np.stack([occ[..., 0], rgh[..., 0], trn[..., 0]], -1)
    for label, data, q in (("albedo", alb, 92), ("normal", nrm, 95), ("orm", orm, 92)):
        Image.fromarray((np.clip(data, 0, 1) * 255 + .5).astype(np.uint8)).save(os.path.join(out, "%s_%s.webp" % (name, label)), quality=q, method=5)
    for slot, m in zip(obj.material_slots, originals):
        slot.material = m
    obj.select_set(False)
