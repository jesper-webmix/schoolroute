# Bouwt het basiskarakter (mens) met skelet en animaties. Eigen werk, geen licentie.
# Gebruik: blender -b -P tools/build_character.py -- <uitvoer.glb>
import bpy, bmesh, math, sys
from mathutils import Vector, Quaternion, Matrix

out_path = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 24

# ---------- materialen ----------
def material(name, rgb, rough=0.85):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], 1)
    b.inputs["Roughness"].default_value = rough
    return m

MATS = {
    "skin": material("skin", (0.62, 0.40, 0.28)),
    "tunic": material("tunic", (0.16, 0.20, 0.12)),
    "trousers": material("trousers", (0.10, 0.08, 0.07)),
    "boots": material("boots", (0.07, 0.045, 0.03)),
    "leather": material("leather", (0.18, 0.10, 0.05)),
    "hair": material("hair", (0.06, 0.04, 0.03)),
    "eye": material("eye", (0.02, 0.02, 0.02), 0.3),
}
MAT_IDX = {k: i for i, k in enumerate(MATS)}

# ---------- onderdelen ----------
PARTS = []  # (naam, object, toegestane botten)

def finish(name, bm, mat, bones, center=Vector((0, 0, 0))):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    scene.collection.objects.link(ob)
    me.materials.append(MATS[mat])
    vg = ob.vertex_groups.new(name="part_" + name)
    vg.add([v.index for v in me.vertices], 1.0, "REPLACE")
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    mod = ob.modifiers.new("sub", "SUBSURF")
    mod.levels = 1
    bpy.ops.object.modifier_apply(modifier="sub")
    ob.select_set(False)
    PARTS.append((name, ob, bones, mat))
    return ob

def cone(name, p0, p1, r0, r1, mat, bones, segs=10, squash=1.0):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    bm = bmesh.new()
    q = Vector((0, 0, 1)).rotation_difference(d)
    m = Matrix.Translation((p0 + p1) / 2) @ q.to_matrix().to_4x4()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r0, radius2=r1, depth=d.length, matrix=m)
    if squash != 1.0:
        c = (p0 + p1) / 2
        for v in bm.verts:
            v.co.y = c.y + (v.co.y - c.y) * squash
    return finish(name, bm, mat, bones)

def ball(name, c, r, mat, bones, scale=(1, 1, 1), segs=10):
    bm = bmesh.new()
    m = Matrix.Translation(c) @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1))
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=segs - 2, radius=r, matrix=m)
    return finish(name, bm, mat, bones)

def loft(name, rings, mat, bones, segs=14, caps=True):
    """Doorlopende vorm: rings = [(middelpunt, rx, ry), ...] langs de lengte."""
    bm = bmesh.new()
    grid = []
    for c, rx, ry in rings:
        row = []
        for k in range(segs):
            a = 2 * math.pi * k / segs
            row.append(bm.verts.new((c[0] + rx * math.cos(a), c[1] + ry * math.sin(a), c[2])))
        grid.append(row)
    for i in range(len(grid) - 1):
        for k in range(segs):
            k2 = (k + 1) % segs
            bm.faces.new((grid[i][k], grid[i][k2], grid[i + 1][k2], grid[i + 1][k]))
    if caps:
        bm.faces.new(grid[0])
        bm.faces.new(list(reversed(grid[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    scene.collection.objects.link(ob)
    me.materials.append(MATS[mat])
    vg = ob.vertex_groups.new(name="part_" + name)
    vg.add([v.index for v in me.vertices], 1.0, "REPLACE")
    PARTS.append((name, ob, bones, mat))
    return ob

for s, sx in (("L", 1), ("R", -1)):
    X = 0.22 * sx; Xl = 0.095 * sx
    arm_rings = [((X * 0.98, 0, 1.45), .058, .058), ((X, 0, 1.40), .064, .062), ((X, 0, 1.30), .056, .055), ((X, 0, 1.20), .048, .048),
                 ((X, 0, 1.14), .045, .046), ((X, 0, 1.04), .045, .043), ((X, 0, 0.92), .038, .037), ((X, 0, 0.86), .034, .033)]
    loft("arm_" + s, arm_rings, "tunic", [f"upper_arm.{s}", "chest", f"forearm.{s}", f"hand.{s}"], segs=10)
    ball("hand_" + s, (X, 0, 0.80), 0.05, "skin", [f"hand.{s}", f"forearm.{s}"], (0.9, 1.1, 1.25), segs=8)
    thigh = [((Xl, 0, 1.02), .100, .105), ((Xl, 0, 0.92), .098, .100), ((Xl, 0, 0.78), .086, .088), ((Xl, 0, 0.64), .075, .076), ((Xl, 0, 0.54), .068, .068), ((Xl, 0, 0.49), .066, .066)]
    loft("thigh_" + s, thigh, "trousers", [f"thigh.{s}", "hips", f"shin.{s}"], segs=12)
    shin = [((Xl, 0, 0.55), .068, .068), ((Xl, 0, 0.45), .064, .067), ((Xl, 0, 0.33), .055, .060), ((Xl, 0, 0.20), .048, .052), ((Xl, 0, 0.10), .052, .054), ((Xl, 0, 0.06), .050, .052)]
    loft("shin_" + s, shin, "boots", [f"shin.{s}", f"thigh.{s}", f"foot.{s}"], segs=12)
    cone("foot_" + s, (Xl, -0.04, 0.045), (Xl, 0.20, 0.035), 0.056, 0.046, "boots", [f"foot.{s}", f"shin.{s}"], segs=9)

torso = [((0, 0, 0.93), .176, .124), ((0, 0, 0.99), .170, .119), ((0, 0, 1.05), .156, .108), ((0, 0, 1.16), .148, .100), ((0, 0, 1.27), .164, .108),
         ((0, 0, 1.37), .185, .114), ((0, 0, 1.43), .205, .106), ((0, 0, 1.48), .150, .088), ((0, 0, 1.52), .070, .062), ((0, 0, 1.56), .052, .052), ((0, 0, 1.61), .050, .050)]
loft("torso", torso, "tunic", ["hips", "spine", "chest", "neck", "head", "upper_arm.L", "upper_arm.R"], segs=14)
loft("pelvis", [((0, 0, 0.86), .150, .104), ((0, 0, 0.95), .160, .112), ((0, 0, 1.04), .150, .104)], "trousers", ["hips", "spine", "thigh.L", "thigh.R"], segs=14)
loft("belt", [((0, 0, 1.01), .171, .121), ((0, 0, 1.07), .165, .114)], "leather", ["hips", "spine"], segs=14, caps=False)
loft("neck", [((0, 0, 1.50), .056, .056), ((0, 0, 1.62), .050, .050)], "skin", ["neck", "head", "chest"], segs=10)
ball("head", (0, 0, 1.69), 0.105, "skin", ["head", "neck"], (0.92, 1.0, 1.12), segs=12)
ball("nose", (0, 0.105, 1.675), 0.02, "skin", ["head"], segs=6)
ball("eye_L", (0.038, 0.092, 1.71), 0.014, "eye", ["head"], segs=6)
ball("eye_R", (-0.038, 0.092, 1.71), 0.014, "eye", ["head"], segs=6)
ball("hair", (0, -0.02, 1.715), 0.11, "hair", ["head"], (0.96, 1.0, 1.0), segs=12)

# ---------- samenvoegen ----------
bpy.ops.object.select_all(action="DESELECT")
for _, ob, _, _ in PARTS:
    ob.select_set(True)
bpy.context.view_layer.objects.active = PARTS[0][1]
bpy.ops.object.join()
body = bpy.context.view_layer.objects.active
body.name = "body"
# onderdeel per vertex onthouden
part_of = {}
pg = {vg.index: vg.name[5:] for vg in body.vertex_groups if vg.name.startswith("part_")}
for v in body.data.vertices:
    for g in v.groups:
        if g.group in pg and g.weight > 0.5:
            part_of[v.index] = pg[g.group]
allowed = {name: bones for name, _, bones, _ in PARTS}
for vg in [vg for vg in body.vertex_groups if vg.name.startswith("part_")]:
    body.vertex_groups.remove(vg)
bpy.ops.object.shade_smooth()

# ---------- skelet ----------
bpy.ops.object.armature_add(enter_editmode=True, location=(0, 0, 0))
arm = bpy.context.view_layer.objects.active
arm.name = "Armature"
ed = arm.data.edit_bones
ed.remove(ed[0])
BONES = {}  # naam: (head, tail, parent)
def bone(name, h, t, parent=None):
    BONES[name] = (Vector(h), Vector(t), parent)
bone("root", (0, 0, 0), (0, 0, 0.3))
bone("hips", (0, 0, 0.95), (0, 0, 1.05), "root")
bone("spine", (0, 0, 1.05), (0, 0, 1.27), "hips")
bone("chest", (0, 0, 1.27), (0, 0, 1.47), "spine")
bone("neck", (0, 0, 1.47), (0, 0, 1.58), "chest")
bone("head", (0, 0, 1.58), (0, 0, 1.82), "neck")
for s, sx in (("L", 1), ("R", -1)):
    X = 0.22 * sx; Xl = 0.095 * sx
    bone(f"upper_arm.{s}", (X, 0, 1.40), (X, 0, 1.14), "chest")
    bone(f"forearm.{s}", (X, 0, 1.14), (X, 0, 0.88), f"upper_arm.{s}")
    bone(f"hand.{s}", (X, 0, 0.88), (X, 0, 0.74), f"forearm.{s}")
    bone(f"thigh.{s}", (Xl, 0, 0.98), (Xl, 0, 0.52), "hips")
    bone(f"shin.{s}", (Xl, 0, 0.52), (Xl, 0, 0.10), f"thigh.{s}")
    bone(f"foot.{s}", (Xl, 0, 0.10), (Xl, 0.18, 0.04), f"shin.{s}")
for n, (h, t, p) in BONES.items():
    b = ed.new(n)
    b.head, b.tail, b.roll = h, t, 0.0
for n, (h, t, p) in BONES.items():
    if p:
        ed[n].parent = ed[p]
bpy.ops.object.mode_set(mode="OBJECT")

# ---------- eigen gewichten: afstand tot botsegment, 2 dichtstbijzijnde ----------
def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length
for v in body.data.vertices:
    part = part_of.get(v.index)
    cands = allowed.get(part, [])
    ds = sorted(((seg_dist(v.co, BONES[bn][0], BONES[bn][1]), bn) for bn in cands))[:2]
    ws = [1.0 / (d + 0.02) ** 3 for d, _ in ds]
    tot = sum(ws)
    for (d, bn), w in zip(ds, ws):
        vg = body.vertex_groups.get(bn) or body.vertex_groups.new(name=bn)
        vg.add([v.index], w / tot, "REPLACE")
body.parent = arm
mod = body.modifiers.new("Armature", "ARMATURE")
mod.object = arm

# ---------- animaties ----------
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="POSE")
REST = {pb.name: pb.bone.matrix_local.to_3x3() for pb in arm.pose.bones}
AX = {"x": Vector((1, 0, 0)), "y": Vector((0, 1, 0)), "z": Vector((0, 0, 1))}

def set_pose(pose, hips_z=0.0, hips_y=0.0):
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.location = (0, 0, 0)
        pb.rotation_quaternion = Quaternion((1, 0, 0, 0))
    for name, rots in pose.items():
        q = Quaternion((1, 0, 0, 0))
        for axis, deg in rots.items():  # rotaties in armatuurruimte, om de as van het skelet
            q = Quaternion(AX[axis], math.radians(deg)) @ q
        R = REST[name].inverted() @ q.to_matrix() @ REST[name]
        arm.pose.bones[name].rotation_quaternion = R.to_quaternion()
    hips = arm.pose.bones["hips"]
    hips_rest = REST["hips"]
    # verplaatsing in armatuurruimte naar botruimte
    hips.location = hips_rest.inverted() @ Vector((0, hips_y, hips_z))

def key(frame):
    for pb in arm.pose.bones:
        pb.keyframe_insert("rotation_quaternion", frame=frame)
    arm.pose.bones["hips"].keyframe_insert("location", frame=frame)

def new_action(name):
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    arm.animation_data_create()
    arm.animation_data.action = act
    return act

def clamp0(x): return max(0.0, x)

def locomotion(name, frames, thigh, knee, swing, elbow, lean, bob, twist, air=0.0):
    new_action(name)
    for f in range(frames + 1):
        ph = 2 * math.pi * f / frames
        s, c = math.sin(ph), math.cos(ph)
        pose = {"chest": {"x": -lean, "z": twist * s}, "spine": {"x": -lean * 0.5}, "head": {"x": lean * 0.8}}
        for side, sgn in (("L", 1), ("R", -1)):
            sp, cp = sgn * s, sgn * c
            thigh_a = thigh * sp
            shin_a = -knee * clamp0(cp - 0.0) ** 1.4 - 6.0
            pose[f"thigh.{side}"] = {"x": thigh_a}
            pose[f"shin.{side}"] = {"x": shin_a}
            pose[f"foot.{side}"] = {"x": -(thigh_a + shin_a) * 0.7 + (6 if sp < 0 else 0)}
            pose[f"upper_arm.{side}"] = {"x": -swing * sp, "y": 4 * sgn}
            pose[f"forearm.{side}"] = {"x": elbow + 18 * clamp0(-sp)}
        hz = -bob * abs(c) + air * (0.5 - 0.5 * math.cos(2 * ph))
        set_pose(pose, hips_z=hz, hips_y=0.0)
        key(f)

locomotion("walk-loop", 24, thigh=28, knee=38, swing=22, elbow=14, lean=3, bob=0.03, twist=4)
locomotion("run-loop", 15, thigh=52, knee=88, swing=52, elbow=85, lean=12, bob=0.05, twist=8, air=0.08)

# idle
new_action("idle-loop")
for f in range(0, 73):
    ph = 2 * math.pi * f / 72
    br = math.sin(ph)
    pose = {"chest": {"x": 1.5 * br}, "spine": {"x": -0.6 * br}, "head": {"x": -1.0 * br, "z": 3 * math.sin(ph * 0.5)},
            "upper_arm.L": {"x": 1.5 * br, "y": 3}, "upper_arm.R": {"x": 1.5 * br, "y": -3},
            "forearm.L": {"x": 8}, "forearm.R": {"x": 8}}
    set_pose(pose, hips_z=0.004 * br)
    key(f)

# springen: inzakken -> afzet -> in de lucht
new_action("jump")
def jp(frame, pose, hz=0.0):
    set_pose(pose, hips_z=hz)
    key(frame)
crouch = {"thigh.L": {"x": 40}, "thigh.R": {"x": 40}, "shin.L": {"x": -70}, "shin.R": {"x": -70}, "foot.L": {"x": 25}, "foot.R": {"x": 25},
          "chest": {"x": -14}, "upper_arm.L": {"x": -35}, "upper_arm.R": {"x": -35}, "forearm.L": {"x": 20}, "forearm.R": {"x": 20}}
push = {"thigh.L": {"x": -8}, "thigh.R": {"x": -8}, "shin.L": {"x": -4}, "shin.R": {"x": -4}, "foot.L": {"x": 30}, "foot.R": {"x": 30},
        "chest": {"x": 4}, "upper_arm.L": {"x": 70}, "upper_arm.R": {"x": 70}, "forearm.L": {"x": 25}, "forearm.R": {"x": 25}}
air = {"thigh.L": {"x": 32}, "thigh.R": {"x": -6}, "shin.L": {"x": -50}, "shin.R": {"x": -26}, "foot.L": {"x": 10}, "foot.R": {"x": 15},
       "chest": {"x": -3}, "upper_arm.L": {"x": 50}, "upper_arm.R": {"x": 38}, "forearm.L": {"x": 30}, "forearm.R": {"x": 30}}
jp(0, {}, 0)
jp(5, crouch, -0.16)
jp(9, push, 0.02)
jp(14, air, 0.05)

# vallen (lus)
new_action("fall-loop")
for f in range(0, 25):
    ph = 2 * math.pi * f / 24
    a = math.sin(ph)
    pose = {"thigh.L": {"x": 22 + 4 * a}, "thigh.R": {"x": -8 - 4 * a}, "shin.L": {"x": -40}, "shin.R": {"x": -30},
            "foot.L": {"x": 10}, "foot.R": {"x": 12},
            "upper_arm.L": {"x": 55 + 8 * a, "y": 25}, "upper_arm.R": {"x": 55 - 8 * a, "y": -25},
            "forearm.L": {"x": 25}, "forearm.R": {"x": 25}, "chest": {"x": -3}}
    set_pose(pose, hips_z=0.02)
    key(f)

# landen
new_action("land")
jp(0, air, 0.05)
jp(4, crouch, -0.18)
jp(14, {}, 0.0)

bpy.ops.object.mode_set(mode="OBJECT")
arm.animation_data.action = bpy.data.actions["idle-loop"]
for o in bpy.context.scene.objects:
    o.select_set(True)
try:
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB", export_animations=True, export_animation_mode="ACTIONS",
                              export_force_sampling=True, export_apply=False)
except TypeError:
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB", export_animations=True, export_force_sampling=True)
print("CHAR_OK", out_path, "tris~", sum(len(p.vertices) - 2 for p in body.data.polygons))
