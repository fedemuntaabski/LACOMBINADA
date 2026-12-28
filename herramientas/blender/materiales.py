"""Materiales de las figuras: piel podrida, tela, metal pintado y cosas que brillan. Las texturas son de Poly Haven (CC0)."""
import bpy

PH = None  # carpeta de las texturas; la pone el programa principal


class Nodos:
    """Atajos para armar un material sin repetir."""

    def __init__(self, nombre):
        self.material = bpy.data.materials.new(nombre)
        self.material.use_nodes = True
        self.arbol = self.material.node_tree
        self.piel = next(n for n in self.arbol.nodes if n.type == "BSDF_PRINCIPLED")

    def nuevo(self, tipo, entradas=None, **propiedades):
        nodo = self.arbol.nodes.new(tipo)
        for clave, valor in propiedades.items():
            setattr(nodo, clave, valor)
        for clave, valor in (entradas or {}).items():
            self.poner(nodo.inputs[clave], valor)
        return nodo

    def poner(self, entrada, valor):
        if isinstance(valor, bpy.types.NodeSocket):
            self.arbol.links.new(valor, entrada)
        else:
            entrada.default_value = (*valor, 1) if isinstance(valor, tuple) and len(valor) == 3 and entrada.type == "RGBA" else valor

    def reposo(self):
        return self.nuevo("ShaderNodeAttribute", attribute_name="reposo").outputs["Vector"]

    def ruido(self, donde, escala, detalle=4.0, corrido=0.0):
        if corrido:
            donde = self.nuevo("ShaderNodeVectorMath", {0: donde, 1: (corrido, corrido, corrido)}).outputs[0]
        return self.nuevo("ShaderNodeTexNoise", {"Vector": donde, "Scale": escala, "Detail": detalle}).outputs[0]

    def rampa(self, valor, desde, hasta, a=0.0, b=1.0):
        return self.nuevo("ShaderNodeMapRange", {"Value": valor, "From Min": desde, "From Max": hasta, "To Min": a, "To Max": b},
                          interpolation_type="SMOOTHSTEP").outputs[0]

    def cuenta(self, operacion, a, b=0.0):
        return self.nuevo("ShaderNodeMath", {0: a, 1: b}, operation=operacion).outputs[0]

    def mezcla(self, cuanto, a, b, modo="MIX"):
        nodo = self.nuevo("ShaderNodeMix", data_type="RGBA", blend_type=modo)
        self.poner(nodo.inputs[0], cuanto)
        self.poner(nodo.inputs[6], a)
        self.poner(nodo.inputs[7], b)
        return nodo.outputs[2]

    def cerca(self, donde, centro, radio, espejo=True):
        """1 en `centro` y 0 a `radio` de distancia; con `espejo` vale para los dos lados del cuerpo."""
        if espejo:
            donde = self.nuevo("ShaderNodeVectorMath", {0: donde}, operation="ABSOLUTE").outputs[0]
            centro = tuple(map(abs, centro))
        d = self.nuevo("ShaderNodeVectorMath", {0: donde, 1: centro}, operation="DISTANCE").outputs["Value"]
        return self.rampa(d, 0, radio, 1, 0)

    def imagen(self, archivo, donde, escala, datos=False):
        mapeo = self.nuevo("ShaderNodeMapping", {"Vector": donde, "Scale": (escala,) * 3})
        nodo = self.nuevo("ShaderNodeTexImage", {"Vector": mapeo.outputs[0]}, projection="BOX", projection_blend=.25)
        nodo.image = bpy.data.images.load(str(archivo), check_existing=True)
        if datos:
            nodo.image.colorspace_settings.is_data = True
        return nodo.outputs[0]


SANGRE = (.09, .004, .003)


def piel(nombre, claro, oscuro, sangre=.5, venas=(.03, .035, .02), brillo_venas=0.0, pelo=.6, semilla=0.0):
    """Piel manchada, con venas, ojeras, sangre en la boca y las manos, y restos de pelo."""
    n = Nodos(nombre)
    p = n.reposo()
    color = n.mezcla(n.rampa(n.ruido(p, 7, corrido=semilla), .38, .62), claro, oscuro)
    color = n.mezcla(n.rampa(n.ruido(p, 28, corrido=semilla + 3), .52, .68, 0, .7), color, tuple(c * .45 for c in oscuro))
    red = n.nuevo("ShaderNodeTexVoronoi", {"Vector": n.mezcla(.12, p, n.nuevo("ShaderNodeTexNoise", {"Vector": p, "Scale": 9.0}).outputs[1]), "Scale": 13.0},
                  feature="DISTANCE_TO_EDGE").outputs[0]
    vena = n.cuenta("MULTIPLY", n.rampa(red, .0, .055, 1, 0), n.rampa(n.ruido(p, 5, corrido=9 + semilla), .42, .6))
    color = n.mezcla(n.cuenta("MULTIPLY", vena, .75), color, venas)
    for x, y, z, r, fuerza in ((.032, -.125, 1.585, .03, .95), (0, -.15, 1.515, .032, .9)):  # ojos y boca
        color = n.mezcla(n.cuenta("MULTIPLY", n.rampa(n.cerca(p, (x, y, z), r * 1.6), .3, .75), fuerza), color, (.012, .008, .006))
    if pelo:
        casco = n.rampa(n.nuevo("ShaderNodeSeparateXYZ", {0: p}).outputs[2], 1.585, 1.645)
        atras = n.rampa(n.nuevo("ShaderNodeSeparateXYZ", {0: p}).outputs[1], -.09, -.02)
        color = n.mezcla(n.cuenta("MULTIPLY", n.cuenta("MAXIMUM", n.cuenta("MULTIPLY", casco, .9), n.cuenta("MULTIPLY", atras, n.rampa(n.nuevo("ShaderNodeSeparateXYZ", {0: p}).outputs[2], 1.5, 1.56))),
                                  n.rampa(n.ruido(p, 24, corrido=5 + semilla), .62 - pelo * .3, .7 - pelo * .3)), color, (.022, .015, .011))
    mancha = n.rampa(n.ruido(p, 11, corrido=20 + semilla), .45, .56)
    zonas = n.cuenta("MAXIMUM", n.cerca(p, (0, -.15, 1.49), .10), n.cerca(p, (.42, -.09, .74), .24))
    rojo = n.cuenta("MULTIPLY", n.cuenta("MAXIMUM", n.cuenta("MULTIPLY", zonas, 1.5), n.rampa(n.ruido(p, 4, corrido=31 + semilla), .56, .7)), mancha)
    rojo = n.cuenta("MINIMUM", n.cuenta("MULTIPLY", rojo, sangre * 2), 1.0)
    color = n.mezcla(rojo, color, SANGRE)
    n.poner(n.piel.inputs["Base Color"], color)
    n.poner(n.piel.inputs["Roughness"], n.cuenta("SUBTRACT", .58, n.cuenta("MULTIPLY", rojo, .3)))
    n.poner(n.piel.inputs["Normal"], n.nuevo("ShaderNodeBump", {"Height": n.ruido(p, 45), "Strength": .35, "Distance": .01}).outputs[0])
    if brillo_venas:
        n.poner(n.piel.inputs["Emission Color"], venas)
        n.poner(n.piel.inputs["Emission Strength"], n.cuenta("MULTIPLY", vena, brillo_venas))
    return n.material


def tela(nombre, textura, tinte, escala=2.5, mugre=.55, sangre=.4, semilla=0.0):
    n = Nodos(nombre)
    p = n.reposo()
    color = n.mezcla(1.0, n.imagen(PH / textura / "Diffuse.jpg", p, escala), tinte, "MULTIPLY")
    color = n.mezcla(n.rampa(n.ruido(p, 5, 6.0, semilla), .4, .68, 0, mugre), color, (.02, .016, .011))
    color = n.mezcla(n.cuenta("MULTIPLY", n.rampa(n.ruido(p, 6.5, 6.0, 40 + semilla), .54, .6), sangre), color, SANGRE)
    n.poner(n.piel.inputs["Base Color"], color)
    n.poner(n.piel.inputs["Roughness"], .85)
    n.poner(n.piel.inputs["Normal"], n.nuevo("ShaderNodeBump", {"Height": n.ruido(p, 16), "Strength": .7, "Distance": .03}).outputs[0])
    return n.material


def brillo(nombre, centro, borde, fuerza, rugoso=.25):
    """Ampollas, huevos y ojos: más claros de frente que de costado, como si tuvieran líquido."""
    n = Nodos(nombre)
    canto = n.rampa(n.nuevo("ShaderNodeLayerWeight", {"Blend": .35}).outputs[1], .1, .8)
    lugar = n.nuevo("ShaderNodeTexCoord").outputs["Object"]
    color = n.mezcla(n.cuenta("MAXIMUM", canto, n.rampa(n.ruido(lugar, 28), .5, .68, 0, .75)), centro, borde)
    n.poner(n.piel.inputs["Base Color"], color)
    n.poner(n.piel.inputs["Emission Color"], color)
    n.poner(n.piel.inputs["Emission Strength"], fuerza)
    n.poner(n.piel.inputs["Roughness"], rugoso)
    return n.material


def liso(nombre, color, rugoso=.6, metal=0.0):
    n = Nodos(nombre)
    n.poner(n.piel.inputs["Base Color"], color)
    n.poner(n.piel.inputs["Roughness"], rugoso)
    n.poner(n.piel.inputs["Metallic"], metal)
    return n.material
