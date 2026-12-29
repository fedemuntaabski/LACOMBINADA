# El simulador de partidas

Juega partidas enteras con el juego de verdad, sin dibujar, y mide qué pasó. Lo único inventado es quien maneja. Se usa desde `python herramientas/balance`.

## Qué puede contestar

| Pregunta | Orden | Tarda (12 núcleos) |
|---|---|---|
| ¿Un arma está floja o rota? Rodeada, escapando y contra un jefe | `armas` | 20 segundos |
| ¿Los vehículos están parejos, solos y en equipo? | `vehiculos 30` | 9 minutos |
| ¿Sirven las mejoras propias de cada vehículo? | `propias 40` | 30 minutos |
| ¿Un evento es un regalo? | `eventos 40` | 13 minutos |
| ¿Hasta dónde se llega, y qué cambia si toco un número? | `simular 40 equipo=2 vehiculo=mezcla NOMBRE=valor` | 1 a 3 minutos |
| ¿Y contra una versión vieja? | `simular 40 equipo=2 contra=HEAD` | igual |

Todos aceptan `novato`, `normal` o `experto`, `equipo=1` a `4`, `contra=` y valores para probar sin guardar.

Con `minutos=2` corta a los dos minutos y cuenta lo que llegó a jugar. Ojo: las partidas largas son las que quedan afuera, así que el promedio sale algo más bajo que el verdadero. Sirve para tantear.

## Quién maneja

Los conductores de antes reaccionaban en el acto y veían todo el mapa. De a dos llegaban a la oleada 21; Fede y un compañero, a la 10. Los de ahora tienen límites de persona:

- **Demora:** entre que ven algo y mueven la mano pasan 0,22 a 0,40 segundos, y varía de una vez a otra.
- **Pantalla:** solo ven lo que entra en su pantalla, más lo que marca una flecha en el tablero.
- **Atención:** siguen de a uno a 3, 4 u 8 zombis. A los demás los ven como un bulto de cada lado. Una persona sigue unos 4 objetos a la vez.
- **Distracciones:** varias veces por minuto siguen derecho sin mirar.
- **Días buenos y malos:** el mismo conductor no juega igual en todas las partidas.
- **Mejoras:** una parte las elige pensando y otra al azar. En equipo, no siempre van a levantar al caído.

**Con qué se comparó:** con la versión que probaron Fede y su compañero (`0c5c553`), el conductor normal de a dos llega a la oleada 10 típica, 9,9 en promedio con 24 partidas. Es una sola partida de personas: alcanza para no estar lejos, no para afinar. La segunda partida anotada es de Fede solo, con la camioneta y mucha experiencia, en la versión `dc699e4`: llegó a la 20. El conductor experto, solo y con la camioneta, llega ahí a 21,6 en promedio (20,1 a 22,9, con 44 partidas), así que para jugar solo el espejo de Fede es ese y no el normal. Cuando haya más partidas anotadas conviene volver a ajustarlo, en `DRIVERS` de `tests/simulacion.gd`.

## Cómo no confundir suerte con balance

- **Mismas semillas:** las dos versiones juegan con la misma suerte y se resta partida contra partida.
- **Margen de error:** cada diferencia dice entre qué valores está con 95 % de seguridad (*bootstrap*). «Se nota» quiere decir que el cero queda afuera.
- **Supervivencia:** qué parte sigue viva después de cada oleada, y en cuál se pierde más (*Kaplan-Meier*).
- **Aporte al equipo:** se juegan todas las parejas de vehículos y una recta separa cuánto suma cada uno.
- **Una cosa por vez:** en `eventos` sale un solo evento y se compara contra ninguno; en `propias`, la mejora viene puesta desde el arranque y se compara con la misma mejora apagada. Contra no tenerla daba mal: ocupa un lugar y cambia qué tarjetas salen después, y la Racha, que solo suma, parecía restar 2 oleadas.
- **Dos iguales:** además de mezclados, `vehiculos` hace jugar equipos con el mismo vehículo. Ahí la diferencia se ve el doble; mezclados, un vehículo fuerte tapa al flojo.

## Por qué es más rápido

- Cada Godot queda abierto y juega un pedido tras otro, en vez de arrancar cada tres partidas.
- Hay una sola fila para todos los núcleos, así ninguno espera a otro.
- Lo ya jugado queda en `.simulaciones/` con una huella del código y de los valores. Si nada cambió, contesta en el acto. Se puede borrar cuando se quiera.
- Un error en el código corta en el momento y dice el renglón.

## Lo que no hace

- No usa redes neuronales. Con una sola partida de personas para aprender, una red inventaría; las reglas con límites humanos se entienden y se corrigen.
- No predice hasta dónde llega una persona en particular.
- No simula la demora de la conexión: eso lo prueban `tests/test_coop.gd` y `herramientas/equipo.py`.

## De dónde salieron las ideas

- Personas simuladas con tiempo de reacción variable y análisis de supervivencia: Isaksen y Nealen ([AIIDE](https://cdn.aaai.org/ojs/12846/12846-52-16362-1-2-20201228.pdf)). Se leyó el resumen, no el trabajo entero.
- Mismas semillas para comparar: [arXiv 2512.24145](https://arxiv.org/pdf/2512.24145) (resumen) y [un caso en Godot con 120 partidas por cambio](https://forum.godotengine.org/t/tuning-a-card-roguelike-with-a-bot-120-seeded-runs-per-change-and-the-number-that-mattered-most/146538).
- Descartar candidatos malos con pocas partidas, que es lo que hace `buscar`: [IJCAI 2024](https://ijcai.org/proceedings/2024/414.md) (resumen).
- Dificultad según cuántos juegan: [Risk of Rain 2](https://riskofrain2.wiki.gg/wiki/Difficulty) y [Deep Rock Galactic](https://deeprockgalactic.wiki.gg/wiki/Hazard_Level). De ahí sale la idea de vida efectiva: vida dividida por lo que deja pasar el blindaje.
