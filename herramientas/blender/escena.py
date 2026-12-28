"""Luces, cámara y fotos: lo que comparten las figuras y la camioneta."""
import math

import bpy
from mathutils import Vector


def limpiar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    escena = bpy.context.scene
    escena.render.engine = "CYCLES"
    escena.cycles.samples = 48
    escena.cycles.use_denoising = True
    escena.render.film_transparent = True
    escena.view_settings.view_transform = "Standard"
    escena.render.image_settings.file_format = "PNG"
    escena.render.image_settings.color_mode = "RGBA"
    preferencias = bpy.context.preferences.addons["cycles"].preferences
    for tipo in ("OPTIX", "CUDA", "HIP", "ONEAPI", "METAL"):
        try:
            preferencias.compute_device_type = tipo
        except TypeError:
            continue
        preferencias.get_devices()
        if any(d.type == tipo for d in preferencias.devices):
            for d in preferencias.devices:
                d.use = d.type == tipo
            escena.cycles.device = "GPU"
            break
    return escena


def sol(hacia, fuerza, color=(1, 1, 1), difuso=20):
    luz = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
    luz.data.energy, luz.data.color, luz.data.angle = fuerza, color, math.radians(difuso)
    luz.rotation_euler = Vector(hacia).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(luz)
    return luz


def ambiente(color, fuerza):
    mundo = bpy.data.worlds.new("ambiente")
    mundo.use_nodes = True
    fondo = next(n for n in mundo.node_tree.nodes if n.type == "BACKGROUND")
    fondo.inputs[0].default_value, fondo.inputs[1].default_value = (*color, 1), fuerza
    bpy.context.scene.world = mundo


def camara(mira, elevacion, ancho, lado):
    """Cámara sin perspectiva: `ancho` metros entran en `lado` píxeles. Elevación 90 es desde arriba."""
    escena = bpy.context.scene
    camara_ = bpy.data.objects.new("camara", bpy.data.cameras.new("camara"))
    camara_.data.type, camara_.data.ortho_scale = "ORTHO", ancho
    a = math.radians(elevacion)
    camara_.location = Vector(mira) + Vector((0, -math.cos(a), math.sin(a))) * 20
    camara_.data.clip_end = 100
    camara_.rotation_euler = (math.pi / 2 - a, 0, 0)
    escena.collection.objects.link(camara_)
    escena.camera = camara_
    escena.render.resolution_x = escena.render.resolution_y = lado
    return camara_


def foto(archivo):
    bpy.context.scene.render.filepath = str(archivo)
    bpy.ops.render.render(write_still=True)
