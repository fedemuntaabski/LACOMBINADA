"""Mide velocidad y memoria del juego sin mostrar ninguna ventana, y lo compara con la medición anterior.

Uso: python herramientas/medir.py [web | motor] [--guardar nombre] [--contra nombre]
  web     en Edge o Chrome, con la placa de verdad: es lo que ve el jugador. Tarda un minuto. (Por defecto)
          "partida": abre el juego publicado, aprieta Jugar y maneja. "peor caso": tests/rendimiento.gd, 100 zombis y 4 armas.
  motor   el mismo peor caso en Godot para Windows: 5 segundos, y dice qué parte de la lógica tarda.

Las mediciones quedan en .medidas/, que no se sube. No la corras mientras la PC hace otra cosa: los tiempos salen inflados.
"""
import argparse
import json
import subprocess
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from functools import partial
from pathlib import Path

import jugar
import oculto

RAIZ = Path(__file__).resolve().parent.parent
MEDIDAS = RAIZ / ".medidas"
FILAS = (("carga", "Hasta ver el menú", "ms"), ("arranque", "Tirón al apretar Jugar", "ms"), ("procesador", "Procesador por cuadro", "ms"),
         ("p99", "El 99 % tarda menos de", "ms"), ("peor", "Peor cuadro", "ms"), ("placa", "Placa por cuadro", "ms"), ("dibujos", "Llamadas de dibujo", ""),
         ("motor", "Memoria del motor", "MB"), ("video", "Memoria de la placa", "MB"), ("proceso", "RAM de la pestaña", "MB"), ("descarga", "Descarga", "MB"))
JUGAR, SALIR = (640, 300), (640, 615)  # dónde están los botones
TECLAS = "dsaw"


def memoria_del_proceso(navegador):
    """MB privados del proceso que corre la página."""
    sesion = navegador.new_browser_cdp_session()
    ids = [p["id"] for p in sesion.send("SystemInfo.getProcessInfo")["processInfo"] if p["type"] == "renderer"]
    salida = subprocess.run(["powershell", "-NoProfile", "-c", f"(Get-Process -Id {','.join(map(str, ids))}).PrivateMemorySize64"],
                            capture_output=True, text=True).stdout.split()
    return max(int(n) for n in salida) / 2**20


def abrir(navegador, direccion):
    pagina = navegador.new_page(viewport={"width": 1280, "height": 720})
    errores = []
    pagina.on("pageerror", lambda e: errores.append(str(e)))
    pagina.on("console", lambda m: errores.append(m.text) if m.type == "error" else None)
    pagina.add_init_script(path=RAIZ / "herramientas/sonda.js")
    pagina.goto(direccion)
    pagina.wait_for_function("!document.getElementById('carga') && sonda.cuadros.length > 2", timeout=60000)
    return pagina, errores


def partida(navegador, direccion, segundos):
    """La versión que se publica: carga, Jugar y manejar en círculos."""
    pagina, errores = abrir(navegador, direccion)
    carga = pagina.evaluate("sonda.carga")
    pagina.wait_for_timeout(1500)
    pagina.mouse.click(*JUGAR)
    pagina.wait_for_timeout(1000)
    desde = pagina.evaluate("performance.now()")
    pagina.mouse.click(*SALIR)
    pagina.wait_for_timeout(1000)
    arranque = pagina.evaluate("(d) => sonda.resumen(d).peor", desde)
    desde = pagina.evaluate("performance.now()")
    fin = time.time() + segundos
    vuelta = 0
    while time.time() < fin:
        tecla = TECLAS[vuelta % 4]
        pagina.keyboard.down(tecla)
        pagina.wait_for_timeout(900)
        pagina.keyboard.up(tecla)
        pagina.keyboard.press("1")  # si subió de nivel, elige la primera mejora
        vuelta += 1
    datos = pagina.evaluate("(d) => sonda.resumen(d)", desde) | {"carga": carga, "arranque": arranque}
    datos["proceso"] = memoria_del_proceso(navegador)
    return datos, errores, pagina


def peor_caso(navegador, direccion, _segundos):
    pagina, errores = abrir(navegador, direccion)
    lineas = []
    with pagina.expect_console_message(lambda m: m.text.startswith("memoria"), timeout=60000):
        pagina.on("console", lambda m: lineas.append(m.text))
    # Los primeros cuadros crean los 100 zombis de golpe: no es algo que pase jugando
    datos = pagina.evaluate("sonda.resumen(0, 30)")
    datos["partes"] = [linea for linea in lineas if linea.startswith(("lógica", "  "))]
    datos["proceso"] = memoria_del_proceso(navegador)
    return datos, errores, pagina


def navegador_oculto(playwright):
    # Sin esto los navegadores ocultos dibujan con el procesador, y la medición no sirve
    args = ["--use-angle=d3d11", "--ignore-gpu-blocklist", "--autoplay-policy=no-user-gesture-required", "--mute-audio"]
    for canal in ("msedge", "chrome", None):
        try:
            return playwright.chromium.launch(channel=canal, headless=True, args=args)
        except Exception:
            continue
    raise SystemExit("No encontré Edge ni Chrome. Instalá uno, o corré: python -m playwright install chromium")


def web(segundos):
    try:
        from playwright.sync_api import sync_playwright
    except ImportError:
        raise SystemExit("Falta Playwright: python -m pip install playwright")
    todo = {}
    with ThreadPoolExecutor() as a_la_vez:
        carpetas = dict(zip(("web", "medir"), a_la_vez.map(jugar.preparar, ("web", "medir"))))
    with sync_playwright() as p:
        # Estas van una después de la otra: juntas se quitarían tiempo y los números no servirían
        for titulo, version, prueba in (("partida", "web", partida), ("peor caso", "medir", peor_caso)):
            carpeta = carpetas[version]
            servidor = jugar.Servidor(("127.0.0.1", 0), partial(jugar.Pedido, directory=str(carpeta)))
            threading.Thread(target=servidor.serve_forever, daemon=True).start()
            navegador = navegador_oculto(p)
            datos, errores, pagina = prueba(navegador, f"http://127.0.0.1:{servidor.server_port}", segundos)
            if titulo == "partida":
                datos["descarga"] = sum((carpeta / f).stat().st_size for f in ("index.html", "index.js", "index.pck.lzma", "index.wasm.lzma", "red.js", "descarga.js")) / 1e6
            if errores:
                print(f"ERRORES en {titulo}:\n  " + "\n  ".join(errores[:10]))
            pagina.screenshot(path=MEDIDAS / f"{version}.png")
            navegador.close()
            servidor.shutdown()
            todo[titulo] = datos
    return todo


def mostrar(ahora, antes):
    for titulo, datos in ahora.items():
        viejos = (antes or {}).get(titulo, {})
        print(f"\n{titulo.upper()} ({datos['cuadros']} cuadros)")
        for clave, nombre, unidad in FILAS:
            if datos.get(clave):  # no todos los navegadores dicen cuánto tarda la placa
                viejo = f"{viejos[clave]:9.2f} →" if clave in viejos else ""
                print(f"  {nombre:26}{viejo}{datos[clave]:9.2f} {unidad}")
        print("  En la placa: " + ", ".join(f"{d['detalle']} {d['mb']:.1f}" for d in datos["detalle"][:14]))
        print("\n".join("  " + linea for linea in datos.get("partes", [])))


def motor():
    salida = oculto.godot("res://tests/rendimiento.tscn")
    print("\n".join(linea for linea in salida.splitlines() if linea.startswith(("lógica", "  ", "memoria", "SCRIPT ERROR"))
                    and "at:" not in linea) or salida)


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    opciones = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    opciones.add_argument("donde", nargs="?", choices=("web", "motor"), default="web")
    opciones.add_argument("--guardar", default="ultima", metavar="nombre")
    opciones.add_argument("--contra", default="ultima", metavar="nombre")
    opciones.add_argument("--segundos", type=int, default=20, help="cuánto dura la partida")
    o = opciones.parse_args()
    if o.donde == "motor":
        return motor()
    MEDIDAS.mkdir(exist_ok=True)
    (MEDIDAS / ".gdignore").touch()
    anterior = MEDIDAS / f"{o.contra}.json"
    antes = json.loads(anterior.read_text(encoding="utf-8")) if anterior.exists() else None
    ahora = web(o.segundos)
    mostrar(ahora, antes)
    (MEDIDAS / f"{o.guardar}.json").write_text(json.dumps(ahora, ensure_ascii=False, indent=1), encoding="utf-8")


if __name__ == "__main__":
    main()
