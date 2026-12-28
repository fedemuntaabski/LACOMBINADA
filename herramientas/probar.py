"""Revisa todo lo que no necesita una pantalla, todo a la vez: pruebas del juego, balance y clases que faltan en el motor web.

Uso: python herramientas/probar.py          unos segundos; termina con 1 si algo falla
     python herramientas/probar.py hook     lo llama Claude Code al terminar (.claude/settings.json): solo corre si
                                            cambió el juego desde la última vez que pasó, y solo habla si algo falla
"""
import json
import os
import re
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import exportar

RAIZ = Path(__file__).resolve().parent.parent
GODOT = exportar.GODOT
MARCA = RAIZ / ".medidas/probado"
CLASES = RAIZ / ".godot/global_script_class_cache.cfg"
FUENTES = ("scripts", "tests", "scenes", "shaders", "assets", "project.godot")
# Avisos de Godot al cerrar que no dicen nada del juego
RUIDO = ("ObjectDB instances", "resources still in use", "at: cleanup", "at: clear", "Godot Engine v")


def correr(*orden, espera=100):
    r = subprocess.run(orden, cwd=RAIZ, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=espera)
    return r.returncode, r.stdout + r.stderr


def godot(*orden):
    codigo, salida = correr(GODOT, "--headless", "--path", str(RAIZ), *orden)
    lineas = [linea for linea in salida.splitlines() if linea.strip() and not any(ruido in linea for ruido in RUIDO)]
    # Un error de código no siempre hace fallar la prueba que lo provoca
    return codigo or int(any("SCRIPT ERROR" in linea or "Parse Error" in linea for linea in lineas)), "\n".join(lineas)


def pruebas(archivo):
    return godot("res://tests/tests.tscn", "--", archivo)


def balance():
    codigo, salida = correr(sys.executable, "herramientas/balance", "revisar")
    return codigo, salida if codigo else "sin errores"


def clases():
    try:
        exportar.revisar_clases()
    except SystemExit as error:
        return 1, str(error)
    return 0, "el motor web trae todo lo que se usa"


def probar():
    """Devuelve [(nombre, código, salida, segundos)]."""
    archivos = [a.name for a in sorted((RAIZ / "tests").glob("test_*.gd")) if a.name != "test_case.gd"]
    tareas = {archivo: (pruebas, archivo) for archivo in archivos} | {"balance": (balance,), "clases": (clases,)}

    def cronometrar(tarea):
        nombre, (funcion, *args) = tarea
        inicio = time.time()
        codigo, salida = funcion(*args)
        return nombre, codigo, salida, time.time() - inicio

    if falta_importar():
        godot("--import")
        CLASES.touch()
    with ThreadPoolExecutor(max(2, (os.cpu_count() or 4) // 2)) as a_la_vez:
        return list(a_la_vez.map(cronometrar, tareas.items()))


def falta_importar():
    """Importar tarda más que todas las pruebas: solo hace falta si cambió una imagen o un sonido, o si hay una clase nueva."""
    if cambio_desde(CLASES, ("assets",)):
        return True
    conocidas = set(re.findall(r'"class": &"(\w+)"', CLASES.read_text(encoding="utf-8")))
    actuales = {nombre for a in (RAIZ / "scripts").rglob("*.gd") for nombre in re.findall(r"^class_name (\w+)", a.read_text(encoding="utf-8"), re.M)}
    return not actuales <= conocidas


def cambio_desde(marca, fuentes=FUENTES):
    if not marca.exists():
        return True
    archivos = (a for fuente in fuentes for a in [RAIZ / fuente, *(RAIZ / fuente).rglob("*")])
    return any(a.stat().st_mtime > marca.stat().st_mtime for a in archivos if a.is_file())


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    sys.stderr.reconfigure(encoding="utf-8")
    es_hook = "hook" in sys.argv
    if es_hook:
        # Si ya frenó una vez, no insiste: evita quedar dando vueltas
        if json.load(sys.stdin).get("stop_hook_active") or not cambio_desde(MARCA):
            return 0
    inicio = time.time()
    resultados = probar()
    fallas = [r for r in resultados if r[1]]
    if not fallas:
        MARCA.parent.mkdir(exist_ok=True)
        (MARCA.parent / ".gdignore").touch()
        MARCA.touch()
    if es_hook:
        for nombre, _, salida, _ in fallas:
            print(f"{nombre} falla:\n{salida[-1500:]}", file=sys.stderr)
        return 2 if fallas else 0
    for nombre, codigo, salida, segundos in resultados:
        print(f"{'✖' if codigo else '✔'} {nombre:18} {segundos:4.1f} s  {salida.strip()[-3000:]}")
    print(f"\n{'HAY FALLAS' if fallas else 'Todo bien'}, en {time.time() - inicio:.1f} s")
    return int(bool(fallas))


if __name__ == "__main__":
    sys.exit(main())
