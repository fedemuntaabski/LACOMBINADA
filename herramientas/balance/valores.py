"""Lee y escribe los valores de scripts/config/game_config.gd sin tocar comentarios ni orden."""
import re
import subprocess
from dataclasses import dataclass
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
RUTA = "scripts/config/game_config.gd"
ARCHIVO = RAIZ / RUTA
_CONSTANTE = re.compile(r"^const (\w+) := (-?[\d.]+)$")


class ValorInvalido(Exception):
    """El valor pedido no se puede guardar."""


@dataclass
class Valor:
    nombre: str
    numero: float
    entero: bool
    seccion: str
    explicacion: str


def interpretar(texto):
    """Devuelve los valores en el orden del archivo, por nombre."""
    valores, seccion, explicacion = {}, "", ""
    for linea in texto.splitlines():
        if linea.startswith("# ----------"):
            seccion = linea.strip("# -").capitalize()
        elif linea.startswith("## "):
            explicacion = linea[3:]
        elif m := _CONSTANTE.match(linea):
            entero = "." not in m[2]
            valores[m[1]] = Valor(m[1], int(m[2]) if entero else float(m[2]), entero, seccion, explicacion)
    return valores


def leer():
    return interpretar(ARCHIVO.read_text(encoding="utf-8"))


def ultimo_commit():
    """Los valores del último commit, para saber qué cambió desde entonces. Vacío si no hay git."""
    r = subprocess.run(["git", "show", f"HEAD:{RUTA}"], cwd=RAIZ, capture_output=True)
    return interpretar(r.stdout.decode("utf-8")) if r.returncode == 0 else {}


def numeros(valores):
    return {nombre: v.numero for nombre, v in valores.items()}


def comprobar(valores, cambios):
    """Convierte los cambios al tipo de cada constante; avisa si alguno no existe o no es un número."""
    limpios = {}
    for nombre, nuevo in cambios.items():
        if nombre not in valores:
            parecidos = [n for n in valores if nombre.upper() in n]
            raise ValorInvalido(f"No existe {nombre}." + (f" ¿Será {', '.join(parecidos[:5])}?" if parecidos else ""))
        try:
            numero = float(str(nuevo).replace(",", "."))
        except ValueError:
            raise ValorInvalido(f"{nombre}: «{nuevo}» no es un número") from None
        if not abs(numero) < 1e9:
            raise ValorInvalido(f"{nombre}: {nuevo} está fuera de lo razonable")
        if valores[nombre].entero:
            if numero != int(numero):
                raise ValorInvalido(f"{nombre} tiene que ser un número entero")
            numero = int(numero)
        limpios[nombre] = numero
    return limpios


def _literal(numero, entero):
    if entero:
        return str(int(numero))
    texto = f"{numero:.4f}".rstrip("0")
    return texto + "0" if texto.endswith(".") else texto


def reescribir(texto, cambios):
    """El texto del archivo con los cambios puestos."""
    cambios = comprobar(interpretar(texto), cambios)
    lineas = texto.split("\n")
    for i, linea in enumerate(lineas):
        m = _CONSTANTE.match(linea)
        if m and m[1] in cambios and float(m[2]) != cambios[m[1]]:
            lineas[i] = f"const {m[1]} := {_literal(cambios[m[1]], '.' not in m[2])}"
    return "\n".join(lineas)


def guardar(cambios):
    ARCHIVO.write_text(reescribir(ARCHIVO.read_text(encoding="utf-8"), cambios), encoding="utf-8", newline="\n")
