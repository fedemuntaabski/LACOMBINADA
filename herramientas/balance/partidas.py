"""Hace jugar al juego solo (tests/simulacion.gd), varias partidas a la vez, y resume cómo les fue."""
import json
import os
import shutil
import subprocess
import sys
import tempfile
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path
from statistics import mean, median

import valores

sys.path.insert(0, str(valores.RAIZ / "herramientas"))
from oculto import GODOT  # noqa: E402

CARPETAS = (".godot", "assets", "music", "scenes", "scripts", "shaders", "tests")
CONDUCTORES = ("novato", "normal", "experto")
VEHICULOS = ("camioneta", "auto", "moto", "blindado")  # en el orden de Vehicle.Type
A_LA_VEZ = max(1, (os.cpu_count() or 4) - 2)
# Sin ventana y con la prioridad más baja: usa todos los núcleos, pero solo lo que dejan libre los demás programas
EN_SEGUNDO_PLANO = getattr(subprocess, "CREATE_NO_WINDOW", 0) | getattr(subprocess, "IDLE_PRIORITY_CLASS", 0)
# Partidas por proceso: arrancar Godot cuesta como un minuto de juego simulado
TANDA = 3


class Copia:
    """El proyecto con otros valores, en una carpeta temporal. Las partidas nunca tocan el proyecto."""

    def __init__(self, cambios=None):
        self._carpeta = tempfile.TemporaryDirectory(prefix="combinada_", ignore_cleanup_errors=True)
        self.ruta = Path(self._carpeta.name)
        for carpeta in CARPETAS:
            shutil.copytree(valores.RAIZ / carpeta, self.ruta / carpeta)
        shutil.copy(valores.RAIZ / "project.godot", self.ruta)
        config = self.ruta / valores.RUTA
        config.write_text(valores.reescribir(config.read_text(encoding="utf-8"), cambios or {}), encoding="utf-8", newline="\n")

    def __enter__(self):
        return self

    def __exit__(self, *_):
        self._carpeta.cleanup()

    def correr(self, *args, limite=1800):
        """Corre la escena sin ventana y devuelve los resultados que imprime. Con un error en el código, Godot no se cierra solo."""
        try:
            r = subprocess.run([GODOT, "--headless", "--path", str(self.ruta), "res://tests/simulacion.tscn", "--", *map(str, args)],
                               capture_output=True, timeout=limite, creationflags=EN_SEGUNDO_PLANO)
            salida = (r.stdout + r.stderr).decode("utf-8", "replace")
        except subprocess.TimeoutExpired as e:
            salida = ((e.stdout or b"") + (e.stderr or b"")).decode("utf-8", "replace")
        resultados = [json.loads(linea[10:]) for linea in salida.splitlines() if linea.startswith("RESULTADO ")]
        if not resultados:
            errores = [linea for linea in salida.splitlines() if "SCRIPT ERROR" in linea or " at: GDScript" in linea]
            raise RuntimeError("El juego no pudo correr la simulación:\n" + "\n".join(errores[:6] or [salida[-1500:]]))
        return resultados


def simular(cantidad, cambios=None, avance=lambda hechas: None, conductores=("normal",), con_tiro=True, equipo=1, vehiculo="camioneta"):
    """Juega `cantidad` partidas con cada conductor y los cambios puestos. Devuelve {conductor: resumen}.

    `equipo`: cuántos juegan juntos, todos con el mismo `vehiculo`.

    Las semillas son siempre las mismas, para comparar dos balances con la misma suerte.
    """
    with Copia(cambios) as copia, ThreadPoolExecutor(A_LA_VEZ) as grupo:
        # El campo de tiro es corto: si hay un error en el código, salta acá y no después de diez minutos
        tiro = copia.correr("tiro", limite=40)[0]["tiro"] if con_tiro else {}
        tareas = {grupo.submit(copia.correr, desde, min(TANDA, cantidad + 1 - desde), conductor, equipo, VEHICULOS.index(vehiculo)): conductor
                  for conductor in conductores for desde in range(1, cantidad + 1, TANDA)}
        partidas, hechas = defaultdict(list), 0
        for tarea in as_completed(tareas):
            partidas[tareas[tarea]] += tarea.result()
            hechas += len(tarea.result())
            avance(hechas)
        return {c: resumir(partidas[c], tiro) for c in conductores}


def _parte(partidas, clave):
    """Qué porcentaje del tiempo jugado pasó así."""
    return round(100 * sum(p[clave] for p in partidas) / max(1, sum(p["tiempo"] for p in partidas)))


def _mejoras(partidas):
    """Cuántas oleadas más que lo esperado sobrevivió el que eligió cada mejora.

    No alcanza con comparar promedios: quien llega lejos junta más mejoras de todo tipo. Por eso se mira cuánto
    aguantó después de elegirla, contra el promedio de los que eligieron cualquier otra en ese mismo nivel.
    """
    quedaban = defaultdict(list)
    for p in partidas:
        for nivel, mejora in enumerate(p["mejoras"]):
            quedaban[nivel].append((mejora, p["nivel"] - nivel))
    ventaja = defaultdict(list)
    for elegidas in quedaban.values():
        normal = mean(q for _, q in elegidas)
        for mejora, q in elegidas:
            if len(elegidas) >= 8:
                ventaja[mejora].append(q - normal)
    return {m: {"ventaja": round(mean(v), 1) + 0.0, "veces": len(v)} for m, v in sorted(ventaja.items(), key=lambda x: -mean(x[1])) if len(v) >= 8}


def resumir(partidas, tiro):
    oleadas = sorted(p["oleada"] for p in partidas)
    duraciones, niveles, armas, jefes, heridas = defaultdict(list), defaultdict(list), defaultdict(list), defaultdict(list), Counter()
    for p in partidas:
        for n, (desde, hasta) in enumerate(zip(p["inicios"], p["inicios"][1:]), 1):
            duraciones[n].append(hasta - desde)
        for n, nivel in enumerate(p["niveles"], 1):
            niveles[n].append(nivel)
        for n, segundos in p["jefes"].items():
            jefes[int(n)].append((segundos, p["jefe_vivo"] != int(n)))
        heridas.update(p["heridas"])
        armas[p["primera_arma"]].append(p["oleada"])
    return {
        "partidas": len(partidas),
        "oleada_media": round(mean(oleadas), 1),
        "oleada_tipica": median(oleadas),
        "peor": oleadas[0], "mejor": oleadas[-1], "oleadas": oleadas,
        "minutos": round(median(p["tiempo"] for p in partidas) / 60, 1),
        "punteria": round(mean(p["punteria"] for p in partidas)),
        "a_la_vez": round(mean(p["a_la_vez"] for p in partidas)),
        "temprano": round(100 * sum(o < 5 for o in oleadas) / len(oleadas)),
        "ganan": round(100 * sum(p["gano"] for p in partidas) / len(partidas)),
        "poco_combustible": _parte(partidas, "poco_combustible"),
        "sin_combustible": _parte(partidas, "sin_combustible"),
        "duraciones": {n: round(median(d)) for n, d in sorted(duraciones.items()) if len(d) * 3 >= len(partidas)},
        "niveles": {n: median(d) for n, d in sorted(niveles.items()) if len(d) * 3 >= len(partidas)},
        "armas": {arma: {"oleada": round(mean(o), 1), "partidas": len(o)} for arma, o in sorted(armas.items())},
        # Los segundos son los de quienes le ganaron: el que pierde corta la pelea antes
        "jefes": {n: {"segundos": round(median([s for s, vencido in d if vencido] or [0])), "vencido": round(100 * mean(v for _, v in d)),
                      "partidas": len(d)} for n, d in sorted(jefes.items())},
        "heridas": {que: round(100 * cuanto / max(1, sum(heridas.values()))) for que, cuanto in heridas.most_common()},
        "mejoras": _mejoras(partidas),
        "tiro": tiro,
    }
