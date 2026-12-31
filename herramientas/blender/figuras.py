"""Zombis y jefes en 3D, fotografiados caminando en cinco direcciones (las otras tres son el reflejo).

Lo corre herramientas/arte/figuras.py: blender -b -P figuras.py -- fuentes destino [--prueba] [tipos]
"""
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
import cuerpo as c
import escena
import materiales as m

DIRECCIONES = 5  # abajo, abajo-derecha, derecha, arriba-derecha, arriba
CUADROS = 6
ELEVACION = 48


def ojos(armazon, material, radio=.0145):
    for x in (-.034, .034):
        c.bola((x, -.146, 1.582), radio, material, armazon, "cabeza")


def base():
    figura = c.cargar_cuerpo(FUENTES / "human-base-meshes-bundle-v1.4.1/human_base_meshes_bundle.blend", 1)
    c.anotar_reposo(figura.data)
    return figura, c.esqueleto(figura)


def vestir(figura, material):
    figura.data.materials.clear()
    figura.data.materials.append(material)
    for poligono in figura.data.polygons:
        poligono.use_smooth = True


def repartir(cantidad, semilla, elegir, radios):
    """Lugares al azar sobre la piel, sin encimarse. `elegir(punto en reposo)` dice dónde pueden ir."""
    azar = random.Random(semilla)
    figura = bpy.data.objects["GEO-body_male_realistic"]
    reposo = figura.data.attributes["reposo"].data
    candidatos = [v for v in figura.data.vertices if elegir(reposo[v.index].vector)]
    puestos = []
    for _ in range(4000):
        v, radio = azar.choice(candidatos), azar.uniform(*radios)
        if all((v.co - p).length > (radio + r) * .8 for p, _, r in puestos):
            puestos.append((v.co.copy(), v.normal.copy(), radio))
            if len(puestos) == cantidad:
                break
    return puestos


def hueso_en(z):
    return "cadera" if z < 1.0 else "panza" if z < 1.18 else "pecho" if z < 1.42 else "cabeza"


def cono(lugar, radio, largo, hacia, material, armazon, hueso):
    """Púa o garra pegada a un hueso, con la punta hacia `hacia`."""
    bpy.ops.mesh.primitive_cone_add(vertices=10, radius1=radio, radius2=0, depth=largo, location=lugar,
                                    rotation=Vector(hacia).to_track_quat("Z", "Y").to_euler())
    objeto = bpy.context.object
    bpy.ops.object.shade_smooth()
    objeto.data.materials.append(material)
    bpy.context.view_layer.update()
    c.pegar(objeto, armazon, hueso)


def pollera(armazon, material, alto=1.0, bajo=.16):
    """Cono de tela con pliegues y borde deshilachado, de la cintura para abajo."""
    vueltas, filas = 96, 18
    azar = random.Random(4)
    dientes = [azar.uniform(0, .16) for _ in range(vueltas)]
    lugares = []
    for f in range(filas):
        t = f / (filas - 1)
        for v in range(vueltas):
            a = math.tau * v / vueltas
            pliegue = 1 + t * (.10 * math.sin(a * 9) + .05 * math.sin(a * 17 + 1))
            lugares.append((math.sin(a) * (.17 + .19 * t) * pliegue, math.cos(a) * (.13 + .20 * t) * pliegue,
                            alto - (alto - bajo - dientes[v]) * t))
    caras = [(f * vueltas + v, f * vueltas + (v + 1) % vueltas, (f + 1) * vueltas + (v + 1) % vueltas, (f + 1) * vueltas + v)
             for f in range(filas - 1) for v in range(vueltas)]
    malla = bpy.data.meshes.new("pollera")
    malla.from_pydata(lugares, [], caras)
    c.anotar_reposo(malla)
    for poligono in malla.polygons:
        poligono.use_smooth = True
    malla.materials.append(material)
    objeto = bpy.data.objects.new("pollera", malla)
    bpy.context.scene.collection.objects.link(objeto)
    bpy.context.view_layer.update()
    c.pegar(objeto, armazon, "cadera")


def rapido():
    figura, armazon = base()
    c.contextura(figura, dict(panza=.86, pecho=.9, brazo=.78, antebrazo=.8, muslo=.8, pierna=.8, cuello=.85, mano=1.15, cabeza=1.12))
    vestir(figura, m.piel("piel", (.15, .175, .085), (.07, .085, .045), sangre=.6))
    c.prenda(figura, armazon, "remera", c.remera(manga=1.16), .012, .02, m.tela("remera", "cotton_jersey", (.20, .13, .08), sangre=.8), roto=.6)
    c.prenda(figura, armazon, "pantalon", c.pantalon(bajo=.2), .012, .02, m.tela("jean", "denim_fabric", (.20, .24, .30), semilla=4), roto=.45, semilla=2)
    c.prenda(figura, armazon, "zapatos", c.zapatos, .014, 0, m.liso("zapatos", (.018, .014, .011)), roto=0, alisar=12)
    ojos(armazon, m.brillo("ojos", (1, .55, .2), (.8, .1, .03), 1.12))
    return armazon, dict(paso=30, rodilla=52, encorvado=26, brazos=(82, 4), brazo_derecho=(66, 10), codo=18, agachado=10, vaiven=8, rengo=.15), .85


def gordo():
    figura, armazon = base()
    c.contextura(figura, dict(cadera=1.5, panza=1.55, pecho=1.36, brazo=1.6, antebrazo=1.4, mano=1.3, muslo=1.45, pierna=1.3, cuello=1.7, cabeza=1.12, pie=1.15),
                 [((0, -.05, 1.02), .42, .17)])
    vestir(figura, m.piel("piel", (.175, .19, .10), (.085, .10, .05), sangre=.45, pelo=.35, semilla=2))
    c.prenda(figura, armazon, "musculosa", c.remera(manga=1.27, bajo=1.0, escote=.13), .014, .025, m.tela("musculosa", "cotton_jersey", (.33, .28, .19), mugre=.75, sangre=.9, semilla=3), roto=.35)
    c.prenda(figura, armazon, "pantalon", c.pantalon(bajo=.16, alto=.93), .014, .025, m.tela("pantalon", "denim_fabric", (.23, .19, .15), semilla=6), roto=.3, semilla=2)
    c.prenda(figura, armazon, "zapatos", c.zapatos, .014, 0, m.liso("zapatos", (.018, .014, .011)), roto=0, alisar=12)
    ojos(armazon, m.brillo("ojos", (1, .45, .15), (.7, .08, .03), 0.9))
    return armazon, dict(paso=17, rodilla=22, abierto=7, encorvado=8, brazos=(20, 16), codo=26, balanceo=14, vaiven=8, cabeza_ladeada=5), .85


def explosivo():
    figura, armazon = base()
    c.contextura(figura, dict(cadera=1.25, panza=1.4, pecho=1.15, brazo=.95, antebrazo=.95, muslo=1.0, cuello=1.2, cabeza=1.12, mano=1.1),
                 [((0, -.06, 1.08), .40, .21)])
    vestir(figura, m.piel("piel", (.26, .24, .12), (.16, .12, .06), sangre=.5, venas=(1.0, .28, .03), brillo_venas=.9, pelo=.3, semilla=5))
    c.prenda(figura, armazon, "pantalon", c.pantalon(bajo=.2, alto=.94), .012, .02, m.tela("pantalon", "denim_fabric", (.30, .20, .14), semilla=3), roto=.5, semilla=2)
    c.prenda(figura, armazon, "camisa", lambda q: min(c.remera(manga=1.15, bajo=.98)(q), abs(q[0]) - .055 if q[1] < .02 else 1), .016, .025,
             m.tela("camisa", "cotton_jersey", (.20, .055, .04), mugre=.8, sangre=.2, semilla=1), roto=.6)
    ampolla = m.brillo("ampolla", (1.0, .62, .08), (.55, .10, .01), .38)
    for centro, _, radio in repartir(17, 3, lambda q: .95 < q.z < 1.3 and q.y < -.02 and abs(q.x) < .17, (.022, .058)):
        c.bola(centro, radio, ampolla, armazon, "panza")
    for centro, _, radio in repartir(9, 8, lambda q: 1.2 < q.z < 1.42 and q.y > .02 and abs(q.x) < .2, (.025, .05)):
        c.bola(centro, radio, ampolla, armazon, "pecho")
    ojos(armazon, m.brillo("ojos", (1, .8, .3), (1, .3, .05), 1.35))
    return armazon, dict(paso=20, rodilla=30, abierto=4, encorvado=-4, brazos=(24, 24), codo=34, vaiven=9), .85


def escupidor():
    figura, armazon = base()
    c.contextura(figura, dict(cadera=.8, panza=.7, pecho=.86, brazo=.62, antebrazo=.68, muslo=.66, pierna=.7, cuello=1.25, mano=1.3, cabeza=1.16),
                 [((0, -.09, 1.43), .15, .06)])
    vestir(figura, m.piel("piel", (.16, .25, .09), (.07, .13, .04), sangre=.1, venas=(.35, 1.0, .06), brillo_venas=.55, pelo=.15, semilla=7))
    c.prenda(figura, armazon, "pantalon", c.pantalon(bajo=.42, alto=.95), .012, .02, m.tela("pantalon", "brown_leather", (.35, .27, .18), semilla=2), roto=.7, semilla=5)
    acido = m.brillo("acido", (.45, .85, .08), (.12, .38, .02), .55)
    c.bola((0, -.15, 1.505), .03, acido, armazon, "cabeza", 1.35)
    for i, (x, z, r) in enumerate(((-.012, 1.455, .012), (.014, 1.43, .010), (.0, 1.40, .008))):
        c.bola((x, -.165, z), r, acido, armazon, "cabeza", 1.8)
    for centro, _, radio in repartir(10, 4, lambda q: 1.32 < q.z < 1.46 and q.y < .06 and abs(q.x) < .1, (.018, .036)):
        c.bola(centro, radio, acido, armazon, "cuello")
    ojos(armazon, m.brillo("ojos", (.85, 1, .3), (.3, .8, .05), 1.35))
    return armazon, dict(paso=24, rodilla=40, encorvado=40, agachado=14, brazos=(38, 20), codo=48, mano=30, vaiven=6, cabeceo=6), .85


def potenciador():
    figura, armazon = base()
    c.contextura(figura, dict(panza=.8, pecho=.9, brazo=.7, antebrazo=.75, mano=1.25, cuello=.8, cabeza=1.12))
    vestir(figura, m.piel("piel", (.30, .24, .34), (.15, .10, .20), sangre=.15, venas=(.72, .20, 1.0), brillo_venas=.8, pelo=0, semilla=11))
    tunica = m.tela("tunica", "cotton_jersey", (.17, .07, .25), mugre=.5, sangre=.0, semilla=8)

    def manto(q):
        cara = math.dist(q, (0, -.17, 1.56)) - .115
        return min(q[2] - .88, cara, q[2] - .98 if abs(q[0]) > .25 else 1)
    c.prenda(figura, armazon, "tunica", manto, .025, .035, tunica, roto=.35)
    pollera(armazon, tunica)
    luz = m.brillo("luz", (.85, .45, 1.0), (.45, .08, .9), 1.1)
    for x, z in ((0, 1.24), (.07, 1.19), (-.07, 1.19), (0, 1.12)):
        c.bola((x, -.165, z), .017, luz, armazon, "pecho")
    for lado in (-1, 1):
        c.bola((.445 * lado, -.14, .73), .04, luz, armazon, "mano.L" if lado > 0 else "mano.R")
    ojos(armazon, luz, .017)
    return armazon, dict(paso=16, rodilla=20, encorvado=8, brazos=(70, 38), codo=52, mano=-10, balanceo=6, vaiven=4, rengo=0), .85


def portador():
    figura, armazon = base()
    c.contextura(figura, dict(cadera=1.3, panza=1.35, pecho=1.3, brazo=1.0, antebrazo=1.15, mano=1.35, muslo=1.05, cuello=1.4, cabeza=1.05),
                 [((0, .06, 1.24), .36, .15), ((0, -.05, 1.0), .33, .11)])
    vestir(figura, m.piel("piel", (.27, .16, .12), (.14, .07, .055), sangre=.5, venas=(.10, .015, .02), pelo=.2, semilla=13))
    c.prenda(figura, armazon, "pantalon", c.pantalon(bajo=.35, alto=.93), .012, .02, m.tela("pantalon", "brown_leather", (.25, .20, .16), semilla=9), roto=.6, semilla=3)
    huevo = m.brillo("huevo", (.42, .17, .085), (.17, .02, .018), .12, .15)
    for centro, normal, radio in repartir(26, 5, lambda q: 1.06 < q.z < 1.42 and q.y > .03 and abs(q.x) < .2, (.035, .085)):
        c.bola(centro + normal * radio * .3, radio, huevo, armazon, hueso_en(centro.z), 1.15)
    for centro, normal, radio in repartir(9, 6, lambda q: .95 < q.z < 1.2 and q.y < -.05 and abs(q.x) < .13, (.025, .05)):
        c.bola(centro, radio, huevo, armazon, "panza")
    ojos(armazon, m.brillo("ojos", (1, .4, .25), (.8, .05, .03), 1.35))
    return armazon, dict(paso=18, rodilla=26, agachado=14, abierto=6, encorvado=46, brazos=(34, 14), codo=30, vaiven=7), .85


def aplastador():
    figura, armazon = base()
    c.contextura(figura, dict(cadera=1.3, panza=1.45, pecho=1.75, brazo=2.2, antebrazo=2.7, mano=1.75, muslo=1.8, pierna=1.7, pie=1.35, cuello=2.3, cabeza=1.22),
                 [((0, .02, 1.30), .36, .06), ((.2, .03, 1.33), .22, .08), ((-.2, .03, 1.33), .22, .08)])
    c.rugosidad(figura, .018, 11)
    vestir(figura, m.piel("piel", (.135, .15, .115), (.05, .06, .05), sangre=.6, venas=(.14, .015, .012), pelo=0, semilla=17))
    c.prenda(figura, armazon, "pantalon", c.pantalon(bajo=.45, alto=.93), .015, .03, m.tela("pantalon", "denim_fabric", (.13, .13, .16), mugre=.75, semilla=5), roto=.7, semilla=4)
    hueso = m.liso("hueso", (.36, .29, .19), .5)
    espalda = repartir(7, 2, lambda q: 1.0 < q.z < 1.44 and q.y > .05 and abs(q.x) < .012, (.034, .05))
    hombros = repartir(16, 12, lambda q: 1.22 < q.z < 1.42 and .13 < abs(q.x) < .25, (.018, .036))
    for centro, normal, radio in espalda + hombros:
        cono(centro + normal * radio * 1.4, radio, radio * 4, normal, hueso, armazon, "pecho" if centro.z > 1.18 else "panza")
    ojos(armazon, m.brillo("ojos", (1, .35, .1), (1, .1, .03), 2.2), .019)
    return armazon, dict(paso=22, rodilla=30, agachado=14, abierto=9, encorvado=24, mirada=26, brazos=(20, 24), codo=30, mano=8, balanceo=20, vaiven=9, cabeza_ladeada=0, rengo=0), .82


def infectador():
    figura, armazon = base()
    c.contextura(figura, dict(cadera=1.65, panza=1.8, pecho=1.6, brazo=1.75, antebrazo=1.7, mano=1.6, muslo=1.55, pierna=1.45, pie=1.35, cuello=2.0, cabeza=1.15),
                 [((0, -.05, 1.04), .46, .22), ((0, .10, 1.28), .34, .13)])
    c.rugosidad(figura, .02, 7, 3)
    vestir(figura, m.piel("piel", (.17, .26, .09), (.07, .13, .05), sangre=.1, venas=(.4, .95, .08), brillo_venas=.3, pelo=0, semilla=19))
    traje = m.tela("traje", "cotton_jersey", (.80, .58, .05), escala=1.5, mugre=.85, sangre=.15, semilla=12)
    c.prenda(figura, armazon, "traje", lambda q: min(c.pantalon(bajo=.10, alto=1.02)(q), 1), .02, .035, traje, roto=.4)
    c.prenda(figura, armazon, "chaqueta", lambda q: min(c.remera(manga=1.10, bajo=.97, escote=.12)(q), abs(q[0]) - .075 if q[1] < .02 else 1), .022, .035, traje, roto=.75, semilla=3)
    ampolla = m.brillo("ampolla", (.36, .58, .07), (.07, .20, .02), .22, .12)
    pus = m.brillo("pus", (.70, .56, .14), (.30, .20, .03), .2, .12)
    for i, (centro, normal, radio) in enumerate(repartir(34, 21, lambda q: 1.12 < q.z < 1.45 and q.y > -.02 and abs(q.x) < .24, (.03, .09))):
        c.bola(centro + normal * radio * .2, radio, pus if i % 4 == 0 else ampolla, armazon, hueso_en(centro.z))
    for i, (centro, _, radio) in enumerate(repartir(16, 22, lambda q: .98 < q.z < 1.3 and q.y < -.05 and abs(q.x) < .16, (.025, .06))):
        c.bola(centro, radio, pus if i % 3 == 0 else ampolla, armazon, "panza")
    for lado in ("L", "R"):
        signo = 1 if lado == "L" else -1
        for centro, _, radio in repartir(6, 23, lambda q: 1.1 > q.z > .88 and q.x * signo > .25, (.02, .045)):
            c.bola(centro, radio, ampolla, armazon, "antebrazo." + lado)
    ojos(armazon, m.brillo("ojos", (1, 1, .4), (.8, .7, .1), 1.35), .017)
    return armazon, dict(paso=15, rodilla=20, agachado=8, abierto=9, encorvado=18, brazos=(28, 24), codo=36, vaiven=9, cabeceo=5), .85


def saltador():
    figura, armazon = base()
    c.contextura(figura, dict(cadera=.85, panza=.68, pecho=.9, brazo=.8, antebrazo=.85, mano=1.5, muslo=.9, pierna=.75, cuello=.85, pie=1.2, cabeza=1.14))
    vestir(figura, m.piel("piel", (.25, .32, .40), (.11, .15, .21), sangre=.35, venas=(.75, .03, .02), brillo_venas=.35, pelo=0, semilla=23))
    c.prenda(figura, armazon, "pantalon", c.pantalon(bajo=.5, alto=.96), .012, .025, m.tela("pantalon", "denim_fabric", (.20, .13, .11), semilla=8), roto=.8, semilla=6)
    c.prenda(figura, armazon, "jirones", c.remera(manga=1.27, bajo=1.12, escote=.13), .012, .025, m.tela("jirones", "cotton_jersey", (.30, .11, .08), sangre=.6, semilla=9), roto=1.0, semilla=7)
    # Brazos estirados, sin que la mano se deforme
    for lado in (".L", ".R"):
        for hueso, largo in (("brazo", 1.2), ("antebrazo", 1.4)):
            armazon.pose.bones[hueso + lado].scale = (1, largo, 1)
        for hueso in ("antebrazo", "mano"):
            armazon.data.bones[hueso + lado].inherit_scale = "NONE"
    ojos(armazon, m.brillo("ojos", (1, .9, .2), (1, .6, .03), 1.6), .018)
    return armazon, dict(paso=26, rodilla=40, agachado=50, abierto=18, encorvado=56, mirada=22, brazos=(86, 18), codo=16, mano=-20, balanceo=24, vaiven=6, cabeza_ladeada=4, rengo=0), .6


def placa(lugar, medidas, material, armazon, hueso, giro=(0, 0, 0)):
    """Plancha rígida de bordes redondeados, pegada a un hueso. `medidas` y `giro` (en grados) van en x, y, z."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=lugar, rotation=[math.radians(g) for g in giro])
    objeto = bpy.context.object
    objeto.scale = medidas
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    c.anotar_reposo(objeto.data)
    bisel = objeto.modifiers.new("bisel", "BEVEL")
    bisel.width, bisel.segments = min(medidas) * .35, 3
    objeto.data.materials.append(material)
    bpy.context.view_layer.update()
    c.pegar(objeto, armazon, hueso)


def casquete(centro, medidas, queda, material, armazon, hueso):
    """Pedazo de cáscara ovalada: deja las caras donde `queda(x, y, z)` es cierto, con el centro en 0 y el borde en 1."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=24, radius=1, location=centro)
    objeto = bpy.context.object
    import bmesh
    b = bmesh.new()
    b.from_mesh(objeto.data)
    bmesh.ops.delete(b, geom=[f for f in b.faces if not queda(*f.calc_center_median())], context="FACES")
    b.to_mesh(objeto.data)
    b.free()
    objeto.scale = medidas
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bpy.ops.object.shade_smooth()
    c.anotar_reposo(objeto.data)
    grueso = objeto.modifiers.new("grueso", "SOLIDIFY")
    grueso.thickness, grueso.offset = .012, 1
    objeto.data.materials.append(material)
    bpy.context.view_layer.update()
    c.pegar(objeto, armazon, hueso)


def blindado():
    figura, armazon = base()
    c.contextura(figura, dict(cadera=1.25, panza=1.3, pecho=1.32, brazo=1.45, antebrazo=1.4, mano=1.3, muslo=1.35, pierna=1.3, pie=1.25, cuello=1.5, cabeza=1.1))
    vestir(figura, m.piel("piel", (.17, .20, .12), (.08, .10, .06), sangre=.6, pelo=0, semilla=29))
    uniforme = m.tela("uniforme", "denim_fabric", (.10, .14, .25), mugre=.5, sangre=.3, semilla=14)
    c.prenda(figura, armazon, "pantalon", c.pantalon(bajo=.12, alto=.99), .015, .025, uniforme, roto=.25, semilla=2)
    c.prenda(figura, armazon, "camisa", c.remera(manga=1.0, bajo=.95), .014, .022, uniforme, roto=.4, semilla=5)
    c.prenda(figura, armazon, "chaleco", c.remera(manga=1.5, bajo=1.0, escote=.12), .035, .012, m.tela("chaleco", "cotton_jersey", (.05, .06, .09), mugre=.3, sangre=.35, semilla=4), roto=.05, semilla=3)
    c.prenda(figura, armazon, "botas", lambda q: .24 - q[2], .02, 0, m.liso("botas", (.014, .014, .017)), roto=0, alisar=25)
    duro = m.liso("duro", (.045, .06, .10), .32, .2)
    claro = m.liso("claro", (.30, .34, .40), .45, .3)
    placa((0, -.215, 1.27), (.27, .04, .20), duro, armazon, "pecho", (-6, 0, 0))
    placa((0, -.225, 1.09), (.25, .04, .11), duro, armazon, "panza")
    placa((0, .185, 1.27), (.29, .04, .24), duro, armazon, "pecho", (4, 0, 0))
    placa((0, .208, 1.32), (.20, .012, .055), claro, armazon, "pecho", (4, 0, 0))
    placa((0, -.243, 1.31), (.13, .012, .04), claro, armazon, "pecho", (-6, 0, 0))
    for signo, lado in ((1, ".L"), (-1, ".R")):
        casquete((.235 * signo, .03, 1.31), (.115, .125, .12), lambda x, y, z: z > -.25, duro, armazon, "brazo" + lado)
        casquete((.165 * signo, -.03, .50), (.085, .10, .10), lambda x, y, z: y < -.1, duro, armazon, "pierna" + lado)
        placa((.185 * signo, -.06, .32), (.10, .035, .20), duro, armazon, "pierna" + lado, (8, 0, 0))
    casco = (0, -.045, 1.615)
    casquete(casco, (.122, .142, .130), lambda x, y, z: z > .12 or (y > -.25 and z > -.75), duro, armazon, "cabeza")
    casquete(casco, (.130, .152, .135), lambda x, y, z: y < -.3 and .10 < z < .42, claro, armazon, "cabeza")
    casquete(casco, (.126, .146, .134), lambda x, y, z: abs(x) < .16 and z > .42, claro, armazon, "cabeza")
    for x in (-.043, .043):
        c.bola((x, -.172, 1.598), .021, m.brillo("ojos", (1, .12, .05), (1, .02, .01), 2.6), armazon, "cabeza")
    return armazon, dict(paso=18, rodilla=24, agachado=8, abierto=7, encorvado=8, mirada=20, brazos=(44, 20), brazo_derecho=(58, 16), codo=32, balanceo=12, vaiven=7, cabeza_ladeada=4, rengo=.2), .85


def acechador():
    """El jefe que salta: flaco, encorvado, con garras largas y el lomo lleno de espinas."""
    figura, armazon = base()
    c.contextura(figura, dict(cadera=1.05, panza=.82, pecho=1.32, brazo=1.15, antebrazo=1.25, mano=1.7, muslo=1.35, pierna=1.0, pie=1.4, cuello=1.35, cabeza=1.2),
                 [((0, .06, 1.33), .30, .08)])
    c.rugosidad(figura, .012, 13)
    vestir(figura, m.piel("piel", (.34, .33, .36), (.15, .13, .17), sangre=.55, venas=(.75, .04, .03), brillo_venas=.4, pelo=0, semilla=31))
    c.prenda(figura, armazon, "pantalon", c.pantalon(bajo=.5, alto=.95), .014, .03, m.tela("pantalon", "denim_fabric", (.14, .10, .13), mugre=.7, sangre=.4, semilla=3), roto=.9, semilla=9)
    hueso = m.liso("hueso", (.50, .42, .30), .45)
    lomo = repartir(9, 5, lambda q: .98 < q.z < 1.46 and q.y > .05 and abs(q.x) < .014, (.028, .044))
    for centro, normal, radio in lomo:
        cono(centro + normal * radio * 2.2, radio, radio * 6, normal, hueso, armazon, "pecho" if centro.z > 1.18 else "panza")
    for lado, signo in ((".L", 1), (".R", -1)):
        for i in range(4):
            cono(((.425 + i * .018) * signo, -.10 - i * .022, .66), .017, .24, (.25 * signo, -.25, -1), hueso, armazon, "mano" + lado)
        for bone, largo in (("brazo", 1.15), ("antebrazo", 1.3)):
            armazon.pose.bones[bone + lado].scale = (1, largo, 1)
        for bone in ("antebrazo", "mano"):
            armazon.data.bones[bone + lado].inherit_scale = "NONE"
    ojos(armazon, m.brillo("ojos", (1, .75, .15), (1, .35, .02), 2.4), .021)
    return armazon, dict(paso=28, rodilla=42, agachado=44, abierto=16, encorvado=50, mirada=26, brazos=(80, 22), codo=20, mano=-12, balanceo=26, vaiven=7, cabeza_ladeada=0, rengo=0), .66


def chatarrero():
    """El jefe que tira chatarra: un grandote cubierto con pedazos de autos."""
    figura, armazon = base()
    c.contextura(figura, dict(cadera=1.45, panza=1.6, pecho=1.6, brazo=1.9, antebrazo=1.9, mano=1.6, muslo=1.6, pierna=1.5, pie=1.35, cuello=2.0, cabeza=1.15),
                 [((0, -.05, 1.03), .42, .15)])
    c.rugosidad(figura, .014, 9)
    vestir(figura, m.piel("piel", (.20, .19, .11), (.09, .09, .055), sangre=.45, pelo=0, semilla=37))
    c.prenda(figura, armazon, "mameluco", c.pantalon(bajo=.14, alto=1.1), .018, .03, m.tela("mameluco", "denim_fabric", (.50, .27, .12), mugre=.6, sangre=.2, semilla=11), roto=.35, semilla=4)
    c.prenda(figura, armazon, "botas", lambda q: .24 - q[2], .02, 0, m.liso("botas", (.02, .017, .014)), roto=0, alisar=25)
    oxido = m.tela("oxido", "rusty_metal_02", (.62, .60, .58), escala=4, mugre=.75, sangre=0, semilla=2)
    roja = m.tela("roja", "rusty_metal_02", (.75, .20, .13), escala=4, mugre=.8, sangre=0, semilla=6)
    goma = m.liso("goma", (.018, .018, .02), .85)
    acero = m.liso("acero", (.24, .25, .26), .5, .3)
    # Un capó en el pecho, una puerta en la espalda y paragolpes en la cintura
    placa((0, -.33, 1.24), (.46, .05, .32), roja, armazon, "pecho", (-10, 0, 3))
    placa((0, -.365, 1.24), (.07, .03, .31), acero, armazon, "pecho", (-10, 0, 3))
    placa((0, .27, 1.24), (.50, .05, .42), oxido, armazon, "pecho", (6, 0, -4))
    placa((0, -.40, .98), (.52, .06, .08), acero, armazon, "panza")
    for lado, signo in ((".L", 1), (".R", -1)):
        # Una goma en cada hombro
        bpy.ops.mesh.primitive_torus_add(major_radius=.15, minor_radius=.062, location=(.30 * signo, .02, 1.36), rotation=(0, math.radians(52 * signo), 0))
        rueda = bpy.context.object
        bpy.ops.object.shade_smooth()
        rueda.data.materials.append(goma)
        bpy.context.view_layer.update()
        c.pegar(rueda, armazon, "pecho")
        placa((.40 * signo, -.02, .93), (.13, .19, .26), roja if signo > 0 else oxido, armazon, "antebrazo" + lado, (12, -20 * signo, 0))
        placa((.17 * signo, -.05, .33), (.17, .10, .26), oxido, armazon, "pierna" + lado, (8, 0, 0))
    # Casco de soldador, con la ranura prendida
    casquete((0, -.045, 1.615), (.135, .155, .145), lambda x, y, z: z > .1 or y > -.2, oxido, armazon, "cabeza")
    placa((0, -.205, 1.575), (.20, .035, .21), acero, armazon, "cabeza", (-8, 0, 0))
    placa((0, -.226, 1.605), (.145, .02, .042), m.brillo("ranura", (1, .55, .12), (1, .25, .02), 2.6), armazon, "cabeza", (-8, 0, 0))
    return armazon, dict(paso=18, rodilla=24, agachado=8, abierto=9, encorvado=14, mirada=20, brazos=(30, 24), codo=34, balanceo=16, vaiven=9, cabeza_ladeada=0, rengo=0), .82


def sereno():
    """El jefe final: el cuidador nocturno del estacionamiento, enorme, con capote, gorra y el farol colgado al frente."""
    figura, armazon = base()
    c.contextura(figura, dict(cadera=1.35, panza=1.5, pecho=1.75, brazo=1.75, antebrazo=1.9, mano=1.7, muslo=1.4, pierna=1.35, pie=1.4, cuello=1.8, cabeza=1.1),
                 [((.2, .03, 1.34), .24, .09), ((-.2, .03, 1.34), .24, .09)])
    vestir(figura, m.piel("piel", (.42, .44, .42), (.20, .22, .23), sangre=.35, venas=(.05, .10, .14), pelo=0, semilla=41))
    tela = m.tela("capote", "cotton_jersey", (.17, .27, .50), escala=1.6, mugre=.45, sangre=.25, semilla=15)
    cinta = m.brillo("cinta", (1, .80, .12), (.95, .52, .03), .95, .5)
    luz = m.brillo("luz", (1, .97, .80), (1, .72, .22), 3.2)
    hierro = m.liso("hierro", (.10, .105, .12), .55, .3)
    c.prenda(figura, armazon, "pantalon", c.pantalon(bajo=.12, alto=.99), .015, .025, tela, roto=.3, semilla=2)
    c.prenda(figura, armazon, "botas", lambda q: .30 - q[2], .025, 0, m.liso("botas", (.02, .02, .022)), roto=0, alisar=25)
    c.prenda(figura, armazon, "capote", c.remera(manga=.90, bajo=.93), .03, .035, tela, roto=.2, semilla=5)
    pollera(armazon, tela, 1.05, .30)
    # Las cintas reflectantes: dos en el cuerpo y una en cada brazo
    for z in (1.0, 1.18):
        c.prenda(figura, armazon, "cinta", lambda q, z=z: min(.036 - abs(q[2] - z), .2 - abs(q[0])), .055, 0, cinta, roto=0)
    c.prenda(figura, armazon, "cinta_brazos", lambda q: .042 - abs(q[2] - 1.03) if abs(q[0]) > .27 else -1, .05, 0, cinta, roto=0)
    for lado, signo in ((".L", 1), (".R", -1)):
        # Hombreras de chapa con púas: la silueta ancha
        casquete((.265 * signo, .03, 1.37), (.17, .175, .13), lambda x, y, z: z > -.15, hierro, armazon, "pecho")
        for y in (-.09, .03, .15):
            cono((.32 * signo, y, 1.50), .038, .2, (.6 * signo, 0, 1), m.liso("pua", (.42, .40, .36), .4, .3), armazon, "pecho")
    # Gorra de vigilante con visera y escudo prendido
    casquete((0, -.03, 1.63), (.155, .165, .115), lambda x, y, z: z > .05, tela, armazon, "cabeza")
    casquete((0, -.03, 1.655), (.185, .195, .045), lambda x, y, z: z > -.4, tela, armazon, "cabeza")
    placa((0, -.175, 1.655), (.21, .10, .018), hierro, armazon, "cabeza", (4, 0, 0))
    c.bola((0, -.20, 1.70), .028, luz, armazon, "cabeza")
    ojos(armazon, m.brillo("ojos", (1, 1, .9), (1, .85, .4), 3.4), .03)
    # El farol, colgado del cuello con una cadena
    for x in (-.1, .1):
        for i in range(4):
            c.bola((x * (1 - i * .16), -.27 - i * .022, 1.38 - i * .045), .018, hierro, armazon, "pecho", 1.4)
    placa((0, -.36, 1.225), (.13, .12, .03), hierro, armazon, "pecho")
    placa((0, -.36, 1.045), (.14, .13, .03), hierro, armazon, "pecho")
    c.bola((0, -.37, 1.135), .085, luz, armazon, "pecho", 1.15)
    for x, y in ((-.055, -.41), (.055, -.41), (-.055, -.31), (.055, -.31)):
        placa((x, y, 1.135), (.012, .012, .17), hierro, armazon, "pecho")
    return armazon, dict(paso=16, rodilla=20, agachado=6, abierto=9, encorvado=10, mirada=22, brazos=(34, 26), codo=40, mano=6, balanceo=14, vaiven=7, cabeza_ladeada=0, rengo=0), .86


def vara(desde, hasta, radio, material, armazon, hueso):
    """Un caño recto entre dos lugares, pegado a un hueso: mangos, caños y antenas."""
    desde, hasta = Vector(desde), Vector(hasta)
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=radio, depth=(hasta - desde).length, location=(desde + hasta) / 2,
                                        rotation=(hasta - desde).to_track_quat("Z", "Y").to_euler())
    objeto = bpy.context.object
    bpy.ops.object.shade_smooth()
    objeto.data.materials.append(material)
    bpy.context.view_layer.update()
    c.pegar(objeto, armazon, hueso)


def cazador():
    """El que dispara: chaleco y gorra naranjas, con una escopeta larga al frente."""
    figura, armazon = base()
    c.contextura(figura, dict(panza=1.05, pecho=1.08, brazo=1.0, antebrazo=1.0, muslo=1.0, cuello=1.0, mano=1.25, cabeza=1.12))
    vestir(figura, m.piel("piel", (.20, .21, .15), (.09, .10, .07), sangre=.4, semilla=43))
    c.prenda(figura, armazon, "camisa", c.remera(manga=.9, bajo=.92), .012, .02, m.tela("camisa", "cotton_jersey", (.16, .20, .10), mugre=.5, sangre=.2, semilla=6), roto=.25)
    c.prenda(figura, armazon, "pantalon", c.pantalon(bajo=.16), .013, .02, m.tela("pantalon", "denim_fabric", (.24, .21, .13), semilla=7), roto=.3, semilla=2)
    c.prenda(figura, armazon, "botas", lambda q: .26 - q[2], .02, 0, m.liso("botas", (.03, .02, .014)), roto=0, alisar=25)
    naranja = m.brillo("naranja", (1, .36, .03), (.85, .20, .01), .5, .6)
    c.prenda(figura, armazon, "chaleco", lambda q: min(c.remera(manga=1.5, bajo=1.0, escote=.12)(q), abs(q[0]) - .03 if q[1] < .02 else 1), .035, .015, naranja, roto=.1, semilla=3)
    casquete((0, -.03, 1.63), (.128, .142, .105), lambda x, y, z: z > .02, naranja, armazon, "cabeza")
    placa((0, -.185, 1.635), (.16, .13, .018), naranja, armazon, "cabeza", (6, 0, 0))
    acero = m.liso("acero", (.10, .105, .12), .35, .6)
    madera = m.liso("madera", (.22, .10, .04), .5)
    # En reposo el brazo cuelga: lo que va hacia abajo queda apuntando al frente cuando lo levanta
    vara((-.40, -.10, .92), (-.445, -.29, .22), .021, acero, armazon, "mano.R")
    vara((-.40, -.145, .80), (-.435, -.295, .30), .016, acero, armazon, "mano.R")
    placa((-.375, -.055, 1.03), (.05, .085, .30), madera, armazon, "mano.R", (15, 3, 0))
    placa((-.43, -.24, .46), (.055, .06, .20), madera, armazon, "mano.R", (15, 3, 0))
    ojos(armazon, m.brillo("ojos", (1, .25, .1), (1, .05, .02), 2.2), .017)
    return armazon, dict(paso=20, rodilla=28, encorvado=10, mirada=8, brazos=(70, -14), brazo_derecho=(82, -4), codo=14, vaiven=5, balanceo=6, rengo=.1), .85


def carnicero():
    """Mini jefe: enorme, con el delantal blanco ensangrentado, la cuchilla en una mano y el gancho en la otra."""
    figura, armazon = base()
    c.contextura(figura, dict(cadera=1.5, panza=1.65, pecho=1.5, brazo=1.8, antebrazo=1.75, mano=1.5, muslo=1.5, pierna=1.35, pie=1.25, cuello=1.9, cabeza=1.12),
                 [((0, -.05, 1.05), .42, .17)])
    vestir(figura, m.piel("piel", (.40, .27, .23), (.24, .13, .11), sangre=.8, pelo=0, semilla=47))
    c.prenda(figura, armazon, "pantalon", c.pantalon(bajo=.14, alto=.97), .015, .03, m.tela("pantalon", "denim_fabric", (.10, .11, .15), mugre=.5, sangre=.5, semilla=5), roto=.3, semilla=4)
    c.prenda(figura, armazon, "botas", lambda q: .28 - q[2], .022, 0, m.liso("botas", (.02, .017, .016)), roto=0, alisar=25)
    delantal = m.tela("delantal", "cotton_jersey", (.95, .92, .86), mugre=.25, sangre=1.0, semilla=3)
    c.prenda(figura, armazon, "peto", lambda q: min(.2 - abs(q[0]), q[2] - .95, 1.40 - q[2], .02 - q[1]), .035, .02, delantal, roto=.1)
    pollera(armazon, delantal, 1.04, .42)
    acero = m.liso("acero", (.50, .52, .55), .28, .7)
    mango = m.liso("mango", (.10, .05, .03), .6)
    hierro = m.liso("hierro", (.16, .15, .15), .45, .6)
    # La cuchilla, parada sobre el puño
    vara((-.43, .06, .74), (-.45, -.22, .70), .026, mango, armazon, "mano.R")
    placa((-.455, -.46, .62), (.024, .46, .24), acero, armazon, "mano.R", (8, 0, 0))
    # La cadena enrollada en el antebrazo y el gancho
    for i in range(4):
        bpy.ops.mesh.primitive_torus_add(major_radius=.105, minor_radius=.02, location=(.365 + i * .017, -.045 - i * .018, .98 - i * .055), rotation=(math.radians(18), math.radians(-16), 0))
        aro = bpy.context.object
        aro.data.materials.append(hierro)
        bpy.context.view_layer.update()
        c.pegar(aro, armazon, "antebrazo.L")
    vara((.44, -.12, .72), (.48, -.22, .42), .02, hierro, armazon, "mano.L")
    for i in range(7):
        a = math.pi * i / 6
        c.bola((.48, -.22 - .09 * (1 - math.cos(a)), .42 - .11 * math.sin(a)), .028 - i * .002, acero, armazon, "mano.L")
    ojos(armazon, m.brillo("ojos", (1, .5, .2), (1, .1, .03), 2.2), .018)
    return armazon, dict(paso=17, rodilla=22, agachado=6, abierto=9, encorvado=10, mirada=14, brazos=(44, 22), brazo_derecho=(72, 18), codo=26, balanceo=16, vaiven=9, cabeza_ladeada=5, rengo=0), .85


def electricista():
    """Mini jefe: casco amarillo, mameluco azul y una bobina que chispea en la espalda."""
    figura, armazon = base()
    c.contextura(figura, dict(cadera=1.1, panza=1.1, pecho=1.25, brazo=1.15, antebrazo=1.3, mano=1.5, muslo=1.1, pierna=1.1, pie=1.25, cuello=1.1, cabeza=1.12))
    vestir(figura, m.piel("piel", (.26, .30, .34), (.10, .13, .17), sangre=.1, venas=(.25, .75, 1.0), brillo_venas=1.1, pelo=0, semilla=53))
    mameluco = m.tela("mameluco", "denim_fabric", (.10, .26, .62), mugre=.4, sangre=.05, semilla=9)
    c.prenda(figura, armazon, "pantalon", c.pantalon(bajo=.14, alto=1.05), .015, .025, mameluco, roto=.25, semilla=2)
    c.prenda(figura, armazon, "campera", c.remera(manga=1.0, bajo=.95), .016, .025, mameluco, roto=.35, semilla=5)
    c.prenda(figura, armazon, "guantes", lambda q: abs(q[0]) - .38, .02, 0, m.liso("guantes", (.75, .22, .03), .7), roto=0, alisar=12)
    c.prenda(figura, armazon, "botas", lambda q: .26 - q[2], .022, 0, m.liso("botas", (.03, .03, .035)), roto=0, alisar=25)
    cinta = m.brillo("cinta", (1, .85, .15), (.95, .6, .03), .8, .5)
    c.prenda(figura, armazon, "cinta", lambda q: min(.03 - abs(q[2] - 1.12), .2 - abs(q[0])), .04, 0, cinta, roto=0)
    amarillo = m.liso("amarillo", (.95, .62, .04), .3)
    casquete((0, -.04, 1.625), (.142, .160, .130), lambda x, y, z: z > .05, amarillo, armazon, "cabeza")
    casquete((0, -.05, 1.635), (.175, .200, .035), lambda x, y, z: z > -.3, amarillo, armazon, "cabeza")
    cobre = m.liso("cobre", (.62, .27, .10), .3, .7)
    hierro = m.liso("hierro", (.12, .13, .15), .5, .4)
    rayo = m.brillo("rayo", (.85, .97, 1.0), (.15, .65, 1.0), 3.4)
    # La mochila: una caja, dos bobinas y una esfera prendida en cada punta
    placa((0, .20, 1.24), (.34, .12, .36), hierro, armazon, "pecho", (4, 0, 0))
    for signo in (-1, 1):
        vara((.13 * signo, .21, 1.38), (.19 * signo, .24, 1.80), .035, hierro, armazon, "pecho")
        for i in range(6):
            bpy.ops.mesh.primitive_torus_add(major_radius=.058, minor_radius=.016, location=((.135 + i * .009) * signo, .213 + i * .004, 1.44 + i * .055),
                                             rotation=(0, math.radians(8 * signo), 0))
            espira = bpy.context.object
            bpy.ops.object.shade_smooth()
            espira.data.materials.append(cobre)
            bpy.context.view_layer.update()
            c.pegar(espira, armazon, "pecho")
        c.bola((.195 * signo, .245, 1.84), .075, rayo, armazon, "pecho")
        c.bola((.45 * signo, -.15, .69), .055, rayo, armazon, "mano.L" if signo > 0 else "mano.R")
    ojos(armazon, rayo, .021)
    return armazon, dict(paso=20, rodilla=28, agachado=8, abierto=6, encorvado=14, mirada=16, brazos=(62, 24), codo=30, vaiven=8, balanceo=10, cabeza_ladeada=0, rengo=0), .92


def sepulturero():
    """Mini jefe: alto y flaco, con capucha y capa rotas, y la pala parada en la mano."""
    figura, armazon = base()
    c.contextura(figura, dict(cadera=.95, panza=.85, pecho=1.15, brazo=.95, antebrazo=1.0, mano=1.5, muslo=.95, pierna=.9, pie=1.25, cuello=1.0, cabeza=1.12))
    vestir(figura, m.piel("piel", (.44, .42, .34), (.22, .20, .15), sangre=.15, pelo=0, semilla=59))
    capa = m.tela("capa", "cotton_jersey", (.23, .17, .11), escala=1.6, mugre=.8, sangre=.05, semilla=4)

    def manto(q):
        cara = math.dist(q, (0, -.17, 1.56)) - .12
        return min(q[2] - .86, cara, q[2] - .92 if abs(q[0]) > .25 else 1)
    c.prenda(figura, armazon, "capa", manto, .035, .05, capa, roto=.6)
    pollera(armazon, capa, 1.05, .22)
    c.prenda(figura, armazon, "botas", lambda q: .3 - q[2], .02, 0, m.liso("botas", (.03, .022, .015)), roto=0, alisar=25)
    tierra = m.liso("tierra", (.10, .065, .035), .95)
    for centro, normal, radio in repartir(16, 31, lambda q: 1.2 < q.z < 1.46 and .06 < abs(q.x) < .24, (.02, .045)):
        c.bola(centro + normal * .03, radio, tierra, armazon, "pecho", .7)
    madera = m.liso("madera", (.30, .17, .07), .6)
    acero = m.liso("acero", (.38, .39, .40), .35, .6)
    vara((-.43, .42, .79), (-.44, -.58, .665), .024, madera, armazon, "mano.R")
    placa((-.44, -.73, .647), (.23, .34, .03), acero, armazon, "mano.R", (7, 0, 0))
    placa((-.43, .44, .79), (.16, .04, .04), madera, armazon, "mano.R", (7, 0, 0))
    luz = m.brillo("luz", (.75, 1, .55), (.25, .9, .15), 2.8)
    ojos(armazon, luz, .021)
    # Un farolito verde en la cintura
    c.bola((.16, -.19, .93), .045, luz, armazon, "cadera", 1.3)
    return armazon, dict(paso=20, rodilla=26, agachado=6, abierto=5, encorvado=26, mirada=22, brazos=(30, 20), brazo_derecho=(58, 20), codo=30, vaiven=6, balanceo=8, cabeza_ladeada=0, rengo=0), .92


# nombre: (función, píxeles de la foto, metros que entran en ella). arte/figuras.py la achica a la mitad
FIGURAS = {
    "fast_zombie": (rapido, 272, 2.15), "slow_zombie": (gordo, 360, 2.15), "explosive_zombie": (explosivo, 292, 2.15),
    "spitter_zombie": (escupidor, 300, 2.15), "buffer_zombie": (potenciador, 312, 2.15), "brood_carrier": (portador, 360, 2.15),
    "bruiser_boss": (aplastador, 680, 2.45), "infector_boss": (infectador, 544, 2.35),
    "leaper_zombie": (saltador, 250, 2.15), "armored_zombie": (blindado, 268, 2.15),
    "stalker_boss": (acechador, 480, 2.35), "scrapper_boss": (chatarrero, 528, 2.35), "night_guard": (sereno, 560, 2.45),
    "hunter_zombie": (cazador, 312, 2.35), "butcher_zombie": (carnicero, 400, 2.25), "electrician_zombie": (electricista, 400, 2.35),
    "digger_zombie": (sepulturero, 400, 2.6),
}


def retrato(destino):
    """Un zombi de frente, de los hombros para arriba: el ícono del juego."""
    escena.limpiar()
    armazon, estilo, _ = gordo()
    c.caminar(armazon, 0, c.ESTILO | estilo | dict(encorvado=6, mirada=4, cabeza_ladeada=11, brazos=(0, 8)))
    escena.ambiente((.62, .68, .78), .3)
    escena.sol((-.5, .8, -.7), 3.6, (1, .93, .8))
    escena.sol((1, -.5, -.3), 4, (1, .32, .16), 8)
    escena.sol((-1, -.6, -.3), 3, (.4, .75, 1), 8)
    escena.camara((0, 0, 1.47), 6, .56, 512)
    escena.foto(destino / "icono.png")


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    global FUENTES
    FUENTES, destino = Path(args[0]), Path(args[1])
    m.PH = FUENTES
    if "icono" in args:
        return retrato(destino)
    prueba = "--prueba" in args
    for nombre in [a for a in args[2:] if a != "--prueba"] or FIGURAS:
        crear, lado, ancho = FIGURAS[nombre]
        escena.limpiar()
        armazon, estilo, centro = crear()
        # Luz pareja de los dos lados: así el reflejo de una dirección no cambia de iluminación
        escena.ambiente((.62, .68, .78), .22)
        escena.sol((0, .75, -1), 2.7, (1, .95, .86))
        escena.sol((.9, -.8, -.75), 1.7, (.62, .76, 1), 8)
        escena.sol((-.9, -.8, -.75), 1.7, (.62, .76, 1), 8)
        eje = bpy.data.objects.new("eje", None)
        bpy.context.scene.collection.objects.link(eje)
        armazon.parent = eje
        escena.camara((0, 0, centro), ELEVACION, ancho, 420 if prueba else lado)
        for direccion in (0, 1, 2, 4) if prueba else range(DIRECCIONES):
            eje.rotation_euler.z = math.radians(45 * direccion)
            for cuadro in (1,) if prueba else range(CUADROS):
                c.caminar(armazon, cuadro / CUADROS, c.ESTILO | estilo)
                escena.foto(destino / f"{nombre}_{direccion}_{cuadro}.png")
        print("LISTO", nombre, flush=True)


main()
