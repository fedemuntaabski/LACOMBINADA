---
name: probar
description: Probar La Combinada, medir velocidad, memoria y peso, exportarla para la web y prepararla para publicar. Usar después de cambiar código, cuando se hable de lentitud, tirones, memoria o descarga, y antes de decir que algo está terminado.
---

# Probar, medir y exportar

| Qué | Orden | Tarda |
|---|---|---|
| **Pruebas**, balance y clases que faltan en la web | `python herramientas/probar.py` | 8 segundos |
| **Fotos**, y cuánto cambió cada una | `python herramientas/fotos.py [nombres]` | 9 segundos todas |
| **Velocidad y memoria** en el navegador, con la placa de verdad | `python herramientas/medir.py` | un minuto |
| Qué parte de la lógica tarda (en Windows, no en la web) | `python herramientas/medir.py motor` | 5 segundos |
| **Jugar en equipo** con varios navegadores conectados de verdad (necesita internet) | `python herramientas/equipo.py 4` | de dos a cinco minutos: hay que perder para probar la revancha |
| **Lo que ya nadie usa**: archivos, imágenes, constantes y señales | `python herramientas/sobras.py` | 2 segundos |
| **Exportar** y ver cuánto pesa | `python herramientas/exportar.py web` | 10 segundos |

`probar.py` corre solo al terminar cada respuesta si cambió algo del juego (`.claude/settings.json`). Una prueba suelta: `$G --headless --path . res://tests/tests.tscn -- test_game.gd`, donde `G` es el Godot de `herramientas/oculto.py`.

Para jugarlo a mano, levantá la configuración `web` de `.claude/launch.json` (puerto 8060; es lo mismo que `Jugar.cmd`) y mirá los errores de la consola.

## Medir bien

1. Antes de tocar nada: `python herramientas/medir.py --guardar antes`.
2. Después del cambio: `python herramientas/medir.py --contra antes`. Muestra los dos números juntos.
3. Nunca a la vez que otra medición, una compilación o una simulación: los tiempos salen inflados. La memoria sí se puede comparar igual.
4. Una diferencia de menos del 10 % en los tiempos es ruido. Repetila antes de creerle.

**Si el cambio es solo para que ande más rápido, el juego tiene que dar exactamente lo mismo.** `python herramientas/balance simular` usa semillas fijas: con el código viejo y el nuevo, las partidas tienen que salir idénticas.

## La red

`tests/test_coop.gd` juega con hasta cuatro computadoras de mentira, con demora y mensajes perdidos, e imprime cuánto viaja en el peor caso. Corre con las demás pruebas. `equipo.py` prueba lo que eso no puede: encontrarse por internet, los navegadores y la pestaña tapada. Si falla con `sin_servidor`, puede ser que las carteleras públicas de `web/red.js` estén caídas.

## Dónde mirar si anda lento

- Asignar memoria en cada cuadro (`filter`, `Array` nuevos, lambdas en `step`) es lo que más tirones da en la web.
- En los bucles de zombis, orbes y balas: comparar distancias al cuadrado, y calcular raíces y ángulos solo cuando se usan.
- Más llamadas de dibujo que antes quiere decir que algo dejó de salir del atlas.
- "Memoria del motor" solo sube: si creció, hay algo grande que se carga aunque sea un instante.

## Publicar

No publiques ni subas nada sin que el usuario lo pida. La publicación es manual: en GitHub, pestaña **Actions → Publicar en la web → Run workflow**.
