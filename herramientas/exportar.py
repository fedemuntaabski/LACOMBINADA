"""Exporta el juego a build/web y build/windows.

Uso: python herramientas/exportar.py [web] [windows] [medir]
`medir` es la versión web con la prueba de rendimiento en vez del menú: la usa medir.py.
Con GODOT se puede indicar dónde está el ejecutable de Godot 4.8.
"""
import base64
import hashlib
import json
import lzma
import os
import re
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT", "G:/Godot/Godot_v4.8-stable_win64_console.exe")


def exportar(nombre, archivo):
    destino = RAIZ / "build" / nombre.lower() / archivo
    shutil.rmtree(destino.parent, ignore_errors=True)
    destino.parent.mkdir(parents=True)
    (RAIZ / "build/.gdignore").touch()  # que Godot no importe lo exportado
    salida = subprocess.run([GODOT, "--headless", "--path", str(RAIZ), "--export-release", nombre, str(destino)],
                            capture_output=True, text=True, encoding="utf-8", errors="replace")
    if salida.returncode or not destino.exists() or "SCRIPT ERROR" in salida.stderr:
        raise SystemExit(f"Falló la exportación de {nombre}:\n{salida.stdout[-3000:]}\n{salida.stderr[-3000:]}")
    licencias(destino.parent)
    return destino.parent


def licencias(carpeta):
    """Junta en licencias.txt los textos que hay que repartir con el juego. Se abre desde Créditos."""
    motor = RAIZ / f"build/{carpeta.name}.tmp"  # uno por versión: se pueden exportar varias a la vez
    subprocess.run([GODOT, "--headless", "--path", str(RAIZ), "--script", str(RAIZ / "herramientas/licencias.gd"), "--", str(motor)],
                   capture_output=True, check=True)
    textos = [(RAIZ / archivo).read_text(encoding="utf-8") for archivo in
              ("CREDITOS.md", "assets/sfx/CREDITOS.md", "LICENSE", "LICENSE-ARTE", "assets/fonts/OFL.txt", "assets/fonts/DejaVu.txt")]
    textos.append(motor.read_text(encoding="utf-8"))
    motor.unlink()
    # Con la marca del principio los navegadores muestran bien los acentos en cualquier hosting
    (carpeta / "licencias.txt").write_text(f"\n\n{'=' * 70}\n\n".join(texto.strip() for texto in textos) + "\n",
                                           encoding="utf-8-sig", newline="\n")


def revisar_clases():
    """El motor de la web no trae todas las clases de Godot. En la PC andan igual, así que el error se vería recién al publicar."""
    faltan = "|".join(clase for clase in json.loads((RAIZ / "web/perfil.json").read_text())["disabled_classes"])
    for script in sorted((RAIZ / "scripts").rglob("*.gd")):
        for numero, linea in enumerate(script.read_text(encoding="utf-8").splitlines(), 1):
            codigo = re.sub(r'"[^"]*"', '""', linea).split("#")[0]
            if clase := re.search(rf"\b({faltan})\b", codigo):
                raise SystemExit(f"{script.relative_to(RAIZ)}:{numero} usa {clase[1]}, que el motor recortado de la web no trae.\n"
                                 "Usá otra clase, o sacala de web/perfil.json y recompilá el motor (cómo, en web/motor.py).")


def comprimir(archivo):
    """Ocupa un cuarto menos que gzip. Lo abre web/descarga.js."""
    datos = archivo.read_bytes()
    filtro = {"id": lzma.FILTER_LZMA1, "preset": 9 | lzma.PRESET_EXTREME, "dict_size": 1 << 24, "nice_len": 273}
    junto = lzma.compress(datos, format=lzma.FORMAT_ALONE, filters=[filtro])
    # Python no anota cuánto mide al abrirlo, y hay que saberlo para reservar la memoria
    archivo.with_name(archivo.name + ".lzma").write_bytes(junto[:5] + len(datos).to_bytes(8, "little") + junto[13:])


def web(nombre="Web"):
    revisar_clases()
    carpeta = exportar(nombre, "index.html")
    grandes = [carpeta / "index.wasm", carpeta / "index.pck"]
    with ThreadPoolExecutor() as a_la_vez:
        list(a_la_vez.map(comprimir, grandes))
    for archivo in ("red.js", "guardado.js", "descarga.js"):
        shutil.copy(RAIZ / "web" / archivo, carpeta)
    abridor = base64.b64encode((RAIZ / "web/descomprimir.wasm").read_bytes()).decode()
    reemplazar(carpeta / "descarga.js", lambda texto: texto.replace("DESCOMPRIMIR_WASM", abridor))
    shutil.copytree(RAIZ / "music", carpeta / "music", ignore=shutil.ignore_patterns("*.import"))
    # Cada archivo lleva en su dirección la huella de su contenido: al actualizar el juego nadie se queda con uno viejo
    # guardado, y lo que no cambió no se vuelve a bajar. La versión junta todo: con ella se encuentran los del equipo.
    version = hashlib.sha256()
    for archivo in ("index.js", "index.pck", "index.wasm", "red.js"):
        version.update((carpeta / archivo).read_bytes())

    def huellas(texto):
        texto = texto.replace("VERSION_DEL_JUEGO", version.hexdigest()[:12])
        return re.sub(r"HUELLA\(([\w.]+)\)", lambda m: hashlib.sha256((carpeta / m[1]).read_bytes()).hexdigest()[:12], texto)

    for archivo in ("index.html", "guardado.js"):
        reemplazar(carpeta / archivo, huellas)
    for archivo in grandes:
        archivo.unlink()  # solo se publica el comprimido
    return carpeta


def reemplazar(archivo, cambio):
    archivo.write_text(cambio(archivo.read_text(encoding="utf-8")), encoding="utf-8", newline="\n")


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    sys.stderr.reconfigure(encoding="utf-8")
    if not shutil.which(GODOT):
        raise SystemExit(f"No encuentro Godot 4.8 en {GODOT}.\nBajalo de https://godotengine.org/download y poné su ubicación en la variable de entorno GODOT.")
    pedidos = sys.argv[1:] or ["web", "windows"]
    for pedido in pedidos:
        carpeta = exportar("Windows", "LaCombinada.exe") if pedido == "windows" else web(pedido.capitalize())
        print(f"{pedido}: {carpeta}")
        for archivo in sorted(carpeta.rglob("*")):
            if archivo.is_file():
                print(f"  {archivo.stat().st_size / 1e6:7.2f} MB  {archivo.relative_to(carpeta)}")


if __name__ == "__main__":
    main()
