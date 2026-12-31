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


def blando(figura, armazon, nombre, padre, centro, radio, fuerza=.9):
    """Un hueso para lo que cuelga (panza, joroba): cada punto lo sigue según lo cerca que está de `centro`.

    Va después de `contextura` y antes de la ropa, que copia los pesos del cuerpo.
    """
    hueso_nuevo(armazon, nombre, padre, centro)
    p, w = puntos(figura.data), pesos(figura)
    t = np.clip(1 - np.linalg.norm(p - np.array(centro), axis=1) / radio, 0, 1)
    parte = t * t * (3 - 2 * t) * fuerza * (1 - sum(w[n + s] for n in ("brazo", "antebrazo", "mano") for s in (".L", ".R")))
    suyo = figura.vertex_groups.new(name=nombre)
    grupos = {g.index: g for g in figura.vertex_groups}
    for v in np.nonzero(parte > .01)[0]:
        for g in [(g.group, g.weight) for g in figura.data.vertices[v].groups]:
            grupos[g[0]].add([int(v)], g[1] * float(1 - parte[v]), "REPLACE")
        suyo.add([int(v)], float(parte[v]), "REPLACE")


def hueso_nuevo(armazon, nombre, padre, lugar):
    """Un hueso suelto en `lugar`, para algo que se mueve por su cuenta. Lo mueve `caminar` con el mismo nombre."""
    bpy.context.view_layer.objects.active = armazon
    bpy.ops.object.mode_set(mode="EDIT")
    hueso = armazon.data.edit_bones.new(nombre)
    hueso.head, hueso.tail = lugar, Vector(lugar) + Vector((0, 0, .1))
    hueso.parent = armazon.data.edit_bones[padre]
    bpy.ops.object.mode_set(mode="OBJECT")


# ---------------------------------------------------------------------------------------------------------------------
# La caminata. Ver docs/ANIMACION.md
#
# El ciclo son dos pasos en seis cuadros: 0 apoya la izquierda, 1 carga el peso, 2 pasa la derecha por abajo, y 3, 4 y 5
# lo mismo del otro lado. Los pies van por donde tienen que ir (el apoyado retrocede siempre lo mismo, así no patina) y
# las rodillas salen solas. Los ángulos van en grados: x positivo inclina hacia adelante lo que apunta para arriba y
# lleva hacia atrás los brazos y las piernas, y positivo tumba hacia la izquierda del zombi y z gira hacia su izquierda.

FRENTE = Vector((0, -1, 0))


def vuelta(x=0.0, y=0.0, z=0.0):
    return Matrix.Rotation(math.radians(z), 3, "Z") @ Matrix.Rotation(math.radians(y), 3, "Y") @ Matrix.Rotation(math.radians(x), 3, "X")


def onda(fase, atraso=0.0, veces=1):
    """De -1 a 1. Es 1 cuando apoya la izquierda y -1 cuando apoya la derecha; `atraso` lo corre, en partes del ciclo."""
    return math.cos((fase - atraso) * veces * math.tau)


def tabla(valores, fase):
    """El valor que toca de una lista de seis, uno por cuadro. Entre dos cuadros, algo intermedio."""
    lugar = fase % 1 * len(valores)
    i, resto = int(lugar), lugar % 1
    return valores[i % len(valores)] * (1 - resto) + valores[(i + 1) % len(valores)] * resto


def base_de(eje, hacia):
    """Tres ejes perpendiculares: el primero es `eje` y el segundo mira lo más posible hacia `hacia`."""
    a = eje.normalized()
    b = (hacia - a * hacia.dot(a)).normalized()
    return Matrix((a, b, a.cross(b))).transposed()


class Postura:
    """Los huesos de un instante. Hace la cuenta de dónde queda cada uno sin preguntarle a Blender, que es lento."""

    def __init__(self, armazon):
        self.armazon = armazon
        self.giros, self.lugares = {}, {}

    def poner(self, hueso, giro, corrido=(0, 0, 0)):
        """Gira un hueso respecto de su padre, sobre los ejes del cuerpo."""
        pose = self.armazon.pose.bones[hueso]
        pose.rotation_mode = "QUATERNION"
        reposo = pose.bone.matrix_local.to_3x3()
        pose.rotation_quaternion = (reposo.inverted() @ giro @ reposo).to_quaternion()
        pose.location = reposo.inverted() @ Vector(corrido)
        padre = pose.parent
        if padre is None:
            self.giros[hueso], self.lugares[hueso] = giro, pose.bone.head_local + Vector(corrido)
            return
        eje = padre.bone.matrix_local.to_3x3() @ Vector((0, 1, 0))
        lejos = pose.bone.head_local - padre.bone.head_local
        lejos += eje * lejos.dot(eje) * (padre.scale.y - 1)
        self.giros[hueso] = self.giros[padre.name] @ giro
        self.lugares[hueso] = self.lugares[padre.name] + self.giros[padre.name] @ (lejos + Vector(corrido))

    def suelto(self, hueso, giro):
        """Como `poner`, pero el giro es el que queda a la vista, sin importar cómo esté el padre."""
        self.poner(hueso, self.giros[self.armazon.pose.bones[hueso].parent.name].inverted() @ giro)

    def alcanzar(self, arriba, abajo, meta, doblar, doblar_reposo):
        """Pone dos huesos para que la punta del segundo llegue a `meta`, con la articulación hacia `doblar`."""
        a, b = (self.armazon.pose.bones[h] for h in (arriba, abajo))
        self.poner(arriba, vuelta())
        desde = self.lugares[arriba]
        largos = [h.bone.length * h.scale.y for h in (a, b)]
        tramo = meta - desde
        lejos = min(max(tramo.length, abs(largos[0] - largos[1]) + .01), sum(largos) * .995)
        eje = tramo.normalized()
        coseno = (largos[0] ** 2 + lejos ** 2 - largos[1] ** 2) / (2 * largos[0] * lejos)
        costado = (doblar - eje * doblar.dot(eje)).normalized()
        medio = eje * coseno * largos[0] + costado * math.sqrt(max(0, 1 - coseno * coseno)) * largos[0]
        for hueso, hacia in ((a, medio), (b, eje * lejos - medio)):
            reposo = hueso.bone.tail_local - hueso.bone.head_local
            self.suelto(hueso.name, base_de(hacia, doblar) @ base_de(reposo, doblar_reposo).transposed())


def pisada(fase, paso, apoyo, alto, arrastra=0.0, talon=14, punta=34):
    """Por dónde va un tobillo que apoyó en la fase 0: (adelante o atrás, altura, inclinación del pie, si está apoyado).

    `paso` es cuánto retrocede apoyado y `apoyo` qué parte del ciclo dura eso. `arrastra`, de 0 a 1, no deja que se levante.
    """
    fase %= 1
    if fase < apoyo:
        u = fase / apoyo
        inclina = -talon * max(0, 1 - u * 5) + punta * max(0, (u - .62) / .38) ** 1.3
        return -paso / 2 + paso * u, 0.0, inclina, True
    u = (fase - apoyo) / (1 - apoyo)
    lejos = u * u * (3 - 2 * u)
    inclina = punta * (1 - u) * (1 + .6 * math.sin(u * math.pi)) - talon * u
    sube = math.sin(u ** .85 * math.pi) * alto
    return paso / 2 - paso * lejos, sube * (1 - arrastra) + .012 * arrastra, inclina * (1 - arrastra) + 48 * arrastra * (1 - u * .4), False


TOBILLO, PLANTA, MUNECA = .09, .145, .13

# Lo que no diga cada personaje. Los pares (izquierda, derecha) hacen que renguee: nadie camina igual con las dos piernas.
ESTILO = dict(
    paso=(.46, .40),  # metros que retrocede cada pie mientras está apoyado
    apoyo=(.62, .62),  # qué parte del ciclo está apoyado: menos de la mitad es correr
    alto=(.10, .07),  # cuánto levanta cada pie
    arrastra=(0, 0), talon=14, punta=34,
    abierto=0, puntas=8,  # metros que separa los pies, y grados que los abre
    desfase=.5,  # cuándo apoya la derecha
    atras=(0, 0),  # metros que cada pie va más atrás que el cuerpo
    agachado=.03,  # metros que baja la cadera
    rebote=.03, golpes=(-.2, -1, .8, -.2, -1, .8),  # cuánto sube y baja, y cómo: cae al cargar el peso y se estira al pasar
    vaiven=.03,  # metros que se corre hacia el pie apoyado
    tumbo=4,  # grados que se tumba el tronco hacia el pie apoyado
    cadera=9, hombros=12,  # grados que giran para lados contrarios
    encorvado=16, cabezazo=3,  # inclinación, y cuánto se hunde el pecho en cada golpe
    mirada=16, cabeza_ladeada=6, cuelga=6,  # la cabeza levanta la vista y llega tarde
    brazos=(62, 0, 22, 20), brazo_derecho=None,  # adelante, al costado, codo y mano
    balanceo=(9, 9), atraso_brazos=.08,  # cuánto se hamacan y cuánto más tarde que las piernas
    flota=0,  # metros que va despegado del piso
    manos=None,  # si anda en cuatro patas, cómo apoya las manos
    agarra=None,  # si con la izquierda sostiene lo que lleva en la derecha, dónde (en el cuerpo quieto)
    extra=None)


def caminar(armazon, fase, estilo):
    """Un instante de la caminata (`fase` de 0 a 1). Devuelve cuántos metros avanza en el ciclo entero."""
    e = ESTILO | estilo
    paso, apoyo = e["paso"], e["apoyo"]
    desfases = (0, e["desfase"])
    golpe = tabla(e["golpes"], fase)
    carga = onda(fase, .26)  # 1 con todo el peso en la izquierda
    giro = -onda(fase, .02)
    # Los canales: cada hueso con su (x, y, z), y "cuerpo" con lo que se corre la cadera
    g = {
        "cuerpo": [carga * e["vaiven"], 0, -e["agachado"] + golpe * e["rebote"]],
        "cadera": [e["encorvado"] * .3, -carga * e["tumbo"] * .5, giro * e["cadera"]],
        "panza": [e["encorvado"] * .4 - golpe * e["cabezazo"] * .5, carga * e["tumbo"] * .7, -giro * e["cadera"] * .5],
        "pecho": [e["encorvado"] * .5 - golpe * e["cabezazo"], carga * e["tumbo"] * .8, -giro * (e["cadera"] * .5 + e["hombros"])],
        "cuello": [-e["encorvado"] * .35, 0, giro * e["hombros"] * .4],
        # La cabeza llega tarde: sigue cayendo cuando el cuerpo ya sube
        "cabeza": [-e["encorvado"] * .55 - e["mirada"] - tabla(e["golpes"], fase - .13) * e["cuelga"],
                   e["cabeza_ladeada"] - onda(fase, .40) * e["cuelga"], giro * e["hombros"] * .5 + onda(fase, .22) * e["cuelga"] * .5],
    }
    for n, lado in enumerate((".L", ".R")):
        signo = 1 - 2 * n
        frente, costado, codo, mano = (e["brazo_derecho"] if n and e["brazo_derecho"] else e["brazos"])
        va = -onda(fase, e["atraso_brazos"]) * signo * e["balanceo"][n]
        tarde = -onda(fase, e["atraso_brazos"] + .12) * signo * e["balanceo"][n]
        g["brazo" + lado] = [-frente - va, (-costado - abs(va) * .1) * signo, 0]
        g["antebrazo" + lado] = [-codo - tarde * .55, 0, 0]
        g["mano" + lado] = [mano - tarde * .8, 0, 0]
    pies = []
    for n in (0, 1):
        pies.append(list(pisada(fase - desfases[n], paso[n], apoyo[n], e["alto"][n], e["arrastra"][n], e["talon"], e["punta"])))
        pies[n][0] += e["atras"][n]
    if e["extra"]:
        e["extra"](g, fase, pies)
    p = Postura(armazon)
    cuerpo = Vector(g.pop("cuerpo"))
    # Que la pierna apoyada llegue al piso: si no alcanza, baja la cadera
    p.poner("cadera", vuelta(*g["cadera"]))
    metas = []
    for n, lado in enumerate((".L", ".R")):
        signo = 1 - 2 * n
        y, sube, inclina, apoyado = pies[n]
        meta = Vector(((.165 + e["abierto"]) * signo, y, TOBILLO + e["flota"] + sube + PLANTA * math.sin(math.radians(max(0, inclina)))))
        metas.append((meta, inclina))
        if apoyado and not e["flota"]:
            muslo = armazon.pose.bones["muslo" + lado].bone
            desde = p.lugares["cadera"] + p.giros["cadera"] @ (muslo.head_local - armazon.pose.bones["cadera"].bone.head_local)
            largo = (muslo.length + armazon.pose.bones["pierna" + lado].bone.length) * .985
            plano = (Vector((meta.x, meta.y)) - Vector((desde.x + cuerpo.x, desde.y + cuerpo.y))).length
            cuerpo.z = min(cuerpo.z, meta.z + math.sqrt(max(.01, largo * largo - plano * plano)) - desde.z)
    armazon.location = cuerpo
    for hueso in ("panza", "pecho", "cuello", "cabeza"):
        p.poner(hueso, vuelta(*g[hueso]))
    for n, lado in enumerate((".L", ".R")):
        signo = 1 - 2 * n
        meta, inclina = metas[n]
        p.alcanzar("muslo" + lado, "pierna" + lado, meta - cuerpo, Vector(((.12 + e["abierto"] * 1.5) * signo, -1, 0)), FRENTE)
        puntas = e["puntas"][n] if isinstance(e["puntas"], tuple) else e["puntas"]
        p.suelto("pie" + lado, vuelta(inclina, 0, puntas * signo))
        if e["manos"]:
            y, sube, inclina, _ = pisada(fase - e["manos"]["fases"][n], e["manos"]["paso"], e["manos"]["apoyo"], e["manos"]["alto"], punta=50)
            meta = Vector((e["manos"]["abierto"] * signo, y - e["manos"]["adelante"], MUNECA + sube)) - cuerpo
            p.alcanzar("brazo" + lado, "antebrazo" + lado, meta, Vector((.7 * signo, .8, .3)), Vector((.3 * signo, 1, 0)))
            p.suelto("mano" + lado, vuelta(-38 + inclina, 0, 8 * signo))
        else:
            for hueso in ("brazo", "antebrazo", "mano"):
                p.poner(hueso + lado, vuelta(*g[hueso + lado]))
    if e["agarra"]:
        derecha = armazon.pose.bones["mano.R"].bone
        meta = p.lugares["mano.R"] + p.giros["mano.R"] @ (Vector(e["agarra"]) - derecha.head_local)
        p.alcanzar("brazo.L", "antebrazo.L", meta, Vector((1, .1, -.8)), Vector((.3, 1, 0)))
        p.suelto("mano.L", p.giros["mano.R"] @ vuelta(0, 0, -50))
    for hueso, valores in g.items():
        if hueso not in p.giros:  # los sueltos: lugar y giro
            p.poner(hueso, vuelta(*valores[3:]), valores[:3])
    for tela in TELAS:
        tela(p, fase, e)
    bpy.context.view_layer.update()
    return sum(paso[n] / apoyo[n] for n in (0, 1)) / 2


TELAS = []  # lo que se deforma en cada instante: las polleras


def flamear(objeto, alto, bajo, vuelo=1.0):
    """La pollera: se corre las rodillas de encima, y el borde llega tarde a donde va la cadera y se hincha hacia atrás."""
    quieta = puntos(objeto.data)
    parte = np.clip((alto - quieta[:, 2]) / (alto - bajo), 0, 1)
    vueltas = np.arctan2(quieta[:, 0], -quieta[:, 1])

    def mover_tela(p, fase, e):
        nuevos = quieta.copy()
        borde = parte ** 1.6
        nuevos[:, 0] += -onda(fase, .42) * (e["vaiven"] * 1.6 + .02) * vuelo * borde
        nuevos[:, 1] += (.10 + .03 * onda(fase, .15, 2)) * vuelo * borde
        aire = 1 + borde * (.10 * np.sin(vueltas * 3 - fase * math.tau) + .05 * np.sin(vueltas * 5 + fase * math.tau * 2)) * vuelo
        nuevos[:, :2] *= aire[:, None]
        nuevos[:, 2] += borde * .035 * np.sin(vueltas * 2 + fase * math.tau) * vuelo
        # Las piernas, vistas desde la cadera quieta
        giro, lugar = p.giros["cadera"], p.lugares["cadera"]
        reposo = p.armazon.pose.bones["cadera"].bone.head_local
        for lado in (".L", ".R"):
            puntas = [np.array(giro.transposed() @ (p.lugares[h + lado] - lugar) + reposo) for h in ("muslo", "pierna", "pie")]
            for a, b, radio in ((puntas[0], puntas[1], .14), (puntas[1], puntas[2], .12)):
                eje = b - a
                t = np.clip((nuevos - a) @ eje / (eje @ eje), 0, 1)
                lejos = nuevos - (a + t[:, None] * eje)
                d = np.maximum(np.linalg.norm(lejos, axis=1), 1e-3)
                falta = np.clip(radio * 1.35 - d, 0, radio)
                fuera = np.stack([np.sin(vueltas), -np.cos(vueltas), np.zeros(len(d))], 1)
                nuevos += (lejos / d[:, None] * .4 + fuera * .6) * (falta * (parte > .02))[:, None]
        mover(objeto.data, nuevos)
    TELAS.append(mover_tela)
