"""Genera las imágenes del juego que salen de un cálculo, y las hojas que juntan varias en una.

Uso: python herramientas/arte [atlas] [suelo] [efectos] [hud]   (sin nada, esas cuatro; necesita Pillow y numpy)
     python herramientas/arte figuras [zombi]   vuelve a dibujar los personajes; necesita Blender y va siempre sola
"""
import importlib
import sys

sys.stdout.reconfigure(encoding="utf-8")
PARTES = ("atlas", "suelo", "efectos", "hud")
pedidas = sys.argv[1:] or PARTES
if pedidas[0] == "figuras":
    pedidas = ("figuras", "atlas")
if desconocidas := set(pedidas) - {*PARTES, "figuras"}:
    raise SystemExit(f"No conozco {', '.join(desconocidas)}. Opciones: figuras, {', '.join(PARTES)}")
for parte in pedidas:
    importlib.import_module(parte).main()
