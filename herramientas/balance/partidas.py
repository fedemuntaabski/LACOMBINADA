"""Hace jugar al juego solo (tests/simulacion.gd), varias partidas a la vez, y resume cómo les fue."""
from collections import Counter, defaultdict
from statistics import mean, median

import estadistica
import motor
from motor import Version

CONDUCTORES = ("novato", "normal", "experto")
VEHICULOS = ("camioneta", "auto", "moto", "blindado")  # en el orden de Vehicle.Type


def formacion(vehiculo, semilla, equipo):
    """Con qué sale cada uno. Con «mezcla» se van turnando todas las combinaciones, parejas."""
    if vehiculo != "mezcla":
        return [VEHICULOS.index(vehiculo)] * equipo
    n = len(VEHICULOS)
    # El primero cambia en cada partida; los demás recorren todas las diferencias posibles
    return [(semilla + lugar * (semilla // n)) % n if lugar else semilla % n for lugar in range(equipo)]


def pedido(semilla, conductor="normal", equipo=1, vehiculo="camioneta", **mas):
    return {"semilla": semilla, "conductor": conductor, "equipo": equipo, "vehiculos": formacion(vehiculo, semilla, equipo)} | mas


def simular(cantidad, cambios=None, avance=lambda hechas: None, conductores=("normal",), con_tiro=True, equipo=1, vehiculo="camioneta", commit=None):
    """Juega `cantidad` partidas con cada conductor y los cambios puestos. Devuelve {conductor: resumen}.

    `equipo`: cuántos juegan juntos. `vehiculo`: el de todos, o «mezcla». `commit`: jugar como estaba el juego ahí.

    Las semillas son siempre las mismas, para comparar dos balances con la misma suerte.
    """
    return simular_varios([(cambios, commit)], cantidad, avance, conductores, con_tiro, equipo, vehiculo)[0]


def simular_varios(versiones, cantidad, avance=lambda hechas: None, conductores=("normal",), con_tiro=False, equipo=1, vehiculo="camioneta"):
    """Lo mismo con varias versiones del juego a la vez, [(cambios, commit)], sin que ningún núcleo espere a otro."""
    copias = [Version(*v) for v in versiones]
    encargos = [(copia, {"que": "tiro"}) for copia in copias if con_tiro]
    # Primero todas las versiones con la misma semilla: si se corta, lo jugado sirve igual
    juegos = [(copia, pedido(s, c, equipo, vehiculo)) for copia in copias for c in conductores for s in range(1, cantidad + 1)]
    salida = motor.jugar(encargos + juegos, lambda hechas, total: avance(hechas))
    tiros = [r["tiro"] if r else {} for r in salida[:len(encargos)]] or [{}] * len(copias)
    partidas, resumenes = salida[len(encargos):], []
    for i in range(len(copias)):
        resumenes.append({})
        for j, c in enumerate(conductores):
            desde = (i * len(conductores) + j) * cantidad
            resumenes[-1][c] = resumir([p for p in partidas[desde:desde + cantidad] if p], tiros[i])
    return resumenes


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
        for v in p["vehiculos"]:
            for nivel, mejora in enumerate(v["mejoras"]):
                quedaban[nivel].append((mejora, p["nivel"] - nivel))
    ventaja = defaultdict(list)
    for elegidas in quedaban.values():
        normal = mean(q for _, q in elegidas)
        for mejora, q in elegidas:
            if len(elegidas) >= 8:
                ventaja[mejora].append(q - normal)
    return {m: {"ventaja": round(mean(v), 1) + 0.0, "veces": len(v)} for m, v in sorted(ventaja.items(), key=lambda x: -mean(x[1])) if len(v) >= 8}


def _por_vehiculo(partidas):
    """Cómo le fue a cada vehículo, sin importar quién lo manejaba."""
    juntos = defaultdict(list)
    for p in partidas:
        for v in p["vehiculos"]:
            juntos[VEHICULOS[v["vehiculo"]]].append(v | {"oleada": p["oleada"]})
    return {n: {"veces": len(l), "oleada": round(mean(v["oleada"] for v in l), 1)} | {
        dato: round(mean(v[dato] for v in l), 3) for dato in ("dano_por_minuto", "caidas", "en_peligro", "poca_nafta", "sin_nafta", "nafta_por_minuto", "velocidad")}
        for n, l in sorted(juntos.items(), key=lambda x: VEHICULOS.index(x[0]))}


EVENTOS = ("Furia", "Acelerado", "Tormenta", "Estampida", "Suministros", "Muralla", "Camiones", "Zona caliente")


def _por_evento(partidas):
    """Qué cambió, por minuto, mientras duraba cada evento contra el rato de calma anterior: golpes, bajas y niveles."""
    ratos = defaultdict(list)
    for p in partidas:
        marcas = p["eventos"]
        for antes, empieza, termina in zip([{"cuando": 0, "bajas": 0, "dano": 0, "nivel": 1}] + marcas, marcas, marcas[1:]):
            if empieza["que"] < 0 or termina["cuando"] - empieza["cuando"] < 10 or empieza["cuando"] - antes["cuando"] < 10:
                continue
            def ritmo(a, b, que):
                return 60 * (b[que] - a[que]) / (b["cuando"] - a["cuando"])
            ratos[EVENTOS[empieza["que"]]].append([ritmo(empieza, termina, q) - ritmo(antes, empieza, q) for q in ("dano", "bajas", "nivel")])
    return {n: {"veces": len(r), "dano": round(mean(x[0] for x in r)), "bajas": round(mean(x[1] for x in r)), "nivel": round(mean(x[2] for x in r), 1)}
            for n, r in sorted(ratos.items())}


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
    en_orden = sorted(partidas, key=lambda p: p["semilla"])
    curva, riesgo = estadistica.supervivencia([p["oleada"] for p in partidas], [p["sobrevivio"] for p in partidas])
    bajo, alto = estadistica.margen(oleadas)
    return {
        "partidas": len(partidas),
        "margen": f"{bajo:.1f} a {alto:.1f}",
        "por_semilla": {p["semilla"]: p["oleada"] for p in en_orden},
        "vivos": {n: round(100 * v) for n, v in curva.items() if n in (3, 5, 8, 10, 13, 15, 18, 20, 23, 25)},
        "riesgo": {n: round(100 * r) for n, r in riesgo.items()},
        "vehiculos": _por_vehiculo(partidas),
        "eventos": _por_evento(partidas),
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
