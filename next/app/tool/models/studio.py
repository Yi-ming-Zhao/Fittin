"""The studio: one set of soft boxes for every picture, cameras and render settings."""

import math
import os

import bpy
from mathutils import Matrix, Vector

U = 0.01


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def _gpu():
    """With FITTIN_GPU=1 the first card this process may see (CUDA_VISIBLE_DEVICES)."""
    if not os.environ.get("FITTIN_GPU"):
        return False
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type = "OPTIX"
    prefs.get_devices()
    for device in prefs.devices:
        device.use = device.type == "OPTIX"
    return any(device.use for device in prefs.devices)


def settings(samples=192, threads=4, noise=0.012, look="AgX - Medium High Contrast", exposure=0.0):
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    c = s.cycles
    c.device = "GPU" if _gpu() else "CPU"
    c.samples = samples
    c.use_adaptive_sampling = True
    c.adaptive_threshold = noise
    c.use_denoising = True
    c.denoiser = "OPENIMAGEDENOISE"
    c.denoising_use_gpu = c.device == "GPU"
    c.denoising_input_passes = "RGB_ALBEDO_NORMAL"
    c.max_bounces = 8
    c.glossy_bounces = 6
    c.diffuse_bounces = 3
    c.caustics_reflective = False
    c.caustics_refractive = False
    c.sample_clamp_indirect = 3.0
    c.sample_clamp_direct = 0.0
    c.filter_width = 1.3
    s.render.film_transparent = True
    s.render.threads_mode = "FIXED"
    s.render.threads = threads
    s.render.use_persistent_data = True
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA"
    s.render.image_settings.color_depth = "16"
    s.view_settings.view_transform = "AgX" if look.startswith("AgX") else "Standard"
    s.view_settings.look = look if look.startswith("AgX") else "None"
    s.view_settings.exposure = exposure


def _world(top=0.26, side=0.13, floor=0.04):
    """A grey room, light above and dark below: chrome needs something to mirror, and its edges
    then stand off from a black page and from a paper one."""
    world = bpy.data.worlds.new("room")
    bpy.context.scene.world = world
    world.use_nodes = True
    t = world.node_tree
    bg = t.nodes["Background"]
    coord = t.nodes.new("ShaderNodeTexCoord")
    sep = t.nodes.new("ShaderNodeSeparateXYZ")
    ramp = t.nodes.new("ShaderNodeValToRGB")
    rng = t.nodes.new("ShaderNodeMapRange")
    t.links.new(coord.outputs["Generated"], sep.inputs[0])
    t.links.new(sep.outputs[2], rng.inputs[0])
    rng.inputs[1].default_value, rng.inputs[2].default_value = -1.0, 1.0
    t.links.new(rng.outputs[0], ramp.inputs[0])
    e = ramp.color_ramp.elements
    e[0].position, e[1].position = 0.0, 1.0
    e[0].color = (floor, floor, floor * 1.02, 1)
    e[1].color = (top, top, top * 1.02, 1)
    m = ramp.color_ramp.elements.new(0.49)
    m.color = (floor * 0.8, floor * 0.8, floor * 0.82, 1)
    m = ramp.color_ramp.elements.new(0.56)
    m.color = (side, side, side * 1.02, 1)
    t.links.new(ramp.outputs[0], bg.inputs[0])
    bg.inputs[1].default_value = 1.0


def softbox(name, where, at, size, power, colour=(1, 1, 1), spread=math.pi):
    """`where` and `at` in mm; `size` (along the bar, across) in mm; power per area."""
    light = bpy.data.lights.new(name, "AREA")
    light.shape = "RECTANGLE"
    light.size, light.size_y = size[0] * U, size[1] * U
    light.energy = power * light.size * light.size_y
    light.color = colour
    light.spread = spread
    ob = bpy.data.objects.new(name, light)
    bpy.context.collection.objects.link(ob)
    a, b = Vector(where) * U, Vector(at) * U
    z = (a - b).normalized()  # an area light shines along its -Z
    x = Vector((1, 0, 0))
    x = (x - z * x.dot(z)).normalized() if abs(z.x) < 0.98 else Vector((0, 1, 0))
    y = z.cross(x)
    ob.matrix_world = Matrix.Translation(a) @ Matrix((x, y, z)).transposed().to_4x4()
    return ob


def lights(k=1.0):
    """Key from above and in front, long boxes along the bar for the lines in the chrome, one box
    from the sleeve's end for the faces, and a rim light behind for black parts."""
    _world()
    at = (0, 0, 0)
    softbox("key", (300, -1500, 1900), at, (2600, 900), 30 * k, (1.0, 0.985, 0.96))
    softbox("top", (-200, 500, 2100), at, (3600, 700), 21 * k)
    softbox("face", (2300, -900, 900), (0, 0, 50), (1100, 1500), 17 * k, (0.97, 0.985, 1.0))
    softbox("card", (1500, 2700, -900), (0, 0, 0), (1500, 900), 3.0 * k, (1.0, 0.97, 0.93))
    softbox("rim", (-500, 2100, 500), at, (3600, 520), 35 * k, (0.95, 0.975, 1.0))
    softbox("low", (400, -1900, -500), at, (3000, 260), 8 * k)


# ---- Cameras ----


def view_axes(azimuth, elevation):
    """Directions of the camera, of the picture's right and up. The azimuth is the angle between
    the view and the bar's axis: 90 looks at the bar from the front, 0 at the end of the sleeve."""
    a, e = math.radians(azimuth), math.radians(elevation)
    c = Vector((math.cos(a) * math.cos(e), -math.sin(a) * math.cos(e), math.sin(e)))
    r = Vector((math.sin(a), math.cos(a), 0))
    return c, r, c.cross(r)


def ortho(azimuth, elevation, width, height, scale, anchor, target=(0, 0, 0)):
    """An orthographic camera with `scale` pixels per mm that puts the point `target` (mm) on the
    pixel `anchor` (from the top left)."""
    s = bpy.context.scene
    c, r, u = view_axes(azimuth, elevation)
    cam = bpy.data.cameras.new("cam")
    cam.type = "ORTHO"
    cam.sensor_fit = "HORIZONTAL"
    cam.ortho_scale = width / scale * U
    cam.clip_end = 500
    ob = bpy.data.objects.new("cam", cam)
    bpy.context.collection.objects.link(ob)
    dx, dy = (width / 2 - anchor[0]) / scale * U, (anchor[1] - height / 2) / scale * U
    ob.matrix_world = (
        Matrix.Translation(Vector(target) * U + c * 60 + r * dx + u * dy)
        @ Matrix((r, u, c)).transposed().to_4x4()
    )
    s.camera = ob
    s.render.resolution_x, s.render.resolution_y = width, height
    s.render.resolution_percentage = 100
    return ob


def long_lens(azimuth, elevation, distance, focal, target, size, shift=(0, 0)):
    """A photographer's camera for the stills."""
    s = bpy.context.scene
    c, r, u = view_axes(azimuth, elevation)
    cam = bpy.data.cameras.new("cam")
    cam.lens = focal
    cam.sensor_width = 36
    cam.clip_end = 1000
    cam.shift_x, cam.shift_y = shift
    ob = bpy.data.objects.new("cam", cam)
    bpy.context.collection.objects.link(ob)
    ob.matrix_world = (
        Matrix.Translation(Vector(target) * U + c * distance * U)
        @ Matrix((r, u, c)).transposed().to_4x4()
    )
    s.camera = ob
    s.render.resolution_x, s.render.resolution_y = size
    s.render.resolution_percentage = 100
    return ob


def floor(z):
    """Nothing but the shadow on a floor at height z (mm)."""
    bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, z * U))
    plane = bpy.context.object
    plane.is_shadow_catcher = True
    # The floor takes the shadow only; it is not mirrored in the chrome and lights nothing.
    plane.visible_glossy = False
    plane.visible_diffuse = False
    return plane


def shoot(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
