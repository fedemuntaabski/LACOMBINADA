"""Herramienta de balance de La Combinada.

    python herramientas/balance                          abre el panel en el navegador
    python herramientas/balance informe                  armas, zombis y oleadas en números
    python herramientas/balance revisar                  busca valores rotos o sospechosos
    python herramientas/balance cambiar NOMBRE=valor ... guarda valores en game_config.gd
    python herramientas/balance simular [N] [novato|normal|experto|todos] [equipo=2] [vehiculo=moto|mezcla] [contra=HEAD] [NOMBRE=valor ...]
                                                         juega N partidas solo; con valores, compara sin guardar
    python herramientas/balance vehiculos [N]            cuánto aporta cada vehículo, solo y en todas las parejas posibles
    python herramientas/balance armas [N]                cada arma contra una horda: recién conseguida, por la mitad y evolucionada
    python herramientas/balance propias [N]              cuánto ayuda cada mejora propia de cada vehículo
    python herramientas/balance eventos [N]              qué pasa si solo sale un evento, comparado con que no salga ninguno
                                                         a todas: minutos=2 corta ahí y cuenta lo que se llegó a jugar
    python herramientas/balance buscar [RONDAS]          busca los valores que cumplen objetivos.json; no los guarda
"""
import json
import sys

import cuentas
import valores


def separar(args):
    """NOMBRE=valor a diccionario; también acepta NOMBRE valor."""
    if len(args) == 2 and "=" not in args[0]:
        return {args[0]: args[1]}
    if any("=" not in a for a in args):
        raise valores.ValorInvalido("Los cambios se escriben NOMBRE=valor")
    return dict(a.split("=", 1) for a in args)


def con_cambios(cambios):
    actuales = valores.leer()
    return valores.numeros(actuales) | valores.comprobar(actuales, cambios)


def imprimir_avisos(lista):
    for gravedad, texto in lista:
        print(f"  {'✖ ERROR' if gravedad == 'error' else '• aviso'}  {texto}")
    if not lista:
        print("  ✔ Nada raro")


def informe():
    datos = cuentas.informe(con_cambios({}))
    if "armas" not in datos:
        return imprimir_avisos(datos["avisos"])
    print("ARMAS sin mejoras (daño por segundo)       a uno   a cinco   alcance")
    for arma, d in datos["armas"].items():
        print(f"  {arma:<38} {d['uno']:>6.1f} {d['grupo']:>9.1f} {d['alcance']:>9.0f}")
    for n in (1, 10):
        print(f"\nSEGUNDOS PARA MATAR A CADA ZOMBI, oleada {n}\n" + " " * 14 + "".join(f"{arma.split()[-1][:12]:>14}" for arma in datos["armas"]))
        for zombi, tiempos in datos["caida"][n].items():
            print(f"  {zombi:<12}" + "".join(f"{t:>14.1f}" for t in tiempos.values()))
    print("\nOLEADAS   nivel   zombis   vida total   experiencia")
    for o in datos["oleadas"]:
        print(f"  {o['oleada']:>4} {o['nivel']:>8} {o['zombis']:>8} {o['vida']:>12} {o['xp']:>13}")
    print("\nAVISOS")
    imprimir_avisos(datos["avisos"])


def revisar():
    """Devuelve 1 si hay errores, para que el hook y las pruebas automáticas lo noten."""
    actuales = valores.leer()
    antes = valores.ultimo_commit()
    cambiados = [(n, antes[n].numero, v.numero) for n, v in actuales.items() if n in antes and antes[n].numero != v.numero]
    if cambiados:
        print("Cambió desde el último commit:")
        for nombre, viejo, nuevo in cambiados:
            print(f"  {nombre}: {viejo} → {nuevo}")
    lista = cuentas.avisos(valores.numeros(actuales))
    print("Revisión del balance:")
    imprimir_avisos(lista)
    return int(any(gravedad == "error" for gravedad, _ in lista))


FILAS = [("Oleada promedio", "oleada_media"), ("  con 95 % de seguridad, entre", "margen"), ("Oleada típica", "oleada_tipica"), ("Peor partida", "peor"), ("Mejor partida", "mejor"),
         ("Minutos", "minutos"), ("Zombis a la vez", "a_la_vez"), ("Puntería %", "punteria"), ("Pierden antes del primer jefe %", "temprano"), ("Ganan la partida %", "ganan"),
         ("Tiempo con menos de 20% de nafta %", "poco_combustible"), ("Tiempo sin combustible %", "sin_combustible")]


def _tabla(titulo, filas, columnas):
    print(f"\n{titulo:<36}" + "".join(f"{c:>20}" for c in columnas))
    for nombre, celdas in filas:
        print(f"  {nombre:<34}" + "".join(f"{c:>20}" for c in celdas))


def imprimir_resultados(columnas):
    """`columnas` es {título: resumen}."""
    todos = list(columnas.values())
    _tabla("", [(titulo, [r[clave] for r in todos]) for titulo, clave in FILAS], columnas)

    def unir(clave, celda, vacio="–"):
        nombres = dict.fromkeys(n for r in todos for n in r[clave])
        return [(str(n), [celda(r[clave][n]) if n in r[clave] else vacio for r in todos]) for n in nombres]
    _tabla("SIGUEN VIVOS al terminar la oleada, %", unir("vivos", str), columnas)
    _tabla("SE PIERDE EN ESA OLEADA, % de los que llegan", unir("riesgo", str), columnas)
    _tabla("JEFES (oleada): segundos, le ganan", unir("jefes", lambda j: f"{j['segundos']} s, {j['vencido']}% de {j['partidas']}"), columnas)
    _tabla("NIVEL al empezar cada oleada", unir("niveles", lambda n: f"{n:g}"), columnas)
    _tabla("SEGUNDOS que dura cada oleada", unir("duraciones", str), columnas)
    _tabla("QUÉ SACA EL BLINDAJE, %", unir("heridas", str), columnas)
    _tabla("OLEADA según la primera arma", unir("armas", lambda a: a["oleada"]), columnas)
    _tabla("MEJORAS: niveles de más que da", unir("mejoras", lambda m: f"{m['ventaja']:+} ({m['veces']})"), columnas)


def _avance(hechas, total=None):
    if sys.stderr.isatty():
        print(f"\r  {hechas}" + (f" de {total}" if total else "") + " partidas ", end="", file=sys.stderr, flush=True)


def _opcion(args, nombre, sino):
    return next((a[len(nombre) + 1:] for a in args if a.startswith(nombre + "=")), sino)


OPCIONES = ("equipo", "vehiculo", "minutos", "contra")


def _leer_pedido(args, cantidad):
    """Separa lo que se puede pedir en cualquier experimento de los valores que se quieren probar."""
    import partidas
    import motor
    args = list(args)
    motor.minutos = float(_opcion(args, "minutos", "inf"))
    if args and args[0].isdigit():
        cantidad = int(args.pop(0))
    conductores = tuple(c for c in partidas.CONDUCTORES if c in args or "todos" in args) or ("normal",)
    vehiculo = _opcion(args, "vehiculo", "camioneta")
    if vehiculo not in (*partidas.VEHICULOS, "mezcla"):
        raise SystemExit(f"No hay ningún vehículo «{vehiculo}»: elegí entre {', '.join(partidas.VEHICULOS)} o mezcla.")
    equipo, contra = int(_opcion(args, "equipo", 1)), _opcion(args, "contra", None)
    resto = [a for a in args if a not in (*partidas.CONDUCTORES, "todos") and a.split("=")[0] not in OPCIONES]
    cambios = valores.comprobar(valores.leer(), separar(resto)) if resto else {}
    return cantidad, conductores, equipo, vehiculo, contra, cambios


def simular(args):
    import estadistica
    import partidas
    cantidad, conductores, equipo, vehiculo, contra, cambios = _leer_pedido(args, 30)
    versiones = [("actual", ({}, None))]
    if contra:
        versiones.insert(0, (contra, ({}, contra)))
    if cambios:
        versiones.append(("con cambios", (cambios, None)))
    salida = partidas.simular_varios([v for _, v in versiones], cantidad, _avance, conductores, True, equipo, vehiculo)
    columnas = {f"{c}, {nombre}" if len(versiones) > 1 else c: r[c] for c in conductores for (nombre, _), r in zip(versiones, salida)}
    imprimir_resultados(columnas)
    for c in conductores if len(versiones) > 1 else ():
        for (nombre, _), r in list(zip(versiones, salida))[1:]:
            antes, ahora = salida[0][c]["por_semilla"], r[c]["por_semilla"]
            ambas = sorted(antes.keys() & ahora.keys())
            media, bajo, alto, se_nota = estadistica.diferencia([antes[s] for s in ambas], [ahora[s] for s in ambas])
            print(f"\n{c}, {nombre} contra {versiones[0][0]}: {media:+.1f} oleadas (entre {bajo:+.1f} y {alto:+.1f}). " + ("Se nota." if se_nota else "Puede ser suerte."))
    if cantidad < 60:
        print("\nCon menos de 60 partidas la suerte pesa mucho: no saques conclusiones de diferencias chicas.")


def experimento(orden, args):
    import experimentos
    cantidad, conductores, equipo, _, contra, cambios = _leer_pedido(args, experimentos.CANTIDAD[orden])
    if "equipo" not in {a.split("=")[0] for a in args}:
        equipo = 2
    getattr(experimentos, orden)(cantidad, conductores[0], equipo, (cambios, contra), _avance)


def buscar(args):
    import buscar as buscador
    objetivos = buscador.leer_objetivos()
    rondas = int(args[0]) if args else 6
    cambios, resultados, lejos = buscador.buscar(objetivos["valores"], objetivos["metas"], rondas, avisar=lambda t: print(t, flush=True),
                                                 equipo=objetivos.get("equipo", 1), vehiculo=objetivos.get("vehiculo", "camioneta"))
    imprimir_resultados(resultados)
    print(f"\nQuedó a {lejos:.2f} de los objetivos. Para guardarlo:\n  python herramientas/balance cambiar " + " ".join(f"{n}={v}" for n, v in cambios.items()))


def hook():
    """La llama Claude Code después de editar un archivo (.claude/settings.json). Solo habla si tocaron el balance."""
    ruta = str(json.load(sys.stdin).get("tool_input", {}).get("file_path", "")).replace("\\", "/")
    if not ruta.endswith(valores.RUTA):
        return 0
    sys.stdout = sys.stderr  # con código 2, Claude lee lo que sale por acá
    revisar()
    return 2


def main():
    for salida in (sys.stdout, sys.stderr):
        salida.reconfigure(encoding="utf-8")
    sys.stdin.reconfigure(encoding="utf-8")
    orden, *args = sys.argv[1:] or ["panel"]
    if orden == "panel":
        import panel
        panel.abrir(navegador="--sin-abrir" not in args)
    elif orden == "informe":
        informe()
    elif orden == "revisar":
        return revisar()
    elif orden == "cambiar" and args:
        valores.guardar(separar(args))
        return revisar()
    elif orden == "simular":
        simular(args)
    elif orden in ("vehiculos", "armas", "propias", "eventos"):
        experimento(orden, args)
    elif orden == "buscar":
        buscar(args)
    elif orden == "hook":
        return hook()
    else:
        print(__doc__)
        return 1
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except valores.ValorInvalido as e:
        sys.exit(f"No se pudo: {e}")
