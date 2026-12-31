"""Cómo camina cada uno. Lo que no diga acá sale de ESTILO, en cuerpo.py, donde está explicado cada número.

`extra` es lo propio de cada personaje, que no se arma con números: le llega `g`, con los giros de cada hueso (se suman),
la fase del ciclo y los dos pies. Las listas de seis son un valor por cuadro. Ver docs/ANIMACION.md
"""
from cuerpo import onda, tabla


def cuelga(g, hueso, fase, costado, abajo, estilo, atraso=.17):
    """Una panza o una joroba: se queda atrás cuando el cuerpo se corre, y sigue bajando cuando el cuerpo ya frenó."""
    golpes = estilo["golpes"] if "golpes" in estilo else (-.2, -1, .8, -.2, -1, .8)
    corre = onda(fase, .26 + atraso) - onda(fase, .26) * .4
    g[hueso] = [corre * costado, 0, tabla(golpes, fase - atraso) * abajo, tabla(golpes, fase - atraso) * -5, corre * 9, 0]


# --- los comunes ---

def _rapido(g, fase, pies):
    # Al pisar con la derecha se le va el cuerpo para adelante y casi se cae
    g["pecho"][0] += tabla((-6, 0, -4, 4, 14, 6), fase)
    g["cabeza"][0] += tabla((0, 6, 8, -8, -14, -4), fase)
    g["brazo.R"][1] += tabla((0, 6, 14, 20, 26, 10), fase)


RAPIDO = dict(paso=(.66, .54), apoyo=(.38, .42), alto=(.27, .15), agachado=.08, rebote=.06, golpes=(-.2, -1, .9, -.4, -1.3, 1),
              encorvado=34, cabezazo=5, tumbo=7, vaiven=.025, cadera=14, hombros=16, cuelga=9, talon=8, punta=48,
              brazos=(84, 6, 14, 18), brazo_derecho=(34, 20, 42, 10), balanceo=(18, 40), atraso_brazos=.10, extra=_rapido)


def _gordo(g, fase, pies):
    cuelga(g, "barriga", fase, .06, .055, GORDO)


GORDO = dict(paso=(.50, .46), apoyo=(.62, .63), alto=(.10, .08), abierto=.045, puntas=18, agachado=.03, rebote=.03,
             vaiven=.085, tumbo=16, cadera=8, hombros=9, encorvado=3, cabezazo=2, cuelga=7, mirada=12, cabeza_ladeada=3,
             brazos=(14, 24, 24, 12), balanceo=(20, 22), atraso_brazos=.17, extra=_gordo)


def _explosivo(g, fase, pies):
    # Tiembla: cada cuadro va para el lado contrario del anterior
    tic = tabla((1, -1, .7, -1, 1, -.7), fase)
    g["pecho"][2] += tic * 4
    g["cabeza"][1] += tic * 9
    g["cabeza"][2] -= tic * 6
    for lado, signo in ((".L", 1), (".R", -1)):
        g["brazo" + lado][0] += tic * 7 * signo
        g["antebrazo" + lado][0] -= tic * 10
    hincha = tabla((.4, 1, .1, .4, 1, .1), fase)
    g["barriga"] = [tic * .012, -hincha * .035, hincha * .02, 0, 0, 0]


EXPLOSIVO = dict(paso=(.54, .46), apoyo=(.55, .56), alto=(.11, .12), abierto=.03, puntas=14, agachado=.03, rebote=.04, tumbo=8, vaiven=.04,
                 cadera=8, hombros=8, encorvado=-8, mirada=2, cuelga=5, brazos=(20, 46, 52, 0), brazo_derecho=(30, 40, 60, 0),
                 balanceo=(12, 12), extra=_explosivo)


def _escupidor(g, fase, pies):
    # Picotea como una gallina: la cabeza se queda quieta en el aire y de golpe se adelanta
    pico = tabla((16, 9, -14, 16, 9, -14), fase)
    g["cuello"][0] += pico
    g["cabeza"][0] -= pico * .9


ESCUPIDOR = dict(paso=(.60, .54), apoyo=(.57, .58), alto=(.22, .19), agachado=.12, rebote=.035, encorvado=42, cabezazo=3, tumbo=4, vaiven=.025,
                 puntas=14, cadera=10, hombros=8, cuelga=3, mirada=20, brazos=(44, 14, 78, 40), balanceo=(12, 12), punta=44, extra=_escupidor)


def _bruja(g, fase, pies):
    # No camina: flota, con las piernas colgando y las manos que dibujan círculos, una después de la otra
    g["cuerpo"][2] += onda(fase, .2) * .055
    g["cuerpo"][0] = onda(fase, .45) * .02
    g["panza"][0] -= onda(fase, .3) * 4
    for n, lado in enumerate((".L", ".R")):
        signo = 1 - 2 * n
        pies[n] = [.20 + .05 * onda(fase, .5 + n * .2), -.27 + .04 * n, 62, False]
        g["brazo" + lado][0] += 22 * onda(fase, n * .38)
        g["brazo" + lado][1] += -20 * onda(fase, .25 + n * .38) * signo
        g["antebrazo" + lado][0] += 16 * onda(fase, .15 + n * .38)
        g["mano" + lado][0] += 26 * onda(fase, .3 + n * .38)


BRUJA = dict(flota=.12, agachado=0, rebote=0, vaiven=0, tumbo=0, cadera=0, hombros=0, encorvado=10, cabezazo=0, cuelga=2, mirada=10,
             brazos=(64, 40, 46, -10), balanceo=(0, 0), extra=_bruja)


def _portador(g, fase, pies):
    cuelga(g, "joroba", fase, .035, .04, PORTADOR, .2)
    # Tira de la pierna muerta con todo el cuerpo
    g["cadera"][2] += tabla((0, 0, -6, -14, -8, 0), fase)
    g["pecho"][1] += tabla((0, 6, 10, 4, -4, -4), fase)


PORTADOR = dict(paso=(.44, .30), apoyo=(.56, .72), alto=(.11, 0), arrastra=(0, 1), atras=(0, .17), puntas=(8, 38), agachado=.10, abierto=.02, desfase=.47,
                rebote=.05, golpes=(-.3, -1, .1, .9, .4, 0), vaiven=.05, tumbo=8, cadera=8, hombros=10, encorvado=46, cabezazo=4, cuelga=6, mirada=24,
                brazos=(62, 8, 16, 20), brazo_derecho=(14, 20, 14, 14), balanceo=(16, 20), atraso_brazos=.14, extra=_portador)


def _saltador(g, fase, pies):
    # Galopa: junta las patas abajo del cuerpo, se estira en el aire y cae con las manos
    lomo = tabla((62, 50, 46, 60, 74, 74), fase)
    curva = tabla((20, 2, -14, -10, 10, 24), fase)
    g["cuerpo"] = [0, 0, tabla((-.34, -.24, -.17, -.25, -.28, -.28), fase)]
    g["cadera"] = [lomo, 0, onda(fase, .1) * 4]
    g["panza"] = [curva, 0, 0]
    g["pecho"] = [curva * .6, 0, onda(fase, .55) * 6]
    g["cuello"] = [-20, 0, 0]
    g["cabeza"] = [28 - lomo - curva * 1.6, 5, 0]


SALTADOR = dict(paso=(.62, .60), apoyo=(.36, .36), alto=(.16, .20), desfase=.07, abierto=.05, punta=60, talon=0,
                manos=dict(fases=(.50, .58), paso=.60, apoyo=.36, alto=.20, adelante=.52, abierto=.20), extra=_saltador)


def _blindado(g, fase, pies):
    # Empuja el escudo con el hombro izquierdo en cada pisada y espía por el costado
    g["pecho"][2] += tabla((-4, -10, -6, 2, 4, 0), fase)
    g["cabeza"][2] += tabla((2, 8, 6, 2, -4, -2), fase)


BLINDADO = dict(paso=(.47, .40), apoyo=(.62, .64), alto=(.09, .06), agachado=.11, abierto=.05, puntas=16, rebote=.035, golpes=(-.4, -1, .8, .1, -.7, .5),
                vaiven=.035, tumbo=5, cadera=6, hombros=4, encorvado=16, cabezazo=5, cuelga=3, mirada=14, cabeza_ladeada=9,
                brazos=(34, 10, 62, 0), brazo_derecho=(42, 6, 58, 0), balanceo=(5, 5), extra=_blindado)


# --- los mini jefes ---

def _cazador(g, fase, pies):
    # De la cintura para arriba va quieto, apuntando: el caño apenas busca
    # De perfil, con el hombro izquierdo adelante, para sostener la escopeta con las dos manos
    g["pecho"][2] += onda(fase, .3) * 3 - 26
    g["cuello"][2] += 12
    g["cabeza"][2] += 14
    g["brazo.R"][2] += 24
    g["pecho"][0] += tabla((0, 2, -1, 0, 2, -1), fase)


CAZADOR = dict(paso=(.42, .38), apoyo=(.62, .62), alto=(.12, .11), agachado=.11, abierto=.02, puntas=12, rebote=.02, vaiven=.02, tumbo=2, cadera=12, hombros=-4,
               encorvado=12, cabezazo=0, cuelga=1.5, mirada=4, cabeza_ladeada=-10,
               brazos=(70, -14, 14, 20), brazo_derecho=(74, 4, 30, 4), balanceo=(1.5, 1.5), agarra=(-.40, -.15, .60), extra=_cazador)


def _carnicero(g, fase, pies):
    cuelga(g, "barriga", fase, .045, .04, CARNICERO)
    # La cuchilla sube despacio y cae de golpe
    hacha = tabla((-8, -20, -6, 14, 8, 2), fase)
    g["brazo.R"][0] += hacha
    g["antebrazo.R"][0] += hacha * .5


CARNICERO = dict(paso=(.46, .40), apoyo=(.62, .64), alto=(.11, .09), abierto=.06, puntas=18, agachado=.05, rebote=.045, vaiven=.06, tumbo=10, cadera=10, hombros=14,
                 encorvado=8, cabezazo=4, cuelga=6, mirada=14, cabeza_ladeada=4,
                 brazos=(14, 26, 20, 8), brazo_derecho=(56, 18, 34, 14), balanceo=(24, 6), atraso_brazos=.18, extra=_carnicero)


def _electricista(g, fase, pies):
    # Descargas: queda duro y de golpe se sacude
    g["pecho"][2] += tabla((0, 14, -5, 0, -17, 6), fase)
    g["pecho"][0] += tabla((0, -8, 4, 0, 10, -4), fase)
    g["cabeza"][1] += tabla((4, -20, 8, -4, 24, -10), fase)
    g["brazo.L"][0] += tabla((0, -26, 8, 0, 14, -6), fase)
    g["brazo.R"][0] += tabla((0, 12, -6, 0, -30, 10), fase)
    g["antebrazo.L"][0] += tabla((0, 24, 0, 0, -16, 0), fase)
    g["antebrazo.R"][0] += tabla((0, -14, 0, 0, 26, 0), fase)


ELECTRICISTA = dict(paso=(.44, .34), apoyo=(.60, .64), alto=(.12, .06), agachado=.05, abierto=.03, rebote=.035, vaiven=.03, tumbo=4, cadera=10, hombros=6,
                    encorvado=12, cabezazo=2, cuelga=3, mirada=14, cabeza_ladeada=0,
                    brazos=(54, 28, 32, 10), balanceo=(8, 8), extra=_electricista)


def _sepulturero(g, fase, pies):
    g["pecho"][1] -= 6
    g["cabeza"][1] += 8
    g["cabeza"][2] += onda(fase, .3) * 8


SEPULTURERO = dict(paso=(.60, .50), apoyo=(.60, .62), alto=(.12, .09), agachado=.06, rebote=.05, golpes=(-.6, -1, .5, -.3, -.7, 1), vaiven=.04, tumbo=6, cadera=10, hombros=8,
                   encorvado=28, cabezazo=5, cuelga=6, mirada=22, cabeza_ladeada=0,
                   brazos=(26, 14, 24, 16), brazo_derecho=(50, 22, 34, 14), balanceo=(24, 7), atraso_brazos=.14, extra=_sepulturero)


# --- los jefes ---

APLASTADOR = dict(paso=(.62, .56), apoyo=(.60, .60), alto=(.17, .15), abierto=.08, puntas=16, agachado=.10, rebote=.07, golpes=(-.2, -1, .6, -.1, -.9, .7),
                  vaiven=.07, tumbo=9, cadera=12, hombros=20, encorvado=28, cabezazo=6, cuelga=5, mirada=26, cabeza_ladeada=0,
                  brazos=(24, 28, 30, 6), balanceo=(30, 30), atraso_brazos=.13)


def _infectador(g, fase, pies):
    cuelga(g, "barriga", fase, .06, .055, INFECTADOR, .18)
    cuelga(g, "joroba", fase, .035, .03, INFECTADOR, .26)


INFECTADOR = dict(paso=(.52, .46), apoyo=(.61, .62), alto=(.09, .07), abierto=.07, puntas=20, agachado=.05, rebote=.045, golpes=(-.3, -1, .7, 0, -.8, .6),
                  vaiven=.075, tumbo=11, cadera=8, hombros=10, encorvado=16, cabezazo=4, cuelga=8, mirada=18, cabeza_ladeada=4,
                  brazos=(26, 30, 34, 14), brazo_derecho=(38, 24, 30, 20), balanceo=(20, 20), atraso_brazos=.2, extra=_infectador)


def _acechador(g, fase, pies):
    # Anda en cuatro patas y la cabeza no se le mueve: los hombros suben y bajan alrededor
    g["cuerpo"] = [onda(fase, .26) * .035, 0, -.27 + onda(fase, .17, 2) * .02]
    g["cadera"] = [56, -onda(fase, .26) * 7, -onda(fase, .02) * 7]
    g["panza"] = [10, 0, onda(fase, .1) * 5]
    g["pecho"] = [4 + onda(fase, .4, 2) * 4, onda(fase, .51) * 12, onda(fase, .27) * 9]
    g["cuello"] = [-26, -onda(fase, .51) * 5, 0]
    g["cabeza"] = [-46 - onda(fase, .4, 2) * 4, -onda(fase, .51) * 5, -onda(fase, .27) * 7]


ACECHADOR = dict(paso=(.62, .62), apoyo=(.62, .62), alto=(.15, .15), abierto=.09, punta=46, talon=4, puntas=14,
                 manos=dict(fases=(.27, .77), paso=.60, apoyo=.62, alto=.17, adelante=.62, abierto=.33), extra=_acechador)


def _chatarrero(g, fase, pies):
    # Lo que lleva encima lo hace rebotar un poco después de cada pisada
    g["pecho"][0] += tabla((0, 5, -4, 0, 7, -3), fase)
    g["pecho"][1] += tabla((0, 3, -3, 0, -5, 2), fase)


CHATARRERO = dict(paso=(.50, .36), apoyo=(.58, .70), alto=(.12, .02), arrastra=(0, .6), abierto=.07, puntas=(14, 24), agachado=.05, rebote=.05, golpes=(-.6, -1, .5, .7, -.7, .2),
                  vaiven=.06, tumbo=8, cadera=12, hombros=18, encorvado=14, cabezazo=3, cuelga=3, mirada=18, cabeza_ladeada=0,
                  brazos=(26, 26, 34, 12), balanceo=(20, 16), atraso_brazos=.14, extra=_chatarrero)


def _sereno(g, fase, pies):
    # El farol cuelga: llega tarde a todos lados
    g["farol"] = [0, 0, 0, 8 - tabla((-.2, -1, .8, -.2, -1, .8), fase - .2) * 9, -onda(fase, .45) * 16, 0]


SERENO = dict(paso=(.54, .52), apoyo=(.62, .62), alto=(.10, .10), abierto=.06, puntas=14, agachado=.03, rebote=.045, golpes=(-.4, -1, .7, -.4, -1, .7),
              vaiven=.05, tumbo=5, cadera=8, hombros=10, encorvado=9, cabezazo=3, cuelga=2.5, mirada=20, cabeza_ladeada=0,
              brazos=(26, 22, 34, 6), brazo_derecho=(38, 24, 42, 10), balanceo=(16, 12), atraso_brazos=.12, extra=_sereno)
