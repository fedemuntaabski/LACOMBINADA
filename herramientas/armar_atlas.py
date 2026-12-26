"""Junta las imágenes de arte/ en una sola (assets/img/atlas.png) y anota dónde quedó cada una (scripts/atlas.gd).

Con todo en la misma imagen la placa de video dibuja casi toda la partida de una sola pasada.
Uso: python herramientas/armar_atlas.py (necesita Pillow)
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parent.parent
LADO = 1024
MARGEN = 8  # separación, para que al achicar no se mezclen los vecinos
RADIO_AURA = 150  # GameConfig.BUFFER_AURA_RADIUS


def suave(ancho, alto, dibujar):
    """Dibuja en blanco a 4 veces el tamaño y achica, para que los bordes queden suaves."""
    mascara = Image.new("L", (ancho * 4, alto * 4))
    dibujar(ImageDraw.Draw(mascara), 4)
    imagen = Image.new("RGBA", (ancho, alto), (255, 255, 255, 0))
    imagen.putalpha(mascara.resize((ancho, alto), Image.LANCZOS))
    return imagen


def aro_punteado():
    """Rayas de 10 píxeles separadas por 10, de 2 de ancho, a una vez y media su tamaño."""
    lado, escala = 456, 1.5

    def dibujar(d, k):
        centro, radio, paso = lado * k / 2, RADIO_AURA * escala * k, 20 / RADIO_AURA
        caja = [centro - radio - escala * k, centro - radio - escala * k, centro + radio + escala * k, centro + radio + escala * k]
        for i in range(int(math.tau / paso)):
            d.arc(caja, math.degrees(i * paso), math.degrees((i + 0.5) * paso), 255, round(2 * escala * k))
    return suave(lado, lado, dibujar)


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


def main():
    imagenes = {f.stem: Image.open(f).convert("RGBA") for f in sorted((RAIZ / "arte").glob("*.png"))}
    imagenes["white"] = Image.new("RGBA", (32, 32), (255, 255, 255, 255))
    imagenes["small_disc"] = suave(64, 64, lambda d, k: d.ellipse([2 * k, 2 * k, 62 * k - 1, 62 * k - 1], 255))
    imagenes["diamond"] = suave(24, 36, lambda d, k: d.polygon([(12 * k, 0), (24 * k, 18 * k), (12 * k, 36 * k), (0, 18 * k)], 255))
    imagenes["dashed_ring"] = aro_punteado()
    imagenes["orb_normal"] = orbe((100, 180, 255), (50, 100, 200))
    imagenes["orb_special"] = orbe((255, 180, 100), (200, 100, 50))
    imagenes["orb_unique"] = orbe((255, 100, 255), (200, 50, 200))

    atlas, lugares = Image.new("RGBA", (LADO, LADO)), {}
    # Se llenan estantes de mayor a menor altura, usando el primero que tenga lugar
    estantes, abajo = [], MARGEN
    for nombre, imagen in sorted(imagenes.items(), key=lambda par: (-par[1].height, par[0])):
        ancho, alto = imagen.width + MARGEN * 2, imagen.height + MARGEN * 2
        estante = next((e for e in estantes if e[0] + ancho <= LADO and alto <= e[2]), None)
        if estante is None:
            estante = [0, abajo - MARGEN, alto]
            abajo += alto
            estantes.append(estante)
        x, y = estante[0] + MARGEN, estante[1] + MARGEN
        estante[0] += ancho
        if y + imagen.height > LADO:
            raise SystemExit(f"No entra {nombre}: hay que agrandar LADO")
        atlas.paste(imagen, (x, y))
        lugares[nombre] = (x, y, imagen.width, imagen.height)
    x, y, ancho, alto = lugares["white"]
    lugares["white"] = (x + 12, y + 12, ancho - 24, alto - 24)  # solo el medio: el borde se mezcla con el fondo

    atlas.save(RAIZ / "assets/img/atlas.png", optimize=True)
    lineas = ["class_name Atlas", "## Dónde está cada imagen dentro de atlas.png. Lo escribe herramientas/armar_atlas.py.", "",
              'const TEXTURE := preload("res://assets/img/atlas.png")']
    lineas += [f"const {nombre.upper()} := Rect2({', '.join(map(str, lugar))})" for nombre, lugar in sorted(lugares.items())]
    (RAIZ / "scripts/atlas.gd").write_text("\n".join(lineas) + "\n", encoding="utf-8", newline="\n")
    print(f"{len(lugares)} imágenes, ocupan {abajo} de {LADO} de alto")


main()
