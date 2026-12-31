"""Genera assets/img/hud.png: el tablero de la camioneta y las demás chapas de la pantalla, en pixel art.

Cada píxel de acá ocupa dos de la pantalla. El lugar de cada pieza queda en scripts/ui/hud_atlas.gd.
Uso: python herramientas/arte hud
"""
import math

import numpy as np
from PIL import Image, ImageDraw

from comun import IMG, RAIZ, acomodar, con_alfa, escribir_lugares, ruido, suave

NEGRO, FONDO = (14, 13, 12), (20, 22, 20)
CHAPA, CLARO, OSCURO = (74, 82, 74), (122, 130, 114), (42, 47, 43)
OXIDO, OXIDO_OSCURO = (134, 70, 36), (84, 42, 26)
HUESO, AMBAR, ROJO = (206, 200, 178), (214, 150, 52), (178, 44, 32)


def chapa(ancho, alto, semilla, corte=4):
    """Placa de metal pintada y oxidada, con esquinas cortadas, borde con luz y remaches."""
    lado = max(ancho, alto, 64)
    brillo = ruido(lado, lado, 0.7, semilla)[:alto, :ancho, None]
    tonos = np.array(CHAPA) * (0.86 + 0.28 * np.round(brillo * 4) / 4)
    y, x = np.mgrid[0:alto, 0:ancho]
    borde = np.minimum(np.minimum(x, ancho - 1 - x), np.minimum(y, alto - 1 - y))
    comido = ruido(lado, lado, 1.0, semilla + 1)[:alto, :ancho] + suave(borde, 9, 0) * 0.22
    tonos[comido > 0.8] = OXIDO
    tonos[comido > 0.92] = OXIDO_OSCURO
    imagen = Image.fromarray(np.clip(tonos, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    d = ImageDraw.Draw(imagen)
    azar = np.random.default_rng(semilla)
    for _ in range(ancho * alto // 900):  # rayones
        px, py, largo = azar.integers(4, ancho - 8), azar.integers(3, alto - 3), azar.integers(3, 10)
        d.line([px, py, px + largo, py - azar.integers(0, 3)], CLARO if azar.random() < 0.5 else OSCURO)
    d.line([1, 1, ancho - 2, 1], CLARO)
    d.line([1, 1, 1, alto - 2], CLARO)
    d.line([1, alto - 2, ancho - 2, alto - 2], OSCURO)
    d.line([ancho - 2, 1, ancho - 2, alto - 2], OSCURO)
    d.rectangle([0, 0, ancho - 1, alto - 1], outline=NEGRO)
    for cx, sx in ((0, 1), (ancho - 1, -1)):
        for cy, sy in ((0, 1), (alto - 1, -1)):
            for i in range(corte):
                for j in range(corte - i):
                    imagen.putpixel((cx + sx * i, cy + sy * j), (0, 0, 0, 0) if i + j < corte - 1 else NEGRO + (255,))
            if min(ancho, alto) > 24:
                rx, ry = cx + sx * 5, cy + sy * 5
                d.rectangle([rx - 1, ry - 1, rx + 1, ry + 1], OSCURO)
                d.point([(rx, ry), (rx - 1, ry - 1), (rx, ry - 1)], CLARO)
    return imagen


def hueco(imagen, caja):
    """Ventana hundida donde el juego dibuja un valor."""
    d = ImageDraw.Draw(imagen)
    x0, y0, x1, y1 = caja
    d.rectangle([x0 - 2, y0 - 2, x1 + 2, y1 + 2], OSCURO)
    d.line([x0 - 2, y1 + 2, x1 + 2, y1 + 2], CLARO)
    d.line([x1 + 2, y0 - 2, x1 + 2, y1 + 2], CLARO)
    d.rectangle([x0 - 1, y0 - 1, x1 + 1, y1 + 1], NEGRO)
    d.rectangle(caja, FONDO)


def tablero():
    """Reloj de combustible a la izquierda; blindaje, testigos y hora a la derecha."""
    imagen = chapa(172, 76, 5)
    d = ImageDraw.Draw(imagen)
    cx, cy, r = 38, 38, 30
    d.ellipse([cx - r - 3, cy - r - 3, cx + r + 3, cy + r + 3], OSCURO)
    d.arc([cx - r - 3, cy - r - 3, cx + r + 3, cy + r + 3], 20, 200, CLARO)
    d.ellipse([cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1], NEGRO)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], FONDO)
    d.arc([cx - r + 3, cy - r + 3, cx + r - 3, cy + r - 3], 150, 186, ROJO, 3)
    for i in range(9):  # de vacío (150°) a lleno (390°)
        a = math.radians(150 + i * 30)
        largo = 7 if i % 4 == 0 else 4
        d.line([cx + math.cos(a) * (r - 3), cy + math.sin(a) * (r - 3), cx + math.cos(a) * (r - 3 - largo), cy + math.sin(a) * (r - 3 - largo)],
               HUESO if i > 1 else ROJO, 2 if i % 4 == 0 else 1)
    hueco(imagen, [82, 18, 161, 29])
    hueco(imagen, [82, 45, 114, 58])
    hueco(imagen, [122, 45, 161, 58])
    return imagen


def marco(ancho, alto, semilla, caja):
    imagen = chapa(ancho, alto, semilla, 3)
    hueco(imagen, caja)
    return imagen


def icono(*filas):
    datos = np.array([[c == "#" for c in fila.ljust(max(map(len, filas)))] for fila in filas], float)
    return con_alfa((255, 255, 255), datos)


def placa():
    """Chapa que se estira a cualquier tamaño: bordes de 8 y un centro de 64 que se repite sin costura.

    Va al doble de tamaño, porque los menús no agrandan los píxeles.
    """
    y, x = np.mgrid[0:80, 0:80]
    borde = np.minimum(np.minimum(x, 79 - x), np.minimum(y, 79 - y))
    brillo, oxido = ruido(64, 64, 0.7, 61)[y % 64, x % 64], ruido(64, 64, 1.0, 62)[y % 64, x % 64]
    tonos = np.array(CHAPA) * 0.72 * (0.88 + 0.24 * np.round(brillo * 4) / 4)[..., None]
    comido = oxido + suave(borde, 8, 0) * 0.3
    tonos[comido > 0.93] = np.array(OXIDO) * 0.8
    tonos[comido > 1.02] = OXIDO_OSCURO
    imagen = Image.fromarray(tonos.astype(np.uint8), "RGB").convert("RGBA")
    d = ImageDraw.Draw(imagen)
    d.rectangle([1, 1, 78, 78], outline=OSCURO)
    d.line([1, 1, 78, 1], CLARO)
    d.line([1, 1, 1, 78], CLARO)
    d.rectangle([0, 0, 79, 79], outline=NEGRO)
    for cx, sx in ((0, 1), (79, -1)):
        for cy, sy in ((0, 1), (79, -1)):
            imagen.putpixel((cx, cy), (0, 0, 0, 0))
            d.rectangle([cx + sx * 5 - 1, cy + sy * 5 - 1, cx + sx * 5 + 1, cy + sy * 5 + 1], OSCURO)
            d.point([(cx + sx * 5, cy + sy * 5), (cx + sx * 5 - 1, cy + sy * 5 - 1)], CLARO)
    return imagen.resize((160, 160), Image.NEAREST)


def ventana():
    """Hueco hundido que se estira: bordes de 2 y centro liso. También al doble."""
    imagen = Image.new("RGBA", (12, 12))
    hueco(imagen, [2, 2, 9, 9])
    return imagen.resize((24, 24), Image.NEAREST)


COLORES = {
    "L": (150, 156, 150), "G": (104, 110, 108), "g": (62, 67, 67), "k": (34, 36, 36), "M": (138, 88, 48), "m": (92, 56, 32),
    "R": (184, 52, 36), "r": (116, 34, 26), "O": (232, 132, 40), "Y": (250, 214, 110), "V": (96, 116, 66), "v": (60, 76, 44),
    "B": (104, 168, 212), "W": HUESO,
    # Dorados de las evoluciones y colores de los gestos
    "D": (246, 190, 58), "d": (178, 112, 30), "o": (104, 60, 22), "H": (255, 244, 190),
    "A": (255, 208, 64), "a": (222, 150, 36), "n": (24, 18, 18), "w": (250, 248, 238), "C": (92, 190, 250), "c": (44, 122, 206),
    "E": (240, 66, 50), "e": (168, 30, 34), "P": (246, 150, 164), "p": (206, 92, 118), "S": (224, 220, 204), "s": (168, 162, 146),
}

# De costado, apuntando a la derecha. En el orden de Weapon.Type
ARMAS = (
    ("LLLLLLLLLLLLLLL ", "GGGGGGGGGGGGGGGk", "GkGkGGGGGGGGGGGk", "gggggggggggggg  ", " MMMgkggk       ", " MMmgk gk       ",
     " MMmgkkkk       ", "MMMm            ", "MMMm            ", "mmmm            "),
    ("        kLLk           ", "ggg  LLLLLLLLGGGG      ", "gGGGGGGGGGGGGGkGkGkGLLL", "gGGGGGGGGGGGGGGGGGGGggg", "ggg MMgkgVVVVgg  k k   ",
     "    MMk kVVVVk  k   k  ", "   MMm  vVVVv  k     k ", "   mm   vvvvv          "),
    ("       LLLLLLLL       ", "ggg   LGGGGGGGGLLLLLL ", "gMMGGGGGkGkGkGGVVVVVVk", "gMMMGGGGkGkGkGGVVVVVVk", "gMMmgggGGGGGGGgvvvvvv ",
     "ggg  MMkggggggk mm    ", "     MMk       mm     ", "    MMm               "),
    ("                    Y ", "  LLLLLLLLLL       OYY", "gGGGGGGGGGGGGGGGGGkOOY", "ggGGGGgGGGGgggggggkRO ", " MMgkkRRRRRRk       R ",
     " MMk  RRRRRRr         ", "MMm   RrrrrRr         ", "mm    RRRRRRr         ", "       rrrrr          "),
    ("       LLLLLLLLLLLLLLLL", "MMM  GGGGGGGGGGGGGGGGGk", "MMMMMGGkkGGLLLLLLLLLLLL", "MMMMMGGGGGMMMMMMMggggg ", "MMMmmmggkgmmmmmmm      ",
     "MMm  mmgk              ", "mm                     "),
    ("       kLLLLLLk         ", "       BGGGGGGB         ", "         g  g           ", "MM   LLLLLLLLLLLL       ", "MMMMMGGGGGGGGGGGGLLLLLLk",
     "MMMMMMGGGGGGMMMMMgggggg ", "MMmm MMgkggg     k k    ", "mm   MMk ggg    k   k   ", "    MMm                 "),
    ("               L  L   ", "              LLLLLL  ", "ggg  LLLLLLL LLGGGGLL ", "gGGGGGGGGGGG  LGMMGL  ", "gGGGGGGGGGGGkLLGMMGLL ", "ggg MMggggggk LGGGGL  ", "    MMk  gk   LLLLLL  ",
     "   MMm         L  L   "),
    ("        RR        ", "       RYYR       ", "       kRRk       ", "    LLMMMMMMLL    ", "  LMMMMMMMMMMMML  ", " gMMmMMMMMMMMmMMg ", " gMMMMmmmmmmMMMMg ", "  gmmmmmmmmmmmmg  ", "   kk  kkkk  kk   "),
)
# En el orden de UpgradeOption.Type, sin el arma nueva
MEJORAS = (
    ("  gggggggggg  ", " gLLLLLLLLLLg ", " gLGGGWWGGGGg ", " gLGGGWWGGGGg ", " gLGWWWWWWGGg ", " gLGWWWWWWGGg ", " gLGGGWWGGGGg ", "  gLGGWWGGGg  ",
     "  gLGGGGGGGg  ", "   gLGGGGGg   ", "    gLGGGg    ", "     ggGg     ", "       g      "),
    ("        YY    ", "       YY     ", "      YY      ", "     YYY      ", "    YYYY      ", "   YYYYYYYY   ", "  OYYYYYYY    ", "      YYY     ",
     "      YYO     ", "     YYO      ", "     YO       ", "    YO        ", "    O         "),
    ("      O       ", " Y    O    Y  ", "  O  OOO  O   ", "   OOYYYOO    ", "    OYWYO     ", " OOOYWWWYOOO  ", "    OYWYO     ", "   OOYYYOO    ",
     "  O  OOO  O   ", " Y    O    Y  ", "      O       "),
    ("  mmm MMMMYY  ", "  mmm MMMMYYY ", "  mmm MMMMYY  ", "              ", "mmmm MMMMYY   ", "mmmm MMMMYYY  ", "mmmm MMMMYY   ", "              ",
     "  mmm MMMMYY  ", "  mmm MMMMYYY ", "  mmm MMMMYY  "),
    ("    rrrrr     ", "  rr     rr   ", " r   RRR   r  ", " r  R   R  r  ", "r  R  O  R  r ", "r  R OYO R  r ", "r  R  O  R  r ", " r  R   R  r  ",
     " r   RRR   r  ", "  rr     rr   ", "    rrrrr     "),
    (" RRR      RRR ", "R W R    R W R", " RRR      RRR ", "   g      g   ", "    g    g    ", "     gGGg     ", "     GLLG     ", "     gGGg     ",
     "      gg      ", "      g       ", "     RRR      ", "    R W R     ", "     RRR      "),
    ("  r        r  ", " rROOOOOOOORr ", "  ROOYYYYOOR  ", "  ROOYYYYOOR  ", "   ROYYYYOR   ", "   ROOYYOOR   ", "    ROYYOR    ", "    ROYYOR    ",
     "     RYYR     ", "     gGGg     ", "      gg      "),
    # Equipo de la camioneta: paragolpes, imán, fuego, chapa, rayo, motor al límite y motor a gas
    ("L  L  L  L  L ", "LL LL LL LL LL", "GLgGLgGLgGLgGL", "GGGGGGGGGGGGGG", "gggggggggggggg", "GGGGGGGGGGGGGG", "kkkkkkkkkkkkkk", "  gg      gg  ", "  gg      gg  "),
    (" WWW      WWW ", " WWW      WWW ", " RRR      RRR ", " RRR      RRR ", " RRR      RRR ", " RRRr    rRRR ", "  RRRr  rRRR  ", "  rRRRRRRRRr  ", "   rrRRRRrr   ", "     rrrr     "),
    ("      R       ", "     RR   R   ", "  R  ROR RR   ", "  RR ROORRO   ", "  ROROOYORO R ", " RROOOYYOOORR ", " ROOYYYYYYOOR ", " ROOYYWWYYOOR ", " RROYYWWYYORR ", "  RROYYYYORR  ", "    rrrrrr    "),
    (" BBBBBBBBBBBB ", " BWWBBBBBBBBg ", " BWBBBBBBBBBg ", " BBBBWWWBBBBg ", " BBBBBWBBBBBg ", "  BBBBWBBBBg  ", "  BBBBWBBBBg  ", "   BBBBBBBg   ", "    BBBBBg    ", "      Bg      "),
    ("  LL      LL  ", " gggggggggggg ", " gGGGGYYGGGGg ", " gGGGYYGGGGGg ", " gGGYYYYYGGGg ", " gGGGGYYGGGGg ", " gGGGYYGGGGGg ", " gGGGYGGGGGGg ", " kkkkkkkkkkkk "),
    ("    kkkkkk    ", "  kkWWWWRRkk  ", " kWWWWWWWRRRk ", " kWWWWWWWRRRk ", "kWWWWWWWrRRRRk", "kWWWWWWrWWRRRk", "kWWWWkkrWWWRRk", "kWWWWkkWWWWRRk", " kkkkkkkkkkkk "),
    ("     gggg     ", "      LL      ", "   VVVVVVVV   ", "  VWVVVVVVVv  ", "  VWVVVVVVVv  ", "  VWVVYYVVVv  ", "  VVVYYYYVVv  ", "  VVVYYYYVVv  ", "  VVVVYYVVvv  ", "  VVVVVVVvvv  ", "   vvvvvvvv   "),
)
# Lo propio de cada vehículo, en el orden de UpgradeOption.Type a partir de VEHICLE_TOOLBOX, y el arreglo rápido
PROPIAS = (
    # Camioneta: taller, torreta y cinta
    ("  LL   LL     ", " LL     LL    ", " LG     GL    ", " LLG   GLL    ", "  GLLLLLG     ", "    GLG       ", "    LLG  RRR  ", "    LLG  R R  ", "    LLGRRRRRR ", "    LLGRRYRRr ", "     g RRRRRr "),
    ("   LL  LL     ", "   GG  GG     ", "   GG  GG     ", "   GG  GG     ", "  kGGkkGGk    ", "  LLLLLLLL    ", " LGGGRRGGGg   ", " LGGGRRGGGg   ", "  gggggggg    ", "MMMMMMMMMMMM  ", "mmmmmmmmmmmm  "),
    (" M M M M M M  ", " Y Y Y Y Y Y  ", " Y Y Y Y Y Y  ", "gGgGgGgGgGgGg ", " Y Y Y Y Y Yg ", " Y Y Y Y Y YGg", "           gGg", " M M M M M MGg", " Y Y Y Y Y Yg ", "gGgGgGgGgGgG  ", " Y Y Y Y Y Y  "),
    # Auto: nitro y estampido, una onda que sale para arriba
    ("     gLLg     ", "      GG      ", "    BBBBBB    ", "   BWBBBBBB   ", "   BWBBBBBB   ", "   WWWWWWWW   ", "   WRWWRWWW   ", "   WRRWRWWW   ", "   WRWRRWWW   ", "   WWWWWWWW   ", "   BBBBBBBB   ", "    gggggg    "),
    ("   WWWWWWWW   ", " WWBBBBBBBBWW ", "WBB        BBW", "B            B", "    WWWWWW    ", "  WWBBBBBBWW  ", "  B        B  ", "     RRRR     ", "    RRRRRR    ", "    RBBBBR    ", "   kRRRRRRk   ", "   kRRRRRRk   ", "    YRRRRY    "),
    # Moto: esquive y racha
    ("   O      BB  ", "  OYO     BWB ", "   O  BB  BBB ", "      BWB     ", " LLL  BBB  BB ", "           BWB", "LLLLLLL    BBB", "              ", " LLLL    BB   ", "         BWB  ", "  LL     BBB  "),
    ("           Y  ", "          YY  ", "      O  YYYY ", "     OO    Y  ", "  R OOOO   Y  ", " RR   O  YYY  ", "RRRR  O  YYY  ", "  R OOO  YYY  ", "RRR OOO  YYY  ", "RRR OOO  YYY  ", "RRR OOO  YYY  "),
    # Blindado: coraza explosiva y topadora
    (" Y    O    Y  ", "  O  OOO  O   ", "   gGGGGGg    ", "  gGLLLLLGg   ", " OGLWWLLLGGO  ", "OOGLWLLLLGGOO ", " OGLLLLLLGGO  ", "  gGLLLLGGg   ", "   gGGGGGg    ", "  O  OOO  O   ", " Y    O    Y  "),
    ("LL            ", "LG      YYY   ", "LG     YBBY   ", "LG     YBBYYY ", "LGgggggYYYYYYO", "LG   YYYYYYYYO", "LGgggYYYYYYYYO", "LG    kkkkkk  ", "LG   kGkGkGkk ", "LL    kkkkkk  "),
    # Arreglo rápido
    ("     VVVV     ", "     VWWV     ", "     VWWV     ", " VVVVVWWVVVVV ", " VWWWWWWWWWWV ", " VWWWWWWWWWWv ", " VVVVVWWVVVVv ", "     VWWv     ", "     VWWv     ", "     vvvv     "),
    # Auto: doble escape, dos caños que largan una onda cada uno
    (" WWWW    WWWW ", "WB  BW  WB  BW", "      WW      ", "  WW      WW  ", " W  W    W  W ", "              ", "  YY      YY  ", " LkkL    LkkL ", " LGGg    LGGg ", " LGGg    LGGg ", " LGGggggggGGg ", "  gGGGGGGGGg  ", "    gggggg    "),
    # Auto: toma de aire, el aire que entra y sale hecho nafta
    ("  B   B   B   ", "  B   B   B   ", " BBB BBB BBB  ", "  B   B   B   ", "              ", " LLLLLLLLLLL  ", " LkkkkkkkkkG  ", " LGkGkGkGkGG  ", "  GGGGGGGGg   ", "   GGrrrGg    ", "    gRRRg     ", "    gROYg     ", "     ggg      "),
    # Moto: cadenas
    (" LLLL         ", "LG  LG        ", "L    L        ", "LG  LLLLL     ", " LLLLG  LG    ", "    L    L    ", "    LG  LLLLL ", "     LLLLG  LG", "        L    L", "        LG  LG", "         LLLL "),
    # Blindado: trituradora, dos rodillos con dientes y la cruz de lo que cura
    ("     vVVv     ", "     VWWV     ", "  vVVVWWVVVv  ", "  VWWWWWWWWV  ", "  vVVVWWVVVv  ", "     VWWV     ", "     vVVv     ", " L  L  L  L  L", "LGGLGGLGGLGGLG", "gGGgGGgGGgGGgG", " L  L  L  L  L", "LGGLGGLGGLGGLG", "gggggggggggggg"),
)
# Las reliquias, en el orden de UpgradeOption.Type a partir de RELIC_DRONE, y los premios de nafta y de furia
RELIQUIAS = (
    # Dron
    (" BBBB    BBBB ", "  kk      kk  ", "   gg    gg   ", "    gDDDDg    ", "    DHHDDd    ", "    DHEEDd    ", "    DDEEDd    ", "    gddddg    ", "   gg kk gg   ", "  kk  kk  kk  ", " BBBB kk BBBB ", "      YY      "),
    # Bolas de demolición
    ("L             ", " G            ", "  L   L  L    ", "   G  GGGGg   ", "    LGLLGGGg  ", "    GLWLGGGGg ", "  LLGLLGGGGGLL", "    GGGGGGGg  ", "    gGGGGGgg  ", "     gGGGgg   ", "    L ggg L   ", "       L      "),
    # Tormenta
    ("     SSSS     ", "   SSwwwwSS   ", " SSwwwwwwwwSS ", "SwwwwwwwwwwwwS", "sSSSSSSSSSSSSs", " sssssssssss  ", "   YY    YY   ", "  YY    YY    ", "  YYYY  YYYY  ", "    YY    YY  ", "   YY    YY   ", "   Y     Y    "),
    # Reacción en cadena
    ("  O           ", " OYO   Y      ", "OYWYO O O     ", " OYO   O   Y  ", "  O  Y    O O ", "    OYO  OYYYO", "   OYWYO YYWYY", "    OYO  OYYYO", "  Y  O    O O ", " OYO       Y  ", "OYWYO   Y     ", " OYO   OYO    ", "  O     O     "),
    # Tanque de sangre
    ("      E       ", "      E       ", "     EEE      ", "     EEe      ", "    EPEEe     ", "   EPwEEEe    ", "   EPwEEEe    ", "  EPwEEEEEe   ", "  EPEEEEEEe   ", "  EPEEEEEEe   ", "   EEEEEEe    ", "    eeeee     "),
    # Corazón de hielo
    ("  CCC   CCC   ", " CwwCC CCCCc  ", "CwwCCCCCCCCCc ", "CwCCCwCwCCCCc ", "CCCCCCwCCCCCc ", "CCCwwwwwwwCCc ", " CCCCCwCCCCc  ", "  CCCwCwCCc   ", "   CCCCCCc    ", "    CCCCc     ", "     CCc      ", "      c       "),
    # Segundo aliento
    ("DD    DD    DD", "HDD  DHHD  DDd", " HDD DHHD DDd ", " HDDDDHHDDDDd ", "  HDDEEEEDDd  ", "  HDDEPEEDDd  ", "   HDEEEEDd   ", "    DDEEDD    ", "     DHHD     ", "     DHHD     ", "    DD  DD    ", "   DD    DD   "),
    # Todo o nada
    ("  wwwwwwww    ", " wwwwwwwwwwS  ", " wwEwwwwEwwS  ", " wwwwwwwwwwS  ", " wwwwEEwwwwS  ", " wwwwEEwwwwS  ", " wwwwwwwwwwS  ", " wwEwwwwEwwS  ", " wwwwwwwwwwS  ", "  SSSSSSSSSs  "),
    # Refinería
    ("    C    C    ", "  C   C    C  ", "    C   CC    ", "      CC      ", "  RRRRRRRR gg ", "  RwRRRRRr  g ", "  RRYYYYRr  g ", "  RRYYYYRrggg ", "  RwRYYRRr  g ", "  RwRRRRRr    ", "  RRRRRRRr    ", "  rrrrrrrr    "),
    # Cable pelado
    ("LL          LL", "LGk        kGL", "LGkY  YY  YkGL", "LGkYYYY YYYkGL", "LGk YY   Y kGL", "LL          LL", "      BB      ", "     BB       ", "    BBBB      ", "      BB      ", "     BB       "),
    # Buena yunta
    ("  VVV    VVV  ", " VWVVV  VWVVV ", " VVVVV  VVVVV ", "  VVV    VVV  ", " VVVVVwwVVVVV ", "VVVVVwwwwVVVVV", "VVVVVwwwwVVVVV", "vVVVVVwwVVVVVv", " vVVVvVVvVVVv ", "  vvv vv vvv  "),
    # Bidón lleno
    ("    gggg   gg ", "   gg  gg  gG ", "   RRRRRRRRGg ", "  RRRRRRRRRR  ", "  RwRYYYYRRr  ", "  RwRYRRRRRr  ", "  RRRYYYRRRr  ", "  RRRYRRRRRr  ", "  RRRYRRRRRr  ", "  RRRRRRRRRr  ", "  rrrrrrrrrr  "),
    # Furia
    ("  M   M   M   ", " MMM MMM MMM  ", " YYY YYY YYY  ", " YYY YYY YYY  ", " YYY YYY YYY  ", " aaa aaa aaa  ", "              ", " E  E  E  E   ", " EE EE EE EE  ", "  EE EE EE EE ", " EE EE EE EE  ", " E  E  E  E   "),
)
# En el orden de Weapon.Type
ESPECIALES = (
    # Una por arma: rebote, nitrógeno, racimo, napalm, postas y bala explosiva
    ("          YY  ", "         YOOY ", " WW     B YY  ", "   WW  B B    ", "     WB   B   ", "     BB    BYY", "   WW       OO", " WW         YY"),
    ("      B       ", "  B   B   B  ", "   B WBW B   ", "    BBWBB    ", " BBBBWWWBBBB ", "    BBWBB    ", "   B WBW B   ", "  B   B   B  ", "      B       "),
    ("      kk      ", "     VVVV     ", "     VVVv     ", "      vv      ", "  Y   OO   Y  ", " kk  Y  Y  kk ", "VVVv      VVVv", " vv  kkkk  vv ", "    VVvVVv    ", "     v  v     "),
    ("  R     R     ", "  RR   RR  R  ", " ROR  ROR RR  ", " ROOR ROORROR ", "ROYORROYOROYOR", "ROYYOOYYOOYYOR", "mmmmmmmmmmmmmm", " mMMmMMMmMMMm ", "  mmmmmmmmmm  "),
    ("         GG   ", " W W    GLLG  ", "        GGGG  ", " W W W   GG   ", "           GG ", " W W W    GLLG", "          GGGG", " W W    GG GG ", "       GLLG   ", "       GGGG   ", "        GG    "),
    ("          O   ", "       Y  O  Y", "        O O O ", "MMMMGGL  OYO  ", "MMMMGGLLOYWYOO", "mmmmggL  OYO  ", "        O O O ", "       Y  O  Y", "          O   "),
    ("    L    L    ", "  L LLLLLL L  ", "   LGGGGGGL   ", " LLGGGGGGGGLL ", "  LGGGRRGGGL  ", "  LGGRYYRGGL  ", "  LGGGRRGGGL  ", " LLGGGGGGGGLL ", "   LGGGGGGL   ", "  L LLLLLL L  ", "    L    L    "),
    ("  LLL     LLL ", "   G   O   G  ", "   G  OYO  G  ", "   g OYWYO g  ", "      OYO     ", " LLL   O  LLL ", "  G  LLL   G  ", "  G   G    G  ", "  g   G    g  ", "      g       "),
)


def dibujo(filas, ancho=24, alto=18):
    """Ícono de colores centrado en su casillero, de 24 x 18."""
    imagen = Image.new("RGBA", (ancho, alto))
    izquierda, arriba = (ancho - max(map(len, filas))) // 2, (alto - len(filas)) // 2
    for y, fila in enumerate(filas):
        for x, letra in enumerate(fila):
            if letra != " ":
                imagen.putpixel((izquierda + x, arriba + y), COLORES[letra] + (255,))
    return imagen


def tira(dibujos):
    imagen = Image.new("RGBA", (24 * len(dibujos), 18))
    for i, filas in enumerate(dibujos):
        imagen.paste(dibujo(filas), (24 * i, 0))
    return imagen


# Centro de cada destello que rodea al arma evolucionada
DESTELLOS = ((2, 3), (21, 2), (20, 15), (4, 15))
ORO = {"L": "H", "G": "D", "g": "d", "k": "o", "M": "R", "m": "r", "V": "E", "v": "e", "B": "C", "R": "E", "r": "e"}


def evolucion(filas):
    """El arma en oro, con contorno oscuro, resplandor de fuego y destellos."""
    arma = dibujo(["".join(ORO.get(c, c) for c in fila) for fila in filas])
    lleno = np.zeros((22, 28), bool)
    lleno[2:20, 2:26] = np.array(arma)[..., 3] > 0
    cerca = lleno.copy()
    capas = []
    for _ in range(2):
        cerca = cerca | np.roll(cerca, 1, 0) | np.roll(cerca, -1, 0) | np.roll(cerca, 1, 1) | np.roll(cerca, -1, 1)
        capas.append(cerca[2:20, 2:26])
    datos = np.zeros((18, 24, 4), np.uint8)
    datos[capas[1]] = COLORES["O"] + (255,)
    datos[capas[0]] = COLORES["n"] + (255,)
    imagen = Image.fromarray(datos, "RGBA")
    imagen.alpha_composite(arma)
    for x, y in DESTELLOS:
        for dx, dy, letra in ((0, 0, "w"), (1, 0, "Y"), (-1, 0, "Y"), (0, 1, "Y"), (0, -1, "Y")):
            imagen.putpixel((x + dx, y + dy), COLORES[letra] + (255,))
    return imagen


def cara(luz, sombra):
    imagen = Image.new("RGBA", (20, 20))
    d = ImageDraw.Draw(imagen)
    d.ellipse([1, 1, 18, 18], COLORES["n"])
    d.ellipse([2, 2, 17, 17], COLORES[sombra])
    d.ellipse([2, 2, 16, 15], COLORES[luz])
    return imagen, d


def con_contorno(filas):
    """Gesto dibujado letra por letra, con el contorno oscuro puesto solo."""
    dentro = dibujo(filas, 20, 20)
    lleno = np.array(dentro)[..., 3] > 0
    borde = lleno.copy()
    borde[1:] |= lleno[:-1]
    borde[:-1] |= lleno[1:]
    borde[:, 1:] |= lleno[:, :-1]
    borde[:, :-1] |= lleno[:, 1:]
    datos = np.zeros((20, 20, 4), np.uint8)
    datos[borde] = COLORES["n"] + (255,)
    imagen = Image.fromarray(datos, "RGBA")
    imagen.alpha_composite(dentro)
    return imagen


def gestos():
    """Los ocho gestos de la rueda, en el orden de EmoteWheel.Emote."""
    c = COLORES
    risa, d = cara("A", "a")
    d.line([4, 8, 6, 6, 8, 8], c["n"])
    d.line([11, 8, 13, 6, 15, 8], c["n"])
    d.chord([4, 5, 15, 16], 0, 180, c["n"])
    d.line([6, 11, 13, 11], c["w"])
    d.rectangle([7, 14, 12, 15], c["E"])
    for x in (1, 16):
        d.rectangle([x, 9, x + 2, 12], c["C"])
        d.line([x, 13, x + 2, 13], c["c"])
        d.point([(x + 1, 8), (x, 9)], c["w"])
    enojo, d = cara("E", "e")
    d.line([4, 6, 8, 9], c["n"], 2)
    d.line([15, 6, 11, 9], c["n"], 2)
    d.rectangle([5, 9, 7, 10], c["w"])
    d.rectangle([12, 9, 14, 10], c["w"])
    d.point([(7, 10), (12, 10)], c["n"])
    d.rectangle([6, 13, 13, 15], c["n"])
    d.line([7, 14, 12, 14], c["w"])
    d.point([(9, 14), (11, 14)], c["n"])
    for x in (0, 15):  # humo que sale de las orejas
        d.ellipse([x, 1, x + 4, 5], c["w"], c["n"])
        d.point([(x + 2, 4)], c["s"])
    llanto, d = cara("A", "a")
    d.line([4, 6, 7, 5], c["n"])
    d.line([12, 5, 15, 6], c["n"])
    d.line([4, 8, 7, 8], c["n"])
    d.line([12, 8, 15, 8], c["n"])
    d.arc([6, 12, 13, 18], 180, 360, c["n"])
    d.line([7, 13, 12, 13], c["n"])
    for x in (4, 13):
        d.rectangle([x, 9, x + 2, 17], c["C"])
        d.line([x + 2, 9, x + 2, 17], c["c"])
        d.point([(x, 10), (x, 13), (x, 16)], c["w"])
    return [
        risa,
        con_contorno(("    SSSSSSSS    ", "  SSwwwwSSSSSS  ", " SwwwwSSSSSSSSs ", " SwwSSSSSSSSSSs ", "SwwSSSSSSSSSSSss", "SSnnnnSSSSnnnnss", "SnnnnnnSSnnnnnns",
                      "SnnEEnnSSnnEEnns", "SnnnnnnSSnnnnnns", "SSnnnnSnnSnnnnss", " sSSSSSnnSSSSss ", "  ssSSSSSSSSss  ", "   SSSSSSSSss   ", "   SnSSnSSnSs   ",
                      "   SnSSnSSnSs   ", "    ssssssss    ")),
        con_contorno(("       AA       ", "      AAAa      ", "      AAAa      ", "     AAAAa      ", "     AAAa       ", "    AAAAa       ", "cc AAAAAAAAAAA  ",
                      "Cc AAAAAAAAAAAa ", "Cc AAAAAAnnnnnn ", "Cc AAAAAAAAAAAa ", "Cc AAAAAAnnnnn  ", "Cc AAAAAAAAAAa  ", "Cc AAAAAAnnnn   ", "Cc aAAAAAAAAa   ",
                      "cc  aaaaaaaa    ")),
        enojo, llanto,
        con_contorno(("  EEEE    EEEE  ", " EPPEEE  EEEEEe ", "EPwwEEEEEEEEEEEe", "EPwEEEEEEEEEEEEe", "EPEEEEEEEEEEEEEe", "EEEEEEEEEEEEEEee", "EEEEEEEEEEEEEEee",
                      " EEEEEEEEEEEEee ", "  EEEEEEEEEEee  ", "   EEEEEEEEee   ", "    EEEEEEee    ", "     EEEEee     ", "      EEee      ", "       ee       ")),
        con_contorno(("  EEEEEE  ", " EPPEEEEe ", " EPwEEEEe ", " EPwEEEEe ", " EPEEEEEe ", " EPEEEEEe ", "  EEEEEe  ", "  EEEEEe  ", "  EEEEEe  ", "   EEEe   ",
                      "   eeee   ", "          ", "          ", "   EEEE   ", "  EPwEEe  ", "  EPEEEe  ", "  EEEEEe  ", "   eeee   ")),
        con_contorno(("     PPPP PPP     ", "   PPwPPPpPPPPP   ", "  PwPPpPPpPPpPPp  ", " PPPppPPPpPPPppPp ", " PPpPPPPppPPPPpPp ", "PPPPPppPPpPppPPPPp", "PwPPpPPPPpPPPpPPPp",
                      "PPPpPPPpPpPpPPPpPp", "PPPPPppPPpPPppPPpp", " PppPPPPppPPPPppp ", " PPPppPPPpPPppPpp ", "  pPPPPppppPPPpp  ", "   pppppPPppppp   ", "       pPPp       ",
                      "        pp        ")),
    ]


def pegar(imagenes):
    """Imágenes del mismo tamaño, una al lado de la otra."""
    ancho, alto = imagenes[0].size
    hoja = Image.new("RGBA", (ancho * len(imagenes), alto))
    for i, imagen in enumerate(imagenes):
        hoja.paste(imagen, (ancho * i, 0))
    return hoja


def vineta():
    """Borde rojo de la pantalla cuando la camioneta está por romperse."""
    y, x = np.mgrid[0:72, 0:128]
    lejos = np.hypot((x + 0.5) / 64 - 1, ((y + 0.5) / 36 - 1) * 0.95)
    return con_alfa((255, 255, 255), suave(lejos, 0.72, 1.32))


def main():
    piezas = {
        "dashboard": tablero(),
        "xp": marco(236, 16, 23, [34, 5, 229, 10]),
        "wave": marco(88, 44, 31, [7, 7, 80, 36]),
        "slot": marco(32, 32, 41, [4, 4, 27, 27]),
        "boss": marco(244, 16, 47, [6, 5, 237, 10]),
        "icon_fuel": icono("#####    ", "#   # #  ", "#   # ## ", "#####  ##", "#####   #", "##### # #", "#####  # ", "#####    ", "#######  "),
        "icon_engine": icono("   #####   ", "     #     ", "  #######  ", "# ######## ", "###########", "###########", "# ######## ", "   #####   "),
        "icon_lights": icono("   ####   ", "#### ## ##", "   ##  #  ", "####   ###", "   ##  #  ", "#### ## ##", "   ####   "),
        "icon_skull": icono("  #####  ", " ####### ", "#########", "#  ###  #", "#  ###  #", "#### ####", " ####### ", "  # # #  ", "  # # #  "),
        "icon_sun": icono("     #     ", " #   #   # ", "  # ### #  ", "   #####   ", "  #######  ", "## ##### ##", "  #######  ", "   #####   ", "  # ### #  ", " #   #   # ", "     #     "),
        "icon_moon": icono("   ####    ", "  ###      ", " ###       ", " ###       ", "####       ", "####       ", "####      #", " ####   ## ", " ######### ", "  #######  ", "    ###    "),
        "vignette": vineta(),
        "plate": placa(),
        "window": ventana(),
        "weapons": tira(ARMAS),
        "upgrades": tira(MEJORAS),
        "specials": tira(ESPECIALES),
        "own": tira(PROPIAS),
        "relics": tira(RELIQUIAS),
        "evolutions": pegar([evolucion(filas) for filas in ARMAS]),
        "emotes": pegar(gestos()),
    }
    hoja, lugares, usado = acomodar(piezas, 512, 256, 2)
    hoja.save(IMG / "hud.png", optimize=True)
    escribir_lugares(RAIZ / "scripts/ui/hud_atlas.gd", "HUDAtlas", "Dónde está cada pieza dentro de hud.png. Lo escribe herramientas/arte.",
                     "assets/img/hud.png", lugares)
    print(f"hud.png: {len(piezas)} piezas, ocupan {usado} de 256 de alto")
