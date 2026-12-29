"""Las cuentas para no confundir suerte con balance."""
import random
from statistics import mean


def margen(datos, cuenta=mean, veces=1000):
    """Entre qué valores está la cuenta con 95 % de seguridad, volviendo a sortear los mismos datos (bootstrap)."""
    if len(datos) < 2:
        return (float("nan"), float("nan"))
    azar = random.Random(1)
    muestras = sorted(cuenta(azar.choices(datos, k=len(datos))) for _ in range(veces))
    return muestras[int(veces * 0.025)], muestras[int(veces * 0.975)]


def diferencia(antes, ahora):
    """Compara semilla contra semilla: (diferencia, desde, hasta, ¿se nota?). Los dos en el mismo orden de semillas.

    Con menos de 8 partidas nunca se nota: el margen todavía no es de fiar.
    """
    pares = [b - a for a, b in zip(antes, ahora)]
    bajo, alto = margen(pares)
    return mean(pares), bajo, alto, len(pares) >= 8 and (bajo > 0 or alto < 0)


def supervivencia(oleadas, cortadas, hasta=25):
    """Qué parte sigue viva al terminar cada oleada (Kaplan-Meier). `cortadas`: no perdió, se terminó ahí la partida."""
    vivos, curva, riesgo = 1.0, {}, {}
    for n in range(1, hasta + 1):
        llegaron = sum(o >= n for o in oleadas)
        cayeron = sum(o == n and not c for o, c in zip(oleadas, cortadas))
        if llegaron:
            vivos *= 1 - cayeron / llegaron
            riesgo[n] = cayeron / llegaron
        curva[n] = vivos
    return curva, riesgo


def aportes(filas, resultado, veces=400):
    """Cuánto suma cada integrante al resultado del equipo, comparado con el promedio de todos.

    `filas`: por partida, qué hay en el equipo ({nombre: cuántos}). Ajusta una recta y sortea de nuevo para el margen.
    Devuelve {nombre: (aporte, desde, hasta)}.
    """
    import numpy as np
    nombres = sorted({n for f in filas for n in f})
    x = np.array([[f.get(n, 0) for n in nombres] for f in filas], float)
    y = np.array(resultado, float)

    def ajustar(cuales):
        coef = np.linalg.lstsq(np.c_[np.ones(len(cuales)), x[cuales]], y[cuales], rcond=None)[0][1:]
        return coef - coef.mean()
    todos = np.arange(len(y))
    azar = np.random.default_rng(1)
    muestras = np.array([ajustar(azar.choice(todos, len(todos))) for _ in range(veces)])
    centro = ajustar(todos)
    return {n: (float(centro[i]), float(np.quantile(muestras[:, i], 0.025)), float(np.quantile(muestras[:, i], 0.975))) for i, n in enumerate(nombres)}
