"""Reparte partidas entre todos los núcleos y se acuerda de las que ya jugó.

- Cada proceso de Godot queda abierto y juega un pedido tras otro: arrancarlo cuesta como un minuto de juego.
- Todos los pedidos van a una sola fila, sin importar de qué versión del juego sean: ningún núcleo espera a otro.
- Lo jugado se guarda en .simulaciones/, con una huella del código y de los valores. Si nada cambió, no se vuelve a jugar.
- Un error en el código corta todo en el momento, con el renglón que falló.
"""
import hashlib
import io
import json
import os
import shutil
import subprocess
import sys
import tarfile
import tempfile
import threading
import time
from collections import deque
from pathlib import Path

import valores

sys.path.insert(0, str(valores.RAIZ / "herramientas"))
from oculto import GODOT  # noqa: E402

CARPETAS = (".godot", "assets", "music", "scenes", "scripts", "shaders", "tests")
A_LA_VEZ = int(os.environ.get("SIMULADOR_PROCESOS", max(1, (os.cpu_count() or 4) - 1)))
# Sin ventana y con la prioridad más baja: usa todos los núcleos, pero solo lo que dejan libre los demás programas
EN_SEGUNDO_PLANO = getattr(subprocess, "CREATE_NO_WINDOW", 0) | getattr(subprocess, "IDLE_PRIORITY_CLASS", 0)
GUARDADAS = valores.RAIZ / ".simulaciones"
# Godot no lee hasta juntar todo esto: cada pedido se rellena con espacios (es el número de _serve, en simulacion.gd)
RENGLON = 4096
# El de consola abre otro proceso, que queda vivo al cerrar el primero
EJECUTABLE = GODOT.replace("_console.exe", ".exe")
LIMITE = 900  # segundos sin que un proceso conteste


class Version:
    """El juego con otros valores, o como estaba en un commit, en una carpeta temporal. Nunca toca el proyecto."""

    def __init__(self, cambios=None, commit=None):
        self.cambios, self.commit = dict(cambios or {}), commit
        self._viejo = {}
        if commit:
            r = subprocess.run(["git", "archive", commit, "scripts", "scenes"], cwd=valores.RAIZ, capture_output=True, creationflags=EN_SEGUNDO_PLANO)
            if r.returncode:
                raise RuntimeError("Git no pudo: " + r.stderr.decode("utf-8", "replace").strip())
            with tarfile.open(fileobj=io.BytesIO(r.stdout)) as tar:
                self._viejo = {m.name: tar.extractfile(m).read() for m in tar if m.isfile()}
        self.config = valores.reescribir(self._leer(valores.RUTA).decode("utf-8"), self.cambios)
        self.huella = self._calcular_huella()
        self._carpeta = None
        self._candado = threading.Lock()

    def _leer(self, ruta):
        return self._viejo[ruta] if self._viejo else (valores.RAIZ / ruta).read_bytes().replace(b"\r\n", b"\n")

    def _calcular_huella(self):
        """Cambia si cambia cualquier cosa que pueda mover el resultado de una partida."""
        h = hashlib.sha256()
        if self._viejo:
            rutas = [r for r in self._viejo if r.endswith((".gd", ".tscn"))]
        else:
            rutas = [p.relative_to(valores.RAIZ).as_posix() for c in ("scripts", "scenes") for p in (valores.RAIZ / c).rglob("*") if p.suffix in (".gd", ".tscn")]
        for ruta in sorted(rutas):
            if ruta != valores.RUTA:
                h.update(ruta.encode() + self._leer(ruta))
        h.update(self.config.encode())
        h.update((valores.RAIZ / "tests/simulacion.gd").read_bytes().replace(b"\r\n", b"\n"))
        return h.hexdigest()[:20]

    @property
    def ruta(self):
        with self._candado:
            if self._carpeta is None:
                carpeta = tempfile.TemporaryDirectory(prefix="combinada_", ignore_cleanup_errors=True)
                ruta = Path(carpeta.name)
                for nombre in CARPETAS:
                    shutil.copytree(valores.RAIZ / nombre, ruta / nombre)
                for nombre, contenido in self._viejo.items():
                    (ruta / nombre).parent.mkdir(parents=True, exist_ok=True)
                    (ruta / nombre).write_bytes(contenido)
                shutil.copy(valores.RAIZ / "project.godot", ruta)
                (ruta / valores.RUTA).write_text(self.config, encoding="utf-8", newline="\n")
                self._carpeta = carpeta
            return Path(self._carpeta.name)

    def cerrar(self):
        if self._carpeta is not None:
            self._carpeta.cleanup()
            self._carpeta = None


class _Proceso:
    """Un Godot abierto que juega lo que se le pide."""

    def __init__(self, version):
        self.version = version
        self._p = subprocess.Popen([EJECUTABLE, "--headless", "--path", str(version.ruta), "res://tests/simulacion.tscn", "--", "servidor"],
                                   stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, creationflags=EN_SEGUNDO_PLANO)

    def jugar(self, pedido):
        reloj = threading.Timer(LIMITE, self._p.kill)
        reloj.start()
        try:
            self._p.stdin.write((json.dumps(pedido) + "\n").encode().ljust(RENGLON))
            self._p.stdin.flush()
            ultimas = deque(maxlen=12)
            for linea in self._p.stdout:
                linea = linea.decode("utf-8", "replace").rstrip()
                ultimas.append(linea)
                if linea.startswith("RESULTADO "):
                    return json.loads(linea[10:])
                if "SCRIPT ERROR" in linea:
                    donde = [self._p.stdout.readline().decode("utf-8", "replace").rstrip() for _ in range(2)]
                    raise RuntimeError("El juego no pudo correr la simulación:\n" + "\n".join([linea, *donde]))
            raise RuntimeError("Godot se cerró en medio de una partida:\n" + "\n".join(ultimas))
        finally:
            reloj.cancel()

    def matar(self):
        self._p.kill()

    def cerrar(self):
        self._p.kill()
        self._p.wait()
        self._p.stdin.close()
        self._p.stdout.close()


class _Guardadas:
    """Los resultados de una versión, un renglón por partida."""

    def __init__(self, huella):
        GUARDADAS.mkdir(exist_ok=True)
        (GUARDADAS / ".gdignore").touch()  # que Godot no la mire
        self._archivo = GUARDADAS / f"{huella}.jsonl"
        self._candado = threading.Lock()
        self.todo = {}
        if self._archivo.exists():
            for linea in self._archivo.read_text(encoding="utf-8").splitlines():
                try:
                    pedido, resultado = json.loads(linea)
                except ValueError:  # un renglón a medio escribir
                    continue
                self.todo[_clave(pedido)] = resultado

    def anotar(self, pedido, resultado):
        with self._candado:
            self.todo[_clave(pedido)] = resultado
            with self._archivo.open("a", encoding="utf-8", newline="\n") as f:
                f.write(json.dumps([pedido, resultado], ensure_ascii=False) + "\n")


def _clave(pedido):
    return json.dumps(pedido, sort_keys=True)


# Con un tope de tiempo (la opción minutos=), lo que no se llegó a jugar vuelve como None
minutos = float("inf")


def jugar(encargos, avance=lambda hechas, total: None):
    """`encargos` es una lista de (Version, pedido). Devuelve los resultados en el mismo orden."""
    hasta, abiertos = time.time() + 60 * minutos, set()
    guardadas = {}
    for version, _ in encargos:
        if version.huella not in guardadas:
            guardadas[version.huella] = _Guardadas(version.huella)
    resultados = [guardadas[v.huella].todo.get(_clave(p)) for v, p in encargos]
    faltan = [i for i, r in enumerate(resultados) if r is None]
    # Las de cada versión, juntas: así cada proceso casi nunca cambia de juego
    faltan.sort(key=lambda i: list(guardadas).index(encargos[i][0].huella))
    fila, candado, errores, hechas = deque(faltan), threading.Lock(), [], len(encargos) - len(faltan)
    avance(hechas, len(encargos))

    def trabajar():
        nonlocal hechas
        proceso = None
        try:
            while not errores:
                with candado:
                    if not fila or time.time() > hasta:
                        return
                    # Si queda algo de la versión que ya tiene abierta, sigue con esa
                    i = next((j for j in fila if proceso and encargos[j][0] is proceso.version), fila[0])
                    fila.remove(i)
                version, pedido = encargos[i]
                if proceso is None or proceso.version is not version:
                    if proceso:
                        abiertos.discard(proceso)
                        proceso.cerrar()
                    proceso = _Proceso(version)
                    abiertos.add(proceso)
                resultados[i] = proceso.jugar(pedido)
                guardadas[version.huella].anotar(pedido, resultados[i])
                with candado:
                    hechas += 1
                    avance(hechas, len(encargos))
        except Exception as e:  # noqa: BLE001  lo cuenta el hilo principal
            if time.time() < hasta:
                errores.append(e)
        finally:
            if proceso:
                abiertos.discard(proceso)
                proceso.cerrar()

    hilos = [threading.Thread(target=trabajar, daemon=True) for _ in range(min(A_LA_VEZ, len(faltan)))]
    for h in hilos:
        h.start()
    for h in hilos:
        h.join(max(0.0, min(hasta - time.time(), threading.TIMEOUT_MAX)))
    for proceso in list(abiertos):  # se terminó el tiempo: las que seguían no cuentan
        proceso.matar()
    for h in hilos:
        h.join()
    for version in {id(v): v for v, _ in encargos}.values():
        version.cerrar()
    if errores:
        raise RuntimeError(str(errores[0]))
    return resultados
