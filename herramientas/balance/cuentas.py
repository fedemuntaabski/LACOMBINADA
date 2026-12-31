"""Las cuentas del balance: daño por segundo, cuánto tarda en caer cada zombi, experiencia por oleada y avisos.

Repite con fórmulas lo que hace el juego, para ver el efecto de un cambio al instante. La prueba de verdad
son las partidas simuladas (partidas.py), que corren el código del juego.
"""
import math
import re
from statistics import mean, median

FPS = 60
OLEADAS = 20
# Los mismos blancos que usa tests/simulacion.gd: uno solo, o cinco amontonados, a mitad del alcance
GRUPO = [(0, 0), (34, 20), (-30, 26), (26, -32), (-34, -24)]
TAMANO_BLANCO = 24

ENEMIGOS = {  # nombre: (prefijo de sus constantes, experiencia, peso en el sorteo, desde qué oleada)
    "Rápido": ("FAST_ZOMBIE", "XP_FAST_ZOMBIE", "FAST_ZOMBIE_SPAWN_CHANCE", None),
    "Lento": ("SLOW_ZOMBIE", "XP_SLOW_ZOMBIE", "SLOW_ZOMBIE_SPAWN_CHANCE", None),
    "Explosivo": ("EXPLOSIVE_ZOMBIE", "XP_EXPLOSIVE_ZOMBIE", "EXPLOSIVE_ZOMBIE_SPAWN_CHANCE", None),
    "Escupidor": ("SPITTER_ZOMBIE", "XP_SPITTER_ZOMBIE", "SPITTER_ZOMBIE_SPAWN_CHANCE", "SPITTER_MIN_WAVE"),
    "Bruja": ("BUFFER_ZOMBIE", "XP_BUFFER_ZOMBIE", "BUFFER_ZOMBIE_SPAWN_CHANCE", "BUFFER_MIN_WAVE"),
    "Portador": ("BROOD_CARRIER", "XP_BROOD_CARRIER", "BROOD_CARRIER_SPAWN_CHANCE", "BROOD_CARRIER_MIN_WAVE"),
    "Saltador": ("LEAPER_ZOMBIE", "XP_LEAPER_ZOMBIE", "LEAPER_ZOMBIE_SPAWN_CHANCE", "LEAPER_MIN_WAVE"),
    "Blindado": ("ARMORED_ZOMBIE", "XP_ARMORED_ZOMBIE", "ARMORED_ZOMBIE_SPAWN_CHANCE", "ARMORED_MIN_WAVE"),
    "Cazador": ("HUNTER", "XP_HUNTER", "HUNTER_SPAWN_CHANCE", "HUNTER_MIN_WAVE"),
}
ARMAS = {
    "Pistola": "PISTOL", "Ametralladora Ligera": "LMG", "Escopeta": "SHOTGUN",
    "Lanzagranadas": "GRENADE", "Lanzallamas": "FLAMETHROWER", "Rifle de Francotirador": "SNIPER",
    "Lanzasierras": "SAW", "Minas de chatarra": "MINE",
}


JEFES = {"BRUISER": "Lento", "STALKER": "Saltador", "INFECTOR": "Escupidor", "SCRAPPER": "Blindado"}  # y qué zombis abundan en su oleada


def en_cuadros(segundos):
    """El juego avanza de a cuadros: una espera termina en el primer cuadro que la completa."""
    return max(1, math.ceil(segundos * FPS - 1e-6)) / FPS


def _en_linea(blancos, angulo, ancho, alcance):
    """Los blancos que toca una bala, del más cercano al más lejano."""
    dx, dy = math.cos(angulo), math.sin(angulo)
    tocados = []
    for x, y in blancos:
        a_lo_largo, al_costado = x * dx + y * dy, abs(y * dx - x * dy)
        if al_costado <= (ancho + TAMANO_BLANCO) / 2 and 0 < a_lo_largo <= alcance + (ancho + TAMANO_BLANCO) / 2:
            tocados.append((a_lo_largo, (x, y)))
    return [punto for _, punto in sorted(tocados)]


def dano_por_segundo(v, arma, cantidad):
    """Daño por segundo de un arma sin mejoras contra uno o varios blancos quietos."""
    prefijo = ARMAS[arma]
    dano, alcance = v[prefijo + "_DAMAGE"], v[prefijo + "_RANGE"]
    blancos = [(alcance * 0.55 + x, y) for x, y in GRUPO[:cantidad]]
    apunta = min(blancos, key=lambda p: math.hypot(*p))
    angulo = math.atan2(apunta[1], apunta[0])
    if prefijo == "FLAMETHROWER":
        total = sum(dano * (1 - math.hypot(x, y) / alcance * 0.2) for x, y in blancos if math.hypot(x, y) <= alcance
                    and abs(math.atan2(y, x) - angulo) <= math.radians(v["FLAMETHROWER_CONE_ANGLE"] / 2))
        return total / en_cuadros(v["FLAMETHROWER_TICK_RATE"])
    if prefijo == "SHOTGUN":
        n, abanico = max(2, v["SHOTGUN_PROJECTILE_COUNT"]), math.radians(v["SHOTGUN_SPREAD_ANGLE"])
        total = dano * sum(bool(_en_linea(blancos, angulo - abanico / 2 + abanico * i / (n - 1), 6, alcance)) for i in range(n))
    elif prefijo == "GRENADE":
        radio, distancia = max(1, v["GRENADE_EXPLOSION_RADIUS"]), math.hypot(*apunta)
        recorrido = max(0, distancia - (20 + TAMANO_BLANCO) / 2)
        centro = (apunta[0] / distancia * recorrido, apunta[1] / distancia * recorrido)
        lejos = [math.dist(centro, p) for p in blancos]
        total = sum(dano * (1 - d / radio * 0.5) for d in lejos if d <= radio)
    elif prefijo == "SAW":  # una vez a la ida y otra a la vuelta
        total = dano * 2 * len(_en_linea(blancos, angulo, v["SAW_SIZE"], alcance))
    elif prefijo == "MINE":  # cae en el camino del más cercano, abierta a un lado, derecho o al otro; los blancos son zombis rápidos
        radio, camina = max(1, v["MINE_EXPLOSION_RADIUS"]), v["FAST_ZOMBIE_SPEED"] * (v["MINE_THROW_TIME"] + v["MINE_ARM_TIME"])
        cae, total = min(max(math.hypot(*apunta) - camina, v["MINE_THROW_MIN"]), v["MINE_THROW_MAX"]), 0
        for lado in (-1, 0, 1):
            giro = angulo + lado * math.radians(v["MINE_THROW_SPREAD"])
            lejos = [max(0, math.dist((math.cos(giro) * cae, math.sin(giro) * cae), p) - TAMANO_BLANCO / 2) for p in blancos]
            total += sum(dano * (1 - d / radio * 0.5) for d in lejos if d <= radio) / 3
    elif prefijo == "SNIPER":
        total = dano * min(v["SNIPER_PENETRATION"], len(_en_linea(blancos, angulo, v["SNIPER_RAY_WIDTH"], alcance)))
    else:
        total = dano
    return total / en_cuadros(v[prefijo + "_FIRE_DELAY"])


def _escala(v, que, oleada):
    return v[f"WAVE_{que}_SCALING"] ** (oleada - 1)


def zombis(v, oleada):
    """Los que pueden aparecer en una oleada: vida, daño, velocidad, experiencia y qué parte del total son."""
    lista = {}
    abundan = {JEFES[jefe] for jefe, *_ in jefes(v, oleada)}
    for nombre, (prefijo, xp, peso, desde) in ENEMIGOS.items():
        if desde and oleada < v[desde]:
            continue
        lista[nombre] = {
            "vida": v[prefijo + "_HEALTH"] * _escala(v, "HEALTH", oleada),
            "dano": v[prefijo + "_DAMAGE"] * _escala(v, "DAMAGE", oleada),
            "velocidad": v[prefijo + "_SPEED"] * _escala(v, "SPEED", oleada),
            "xp": v[xp] * _escala(v, "XP", oleada) * mean(_escala(v, q, oleada) for q in ("HEALTH", "SPEED", "DAMAGE")),
            "parte": v[peso] * (v["BOSS_KIN_FACTOR"] if nombre in abundan else 1),
        }
    if "Blindado" in lista:  # el escudo, como si siempre se le pegara de frente
        lista["Blindado"]["vida"] += escudo(v, oleada)
    total = sum(z["parte"] for z in lista.values()) or 1
    for z in lista.values():
        z["parte"] /= total
    return lista


def escudo(v, oleada):
    """Cuánto aguanta el escudo del zombi blindado, como en armored_zombie.gd."""
    desde = v["ARMORED_SHIELD_UPGRADE_WAVE"]
    nivel = 0 if oleada < desde else min(1 + (oleada - desde) // max(1, v["ARMORED_SHIELD_UPGRADE_EVERY"]), 2)
    return v["ARMORED_SHIELD_HEALTH"] * _escala(v, "HEALTH", oleada) ** v["ARMORED_SHIELD_GROWTH"] * v["ARMORED_SHIELD_LEVEL_FACTOR"] ** nivel


def oleadas(v):
    """Qué trae cada oleada y en qué nivel llega el jugador si junta toda la experiencia."""
    filas, nivel, xp = [], 1, 0
    for n in range(1, OLEADAS + 1):
        tipos = zombis(v, n)
        cantidad = v["WAVE_BASE_ENEMIES"] + (n - 1) * v["WAVE_ENEMY_INCREMENT"]
        vida = cantidad * sum(z["vida"] * z["parte"] for z in tipos.values())
        gana = cantidad * sum(z["xp"] * z["parte"] for z in tipos.values())
        if "Portador" in tipos:
            crias = cantidad * tipos["Portador"]["parte"] * v["BROOD_CARRIER_SPAWN_COUNT"]
            vida += crias * tipos["Rápido"]["vida"] * v["BROOD_CARRIER_SPAWN_HEALTH_SCALE"]
            gana += crias * tipos["Rápido"]["xp"] * 0.7
        for _, vida_jefe, xp_jefe in jefes(v, n):
            vida += vida_jefe
            gana += xp_jefe
        filas.append({"oleada": n, "nivel": nivel, "zombis": cantidad, "vida": round(vida), "xp": round(gana)})
        xp += gana
        while nivel < 200 and xp >= (falta := max(1, v["XP_BASE_TO_LEVEL_UP"] * max(v["XP_LEVEL_SCALING"], 0.5) ** (nivel - 1))):
            xp -= falta
            nivel += 1
    return filas


def medir_armas(v):
    return {arma: {"uno": dano_por_segundo(v, arma, 1), "grupo": dano_por_segundo(v, arma, len(GRUPO)),
                   "alcance": v[ARMAS[arma] + "_RANGE"]} for arma in ARMAS}


def jefes(v, oleada):
    """Los jefes de una oleada, con la vida que tienen esa vez: [(nombre de sus constantes, vida, experiencia)]."""
    lista = []
    for jefe in JEFES:
        pasadas = oleada - v[jefe + "_BOSS_WAVE"]
        if pasadas >= 0 and pasadas % v["BOSS_REPEAT_WAVES"] == 0:
            veces = pasadas // v["BOSS_REPEAT_WAVES"]
            vida, dano = v["BOSS_REPEAT_HEALTH"] ** veces, v["BOSS_REPEAT_DAMAGE"] ** veces
            total = v[jefe + "_BOSS_HEALTH"] * vida * v["BOSS_RANK_HEALTH"] ** veces
            lista.append((jefe, total, v[f"XP_{jefe}_BOSS"] * (vida + 1 + dano) / 3))
    return lista[:1]


def informe(v):
    """Todo lo que muestran el panel y la consola. Con un valor roto solo van los avisos."""
    lista = avisos(v)
    if any(gravedad == "error" for gravedad, _ in lista):
        return {"avisos": lista}
    armas = medir_armas(v)
    caida = {}
    for n in (1, 5, 10, 15, 20):
        caida[n] = {nombre: {arma: z["vida"] / max(d["uno"], 1e-6) for arma, d in armas.items()} for nombre, z in zombis(v, n).items()}
    return {"armas": armas, "oleadas": oleadas(v), "caida": caida, "avisos": lista}


def avisos(v):
    """Lista de (gravedad, texto). «error» es algo que rompe el juego; «aviso», algo para mirar."""
    lista = []

    def error(si, texto):
        if si:
            lista.append(("error", texto))

    def aviso(si, texto):
        if si:
            lista.append(("aviso", re.sub(r"(\d)\.(\d)", r"\1,\2", texto)))

    for nombre, numero in v.items():
        puede_ser_cero = nombre.endswith(("_CHANCE", "_BONUS", "_PENALTY", "_INITIAL_SPAWN", "_DAMAGE", "_AMOUNT", "_INCREMENT", "_ANGLE", "_ARMOR")) \
            or nombre in ("DAY_START", "FUEL_CONSUMPTION_RATE", "SCRAP_MAX_ON_MAP", "MAX_MULTI_TARGET_UPGRADES")
        error(numero < 0, f"{nombre} no puede ser negativo")
        error(numero == 0 and not puede_ser_cero, f"{nombre} no puede ser cero")
    error(v["SCRAP_SPAWN_INTERVAL_MIN"] > v["SCRAP_SPAWN_INTERVAL_MAX"], "Chatarra: el intervalo mínimo es mayor que el máximo")
    error(v["SCRAP_INITIAL_SPAWN"] > v["SCRAP_MAX_ON_MAP"], "Chatarra: arranca más en el mapa de la que se permite")
    error(v["PLAYER_INITIAL_HEALTH"] > v["PLAYER_MAX_HEALTH"], "La vida inicial es mayor que la máxima")
    error(v["PLAYER_INITIAL_FUEL"] > v["PLAYER_MAX_FUEL"], "El combustible inicial es mayor que el máximo")
    error(v["MINE_THROW_MIN"] > v["MINE_THROW_MAX"], "Minas: la distancia mínima del tiro es mayor que la máxima")
    error(max(v["PICKUP_ARMOR"], v["CAR_ARMOR"], v["MOTORCYCLE_ARMOR"], v["ARMORED_ARMOR"]) >= 1,
          "Hay un vehículo al que ningún golpe lastima: su blindaje tiene que ser menor que 1")
    error(v["NO_FUEL_SPEED_PENALTY"] >= 1, "Sin combustible la camioneta queda clavada: NO_FUEL_SPEED_PENALTY tiene que ser menor que 1")
    error(v["SHOTGUN_PROJECTILE_COUNT"] < 2, "La escopeta necesita al menos 2 proyectiles")
    error(v["XP_LEVEL_SCALING"] < 1, "Cada nivel pediría menos experiencia que el anterior: XP_LEVEL_SCALING tiene que ser 1 o más")
    error(v["UPGRADE_WEAPON_FIRE_RATE_FACTOR"] >= 1, "La mejora de cadencia haría disparar más lento: el factor tiene que ser menor que 1")
    error(v["UPGRADE_WEAPON_DAMAGE_FACTOR"] <= 1, "La mejora de daño no mejora: el factor tiene que ser mayor que 1")
    error(len({v[jefe + "_BOSS_WAVE"] % max(1, v["BOSS_REPEAT_WAVES"]) for jefe in JEFES}) < len(JEFES),
          "Dos jefes caen en la misma oleada: aparecería solo el primero")
    error(not 0 <= v["DAY_START"] < 1, "DAY_START va de 0 a 1")
    if any(gravedad == "error" for gravedad, _ in lista):
        return lista

    armas = medir_armas(v)
    normal = median(d["uno"] + d["grupo"] for d in armas.values())
    for arma, d in armas.items():
        veces = (d["uno"] + d["grupo"]) / normal
        aviso(veces > 1.9, f"{arma} pega {veces:.1f} veces lo normal; ¿compensa con su alcance de {d['alcance']:.0f}?")
        aviso(veces < 0.55 and d["alcance"] < 280, f"{arma} pega {veces:.0%} de lo normal y no lo compensa con alcance ({d['alcance']:.0f})")
    for nombre, (prefijo, *_, desde) in ENEMIGOS.items():
        primera = next((n for n in range(v[desde] if desde else 1, 61) if v[prefijo + "_SPEED"] * _escala(v, "SPEED", n) > v["PLAYER_SPEED"]), None)
        aviso(primera, f"Desde la oleada {primera} el zombi {nombre.lower()} es más rápido que la camioneta sin mejoras")
    for nombre, golpe in (("la explosión del zombi", "EXPLOSIVE_ZOMBIE_EXPLOSION_DAMAGE"), ("la carga del Aplastador", "BRUISER_CHARGE_DAMAGE"),
                          ("el terremoto", "BRUISER_EARTHQUAKE_DAMAGE"), ("la explosión del Infectador", "INFECTOR_DEATH_EXPLOSION_DAMAGE"),
                          ("el salto del Acechador", "STALKER_LEAP_DAMAGE"), ("la chatarra del Chatarrero", "SCRAPPER_SHOT_DAMAGE")):
        aviso(v[golpe] >= v["PLAYER_MAX_HEALTH"] * 0.5, f"Un solo golpe de {nombre} saca {v[golpe] / v['PLAYER_MAX_HEALTH']:.0%} de la vida")
    # Vaciando cada surtidor apenas aparece, tendría que alcanzar. Se cuenta también el viaje hasta el próximo
    viaje = v["STATION_MIN_DISTANCE"] / v["PLAYER_SPEED"]
    llega = v["PLAYER_MAX_FUEL"] / (v["STATION_RESPAWN_TIME"] + viaje + v["STATION_BUILD_TIME"] + v["STATION_FILL_TIME"])
    aviso(llega * v["STATION_COUNT"] < v["FUEL_CONSUMPTION_RATE"], f"Entre todos los surtidores dan menos combustible ({llega * v['STATION_COUNT']:.1f} por segundo) del que se gasta ({v['FUEL_CONSUMPTION_RATE']:.1f})")
    for vehiculo, tanque, gasto in (("la camioneta", "PLAYER_MAX_FUEL", 1), ("el auto", "CAR_FUEL", v["CAR_CONSUMPTION"]),
                                    ("la moto", "MOTORCYCLE_FUEL", v["MOTORCYCLE_CONSUMPTION"]), ("el blindado", "ARMORED_FUEL", v["ARMORED_CONSUMPTION"])):
        dura = v[tanque] / max(v["FUEL_CONSUMPTION_RATE"] * gasto, 0.01)
        aviso(dura < 45, f"Con {vehiculo} el tanque lleno dura {dura:.0f} segundos: hay que parar a cargar muy seguido")
    lleno = next((n for n in range(1, 101) if v["WAVE_BASE_ENEMIES"] + (n - 1) * v["WAVE_ENEMY_INCREMENT"] > v["MAX_ENEMIES_ON_MAP"]), None)
    aviso(lleno and lleno <= 10, f"Desde la oleada {lleno} no entran todos los zombis juntos en el mapa ({v['MAX_ENEMIES_ON_MAP']})")
    aviso(v["MAX_ENEMIES_ON_MAP"] > 150, "Con más de 150 zombis a la vez puede andar lento en el navegador: medirlo con tests/rendimiento.tscn")
    return lista
