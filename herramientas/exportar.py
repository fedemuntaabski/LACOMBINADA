"""Exporta el juego a build/web y build/windows.

Uso: python herramientas/exportar.py [web] [windows]
Con GODOT se puede indicar dónde está el ejecutable de Godot 4.8.
"""
import gzip
import hashlib
import os
import shutil
import subprocess
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT", "G:/Godot/Godot_v4.8-stable_win64_console.exe")


def exportar(nombre, archivo):
    destino = RAIZ / "build" / nombre.lower() / archivo
    shutil.rmtree(destino.parent, ignore_errors=True)
    destino.parent.mkdir(parents=True)
    salida = subprocess.run([GODOT, "--headless", "--path", str(RAIZ), "--export-release", nombre, str(destino)],
                            capture_output=True, text=True, encoding="utf-8", errors="replace")
    if salida.returncode or not destino.exists() or "SCRIPT ERROR" in salida.stderr:
        raise SystemExit(f"Falló la exportación de {nombre}:\n{salida.stdout[-3000:]}\n{salida.stderr[-3000:]}")
    return destino.parent


def web():
    carpeta = exportar("Web", "index.html")
    motor = carpeta / "index.wasm"
    (carpeta / "index.wasm.gz").write_bytes(gzip.compress(motor.read_bytes(), 9, mtime=0))
    motor.unlink()
    shutil.copytree(RAIZ / "music", carpeta / "music", ignore=shutil.ignore_patterns("*.import"))
    # La versión va en la dirección de cada archivo: al actualizar el juego nadie se queda con uno viejo guardado
    huella = hashlib.sha256()
    for nombre in ("index.js", "index.pck", "index.wasm.gz"):
        huella.update((carpeta / nombre).read_bytes())
    pagina = carpeta / "index.html"
    pagina.write_text(pagina.read_text(encoding="utf-8").replace("VERSION_DEL_JUEGO", huella.hexdigest()[:12]),
                      encoding="utf-8", newline="\n")
    return carpeta


def main():
    pedidos = sys.argv[1:] or ["web", "windows"]
    for pedido in pedidos:
        carpeta = web() if pedido == "web" else exportar("Windows", "LaCombinada.exe")
        print(f"{pedido}: {carpeta}")
        for archivo in sorted(carpeta.rglob("*")):
            if archivo.is_file():
                print(f"  {archivo.stat().st_size / 1e6:7.2f} MB  {archivo.relative_to(carpeta)}")


main()
