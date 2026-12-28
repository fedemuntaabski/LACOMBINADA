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


def acomodar(imagenes, lado_x, lado_y, margen):
    """Ubica las imágenes, de mayor a menor, en el hueco más alto donde entren. Devuelve la hoja y el lugar de cada una."""
    hoja, lugares, usado = Image.new("RGBA", (lado_x, lado_y)), {}, 0
    perfil = np.zeros(lado_x, int)  # hasta dónde está ocupada cada columna
    for nombre, imagen in sorted(imagenes.items(), key=lambda par: (-par[1].height, -par[1].width, par[0])):
        ancho, alto = imagen.width + margen * 2, imagen.height + margen * 2
        if ancho > lado_x:
            raise SystemExit(f"{nombre} es más ancha que la hoja")
        alturas = np.lib.stride_tricks.sliding_window_view(perfil, ancho).max(1)
        x = int(alturas.argmin())
        y = int(alturas[x])
        if y + alto > lado_y:
            raise SystemExit(f"No entra {nombre}: hay que agrandar la hoja")
        perfil[x:x + ancho] = y + alto
        usado = max(usado, y + alto)
        hoja.paste(imagen, (x + margen, y + margen))
        lugares[nombre] = (x + margen, y + margen, imagen.width, imagen.height)
    return hoja, lugares, usado


def escribir_lugares(archivo, clase, comentario, textura, lugares, otras=()):
    """Anota en un script de Godot dónde quedó cada imagen. `otras` son líneas que se agregan al final."""
    lineas = [f"class_name {clase}", f"## {comentario}", "", f'const TEXTURE := preload("res://{textura}")']
    lineas += [f"const {nombre.upper()} := Rect2({', '.join(map(str, lugar))})" for nombre, lugar in sorted(lugares.items())] + list(otras)
    archivo.write_text("\n".join(lineas) + "\n", encoding="utf-8", newline="\n")
