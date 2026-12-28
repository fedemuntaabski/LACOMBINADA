"""Genera el piso del estacionamiento.

- assets/img/asfalto.png y asfalto_roto.png: baldosas de 512 que se repiten sin costura.
- assets/img/luces.png: mapa chico de todo el mundo con el tono del piso (rojo), la rotura (verde) y los faroles (azul).
- assets/img/suelo.png: pintura, manchas y tapas que se apoyan encima. Su lugar queda en scripts/world/ground_atlas.gd.

Dónde va cada cosa se decide en scripts/world/ground.gd.
Uso: python herramientas/arte suelo
"""
import math
import re

import numpy as np
from PIL import Image, ImageFont

from comun import (IMG, RAIZ, acomodar, con_alfa, distancia_al_centro, escribir_lugares, gris_a_imagen, grietas, mascara, ruido,
                  ruido_en_angulo, suave)

LADO = 512
MUNDO = [int(re.search(rf"WORLD_{lado} := (\d+)", (RAIZ / "scripts/config/game_config.gd").read_text(encoding="utf-8"))[1]) for lado in ("WIDTH", "HEIGHT")]
FAROLES = ((896, 270, 310), (896, 770, 310), (190, 190, 280), (1602, 190, 280), (190, 820, 280), (1602, 820, 280))  # x, y, radio
BLANCO, AMARILLO = (206, 202, 186), (205, 160, 62)
SANGRE, ACEITE = (58, 8, 8), (12, 12, 13)


def piedritas(semilla, cantidad):
    """Piedras claras y oscuras del asfalto, de 1 a 2 píxeles."""
    azar = np.random.default_rng(semilla)
    campo = np.zeros((LADO, LADO))
    for valor in (1.0, -1.0):
        y, x = azar.integers(0, LADO, (2, cantidad))
        fuerza = azar.random(cantidad) * valor
        campo[y, x] += fuerza
        grandes = azar.random(cantidad) < 0.3
        campo[y[grandes], (x[grandes] + 1) % LADO] += fuerza[grandes] * 0.8
        campo[(y[grandes] + 1) % LADO, x[grandes]] += fuerza[grandes] * 0.6
    return campo


def asfalto():
    grano = ruido(LADO, LADO, 0.25, 1) - 0.5
    nubes = ruido(LADO, LADO, 1.5, 2, desde=3) - 0.5
    liso = 84 + grano * 17 + nubes * 9 + piedritas(3, 9000) * 15
    finas = grietas(LADO, 7, 1.3, 40) * suave(ruido(LADO, LADO, 1.4, 5), 0.5, 0.68)
    liso = liso * (1 - finas * 0.6)
    gris_a_imagen(liso, (1.0, 0.985, 0.96)).save(IMG / "asfalto.png", optimize=True)

    placas = ruido(LADO, LADO, 1.2, 12) - 0.5
    roto = 74 + grano * 22 + placas * 20 + piedritas(13, 16000) * 20
    malla = np.maximum(grietas(LADO, 60, 1.8, 14) * suave(ruido(LADO, LADO, 1.3, 15), 0.25, 0.5), grietas(LADO, 14, 1.3, 16) * 0.8)
    luz = np.roll(malla, (1, 1), (0, 1)) - malla  # el borde de abajo de cada grieta toma luz
    roto = roto * (1 - malla * 0.72) + np.clip(luz, 0, 1) * 16
    pozo = suave(ruido(LADO, LADO, 1.9, 17), 0.72, 0.8)
    roto = roto * (1 - pozo * 0.3) + pozo * (ruido(LADO, LADO, 0.5, 18) - 0.5) * 34
    gris_a_imagen(roto, (1.0, 0.97, 0.92)).save(IMG / "asfalto_roto.png", optimize=True)


def luces():
    """Un píxel cada 8 del mundo. Los faroles solo se notan de noche."""
    ancho, alto = MUNDO[0] // 8, MUNDO[1] // 8
    y, x = np.mgrid[0:alto, 0:ancho] * 8.0
    tono = 0.8 + (ruido(alto, ancho, 1.7, 21) - 0.5) * 0.4
    borde = np.minimum(np.minimum(x, MUNDO[0] - x), np.minimum(y, MUNDO[1] - y))
    tono *= 0.72 + 0.28 * suave(borde, 0, 260)
    rotura = suave(ruido(alto, ancho, 1.8, 22), 0.52, 0.74)
    faroles = np.zeros((alto, ancho))
    for cx, cy, radio in FAROLES:
        d = np.hypot(x - cx, y - cy) / radio
        faroles = np.maximum(faroles, (1 - suave(d, 0, 1)) ** 1.5)
    datos = np.stack([tono, rotura, faroles], -1)
    Image.fromarray((np.clip(datos, 0, 1) * 255).round().astype(np.uint8), "RGB").save(IMG / "luces.png", optimize=True)


def gastado(forma, color, semilla, desgaste=0.5):
    """Pintura vieja: le faltan pedazos y el grano del piso se ve a través."""
    alto, ancho = forma.shape
    grande = ruido(alto + 64, ancho + 64, 1.1, semilla)[:alto, :ancho]
    fino = ruido(alto + 64, ancho + 64, 0.2, semilla + 1)[:alto, :ancho]
    queda = suave(grande * 0.65 + fino * 0.5, desgaste * 0.42, desgaste * 0.42 + 0.34)
    tono = np.array(color) * (0.82 + 0.3 * fino[..., None])
    return con_alfa(tono, forma * (0.12 + 0.74 * queda))


def flecha(d, k):
    ancho, alto = 60, 128
    d.rectangle([25 * k, 44 * k, 35 * k, (alto - 3) * k], 255)
    d.polygon([(ancho / 2 * k, 2 * k), (56 * k, 50 * k), (45 * k, 54 * k), (ancho / 2 * k, 26 * k), (15 * k, 54 * k), (4 * k, 50 * k)], 255)


def texto(palabra, alto_letra, ancho, alto, estirar):
    fuente = ImageFont.truetype(str(RAIZ / "assets/fonts/Anton-Regular.ttf"), alto_letra * 4)

    def dibujar(d, k):
        d.text((ancho * k / 2, alto * k / 2), palabra, 255, fuente, anchor="mm")
        # Los cortes del esténcil
        for i in range(1, 12):
            d.rectangle([i * ancho * k / 12 - k * 0.8, 0, i * ancho * k / 12 + k * 0.8, alto * k], 0)
    imagen = Image.fromarray((mascara(ancho, alto, dibujar) * 255).astype(np.uint8))
    return np.asarray(imagen.resize((ancho, round(alto * estirar)), Image.LANCZOS)) / 255


def salpicadura(lado, semilla, puntas=17, gotas=46):
    """Mancha con brazos irregulares y gotas alrededor."""
    azar = np.random.default_rng(semilla)
    radio, angulo = distancia_al_centro(lado)
    borde = 0.24 + 0.3 * ruido_en_angulo(angulo, puntas, semilla) ** 2 + 0.1 * ruido_en_angulo(angulo, 5, semilla + 1)
    forma = 1 - suave(radio, borde - 0.05, borde + 0.02)

    def dibujar(d, k):
        for _ in range(gotas):
            a, r = azar.random() * math.tau, 0.3 + azar.random() ** 0.8 * 0.62
            t = (1.05 - r) * lado * 0.055 * azar.random() + 0.7
            cx, cy = (lado / 2 * (1 + r * f(a)) for f in (math.cos, math.sin))
            d.ellipse([(cx - t) * k, (cy - t) * k, (cx + t) * k, (cy + t) * k], 255)
    forma = np.maximum(forma, mascara(lado, lado, dibujar))
    return forma * (0.62 + 0.38 * ruido(lado, lado, 1.2, semilla + 2))


def mancha(lado, semilla, bordes=0.16):
    radio, angulo = distancia_al_centro(lado)
    limite = 0.5 + 0.4 * ruido_en_angulo(angulo, 9, semilla)
    return (1 - suave(radio, limite - bordes * 2, limite)) * (0.5 + 0.5 * ruido(lado, lado, 1.3, semilla + 1))


def huella_de_goma(ancho, alto, semilla):
    """Dos marcas de frenada paralelas."""
    x = np.arange(ancho)[None, :] / ancho
    y = np.arange(alto)[:, None]
    curva = 10 * np.sin(x * 2.4)
    salida = np.zeros((alto, ancho))
    for centro in (16, alto - 28):
        d = np.abs(y - centro - curva)
        dibujo = 0.65 + 0.35 * (np.sin(y * 2.1) > -0.2)
        salida += (1 - suave(d, 5, 8)) * dibujo
    puntas = suave(x, 0, 0.25) * (1 - suave(x, 0.55, 1))
    return salida * puntas * (0.35 + 0.65 * ruido(alto, ancho, 0.9, semilla))


def grieta_suelta(lado, semilla):
    """Grieta ramificada con un borde claro, para romper la repetición de las baldosas."""
    azar = np.random.default_rng(semilla)

    def rama(d, k, x, y, a, largo, grosor):
        while largo > 0 and grosor > 0.35:
            paso = 5 + azar.random() * 6
            nx, ny = x + math.cos(a) * paso, y + math.sin(a) * paso
            d.line([x * k, y * k, nx * k, ny * k], 255, max(1, round(grosor * k)))
            if azar.random() < 0.16:
                rama(d, k, nx, ny, a + azar.choice([-1, 1]) * (0.6 + azar.random() * 0.6), largo * 0.45, grosor * 0.65)
            x, y, a, largo, grosor = nx, ny, a + (azar.random() - 0.5) * 0.9, largo - paso, grosor * 0.975
    centro = lado / 2
    angulo = azar.random() * math.tau
    forma = mascara(lado, lado, lambda d, k: [rama(d, k, centro, centro, angulo + v, lado * 0.46, 2.3) for v in (0, math.pi, 1.9)])
    brillo = np.clip(np.roll(forma, (1, 1), (0, 1)) - forma, 0, 1)
    color = np.where((brillo > forma)[..., None], (92, 88, 82), (13, 12, 12))
    return con_alfa(color, np.maximum(forma * 0.88, brillo * 0.5))


def metal(lado, semilla, base):
    oxido = suave(ruido(lado, lado, 1.2, semilla), 0.52, 0.8)[..., None]
    return np.array(base) * (0.82 + 0.36 * ruido(lado, lado, 0.4, semilla + 1)[..., None]) * (1 - oxido) + np.array((92, 52, 30)) * oxido


def tapa():
    lado = 88
    radio, angulo = distancia_al_centro(lado)
    y, x = np.mgrid[0:lado, 0:lado]
    relieve = 0.78 + 0.3 * (((x // 5 + y // 5) % 2) == 0) * (radio < 0.72)
    aro = 0.55 + 0.45 * suave(np.abs(radio - 0.8), 0.02, 0.07)
    luz = 1 + 0.18 * np.cos(angulo + 2.3) * suave(radio, 0.7, 0.95)
    color = metal(lado, 61, (74, 72, 68)) * (relieve * aro * luz)[..., None]
    sombra = 1 - suave(radio, 0.9, 1.0)
    return con_alfa(color * suave(1 - radio, 0.02, 0.1)[..., None], sombra)


def rejilla():
    ancho, alto = 112, 44
    y, x = np.mgrid[0:alto, 0:ancho]
    color = metal(112, 65, (70, 69, 66))[:alto, :ancho]
    adentro = (x > 6) & (x < ancho - 7) & (y > 6) & (y < alto - 7)
    hueco = adentro & (x % 9 < 5)
    color = np.where(hueco[..., None], 7, color * np.where(y < 3, 1.25, 1.0)[..., None])
    return con_alfa(color, np.ones((alto, ancho)) * 0.96)


def tope():
    """Tope de hormigón, con pintura amarilla gastada y sombra."""
    ancho, alto = 76, 22
    cuerpo = mascara(ancho, alto, lambda d, k: d.rounded_rectangle([3 * k, 2 * k, 73 * k, 15 * k], 3 * k, 255))
    sombra = mascara(ancho, alto, lambda d, k: d.rounded_rectangle([4 * k, 5 * k, 75 * k, 20 * k], 4 * k, 255), 1.4)
    y, x = np.mgrid[0:alto, 0:ancho]
    piedra = 104 + (ruido(80, 80, 0.5, 71)[:alto, :ancho] - 0.5) * 60
    pintado = (((x + y) // 13) % 2 == 0) * suave(ruido(80, 80, 1.0, 72)[:alto, :ancho], 0.25, 0.5)
    color = piedra[..., None] * np.array((1, 0.98, 0.94)) * (1 - pintado[..., None] * 0.75) + np.array(AMARILLO) * 0.62 * pintado[..., None]
    color = color * np.where(y < 5, 1.22, np.where(y > 12, 0.66, 0.95))[..., None]
    alfa = np.maximum(cuerpo, sombra * 0.6)
    return con_alfa(color * (cuerpo / np.maximum(alfa, 1e-3))[..., None], alfa)


def cordon():
    """Tramo de vereda del borde del mapa: cordón de hormigón arriba, tierra con yuyos abajo."""
    ancho, alto = 256, 48
    y = np.arange(alto)[:, None] * np.ones((1, ancho))
    x = np.arange(ancho)[None, :] * np.ones((alto, 1))
    piedra = 92 + (ruido(256, 256, 0.6, 81)[:alto] - 0.5) * 46
    piedra = np.where(x % 64 < 2, piedra * 0.45, piedra)  # juntas
    tierra = 34 + (ruido(256, 256, 0.7, 82)[:alto] - 0.5) * 34
    yuyo = suave(ruido(256, 256, 0.75, 83)[:alto], 0.56, 0.74)[..., None]
    fondo = tierra[..., None] * np.array((1.0, 0.86, 0.68)) * (1 - yuyo) + np.array((44, 56, 28)) * yuyo
    es_cordon = (y < 15)[..., None]
    perfil = np.select([y < 2, y < 11, y < 15], [1.35, 1.0, 0.6], 1.0)
    color = np.where(es_cordon, piedra[..., None] * np.array((1, 0.98, 0.93)) * perfil[..., None], fondo)
    return con_alfa(color, np.ones((alto, ancho)))


def papeles(semilla):
    """Hojas secas y papeles sueltos."""
    azar = np.random.default_rng(semilla)
    lado, salida = 96, np.zeros((96, 96, 4))
    for _ in range(9):
        cx, cy, a = *(azar.random(2) * 70 + 13), azar.random() * math.tau
        color = [(112, 104, 88), (84, 58, 30), (64, 66, 36), (120, 116, 106)][azar.integers(4)]
        largo, ancho_hoja = 3 + azar.random() * 5, 2 + azar.random() * 3
        esquinas = [(cx + math.cos(a) * u * largo - math.sin(a) * v * ancho_hoja, cy + math.sin(a) * u * largo + math.cos(a) * v * ancho_hoja)
                    for u, v in ((-1, -1), (1, -0.8), (0.9, 1), (-1, 0.7))]
        forma = mascara(lado, lado, lambda d, k: d.polygon([(px * k, py * k) for px, py in esquinas], 255))[..., None]
        salida[..., :3] = salida[..., :3] * (1 - forma) + np.array(color) * forma
        salida[..., 3:] = np.maximum(salida[..., 3:], forma * 0.85)
    return con_alfa(salida[..., :3], salida[..., 3])


def rayado():
    """Zona donde no se estaciona: rayas en diagonal."""
    ancho, alto = 180, 120

    def dibujar(d, k):
        for i in range(-alto, ancho, 30):
            d.line([i * k, alto * k, (i + alto) * k, 0], 255, 8 * k)
        d.rectangle([0, 0, ancho * k - 1, alto * k - 1], None, 255, 6 * k)
    return mascara(ancho, alto, dibujar)


def main():
    asfalto()
    luces()
    sangre = lambda lado, semilla, **mas: con_alfa(np.array(SANGRE) * (0.7 + 0.6 * ruido(lado, lado, 1.0, semilla)[..., None]),
                                                   salpicadura(lado, semilla, **mas) * 0.86)
    linea = np.ones((8, 256)) * np.minimum(1, np.minimum(np.arange(8), np.arange(7, -1, -1)) * 0.9 + 0.25)[:, None]
    imagenes = {
        "linea_blanca": gastado(linea, BLANCO, 101, 0.55), "linea_amarilla": gastado(linea, AMARILLO, 103, 0.5),
        "flecha_a": gastado(mascara(60, 128, flecha), BLANCO, 105, 0.55), "flecha_b": gastado(mascara(60, 128, flecha), BLANCO, 107, 0.75),
        "pare": gastado(texto("PARE", 58, 140, 74, 1.5), BLANCO, 109, 0.5), "salida": gastado(texto("SALIDA", 46, 150, 60, 1.6), AMARILLO, 111, 0.55),
        "rayado": gastado(rayado(), AMARILLO, 113, 0.65),
        "sangre_a": sangre(160, 121), "sangre_b": sangre(160, 125, puntas=11), "sangre_c": sangre(96, 129, gotas=30),
        "aceite_a": con_alfa(ACEITE, mancha(128, 131) * 0.72), "aceite_b": con_alfa(ACEITE, mancha(96, 135, 0.1) * 0.8),
        "goma": con_alfa((10, 10, 10), huella_de_goma(300, 84, 141) * 0.6),
        "grieta_a": grieta_suelta(180, 151), "grieta_b": grieta_suelta(180, 157), "grieta_c": grieta_suelta(128, 163),
        "tapa": tapa(), "rejilla": rejilla(), "tope": tope(), "cordon": cordon(), "papeles": papeles(171),
    }
    hoja, lugares, usado = acomodar(imagenes, 1024, 512, 4)
    # El cordón se repite a lo largo: sin este recorte se vería la junta entre tramos
    x, y, ancho, alto = lugares["cordon"]
    lugares["cordon"] = (x + 1, y + 1, ancho - 2, alto - 2)
    hoja.save(IMG / "suelo.png", optimize=True)
    escribir_lugares(RAIZ / "scripts/world/ground_atlas.gd", "GroundAtlas",
                     "Dónde está cada imagen dentro de suelo.png. Lo escribe herramientas/arte.", "assets/img/suelo.png", lugares)
    print(f"suelo.png: {len(lugares)} imágenes, ocupan {usado} de 512 de alto")
