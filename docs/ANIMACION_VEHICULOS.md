# Cómo se mueven los vehículos

Los cuatro vehículos giran con envión, se inclinan, cabecean al frenar, tiemblan con el motor, humean y dejan huellas.
Es solo el dibujo: la velocidad, los choques y el tamaño contra los zombis no cambiaron.

Está todo en `scripts/entity/truck_motion.gd`.

## Cómo funciona

- **Por capas.** Cada vehículo son varias piezas: ruedas, carrocería, lo de arriba (techo, motoquero o torreta) y lo suelto
  (la carga, la toma de aire, la horquilla o la pala). Al moverse, lo de arriba se corre más que lo de abajo y parece tener altura.
- **Con resortes.** Cada pieza persigue su lugar como si colgara de un resorte: llega, se pasa un poco y vuelve.
- **El peso va al revés del movimiento.** Al arrancar se sienta atrás, al frenar cabecea y en la curva se va para afuera.
  La moto es la excepción: se tira para adentro.
- **En equipo no manda nada por la red.** Cada computadora mira cómo se movió cada vehículo y cuánta vida perdió, y con eso
  calcula lo mismo para todos. Lo único que no se ve igual es el azar chico: para qué lado sacude un golpe, dónde sale el humo.

## El carácter de cada uno

| Vehículo | Cómo se siente |
|---|---|
| Camioneta | Blanda y alta: le rebota la carga de la caja y le flamea la cinta de la antena |
| Auto | Bajo y nervioso: gira rápido, se le va la cola y sale arando |
| Moto | Se acuesta en la curva, dobla la rueda de adelante y el motoquero acompaña |
| Blindado | Pesado: tarda en girar, cabecea despacio y tiembla. La torreta apunta a donde tira |

## Cómo ajustarlo

Al final del archivo hay una función por vehículo (`_pickup`, `_car`, `_motorcycle`, `_armored`). Lo que más se nota:

| Número | Qué hace |
|---|---|
| `turn` | Qué tan rápido gira el dibujo. Más alto, más ágil |
| `turn_damp` | Cuánto se pasa al girar: con 1 no se pasa; con 0,4 colea |
| `roll` y `pitch` | Cuánto se inclina en la curva, y al arrancar o frenar |
| `sway` y `sway_damp` | Qué tan rápido vuelve la carrocería y cuánto se bambolea |
| `limit` | Lo máximo que se puede correr, en píxeles |
| `give` | Cuánto lo sacuden los golpes, los topetazos y sus propios tiros |
| `road` | Cuánto rebota al andar |
| `shiver` y `rev` | Cuánto y qué tan rápido tiembla el motor quieto |
| `smoke`, `track`, `burnout` | Humo del escape, ancho de la huella y segundos que patina al arrancar |

Con menos del 40 % de la vida echa humo negro, y con menos del 15 %, chispas (`SMOKE_HEALTH` y `SPARK_HEALTH`).

Para verlo: `python herramientas/fotos.py vehiculos_vivos`. Las pruebas están en `tests/test_motion.gd`.

Las piezas salen de Blender: `python herramientas/arte figuras player car motorcycle armored wheel`. Eso también rearma los atlas.

## De dónde salió

Leídas:

- [Resortes para que un juego se sienta bien](https://www.gamedeveloper.com/game-platforms/instant-game-feel---springs-explained)
- [Resortes que no se descontrolan](https://www.ryanjuckett.com/damped-springs/)
- [Cómo se inclina un auto](https://help.autodesk.com/cloudhelp/2015/ENU/3DSMax-Tutorial/files/GUID-283E53C5-5DF2-4839-8EB5-023E08E08300.htm), de Autodesk
- [Por qué baja la trompa al frenar](https://www.theautopian.com/why-your-cars-nose-drops-when-you-brake-and-lifts-when-you-accelerate-and-why-it-matters/)

Para seguir (aparecieron en la búsqueda, no se leyeron enteras):

- [Más sobre resortes](https://theorangeduck.com/page/spring-roll-call)
- [Dibujar por capas para dar altura](https://medium.com/@dev_dwarf/intermediate-guide-to-sprite-stacking-using-gamemaker-studio-2-26f1e9101371)
- [Los 12 principios de la animación en juegos](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
