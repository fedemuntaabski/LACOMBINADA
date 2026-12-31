"""Juega en equipo de verdad, con varios navegadores ocultos conectados entre sí, y cuenta cómo anduvo la red.

Uso: python herramientas/equipo.py [2 a 4]

Los primeros dos se encuentran con "Buscar partida"; después arma una sala privada con todos (por código y por enlace),
juega, tapa la pestaña del anfitrión, pierde, da la revancha con otro vehículo y se va de a uno. Las fotos quedan en .capturas/. Necesita internet y Playwright.
"""
import sys
import threading
import time
from functools import partial

import jugar
import medir

FOTOS = jugar.RAIZ / ".capturas"
EN_EQUIPO, BUSCAR, CREAR, ENTRAR = (640, 375), (640, 281), (640, 361), (640, 441)
LISTO, LISTO_CON_CODIGO = (640, 611), (810, 611)  # el código lo ve solo quien arma la sala: su botón está más a la derecha
OTRO_VEHICULO, LISTO_CON_ESTE = (640, 515), (640, 635)  # al terminar la partida, y en la pantalla de elegir
TECLAS = "dsaw"
# Anota los avisos de la red y cuánto viaja, y permite hacer de cuenta que la pestaña quedó tapada
ESPIA = """
window.avisos = []; window.salas = 0; window.arranques = []; window.trafico = { llega: 0, sale: 0 }; window.tapada = false;
const mandar = RTCDataChannel.prototype.send;
RTCDataChannel.prototype.send = function (datos) { trafico.sale += datos.byteLength ?? datos.length; return mandar.call(this, datos); };
const pedir = window.requestAnimationFrame.bind(window);
window.requestAnimationFrame = (funcion) => pedir((ahora) => { if (!tapada) funcion(ahora); });
Object.defineProperty(document, 'hidden', { configurable: true, get: () => tapada });
document.addEventListener('DOMContentLoaded', () => {
	const leer = redCombinada.leer;
	redCombinada.leer = () => {
		const junto = leer();
		if (!junto) return null;
		// Vienen todos juntos, cada uno con su largo adelante
		const todo = new Uint8Array(junto);
		for (let en = 0; en < todo.length;) {
			const largo = todo[en] | todo[en + 1] << 8;
			const bytes = todo.slice(en + 2, en + 2 + largo);
			en += 2 + largo;
			if (bytes[0] === 3) {
				trafico.llega += bytes.length;
				if (bytes[2] === 0) salas++;
				if (bytes[2] === 1) arranques.push([...bytes.slice(5, 9)]);
			}
			else if (bytes[0] < 3) avisos.push(bytes[0] === 0 ? new TextDecoder().decode(bytes.slice(2)) : ['', 'entro:', 'salio:'][bytes[0]] + bytes[1]);
		}
		return junto;
	};
});
"""


def abrir(navegador, direccion):
    pagina = navegador.new_context(viewport={"width": 1280, "height": 720}).new_page()
    pagina.errores = []
    pagina.on("pageerror", lambda e: pagina.errores.append(str(e)))
    pagina.on("console", lambda m: pagina.errores.append(m.text) if m.type == "error" else None)
    pagina.add_init_script(ESPIA)
    pagina.goto(direccion)
    pagina.wait_for_function("!document.getElementById('carga')", timeout=60000)
    pagina.wait_for_timeout(900)
    return pagina


def tocar(pagina, *lugares):
    for lugar in lugares:
        pagina.mouse.click(*lugar)
        pagina.wait_for_timeout(300)


def esperar(paginas, aviso, segundos=45):
    """Espera a que a alguna le llegue ese aviso, y lo devuelve."""
    fin = time.time() + segundos
    while time.time() < fin:
        for pagina in paginas:
            for uno in pagina.evaluate("avisos"):
                if uno.startswith(aviso):
                    return uno
        paginas[0].wait_for_timeout(100)
    raise SystemExit(f"No llegó el aviso «{aviso}»: {[p.evaluate('avisos') for p in paginas]}")


def manejar(paginas, vueltas):
    for vuelta in range(vueltas):
        for i, pagina in enumerate(paginas):
            pagina.keyboard.down(TECLAS[(vuelta + i) % 4])
        paginas[0].wait_for_timeout(700)
        for i, pagina in enumerate(paginas):
            pagina.keyboard.up(TECLAS[(vuelta + i) % 4])
            pagina.keyboard.press("1")  # si subieron de nivel, elige la primera mejora


def trafico(paginas):
    """KB que mandó el anfitrión y que le llegaron al primer invitado, desde que empezaron."""
    return paginas[0].evaluate("trafico.sale") / 1000, paginas[1].evaluate("trafico.llega") / 1000


def medir_red(paginas, vueltas):
    """Maneja un rato y devuelve los KB por segundo. Es corto a propósito: no esquivan, así que enseguida pierden."""
    antes, inicio = trafico(paginas), time.time()
    manejar(paginas, vueltas)
    return [(ahora - viejo) / (time.time() - inicio) for ahora, viejo in zip(trafico(paginas), antes)]


def buscar_partida(navegador, direccion):
    """Dos que buscan a la vez tienen que terminar en la misma sala."""
    dos = [abrir(navegador, direccion) for _ in range(2)]
    for pagina in dos:
        tocar(pagina, EN_EQUIPO)
    inicio = time.time()
    for pagina in dos:
        tocar(pagina, BUSCAR)
    esperar(dos, "unido:")
    print(f"Buscar partida: se encontraron en {time.time() - inicio:.1f} s")
    dos[0].wait_for_timeout(500)
    tocar(dos[0], LISTO)
    dos[0].wait_for_timeout(4000)  # con uno solo listo tiene que seguir en la sala
    dos[0].screenshot(path=FOTOS / "equipo_sala.png")
    return dos


def sala_privada(navegador, direccion, cuantos):
    anfitrion = abrir(navegador, direccion)
    tocar(anfitrion, EN_EQUIPO, CREAR)
    codigo = esperar([anfitrion], "anfitrion:").split(":")[1]
    todos = [anfitrion]
    for i in range(1, cuantos):
        invitado = abrir(navegador, direccion + (f"#sala={codigo}" if i % 2 == 0 else ""))
        if i % 2:
            tocar(invitado, EN_EQUIPO, ENTRAR)
            for letra in codigo.lower():
                invitado.keyboard.press(letra)
        esperar([invitado], "unido:")
        todos.append(invitado)
    print(f"Sala privada {codigo}: entraron los {cuantos}")
    # Cada uno cambia de vehículo tantas veces como su lugar, y el último saluda
    for i, pagina in enumerate(todos):
        for _ in range(i):
            pagina.keyboard.press("ArrowRight")
            pagina.wait_for_timeout(150)
    todos[-1].keyboard.press("t")
    todos[-1].wait_for_timeout(200)
    todos[-1].keyboard.type("Hola, ¿vamos?", delay=30)
    todos[-1].keyboard.press("Enter")
    anfitrion.wait_for_timeout(700)
    anfitrion.screenshot(path=FOTOS / "equipo_privada.png")
    for pagina in todos:
        tocar(pagina, LISTO_CON_CODIGO if pagina is anfitrion else LISTO)
    anfitrion.screenshot(path=FOTOS / "equipo_cuenta.png")
    anfitrion.wait_for_timeout(5000)
    sale, llega = medir_red(todos, 8)
    todos[1].keyboard.press("g")
    todos[1].wait_for_timeout(300)
    todos[1].screenshot(path=FOTOS / "equipo_gestos.png")
    todos[1].keyboard.press("1")
    todos[1].wait_for_timeout(500)
    print(f"El anfitrión manda {sale:.1f} KB/s en total, y a cada invitado le llegan {llega:.1f} KB/s")
    for i, pagina in enumerate(todos):
        pagina.screenshot(path=FOTOS / f"equipo_{i}.png")
    anfitrion.evaluate("tapada = true")
    print(f"Con la pestaña del anfitrión tapada, a cada invitado le llegan {medir_red(todos, 5)[1]:.1f} KB/s")
    anfitrion.evaluate("tapada = false")
    revancha(todos)
    for i in range(cuantos - 1, 1, -1):
        todos.pop().close()
        esperar([anfitrion], f"salio:{i}")
    anfitrion.close()
    esperar([todos[1]], "salio:0")
    todos[1].wait_for_timeout(1000)
    todos[1].screenshot(path=FOTOS / "equipo_cortado.png")
    print("Los que se fueron se notaron en el acto")
    return [todos[1]]


def revancha(todos):
    """Pierden, el primer invitado cambia de vehículo sin salir de la partida y arranca otra con todos."""
    anfitrion, invitado = todos[:2]
    salas, vehiculo = invitado.evaluate("salas"), invitado.evaluate("arranques.at(-1)")[1]
    fin = time.time() + 240
    # R no hace nada mientras se juega: cuando al invitado le llega el listo del anfitrión, es que ya perdieron
    while invitado.evaluate("salas") == salas:
        if time.time() > fin:
            raise SystemExit("No terminan de perder: no se pudo probar la revancha")
        manejar(todos, 2)
        anfitrion.keyboard.press("r")
        anfitrion.wait_for_timeout(400)
    invitado.wait_for_timeout(1500)
    invitado.screenshot(path=FOTOS / "equipo_final.png")
    tocar(invitado, OTRO_VEHICULO)
    invitado.keyboard.press("ArrowRight")
    invitado.wait_for_timeout(300)
    invitado.screenshot(path=FOTOS / "equipo_elegir.png")
    tocar(invitado, LISTO_CON_ESTE)
    for pagina in todos[2:]:
        pagina.keyboard.press("r")
    anfitrion.wait_for_timeout(700)
    anfitrion.screenshot(path=FOTOS / "equipo_revancha.png")
    anfitrion.wait_for_timeout(4500)
    arranques = invitado.evaluate("arranques")
    if len(arranques) != 2 or arranques[1][1] != (vehiculo + 1) % 4:
        raise SystemExit(f"La revancha no arrancó con el vehículo nuevo: {arranques}")
    manejar(todos, 2)
    anfitrion.screenshot(path=FOTOS / "equipo_otra.png")
    print("Revancha: arrancó con el vehículo que eligió el invitado al terminar")


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    from playwright.sync_api import sync_playwright
    cuantos = int(sys.argv[1]) if len(sys.argv) > 1 else 3
    carpeta = jugar.preparar()
    FOTOS.mkdir(exist_ok=True)
    servidor = jugar.Servidor(("127.0.0.1", 0), partial(jugar.Pedido, directory=str(carpeta)))
    threading.Thread(target=servidor.serve_forever, daemon=True).start()
    direccion = f"http://127.0.0.1:{servidor.server_port}/"
    with sync_playwright() as p:
        navegador = medir.navegador_oculto(p)
        paginas = buscar_partida(navegador, direccion) + sala_privada(navegador, direccion, cuantos)
        errores = [e for pagina in paginas for e in pagina.errores]
        navegador.close()
    if errores:
        raise SystemExit("ERRORES:\n  " + "\n  ".join(errores[:10]))


if __name__ == "__main__":
    main()
