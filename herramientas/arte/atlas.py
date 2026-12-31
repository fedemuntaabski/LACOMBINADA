"""Junta las imágenes de arte/ en una sola (assets/img/atlas.png) y anota dónde quedó cada una (scripts/atlas.gd).

Con todo en la misma imagen la placa de video dibuja casi toda la partida de una sola pasada.
Uso: python herramientas/arte atlas
"""
import math
import re
import random

import numpy as np
from PIL import Image

from comun import IMG, RAIZ, acomodar, con_alfa, distancia_al_centro, escribir_lugares, mascara, ruido, ruido_en_angulo, suave
from figuras import CAPAS, CELDAS, CUADROS, DIRECCIONES, VEHICULOS

ANCHO, ALTO = 2048, 1024  # con un píxel más, Godot le reserva el doble de memoria al abrirla
ACHICAR = .872  # las figuras se dibujan más grandes de lo que se ven: con todos los zombis, así entran justo
ACHICAR_JEFES = .83  # así van casi al mismo tamaño que en pantalla
ACHICAR_FINAL = .85  # el Sereno se agranda un poco al dibujarlo: a su tamaño, la imagen pesaría el doble
MARGEN = 1  # de cada lado: entre dos vecinas quedan dos píxeles, para que no se mezclen


def blanco(ancho, alto, dibujar):
    """Una forma blanca de bordes suaves, para teñirla desde el juego."""
    return con_alfa((255, 255, 255), mascara(ancho, alto, dibujar))


def runas():
    """Círculo del potenciador: dos aros, signos y una estrella de siete puntas. Blanco, para teñirlo."""
    lado, azar = 280, random.Random(9)

    def dibujar(d, k):
        c = lado * k / 2

        def aro(radio, grosor, fuerza):
            d.ellipse([c - radio * k, c - radio * k, c + radio * k, c + radio * k], outline=fuerza, width=round(grosor * k))

        def lugar(radio, angulo):
            return c + math.cos(angulo) * radio * k, c + math.sin(angulo) * radio * k
        aro(137, 2, 255)
        aro(112, 1.2, 190)
        aro(60, 1, 120)
        for i in range(7):
            d.line([lugar(112, i * math.tau / 7), lugar(112, (i + 3) * math.tau / 7)], 80, round(k))
        for i in range(18):
            angulo = i * math.tau / 18
            nodos = [lugar(124.5 + azar.uniform(-8, 8), angulo + azar.uniform(-.09, .09)) for _ in range(4)]
            d.line([lugar(116, angulo), lugar(133, angulo)], 230, round(1.6 * k))
            d.line(nodos, 230, round(1.6 * k), joint="curve")
    nitido = mascara(lado, lado, dibujar)
    return con_alfa((255, 255, 255), np.clip(nitido + mascara(lado, lado, dibujar, 2.5) * .9, 0, 1))


def charco():
    """Charco de ácido visto desde arriba: borde más claro, burbujas y reflejos."""
    lado = 176
    radio, angulo = distancia_al_centro(lado)
    borde = .66 + .30 * ruido_en_angulo(angulo, 11, 5)
    adentro = 1 - suave(radio, borde - .05, borde)
    y, x = np.mgrid[0:lado, 0:lado]
    for i in range(9):  # gotas sueltas alrededor
        a, r, g = i * 2.4, .84 + (i % 3) * .04, 2.5 + i % 4
        d = np.hypot(x - lado / 2 * (1 + math.cos(a) * r), y - lado / 2 * (1 + math.sin(a) * r))
        adentro = np.maximum(adentro, 1 - suave(d, g - 1, g + 1))
    onda = ruido(lado, lado, 1.7, 41)
    gy, gx = np.gradient(onda * 9)
    reflejo = np.clip(1 - np.hypot(gx - .22, gy - .30) * 3.4, 0, 1) ** 3
    canto = np.exp(-((radio - borde + .07) / .035) ** 2)
    color = np.array((52, 104, 16)) * (1 - onda[..., None]) + np.array((128, 196, 38)) * onda[..., None]
    color = color * (1 - .45 * suave(radio, .1, .8))[..., None] + canto[..., None] * np.array((34, 48, 14)) + reflejo[..., None] * np.array((150, 160, 110))
    for i in range(11):
        a, r, g = i * 2.1, (.12 + .5 * ((i * 37) % 11) / 11), 3 + (i * 5) % 6
        cx, cy = lado / 2 * (1 + math.cos(a) * r), lado / 2 * (1 + math.sin(a) * r)
        d = np.hypot(x - cx, y - cy)
        color += (np.exp(-((d - g) / 1.1) ** 2) * 45 + np.exp(-(np.hypot(x - cx + g * .35, y - cy + g * .35) / 1.3) ** 2) * 90)[..., None]
    return con_alfa(np.clip(color, 0, 255), adentro * .92)


def gas():
    """Nube deshilachada, blanca para teñirla. El juego gira dos encimadas y parece que se mueve."""
    lado = 160
    radio, angulo = distancia_al_centro(lado)
    borde = .78 + .2 * ruido_en_angulo(angulo, 9, 15)
    volumen = ruido(lado, lado, 1.6, 23)
    return con_alfa((170 + 85 * volumen)[..., None], (1 - suave(radio, borde * .45, borde)) * (.15 + .85 * suave(volumen, .2, .85)))


def quebrado():
    """Asfalto partido por el golpe del Aplastador: grietas que salen del centro y un pozo."""
    lado, azar = 300, random.Random(4)

    def dibujar(d, k):
        def grieta(x, y, angulo, largo, grosor):
            while largo > 0 and grosor > .4:
                paso = azar.uniform(5, 12)
                nx, ny = x + math.cos(angulo) * paso, y + math.sin(angulo) * paso
                d.line([(x * k, y * k), (nx * k, ny * k)], 255, max(1, round(grosor * k)))
                x, y, largo, grosor = nx, ny, largo - paso, grosor * .955
                angulo += azar.uniform(-.38, .38)
                if azar.random() < .2:
                    grieta(x, y, angulo + azar.choice((-1, 1)) * azar.uniform(.5, 1), largo * .5, grosor * .6)
        for i in range(13):
            grieta(lado / 2, lado / 2, i * math.tau / 13 + azar.uniform(-.2, .2), azar.uniform(85, 142), 4.6)
    grietas = mascara(lado, lado, dibujar)
    luz = np.clip(np.roll(grietas, (1, 1), (0, 1)) - grietas, 0, 1)  # canto iluminado
    radio, _ = distancia_al_centro(lado)
    polvo = (1 - suave(radio, .1, .75)) * ruido(lado, lado, 1.5, 8) * .5
    alfa = np.maximum(np.maximum(grietas * .95, luz * .45), polvo)
    tono = np.where(luz > grietas, 1.0, 0.0)[..., None]
    return con_alfa(np.array((14, 12, 10)) * (1 - tono) + np.array((150, 142, 128)) * tono, alfa)


def sombra():
    """Óvalo oscuro que se apoya debajo de zombis y camioneta."""
    y, x = np.mgrid[0:48, 0:96]
    lejos = np.hypot((x + 0.5) / 48 - 1, (y + 0.5) / 24 - 1)
    return con_alfa((0, 0, 0), (1 - suave(lejos, 0.35, 1.0)) * 0.62)


def trazadora():
    """Bala encendida, hacia la derecha: punta blanca y cola naranja que se pierde."""
    y, x = np.mgrid[0:16, 0:96]
    largo, alto = (x + 0.5) / 96, np.abs((y + 0.5) / 8 - 1)
    fuerza = (1 - suave(alto, 0.12, 0.2 + 0.75 * largo)) * largo ** 1.6 * (1 - suave(largo, 0.93, 1.0))
    nucleo = suave(largo, 0.55, 0.95)[..., None] * (1 - suave(alto, 0.1, 0.6))[..., None]
    return con_alfa(np.array((255, 150, 50)) * (1 - nucleo) + np.array((255, 250, 220)) * nucleo, fuerza)


def tira():
    """Una banda blanca con los costados suaves: antenas y telas que flamean, a cualquier ángulo sin escalones."""
    alto = 1 - suave(np.abs((np.arange(16) + .5) / 8 - 1), .35, 1)
    return con_alfa((255, 255, 255), np.repeat(alto[:, None], 16, 1))


def orbe(base, oscuro):
    """Degradado de blanco a oscuro."""
    lado = 48
    imagen = Image.new("RGBA", (lado, lado))
    paradas = [(0, (255, 255, 255, 255)), (0.66, base + (255,)), (0.92, oscuro + (255,)), (1, oscuro + (0,))]
    for x in range(lado):
        for y in range(lado):
            r = min(1, math.hypot(x + 0.5 - lado / 2, y + 0.5 - lado / 2) / (lado / 2))
            for (a, ca), (b, cb) in zip(paradas, paradas[1:]):
                if r <= b:
                    imagen.putpixel((x, y), tuple(round(p + (q - p) * (r - a) / (b - a)) for p, q in zip(ca, cb)))
                    break
    return imagen


def metal(distancia, gx, gy, grosor, semilla, borde=1.6):
    """Sombrea un caño de acero gastado y con óxido. `distancia` es al medio del caño y (gx, gy) hacia dónde crece.

    Se ve desde arriba con la luz apenas corrida: así, cuando gira en el juego, no queda iluminado al revés.
    """
    alto, ancho = distancia.shape
    n = np.clip(distancia / grosor, -1, 1)
    nz = np.sqrt(1 - n * n)
    nx, ny = gx * n, gy * n
    luz = np.clip(nx * -.3 + ny * -.55 + nz * .78, 0, 1)
    brillo = np.clip(nx * -.17 + ny * -.3 + nz * .94, 0, 1) ** 24
    oxido = suave(ruido(alto, ancho, 1.5, semilla), .46, .68)[..., None]
    grano = ruido(alto, ancho, .7, semilla + 1)[..., None]
    color = np.array((142, 146, 152)) * (1 - oxido) + np.array((150, 80, 40)) * oxido
    color = color * (.3 + .95 * luz[..., None]) * (.82 + .36 * grano) + brillo[..., None] * 160 * (1 - .7 * oxido)
    filo = suave(np.abs(distancia), grosor - 3, grosor)[..., None]
    color = color * (1 - filo) + np.array((20, 18, 18)) * filo
    alfa = 1 - suave(np.abs(distancia), grosor + borde * 4 - 2, grosor + borde * 4)
    return np.clip(color, 0, 255), alfa


def eslabon(ancho, alto, radio, grosor, semilla):
    """Eslabón de cadena acostado. Con `radio` es de frente (un óvalo hueco); sin él, de canto (una barra)."""
    k = 8
    y, x = (np.mgrid[0:alto * k, 0:ancho * k] + .5) / k * 4  # en cuartos de píxel, como el borde
    cx, cy = ancho * 2, alto * 2
    medio = ancho * 2 - radio * 4 - grosor * 4 - 3
    dx = x - cx - np.clip(x - cx, -medio, medio)
    dy = y - cy
    lejos = np.maximum(np.hypot(dx, dy), 1e-6)
    color, alfa = metal(lejos - radio * 4, dx / lejos, dy / lejos, grosor * 4, semilla, .9)
    return con_alfa(color, alfa).resize((ancho, alto), Image.LANCZOS)


def bola():
    """La punta de la cadena: bola de hierro con púas, gastada y oxidada."""
    lado, k = 48, 8
    n = lado * k
    y, x = (np.mgrid[0:n, 0:n] + .5) / k - lado / 2
    r, angulo = np.hypot(x, y), np.arctan2(y, x)
    color, alfa = np.zeros((n, n, 3)), np.zeros((n, n))
    for i in range(8):  # las púas: un triángulo cada una, con un lado claro y otro oscuro
        desvio = (angulo - i * math.tau / 8 + math.pi) % math.tau - math.pi
        along, across = r * np.cos(desvio), r * np.sin(desvio)
        medio = np.clip((23.7 - along) / 14 * 5.2, 0, 5.2)
        borde = medio - np.abs(across)
        dentro = suave(borde, -.3, .3) * (along > 8) * (along < 23.7)
        clara = math.cos(i * math.tau / 8 - 4.1) * .5 + .5
        tono = np.where(across < 0, 130 + 90 * clara, 62 + 55 * clara)
        pua = np.stack((tono * .96, tono, tono * 1.06), -1)
        pua = np.where((borde < 1.1)[..., None], np.array((22, 20, 20)), pua)
        color = np.where(dentro[..., None] > 0, pua, color)
        alfa = np.maximum(alfa, dentro)
    radio = 12.2
    nx, ny = x / radio, y / radio
    nz = np.sqrt(np.clip(1 - nx * nx - ny * ny, 0, 1))
    luz = np.clip(nx * -.42 + ny * -.55 + nz * .72, 0, 1)
    oxido = suave(ruido(n, n, 1.6, 61), .42, .66)[..., None]
    hierro = np.array((96, 100, 108)) * (1 - oxido) + np.array((138, 72, 36)) * oxido
    hierro = hierro * (.28 + 1.05 * luz[..., None]) * (.84 + .32 * ruido(n, n, .8, 62))[..., None]
    hierro += (luz ** 18 * 140)[..., None] + (np.exp(-((r - radio + 2.6) / .9) ** 2) * np.clip(nx * .7 + ny * .7, 0, 1) * 90)[..., None]
    hierro = np.where((r > radio - 1.5)[..., None], np.array((20, 18, 18)), np.clip(hierro, 0, 255))
    bolita = 1 - suave(r, radio - .2, radio + .2)
    color = color * (1 - bolita[..., None]) + hierro * bolita[..., None]
    return con_alfa(np.clip(color, 0, 255), np.maximum(alfa, bolita)).resize((lado, lado), Image.LANCZOS)


def ajustado(imagen):
    """Le saca lo vacío de los costados sin moverle el centro."""
    izquierda, arriba, derecha, abajo = imagen.getbbox()
    ancho, alto = imagen.size
    x = max(0, min(izquierda, ancho - derecha))
    y = max(0, min(arriba, alto - abajo))
    return imagen.crop((x, y, ancho - x, alto - y))


def suelta(imagen):
    """Le saca todo lo vacío. Devuelve el recorte y dónde va su esquina respecto del centro."""
    caja = imagen.getbbox()
    return imagen.crop(caja), (caja[0] - imagen.width / 2, caja[1] - imagen.height / 2)


def caminata(hoja, celda):
    """Recorta cada cuadro. Devuelve los recortes y dónde va cada uno respecto del centro de la celda."""
    recortes, esquinas = [], []
    for i in range(DIRECCIONES * CUADROS):
        x, y = i % CUADROS * celda, i // CUADROS * celda
        cuadro = hoja.crop((x, y, x + celda, y + celda))
        caja = cuadro.getbbox()
        recortes.append(cuadro.crop(caja))
        esquinas.append((caja[0] - celda / 2, caja[1] - celda / 2))
    return recortes, esquinas


def armar(archivo, clase, comentario, imagenes, caminatas, achicar=1, capas=None):
    """Junta las imágenes en una hoja y anota los lugares. De las caminatas van todos los cuadros; de las `capas`, dónde van."""
    esquinas = {}
    for nombre, imagen in caminatas.items():
        celda = round(CELDAS[nombre] * achicar)
        imagen = imagen.resize((celda * CUADROS, celda * DIRECCIONES), Image.LANCZOS)
        recortes, esquinas[nombre] = caminata(imagen, celda)
        imagenes |= {f"{nombre} {i}": recorte for i, recorte in enumerate(recortes)}
    hoja, lugares, usado = acomodar(imagenes, ANCHO, ALTO, MARGEN)
    if "white" in lugares:
        x, y, ancho, alto = lugares["white"]
        lugares["white"] = (x + 12, y + 12, ancho - 24, alto - 24)  # solo el medio: el borde se mezcla con el fondo
    usado = math.ceil(usado / 4) * 4
    hoja.crop((0, 0, ANCHO, usado)).save(IMG / archivo, optimize=True)
    lineas = [f"const {nombre.upper()}_AT := Vector2({x:g}, {y:g})" for nombre, (x, y) in sorted((capas or {}).items())]
    for nombre, puntos in sorted(esquinas.items()):
        cuadros = [f"Rect2({', '.join(map(str, lugares.pop(f'{nombre} {i}')))})" for i in range(len(puntos))]
        lineas += [f"const {nombre.upper()}: Array[Rect2] = [{', '.join(cuadros)}]",
                   f"const {nombre.upper()}_AT: Array[Vector2] = [{', '.join(f'Vector2({x:g}, {y:g})' for x, y in puntos)}]",
                   f"const {nombre.upper()}_CELL := {round(CELDAS[nombre] * achicar)}.0"]
    script = re.sub(r"(?<!^)(?=[A-Z][a-z])", "_", clase).lower()
    escribir_lugares(RAIZ / f"scripts/{script}.gd", clase, f"{comentario} Lo escribe herramientas/arte.\n"
                     f"## De los que caminan están los {CUADROS} cuadros de cada dirección, y en _AT dónde van respecto del centro.",
                     f"assets/img/{archivo}", lugares, lineas)
    print(f"{archivo}: {ANCHO} x {usado}")


def main():
    sueltas = {a.stem: Image.open(a).convert("RGBA") for a in sorted((RAIZ / "arte").glob("*.png"))}
    sueltas |= {nombre: ajustado(sueltas[nombre]) for nombre in (*VEHICULOS, "station")}
    capas = {f"{nombre}_{capa}": None for nombre in VEHICULOS for capa in CAPAS}
    for nombre in capas:
        sueltas[nombre], capas[nombre] = suelta(sueltas[nombre])
    rueda = sueltas["wheel"]  # cuatro cuadros de 24 píxeles, uno al lado del otro
    sueltas["wheel"] = rueda.crop((16, rueda.getbbox()[1], 112, rueda.getbbox()[3]))
    caminatas = {nombre: sueltas.pop(nombre) for nombre in CELDAS}
    # Los jefes van aparte: juntos, descomprimir la imagen al empezar le pediría casi el doble de memoria al navegador
    jefes = {nombre: caminatas.pop(nombre) for nombre in list(caminatas) if nombre.endswith("_boss")}
    # Y los que en jefes.png ya no entran: el Sereno y los mini jefes que no son la versión grande de otro
    final = {nombre: caminatas.pop(nombre) for nombre in ("night_guard", "butcher_zombie", "electrician_zombie", "digger_zombie")}
    armar("atlas.png", "Atlas", "Dónde está cada imagen dentro de atlas.png.", sueltas | {
        "white": Image.new("RGBA", (32, 32), (255, 255, 255, 255)),
        "disc": blanco(64, 64, lambda d, k: d.ellipse([2 * k, 2 * k, 62 * k - 1, 62 * k - 1], 255)),
        "runes": runas(),
        "puddle": charco(),
        "gas": gas(),
        "shadow": sombra(),
        "tracer": trazadora(),
        "chain_face": eslabon(34, 24, 7, 3.6, 71),
        "chain_edge": eslabon(32, 12, 0, 4.4, 83),
        "chain_ball": bola(),
        "strip": tira(),
        "orb_normal": orbe((100, 180, 255), (50, 100, 200)),
        "orb_special": orbe((255, 180, 100), (200, 100, 50)),
        "orb_unique": orbe((255, 100, 255), (200, 50, 200)),
    }, caminatas, ACHICAR, capas)
    armar("jefes.png", "BossAtlas", "Dónde está cada cuadro de los jefes dentro de jefes.png.", {"cracks": quebrado()}, jefes, ACHICAR_JEFES)
    armar("sereno.png", "NightGuardAtlas", "Dónde está cada cuadro del Sereno y de los mini jefes dentro de sereno.png.", {}, final, ACHICAR_FINAL)
