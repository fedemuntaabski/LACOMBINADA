"""Saca fotos del juego en situaciones preparadas (tests/fotos.gd), sin mostrar ninguna ventana.

Uso: python herramientas/fotos.py [nombres]   Quedan en .capturas/, que no se sube al repositorio.
Ejemplo: python herramientas/fotos.py noche granada

Si ya había una foto con ese nombre la guarda como "<nombre>.antes.png" y dice cuánto cambió (necesita Pillow).
"""
import os
import re
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import oculto
from probar import RUIDO

RAIZ = Path(__file__).resolve().parent.parent
CARPETA = RAIZ / ".capturas"
A_LA_VEZ = min(4, max(1, (os.cpu_count() or 4) // 2))  # cada Godot usa también la placa de video


def sacar(nombres):
    return oculto.godot("res://tests/fotos.tscn", "--", str(CARPETA), *nombres)


def cambio(nombre):
    """Cuánto cambió la foto: qué parte de los píxeles se nota distinta. None si no había una anterior."""
    antes, ahora = CARPETA / f"{nombre}.antes.png", CARPETA / f"{nombre}.png"
    if not antes.exists() or not ahora.exists():
        return None
    if antes.read_bytes() == ahora.read_bytes():
        return 0.0
    from PIL import Image, ImageChops
    with Image.open(antes) as a, Image.open(ahora) as b:
        if a.size != b.size:
            return 100.0
        cuentas = ImageChops.difference(a.convert("RGB"), b.convert("RGB")).convert("L").histogram()
    return 100 * sum(cuentas[8:]) / sum(cuentas)


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    CARPETA.mkdir(exist_ok=True)
    (CARPETA / ".gdignore").touch()
    nombres = sys.argv[1:] or re.search(r"FOTOS (.+)", sacar(["lista"]))[1].split()
    for nombre in nombres:
        foto = CARPETA / f"{nombre}.png"
        if foto.exists():
            foto.replace(CARPETA / f"{nombre}.antes.png")
    with ThreadPoolExecutor(A_LA_VEZ) as a_la_vez:
        for salida in a_la_vez.map(sacar, [nombres[i::A_LA_VEZ] for i in range(min(A_LA_VEZ, len(nombres)))]):
            for linea in salida.splitlines():
                if any(p in linea for p in ("ERROR", "No existe", "   at: ")) and not any(ruido in linea for ruido in RUIDO):
                    print(linea)
    for nombre in nombres:
        distinta = cambio(nombre)
        if distinta is not None:
            print(f"{nombre:18} {'igual' if distinta == 0 else f'cambió el {distinta:.1f} % de la imagen'}")
    print(f"Fotos en {CARPETA}")


if __name__ == "__main__":
    main()
