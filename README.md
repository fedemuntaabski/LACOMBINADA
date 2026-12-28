# La Combinada

Juego de supervivencia para el navegador. Manejás una camioneta en un estacionamiento lleno de zombis: las armas disparan solas, vos esquivás, juntás experiencia y elegís una mejora en cada nivel.

**[Jugar en el navegador](https://fedemuntaabski.github.io/LACOMBINADA/)**

![Una partida de noche: los focos y las explosiones iluminan a los zombis](docs/img/noche.jpg)

Está hecho en Godot 4.8 y es la continuación de [Atropellalo](https://github.com/fedemuntaabski/ATROPELLALO), la versión original en Java.

- **Seis armas** para combinar de a cuatro: pistola, ametralladora, escopeta, lanzagranadas, lanzallamas y francotirador.
- **Seis tipos de zombi**, en oleadas cada vez más grandes que llegan por todos los bordes.
- **Dos jefes** que avisan sus ataques en el piso, se enfurecen a la mitad de la vida y vuelven más fuertes cada diez oleadas.
- **Trece mejoras especiales** que cambian la forma de jugar: atropellar zombis, dejar un rastro de fuego, balas que rebotan. Las armas tienen prioridad: las de la camioneta salen de vez en cuando y entran tres.
- **Día y noche.** El sol cae cada cuatro minutos, y entonces solo se ve lo que alumbran los faroles, los focos y los disparos.
- **Combustible.** Se gasta al andar. Sin nafta, la camioneta va a la mitad de la velocidad.
- **Liviano.** Son 6,3 MB de descarga antes de empezar; la música se baja mientras se juega.

| | |
|---|---|
| ![El menú principal](docs/img/menu.jpg) | ![Una partida de día](docs/img/dia.jpg) |
| ![Las tres mejoras para elegir al subir de nivel](docs/img/mejoras.jpg) | ![El panel de balance](docs/img/panel.png) |

## Cómo se juega

Hace falta un teclado.

| Acción | Teclas |
|---|---|
| Manejar | W, A, S, D o las flechas |
| Elegir una mejora | 1, 2 o 3; o las flechas (o A y D) y Enter |
| Pausa y estadísticas | Esc |
| Reiniciar después de perder | R |

En el piso aparecen bidones, que cargan combustible, y chatarra, que repara la camioneta.

## Abrirlo en Windows

| Doble clic en | Qué hace |
|---|---|
| `Jugar.cmd` | Abre el juego en el navegador, igual que como se va a ver publicado. Si algo cambió, antes lo vuelve a armar |
| `Abrir balance.cmd` | Abre el panel para ajustar el balance |

Los dos abren una ventana negra que hay que dejar abierta mientras se usan. Necesitan Python 3.11 o más nuevo, y `Jugar.cmd` también Godot 4.8 para armar el juego.

## Abrir el proyecto en Godot

1. Instalá [Godot 4.8](https://godotengine.org/download).
2. Importá `project.godot` y apretá F5.

Las herramientas usan Python 3.11 o más nuevo, y buscan Godot en la variable de entorno `GODOT`. `arte` necesita además Pillow y NumPy, y `arte figuras`, [Blender](https://www.blender.org/download/) 5.2. `medir.py` usa Edge o Chrome y necesita Playwright (`python -m pip install playwright`). `fotos.py`, `medir.py` y las simulaciones de balance solo andan en Windows.

| Para | Comando |
|---|---|
| Correr todas las pruebas | `python herramientas/probar.py` |
| Ajustar el balance en una página | `python herramientas/balance` |
| Ver los números en la consola | `python herramientas/balance informe` |
| Simular partidas | `python herramientas/balance simular 200` |
| Volver a armar las imágenes | `python herramientas/arte` |
| Volver a dibujar zombis, jefes y camioneta | `python herramientas/arte figuras` |
| Sacar fotos del juego | `python herramientas/fotos.py noche granada` |
| Medir velocidad y memoria en el navegador | `python herramientas/medir.py` |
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
| `web/` | La página que carga el juego y el motor recortado |
| `docs/` | [Glosario e investigación](docs/GLOSARIO.md), [balance](docs/BALANCE.md) e imágenes |
| `.claude/` | Instrucciones para trabajar en el proyecto con Claude Code |

## Rendimiento

Pensado para computadoras modestas. Medido en Edge con `herramientas/medir.py`, alternando tres veces la versión anterior y la de ahora en la misma PC (i5-10400F y GTX 1660 Super):

| | Antes | Ahora |
|---|---:|---:|
| Desde que se abre hasta ver el menú | 6,3 s | 2,0 s |
| Memoria de la placa de video | 56 MB | 13 MB |
| Memoria del motor | 55 MB | 34 MB |
| Memoria de toda la pestaña | 186 MB | 162 MB |
| Procesador por cuadro, jugando | 1,7 ms | 1,1 ms |
| Procesador por cuadro, con 100 zombis y 4 armas | 3,7 ms | 2,4 ms |
| En ese caso, el 99 % de los cuadros tarda menos de | 8,4 ms | 5,0 ms |
| Descarga antes de jugar | 6,3 MB | 6,3 MB |

Para llegar a 60 cuadros por segundo hay 16,6 ms por cuadro.

`web/motor.zip` es Godot compilado solo con lo que usa el juego. Si hace falta una clase que no trae, `exportar.py` avisa cuál es. Lleva además unos cambios propios, que están en `web/motor.patch`. Cómo recompilarlo está explicado en `web/motor.py`.

## Publicar

Cada vez que se sube algo a `main`, GitHub corre las pruebas y revisa que el juego se pueda exportar. **No lo publica.**

Para publicar la versión nueva en GitHub Pages: **Actions → Publicar en la web → Run workflow**. En una copia del repositorio, antes hay que elegir **GitHub Actions** en **Settings → Pages → Source**, una sola vez.

También se puede subir la carpeta `build/web` a cualquier hosting de archivos.

Para exportar a Windows hace falta la plantilla oficial de Godot. Su ubicación está en `export_presets.cfg`.

## Licencias

El código es [MIT](LICENSE) y las imágenes son [CC BY 4.0](LICENSE-ARTE): se pueden usar, cambiar y vender mientras se mantenga el aviso y se nombre al autor. La **música no está incluida** hasta confirmar su origen.

El motor, las fuentes, los sonidos y los modelos que se usaron de base son de otros autores. Está todo en [CREDITOS.md](CREDITOS.md) y, dentro del juego, en **Créditos**.
