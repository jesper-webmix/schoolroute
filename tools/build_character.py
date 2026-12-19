# Bouwt het basiskarakter (mens) met skelet en animaties. Eigen werk, geen licentie.
# Gebruik: blender -b -P tools/build_character.py -- <uitvoer.glb>
import bpy, bmesh, math, sys
from mathutils import Vector, Quaternion, Matrix

out_path = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 24

# ---------- materialen ----------
def material(name, rgb, rough=0.85, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m

MATS = {
    "skin": material("skin", (0.62, 0.40, 0.28), 0.6),
    "tunic": material("tunic", (0.16, 0.20, 0.12)),
    "trousers": material("trousers", (0.10, 0.08, 0.07)),
    "boots": material("boots", (0.07, 0.045, 0.03)),
    "leather": material("leather", (0.18, 0.10, 0.05)),
    "hair": material("hair", (0.06, 0.04, 0.03)),
    "eye": material("eye", (0.02, 0.02, 0.02), 0.3),
    "sclera": material("sclera", (0.8, 0.78, 0.72), 0.4),
    "lips": material("lips", (0.45, 0.25, 0.22), 0.5),
    "metal": material("metal", (0.45, 0.46, 0.48), 0.38, 1.0),
}

PARTS = []  # (naam, object, toegestane botten, materiaal)

def _new_obj(name, bm, mat, bones):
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

def cone(name, p0, p1, r0, r1, mat, bones, segs=12, squash=1.0):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    bm = bmesh.new()
    q = Vector((0, 0, 1)).rotation_difference(d)
    m = Matrix.Translation((p0 + p1) / 2) @ q.to_matrix().to_4x4()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r0, radius2=r1, depth=d.length, matrix=m)
    return _new_obj(name, bm, mat, bones)

def ball(name, c, r, mat, bones, scale=(1, 1, 1), segs=14):
    bm = bmesh.new()
    m = Matrix.Translation(c) @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1))
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=max(segs // 2, 5), radius=r, matrix=m)
    return _new_obj(name, bm, mat, bones)

def resample(rings, sub):
    """Catmull-Rom over (middelpunt, rx, ry): meer ringen, gladdere vorm."""
    n = len(rings)
    out = []
    for i in range(n - 1):
        p0, p1, p2, p3 = rings[max(i - 1, 0)], rings[i], rings[i + 1], rings[min(i + 2, n - 1)]
        for k in range(sub):
            t = k / sub
            def cr(a, b, c, d):
                return 0.5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (-a + 3 * b - 3 * c + d) * t ** 3)
            c = Vector(tuple(cr(p0[0][j], p1[0][j], p2[0][j], p3[0][j]) for j in range(3)))
            out.append((c, cr(p0[1], p1[1], p2[1], p3[1]), cr(p0[2], p1[2], p2[2], p3[2])))
    out.append(rings[-1])
    return out

def loft(name, rings, mat, bones, segs=20, caps=True, sub=3):
    rings = resample([(Vector(c), rx, ry) for c, rx, ry in rings], sub) if sub > 1 else [(Vector(c), rx, ry) for c, rx, ry in rings]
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
    return _new_obj(name, bm, mat, bones)

for s, sx in (("L", 1), ("R", -1)):
    X = 0.22 * sx; Xl = 0.095 * sx
    arm = [((X * 0.98, 0, 1.45), .058, .058), ((X, 0, 1.40), .066, .064), ((X, 0, 1.30), .057, .056), ((X, 0, 1.20), .049, .049),
           ((X, 0, 1.14), .046, .047), ((X, 0, 1.04), .046, .044), ((X, 0, 0.92), .039, .038), ((X, 0, 0.865), .035, .034)]
    loft("arm_" + s, arm, "tunic", [f"upper_arm.{s}", "chest", f"forearm.{s}", f"hand.{s}"], segs=16)
    bracer = [((X, 0, 1.00), .048, .047), ((X, 0, 0.94), .047, .046), ((X, 0, 0.885), .043, .042)]
    loft("bracer_" + s, bracer, "leather", [f"forearm.{s}", f"hand.{s}", f"upper_arm.{s}"], segs=16, sub=2)
    # hand: handpalm + vingers + duim
    hb = [f"hand.{s}", f"forearm.{s}"]
    ball("palm_" + s, (X, 0.0, 0.815), 0.04, "skin", hb, (1.0, 0.55, 1.35), segs=12)
    for i in range(4):
        fx = X + sx * (-0.022 + i * 0.0145)
        ln = 0.052 - abs(i - 1.5) * 0.004
        cone(f"finger{i}_{s}", (fx, 0.0, 0.79), (fx, 0.012, 0.79 - ln), 0.0095, 0.0068, "skin", hb, segs=6)
    cone("thumb_" + s, (X - sx * 0.032, 0.012, 0.83), (X - sx * 0.05, 0.038, 0.792), 0.0105, 0.0075, "skin", hb, segs=6)
    thigh = [((Xl, 0, 1.03), .102, .108), ((Xl, 0, 0.92), .100, .102), ((Xl, 0, 0.78), .088, .090), ((Xl, 0, 0.64), .077, .078), ((Xl, 0, 0.54), .069, .069), ((Xl, 0, 0.49), .067, .067)]
    loft("thigh_" + s, thigh, "trousers", [f"thigh.{s}", "hips", f"shin.{s}"], segs=18)
    shin = [((Xl, 0, 0.55), .069, .069), ((Xl, 0, 0.45), .066, .069), ((Xl, 0, 0.36), .062, .066), ((Xl, 0, 0.27), .052, .058), ((Xl, 0, 0.17), .048, .052), ((Xl, 0, 0.10), .053, .056), ((Xl, 0, 0.055), .052, .054)]
    loft("shin_" + s, shin, "boots", [f"shin.{s}", f"thigh.{s}", f"foot.{s}"], segs=18)
    cuff = [((Xl, 0, 0.36), .071, .075), ((Xl, 0, 0.32), .069, .073), ((Xl, 0, 0.285), .060, .064)]
    loft("bootcuff_" + s, cuff, "leather", [f"shin.{s}", f"thigh.{s}", f"foot.{s}"], segs=18, sub=2)
    cone("foot_" + s, (Xl, -0.045, 0.048), (Xl, 0.20, 0.036), 0.058, 0.044, "boots", [f"foot.{s}", f"shin.{s}"], segs=12)
    ball("toe_" + s, (Xl, 0.20, 0.038), 0.044, "boots", [f"foot.{s}"], (0.95, 1.0, 0.8), segs=10)
    # oor
    ball("ear_" + s, (0.094 * sx, -0.005, 1.69), 0.021, "skin", ["head"], (0.4, 0.9, 1.25), segs=8)
    ball("brow_" + s, (0.037 * sx, 0.094, 1.737), 0.013, "hair", ["head"], (2.2, 0.6, 0.55), segs=8)
    ball("sclera_" + s, (0.037 * sx, 0.089, 1.708), 0.0165, "sclera", ["head"], (1.0, 0.55, 0.8), segs=8)
    ball("iris_" + s, (0.037 * sx, 0.097, 1.708), 0.0095, "eye", ["head"], (1.0, 0.45, 1.0), segs=8)

torso = [((0, 0, 0.93), .176, .124), ((0, 0, 0.99), .170, .119), ((0, 0, 1.05), .156, .108), ((0, 0, 1.16), .148, .100), ((0, 0, 1.27), .164, .108),
         ((0, 0, 1.37), .185, .114), ((0, 0, 1.43), .205, .106), ((0, 0, 1.48), .150, .088), ((0, 0, 1.52), .070, .062), ((0, 0, 1.56), .052, .052), ((0, 0, 1.61), .050, .050)]
loft("torso", torso, "tunic", ["hips", "spine", "chest", "neck", "head", "upper_arm.L", "upper_arm.R"], segs=24)
vest = [((0, 0, 1.075), .168, .122), ((0, 0, 1.16), .160, .112), ((0, 0, 1.27), .176, .120), ((0, 0, 1.37), .197, .126), ((0, 0, 1.43), .214, .116), ((0, 0, 1.46), .185, .104)]
loft("vest", vest, "leather", ["hips", "spine", "chest", "neck", "upper_arm.L", "upper_arm.R"], segs=24, sub=3)
loft("collar", [((0, 0, 1.50), .064, .062), ((0, 0, 1.545), .060, .058), ((0, 0, 1.58), .056, .055)], "tunic", ["neck", "chest", "head"], segs=16, caps=False, sub=2)
loft("pelvis", [((0, 0, 0.86), .150, .104), ((0, 0, 0.95), .160, .112), ((0, 0, 1.04), .150, .104)], "trousers", ["hips", "spine", "thigh.L", "thigh.R"], segs=20)
loft("belt", [((0, 0, 1.015), .174, .124), ((0, 0, 1.075), .168, .117)], "leather", ["hips", "spine"], segs=24, caps=False, sub=1)
ball("buckle", (0, 0.122, 1.045), 0.02, "metal", ["hips", "spine"], (1.2, 0.35, 1.0), segs=8)
ball("pouch", (0.15, 0.07, 1.0), 0.05, "leather", ["hips", "thigh.L", "spine"], (1.0, 0.65, 1.1), segs=10)
# zwaard op de rechterheup
cone("scabbard", (-0.175, 0.03, 1.04), (-0.215, -0.12, 0.42), 0.026, 0.018, "leather", ["hips", "thigh.R"], segs=8)
cone("grip", (-0.172, 0.034, 1.06), (-0.168, 0.044, 1.17), 0.013, 0.012, "boots", ["hips", "spine"], segs=8)
ball("guard", (-0.172, 0.034, 1.062), 0.02, "metal", ["hips", "spine"], (2.6, 0.5, 0.45), segs=8)
ball("pommel", (-0.168, 0.044, 1.18), 0.017, "metal", ["hips", "spine"], segs=8)
loft("neck", [((0, 0, 1.50), .056, .056), ((0, 0, 1.62), .050, .050)], "skin", ["neck", "head", "chest"], segs=14, sub=2)
ball("head", (0, 0, 1.69), 0.105, "skin", ["head", "neck"], (0.92, 1.0, 1.12), segs=22)
ball("jaw", (0, 0.032, 1.642), 0.068, "skin", ["head", "neck"], (0.92, 0.95, 0.95), segs=16)
ball("nose", (0, 0.104, 1.674), 0.021, "skin", ["head"], (0.75, 1.35, 1.1), segs=8)
ball("lips", (0, 0.1, 1.642), 0.02, "lips", ["head"], (1.9, 0.32, 0.35), segs=8)
ball("hair", (0, -0.022, 1.722), 0.112, "hair", ["head"], (0.97, 1.03, 1.0), segs=18)
ball("hair_back", (0, -0.075, 1.65), 0.078, "hair", ["head", "neck"], (0.9, 0.85, 1.5), segs=12)
ball("fringe", (0, 0.062, 1.772), 0.05, "hair", ["head"], (1.7, 0.7, 0.55), segs=10)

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
