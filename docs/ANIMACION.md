# Animación de los personajes

Cada zombi se mueve en dos capas:

1. **La caminata**, hecha en Blender: 6 dibujos por dirección, distintos para cada personaje.
2. **Lo que pasa entre dibujo y dibujo**, hecho por la placa de video mientras se juega: rebote, golpes, mordidas, respiración y caída.

La segunda no ocupa memoria ni descarga, y no obliga a dibujar de nuevo a nadie.

## La caminata

Los seis cuadros son dos pasos: **0** apoya la izquierda, **1** carga el peso (lo más bajo), **2** pasa la otra pierna (lo más alto), y **3, 4 y 5** lo mismo del otro lado. Antes había cuatro poses distintas y dos casi repetidas; ahora las seis cuentan algo.

Lo que se cuidó:

- **Los pies no patinan.** El pie apoyado retrocede siempre lo mismo y las rodillas salen solas de esa cuenta.
- **Peso.** La cadera cae al apoyar, se corre hacia el pie que carga y se estira al pasar. Cuanto más pesado el personaje, más se nota.
- **Contrapeso.** La cadera gira para un lado y los hombros para el otro.
- **Arrastre.** Cabeza, manos, panzas, jorobas, polleras y el farol del Sereno llegan tarde, y siguen de largo cuando el cuerpo ya frenó.
- **Asimetría.** Ninguno camina igual con las dos piernas.
- **Exagerar.** En pantalla miden unos 70 píxeles: lo sutil no se ve.

| Personaje | Cómo se mueve |
|---|---|
| Rápido | Corre a los tumbos, con un brazo adelante y el otro revoleado; al pisar con la derecha casi se cae |
| Lento | Se bambolea de lado a lado y la panza llega tarde |
| Explosivo | Tirado para atrás, tiembla entero y la panza se hincha |
| Escupidor | En puntas de pie, picotea con la cabeza como una gallina |
| Bruja e invocadora | Flota con las piernas colgando y dibuja círculos con las manos |
| Portador | Tira de una pierna muerta y la joroba de huevos se le hamaca |
| Saltador | Galopa en cuatro patas: se junta, se estira y cae con las manos |
| Blindado | Agachado, empuja el escudo con el hombro |
| Cazador | Avanza de perfil con la escopeta en las dos manos; de la cintura para arriba no se mueve |
| Carnicero | Sube la cuchilla despacio y la baja de golpe |
| Electricista | Queda duro y de golpe se sacude |
| Sepulturero | Zancadas largas, capa al viento y la pala en la mano |
| Aplastador | Pisa como un gorila, con los brazos pesados |
| Infectador | Se bambolea, y panza y joroba le chapotean |
| Acechador | Acecha en cuatro patas con la cabeza quieta |
| Chatarrero | Tieso, arrastra un pie y la chatarra lo hace rebotar |
| Sereno | Camina lento y derecho; el farol y el capote se hamacan |

### Cambiar una caminata

1. Los números de cada uno están en `herramientas/blender/caminatas.py`. Qué quiere decir cada número está en `ESTILO`, en `herramientas/blender/cuerpo.py`.
2. Para mirar rápido, con fotos chicas de los seis cuadros en cuatro direcciones (15 segundos por personaje):
   `blender -b --factory-startup -P herramientas/blender/figuras.py -- .fuentes <carpeta> --prueba slow_zombie`
3. Cuando convence: `python herramientas/arte figuras slow_zombie` y después `python herramientas/arte atlas`.
4. Si cambió el largo del paso, ajustar `stride` (el último número de cada uno en `scripts/figure.gd`). Blender dice al terminar cuántos metros avanza: `metros × lado en pantalla ÷ metros de la foto × 0,87`. El 0,87 es porque la cámara mira inclinada.

## Entre dibujo y dibujo

Está en `scripts/enemy/lively.gd` y `shaders/lively.gdshader`. Cada vez que un zombi se dibuja, que es solo cuando cambia de cuadro, se anota cuánto está corrida la cabeza. La placa la devuelve a su lugar como un resorte, con los pies quietos.

- **Rebote:** al pasar de un cuadro al otro, la cabeza no salta: va.
- **Golpe:** se dobla para atrás, más cuanto más vida le sacó.
- **Mordida:** se tira hacia la camioneta cuando la lastima.
- **Aparición:** brota del piso.
- **Respiración:** si se queda quieto un rato.
- **Muerte:** cae para atrás y se desvanece (`scripts/enemy/fallen.gd`). Los que revientan, no.

Cada uno tiene su propio momento, así que nunca van sincronizados. En equipo se ve igual sin mandar nada por la red.

Lo de cada zombi viaja escondido en la transparencia de su color, que en ellos siempre es 1. Con un dato aparte para cada uno, la placa tendría que dibujarlos de a uno; así salen todos juntos, como antes. Por eso el cuerpo se dibuja con `_lively(color)`, una sola vez por `_draw`.

## Fuentes

- [Ciclos de caminata en pocos cuadros](https://www.slynyrd.com/blog/2024/5/24/pixelblog-50-human-walk-cycle) y [personajes vistos de arriba](https://www.slynyrd.com/blog/2025/3/24/pixelblog-55-top-down-character-animation), Slynyrd: qué poses quedan con seis cuadros; que la cabeza suba y baje desparejo.
- [Dead Cells: usar 3D para animar en 2D](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-), Game Developer: primero las poses clave, y que los efectos cuenten el resto.
- [Animar bestias de cuatro patas](https://www.gamedeveloper.com/art/animating-four-legged-beasts), Game Developer: orden de las patas, y el lomo que se junta y se estira.
- [Animaciones de zombis](https://mocaponline.com/blogs/mocap-news/zombie-animation-pack), MoCap Online: asimetría, arrastre, y que sin reacción al golpe las armas no se sienten.
- [Ciclo de caminata](https://en.wikipedia.org/wiki/Walk_cycle), Wikipedia: contacto, bajada, paso y subida.
- [Animar miles de peces](https://docs.godotengine.org/en/latest/tutorials/performance/vertex_animation/animating_thousands_of_fish.html), Godot: mover multitudes en la placa, cada uno con su desfase.
