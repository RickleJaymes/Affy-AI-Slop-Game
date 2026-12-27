"""Street and house props modelled with Blender: pump, hydrant, dumpster, sofa. Everything here is made by this script,
nothing comes from outside. Sizes are those of the sculpts they replace, so what one bumps into stays the same.
Needs the Blender module (pip install bpy).
Usage:  python tools/art/blender/props.py [name ...]   then   godot --headless --path . --script tools/bake_glb.gd
Coordinates below are the game's: x right, y up, z towards the viewer. Vertex colour = paint (alpha = metal), first UV =
occlusion and roughness, second UV = light and whether the prop's tint applies, see prop.gdshader."""
import pathlib
import random
import sys
from math import cos, pi, radians, sin

import bpy  # first: it brings the others along
import bmesh
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

HERE = pathlib.Path(__file__).resolve().parent
RUBBER, GLASS, WOOD = (.035, .035, .036), (.018, .022, .026), (.23, .12, .055)
STEEL, DARK, PALE = (.30, .305, .31), (.06, .062, .066), (.56, .55, .51)
parts = []


def look(paint, metal=0.0, rough=0.6, tint=0, light=0.0):
    return dict(paint=paint, metal=metal, rough=rough, tint=tint, light=light)


def add(bm, kind, bevel=0.0, segments=2, move=None, turn=(0, 0, 0), sharp=40):
    """Turns a bmesh in game coordinates into a finished part."""
    if bevel:
        edges = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > radians(30)]
        bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=segments, profile=0.6, affect="EDGES", clamp_overlap=True)
    m = Matrix.Translation(move or (0, 0, 0)) @ Matrix.Rotation(turn[1], 4, "Y") @ Matrix.Rotation(turn[0], 4, "X") @ Matrix.Rotation(turn[2], 4, "Z")
    bm.transform(m)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = True
    for e in bm.edges:
        e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0) < radians(sharp)
    parts.append((bm, kind))


def box(size, at, kind, bevel=0.006, turn=(0, 0, 0), segments=1):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bm.transform(Matrix.Diagonal((*size, 1)))
    add(bm, kind, bevel, segments, at, turn)


def lathe(profile, at, kind, sides=16, axis="y", turn=0.0):
    """Spins (radius, height) pairs; closed where the radius is zero."""
    bm = bmesh.new()
    rings = [[bm.verts.new((r * cos(turn + 2 * pi * i / sides), h, r * sin(turn + 2 * pi * i / sides))) for i in range(sides)] if r > 1e-6 else [bm.verts.new((0, h, 0))] for r, h in profile]
    for a, b in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            q = [a[i % len(a)], a[j % len(a)], b[j % len(b)], b[i % len(b)]]
            q = [v for n, v in enumerate(q) if v not in q[:n]]
            if len(q) > 2:
                bm.faces.new(q)
    add(bm, kind, 0, 2, at, {"y": (0, 0, 0), "x": (0, 0, -pi / 2), "-x": (0, 0, pi / 2), "z": (pi / 2, 0, 0), "-z": (-pi / 2, 0, 0)}[axis])


def tube(points, radius, kind, sides=8):
    pts = [Vector(p) for p in points]
    for _ in range(2):                                          # rounds the corners
        pts = [pts[0]] + [q for a, b in zip(pts, pts[1:]) for q in (a.lerp(b, 0.25), a.lerp(b, 0.75))] + [pts[-1]]
    bm = bmesh.new()
    rings, side = [], Vector((0.3, 0.2, 1))
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        x = (side - d * side.dot(d)).normalized()
        side = x
        y = d.cross(x)
        rings.append([bm.verts.new(p + (x * cos(2 * pi * k / sides) + y * sin(2 * pi * k / sides)) * radius) for k in range(sides)])
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
    bm.faces.new(rings[0])
    bm.faces.new(rings[-1])
    add(bm, kind)


def prism(outline, depth, at, kind, bevel=0.0, axis="x"):
    """An outline in (z, y) pushed out along x, or in (x, y) along z."""
    bm = bmesh.new()
    put = (lambda p, s: (s, p[1], p[0])) if axis == "x" else (lambda p, s: (p[0], p[1], s))
    a, b = ([bm.verts.new(put(p, s * depth / 2)) for p in outline] for s in (-1, 1))
    bm.faces.new(a)
    bm.faces.new(b)
    for i in range(len(outline)):
        j = (i + 1) % len(outline)
        bm.faces.new((a[i], a[j], b[j], b[i]))
    add(bm, kind, bevel, 2, at)


def cushion(size, at, kind, turn=(0, 0, 0), puff=0.4, seed=0, cuts=6, sag=0.0, rough=0.006):
    """A stuffed block: rounded, pushed in where people sat, with folds running from the corners."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2.0)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cuts, use_grid_fill=True)
    half = Vector(size) / 2
    thin = min(half)
    for v in bm.verts:
        c = v.co.copy()
        inner = Vector([max(-(h - thin * 0.62), min(h - thin * 0.62, q * h)) for q, h in zip(c, half)])
        d = Vector([q * h for q, h in zip(c, half)]) - inner
        p = inner + (d.normalized() * thin * 0.62 if d.length > 1e-6 else d)
        k = min(range(3), key=lambda i: half[i])                  # bulges across its thin side
        o = [i for i in range(3) if i != k]
        dome = (1 - c[o[0]] ** 2) * (1 - c[o[1]] ** 2)
        p[k] *= 1 + puff * dome
        if sag and p[k] > 0:
            p[k] -= sag * dome ** 0.7
        n = noise.noise(p * 7 + Vector((seed, 0, 0))) + 0.6 * noise.noise(Vector((p.x * 24, p.y * 9, p.z * 24)) + Vector((0, seed, 0)))
        v.co = p + d.normalized() * n * rough * (1.4 if d.length > 1e-6 else 0)
    add(bm, kind, 0, 2, at, turn, 80)


# ---------------------------------------------------------------- the props

def gas_pump():
    paint, frame, pale = look((.45, .45, .44), .2, .5, 1), look(STEEL, .55, .5), look(PALE, .05, .55)
    dark, glass, rubber = look(DARK, .1, .6), look(GLASS, .1, .2), look(RUBBER, 0, .75)
    box((.84, .15, .64), (0, .075, 0), look((.33, .325, .31), 0, .92), .02)
    for sx in (-1, 1):
        box((.05, 1.30, .46), (sx * .305, .80, 0), frame, .012)
    box((.56, 1.26, .42), (0, .79, 0), paint, .012)
    box((.62, .035, .47), (0, 1.445, 0), frame, .006)
    for s in (-1, 1):                                             # front and back are the same
        z = lambda d: s * (.21 + d)
        box((.50, .60, .016), (0, .49, z(.008)), paint, .008)       # service door, seams all round
        box((.50, .20, .014), (0, .92, z(.006)), pale, .006)
        for i in range(3):
            box((.13, .13, .022), (-.165 + .165 * i, .92, z(.011)), look((.5, .12, .06) if i == 1 else (.42, .41, .37), 0, .5), .008)
            box((.09, .02, .03), (-.165 + .165 * i, .90, z(.013)), dark, .003)
        box((.50, .34, .02), (0, 1.22, z(.006)), frame, .008)       # counter behind glass
        box((.44, .28, .02), (0, 1.22, z(.010)), dark, .004)
        for row, y in enumerate((1.29, 1.21)):
            for i in range(5):
                box((.05, .058, .008), (-.13 + .06 * i, y, z(.021)), look((.50, .49, .45) if i < 3 else (.44, .43, .40), 0, .7), .002)
        box((.42, .035, .008), (0, 1.12, z(.021)), look((.42, .41, .38), 0, .7), .002)
        for i in range(7):
            box((.42, .008, .012), (0, .28 + .026 * i, z(.018)), dark, 0)        # louvres
        lathe([(0, 0), (.016, 0), (.016, .012), (0, .012)], (.19, .66, z(.016)), frame, 10, "z" if s > 0 else "-z")
        for x in (-.225, .225):
            for y in (.22, .76):
                lathe([(0, .006), (.007, .005), (.009, 0)], (x, y, z(.016)), frame, 6, "z" if s > 0 else "-z")
    for sx in (-1, 1):
        for sz in (-1, 1):
            box((.04, .16, .05), (sx * .27, 1.53, sz * .10), frame, .006)
    box((.72, .27, .40), (0, 1.722, 0), paint, .03, segments=3)
    for s in (-1, 1):
        box((.62, .18, .012), (0, 1.722, s * .203), pale, .005)
        box((.50, .05, .008), (0, 1.75, s * .211), look((.42, .10, .05), 0, .6), .002)
        box((.34, .025, .008), (0, 1.69, s * .211), dark, .002)
    box((.74, .02, .42), (0, 1.600, 0), frame, .005)
    for s in (-1, 1):                                             # nozzle in its cradle and the hose
        box((.05, .22, .14), (s * .345, 1.02, 0), dark, .01)
        box((.022, .10, .05), (s * .375, 1.05, .01), frame, .006)
        box((.034, .15, .034), (s * .383, 1.05, -.03), rubber, .01, (.35, 0, 0))
        tube([(s * .383, 1.12, -.05), (s * .383, 1.15, -.10), (s * .383, 1.07, -.165)], .011, frame, 8)
        tube([(s * .383, .99, -.01), (s * .388, .80, .03), (s * .39, .42, .10), (s * .388, .26, .19), (s * .38, .42, .245), (s * .345, .90, .19), (s * .32, 1.32, .16)], .016, rubber, 8)
        lathe([(0, 0), (.026, 0), (.026, .02), (0, .02)], (s * .322, 1.33, .16), frame, 10, "x" if s > 0 else "-x")
    return (.42, 1.86, .32), 2.0


def hydrant():
    paint, iron = look((.31, .052, .032), .35, .65), look((.27, .046, .03), .4, .65)
    cap = look((.42, .40, .34), .2, .55)
    lathe([(0, 0), (.158, 0), (.16, .012), (.16, .034), (.152, .044), (.115, .048), (.108, .07), (.104, .10), (.101, .36), (.104, .395), (.112, .41), (.112, .47), (.104, .485),
           (.102, .535), (.108, .55), (.138, .556), (.140, .572), (.138, .586)], (0, 0, 0), paint, 18)
    lathe([(.138, .588), (.140, .592), (.140, .610), (.132, .618), (.121, .622), (.118, .65), (.105, .685), (.08, .715), (.05, .733), (.034, .738), (.032, .748), (0, .748)], (0, 0, 0), paint, 18)
    lathe([(.03, 0), (.028, .042), (.02, .047), (0, .047)], (0, .743, 0), iron, 5)
    for i in range(8):                                            # bolts in both flanges, ribs on the dome
        a = 2 * pi * (i + .5) / 8
        for r, y in ((.137, .044), (.124, .618)):
            lathe([(.011, 0), (.011, .010), (.007, .013), (0, .013)], (cos(a) * r * .95, y - .004, sin(a) * r * .95), iron, 6)
        if i % 2 == 0:
            tube([(cos(a) * .115, .645, sin(a) * .115), (cos(a) * .098, .694, sin(a) * .098), (cos(a) * .05, .734, sin(a) * .05)], .008, paint, 6)
    for axis, at, r, l in (("x", (.09, .45, 0), .046, .062), ("-x", (-.09, .45, 0), .046, .062), ("-z", (0, .435, -.09), .062, .064)):
        lathe([(r * .86, 0), (r * .86, l * .28), (r * 1.12, l * .32), (r * 1.12, l * .52), (r * .98, l * .56)], at, paint, 14, axis)
        lathe([(r * 1.02, l * .56), (r * 1.02, l * .95), (r * .93, l * 1.08), (r * .32, l * 1.12)], at, cap, 14, axis)
        lathe([(r * .34, l * 1.12), (r * .32, l * 1.55), (0, l * 1.57)], at, cap, 5, axis)
        for i in range(6):
            a = 2 * pi * i / 6
            d = Vector((0, cos(a), sin(a))) if "x" in axis else Vector((cos(a), sin(a), 0))
            o = {"x": Vector((1, 0, 0)), "-x": Vector((-1, 0, 0)), "-z": Vector((0, 0, -1))}[axis]
            c = Vector(at) + d * r * 1.03 + o * l * .76
            box((.012, .012, .012), c, cap, .003)
    links = [(.13, .41, .03), (.12, .35, .07), (.095, .31, .09), (.07, .34, .095), (.05, .40, .10)]     # the chain that keeps the cap
    tube(links, .005, iron, 5)
    return (.19, .79, .2), 2.2


def dumpster():
    paint, black, iron = look((.42, .42, .42), .3, .6, 1), look((.055, .056, .058), 0, .75), look((.30, .30, .30), .4, .6, 1)
    # Tapered bin: front lower than the back
    side = [(-.60, .22), (.60, .22), (.655, 1.27), (-.655, 1.06)]
    prism(side, 1.90, (0, 0, 0), paint, .012)
    prism([(-.60, 1.07), (.60, 1.262), (.60, 1.255), (-.60, 1.0)], 1.80, (0, .004, 0), look(DARK, 0, .95))
    front, back = (lambda y: -.60 - .055 * (y - .22) / .84), (lambda y: .60 + .055 * (y - .22) / 1.05)
    for i in range(7):                                            # pressed ribs
        x = -.80 + .2667 * i
        for f, top in ((front, .98), (back, 1.18)):
            s = -1 if f is front else 1
            prism([(f(.28) - s * .01, .28), (f(.32) + s * .028, .32), (f(top - .04) + s * .028, top - .04), (f(top) - s * .01, top)], .10, (x, 0, 0), paint, .008)
    for s in (-1, 1):
        for z in (-.36, 0, .36):
            prism([(z - .05, .28), (z + .05, .28), (z + .05, 1.0), (z - .05, 1.0)], .05, (s * .955, 0, 0), paint, .012)
        prism([(-.42, .66), (.42, .66), (.42, .70), (-.42, .70)], .10, (s * .995, 0, 0), iron, .006)      # pockets for the truck's fork
        prism([(-.42, .82), (.42, .82), (.42, .86), (-.42, .86)], .10, (s * .995, 0, 0), iron, .006)
        prism([(-.42, .68), (.42, .68), (.42, .84), (-.42, .84)], .014, (s * 1.042, 0, 0), iron, .004)
    for s in (-1, 1):
        tube([(s * .955, 1.055, -.668), (s * .955, 1.268, .668)], .024, iron, 8)
    tube([(-.965, 1.056, -.668), (.965, 1.056, -.668)], .024, iron, 8)
    tube([(-.965, 1.268, .668), (.965, 1.268, .668)], .024, iron, 8)
    slope = -.159
    for s, up in ((-1, 0.0), (1, .055)):                          # two lids, one no longer shuts
        turn = slope + up
        hinge = Vector((s * .478, 1.295, .665))
        r = Matrix.Rotation(turn, 4, "X")
        at = lambda x, y, z: hinge + r @ Vector((x, y, z))
        box((.94, .02, 1.36), at(0, .0, -.68), black, .008, (turn, 0, 0))
        for i in range(5):
            box((.07, .018, 1.22), at(-.36 + .18 * i, .014, -.68), black, .008, (turn, 0, 0))
        box((.94, .05, .02), at(0, -.02, -1.355), black, .006, (turn, 0, 0))
        tube([at(-.12, .0, -1.36), at(-.12, .012, -1.392), at(.12, .012, -1.392), at(.12, .0, -1.36)], .009, black, 6)
    tube([(-.95, 1.295, .672), (.95, 1.295, .672)], .014, iron, 8)
    for sx in (-1, 1):
        for sz in (-1, 1):                                        # castors
            lathe([(0, -.022), (.07, -.022), (.085, -.016), (.085, .016), (.07, .022), (0, .022)], (sx * .75, .086, sz * .47), look(RUBBER, 0, .8), 16, "x")
            for q in (-1, 1):
                box((.008, .13, .06), (sx * .75 + q * .032, .135, sz * .47), iron, .002)
            box((.12, .012, .12), (sx * .75, .206, sz * .47), iron, .003)
    return (1.05, 1.345, .70), 1.6


def sofa():
    cloth, light, seam = look((.47, .47, .47), 0, .95, 1), look((.56, .56, .56), 0, .95, 1), look((.36, .36, .36), 0, .95, 1)
    box((1.90, .20, .80), (0, .22, .01), cloth, .025, segments=3)
    tube([(-.93, .125, -.395), (.93, .125, -.395)], .008, seam, 6)
    cushion((1.86, .56, .22), (0, .60, .315), cloth, (.12, 0, 0), .06, 3, 8, rough=.005)
    for s in (-1, 1):
        box((.20, .42, .84), (s * .945, .335, 0), cloth, .03, segments=3)
        lathe([(0, -.43), (.10, -.43), (.118, -.415), (.121, -.36), (.119, -.1), (.122, .2), (.118, .415), (.10, .43), (0, .43)], (s * .95, .60, 0), cloth, 16, "z")
        for q in (-1, 1):
            tube([(s * .95 + .108 * cos(a), .60 + .108 * sin(a), q * .43) for a in [i * pi / 5 for i in range(11)]], .007, seam, 5)
        cushion((.835, .19, .74), (s * .42, .435, -.07), light, (0, 0, -.02 * (s > 0)), .18, 5 + s, 6, .035 if s < 0 else .02)
        cushion((.80, .42, .19), (s * .41, .695, .155), light, (.22 + .04 * s, 0, .03 * s), .32, 11 + s, 6, rough=.008)
        for z in (-.33, .33):
            lathe([(0, 0), (.02, 0), (.032, .10), (.032, .13)], (s * .85, .0, z), look(WOOD, 0, .6), 8)
    return (1.081, .885, .465), 1.3


def finish(name, fit, reach):
    """Joins the parts, shades them against one another, checks the size and writes the .glb."""
    whole = bmesh.new()
    whole.verts.layers.float_color.new("Col")
    for n in ("a", "b"):
        whole.verts.layers.float_vector.new(n)
    paint, extra = whole.verts.layers.float_color["Col"], [whole.verts.layers.float_vector[n] for n in ("a", "b")]      # handles last only until the next layer
    for bm, k in parts:
        first = len(whole.verts)
        verts = [whole.verts.new(v.co) for v in bm.verts]
        bm.verts.index_update()
        for v in verts:
            v[paint] = (*k["paint"], k["metal"])
            v[extra[0]] = (1, k["rough"], 0)
            v[extra[1]] = (k["light"], k["tint"], 0)
        for f in bm.faces:
            n = whole.faces.new([verts[v.index] for v in f.verts])
            n.smooth = True
        whole.edges.ensure_lookup_table()
        for e in bm.edges:
            q = whole.edges.get([verts[v.index] for v in e.verts])
            if q:
                q.smooth = e.smooth
    low, high = (Vector([f(v.co[i] for v in whole.verts) for i in range(3)]) for f in (min, max))
    size = high - low
    print("%s: x %.3f..%.3f y %.3f..%.3f z %.3f..%.3f, wanted %s" % (name, low.x, high.x, low.y, high.y, low.z, high.z, fit))
    for v in whole.verts:
        v.co = Vector((v.co.x * fit[0] * 2 / size.x, (v.co.y - low.y) * fit[1] / size.y, v.co.z * fit[2] * 2 / size.z))
    whole.normal_update()
    tree = BVHTree.FromBMesh(whole)
    dice = random.Random(5)
    rays = []
    while len(rays) < 90:
        d = Vector([dice.uniform(-1, 1) for _ in range(3)])
        if 0.05 < d.length < 1:
            rays.append(d.normalized())
    far = max(fit) * 0.35
    for v in whole.verts:
        n = v.normal
        open_, count = 0.0, 0
        for d in rays:
            if d.dot(n) < 0.12:
                continue
            count += 1
            hit = tree.ray_cast(v.co + n * 0.004, d, far)
            open_ += 1.0 if hit[0] is None else min(hit[3] / far, 1.0) ** 0.7
        dark = open_ / max(count, 1)
        dark *= 0.55 + 0.45 * min(1.0, v.co.y / 0.25)
        v[extra[0]] = (max(0.08, min(1.0, dark * 1.12)), v[extra[0]].y, 0)
    for n in ("UVMap", "UVMap2"):
        whole.loops.layers.uv.new(n)
    uv = [whole.loops.layers.uv[n] for n in ("UVMap", "UVMap2")]
    for f in whole.faces:
        for l in f.loops:
            l[uv[0]].uv = l.vert[extra[0]].xy
            l[uv[1]].uv = l.vert[extra[1]].xy
    for v in whole.verts:                                         # Blender's own axes
        v.co = Vector((v.co.x, -v.co.z, v.co.y))
    bmesh.ops.triangulate(whole, faces=whole.faces)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mesh = bpy.data.meshes.new(name)
    whole.to_mesh(mesh)
    for n in ("a", "b"):
        mesh.attributes.remove(mesh.attributes[n])
    mesh.color_attributes.active_color = mesh.color_attributes["Col"]
    mesh.materials.append(bpy.data.materials.new("prop"))          # without one the colours are left out
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(ob)
    bpy.ops.export_scene.gltf(filepath=str(HERE / (name + ".glb")), export_format="GLB", export_yup=True, export_normals=True, export_vertex_color="NAME", export_vertex_color_name="Col",
                              export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_materials="EXPORT", export_animations=False)
    print("%s: %d triangles" % (name, len(mesh.polygons)))


for prop in (gas_pump, hydrant, dumpster, sofa):
    if len(sys.argv) < 2 or prop.__name__ in sys.argv[1:]:
        parts.clear()
        finish(prop.__name__, *prop())
