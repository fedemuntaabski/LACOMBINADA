"""Dibuja en Blender los zombis, los jefes, los vehículos, el surtidor y la chatarra, y los deja en arte/.

Los modelos y las texturas (CC0, unos 70 MB) se bajan solos la primera vez a .fuentes/, que no se sube al repositorio.
Uso: python herramientas/arte figuras   (unos 5 minutos). Con BLENDER se indica dónde está Blender 5.
"""
import json
import os
import subprocess
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

from comun import IMG, RAIZ

FUENTES = RAIZ / ".fuentes"
BLENDER = os.environ.get("BLENDER", "E:/Blender/blender.exe")
CUERPOS = "human-base-meshes-bundle-v1.4.1"
MODELOS = ("old_tyre", "metal_jerrycan_green", "metal_toolbox", "crowbar_01", "rusted_wheel_rim_01")
TEXTURAS = ("rusty_metal_02", "metal_plate", "denim_fabric", "cotton_jersey", "brown_leather")
DIRECCIONES, CUADROS = 5, 6
# Lado de la celda de cada figura, en píxeles: entre 1,2 y 1,3 veces lo que ocupa en pantalla
CELDAS = {"fast_zombie": 126, "slow_zombie": 166, "explosive_zombie": 134, "spitter_zombie": 138, "buffer_zombie": 144,
          "brood_carrier": 166, "bruiser_boss": 290, "infector_boss": 232,
          "leaper_zombie": 116, "armored_zombie": 124, "stalker_boss": 218, "scrapper_boss": 240, "night_guard": 300,
          "hunter_zombie": 152, "butcher_zombie": 180, "electrician_zombie": 180, "digger_zombie": 192}
OBJETOS = {"player": 256, "car": 256, "motorcycle": 256, "armored": 256, "wheel": 128, "scrap": 96, "station": 160}
VEHICULOS = ("player", "car", "motorcycle", "armored")
CAPAS = ("top", "load")  # lo que se mueve aparte de la carrocería: con el borde más suave, porque va encima


def bajar(direccion, destino):
    destino.parent.mkdir(parents=True, exist_ok=True)
    pedido = urllib.request.Request(direccion, headers={"User-Agent": "la-combinada-arte/1.0"})
    with urllib.request.urlopen(pedido, timeout=120) as respuesta:
        destino.write_bytes(respuesta.read())


def traer_fuentes():
    FUENTES.mkdir(exist_ok=True)
    (FUENTES / ".gdignore").touch()
    if not (FUENTES / CUERPOS).exists():
        print("Bajando los cuerpos de Blender Studio (49 MB)…")
        paquete = FUENTES / "cuerpos.zip"
        bajar(f"https://download.blender.org/demo/asset-bundles/human-base-meshes/{CUERPOS}.zip", paquete)
        with zipfile.ZipFile(paquete) as z:
            z.extractall(FUENTES)
        paquete.unlink()
    for nombre in MODELOS + TEXTURAS:
        carpeta = FUENTES / nombre
        if carpeta.exists():
            continue
        print(f"Bajando {nombre} de Poly Haven…")
        indice = carpeta / "archivos.json"
        bajar(f"https://api.polyhaven.com/files/{nombre}", indice)
        archivos = json.loads(indice.read_text(encoding="utf-8"))
        if nombre in MODELOS:
            modelo = archivos["gltf"]["1k"]["gltf"]
            bajar(modelo["url"], carpeta / f"{nombre}.gltf")
            for lugar, dato in modelo["include"].items():
                if not (carpeta / lugar).resolve().is_relative_to(carpeta.resolve()):
                    raise SystemExit(f"Ruta rara en {nombre}: {lugar}")
                bajar(dato["url"], carpeta / lugar)
        else:
            bajar(archivos["Diffuse"]["1k"]["jpg"]["url"], carpeta / "Diffuse.jpg")


def blender(programa, *args):
    salida = subprocess.run([BLENDER, "-b", "--factory-startup", "--disable-autoexec", "--python-exit-code", "1", "-P",
                             str(RAIZ / "herramientas/blender" / programa), "--", str(FUENTES), *map(str, args)],
                            capture_output=True, text=True, encoding="utf-8", errors="replace",
                            env=os.environ | {"PYTHONDONTWRITEBYTECODE": "1"})
    if salida.returncode:
        raise SystemExit(f"Falló Blender con {programa}:\n{salida.stdout[-2500:]}\n{salida.stderr[-2500:]}")


def terminar(imagen, lado, contraste=1.2, brillo=1.1, contorno=.8):
    """Achica, da contraste y agrega un borde oscuro fino, que separa la figura del asfalto."""
    chica = imagen.convert("RGBa").resize((lado, lado), Image.LANCZOS).convert("RGBA")
    nitida = chica.filter(ImageFilter.UnsharpMask(1.0, 70, 0))
    datos = np.asarray(nitida, np.float32) / 255
    color, alfa = datos[..., :3], np.asarray(chica, np.float32)[..., 3] / 255
    color = np.clip((color * brillo - .24) * contraste + .24, 0, 1)
    borde = np.asarray(Image.fromarray((alfa * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(.7)), np.float32) / 255
    total = alfa + borde * contorno * (1 - alfa)
    color = color * (alfa / np.maximum(total, 1e-4))[..., None]
    return Image.fromarray((np.dstack([color, total]) * 255).round().astype(np.uint8), "RGBA")


def icono(retrato, lado=256):
    """El retrato dentro de un círculo oscuro, para la pestaña del navegador y el programa de Windows."""
    k = lado * 2
    fondo = Image.new("RGBA", (k, k))
    d = ImageDraw.Draw(fondo)
    d.ellipse([4, 4, k - 5, k - 5], (92, 24, 18, 255))
    d.ellipse([22, 22, k - 23, k - 23], (24, 17, 26, 255))
    redondo = Image.new("L", (k, k))
    ImageDraw.Draw(redondo).ellipse([22, 22, k - 23, k - 23], 255)
    figura = terminar(retrato, k, contorno=0)
    figura.putalpha(ImageChops.multiply(figura.getchannel("A"), redondo))
    fondo.alpha_composite(figura)
    final = fondo.resize((lado, lado), Image.LANCZOS)
    final.save(IMG / "icon.png", optimize=True)
    final.save(IMG / "icon.ico", sizes=[(n, n) for n in (16, 32, 48, 64, 128, 256)])


def main():
    pedidas = [a for a in sys.argv[2:] if a in CELDAS or a in OBJETOS or a in ("camioneta", "icono")]
    traer_fuentes()
    with tempfile.TemporaryDirectory() as carpeta:
        fotos = Path(carpeta)
        # "camioneta" son todos los vehículos y objetos; también se puede pedir uno solo por su nombre
        objetos = [o for o in OBJETOS if not pedidas or "camioneta" in pedidas or o in pedidas]
        if objetos:
            print("Vehículos y objetos…", flush=True)
            blender("camioneta.py", fotos, *objetos)
            for nombre in objetos:
                lado = OBJETOS[nombre]
                terminar(Image.open(fotos / f"{nombre}.png"), lado).save(RAIZ / f"arte/{nombre}.png", optimize=True)
                for capa in CAPAS if nombre in VEHICULOS else ():
                    terminar(Image.open(fotos / f"{nombre}_{capa}.png"), lado, contorno=.55).save(RAIZ / f"arte/{nombre}_{capa}.png", optimize=True)
        if not pedidas or "icono" in pedidas:
            print("Ícono…", flush=True)
            blender("figuras.py", fotos, "icono")
            icono(Image.open(fotos / "icono.png"))
        for nombre, lado in CELDAS.items():
            if pedidas and nombre not in pedidas:
                continue
            print(f"{nombre}…", flush=True)
            blender("figuras.py", fotos, nombre)
            hoja = Image.new("RGBA", (lado * CUADROS, lado * DIRECCIONES))
            for direccion in range(DIRECCIONES):
                for cuadro in range(CUADROS):
                    foto = Image.open(fotos / f"{nombre}_{direccion}_{cuadro}.png")
                    hoja.paste(terminar(foto, lado), (cuadro * lado, direccion * lado))
            hoja.save(RAIZ / f"arte/{nombre}.png", optimize=True)
