"""Abre el juego en el navegador, igual que como se va a ver publicado. Si algo cambió, antes lo exporta.

Uso: python herramientas/jugar.py [--sin-abrir]   En Windows, doble clic en Jugar.cmd.
"""
import subprocess
import sys
import threading
import urllib.request
import webbrowser
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
PUERTO = 8060
DIRECCION = f"http://127.0.0.1:{PUERTO}"
# Lo que termina adentro del juego
FUENTES = ("scripts", "tests/rendimiento.gd", "shaders", "scenes", "assets", "music", "web", "project.godot", "export_presets.cfg", "CREDITOS.md",
           "LICENSE", "LICENSE-ARTE", "herramientas/exportar.py", "herramientas/licencias.gd")


def desactualizado(carpeta):
    pagina = carpeta / "index.html"
    if not pagina.exists():
        return True
    archivos = (a for fuente in FUENTES for a in [RAIZ / fuente, *(RAIZ / fuente).rglob("*")])
    return max(a.stat().st_mtime for a in archivos if a.is_file()) > pagina.stat().st_mtime


def preparar(nombre="web"):
    """Exporta lo que haga falta y devuelve la carpeta."""
    carpeta = RAIZ / "build" / nombre
    if not desactualizado(carpeta):
        return carpeta
    print("Armando el juego con los últimos cambios. Tarda menos de un minuto…", flush=True)
    r = subprocess.run([sys.executable, str(RAIZ / "herramientas/exportar.py"), nombre], capture_output=True, text=True, encoding="utf-8")
    if r.returncode:
        raise SystemExit(r.stderr.strip())
    return carpeta


class Pedido(SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()

    def log_message(self, *_):
        pass


class Servidor(ThreadingHTTPServer):
    allow_reuse_address = False  # en Windows, reusar dejaría dos servidores en el mismo puerto


def ya_abierto():
    try:
        with urllib.request.urlopen(DIRECCION, timeout=3) as respuesta:
            return b"LA COMBINADA" in respuesta.read()
    except OSError:
        return False


def main():
    abrir = "--sin-abrir" not in sys.argv
    carpeta = preparar()
    try:
        servidor = Servidor(("127.0.0.1", PUERTO), partial(Pedido, directory=str(carpeta)))
    except OSError:
        if not ya_abierto():
            raise SystemExit(f"Otro programa está usando el puerto {PUERTO}. Cerralo y probá de nuevo.")
        print(f"El juego ya estaba abierto en {DIRECCION}")
        if abrir:
            webbrowser.open(DIRECCION)
        return
    print(f"El juego está en {DIRECCION}\nDejá esta ventana abierta mientras jugás. Para terminar, cerrala.", flush=True)
    if abrir:
        threading.Timer(0.3, webbrowser.open, [DIRECCION]).start()
    try:
        servidor.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
