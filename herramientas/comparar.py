"""Juega las mismas partidas con la versión guardada y con la de ahora, y dice en criollo qué cambió.

Uso: python herramientas/comparar.py [N] [novato|normal|experto|todos] [equipo=2] [--contra <commit>]

     python herramientas/comparar.py                    12 partidas con el jugador normal, contra lo último guardado
     python herramientas/comparar.py 30 todos           más partidas y los tres jugadores: tarda más, pero es más seguro
     python herramientas/comparar.py 12 equipo=2        de a dos camionetas
     python herramientas/comparar.py --contra HEAD~1    contra una versión anterior

Las dos versiones se juegan en carpetas temporales: el proyecto no se toca.
"""
import io
import shutil
import subprocess
import sys
import tarfile
import tempfile
import time
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path
from statistics import mean, median, stdev

RAIZ = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "herramientas/balance"))
from partidas import A_LA_VEZ, CARPETAS, CONDUCTORES, GODOT, TANDA, Copia  # noqa: E402

SIN_VENTANA = getattr(subprocess, "CREATE_NO_WINDOW", 0)


def git(*orden):
    r = subprocess.run(["git", *orden], cwd=RAIZ, capture_output=True, creationflags=SIN_VENTANA)
    if r.returncode:
        raise RuntimeError("Git no pudo: " + r.stderr.decode("utf-8", "replace").strip())
    return r.stdout


class CopiaGuardada(Copia):
    """El proyecto tal como estaba en un commit, en una carpeta temporal."""

    def __init__(self, commit):
        self._carpeta = tempfile.TemporaryDirectory(prefix="combinada_", ignore_cleanup_errors=True)
        self.ruta = Path(self._carpeta.name)
        existen = set(git("ls-tree", "--name-only", commit).decode().split())
        with tarfile.open(fileobj=io.BytesIO(git("archive", commit, "project.godot", *(c for c in CARPETAS if c in existen)))) as tar:
            tar.extractall(self.ruta, filter="data")
        # La caché de ahora ahorra casi toda la importación; Godot rehace lo que no coincida
        shutil.copytree(RAIZ / ".godot", self.ruta / ".godot")
        importar(self)


def importar(copia):
    subprocess.run([GODOT, "--headless", "--path", str(copia.ruta), "--import"], capture_output=True, timeout=300, creationflags=SIN_VENTANA)


def jugar(copias, cantidad, conductores, equipo):
    """Devuelve {(versión, conductor): partidas}, jugando las dos versiones a la vez."""
    partidas, hechas, total = defaultdict(list), 0, cantidad * len(conductores) * len(copias)
    with ThreadPoolExecutor(A_LA_VEZ) as grupo:
        tareas = {grupo.submit(copia.correr, desde, min(TANDA, cantidad + 1 - desde), conductor, equipo): (version, conductor)
                  for conductor in conductores for desde in range(1, cantidad + 1, TANDA) for version, copia in copias.items()}
        try:
            for tarea in as_completed(tareas):
                partidas[tareas[tarea]] += tarea.result()
                hechas += len(tarea.result())
                print(f"  {hechas} de {total} partidas", file=sys.stderr, flush=True)
        except RuntimeError as error:
            grupo.shutdown(cancel_futures=True)
            detalle = [linea for linea in str(error).splitlines()[1:] if "SCRIPT ERROR" in linea or " at: GDScript" in linea]
            raise RuntimeError(f"La versión de {tareas[tarea][0]} no arranca o se corta. Para ver qué tiene: python herramientas/probar.py\n"
                               + "\n".join(detalle)) from None
    return partidas


def dato(partidas, cuenta):
    """La cuenta, o None si esa versión todavía no anotaba ese dato."""
    try:
        return cuenta(partidas)
    except (KeyError, TypeError, ValueError, ZeroDivisionError):
        return None


def primer_jefe(partidas):
    """Porcentaje de las partidas que llegaron al primer jefe y le ganaron."""
    peleas = [p["jefe_vivo"] != min(map(int, p["jefes"])) for p in partidas if p["jefes"]]
    return 100 * mean(peleas) if peleas else None


CUENTAS = (
    ("Oleada media", lambda ps: mean(p["oleada"] for p in ps), "{:.1f}"),
    ("Minutos (partida típica)", lambda ps: median(p["tiempo"] for p in ps) / 60, "{:.1f}"),
    ("Le ganan al primer jefe", primer_jefe, "{:.0f} %"),
    ("Tiempo sin combustible", lambda ps: 100 * sum(p["sin_combustible"] for p in ps) / sum(p["tiempo"] for p in ps), "{:.0f} %"),
)


def conclusion(antes, ahora):
    """Compara semilla contra semilla cuando se puede: con la misma suerte se nota antes un cambio."""
    a, b = [{p.get("semilla", n): p["oleada"] for n, p in enumerate(ps)} for ps in (antes, ahora)]
    con_semilla = all("semilla" in p for p in antes + ahora) and a.keys() == b.keys()
    diferencia = mean(b.values()) - mean(a.values())
    if len(a) < 2 or len(b) < 2:
        return f"Con una sola partida no se puede saber ({diferencia:+.1f} oleadas). Probá con 12 o más."
    if con_semilla:
        error = stdev(b[s] - a[s] for s in a) / len(a) ** 0.5
    else:
        error = (stdev(a.values()) ** 2 / len(a) + stdev(b.values()) ** 2 / len(b)) ** 0.5
    pocas = min(len(a), len(b)) < 8
    if a == b and con_semilla:
        frase = "Igual: todas las partidas llegaron a la misma oleada."
    elif abs(diferencia) > 2 * error:
        frase = f"{'Quedó más fácil' if diferencia > 0 else 'Quedó más difícil'}: se aguantan {abs(diferencia):.1f} oleadas {'más' if diferencia > 0 else 'menos'}."
    elif 2 * error <= 1:
        frase = f"Casi igual ({diferencia:+.1f} oleadas)."
    else:
        frase = f"No se puede saber todavía: dio {diferencia:+.1f} oleadas, pero la suerte sola puede mover {2 * error:.1f}. Jugá más partidas."
        pocas = False
    return frase + (" Ojo: son pocas partidas, tomalo como una pista." if pocas else "")


def mostrar(conductor, antes, ahora):
    print(f"\nJugador {conductor}, {len(ahora)} partidas\n  {'':26}{'antes':>9}      {'ahora':>9}")
    for nombre, cuenta, forma in CUENTAS:
        valores = [dato(ps, cuenta) for ps in (antes, ahora)]
        textos = ["sin dato" if v is None else forma.format(v) for v in valores]
        print(f"  {nombre:26}{textos[0]:>9}  →   {textos[1]:>9}")
    print("  " + conclusion(antes, ahora))


def leer_pedido(args):
    cantidad, conductores, equipo, contra = 12, ("normal",), 1, "HEAD"
    args = list(args)
    while args:
        arg = args.pop(0)
        if arg == "--contra" and args:
            contra = args.pop(0)
        elif arg.isdigit() and int(arg) > 0:
            cantidad = int(arg)
        elif arg == "todos":
            conductores = CONDUCTORES
        elif arg in CONDUCTORES:
            conductores = (arg,)
        elif arg.startswith("equipo=") and arg[7:] in ("1", "2", "3", "4"):
            equipo = int(arg[7:])
        else:
            sys.exit(f"No entiendo «{arg}».\n\n{__doc__}")
    return cantidad, conductores, equipo, contra


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    sys.stderr.reconfigure(encoding="utf-8")
    if {"-h", "--help"} & set(sys.argv):
        print(__doc__)
        return 0
    cantidad, conductores, equipo, contra = leer_pedido(sys.argv[1:])
    inicio = time.time()
    try:
        commit = git("rev-parse", "--verify", contra + "^{commit}").decode().strip()
        print(f"Antes: {git('log', '-1', '--format=%h %s', commit).decode('utf-8').strip()}\nAhora: lo que hay en la carpeta", flush=True)
        if equipo > 1 and b"crew" not in git("show", f"{commit}:tests/simulacion.gd"):
            sys.exit("Esa versión todavía no sabía jugar en equipo: no se puede comparar así.")
        with CopiaGuardada(commit) as vieja, Copia() as nueva:
            importar(nueva)
            partidas = jugar({"antes": vieja, "ahora": nueva}, cantidad, conductores, equipo)
    except (RuntimeError, subprocess.TimeoutExpired) as error:
        print(f"No se pudo comparar. {error}", file=sys.stderr)
        return 1
    for conductor in conductores:
        mostrar(conductor, partidas["antes", conductor], partidas["ahora", conductor])
    print(f"\nTardó {(time.time() - inicio) / 60:.1f} minutos.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
