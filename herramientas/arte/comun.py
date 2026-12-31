"""Funciones que comparten los generadores de imágenes: ruido, manchas, grietas y armado de hojas."""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = Path(__file__).resolve().parents[2]
IMG = RAIZ / "assets/img"


def ruido(alto, ancho, aspereza, semilla, desde=0.0):
    """Ruido fractal de 0 a 1 que se repite sin costura. Más `aspereza`, manchas más grandes; `desde` quita las más grandes."""
    azar = np.random.default_rng(semilla)
    fy, fx = np.fft.fftfreq(alto)[:, None] * alto, np.fft.rfftfreq(ancho)[None, :] * ancho
    frecuencia = np.hypot(fy, fx)
    frecuencia[0, 0] = 1
    filtro = frecuencia ** -aspereza * (frecuencia >= desde)
    filtro[0, 0] = 0
    campo = np.fft.irfft2(np.fft.rfft2(azar.standard_normal((alto, ancho))) * filtro, s=(alto, ancho))
    return escalar(campo, *np.percentile(campo, [1, 99]))


def escalar(valor, desde, hasta):
    return np.clip((valor - desde) / (hasta - desde), 0, 1)


def suave(valor, desde, hasta):
    t = escalar(valor, desde, hasta)
    return t * t * (3 - 2 * t)


def grietas(lado, puntos, grosor, semilla, repetir=True):
    """Bordes de un mosaico de Voronoi, torcidos con ruido: 1 en la grieta y 0 afuera."""
    azar = np.random.default_rng(semilla)
    centros = azar.random((puntos, 2)) * lado
    y, x = np.mgrid[0:lado, 0:lado].astype(np.float32)
    x = x + (ruido(lado, lado, 1.6, semilla + 1) - 0.5) * lado * 0.12
    y = y + (ruido(lado, lado, 1.6, semilla + 2) - 0.5) * lado * 0.12
    cerca = np.full((2, lado, lado), 1e9, np.float32)
    corridas = (-lado, 0, lado) if repetir else (0,)
    for cy, cx in centros:
        for dy in corridas:
            for dx in corridas:
                d = np.hypot(x - cx - dx, y - cy - dy)
                cerca[1] = np.where(d < cerca[0], cerca[0], np.minimum(cerca[1], d))
                cerca[0] = np.minimum(cerca[0], d)
    return 1 - suave(cerca[1] - cerca[0], grosor * 0.3, grosor * 1.6)


def gris_a_imagen(gris, tinte=(1.0, 1.0, 1.0)):
    canales = [np.clip(gris * t, 0, 255) for t in tinte]
    return Image.fromarray(np.stack(canales, -1).round().astype(np.uint8), "RGB")


def con_alfa(color, alfa):
    """Imagen de un color (o una matriz de colores) con la transparencia dada, de 0 a 1."""
    alto, ancho = alfa.shape
    salida = np.empty((alto, ancho, 4))
    salida[..., :3] = color
    salida[..., 3] = np.clip(alfa, 0, 1) * 255
    return Image.fromarray(np.clip(salida, 0, 255).round().astype(np.uint8), "RGBA")


def mascara(ancho, alto, dibujar, desenfoque=0.0):
    """Dibuja a 4 veces el tamaño y achica, para que los bordes queden suaves. Devuelve una matriz de 0 a 1."""
    imagen = Image.new("L", (ancho * 4, alto * 4))
    dibujar(ImageDraw.Draw(imagen), 4)
    if desenfoque:
        imagen = imagen.filter(ImageFilter.GaussianBlur(desenfoque * 4))
    return np.asarray(imagen.resize((ancho, alto), Image.LANCZOS)) / 255


def distancia_al_centro(lado):
    """0 en el centro y 1 en el medio de cada borde; y el ángulo."""
    y, x = (np.mgrid[0:lado, 0:lado] + 0.5) / lado * 2 - 1
    return np.hypot(x, y), np.arctan2(y, x)


def ruido_en_angulo(angulo, puntas, semilla):
    """Ruido de 0 a 1 que depende solo del ángulo y cierra al dar la vuelta."""
    valores = np.random.default_rng(semilla).random(puntas)
    t = (angulo + math.pi) / math.tau * puntas
    i = np.floor(t).astype(int)
    f = t - i
    f = f * f * (3 - 2 * f)
    return valores[i % puntas] * (1 - f) + valores[(i + 1) % puntas] * f


def _repartir(medidas, lado_x, lado_y, orden, puntaje):
    """Pone cada rectángulo en el hueco libre donde mejor calza, y parte los huecos que toca. None si alguno no entra."""
    libres, puestos = np.array([[0, 0, lado_x, lado_y]]), {}
    for nombre, ancho, alto in sorted(medidas, key=orden):
        sobra_x, sobra_y = libres[:, 2] - libres[:, 0] - ancho, libres[:, 3] - libres[:, 1] - alto
        entra = (sobra_x >= 0) & (sobra_y >= 0)
        if not entra.any():
            return None
        nota = np.where(entra, puntaje(libres, sobra_x, sobra_y, alto), np.inf)
        x, y = (int(v) for v in libres[nota.argmin()][:2])
        puestos[nombre] = (x, y)
        toca = (libres[:, 0] < x + ancho) & (libres[:, 2] > x) & (libres[:, 1] < y + alto) & (libres[:, 3] > y)
        x1, y1, x2, y2 = libres[toca].T
        partes = np.concatenate([np.stack(lados, 1) for lados in (
            (x1, y1, np.full_like(x1, x), y2), (np.full_like(x1, x + ancho), y1, x2, y2),
            (x1, y1, x2, np.full_like(x1, y)), (x1, np.full_like(x1, y + alto), x2, y2))])
        partes = partes[(partes[:, 2] > partes[:, 0]) & (partes[:, 3] > partes[:, 1])]
        libres = np.unique(np.concatenate([libres[~toca], partes]), axis=0)
        # Los huecos que están enteros adentro de otro sobran
        adentro = ((libres[:, None, :2] >= libres[None, :, :2]).all(2) & (libres[:, None, 2:] <= libres[None, :, 2:]).all(2)).sum(1)
        libres = libres[adentro == 1]
    return puestos


ORDENES = (lambda m: (-m[2], -m[1], m[0]), lambda m: (-m[1] * m[2], m[0]), lambda m: (-max(m[1:]), -min(m[1:]), m[0]), lambda m: (-m[1] - m[2], m[0]))
PUNTAJES = (lambda libres, dx, dy, alto: np.minimum(dx, dy) * 4096 + np.maximum(dx, dy),
            lambda libres, dx, dy, alto: (libres[:, 1] + alto) * 4096 + libres[:, 0],
            lambda libres, dx, dy, alto: (libres[:, 2] - libres[:, 0]) * (libres[:, 3] - libres[:, 1]) * 4096 + np.minimum(dx, dy))


def acomodar(imagenes, lado_x, lado_y, margen):
    """Ubica las imágenes lo más juntas que puede: prueba varias maneras y se queda con la que ocupa menos alto.
    Devuelve la hoja, el lugar de cada una y hasta dónde llega."""
    medidas = [(nombre, imagen.width + margen * 2, imagen.height + margen * 2) for nombre, imagen in imagenes.items()]
    mejor, usado = None, lado_y + 1
    for orden in ORDENES:
        for puntaje in PUNTAJES:
            puestos = _repartir(medidas, lado_x, lado_y, orden, puntaje)
            alto = max(puestos[n][1] + a for n, _, a in medidas) if puestos else lado_y + 1
            if alto < usado:
                mejor, usado = puestos, alto
    if mejor is None:
        raise SystemExit(f"No entran {len(medidas)} imágenes en {lado_x} x {lado_y}: hay que achicarlas")
    hoja, lugares = Image.new("RGBA", (lado_x, lado_y)), {}
    for nombre, (x, y) in mejor.items():
        imagen = imagenes[nombre]
        hoja.paste(imagen, (x + margen, y + margen))
        lugares[nombre] = (x + margen, y + margen, imagen.width, imagen.height)
    return hoja, lugares, usado


def escribir_lugares(archivo, clase, comentario, textura, lugares, otras=()):
    """Anota en un script de Godot dónde quedó cada imagen. `otras` son líneas que se agregan al final."""
    lineas = [f"class_name {clase}", f"## {comentario}", "", f'const TEXTURE := preload("res://{textura}")']
    lineas += [f"const {nombre.upper()} := Rect2({', '.join(map(str, lugar))})" for nombre, lugar in sorted(lugares.items())] + list(otras)
    archivo.write_text("\n".join(lineas) + "\n", encoding="utf-8", newline="\n")
