# La Combinada

Juego de supervivencia para el navegador. Manejás una camioneta, un auto, una moto o un blindado en un estacionamiento lleno de zombis: las armas disparan solas, vos esquivás, juntás experiencia y elegís una mejora en cada nivel.

**[Jugar en el navegador](https://fedemuntaabski.github.io/LACOMBINADA/)**

![Una partida de noche: los focos y las explosiones iluminan a los zombis](docs/img/noche.jpg)

Está hecho en Godot 4.8 y es la continuación de [Atropellalo](https://github.com/fedemuntaabski/ATROPELLALO), la versión original en Java.

- **Cuatro vehículos** para elegir, con números y arma distintos, y algo propio desde el arranque: la camioneta dispara más seguido, el auto larga una onda hacia adelante que le abre camino, la moto vuela y atrae la experiencia, y el blindado aplasta a los zombis de frente y se cura con cada uno, pero anda más lento. Al elegirlo se ve qué hace cada mejora propia y cuánto frena su blindaje.
- **Ocho armas** para combinar de a cuatro: pistola, ametralladora, escopeta, lanzagranadas, lanzallamas, francotirador, lanzasierras y minas de chatarra.
- **Evoluciones.** Cada arma tiene una mejora especial, que aparece seguro. Con ella, al llegar al nivel 10 se convierte en otra cosa y ya no sube más.
- **Diez tipos de zombi**, en oleadas cada vez más grandes que llegan por todos los bordes, con avalanchas enteras desde la 9. La siguiente viene a los 50 segundos aunque queden. El blindado avanza detrás de un escudo: hay que rodearlo o romperlo. La bruja hace más rápidos y fuertes a los que están en su círculo, y cada tanto larga una onda que los cura y los pone frenéticos. La invocadora, desde la oleada 7, abre tumbas de las que salen crías sin parar hasta que cae, y desde la 12 puede venir la mayor, dorada, que trae zombis con escudo y escupidores, y los protege. El cazador apunta de lejos con una línea roja y dispara. Todas se esconden atrás de la horda, cada una por su lado: hay que ir a buscarlas. El rápido, el lento y el explosivo a veces salen distintos: rabioso, coloso y tóxico.
- **Cuatro jefes** que avisan sus ataques en el piso, se enfurecen a la mitad de la vida, se transforman en el último cuarto con un ataque propio de ese momento, y vuelven más fuertes cada diez oleadas, con ataques nuevos en cada vuelta. El Aplastador parte el piso y tira autos, el Acechador se esconde y caza al que está solo, el Infectador contagia y el Chatarrero arma torretas. Cada uno trae a los suyos.
- **Mini jefes.** Desde la oleada 6, el blindado, la bruja, el portador y el saltador también vienen en versión gigante: pegan más, aguantan más y dejan mucha más experiencia y algo de chatarra. Cada uno tiene su ataque, marcado en el piso: el blindado embiste, el portador escupe ácido, la bruja maldice el lugar donde estás y te engrilla, y el saltador encadena tres saltos. Otros tres solo existen así: el carnicero te engancha y te arrastra, el electricista te encierra en un cerco con corriente y el sepulturero te sale de abajo de la tierra.
- **Un final.** La oleada 25 es la última, y es la pelea contra el Sereno, un jefe que no aparece antes. Tiene cuatro partes, cada una con sus reglas: te multa y te frena con el semáforo, se protege con generadores y te tira los autos del estacionamiento, corta la luz y aparece donde no lo esperás, y al final cierra el alambrado y gira como un faro. Si cae, ganás.
- **Misiones** cortas durante la partida, con una flecha que marca adónde ir. El premio cambia: experiencia, vida, algo de combustible, más daño, disparo más rápido, escudo, zombis lentos o un bombardeo.
- **Eventos.** Cada tanto cambian las reglas por un rato: furia (todos pegan 50 % más, vos y ellos), tormenta con rayos, estampida (un enjambre que llega por todos lados), muralla (filas de zombis con escudo), camiones sin frenos que pisan todo lo que encuentran, una zona donde se dispara más rápido, y otros.
- **Mejoras especiales** que cambian la forma de jugar: atropellar zombis, dejar un rastro de fuego, balas que rebotan. Entran tres en cada vehículo, así que hay que elegir: la que dejás pasar puede ser una de las que son solo suyas. En cada nivel hay siempre una tarjeta del vehículo.
- **Reliquias.** Desde el nivel 24 aparecen tarjetas doradas, únicas, que cambian la partida: un dron, bolas de demolición, una tormenta propia, un segundo aliento. Son once y te llevás tres.
- **Día y noche.** El sol cae cada cuatro minutos, y entonces solo se ve lo que alumbran los faroles, los focos y los disparos. De noche los zombis pegan un 10 % más, pero a cambio ganás más experiencia o gastás menos nafta.
- **En equipo.** Hasta cuatro vehículos, cada uno desde su navegador, con charla en la sala de espera y gestos durante la partida. La experiencia es de todos, la arena crece y vienen más zombis.
- **Surtidores.** Hay uno solo a la vez, o tres en equipo. Te quedás al lado un momento, se arma, te llena el tanque y se rompe. Al rato aparece otro, lejos.
- **Liviano.** Son 6,1 MB de descarga antes de empezar; la música se baja mientras se juega.

| | |
|---|---|
| ![Los cuatro vehículos, con sus números](docs/img/vehiculos.jpg) | ![Una partida con las armas evolucionadas](docs/img/evoluciones.jpg) |
| ![Las tres mejoras para elegir al subir de nivel](docs/img/mejoras.jpg) | ![El panel de balance](docs/img/panel.png) |

## Cómo se juega

Hace falta un teclado.

| Acción | Teclas |
|---|---|
| Manejar | W, A, S, D o las flechas |
| Elegir una mejora | 1, 2 o 3; o las flechas (o A y D) y Enter |
| Hacer un gesto | G, y después el número o un clic |
| Escribir en la sala de espera | T, y Enter para mandar |
| Pausa y estadísticas | Esc |
| Al perder o ganar: reintentar, elegir otro vehículo o volver al menú | Las flechas y Enter, o un clic; R reintenta y Esc va al menú |

En equipo, la revancha arranca cuando todos dan el listo, y antes cada uno puede cambiar de vehículo sin salir de la partida.

En el piso aparece chatarra, que repara. Cuando queda poco combustible, una flecha señala el mejor surtidor. Si las explosiones te molestan, en **Opciones** se puede bajar o apagar el temblor de la pantalla.

### En equipo

Desde **Jugar en equipo**, en la versión del navegador:

| Opción | Qué hace |
|---|---|
| Buscar partida | Te suma a una sala abierta. Si no hay ninguna, abre una y espera. Empieza cuando todos dan **listo** |
| Crear sala privada | Da un código de cinco letras y un enlace para mandarles a tus amigos. También empieza cuando todos dan **listo** |
| Entrar con un código | Para sumarse a una sala privada |

- Lo que junta uno le da experiencia a todos: suben de nivel a la vez y cada uno elige su mejora, con 15 segundos para decidir.
- A una camioneta caída la levanta un compañero que se quede cerca cuatro segundos. Se pierde cuando no queda ninguna en pie.
- Nadie puede pausar. Si se va quien creó la sala, la partida se termina.

![Cuatro camionetas de noche: una está caída y dos compañeros la levantan](docs/img/equipo.jpg)

GitHub Pages solo entrega archivos, así que no hay servidor: los navegadores se conectan directo y decide la computadora de quien creó la sala. Para encontrarse usan dos servicios públicos y gratuitos, que no dan garantías. **A algunas personas no les va a conectar**, porque su red no lo permite. Y al conectarse directo, los demás podrían ver tu dirección de internet (IP).

## Abrirlo en Windows

| Doble clic en | Qué hace |
|---|---|
| `Jugar.cmd` | Abre el juego en el navegador, igual que como se va a ver publicado. Si algo cambió, antes lo vuelve a armar |
| `Abrir balance.cmd` | Abre el panel para ajustar el balance |

Los dos abren una ventana negra que hay que dejar abierta mientras se usan. Necesitan Python 3.11 o más nuevo, y `Jugar.cmd` también Godot 4.8 para armar el juego.

## Abrir el proyecto en Godot

1. Instalá [Godot 4.8](https://godotengine.org/download).
2. Importá `project.godot` y apretá F5.

Las herramientas usan Python 3.11 o más nuevo, y buscan Godot en la variable de entorno `GODOT`. `arte` necesita además Pillow y NumPy, y `arte figuras`, [Blender](https://www.blender.org/download/) 5.2. `medir.py` y `equipo.py` usan Edge o Chrome y necesitan Playwright (`python -m pip install playwright`). `fotos.py`, `medir.py` y las simulaciones de balance solo andan en Windows.

| Para | Comando |
|---|---|
| Correr todas las pruebas | `python herramientas/probar.py` |
| Ajustar el balance en una página | `python herramientas/balance` |
| Ver los números en la consola | `python herramientas/balance informe` |
| Simular partidas | `python herramientas/balance simular 200` |
| Comparar cómo se juega ahora con la última versión guardada | `python herramientas/balance simular 40 equipo=2 contra=HEAD` |
| Buscar archivos, imágenes y constantes que ya nadie usa | `python herramientas/sobras.py` |
| Volver a armar las imágenes | `python herramientas/arte` |
| Volver a dibujar zombis, jefes y vehículos | `python herramientas/arte figuras` |
| Sacar fotos del juego | `python herramientas/fotos.py noche granada` |
| Medir velocidad y memoria en el navegador | `python herramientas/medir.py` |
| Jugar en equipo con varios navegadores a la vez, para probar la red | `python herramientas/equipo.py 4` |
| Exportar | `python herramientas/exportar.py web` (o `windows`) |

### Balance

Todos los valores están en `scripts/config/game_config.gd`, y el panel es la forma cómoda de cambiarlos: muestra el daño de cada arma, cuánto tarda en matar a cada zombi y cómo crecen las oleadas. También hace jugar a tres conductores automáticos (novato, normal y experto) y compara lo nuevo con lo guardado. En Windows se abre con doble clic en `Abrir balance.cmd`.

Los cambios hechos hasta ahora y sus resultados están en [docs/BALANCE.md](docs/BALANCE.md).

### Carpetas

| Carpeta | Qué hay |
|---|---|
| `scripts/` | El código del juego |
| `shaders/` | Lo que corre en la placa de video: suelo, noche y partículas |
| `arte/` | Las imágenes sueltas, antes de juntarlas |
| `assets/` | Imágenes, sonidos y fuentes que usa el juego |
| `music/` | La música |
| `herramientas/` | Los comandos de la tabla de arriba |
| `tests/` | Pruebas, medición, fotos y simulación |
| `web/` | La página que carga el juego, la conexión entre jugadores (`red.js`), lo que guarda el juego en el navegador (`guardado.js`) y el motor recortado |
| `docs/` | [Glosario e investigación](docs/GLOSARIO.md), [balance](docs/BALANCE.md) e imágenes |
| `.claude/` | Instrucciones para trabajar en el proyecto con Claude Code |

## Rendimiento

Pensado para computadoras modestas. Medido en Edge con `herramientas/medir.py` en la misma PC (i5-10400F y GTX 1660 Super), alternando dos veces la versión anterior y la de ahora, que suma vehículos, misiones, evoluciones, armas, zombis y jefes:

| | Anterior | Ahora |
|---|---:|---:|
| Desde que se abre hasta ver el menú | 1,5 s | 1,7 s |
| Memoria de la placa de video | 15 MB | 18 MB |
| Memoria del motor | 41 MB | 46 MB |
| Memoria de toda la pestaña | 168 MB | 185 MB |
| Procesador por cuadro, jugando | 0,72 ms | 0,77 ms |
| Procesador por cuadro, con 100 zombis y 4 armas | 2,1 ms | 2,2 ms |
| En ese caso, el 99 % de los cuadros tarda menos de | 3,9 ms | 4,3 ms |
| Descarga antes de jugar | 6,4 MB | 6,8 MB |

Para llegar a 60 cuadros por segundo hay 16,6 ms por cuadro.

Con los eventos, los mini jefes y los jefes nuevos, que son posteriores a esa tabla, jugando sigue en 0,7 ms. Con 100 zombis y 4 armas sube a 3,3 ms, y el 99 % de los cuadros tarda menos de 5,8 ms.

Con las animaciones nuevas y la descarga más comprimida (31 de diciembre de 2026, una sola medición): la descarga bajó de 7,2 a 6,1 MB, pero la memoria del motor subió de 56 a 74 MB, la de la pestaña de 211 a 293 MB, y el menú tarda 2,3 s en vez de 1,8 s. Queda pendiente bajarlas.

En equipo, a cada invitado le llegan entre 1 y 2 KB por segundo al empezar, y 6 con el mapa lleno (170 zombis). El anfitrión manda eso por cada invitado. Los zombis cercanos se actualizan quince veces por segundo y los lejanos, cinco; si una camioneta dobla, el aviso sale antes. Un compañero se ve a unos 5 píxeles de donde está de verdad.

`web/motor.zip` es Godot compilado solo con lo que usa el juego. Si hace falta una clase que no trae, `exportar.py` avisa cuál es. Lleva además unos cambios propios, que están en `web/motor.patch`. Cómo recompilarlo está explicado en `web/motor.py`.

## Publicar

Cada vez que se sube algo a `main`, GitHub corre las pruebas y revisa que el juego se pueda exportar. **No lo publica.**

Para publicar la versión nueva en GitHub Pages: **Actions → Publicar en la web → Run workflow**. En una copia del repositorio, antes hay que elegir **GitHub Actions** en **Settings → Pages → Source**, una sola vez.

También se puede subir la carpeta `build/web` a cualquier hosting de archivos.

Para exportar a Windows hace falta la plantilla oficial de Godot. Su ubicación está en `export_presets.cfg`.

## Licencias

El código es [MIT](LICENSE) y las imágenes son [CC BY 4.0](LICENSE-ARTE): se pueden usar, cambiar y vender mientras se mantenga el aviso y se nombre al autor. La **música no está incluida** hasta confirmar su origen.

El motor, las fuentes, los sonidos y los modelos que se usaron de base son de otros autores. Está todo en [CREDITOS.md](CREDITOS.md) y, dentro del juego, en **Créditos**.
