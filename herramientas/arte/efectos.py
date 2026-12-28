"""Genera assets/img/efectos.png: las 16 figuras que usan las partículas, en una grilla de 4 por 4.

El orden es el mismo de ParticlePool.Kind y de la tabla de shaders/particles.gdshader.
Uso: python herramientas/arte efectos
"""
import math

import numpy as np
from PIL import Image

from comun import IMG, con_alfa, distancia_al_centro, mascara, ruido, ruido_en_angulo, suave

LADO = 128
BLANCO = (255, 255, 255)


def halo():
    radio, _ = distancia_al_centro(LADO)
    return con_alfa(BLANCO, (1 - suave(radio, 0, 0.98)) ** 2)


def trazo(grosor, punta):
    """Raya horizontal con la punta a la derecha y la cola que se pierde."""
    y, x = (np.mgrid[0:LADO, 0:LADO] + 0.5) / LADO * 2 - 1
    largo = suave(x, -1, punta) * (1 - suave(x, punta, 0.97))
    return con_alfa(BLANCO, np.exp(-(y / (grosor * (0.35 + 0.65 * largo))) ** 2) * largo)


def humo(semilla):
    radio, angulo = distancia_al_centro(LADO)
    borde = 0.62 + 0.34 * ruido_en_angulo(angulo, 9, semilla)
    volumen = ruido(LADO, LADO, 1.5, semilla + 1)
    y = np.linspace(0, 1, LADO)[:, None]
    gris = 255 * (0.62 + 0.38 * volumen) * (1.06 - 0.3 * y)
    return con_alfa(gris[..., None], (1 - suave(radio, borde * 0.35, borde)) * (0.55 + 0.45 * volumen))


def fuego(semilla):
    """Bola de fuego: el centro más claro y lenguas en el borde."""
    radio, angulo = distancia_al_centro(LADO)
    borde = 0.55 + 0.4 * ruido_en_angulo(angulo, 11, semilla)
    volumen = ruido(LADO, LADO, 1.3, semilla + 1)
    fuerza = (1 - suave(radio, borde * 0.2, borde)) * (0.45 + 0.75 * volumen)
    color = np.stack([np.full_like(fuerza, 255), 150 + 105 * suave(fuerza, 0.2, 0.9), 90 + 165 * suave(fuerza, 0.55, 1.0)], -1)
    return con_alfa(color, fuerza)


def fogonazo():
    """Llama de la boca del caño, hacia la derecha: nace en el borde izquierdo."""
    y, x = np.mgrid[0:LADO, 0:LADO]
    x, y = (x + 0.5) / LADO, (y + 0.5) / LADO * 2 - 1
    fuerza = np.zeros((LADO, LADO))
    for angulo, largo, ancho in ((0, 0.98, 0.2), (0.5, 0.62, 0.13), (-0.5, 0.6, 0.13), (1.0, 0.36, 0.1), (-1.0, 0.38, 0.1)):
        u = (x * math.cos(angulo) + y / 2 * math.sin(angulo)) / largo
        v = (-x * math.sin(angulo) + y / 2 * math.cos(angulo))
        grosor = ancho * np.clip(u * 5, 0, 1) * np.clip(1 - u, 0, 1) ** 0.7 + 1e-4
        fuerza = np.maximum(fuerza, np.exp(-(v / grosor * 1.25) ** 2) * (u > 0) * (u < 1) * (1 - u * 0.35))
    color = np.stack([np.full_like(fuerza, 255), 170 + 85 * fuerza, 70 + 185 * fuerza ** 2], -1)
    return con_alfa(color, fuerza)


def estrella():
    radio, angulo = distancia_al_centro(LADO)
    puntas = 0.3 + 0.68 * ruido_en_angulo(angulo, 14, 33) ** 2
    fuerza = np.maximum((1 - suave(radio, 0, puntas)) ** 1.3, (1 - suave(radio, 0, 0.45)))
    color = np.stack([np.full_like(fuerza, 255), 185 + 70 * fuerza, 90 + 165 * fuerza], -1)
    return con_alfa(color, fuerza)


def onda():
    radio, _ = distancia_al_centro(LADO)
    return con_alfa(BLANCO, suave(radio, 0.55, 0.9) ** 2 * (1 - suave(radio, 0.9, 0.98)))


def vaina():
    """Cápsula servida. Ocupa el medio de la celda; en el juego se dibuja chica."""
    forma = mascara(LADO, LADO, lambda d, k: (d.rounded_rectangle([18 * k, 44 * k, 112 * k, 84 * k], 5 * k, 255),
                                              d.rectangle([12 * k, 40 * k, 24 * k, 88 * k], 255)))
    y = np.arange(LADO)[:, None] * np.ones((1, LADO))
    luz = 0.55 + 0.75 * np.exp(-((y - 56) / 9) ** 2)
    return con_alfa(np.clip(255 * luz, 0, 255)[..., None], forma)


def gotas():
    azar = np.random.default_rng(51)

    def dibujar(d, k):
        for _ in range(15):
            a, r = azar.random() * math.tau, azar.random() ** 0.7 * 46
            t = 3 + azar.random() * 9 * (1.2 - r / 50)
            x, y = 64 + math.cos(a) * r, 64 + math.sin(a) * r
            d.ellipse([(x - t) * k, (y - t) * k, (x + t) * k, (y + t) * k], 255)
    return con_alfa(BLANCO, mascara(LADO, LADO, dibujar))


def salpicon(semilla):
    """Mancha en el piso."""
    azar = np.random.default_rng(semilla)
    radio, angulo = distancia_al_centro(LADO)
    borde = 0.28 + 0.44 * ruido_en_angulo(angulo, 15, semilla) ** 2
    forma = 1 - suave(radio, borde - 0.05, borde + 0.03)

    def dibujar(d, k):
        for _ in range(24):
            a, r = azar.random() * math.tau, 24 + azar.random() * 34
            t = (66 - r) * 0.13 * azar.random() + 0.8
            x, y = 64 + math.cos(a) * r, 64 + math.sin(a) * r
            d.ellipse([(x - t) * k, (y - t) * k, (x + t) * k, (y + t) * k], 255)
    forma = np.maximum(forma, mascara(LADO, LADO, dibujar))
    return con_alfa((255 * (0.6 + 0.4 * ruido(LADO, LADO, 1.0, semilla + 1)))[..., None], forma * 0.92)


def quemado():
    radio, angulo = distancia_al_centro(LADO)
    rayos = 0.55 + 0.42 * ruido_en_angulo(angulo, 26, 71)
    fuerza = (1 - suave(radio, rayos * 0.25, rayos)) * (0.6 + 0.4 * ruido(LADO, LADO, 0.9, 72))
    return con_alfa(BLANCO, fuerza)


def pedazo():
    forma = mascara(LADO, LADO, lambda d, k: d.polygon([(x * k, y * k) for x, y in ((22, 50), (58, 18), (104, 40), (110, 82), (66, 108), (28, 90))], 255))
    y, x = np.mgrid[0:LADO, 0:LADO]
    return con_alfa((255 * np.where(x + y < 122, 1.0, 0.55))[..., None], forma)


def main():
    figuras = [halo(), trazo(0.16, 0.72), humo(11), humo(17), fuego(21), fuego(27), fogonazo(), onda(),
               vaina(), gotas(), salpicon(61), quemado(), pedazo(), estrella(), trazo(0.34, 0.8), salpicon(67)]
    hoja = Image.new("RGBA", (LADO * 4, LADO * 4))
    for i, figura in enumerate(figuras):
        # Un margen vacío: al achicar, cada figura no toma color de la de al lado
        hoja.paste(figura.resize((LADO - 8, LADO - 8), Image.LANCZOS), (i % 4 * LADO + 4, i // 4 * LADO + 4))
    hoja.save(IMG / "efectos.png", optimize=True)
    print(f"efectos.png: {len(figuras)} figuras")
