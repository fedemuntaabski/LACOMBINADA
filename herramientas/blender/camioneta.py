"""La camioneta vista desde arriba, y el bidón y la caja de herramientas que se juntan en el piso.

Lo corre herramientas/arte/figuras.py: blender -b -P camioneta.py -- fuentes destino
La trompa apunta a +Y, que en el juego es arriba. Medidas en metros.
"""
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


def rueda(x, y, material):
    cilindro((x, y, .40), .40, .30, material, redondeo=.06)
    for i in range(26):  # tacos
        a = math.tau * i / 26
        for lado in (-1, 1):
            taco = caja((-.075, -.03, -.02), (.075, .03, .02), material, .008)
            taco.location = (x + lado * .075, y + math.cos(a + lado * .06) * .41, .40 + math.sin(a + lado * .06) * .41)
            taco.rotation_euler.x = a + math.pi / 2


def camioneta():
    pintura = chapa("pintura", (.115, .135, .105), oxido=.42, mugre=.45)
    techo = chapa("techo", (.135, .155, .12), oxido=.35, mugre=.35, semilla=4)
    remiendo = chapa("remiendo", (.16, .10, .065), oxido=.9, mugre=.4, semilla=8)
    negro = m.liso("negro", (.018, .018, .02), .65)
    goma = m.liso("goma", (.016, .016, .016), .9)
    acero = chapa("acero", (.055, .058, .06), oxido=.45, mugre=.3, semilla=6)
    vidrio = m.liso("vidrio", (.012, .02, .026), .08)
    sombra = m.liso("sombra", (.004, .004, .004), 1.0)

    # Chasis y ruedas
    caja((-.80, -2.0, .35), (.80, 2.0, .58), sombra, .02)
    for x in (-.86, .86):
        for y in (-1.32, 1.36):
            rueda(x, y, goma)
            caja((x - .19, y - .52, .72), (x + .19, y + .52, .93), negro, .09, (.86, .84))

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
    caja((-.70, -.66, 1.58), (.70, .42, 1.70), techo, .09, (.94, .95))
    for x in (-1, 1):
        cano([(x * .79, .72, 1.08), (x * .67, .42, 1.63)], .038, pintura)
        cano([(x * .79, -.80, 1.08), (x * .67, -.62, 1.63)], .045, pintura)
        cano([(x * .81, -.05, 1.08), (x * .69, -.08, 1.63)], .035, pintura)
        caja((x * .80 - .02, .0, 1.08), (x * .80 + .02, .60, 1.36), remiendo, .015)  # chapa soldada en la ventana
        cano([(x * .84, .56, 1.08), (x * 1.0, .60, 1.16)], .022, negro)
        caja((x * 1.02 - .085, .54, 1.06), (x * 1.02 + .085, .66, 1.28), negro, .04)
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
    traer("old_tyre", (.18, -1.50, .84), .84, (90, 0, 20))
    traer("rusted_wheel_rim_01", (.18, -1.50, .86), .50, (90, 0, 0))
    traer("crowbar_01", (.12, -1.46, 1.04), .95, (0, 90, 38))
    lona = m.tela("lona", "cotton_jersey", (.30, .25, .15), mugre=.6, sangre=.3)
    cilindro((-.56, -1.42, .84), .115, .95, lona, "Y", .05)
    for y in (-1.70, -1.15):
        cano([(-.68, y, .80), (-.63, y, .945), (-.56, y, .968), (-.48, y, .94), (-.44, y, .80)], .013, negro)


def medir():
    bpy.context.view_layer.update()
    esquinas = [o.matrix_world @ Vector(e) for o in bpy.context.scene.objects if o.type in ("MESH", "CURVE") for e in o.bound_box]
    return [[round(f(e[i] for e in esquinas), 2) for i in range(3)] for f in (min, max)]


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    m.PH, destino = Path(args[0]), Path(args[1])
    escena.limpiar()
    camioneta()
    print("MIDE", medir())
    # Casi cenital y pareja: la imagen gira con la camioneta y la luz gira con ella
    escena.ambiente((.70, .76, .85), .55)
    escena.sol((0, -.35, -1), 2.6, (1, .95, .87), 25)
    escena.camara((0, 0, 0), 90, 5.9, 640)
    bpy.context.scene.cycles.samples = 128
    escena.foto(destino / "player.png")
    for nombre, modelo, tamano, giro in (("fuel", "metal_jerrycan_green", 1.0, (0, 0, 24)), ("scrap", "metal_toolbox", 1.0, (0, 0, 18))):
        escena.limpiar()
        traer(modelo, (0, 0, 0), tamano, giro)
        escena.ambiente((.70, .76, .85), .7)
        escena.sol((.3, .7, -1), 4.2, (1, .95, .87))
        escena.camara((0, 0, 0), 48, 1.36, 320)
        escena.foto(destino / f"{nombre}.png")
    print("LISTO camioneta", flush=True)


main()
