"""Quick pictures of meshes with Cycles, for judging the work."""
import bpy
import numpy as np
from mathutils import Matrix, Vector


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def obj(name, verts, tris, color=(.7, .7, .7), smooth=True):
    m = bpy.data.meshes.new(name)
    m.from_pydata(np.asarray(verts).tolist(), [], np.asarray(tris).tolist())
    m.update()
    if smooth:
        m.polygons.foreach_set("use_smooth", np.ones(len(m.polygons), bool))
    o = bpy.data.objects.new(name, m)
    bpy.context.collection.objects.link(o)
    if color is not None:
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        b = mat.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*color[:3], 1)
        b.inputs["Roughness"].default_value = .7
        m.materials.append(mat)
    return o


def shoot(path, views, center, height, size=(420, 800), samples=12):
    """views: yaw degrees, 0 = from the front (the figure looks to -Z)."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples, sc.cycles.use_denoising = samples, True
    sc.cycles.max_bounces = 2
    sc.render.resolution_x, sc.render.resolution_y = size
    sc.view_settings.view_transform = "Standard"
    if sc.world is None:
        sc.world = bpy.data.worlds.new("w")
        sc.world.use_nodes = True
        sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.55, .57, .6, 1)
        sc.world.node_tree.nodes["Background"].inputs[1].default_value = .7
        l = bpy.data.lights.new("sun", "SUN")
        l.energy, l.angle = 2.6, .1
        lamp = bpy.data.objects.new("sun", l)
        sc.collection.objects.link(lamp)
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        sc.collection.objects.link(cam)
        sc.camera = cam
    cam, lamp = sc.camera, bpy.data.objects["sun"]
    cam.data.type, cam.data.ortho_scale = "ORTHO", height * max(1, size[0] / size[1])
    from PIL import Image
    ims = []
    for i, yaw in enumerate(views):
        a = np.radians(yaw)
        back = Vector((np.sin(a), 0, -np.cos(a)))
        right = Vector((0, 1, 0)).cross(back)
        m = Matrix((right, Vector((0, 1, 0)), back)).transposed().to_4x4()
        m.translation = Vector(center) + back * 4
        cam.matrix_world = m
        lamp.matrix_world = Matrix.Translation(Vector(center)) @ (Vector(back) * 1 + right * -.7 + Vector((0, .9, 0))).to_track_quat("Z", "Y").to_matrix().to_4x4()
        sc.render.filepath = f"/tmp/_look{i}.png"
        bpy.ops.render.render(write_still=True)
        ims.append(np.asarray(Image.open(sc.render.filepath).convert("RGB")))
    Image.fromarray(np.concatenate(ims, 1)).save(path)
