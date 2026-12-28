# La Combinada

Juego de supervivencia para el navegador. Manejás una camioneta, un auto, una moto o un blindado en un estacionamiento lleno de zombis: las armas disparan solas, vos esquivás, juntás experiencia y elegís una mejora en cada nivel.

**[Jugar en el navegador](https://fedemuntaabski.github.io/LACOMBINADA/)**

![Una partida de noche: los focos y las explosiones iluminan a los zombis](docs/img/noche.jpg)

Está hecho en Godot 4.8 y es la continuación de [Atropellalo](https://github.com/fedemuntaabski/ATROPELLALO), la versión original en Java.

- **Cuatro vehículos** para elegir: cambian el blindaje, la velocidad, lo que gastan y el arma con la que salen.
- **Ocho armas** para combinar de a cuatro: pistola, ametralladora, escopeta, lanzagranadas, lanzallamas, francotirador, lanzasierras y minas de chatarra.
- **Evoluciones.** Un arma con su mejora especial y en el nivel 6 puede convertirse en otra cosa: cada una tiene la suya.
- **Ocho tipos de zombi**, en oleadas cada vez más grandes que llegan por todos los bordes.
- **Cuatro jefes** que avisan sus ataques en el piso, se enfurecen a la mitad de la vida y vuelven más fuertes cada diez oleadas. Cada uno trae a los suyos.
- **Misiones** cortas durante la partida, con premio de experiencia, blindaje o combustible.
- **Quince mejoras especiales** que cambian la forma de jugar: atropellar zombis, dejar un rastro de fuego, balas que rebotan. Las armas tienen prioridad: las de la camioneta salen de vez en cuando y entran tres.
- **Día y noche.** El sol cae cada cuatro minutos, y entonces solo se ve lo que alumbran los faroles, los focos y los disparos.
- **En equipo.** Hasta cuatro vehículos, cada uno desde su navegador, con charla en la sala de espera y gestos durante la partida. La experiencia es de todos, la arena crece y vienen más zombis.
- **Surtidores.** Hay tanques vacíos por el mapa. Te quedás al lado un momento, se arman, y de ahí en más te llenan el tanque cada vez que están cargados.
- **Liviano.** Son 6,8 MB de descarga antes de empezar; la música se baja mientras se juega.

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
| Reiniciar después de perder | R |

En el piso aparece chatarra, que repara. Cuando queda poco combustible, una flecha señala el mejor surtidor. Si las explosiones te molestan, en **Opciones** se puede bajar o apagar el temblor de la pantalla.

### En equipo

Desde **Jugar en equipo**, en la versión del navegador:

| Opción | Qué hace |
|---|---|
| Buscar partida | Te suma a una sala abierta. Si no hay ninguna, abre una y espera. Empieza sola a los 12 segundos de que haya dos |
| Crear sala privada | Da un código de cinco letras y un enlace para mandarles a tus amigos. Empieza cuando quiere quien la creó |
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
| Comparar cómo se juega ahora con la última versión guardada | `python herramientas/comparar.py 30 todos` |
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
| `web/` | La página que carga el juego, la conexión entre jugadores (`red.js`) y el motor recortado |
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

En equipo, a cada invitado le llegan entre 1 y 2 KB por segundo al empezar, y 6 con el mapa lleno (170 zombis). El anfitrión manda eso por cada invitado. Los zombis cercanos se actualizan quince veces por segundo y los lejanos, cinco.

`web/motor.zip` es Godot compilado solo con lo que usa el juego. Si hace falta una clase que no trae, `exportar.py` avisa cuál es. Lleva además unos cambios propios, que están en `web/motor.patch`. Cómo recompilarlo está explicado en `web/motor.py`.

## Publicar

Cada vez que se sube algo a `main`, GitHub corre las pruebas y revisa que el juego se pueda exportar. **No lo publica.**

Para publicar la versión nueva en GitHub Pages: **Actions → Publicar en la web → Run workflow**. En una copia del repositorio, antes hay que elegir **GitHub Actions** en **Settings → Pages → Source**, una sola vez.

También se puede subir la carpeta `build/web` a cualquier hosting de archivos.

Para exportar a Windows hace falta la plantilla oficial de Godot. Su ubicación está en `export_presets.cfg`.

## Licencias

El código es [MIT](LICENSE) y las imágenes son [CC BY 4.0](LICENSE-ARTE): se pueden usar, cambiar y vender mientras se mantenga el aviso y se nombre al autor. La **música no está incluida** hasta confirmar su origen.

El motor, las fuentes, los sonidos y los modelos que se usaron de base son de otros autores. Está todo en [CREDITOS.md](CREDITOS.md) y, dentro del juego, en **Créditos**.
