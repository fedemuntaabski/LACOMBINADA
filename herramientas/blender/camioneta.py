"""Los vehículos vistos desde arriba, el surtidor y la caja de herramientas que se junta en el piso.

Lo corre herramientas/arte/figuras.py: blender -b -P camioneta.py -- fuentes destino [player car motorcycle armored wheel scrap station]
La trompa apunta a +Y, que en el juego es arriba. Medidas en metros.

Cada vehículo sale en capas, que el juego mueve por separado (scripts/entity/truck_motion.gd): la carrocería, lo de
arriba (`top`: techo, motoquero o torreta) y algo suelto (`load`: la carga, la toma de aire, la horquilla o la pala).
Las ruedas no van en la foto: las pone el juego con la de `wheel`.
"""
import contextlib
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
import escena
import materiales as m


def chapa(nombre, color, oxido=.5, mugre=.5, semilla=0.0, textura="rusty_painted_metal"):
    """Pintura gastada: óxido en manchas y en los cantos, barro abajo y raspones."""
    n = m.Nodos(nombre)
    p = n.nuevo("ShaderNodeNewGeometry").outputs["Position"]
    pintura = n.mezcla(n.rampa(n.ruido(p, 2.2, 5, semilla), .35, .7), color, tuple(c * .62 for c in color))
    pintura = n.mezcla(.35, pintura, n.mezcla(1, n.imagen(m.PH / "metal_plate/Diffuse.jpg", p, .7), color, "MULTIPLY"))
    herrumbre = n.mezcla(.35, n.imagen(m.PH / "rusty_metal_02/Diffuse.jpg", p, .8), (.22, .075, .025))
    canto = n.nuevo("ShaderNodeVectorMath", {0: n.nuevo("ShaderNodeBevel", {"Radius": .035}, samples=6).outputs[0],
                                             1: n.nuevo("ShaderNodeNewGeometry").outputs["Normal"]}, operation="DOT_PRODUCT").outputs["Value"]
    borde = n.cuenta("MULTIPLY", n.rampa(canto, .80, .97, 1, 0), n.rampa(n.ruido(p, 6, 5, 3 + semilla), .38, .55))
    manchas = n.rampa(n.ruido(p, 3.4, 8, 11 + semilla), .66 - oxido * .16, .70 - oxido * .16)
    cuanto = n.cuenta("MAXIMUM", manchas, n.cuenta("MULTIPLY", borde, .85))
    color_final = n.mezcla(cuanto, pintura, herrumbre)
    raya = n.rampa(n.ruido(n.nuevo("ShaderNodeMapping", {"Vector": p, "Scale": (9, .8, 1), "Rotation": (0, 0, .3)}).outputs[0], 5, 6, 30 + semilla), .66, .70, 0, .45)
    color_final = n.mezcla(raya, color_final, (.32, .33, .31))
    color_final = n.mezcla(n.rampa(n.ruido(p, 1.7, 8, 50 + semilla), .42, .75, 0, mugre), color_final, (.045, .034, .024))
    # Sangre salpicada de la trompa hacia atrás
    adelante = n.rampa(n.nuevo("ShaderNodeSeparateXYZ", {0: p}).outputs[1], .7, 2.3, 0, .085)
    color_final = n.mezcla(n.rampa(n.cuenta("ADD", n.ruido(p, 5.5, 8, 70), adelante), .635, .665, 0, .9), color_final, m.SANGRE)
    n.poner(n.piel.inputs["Base Color"], color_final)
    n.poner(n.piel.inputs["Metallic"], .15)
    n.poner(n.piel.inputs["Roughness"], n.mezcla(cuanto, (.42, .42, .42), (.9, .9, .9)))
    n.poner(n.piel.inputs["Normal"], n.nuevo("ShaderNodeBump", {"Height": n.cuenta("ADD", n.ruido(p, 5), n.cuenta("MULTIPLY", cuanto, -.25)),
                                                                 "Strength": .3, "Distance": .05}).outputs[0])
    return n.material


def caja(desde, hasta, material, redondeo=.05, arriba=(1, 1), corre=(0, 0)):
    """Caja de esquinas redondeadas. `arriba` angosta la cara de arriba y `corre` la desplaza."""
    centro = (Vector(desde) + Vector(hasta)) / 2
    bpy.ops.mesh.primitive_cube_add(size=1, location=centro)
    objeto = bpy.context.object
    for v in objeto.data.vertices:
        v.co = Vector([v.co[i] * (hasta[i] - desde[i]) for i in range(3)])
        if v.co.z > 0:
            v.co.x, v.co.y = v.co.x * arriba[0] + corre[0], v.co.y * arriba[1] + corre[1]
    if redondeo:
        bisel = objeto.modifiers.new("bisel", "BEVEL")
        bisel.width, bisel.segments, bisel.limit_method = redondeo, 4, "NONE"
    bpy.ops.object.shade_auto_smooth(angle=math.radians(50))
    objeto.data.materials.append(material)
    return objeto


def cano(lugares, radio, material):
    """Caño que pasa por los puntos dados, con las curvas redondeadas."""
    curva = bpy.data.curves.new("cano", "CURVE")
    curva.dimensions, curva.bevel_depth, curva.bevel_resolution = "3D", radio, 3
    tira = curva.splines.new("POLY")
    tira.points.add(len(lugares) - 1)
    for punto, lugar in zip(tira.points, lugares):
        punto.co = (*lugar, 1)
    objeto = bpy.data.objects.new("cano", curva)
    bpy.context.scene.collection.objects.link(objeto)
    objeto.data.materials.append(material)
    return objeto


def cilindro(centro, radio, largo, material, eje="X", redondeo=.03):
    giro = {"X": (0, math.pi / 2, 0), "Y": (math.pi / 2, 0, 0), "Z": (0, 0, 0)}[eje]
    bpy.ops.mesh.primitive_cylinder_add(vertices=40, radius=radio, depth=largo, location=centro, rotation=giro)
    objeto = bpy.context.object
    if redondeo:
        bisel = objeto.modifiers.new("bisel", "BEVEL")
        bisel.width, bisel.segments = redondeo, 3
    bpy.ops.object.shade_auto_smooth(angle=math.radians(50))
    objeto.data.materials.append(material)
    return objeto


def traer(nombre, lugar, tamano, giro=(0, 0, 0)):
    """Modelo de Poly Haven llevado a `tamano` metros de largo y centrado en `lugar`."""
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(m.PH / nombre / f"{nombre}.gltf"))
    nuevos = [o for o in bpy.data.objects if o not in antes]
    bpy.context.view_layer.update()
    esquinas = [o.matrix_world @ Vector(e) for o in nuevos if o.type == "MESH" for e in o.bound_box]
    bajo, alto = [Vector([f(e[i] for e in esquinas) for i in range(3)]) for f in (min, max)]
    eje = bpy.data.objects.new(nombre, None)
    bpy.context.scene.collection.objects.link(eje)
    eje.location = (bajo + alto) / 2
    bpy.context.view_layer.update()
    for o in nuevos:
        if o.parent is None:
            matriz = o.matrix_world.copy()
            o.parent = eje
            o.matrix_world = matriz
    eje.scale = (tamano / max(alto - bajo),) * 3
    eje.location, eje.rotation_euler = lugar, [math.radians(g) for g in giro]
    return eje


CAPAS = {}


@contextlib.contextmanager
def capa(nombre):
    """Lo que se dibuje adentro va en esa capa."""
    antes = set(bpy.data.objects)
    yield
    CAPAS.setdefault(nombre, set()).update(o for o in bpy.data.objects if o not in antes)


TACOS, CUADROS_RUEDA = 12, 4


def ruedas():
    """La misma rueda en cuatro momentos: entre el primero y el que sigue al último avanza justo un taco."""
    goma = m.liso("goma", (.010, .010, .010), .95)
    taco_gastado = m.liso("taco", (.040, .036, .030), .85)
    for cuadro in range(CUADROS_RUEDA):
        x = (cuadro - (CUADROS_RUEDA - 1) / 2) * .45
        cilindro((x, 0, .40), .385, .29, goma, redondeo=.06)
        for i in range(TACOS):
            for lado in (-1, 1):
                a = math.tau * (i + cuadro / CUADROS_RUEDA + (lado > 0) * .5) / TACOS
                taco = caja((-.066, -.058, -.03), (.066, .058, .03), taco_gastado, .012)
                taco.location = (x + lado * .076, math.cos(a) * .392, .40 + math.sin(a) * .392)
                taco.rotation_euler = (a - math.pi / 2, 0, 0)


def camioneta():
    pintura = chapa("pintura", (.115, .135, .105), oxido=.42, mugre=.45)
    techo = chapa("techo", (.135, .155, .12), oxido=.35, mugre=.35, semilla=4)
    remiendo = chapa("remiendo", (.16, .10, .065), oxido=.9, mugre=.4, semilla=8)
    negro = m.liso("negro", (.018, .018, .02), .65)
    acero = chapa("acero", (.055, .058, .06), oxido=.45, mugre=.3, semilla=6)
    vidrio = m.liso("vidrio", (.012, .02, .026), .08)
    sombra = m.liso("sombra", (.004, .004, .004), 1.0)

    # Chasis y guardabarros: las ruedas asoman para afuera
    caja((-.80, -2.0, .35), (.80, 2.0, .58), sombra, .02)
    for x in (-.83, .83):
        for y in (-1.32, 1.36):
            caja((x - .13, y - .47, .72), (x + .13, y + .47, .93), negro, .07, (.86, .84))

    # Trompa: laterales, capó con nervios y tomas de aire
    caja((-.84, .72, .55), (.84, 2.02, 1.0), pintura, .10, (.93, .97), (0, -.02))
    caja((-.66, .80, .97), (.66, 1.93, 1.07), pintura, .05, (.94, .96))
    caja((-.24, .92, 1.05), (.24, 1.72, 1.13), pintura, .045, (.82, .9))
    for i in range(5):
        caja((-.15, 1.16 + i * .085, 1.115), (.15, 1.195 + i * .085, 1.14), sombra, .008)
    for x in (-.47, .47):
        caja((x - .025, .9, 1.055), (x + .025, 1.84, 1.085), pintura, .012)
        caja((x - .06, 1.80, 1.05), (x + .06, 1.86, 1.10), negro, .015)  # trabas del capó
    caja((-.80, .70, .98), (.80, .80, 1.03), sombra, .02)  # canaleta del parabrisas
    for x in (-.32, .22):
        cano([(x, .77, 1.06), (x + .30, .62, 1.22)], .012, negro)  # limpiaparabrisas

    # Cabina: vidrio inclinado, techo, parantes y puertas
    caja((-.86, -.86, .55), (.86, .76, 1.08), pintura, .09, (.97, .99))
    caja((-.80, -.82, 1.05), (.80, .74, 1.62), vidrio, .05, (.84, .66), (0, -.06))
    with capa("top"):
        caja((-.70, -.66, 1.58), (.70, .42, 1.70), techo, .09, (.94, .95))
    for x in (-1, 1):
        cano([(x * .79, .72, 1.08), (x * .67, .42, 1.63)], .038, pintura)
        cano([(x * .79, -.80, 1.08), (x * .67, -.62, 1.63)], .045, pintura)
        cano([(x * .81, -.05, 1.08), (x * .69, -.08, 1.63)], .035, pintura)
        caja((x * .80 - .02, .0, 1.08), (x * .80 + .02, .60, 1.36), remiendo, .015)  # chapa soldada en la ventana
        cano([(x * .84, .56, 1.08), (x * 1.0, .60, 1.16)], .022, negro)
        caja((x * 1.02 - .085, .54, 1.06), (x * 1.02 + .085, .66, 1.28), negro, .04)
    with capa("top"):
        caja((-.62, .30, 1.695), (-.18, .02, 1.71), remiendo, .01)

    # Caja de carga: piso acanalado, paredes y portón
    caja((-.80, -2.04, .60), (.80, -.84, .70), acero, .01)
    for i in range(9):
        x = -.64 + i * .16
        caja((x - .03, -1.98, .69), (x + .03, -.90, .73), acero, .015)
    for x in (-1, 1):
        caja((min(x * .74, x * .87), -2.06, .55), (max(x * .74, x * .87), -.84, 1.12), pintura, .045)
        cano([(x * .805, -2.0, 1.14), (x * .805, -.90, 1.14)], .026, negro)
    caja((-.84, -.96, .60), (.84, -.86, 1.14), pintura, .035)
    caja((-.84, -2.13, .55), (.84, -2.02, 1.10), pintura, .035)
    caja((-.86, -2.30, .48), (.86, -2.15, .62), acero, .04)
    rojo = m.brillo("rojo", (.65, .03, .015), (.3, .008, .005), .2)
    for x in (-1, 1):
        caja((x * .79 - .07, -2.165, .82), (x * .79 + .07, -2.09, 1.06), rojo, .02)

    # Defensa, malacate y faros
    faro = m.brillo("faro", (1.0, .93, .72), (.62, .50, .30), .25)
    caja((-.88, 2.02, .48), (.88, 2.20, .70), acero, .05)
    cano([(-.52, 2.16, .55), (-.52, 2.30, .74), (-.46, 2.28, 1.02), (.46, 2.28, 1.02), (.52, 2.30, .74), (.52, 2.16, .55)], .042, acero)
    cano([(-.80, 2.12, .66), (-.72, 2.27, .82), (.72, 2.27, .82), (.80, 2.12, .66)], .036, acero)
    for x in (-.18, .18):
        cano([(x, 2.29, .66), (x, 2.28, 1.02)], .028, acero)
    cilindro((0, 2.14, .78), .07, .42, negro)
    for x in (-1, 1):
        caja((x * .67 - .12, 1.93, .72), (x * .67 + .12, 2.05, .95), faro, .04)
        cilindro((x * .27, 2.34, .94), .075, .05, faro, "Y", .01)

    # Portaequipaje con carga y barra de luces
    with capa("top"):
        for x in (-.60, .60):
            cano([(x, -.60, 1.80), (x, .40, 1.80)], .024, negro)
            for y in (-.55, .35):
                cano([(x, y, 1.80), (x * 1.04, y, 1.66)], .018, negro)
        for y in (-.60, -.35, -.10, .15, .40):
            cano([(-.60, y, 1.80), (.60, y, 1.80)], .02, negro)
        caja((-.56, .40, 1.76), (.56, .47, 1.85), negro, .02)
        for i in range(4):
            cilindro((-.42 + i * .28, .475, 1.81), .062, .05, faro, "Y", .012)
        traer("metal_jerrycan_green", (-.36, -.30, 1.90), .46, (90, 0, 90))
        traer("metal_jerrycan_green", (.05, -.33, 1.90), .46, (90, 0, 96))
        traer("metal_toolbox", (.38, -.12, 1.90), .46, (0, 0, 84))

    # En la caja: rueda de auxilio, barreta y una lona enrollada
    with capa("load"):
        traer("old_tyre", (.18, -1.50, .84), .84, (90, 0, 20))
        traer("rusted_wheel_rim_01", (.18, -1.50, .86), .50, (90, 0, 0))
        traer("crowbar_01", (.12, -1.46, 1.04), .95, (0, 90, 38))
        lona = m.tela("lona", "cotton_jersey", (.30, .25, .15), mugre=.6, sangre=.3)
        cilindro((-.56, -1.42, .84), .115, .95, lona, "Y", .05)
        for y in (-1.70, -1.15):
            cano([(-.68, y, .80), (-.63, y, .945), (-.56, y, .968), (-.48, y, .94), (-.44, y, .80)], .013, negro)


def esfera(centro, radio, material, escala=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=18, radius=radio, location=centro)
    objeto = bpy.context.object
    objeto.scale = escala
    bpy.ops.object.shade_smooth()
    objeto.data.materials.append(material)
    return objeto


def bulones(lugares, z, material, radio=.028):
    """Cabezas de bulón apoyadas a la altura `z`."""
    for x, y in lugares:
        cilindro((x, y, z), radio, .03, material, "Z", 0)


def auto():
    """Auto deportivo viejo: bajo, angosto y de trompa larga."""
    pintura = chapa("bordo", (.23, .035, .035), oxido=.38, mugre=.4, semilla=2)
    techo = chapa("techo", (.26, .045, .04), oxido=.32, mugre=.3, semilla=5)
    remiendo = chapa("remiendo", (.17, .12, .08), oxido=.85, mugre=.35, semilla=8)
    acero = chapa("acero", (.07, .073, .075), oxido=.45, mugre=.3, semilla=6)
    negro = m.liso("negro", (.018, .018, .02), .6)
    vidrio = m.liso("vidrio", (.012, .02, .026), .08)
    sombra = m.liso("sombra", (.004, .004, .004), 1.0)
    faro = m.brillo("faro", (1.0, .93, .72), (.62, .50, .30), .25)
    rojo = m.brillo("rojo", (.65, .03, .015), (.3, .008, .005), .2)

    caja((-.68, -1.9, .25), (.68, 1.9, .5), sombra, .02)
    for x in (-.69, .69):
        for y in (-1.22, 1.26):
            caja((x - .13, y - .46, .62), (x + .13, y + .46, .82), pintura, .08, (.8, .78))
    # Carrocería con cintura: trompa, cabina y cola
    caja((-.76, .45, .35), (.76, 2.02, .80), pintura, .13, (.90, .95), (0, -.03))
    caja((-.70, -.85, .35), (.70, .55, .82), pintura, .09, (.96, 1))
    caja((-.76, -2.02, .35), (.76, -.70, .80), pintura, .13, (.90, .95), (0, .03))
    # Capó con dos franjas gastadas y la toma de aire
    caja((-.56, .62, .78), (.56, 1.86, .85), pintura, .04, (.92, .97))
    crema = chapa("crema", (.42, .36, .25), oxido=.5, mugre=.5, semilla=9)
    for x in (-.36, .36):
        caja((x - .06, .66, .845), (x + .06, 1.82, .858), crema, .004)
        caja((x - .06, -1.88, .845), (x + .06, -1.28, .858), crema, .004)
    with capa("load"):
        caja((-.22, .84, .84), (.22, 1.44, 1.04), acero, .05, (.78, .84))
        caja((-.17, 1.34, .88), (.17, 1.46, 1.0), sombra, .02)
        for y in (.96, 1.08, 1.20):
            caja((-.13, y - .025, 1.03), (.13, y + .025, 1.052), sombra, .008)
    # Cabina: parabrisas, techo, luneta y chapas soldadas
    caja((-.66, -1.05, .78), (.66, .62, 1.22), vidrio, .05, (.80, .52), (0, -.10))
    with capa("top"):
        caja((-.55, -.76, 1.18), (.55, .16, 1.29), techo, .07, (.93, .94))
    for x in (-1, 1):
        cano([(x * .64, .58, .82), (x * .52, .14, 1.23)], .034, pintura)
        cano([(x * .64, -1.02, .82), (x * .52, -.72, 1.23)], .045, pintura)
        caja((x * .63 - .035, -.62, .84), (x * .63 + .035, .02, 1.12), remiendo, .015)
        caja((x * .80 - .07, .36, .84), (x * .80 + .07, .47, .98), negro, .03)
    for y in (.30, .44):
        cano([(-.56, y, 1.22 - (y - .16) * .8), (.56, y, 1.22 - (y - .16) * .8)], .022, acero)
    caja((-.40, -.98, 1.02), (.10, -.78, 1.10), remiendo, .01)
    with capa("top"):
        caja((.10, -.55, 1.285), (.42, -.20, 1.30), remiendo, .01)
        bulones([(.14, -.51), (.38, -.51), (.14, -.24), (.38, -.24)], 1.305, acero, .02)
    # Cola: tapa del baúl y alerón
    caja((-.55, -1.92, .78), (.55, -1.22, .85), pintura, .04, (.95, .96))
    caja((-.68, -2.06, .96), (.68, -1.88, 1.0), acero, .02)
    for x in (-.5, .5):
        caja((x - .03, -2.0, .80), (x + .03, -1.92, .97), negro, .01)
        caja((x - .16, -2.08, .56), (x + .16, -2.0, .72), rojo, .02)
        cilindro((x * .7, -2.12, .36), .05, .22, acero, "Y", .01)
    # Paragolpes de caños y faros
    for z, y in ((.46, 2.16), (.68, 2.14)):
        cano([(-.74, 1.90, z), (-.58, y, z), (.58, y, z), (.74, 1.90, z)], .042, acero)
    for x in (-.30, 0, .30):
        cano([(x, 2.16, .44), (x, 2.14, .70)], .028, acero)
    for x in (-.52, .52):
        caja((x - .13, 1.92, .58), (x + .13, 2.05, .76), faro, .04)


def moto():
    """Moto chopper con su motoquero: exagerada de ancho para que se lea de lejos."""
    pintura = chapa("tanque", (.30, .10, .025), oxido=.35, mugre=.3, semilla=2)
    acero = chapa("acero", (.20, .20, .20), oxido=.4, mugre=.25, semilla=6)
    negro = m.liso("negro", (.02, .02, .022), .55)
    cuero = m.liso("cuero", (.075, .042, .024), .5)
    campera = m.liso("campera", (.045, .036, .032), .42)
    jean = m.liso("jean", (.045, .065, .10), .9)
    casco = chapa("casco", (.62, .55, .40), oxido=.12, mugre=.15, semilla=3)
    guante = m.liso("guante", (.10, .06, .035), .7)
    faro = m.brillo("faro", (1.0, .93, .72), (.62, .50, .30), .25)
    rojo = m.brillo("rojo", (.65, .03, .015), (.3, .008, .005), .2)

    # Guardabarros cortos, que dejan ver las ruedas
    caja((-.17, -1.12, .62), (.17, -.55, .74), pintura, .06, (.8, .85))
    # Horquilla y faro: doblan con la rueda de adelante
    with capa("load"):
        caja((-.10, .74, .64), (.10, 1.0, .73), pintura, .05, (.8, .8))
        for x in (-.13, .13):
            cano([(x, 1.02, .34), (x, .55, .95)], .035, acero)
        cilindro((0, .72, .88), .11, .14, negro, "Y", .03)
        cilindro((0, .80, .88), .09, .03, faro, "Y", .01)
    # Manubrio ancho: va con los brazos del motoquero
    with capa("top"):
        cano([(-.47, .30, 1.06), (-.36, .42, 1.08), (-.12, .52, 1.0), (.12, .52, 1.0), (.36, .42, 1.08), (.47, .30, 1.06)], .032, acero)
        for x in (-1, 1):
            cano([(x * .30, .46, 1.08), (x * .37, .56, 1.18)], .012, negro)
            esfera((x * .38, .57, 1.18), .055, negro, (1.2, .6, 1))
    # Motor en V, tanque, asiento y escapes
    caja((-.24, -.30, .25), (.24, .36, .55), negro, .05)
    for y in (-.02, .24):
        cilindro((0, y, .52), .10, .56, acero, "X", .02)
        for x in (-.24, -.18, .18, .24):
            cilindro((x, y, .52), .125, .02, negro, "X", 0)
    esfera((0, .28, .78), .22, pintura, (.85, 1.35, .62))
    caja((-.17, -.62, .66), (.17, .02, .78), cuero, .06)
    for x in (-1, 1):
        cano([(x * .24, .24, .42), (x * .32, -.1, .34), (x * .31, -1.15, .36)], .045, acero)
        # Alforjas con su correa
        caja((x * .31 - .12, -1.02, .40), (x * .31 + .12, -.55, .74), cuero, .06, (.9, .92))
        caja((x * .31 - .10, -.82, .735), (x * .31 + .10, -.77, .75), negro, .006)
    traer("metal_jerrycan_green", (0, -.98, .86), .42, (90, 0, 90))
    caja((-.10, -1.16, .72), (.10, -1.10, .78), rojo, .02)
    # Motoquero: piernas, espalda, brazos al manubrio y casco
    for x in (-1, 1):
        cano([(x * .12, -.38, .84), (x * .30, .08, .82)], .088, jean)
        cano([(x * .30, .08, .82), (x * .31, .02, .40)], .072, jean)
        esfera((x * .30, .09, .83), .092, jean)
        caja((x * .32 - .055, -.06, .30), (x * .32 + .055, .22, .42), negro, .04)
    with capa("top"):
        motoquero(campera, guante, casco, pintura, negro)


def motoquero(campera, guante, casco, pintura, negro):
    """De la cintura para arriba, que se inclina aparte."""
    for x in (-1, 1):
        esfera((x * .235, -.12, 1.24), .115, campera)
        cano([(x * .235, -.12, 1.24), (x * .42, .08, 1.15)], .075, campera)
        esfera((x * .42, .08, 1.15), .077, campera)
        cano([(x * .42, .08, 1.15), (x * .43, .32, 1.09)], .062, campera)
        esfera((x * .43, .34, 1.09), .072, guante)
    esfera((0, -.26, 1.08), .27, campera, (.98, 1.05, .85))
    caja((-.14, -.48, 1.24), (.14, -.24, 1.31), pintura, .02, (.9, .9))  # parche de la espalda
    esfera((0, .04, 1.42), .20, casco, (.95, 1.12, 1))
    caja((-.03, -.14, 1.55), (.03, .16, 1.60), pintura, .012)
    esfera((0, .17, 1.42), .15, negro, (1.0, 1.0, .75))


# Dónde está el eje de la torreta, a lo largo
TORRETA = -.66


def blindado():
    """Camión blindado con topadora: ancho, cuadrado y lleno de bulones."""
    pintura = chapa("arena", (.23, .19, .12), oxido=.38, mugre=.42, semilla=2)
    placa = chapa("placa", (.16, .155, .13), oxido=.45, mugre=.35, semilla=7)
    remiendo = chapa("remiendo", (.17, .10, .06), oxido=.9, mugre=.4, semilla=8)
    acero = chapa("acero", (.085, .088, .09), oxido=.5, mugre=.3, semilla=6)
    clavo = m.liso("clavo", (.20, .19, .17), .5)
    negro = m.liso("negro", (.018, .018, .02), .65)
    vidrio = m.liso("vidrio", (.012, .02, .026), .08)
    sombra = m.liso("sombra", (.004, .004, .004), 1.0)
    faro = m.brillo("faro", (1.0, .93, .72), (.62, .50, .30), .25)

    caja((-.85, -2.6, .35), (.85, 2.3, .62), sombra, .02)
    # Trompa blindada, con rejilla
    caja((-.90, 1.10, .55), (.90, 2.28, 1.22), pintura, .08, (.90, .94), (0, -.03))
    caja((-.62, 1.24, 1.20), (.62, 2.10, 1.28), placa, .03)
    for i in range(6):
        caja((-.34, 1.42 + i * .10, 1.27), (.34, 1.46 + i * .10, 1.30), sombra, .008)
    bulones([(x, y) for x in (-.54, .54) for y in (1.32, 1.67, 2.02)], 1.285, clavo)
    for x in (-1, 1):
        caja((x * .93 - .14, .97, .85), (x * .93 + .14, 1.93, 1.0), pintura, .05, (.9, .9))
    # Cabina: parabrisas partido con rendija
    caja((-1.0, .10, .55), (1.0, 1.14, 1.35), pintura, .06)
    caja((-.88, .14, 1.32), (.88, 1.10, 1.75), vidrio, .04, (.92, .72), (0, -.08))
    caja((-.86, .06, 1.72), (.86, .80, 1.84), pintura, .05)
    for x in (-.80, 0, .80):
        cano([(x, 1.10, 1.36), (x * .94, .78, 1.76)], .04, placa)
    caja((-.78, .86, 1.60), (.78, .93, 1.68), acero, .01)
    # Caja blindada con chapas atornilladas en el techo
    caja((-1.06, -2.66, .60), (1.06, .10, 1.95), pintura, .07, (.95, .985))
    for i, (x0, y0, x1, y1) in enumerate(((-.94, -.92, -.05, -.02), (.02, -.90, .94, -.04), (-.94, -1.72, -.50, -.98), (.50, -1.72, .94, -.98), (-.94, -2.56, .02, -1.80), (.08, -2.54, .94, -1.80))):
        caja((x0, y0, 1.94), (x1, y1, 1.985), (placa, pintura, remiendo, placa, placa, pintura)[i], .012)
        bulones([(x, y) for x in (x0 + .07, x1 - .07) for y in (y0 + .07, y1 - .07)], 1.995, clavo)
    for x in (-1, 1):
        caja((x * 1.09 - .04, -2.5, .80), (x * 1.09 + .04, -.10, 1.55), placa, .015)
        bulones([(x * 1.09, -2.35 + i * .43) for i in range(6)], 1.56, clavo, .024)
        caja((x * 1.10 - .07, .82, 1.30), (x * 1.10 + .07, .94, 1.52), negro, .03)
    # Torreta giratoria: aro fijo en el techo, y arriba el escudo, la escotilla y el pico del lanzallamas
    cilindro((0, TORRETA, 2.0), .50, .10, acero, "Z", .03)
    bulones([(math.cos(i * math.tau / 10) * .45, TORRETA + math.sin(i * math.tau / 10) * .45) for i in range(10)], 2.06, clavo, .024)
    with capa("top"):
        cilindro((0, TORRETA, 2.12), .40, .16, placa, "Z", .04)
        caja((-.30, TORRETA + .20, 2.05), (.30, TORRETA + .46, 2.24), pintura, .04, (.86, .8))
        cilindro((0, TORRETA - .08, 2.22), .23, .05, sombra, "Z", .01)
        cilindro((0, TORRETA - .12, 2.245), .19, .04, pintura, "Z", .015)
        cano([(-.08, TORRETA - .12, 2.29), (.08, TORRETA - .12, 2.29)], .018, negro)
        cilindro((.31, TORRETA - .20, 2.24), .085, .34, remiendo, "Y", .03)  # tanquecito de nafta
        cano([(.31, TORRETA - .02, 2.24), (.27, TORRETA + .20, 2.26), (.08, TORRETA + .40, 2.26)], .022, negro)
    with capa("top_sin_sombra"):
        cilindro((0, TORRETA + .66, 2.18), .062, .52, acero, "Y", .01)
        cilindro((0, TORRETA + .92, 2.18), .092, .16, negro, "Y", .02)
    # Rueda de auxilio y bidones sobre el techo
    traer("old_tyre", (-.44, -2.16, 2.09), .78, (90, 0, 20))
    traer("rusted_wheel_rim_01", (-.44, -2.16, 2.10), .46, (90, 0, 0))
    traer("metal_jerrycan_green", (.36, -2.18, 2.08), .50, (90, 0, 90))
    traer("metal_jerrycan_green", (.70, -2.18, 2.08), .50, (90, 0, 96))
    # Topadora en cuña, con cuchilla y brazos
    with capa("load"):
        topadora(acero, clavo, negro)
    for x in (-1, 1):
        caja((x * .70 - .13, 2.16, .95), (x * .70 + .13, 2.28, 1.12), faro, .03)


def topadora(acero, clavo, negro):
    for x in (-1, 1):
        hoja = caja((-.62, -.05, -.32), (.62, .05, .32), acero, .02)
        hoja.location, hoja.rotation_euler = (x * .56, 2.55, .62), (.55, 0, -x * .22)
        filo = caja((-.62, -.03, -.05), (.62, .03, .05), clavo, .01)
        filo.location, filo.rotation_euler = (x * .56, 2.74, .34), (.55, 0, -x * .22)
        cano([(x * .72, 2.10, .60), (x * .72, 2.50, .60)], .06, negro)
    caja((-.05, 2.50, .35), (.05, 2.80, .92), acero, .02)


def surtidor():
    """Puesto de combustible: tanque acostado, surtidor viejo, manguera y barriles sobre cemento."""
    cemento = chapa("cemento", (.30, .29, .26), oxido=.05, mugre=.6, semilla=1)
    tanque = chapa("tanque", (.30, .13, .055), oxido=.65, mugre=.35, semilla=3)
    maquina = chapa("maquina", (.42, .06, .035), oxido=.4, mugre=.3, semilla=5)
    barril = chapa("barril", (.08, .15, .17), oxido=.5, mugre=.35, semilla=9)
    acero = chapa("acero", (.10, .10, .10), oxido=.5, mugre=.3, semilla=6)
    amarillo = chapa("amarillo", (.62, .38, .03), oxido=.2, mugre=.35, semilla=4)
    negro = m.liso("negro", (.018, .018, .02), .6)
    crema = m.liso("crema", (.50, .46, .36), .6)
    ambar = m.brillo("ambar", (1.0, .50, .06), (1.0, .32, .02), 5.0)

    caja((-1.5, -1.05, -.05), (1.5, 1.05, .14), cemento, .04)
    for i in range(12):  # franja de advertencia en el borde de adelante
        x = -1.44 + i * .24
        caja((x, -1.07, -.03), (x + .24, -.92, .155), amarillo if i % 2 else negro, .008)
    # Tanque sobre dos caballetes, con zunchos y boca
    cilindro((-.12, .48, 1.0), .50, 2.1, tanque, "X", .10)
    for x in (-.82, .58):
        cilindro((x, .48, 1.0), .52, .08, acero, "X", .01)
        caja((x - .07, .08, .12), (x + .07, .88, .62), acero, .02)
    cilindro((-.12, .48, 1.53), .13, .12, acero, "Z", .02)
    # Surtidor con visor, cartel y manguera
    caja((.42, -.62, .13), (.94, -.22, 1.22), maquina, .05)
    caja((.49, -.645, .80), (.87, -.60, 1.10), crema, .015)
    caja((.53, -.655, .92), (.83, -.63, 1.03), negro, .006)
    caja((.46, -.56, 1.20), (.90, -.28, 1.42), crema, .05)
    cano([(.94, -.42, .95), (1.10, -.50, .98), (1.18, -.62, .60), (1.12, -.74, .24), (.80, -.82, .19), (.45, -.80, .19), (.30, -.70, .30), (.36, -.52, .62), (.42, -.44, .74)], .035, negro)
    cano([(.68, -.22, .4), (.68, .10, .4), (.50, .30, .6)], .04, acero)
    # Barriles y bidón
    for x, y, material in ((-1.10, -.38, barril), (-.62, -.52, tanque)):
        cilindro((x, y, .50), .25, .72, material, "Z", .02)
        for z in (.32, .62, .85):
            cilindro((x, y, z), .262, .03, material, "Z", .008)
        cilindro((x + .10, y, .87), .04, .03, negro, "Z", .005)
    traer("metal_jerrycan_green", (-.18, -.60, .36), .46, (0, 0, 24))
    # Poste con la lámpara
    cano([(1.28, .55, .10), (1.28, .55, 1.75), (1.12, .40, 1.88)], .045, acero)
    cilindro((1.10, .38, 1.90), .17, .06, negro, "Z", .02)
    esfera((1.10, .38, 1.80), .14, ambar)
    luz = bpy.data.lights.new("lampara", "POINT")
    luz.energy, luz.color, luz.shadow_soft_size = 45, (1, .50, .12), .15
    foco = bpy.data.objects.new("lampara", luz)
    foco.location = (1.0, .0, 1.75)
    bpy.context.scene.collection.objects.link(foco)


def medir():
    bpy.context.view_layer.update()
    esquinas = [o.matrix_world @ Vector(e) for o in bpy.context.scene.objects if o.type in ("MESH", "CURVE") for e in o.bound_box]
    return [[round(f(e[i] for e in esquinas), 2) for i in range(3)] for f in (min, max)]


# Cuántos metros entran en la foto. La moto va más grande que las demás, para que se lea.
VEHICULOS = {"player": (camioneta, 5.9), "car": (auto, 5.9), "motorcycle": (moto, 4.4), "armored": (blindado, 6.1)}


def retratar(archivo, capa_, muestras):
    """Una capa sola: las otras no se ven, pero siguen haciéndole sombra."""
    for objeto in bpy.data.objects:
        if objeto.type not in ("MESH", "CURVE"):
            continue
        suya = next((nombre for nombre, objetos in CAPAS.items() if objeto in objetos), "")
        objeto.visible_camera = suya.removesuffix("_sin_sombra") == capa_
        if suya.endswith("_sin_sombra") and capa_ == "":
            objeto.hide_render = True
        elif suya.endswith("_sin_sombra"):
            objeto.hide_render = False
    bpy.context.scene.cycles.samples = muestras
    escena.foto(archivo)


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    m.PH, destino = Path(args[0]), Path(args[1])
    pedidas = args[2:]  # sin nombres, van todas
    for nombre, (dibujar, metros) in VEHICULOS.items():
        if pedidas and nombre not in pedidas:
            continue
        escena.limpiar()
        CAPAS.clear()
        dibujar()
        print("MIDE", nombre, medir())
        # Casi cenital y pareja: la imagen gira con el vehículo y la luz gira con ella
        escena.ambiente((.70, .76, .85), .55)
        escena.sol((0, -.35, -1), 2.6, (1, .95, .87), 25)
        escena.camara((0, 0, 0), 90, metros, 640)
        for capa_ in ("", "top", "load"):
            retratar(destino / f"{nombre}{'_' * bool(capa_)}{capa_}.png", capa_, 128 if nombre == "player" else 64)
    if not pedidas or "wheel" in pedidas:
        escena.limpiar()
        ruedas()
        escena.ambiente((.70, .76, .85), .6)
        escena.sol((0, -.35, -1), 3.0, (1, .95, .87), 25)
        escena.camara((0, 0, 0), 90, 2.4, 640)
        escena.foto(destino / "wheel.png")
    if not pedidas or "scrap" in pedidas:
        escena.limpiar()
        traer("metal_toolbox", (0, 0, 0), 1.0, (0, 0, 18))
        escena.ambiente((.70, .76, .85), .7)
        escena.sol((.3, .7, -1), 4.2, (1, .95, .87))
        escena.camara((0, 0, 0), 48, 1.36, 320)
        escena.foto(destino / "scrap.png")
    if not pedidas or "station" in pedidas:
        escena.limpiar()
        surtidor()
        escena.ambiente((.70, .76, .85), .7)
        escena.sol((.3, .7, -1), 4.2, (1, .95, .87))
        escena.camara((0, 0, .62), 48, 3.5, 400)
        bpy.context.scene.cycles.samples = 48
        escena.foto(destino / "station.png")
    print("LISTO camioneta", flush=True)


main()
