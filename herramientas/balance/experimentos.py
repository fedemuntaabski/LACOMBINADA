"""Los experimentos: cada uno aísla una sola cosa (vehículos, armas, mejoras propias, eventos) y dice cuánto pesa.

Todos comparan con las mismas semillas y dan el margen de error. «Se nota» quiere decir que no parece suerte.
"""
import re
from statistics import mean

import estadistica
import motor
import partidas
import valores
from motor import Version

CANTIDAD = {"vehiculos": 40, "armas": 4, "propias": 24, "eventos": 24}
ETAPAS = ("recién conseguida", "por la mitad", "evolucionada")
# Una persona no da vueltas en el medio de la horda: se escapa, y a la larga pelea con jefes
FORMAS = ("escapando", "jefe")


def _con_margen(x):
    return f"{x[0]:+.1f} ({x[1]:+.1f} a {x[2]:+.1f})"


def vehiculos(cantidad, conductor, equipo, version, avance):
    copia = Version(*version)
    solos = [partidas.pedido(s, conductor, 1, v) for v in partidas.VEHICULOS for s in range(1, cantidad + 1)]
    juntos = [partidas.pedido(s, conductor, equipo, "mezcla") for s in range(1, cantidad * 2 + 1)]
    iguales = [partidas.pedido(s, conductor, equipo, v) for s in range(1, cantidad + 1) for v in partidas.VEHICULOS]
    # Primero los equipos: si se corta por tiempo, es lo que más importa
    salida = motor.jugar([(copia, p) for p in juntos + iguales + solos], avance)
    de_iguales = salida[len(juntos):len(juntos) + len(iguales)]
    salida = salida[len(juntos) + len(iguales):] + salida[:len(juntos)]
    print(f"\n{'SOLO':<12}{'oleada':>8}{'margen':>15}{'golpes/min':>12}{'en peligro':>12}{'nafta/min':>11}{'poca nafta':>12}{'velocidad':>11}")
    for i, v in enumerate(partidas.VEHICULOS):
        propias = [p for p in salida[i * cantidad:(i + 1) * cantidad] if p]
        if propias:
            _fila(v, partidas.resumir(propias, {}), v)
    mezcla = [p for p in salida[len(solos):] if p]
    resumen = partidas.resumir(mezcla, {})
    # Con dos iguales la diferencia entre vehículos se ve el doble: es la prueba más sensible
    print(f"\nEQUIPOS DE {equipo}, todos con el mismo")
    for i, v in enumerate(partidas.VEHICULOS):
        propias = [p for p in de_iguales[i::len(partidas.VEHICULOS)] if p]
        if propias:
            _fila(v, partidas.resumir(propias, {}), v)
    print(f"\nEQUIPOS DE {equipo}, todos mezclados: oleada {resumen['oleada_media']} ({resumen['margen']}), ganan {resumen['ganan']} %")
    print(f"{'':<12}{'aporta al equipo, en oleadas':>30}{'caídas':>9}{'golpes/min':>12}{'en peligro':>12}{'nafta/min':>11}{'poca nafta':>12}{'velocidad':>11}")
    equipos = [{} for _ in mezcla]
    for fila, p in zip(equipos, mezcla):
        for v in p["vehiculos"]:
            nombre = partidas.VEHICULOS[v["vehiculo"]]
            fila[nombre] = fila.get(nombre, 0) + 1
    aportes = estadistica.aportes(equipos, [p["oleada"] for p in mezcla])
    for v, d in resumen["vehiculos"].items():
        print(f"{v:<12}{_con_margen(aportes[v]):>30}{d['caidas']:>9.1f}{d['dano_por_minuto']:>12.0f}{d['en_peligro']:>12.0%}{d['nafta_por_minuto']:>11.0f}{d['poca_nafta']:>12.0%}{d['velocidad']:>11.0f}")


def _fila(nombre, resumen, vehiculo):
    d = resumen["vehiculos"][vehiculo]
    print(f"{nombre:<12}{resumen['oleada_media']:>8}{resumen['margen']:>15}{d['dano_por_minuto']:>12.0f}{d['en_peligro']:>12.0%}{d['nafta_por_minuto']:>11.0f}{d['poca_nafta']:>12.0%}{d['velocidad']:>11.0f}")


def armas(cantidad, conductor, equipo, version, avance):
    copia = Version(*version)
    nombres = list(partidas_armas())
    pedidos = [{"que": "horda", "arma": a, "etapa": e, "semilla": s} for e in range(len(ETAPAS)) for a in range(len(nombres)) for s in range(1, cantidad + 1)]
    normales = len(pedidos)
    pedidos += [{**p, "como": c} for c in FORMAS for p in pedidos]
    salida = motor.jugar([(copia, p) for p in pedidos], avance)
    for e, etapa in enumerate(ETAPAS):
        filas = []
        for a, nombre in enumerate(nombres):
            propias = [r for r, p in zip(salida[:normales], pedidos) if r and p["arma"] == a and p["etapa"] == e]
            filas.append((mean(r["dano"] for r in propias), mean(r["golpes"] for r in propias), nombre))
        dano, golpes = mean(f[0] for f in filas), mean(f[1] for f in filas)
        print(f"\n{etapa.upper():<28}{'vida que saca por segundo':>28}{'golpes que deja pasar':>24}{'nota':>8}")
        for d, g, nombre in sorted(filas, key=lambda f: -f[0] / dano + f[1] / golpes):
            # La nota junta las dos cosas: 100 es lo normal. Matar rápido y que no te toquen valen parecido
            print(f"  {nombre:<26}{d:>20.0f} ({d / dano:>4.0%}){g:>16.1f} ({g / golpes:>4.0%}){100 * (d / dano) ** 0.7 * (golpes / max(g, 0.01)) ** 0.3:>8.0f}")
    print("\nVIDA QUE SACA, contra lo normal (100) en cada etapa" + "".join(f"{'escapando' if c == 'escapando' else 'contra un jefe':>24}" for c in FORMAS))
    tabla = {}
    for r, p in zip(salida, pedidos):
        if r and "como" in p:
            tabla.setdefault((p["como"], p["etapa"], p["arma"]), []).append(r["dano"])
    normal = {(c, e): mean(mean(tabla[c, e, a]) for a in range(len(nombres))) for c in FORMAS for e in range(len(ETAPAS))}
    for a, nombre in enumerate(nombres):
        print(f"  {nombre:<49}" + "".join(f"{' / '.join(f'{100 * mean(tabla[c, e, a]) / normal[c, e]:.0f}' for e in range(len(ETAPAS))):>24}" for c in FORMAS))


def partidas_armas():
    texto = (valores.RAIZ / "scripts/weapon/weapon.gd").read_text(encoding="utf-8")
    return re.findall(r'"([^"]+)"', re.search(r"const NAMES.*?\]\n", texto, re.S)[0].split("=", 1)[1])


def _propias():
    """[(vehículo, número de la mejora, su nombre, su tipo)], leído del código para que no quede viejo."""
    opciones = (valores.RAIZ / "scripts/upgrade/upgrade_option.gd").read_text(encoding="utf-8")
    tipos = re.findall(r"\b[A-Z_]+\b", re.search(r"enum Type \{(.*?)\}", opciones, re.S)[1])
    titulos = dict(re.findall(r'Type\.(\w+): \["([^"]+)"', opciones))
    texto = (valores.RAIZ / "scripts/entity/vehicle.gd").read_text(encoding="utf-8")
    listas = re.findall(r"\[((?:UpgradeOption\.Type\.\w+(?:,\s*)?)+)\]", texto)
    return [(v, tipos.index(t), titulos[t], t) for v, lista in zip(partidas.VEHICULOS, listas) for t in re.findall(r"Type\.(\w+)", lista)]


# Cómo queda cada mejora propia cuando está puesta pero no hace nada
APAGADAS = {
    "VEHICLE_TOOLBOX": {"TOOLBOX_REPAIR": 0},
    "VEHICLE_TURRET": {"TURRET_WEAPONS": 0, "TURRET_FIRE_RATE": 1},
    "VEHICLE_AMMO_BELT": {"AMMO_BELT_RATE": 1},
    "VEHICLE_NITRO": {"NITRO_TIME": 0},
    "VEHICLE_TWIN_BOOM": {"TWIN_BOOM_DAMAGE": 1},
    "VEHICLE_AIR_INTAKE": {"AIR_INTAKE_FUEL": 0},
    "VEHICLE_DODGE": {"DODGE_CHANCE": 0},
    "VEHICLE_STREAK": {"STREAK_RATE": 0},
    "VEHICLE_CHAINS": {"CHAINS_DAMAGE": 0},
    "VEHICLE_BURST_ARMOR": {"BURST_ARMOR_DAMAGE": 0},
    "VEHICLE_BULLDOZER": {"BULLDOZER_DAMAGE": 1, "BULLDOZER_PROTECTION": "BUMPER_PROTECTION"},
    "VEHICLE_GRINDER": {"GRINDER_REPAIR": 1},
}


def _comparar(titulo, base, variantes, copia, semillas, avance):
    """Juega la base y cada variante con las mismas semillas.

    `base` y las variantes son funciones de semilla a pedido. Una variante sin función propia de base juega contra
    `base`; si en ese lugar trae una Version, juega lo mismo pero con esos otros valores.
    """
    pedidos = []
    for _, f, contra in variantes:
        otra = contra if isinstance(contra, Version) else copia
        pedidos += [(otra, (f if contra else base)(s)) for s in semillas] + [(copia, f(s)) for s in semillas]
    n = len(semillas)
    orden = sorted(range(len(pedidos)), key=lambda i: i % n)  # de a una semilla: un corte por tiempo deja algo de cada una
    salida = [None] * len(pedidos)
    for i, r in zip(orden, motor.jugar([pedidos[i] for i in orden], avance)):
        salida[i] = r
    print(f"\n{titulo:<38}{'sin':>7}{'con':>7}{'diferencia, en oleadas':>28}")
    for i, (nombre, _, _) in enumerate(variantes):
        pares = [(a["oleada"], b["oleada"]) for a, b in zip(salida[2 * i * n:(2 * i + 1) * n], salida[(2 * i + 1) * n:(2 * i + 2) * n]) if a and b]
        if len(pares) < 2:
            print(f"  {nombre:<36}no alcanzó el tiempo")
            continue
        sin, con = zip(*pares)
        d = estadistica.diferencia(sin, con)
        print(f"  {nombre:<36}{mean(sin):>7.1f}{mean(con):>7.1f}{_con_margen(d):>28}  {'se nota' if d[3] else ''}")


def propias(cantidad, conductor, equipo, version, avance):
    """Cada mejora propia, puesta desde el inicio, contra la misma mejora apagada.

    Contra no tenerla no sirve: ocupa uno de los lugares y cambia qué tarjetas salen después, y eso pesa tanto como ella.
    """
    copia = Version(*version)
    actuales = valores.numeros(valores.interpretar(copia.config))
    variantes = []
    for vehiculo, numero, nombre, tipo in _propias():
        apagada = {n: actuales[v] if isinstance(v, str) else v for n, v in APAGADAS[tipo].items()}
        variantes.append((f"{vehiculo}: {nombre}", lambda s, v=vehiculo, m=numero: partidas.pedido(s, conductor, equipo, v, regalo=m),
                          Version(copia.cambios | apagada, copia.commit)))
    _comparar("MEJORAS PROPIAS: apagada y andando", None, variantes, copia, range(1, cantidad + 1), avance)


def eventos(cantidad, conductor, equipo, version, avance):
    texto = (valores.RAIZ / "scripts/world/event_manager.gd").read_text(encoding="utf-8")
    nombres = re.findall(r'"([^"]+)"', re.search(r"const NAMES.*?\]\n", texto, re.S)[0].split("=", 1)[1])
    variantes = [(n, lambda s, i=i: partidas.pedido(s, conductor, equipo, "mezcla", evento=i), None) for i, n in enumerate(nombres)]
    _comparar("SI SOLO SALE ESTE EVENTO", lambda s: partidas.pedido(s, conductor, equipo, "mezcla", evento=-1), variantes, Version(*version), range(1, cantidad + 1), avance)
