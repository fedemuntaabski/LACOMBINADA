"""El panel del balance: una página en el navegador que solo se puede abrir desde esta computadora."""
import json
import threading
import webbrowser
from dataclasses import asdict
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

import cuentas
import partidas
import valores

PUERTO = 8077
PAGINA = Path(__file__).with_name("panel.html")

_candado = threading.Lock()
_simulacion = {"corriendo": False, "texto": "", "resultado": None, "error": None}


def _simular(cantidad, cambios, conductor):
    """Juega con lo guardado y, si hay cambios, también con ellos, para comparar."""
    try:
        resultado = {}
        for clave, nombre, puestos in (("guardado", "lo guardado", {}), ("cambios", "tus cambios", cambios)):
            if clave == "guardado" or puestos:
                def avance(n, nombre=nombre):
                    _simulacion["texto"] = f"Jugando con {nombre}: {n} de {cantidad}"
                avance(0)
                resultado[clave] = partidas.simular(cantidad, puestos, avance, (conductor,))[conductor]
        _simulacion["resultado"] = resultado
    except Exception as e:  # que el panel lo muestre en vez de quedarse esperando
        _simulacion["error"] = str(e)
    finally:
        _simulacion["corriendo"] = False


def _responder(orden, datos):
    actuales = valores.leer()
    if orden == "estado":
        antes = valores.ultimo_commit()
        return {"valores": [asdict(v) | {"commit": antes[v.nombre].numero if v.nombre in antes else v.numero} for v in actuales.values()]}
    if orden == "avance":
        return dict(_simulacion)
    cambios = valores.comprobar(actuales, datos.get("cambios", {}))
    probados = valores.numeros(actuales) | cambios
    if orden == "calcular":
        return {"antes": cuentas.informe(valores.numeros(actuales)), "ahora": cuentas.informe(probados)}
    if orden == "guardar":
        if any(gravedad == "error" for gravedad, _ in cuentas.avisos(probados)):
            raise valores.ValorInvalido("Hay valores que rompen el juego: mirá los errores en rojo antes de guardar")
        valores.guardar(cambios)
        return {"guardados": len(cambios)}
    if orden == "simular":
        conductor = datos.get("conductor", "normal")
        if conductor not in partidas.CONDUCTORES:
            raise valores.ValorInvalido("Ese conductor no existe")
        with _candado:
            if _simulacion["corriendo"]:
                raise valores.ValorInvalido("Ya hay una simulación en marcha")
            _simulacion.update(corriendo=True, texto="Preparando…", resultado=None, error=None)
        threading.Thread(target=_simular, args=(max(4, min(200, int(datos.get("cantidad", 30)))), cambios, conductor), daemon=True).start()
        return {}
    raise valores.ValorInvalido("Pedido desconocido")


class _Pedido(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/" and self._es_local():
            self._enviar(200, PAGINA.read_bytes(), "text/html; charset=utf-8")
        else:
            self._enviar(404, b"")

    def do_POST(self):
        # El encabezado propio impide que otra página abierta en el navegador mande pedidos
        if not self._es_local() or self.headers.get("X-Balance") != "1":
            return self._enviar(403, b"")
        try:
            datos = json.loads(self.rfile.read(int(self.headers.get("Content-Length", 0))) or b"{}")
            codigo, cuerpo = 200, _responder(self.path.strip("/"), datos)
        except (valores.ValorInvalido, ValueError) as e:
            codigo, cuerpo = 400, {"error": str(e)}
        self._enviar(codigo, json.dumps(cuerpo, ensure_ascii=False).encode(), "application/json; charset=utf-8")

    def _es_local(self):
        return self.headers.get("Host") in (f"127.0.0.1:{PUERTO}", f"localhost:{PUERTO}")

    def _enviar(self, codigo, cuerpo, tipo="text/plain"):
        self.send_response(codigo)
        self.send_header("Content-Type", tipo)
        self.send_header("Content-Length", str(len(cuerpo)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(cuerpo)

    def log_message(self, *_):
        pass


class _Servidor(ThreadingHTTPServer):
    allow_reuse_address = False  # en Windows, reusar dejaría dos paneles en el mismo puerto


def abrir(navegador=True):
    direccion = f"http://127.0.0.1:{PUERTO}"
    try:
        servidor = _Servidor(("127.0.0.1", PUERTO), _Pedido)
    except OSError:
        print(f"El panel ya está abierto en {direccion}")
        return webbrowser.open(direccion)
    print(f"Panel de balance en {direccion}\nPara cerrarlo: Ctrl+C, o cerrá esta ventana.")
    if navegador:
        webbrowser.open(direccion)
    try:
        servidor.serve_forever()
    except KeyboardInterrupt:
        pass
