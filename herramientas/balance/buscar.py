"""Busca solo los valores que dejan las partidas como se pide en objetivos.json.

Es una carrera por rondas: todos los candidatos juegan con las mismas semillas (la misma suerte), los peores quedan
afuera con pocas partidas y los mejores juegan más. De los que quedan salen los candidatos de la ronda siguiente.
"""
import json
import random
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import cuentas
import partidas
import valores

OBJETIVOS = Path(__file__).with_name("objetivos.json")
CANDIDATOS = 10


def leer_objetivos():
    return json.loads(OBJETIVOS.read_text(encoding="utf-8"))


def medir(resumen, clave):
    """Saca un número del resumen: «oleada_media», o «jefes.5.segundos»."""
    for parte in clave.split("."):
        if not isinstance(resumen, dict):
            return None
        resumen = resumen.get(parte, resumen.get(int(parte)) if parte.isdigit() else None)
    return resumen


def distancia(resultados, metas):
    """Qué tan lejos quedó de los objetivos: 0 es perfecto; 1 en una meta es pasarse por todo su margen."""
    total = 0.0
    for conductor, propias in metas.items():
        for clave, (ideal, margen) in propias.items():
            medido = medir(resultados[conductor], clave)
            total += min(25.0, ((medido - ideal) / margen) ** 2) if medido is not None else 4.0
    return total


def _cercano(centro, limites, azar, amplitud):
    """Un candidato parecido a `centro`: mueve la mitad de los valores, más o menos `amplitud` de su rango."""
    nuevo = dict(centro)
    for nombre, (bajo, alto) in limites.items():
        if azar.random() < 0.5:
            nuevo[nombre] = min(alto, max(bajo, centro[nombre] + azar.gauss(0, amplitud) * (alto - bajo)))
    return nuevo


def buscar(limites, metas, rondas=6, cantidad=16, avisar=print):
    """Devuelve (cambios, resultados, distancia) del mejor. No guarda nada."""
    guardados = valores.leer()
    limpiar = lambda c: valores.comprobar(guardados, {n: round(v) if guardados[n].entero else float(f"{v:.3g}") for n, v in c.items()})
    azar, centro, amplitud = random.Random(7), limpiar({n: guardados[n].numero for n in limites}), 0.3
    marca = None
    for ronda in range(rondas):
        candidatos = [centro] + [limpiar(_cercano(centro, limites, azar, amplitud)) for _ in range(CANDIDATOS - 1)]
        candidatos = [c for c in candidatos if not any(g == "error" for g, _ in cuentas.avisos(valores.numeros(guardados) | c))]
        jugadas = cantidad
        while len(candidatos) > 1:
            with ThreadPoolExecutor(3) as grupo:
                puestos = list(grupo.map(lambda c: partidas.simular(jugadas, c, conductores=tuple(metas), con_tiro=False), candidatos))
            orden = sorted(zip(candidatos, puestos), key=lambda x: distancia(x[1], metas))
            candidatos = [c for c, _ in orden[:max(1, len(orden) // 3)]]
            jugadas *= 2
        centro, marca = orden[0]
        amplitud *= 0.75
        avisar(f"ronda {ronda + 1}/{rondas}: a {distancia(marca, metas):.2f} de los objetivos  " + ", ".join(f"{n}={v}" for n, v in centro.items()))
    return centro, marca, distancia(marca, metas)
