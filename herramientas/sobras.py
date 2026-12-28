"""Busca lo que quedó en el proyecto y ya no se usa: imágenes, sonidos, código y valores. No borra nada, solo avisa.

Uso: python herramientas/sobras.py          tarda un par de segundos

Una cosa cuenta como usada si su nombre aparece en algún otro lado, aunque sea en las pruebas o escrita como texto.
"""
import re
import sys
from collections import Counter
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
CONFIG = "scripts/config/game_config.gd"
CODIGO = (".gd", ".tscn", ".tres", ".gdshader", ".gdshaderinc")
# Donde también se puede nombrar un archivo del juego
OTROS = (".godot", ".cfg", ".py", ".js", ".html", ".json", ".yml")
CARPETAS = ("scripts", "scenes", "shaders", "tests", "herramientas", "web", ".github")
IMAGENES = (".png", ".jpg", ".webp", ".svg", ".ico")
SONIDOS = (".wav", ".mp3", ".ogg")
# Estas las llama Godot, o el que corre las pruebas
DE_GODOT = re.compile(r"""_(ready|process|physics_process|draw|init|static_init|enter_tree|exit_tree|notification|get|set|get_property_list
    |validate_property|to_string|input|gui_input|shortcut_input|unhandled_input|unhandled_key_input|has_point|get_minimum_size|make_custom_tooltip
    |initialize|finalize|iter_init|iter_next|iter_get|get_configuration_warnings)$|test_|(before|after)(_each|_all)?$""", re.X)
PALABRA = re.compile(r"\w+")


def leer():
    """Devuelve {ruta: texto} de todo lo que puede nombrar algo."""
    rutas = [a for c in CARPETAS for a in (RAIZ / c).rglob("*") if a.suffix in CODIGO + OTROS and "__pycache__" not in a.parts]
    rutas += [a for a in RAIZ.iterdir() if a.is_file() and a.suffix in OTROS]
    return {a.relative_to(RAIZ).as_posix(): a.read_bytes().decode("utf-8", "replace") for a in rutas if a != Path(__file__).resolve()}


def sin_comentarios(texto):
    """Saca los comentarios de GDScript: que algo se nombre ahí no quiere decir que se use."""
    return re.sub(r'("(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\')|#[^\n]*', lambda m: m[1] or "", texto)


def archivos_sin_uso(textos, gd):
    todo = "\n".join(gd.get(ruta, texto) for ruta, texto in textos.items())
    imagenes, sonidos = [], []
    for a in sorted([*(RAIZ / "assets").rglob("*"), *(RAIZ / "music").rglob("*")]):
        ruta = a.relative_to(RAIZ).as_posix()
        if a.suffix in IMAGENES and a.name not in todo:
            imagenes.append(ruta)
        elif a.suffix in SONIDOS and a.name not in todo and f'"{a.stem}"' not in todo:
            # Las variantes se cargan por número: pistola_1, pistola_2… con ("pistola", 3)
            m = re.fullmatch(r"(.+)_(\d+)", a.stem)
            cantidades = [int(n) for n in re.findall(rf'"{re.escape(m[1])}", (\d+)', todo)] if m else []
            if int(m[2]) > max(cantidades) if cantidades else not (m and f'"{m[1]}"' in todo):
                sonidos.append(ruta)
    scripts = []
    for ruta, texto in gd.items():
        clase = re.search(r"^class_name (\w+)", texto, re.M)
        uid = RAIZ / (ruta + ".uid")
        nombres = [Path(ruta).name] + ([uid.read_text().strip()] if uid.exists() else [])
        resto = "\n".join(gd.get(r, t) for r, t in textos.items() if r != ruta)
        # tests.gd carga solo todos los test_*.gd
        if not (Path(ruta).name.startswith("test_") or any(n in resto for n in nombres) or clase and re.search(rf"\b{clase[1]}\b", resto)):
            scripts.append(ruta)
    return imagenes, sonidos, scripts


def codigo_sin_uso(textos, gd):
    """Funciones y señales cuyo nombre solo aparece donde se declaran."""
    veces = Counter(p for ruta, texto in textos.items() if ruta.endswith(CODIGO + (".godot",)) for p in PALABRA.findall(gd.get(ruta, texto)))
    encontradas = {"func": [], "signal": []}
    for ruta, texto in gd.items():
        for m in re.finditer(r"^(?:static )?(func|signal) (\w+)", texto, re.M):
            encontradas[m[1]].append((m[2], f"{ruta}:{texto[:m.start()].count(chr(10)) + 1}"))
    sobran = []
    for tipo, lista in encontradas.items():
        declaradas = Counter(nombre for nombre, _ in lista)
        sobran.append([f"{nombre}  ({donde})" for nombre, donde in lista
                       if veces[nombre] <= declaradas[nombre] and not (tipo == "func" and DE_GODOT.match(nombre))])
    return sobran


def constantes_sin_uso(gd, ruta):
    """Constantes que nadie nombra: ni desde afuera (Clase.NOMBRE) ni desde su propio archivo."""
    propio = gd[ruta]
    clase = re.search(r"^class_name (\w+)", propio, re.M)
    if not clase:
        return []
    usos = {n for texto in gd.values() for n in re.findall(rf"\b{clase[1]}\.(\w+)", texto)}
    propias = Counter(PALABRA.findall(propio))
    return [n for n in re.findall(r"^const (\w+)", propio, re.M) if n not in usos and propias[n] < 2]


def buscar():
    """Devuelve {título: lista de lo que sobra}."""
    textos = leer()
    gd = {ruta: sin_comentarios(texto) for ruta, texto in textos.items() if ruta.endswith(".gd")}
    imagenes, sonidos, scripts = archivos_sin_uso(textos, gd)
    funciones, senales = codigo_sin_uso(textos, gd)
    atlas = [ruta for ruta in gd if ruta.endswith("atlas.gd")]
    return {
        "Imágenes que nadie usa": imagenes,
        "Sonidos que nadie usa": sonidos,
        "Scripts que nadie usa": scripts,
        "Valores de game_config.gd sin uso": constantes_sin_uso(gd, CONFIG) if CONFIG in gd else [],
        "Funciones que nadie llama": funciones,
        "Señales que nadie nombra": senales,
        "Dibujos guardados en un atlas y sin uso": [f"{n}  ({ruta})" for ruta in atlas for n in constantes_sin_uso(gd, ruta)],
        "Archivos con finales de línea de Windows (CRLF)": [ruta for ruta, texto in textos.items() if "\r\n" in texto],
        "Código con espacios en vez de tabulaciones": [
            f"{ruta}:{n}" for ruta in gd for n, linea in enumerate(textos[ruta].splitlines(), 1) if re.match(r"\t* {2,}\S", linea)],
    }


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    grupos = {titulo: lista for titulo, lista in buscar().items() if lista}
    if not grupos:
        print("No sobra nada.")
    for titulo, lista in grupos.items():
        print(f"{titulo}: {len(lista)}")
        for cosa in lista[:12]:
            print(f"  · {cosa}")
        if len(lista) > 12:
            print(f"  … y {len(lista) - 12} más")
        print()
    return 0


if __name__ == "__main__":
    sys.exit(main())
