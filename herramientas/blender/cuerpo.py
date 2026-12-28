"""Arma un zombi en Blender: esqueleto, contextura, ropa rota, piel y caminata.

Parte del cuerpo humano de Blender Studio (CC0). Mira hacia -Y, mide 1,69 m y tiene los pies en z = 0.
Los nombres terminan en .L para el lado +X y en .R para el -X.
"""
import math

import bpy
import numpy as np
from mathutils import Matrix, Vector, noise

HUESOS = {  # nombre: (padre, desde, hasta)
    "cadera": (None, (0, .02, .86), (0, .03, 1.0)),
    "panza": ("cadera", (0, .03, 1.0), (0, .04, 1.18)),
    "pecho": ("panza", (0, .04, 1.18), (0, .03, 1.40)),
    "cuello": ("pecho", (0, .03, 1.40), (0, -.02, 1.49)),
    "cabeza": ("cuello", (0, -.02, 1.49), (0, -.05, 1.69)),
    "brazo": ("pecho", (.18, .03, 1.32), (.285, .03, 1.07)),
    "antebrazo": ("brazo", (.285, .03, 1.07), (.375, -.03, .85)),
    "mano": ("antebrazo", (.375, -.03, .85), (.43, -.12, .70)),
    "muslo": ("cadera", (.09, .01, .86), (.145, .0, .49)),
    "pierna": ("muslo", (.145, .0, .49), (.185, .06, .09)),
    "pie": ("pierna", (.185, .06, .09), (.2, -.07, .02)),
}
DOBLES = ("brazo", "antebrazo", "mano", "muslo", "pierna", "pie")


def cargar_cuerpo(archivo, nivel):
    """El cuerpo con `nivel` subdivisiones ya aplicadas. Con más de una falla el cálculo del esqueleto."""
    with bpy.data.libraries.load(str(archivo)) as (_, pedido):
        pedido.objects = ["GEO-body_male_realistic"]
    cuerpo = pedido.objects[0]
    bpy.context.scene.collection.objects.link(cuerpo)
    cuerpo.location = (0, 0, 0)
    for m in cuerpo.modifiers:
        m.levels = m.render_levels = nivel
    malla = bpy.data.meshes.new_from_object(cuerpo.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    cuerpo.modifiers.clear()
    cuerpo.data = malla
    return cuerpo


def puntos(malla):
    datos = np.empty(len(malla.vertices) * 3, np.float32)
    malla.vertices.foreach_get("co", datos)
    return datos.reshape(-1, 3)


def mover(malla, nuevos):
    malla.vertices.foreach_set("co", nuevos.astype(np.float32).ravel())
    malla.update()


def anotar_reposo(malla):
    """Guarda dónde estaba cada punto antes de deformar y posar: las texturas se pegan a eso."""
    atributo = malla.attributes.new("reposo", "FLOAT_VECTOR", "POINT")
    atributo.data.foreach_set("vector", puntos(malla).ravel())


def esqueleto(cuerpo):
    datos = bpy.data.armatures.new("esqueleto")
    armazon = bpy.data.objects.new("esqueleto", datos)
    bpy.context.scene.collection.objects.link(armazon)
    bpy.context.view_layer.objects.active = armazon
    bpy.ops.object.mode_set(mode="EDIT")
    for nombre, (padre, desde, hasta) in HUESOS.items():
        for lado, signo in ((".L", 1), (".R", -1)) if nombre in DOBLES else (("", 1),):
            hueso = datos.edit_bones.new(nombre + lado)
            hueso.head, hueso.tail = [(p[0] * signo, p[1], p[2]) for p in (desde, hasta)]
            if padre:
                hueso.parent = datos.edit_bones[padre + (lado if padre in DOBLES else "")]
    bpy.ops.object.mode_set(mode="OBJECT")
    cuerpo.select_set(True)
    armazon.select_set(True)
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    return armazon


def pesos(cuerpo):
    """Cuánto sigue cada punto a cada hueso, como diccionario de vectores."""
    nombres = [g.name for g in cuerpo.vertex_groups]
    tabla = np.zeros((len(cuerpo.data.vertices), len(nombres)), np.float32)
    for v in cuerpo.data.vertices:
        for g in v.groups:
            tabla[v.index, g.group] = g.weight
    tabla /= np.maximum(tabla.sum(1, keepdims=True), 1e-6)
    return {n: tabla[:, i] for i, n in enumerate(nombres)}


def contextura(cuerpo, grosor, bultos=()):
    """`grosor`: cuánto se ensancha cada hueso. `bultos`: (centro, radio, empuje) que inflan hacia afuera."""
    p, nuevos, w = puntos(cuerpo.data), None, pesos(cuerpo)
    nuevos = p.copy()
    for nombre, peso in w.items():
        base, _, lado = nombre.partition(".")
        factor = grosor.get(base, 1.0)
        if factor == 1.0:
            continue
        _, a, b = HUESOS[base]
        signo = -1 if lado == "R" else 1
        a, b = np.array(a) * (signo, 1, 1), np.array(b) * (signo, 1, 1)
        eje = (b - a) / np.linalg.norm(b - a)
        lejos = p - a
        # Manos, pies y cabeza crecen parejo; el resto se ensancha sin alargarse
        radial = lejos if base in ("mano", "pie", "cabeza") else lejos - np.outer(lejos @ eje, eje)
        nuevos += radial * (peso * (factor - 1))[:, None]
    for centro, radio, empuje in bultos:
        lejos = nuevos - np.array(centro)
        d = np.linalg.norm(lejos * (1, 1, .9), axis=1)
        t = np.clip(1 - d / radio, 0, 1)
        caida = t * t * (3 - 2 * t)
        solo_tronco = 1 - sum(w[n + s] for n in ("brazo", "antebrazo", "mano") for s in (".L", ".R"))
        nuevos += lejos / np.maximum(d, .03)[:, None] * (caida * empuje * solo_tronco)[:, None]
    mover(cuerpo.data, nuevos)


def rugosidad(objeto, alto, escala, semilla=0):
    """Mueve cada punto hacia afuera con ruido: arrugas en la tela, bultos en la piel."""
    malla = objeto.data
    p = puntos(malla)
    normales = np.empty(len(p) * 3, np.float32)
    malla.vertices.foreach_get("normal", normales)
    ruido = np.array([noise.fractal(Vector(q) * escala + Vector((semilla, 0, 0)), 1.0, 2.0, 3) for q in p])
    mover(malla, p + normales.reshape(-1, 3) * (ruido * alto)[:, None])


def prenda(cuerpo, armazon, nombre, dentro, holgura, arruga, material, roto=.35, semilla=1, alisar=0):
    """Copia la parte del cuerpo donde `dentro(punto)` es positivo (metros hasta el borde) y la despega. `roto` deshilacha."""
    ropa = cuerpo.copy()
    ropa.data = cuerpo.data.copy()
    ropa.name = nombre
    bpy.context.scene.collection.objects.link(ropa)
    ropa.data.materials.clear()
    ropa.data.materials.append(material)
    reposo = np.empty(len(ropa.data.vertices) * 3, np.float32)
    ropa.data.attributes["reposo"].data.foreach_get("vector", reposo)
    reposo = reposo.reshape(-1, 3)
    malla = ropa.data
    corrida = Vector((semilla * 7.3, 0, 0))
    queda = np.array([dentro(q) + noise.fractal(Vector(q) * 14 + corrida, 1.0, 2.0, 3) * .06 * roto
                      - max(0, noise.noise(Vector(q) * 9 - corrida) - (1.0 - roto * .8)) for q in reposo]) > 0
    import bmesh
    b = bmesh.new()
    b.from_mesh(malla)
    b.verts.ensure_lookup_table()
    bmesh.ops.delete(b, geom=[v for v in b.verts if not queda[v.index]], context="VERTS")
    b.to_mesh(malla)
    b.free()
    p = puntos(malla)
    normales = np.empty(len(p) * 3, np.float32)
    malla.vertices.foreach_get("normal", normales)
    ruido = np.array([noise.fractal(Vector(q) * 8 + corrida, 1.0, 2.0, 3) for q in p])
    mover(malla, p + normales.reshape(-1, 3) * (holgura + np.abs(ruido) * arruga)[:, None])
    for poligono in malla.polygons:
        poligono.use_smooth = True
    if alisar:
        liso = ropa.modifiers.new("alisar", "SMOOTH")
        liso.factor, liso.iterations = .8, alisar
        ropa.modifiers.move(len(ropa.modifiers) - 1, 0)
    if not any(m.type == "ARMATURE" for m in ropa.modifiers):
        ropa.modifiers.new("esqueleto", "ARMATURE").object = armazon
    grueso = ropa.modifiers.new("grueso", "SOLIDIFY")
    grueso.thickness, grueso.offset = .006, 1
    return ropa


def remera(manga=1.13, bajo=.93, escote=.105):
    def dentro(q):
        x, y, z = abs(q[0]), q[1], q[2]
        cuello = math.dist((x, y, z), (0, -.01, 1.46)) - escote
        brazo = z - manga if x > .205 else 1
        return min(z - bajo, 1.42 - z, cuello, brazo)
    return dentro


def pantalon(bajo=.12, alto=.99):
    return lambda q: min(q[2] - bajo, alto - q[2], .27 - abs(q[0]) if q[2] > .68 else 1)


def zapatos(q):
    return .13 - q[2]


def pegar(objeto, armazon, hueso):
    """Hace que un objeto rígido siga a un hueso."""
    matriz = objeto.matrix_world.copy()
    objeto.parent, objeto.parent_type, objeto.parent_bone = armazon, "BONE", hueso
    bpy.context.view_layer.update()
    objeto.matrix_world = matriz


def bola(centro, radio, material, armazon, hueso, achatada=1.0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=radio, location=centro)
    objeto = bpy.context.object
    objeto.scale = (1, 1, achatada)
    bpy.ops.object.shade_smooth()
    objeto.data.materials.append(material)
    bpy.context.view_layer.update()
    pegar(objeto, armazon, hueso)
    return objeto


def girar(armazon, hueso, x=0.0, y=0.0, z=0.0):
    """Gira un hueso en grados sobre los ejes del cuerpo. x negativo lleva las piernas y los brazos hacia adelante."""
    pose = armazon.pose.bones[hueso]
    pose.rotation_mode = "QUATERNION"
    reposo = pose.bone.matrix_local.to_3x3()
    vuelta = Matrix.Rotation(math.radians(z), 3, "Z") @ Matrix.Rotation(math.radians(y), 3, "Y") @ Matrix.Rotation(math.radians(x), 3, "X")
    pose.rotation_quaternion = (reposo.inverted() @ vuelta @ reposo).to_quaternion()


def caminar(armazon, fase, e):
    """Un instante de la caminata (`fase` de 0 a 1). `e` es el estilo: ver ESTILO."""
    s = math.sin(fase * math.tau)
    c = math.cos(fase * math.tau)
    for lado, signo in ((".L", 1), (".R", -1)):
        paso = s * signo
        sube = max(0, c * signo)
        rengo = e["rengo"] if signo < 0 else 0
        girar(armazon, "muslo" + lado, x=-e["agachado"] - paso * e["paso"] * (1 - rengo * .5) - sube * e["rodilla"] * .45 * (1 - rengo),
              y=-e["abierto"] * signo)
        girar(armazon, "pierna" + lado, x=e["agachado"] * 1.7 + sube * e["rodilla"] * (1 - rengo) + max(0, -paso) * 8)
        girar(armazon, "pie" + lado, x=-e["agachado"] * .7 - paso * 10)
        frente, costado = e["brazos"] if signo > 0 else e.get("brazo_derecho", e["brazos"])
        girar(armazon, "brazo" + lado, x=-frente + paso * e["balanceo"], y=(-costado + s * 3) * signo)
        girar(armazon, "antebrazo" + lado, x=-e["codo"] - c * 5 * signo)
        girar(armazon, "mano" + lado, x=e["mano"] + s * 8)
    girar(armazon, "cadera", x=e["encorvado"] * .3, y=s * e["vaiven"], z=-s * e["vaiven"])
    girar(armazon, "panza", x=e["encorvado"] * .4, y=-s * e["vaiven"] * .6)
    girar(armazon, "pecho", x=e["encorvado"] * .5, y=-s * e["vaiven"] * .8, z=s * e["vaiven"] * 1.4)
    girar(armazon, "cuello", x=-e["encorvado"] * .3)
    girar(armazon, "cabeza", x=-e["encorvado"] * .6 - e["mirada"] + e["cabeceo"] * c, y=e["cabeza_ladeada"] + s * 4, z=s * 5)
    # Apoya el pie más bajo en el piso
    armazon.location = (0, 0, 0)
    bpy.context.view_layer.update()
    armazon.location.z = -min((armazon.pose.bones["pie" + lado].tail.z for lado in (".L", ".R"))) + .02


ESTILO = dict(paso=26, rodilla=38, agachado=6, abierto=0, brazos=(62, 0), codo=22, mano=20, balanceo=9, encorvado=14,
              vaiven=5, cabeceo=3, mirada=20, cabeza_ladeada=8, rengo=.6)
