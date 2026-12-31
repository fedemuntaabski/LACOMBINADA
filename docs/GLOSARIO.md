# Glosario e investigación

Cómo se llama cada cosa, para poder buscarla o pedirla por su nombre. La columna "En La Combinada" dice qué se usó y por qué. Las fuentes están al final de cada tema.

Los términos van en inglés porque así aparecen en los tutoriales. Una búsqueda que casi siempre sirve es `godot 4 <término>`.

## Día, noche y luces

| Término | Qué es | En La Combinada |
|---|---|---|
| **Day/night cycle** | El paso del día y la noche | `scripts/world/day_cycle.gd`. Un día dura 4 minutos (`DAY_LENGTH`) |
| **CanvasModulate** | El nodo de Godot que tiñe toda la pantalla de un color. Es el que se usa normalmente para hacer la noche | No se usa: ver abajo |
| **PointLight2D** | El nodo de Godot para una luz con forma de círculo o de cono: un farol, una linterna | No se usa: ver abajo |
| **DirectionalLight2D** | Luz pareja que viene de un lado, como el sol | No se usa |
| **LightOccluder2D** | La silueta que hace que un objeto tape la luz y dé sombra | No se usa |
| **Ambient light** | La luz que hay donde no llega ninguna lámpara | Cambia con la hora: blanca, naranja, violeta y azul |
| **Shader** | Un programa chico que corre en la placa de video y decide el color de cada píxel | `shaders/night.gdshader` hace toda la noche de una sola pasada |
| **Vignette** | Oscurecer los bordes de la pantalla | En los menús |

Con `CanvasModulate` y `PointLight2D`, cada luz obliga a volver a dibujar lo que ilumina. Con los faroles, los focos y los fogonazos, eso pesa mucho en un navegador. Por eso la noche es un rectángulo del tamaño de la pantalla que oscurece y suma todas las luces juntas: cuesta lo mismo haya una luz o diez.

Fuentes: [2D lights and shadows](https://docs.godotengine.org/en/4.8/tutorials/2d/2d_lights_and_shadows.html) (Godot).

## Suelo

| Término | Qué es | En La Combinada |
|---|---|---|
| **Tile** / **tileset** | Baldosa que se repite, y la imagen con todas las baldosas | `asfalto.png` y `asfalto_roto.png` |
| **TileMapLayer** | El nodo de Godot para pintar mapas con baldosas | No hace falta: el mapa es uno solo y se dibuja una vez |
| **Seamless texture** | Textura que se repite sin que se note la unión | Las dos de asfalto |
| **Texture blending** / **splat map** | Mezclar dos texturas con una máscara | El asfalto sano y el roto se mezclan en `shaders/ground.gdshader`, así no se ve la repetición |
| **Decals** | Calcomanías sobre el piso: manchas, flechas, grietas | `suelo.png`. Las explosiones también dejan una |

## Efectos de las armas

| Término | Qué es | En La Combinada |
|---|---|---|
| **Game feel** / **juice** | Todo lo que hace que una acción se sienta bien aunque no cambie las reglas | Lo que sigue en esta tabla |
| **Muzzle flash** | El fogonazo en la boca del arma | Uno por arma. De noche ilumina |
| **Shell casing** | La vaina que salta | Bronce, o roja en la escopeta |
| **Tracer** | La estela de la bala | La del francotirador, y el humo que deja la granada |
| **Hit flash** | El enemigo se pone blanco un instante al recibir daño | Parpadeo y chispas |
| **Screen shake** | Temblor de la cámara | Solo en explosiones y armas pesadas, con tope (`MAX_SHAKE`) |
| **Particles** | Muchos dibujitos sueltos: humo, chispas, fuego | `scripts/effect/particle_pool.gd` |
| **GPUParticles2D / CPUParticles2D** | Los nodos de Godot para partículas | No se usan: harían falta decenas de nodos. Un solo `MultiMesh` dibuja todas juntas |
| **SFX**, **variations**, **pitch** | Efecto de sonido, tener varias tomas del mismo y cambiar el tono | Las armas que más disparan tienen 2 o 3 tomas, para que no suene a repetido |

La charla de referencia es *The Art of Screenshake*, de Jan Willem Nijman (Vlambeer): parte de un juego soso y le agrega un detalle por vez.

Fuentes: [los pasos de la charla, recreados](https://dkliao.itch.io/the-art-of-screenshake-recreation/devlog/451576/quick-breakdown-of-all-the-effects), [Squeezing more juice out of your game design](https://gamedeveloper.com/design/squeezing-more-juice-out-of-your-game-design-).

## Tablero y menús

| Término | Qué es | En La Combinada |
|---|---|---|
| **HUD** | Lo que se ve siempre en pantalla: vida, nafta, oleada | `scripts/ui/game_hud.gd` |
| **Diegetic UI** | Interfaz que existe dentro del mundo del juego | No del todo: nadie *ve* el tablero en el mundo |
| **Meta UI** | Va pegada a la pantalla pero representa algo del mundo | Es lo que hicimos: aguja de nafta, testigos y reloj de una camioneta vieja |
| **9-patch** / **nine-slice** | Imagen de un marco que se estira sin deformar las esquinas | Las chapas oxidadas (`DrawUtil.plate`) |
| **StyleBoxTexture** | El nombre de Godot para el 9-patch | Ídem |

Peacocke y otros compararon tableros en juegos de disparos. Para la vida, los jugadores rindieron mejor con un HUD común, y por eso acá la vida sigue siendo una barra con números.

Fuentes: [An empirical comparison of first-person shooter information displays](https://www.yorku.ca/mack/ec2018.html), [User interface design in video games](https://gamedeveloper.com/design/user-interface-design-in-video-games).

## Balance

| Término | Qué es | En La Combinada |
|---|---|---|
| **DPS** (*damage per second*) | Daño por segundo | `python herramientas/balance informe` |
| **TTK** (*time to kill*) | Cuánto tarda un arma en matar a un enemigo | Ídem, por oleada |
| **AoE** (*area of effect*) | Daño en área | Escopeta, granadas, lanzallamas |
| **Crowd control** | Frenar o empujar a los enemigos en vez de matarlos | Balas de nitrógeno y postas pesadas |
| **Kiting** | Escapar mientras se dispara | La forma normal de jugar |
| **Power curve** | Cómo crece la fuerza del jugador, comparada con la de los enemigos | `WAVE_*_SCALING` contra las mejoras |
| **Snowball** | La ventaja que trae más ventaja | Se mira en "Pierden antes del primer jefe" |
| **Dominant strategy** | Una opción tan buena que las demás sobran | Se mira en "Oleada según con qué arma arrancó" |
| **Buff** / **nerf** | Reforzar / debilitar | |
| **Economy**, **sink**, **source** | Qué entra y qué sale de un recurso | El combustible: los surtidores son la fuente y manejar es el gasto |
| **Playtesting bot** | Programa que juega solo para probar el balance | `python herramientas/balance simular 200` |
| **Player personas** | Varios jugadores simulados, de distinta habilidad | `novato`, `normal` y `experto` |
| **Simulation-based optimization** | Dejar que la computadora busque los valores que cumplen un objetivo | `python herramientas/balance buscar` |
| **Common random numbers** | Que todas las opciones jueguen con la misma suerte, para compararlas bien | Las semillas de cada partida |
| **Effective health** (EHP) | Vida efectiva: vida / (1 − blindaje), lo que de verdad hay que pegarle | `docs/BALANCE.md`, sección de vehículos |
| **Bootstrap** | Repetir la cuenta mezclando las partidas, para saber el margen de error | El «se nota» de `python herramientas/balance` |
| **Survival analysis** (*Kaplan-Meier*) | Qué parte sigue viva después de cada oleada, y dónde se pierde más | `simular` y `docs/SIMULADOR.md` |
| **Service worker** | Programa chico que guarda el juego en el navegador, para no bajarlo de nuevo | `web/guardado.js` |
| **Racing** | Descartar rápido a los candidatos malos y probar más a los buenos | Las rondas de `buscar` |
| **Enrage** / **boss phase** | El jefe cambia y se pone más difícil con poca vida | Los cuatro se enfurecen a la mitad y se transforman en el último cuarto (`BOSS_LAST_HEALTH`) |
| **Invulnerability window** | Un momento en que no se lo puede lastimar | Mientras se transforma (`BOSS_LAST_GUARD`) |
| **Phase skip** | Bajarlo de un golpe y no ver una parte de la pelea | Ya no pasa: cada golpe frena en la fase que sigue |
| **Adds** | Zombis que llama un jefe durante la pelea | `BOSS_FURY_HELP`, los capullos del Infectador (`INFECTOR_COCOON_...`) |
| **Status effect** | Un efecto que queda un rato en el enemigo | Congelado y en llamas |
| **Chain lightning** | Un rayo que salta de un enemigo a otro | Batería de alto voltaje |
| **Flanking** | Llegar por los costados en vez de en fila | Cada zombi tiene su lado preferido (`FLANK`) |
| **Weapon evolution** | Un arma que llega a cierto nivel, con cierto requisito, se convierte en otra mucho mejor (*Vampire Survivors*, *Megabonk*) | Nivel 10 más su especial (`EVOLUTION_WEAPON_LEVEL`). Ahí termina el arma |
| **Side objective** / **bounty** | Un encargo corto, con premio, que no es obligatorio | Las misiones, `scripts/mission/` |
| **Cooldown (CD)** | Lo que hay que esperar para volver a usar algo | Los ataques de los jefes |
| **Elite** / **mini-boss** | Un enemigo común en versión más grande y fuerte, con más premio y sin barra de jefe | El blindado, la bruja, el portador y el saltador (`ELITE_...`), y tres que solo existen así: carnicero, electricista y sepulturero (`solo_elite.gd`) |
| **Summoner** | Un enemigo que trae a otros en vez de pelear él: hay que ir a buscarlo | La bruja invocadora (`SUMMONER_...`) y la mayor (`GREAT_SUMMONER_...`) |
| **Backline** / **cover** | Los que pelean de atrás, tapados por los demás | Las brujas, `scripts/enemy/witch.gd` (`WITCH_...`) |
| **Separation** | Que los de un mismo tipo se aparten entre ellos para no quedar encimados | Las brujas (`WITCH_GAP`) |
| **Relic** / **artifact** | Una mejora única, rara, que cambia cómo se juega | Las reliquias: tarjetas doradas, 3 por jugador (`RELIC_...`, `relic_gear.gd`) |
| **Catch-up reward** | Un premio en el acto cuando ya no queda nada para elegir | Los premios de nivel: vida, nafta o furia (`PRIZE_...`) |
| **Wave timer** | La oleada siguiente llega aunque la anterior no haya terminado | `WAVE_TIME`, con un respiro de `WAVE_BREAK` |
| **Swarm** / **horde** | Muchísimos enemigos flojos a la vez | Las avalanchas desde la oleada 9 (`HORDE_...`) |
| **Stagger** / **punish window** | El rato en que el jefe queda agotado y conviene pegarle | En el Sereno, después de los generadores y del faro (`FINAL_STUN_TIME`, `FINAL_HOUSE_STUN`) |
| **Contagion** | Un efecto que pasa de un jugador a otro si se juntan | El parásito del Infectador (`INFECTOR_CONTAGION_...`) |
| **Stealth** / **reveal** | Un enemigo que se esconde, y queda expuesto si lo encuentran | La cacería del Acechador (`STALKER_HUNT_...`, `STALKER_CAUGHT_...`) |
| **Deployable** | Algo que un enemigo deja armado y se puede romper | Las torretas del Chatarrero (`SCRAPPER_TURRET_...`) |
| **Hook** / **pull** | Un ataque que te arrastra hasta el enemigo | El gancho del carnicero (`HOOK_...`) |
| **Burrow** | Un enemigo que se mete bajo tierra y sale en otro lado | El sepulturero (`DIG_...`) |
| **Frenzy** | Un momento en que los enemigos corren mucho más | Lo que deja la onda de la bruja (`BUFFER_FRENZY_...`) |
| **Variant** | Un enemigo común que a veces sale con otro color y otros números | El rabioso, el coloso y el tóxico (`VARIANT_...`) |
| **Random event** / **modifier** | Algo que cambia las reglas por un rato | Los eventos y la noche, `scripts/world/event_manager.gd` |
| **Pacing** / **visual clutter** | El ritmo de la partida: alternar momentos fuertes con respiros / demasiadas cosas juntas en pantalla, hasta que no se entiende | Un jefe, un evento o una misión por vez (`CALM_TIME`) |
| **Shuffle bag** | Sortear sin repetir: se saca de una bolsa, y se vuelve a llenar cuando queda vacía | Los eventos (`_pick` en `event_manager.gd`) |
| **Risk/reward** | Algo que ayuda y complica a la vez | Cada noche: los zombis pegan un poco más, y a cambio hay una ventaja al azar |
| **Armor** / **damage reduction** | Qué parte de cada golpe no entra. No es lo mismo que tener más vida | El blindaje de cada vehículo (`..._ARMOR`): con 25 %, un golpe de 20 saca 15. Se explica al elegir, `scripts/ui/vehicle_details.gd` |
| **Signature upgrade** | Una mejora que solo tiene un personaje | Las propias de cada vehículo (`OWN_SPECIALS`) |
| **Pity timer** | Asegurar algo raro después de un tiempo sin que salga | Las dos mejoras propias del vehículo y la especial de cada arma |
| **Waypoint** / **objective marker** | La marca que dice adónde ir | La flecha de las misiones, `scripts/ui/mission_panel.gd` |
| **Capture point** | Un lugar que se activa quedándose cerca un rato | Armar el surtidor o defender la zona de una misión |
| **Loadout** / **starting kit** | Con qué arranca cada personaje | Los cuatro vehículos, `scripts/entity/vehicle.gd` |
| **Telegraph** | Avisar un ataque antes de que pegue, para que se pueda esquivar | Los círculos y las franjas rojas del piso |
| **Input lockout** / **grace period** | Ignorar las teclas un momento, para que nadie elija algo sin querer | El menú del final (`EndMenu.WAIT` y `FADE`) |
| **Final wave** / **win condition** | La última oleada / lo que hay que hacer para ganar | La 25 (`FINAL_WAVE`): voltear al Sereno |
| **Final boss** | El jefe único con el que termina el juego | El Sereno, `scripts/enemy/night_guard.gd` (`FINAL_...`) |
| **Boss phases** | Las partes de una pelea: cambia lo que hace el jefe, y no se pueden saltear | Las cuatro del Sereno (`FINAL_PHASES`) |
| **Mechanic check** | Un momento en que esquivar no alcanza: hay que hacer algo | Chocar los generadores, y meterse en la luz cuando grita |
| **Shrinking zone** | El lugar para moverse se achica, y afuera se pierde vida | El alambrado de la última parte (`FINAL_ZONE_...`) |
| **Themed wave** | Una oleada donde abunda un tipo de enemigo | La de cada jefe trae más de los suyos (`BOSS_KIN_FACTOR`) |
| **Survivors-like** / **bullet heaven** | El género: armas automáticas, hordas y mejoras | |

La idea del conductor automático es la de *Exploring Gameplay With AI Agents* (Electronic Arts): correr muchas partidas simuladas muestra opciones inútiles o demasiado fuertes que con pocas partidas a mano no se ven. Lo de buscar valores contra un objetivo sale de *Metagame Autobalancing*, y lo de repetir las partidas para que no decida la suerte, de *Evolving Game Skill-Depth*.

Fuentes: [Metagame Autobalancing](https://arxiv.org/pdf/2006.04419v1.pdf), [Evolving Game Skill-Depth](https://arxiv.org/pdf/1703.06275), [Exploring Gameplay With AI Agents](https://arxiv.org/pdf/1811.06962), [Assessing Video Game Balance using Autonomous Agents](https://arxiv.org/abs/2304.08699v1), [Game balance](https://gamedesignskills.com/game-design/game-balance/), [Understanding balance in video games](https://gamedeveloper.com/design/understanding-balance-in-video-games).

## Personajes y licencias

| Término | Qué es | En La Combinada |
|---|---|---|
| **Pre-rendered sprites** | Dibujar en 3D antes y guardar las fotos, para que el juego solo muestre imágenes | Zombis, jefes y camioneta. Se ven en 3D y cuestan lo mismo que un dibujo |
| **8-directional sprites** | Un juego de cuadros por cada dirección en que mira el personaje | Cinco dibujadas; las otras tres son el reflejo |
| **Rigging** / **walk cycle** | Ponerle huesos a un modelo / los pasos que se repiten al caminar | `herramientas/blender/cuerpo.py`, seis cuadros por dirección |
| **Y-sorting** | Dibujar primero lo que está más arriba, para que lo de adelante tape a lo de atrás | Los zombis |
| **Telegraphing** | Avisar un ataque antes de que pegue | La franja roja de la embestida y los círculos de las bombas y el terremoto |
| **Decal** | Una marca que queda en el piso | Las grietas del terremoto y los charcos |
| **MIT** | Licencia de código: se puede hacer todo si se deja el aviso | El código. Es la misma que usa Godot |
| **CC BY** | Licencia de Creative Commons para arte: se puede hacer todo si se nombra al autor | Las imágenes. Creative Commons no recomienda usarla para código |
| **CC0** | Dominio público: no pide nada | Los sonidos y los modelos que se usaron de base |

Fuentes: [Complying with licenses, de Godot](https://docs.godotengine.org/en/4.6/about/complying_with_licenses.html), [preguntas frecuentes de Creative Commons](https://creativecommons.org/faq/), [licencia de Poly Haven](https://polyhaven.com/license), [Human Base Meshes](https://www.cgchannel.com/2023/06/download-blender-studios-free-human-base-meshes).

## Transiciones y movimiento

| Término | Qué es | En La Combinada |
|---|---|---|
| **Transition** | Lo que se ve al pasar de una pantalla a otra | Antes era un corte seco |
| **Fade in** / **fade out** | Aparecer o desaparecer de a poco | `scripts/ui/fade_in.gd`: pantallas, pausa y tarjetas, en 0,18 segundos |
| **Fade to black** / **curtain** | Oscurecer todo, cambiar lo de atrás y volver a aclarar | `scripts/ui/curtain.gd`, entre el menú y la partida |
| **Loading hitch** | Tirón al cargar algo | No desaparece, pero pasa con la pantalla en negro y no se ve |
| **Easing** | Que un movimiento no vaya siempre a la misma velocidad | Las tarjetas llegan rápido y frenan |
| **Ease-out** | Empieza rápido y termina despacio. Es la que mejor responde cuando el jugador apretó algo | La que usan las tarjetas |
| **Stagger** | Que varias cosas entren una detrás de otra y no todas juntas | Las tres tarjetas de mejora |
| **Slow motion** / **bullet time** | Cámara lenta | La explosión de la camioneta al perder |
| **Hit stop** / **freeze frame** | Frenar todo unas centésimas al pegar fuerte | No se usa: con cien zombis se frenaría a cada rato |
| **Tween** | La herramienta de Godot para animar un valor | No se usa: se sacó del motor web. Se hace con una cuenta en `_process` |
| **Crossfade** | Bajar una música mientras sube la otra | El volumen de la música sube y baja de a poco |

Las guías de diseño coinciden en los tiempos: entre 0,1 y 0,3 segundos. Material Design, de Google, usa unos 0,225 para lo que entra y 0,195 para lo que se va, y avisa que arriba de 0,4 se siente lento.

Fuentes: [Duration & easing](https://m1.material.io/motion/duration-easing.html) (Google), [Timing and easing](https://learn.microsoft.com/en-us/windows/uwp/design/motion/timing-and-easing) (Microsoft), [Choosing the right easing](https://web.dev/articles/choosing-the-right-easing).

## Rendimiento

| Término | Qué es | En La Combinada |
|---|---|---|
| **FPS** / **frame time** | Cuadros por segundo / cuánto tarda cada uno. A 60 FPS hay 16,6 ms por cuadro | `python herramientas/medir.py` |
| **Stutter** / **frame spike** | Tirón: un cuadro que tarda mucho más | La medición lo muestra como "peor" |
| **Draw call** | Cada pedido de dibujo a la placa de video | Unas 25 en el peor caso |
| **Atlas** / **sprite sheet** | Muchas imágenes en una sola, para dibujarlas juntas | `atlas.png`, `jefes.png`, `efectos.png`, `hud.png` |
| **Batching** | Juntar dibujos en un solo pedido | Godot lo hace solo si salen del mismo atlas |
| **MultiMesh** | Dibujar miles de copias con un solo pedido | Las partículas |
| **Object pool** | Reutilizar objetos en vez de crearlos y borrarlos | Partículas, nubes y charcos |
| **Spatial partition** | Repartir los objetos en casilleros para no comparar todos con todos | No hace falta con 140 zombis como máximo |
| **Shader compilation stutter** | Tirón la primera vez que se dibuja algo | Los efectos se preparan en el menú |
| **WebAssembly (wasm)** | El formato en que corre el motor dentro del navegador | `index.wasm.lzma` |
| **LZMA** | Compresión que ocupa un cuarto menos que la común (gzip) | El motor y los recursos; los abre `web/descarga.js` |
| **Build profile** | La lista de clases que se sacan al compilar el motor | `web/perfil.json` |
| **Single-threaded export** | La versión web sin hilos. Es la que anda en cualquier hosting | La que usamos |
| **DPR** (*device pixel ratio*) | Cuántos píxeles reales hay por cada píxel de la página | Tiene tope, para que una pantalla 4K no dibuje de más |
| **Low-end** | Computadoras y celulares modestos | Para eso se bajó la memoria: en una placa integrada, la de video sale de la misma RAM |
| **VRAM** | La memoria de la placa de video | Bajó a casi la cuarta parte |
| **Texture compression**, **S3TC / DXT** | Guardar las imágenes comprimidas también dentro de la placa. Un PNG se descomprime entero al cargarlo; esto no | Todas las grandes. Ocupan cuatro veces menos, con una pérdida que no se nota |
| **Fallback** | El plan B si algo no está | Si la placa no acepta S3TC, el motor descomprime las imágenes y el juego anda igual |
| **Depth buffer** | Memoria donde los juegos 3D anotan qué está adelante | Se sacó: en 2D no hace falta |
| **Render target** / **framebuffer** | La imagen donde se dibuja antes de mostrarla | Se dibuja directo en la pantalla, sin una copia en el medio |
| **WASM memory growth** | La memoria del motor en la web crece, pero nunca se achica | Arranca más chica y sube de a poco |
| **Shader warm-up** | Dibujar cada efecto una vez, escondido, para que el tirón no pase jugando | Se hace en el menú |
| **Squared distance** | Comparar distancias sin sacar la raíz cuadrada | Zombis, orbes y balas |
| **p99** | El 99 % de los cuadros tarda menos que eso. Muestra los tirones que el promedio esconde | `medir.py` |

Fuentes: [Using MultiMesh](https://docs.godotengine.org/en/4.8/tutorials/performance/using_multimesh.html), [Exporting for the Web](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html), [Optimizing a build for size](https://docs.godotengine.org/en/4.8/engine_details/development/compiling/optimizing_for_size.html), [Object Pool](https://gameprogrammingpatterns.com/object-pool.html) y [Spatial Partition](https://www.gameprogrammingpatterns.com/spatial-partition.html) (libro gratis), [Thousands of 2D enemies in plain GDScript](https://forum.godotengine.org/t/thousands-of-2d-enemies-in-plain-gdscript-flat-arrays-a-counting-sort-grid-and-multimesh/146378), [Importing images](https://docs.godotengine.org/en/4.8/tutorials/assets_pipeline/importing_images.html), [Reducing stutter from shader compilations](https://docs.godotengine.org/en/4.8/tutorials/performance/pipeline_compilations.html), [Compressed texture formats](https://developer.mozilla.org/en-US/docs/Web/API/WebGL_API/Compressed_texture_formats) (Mozilla).

## Jugar en equipo

| Término | Qué es | En La Combinada |
|---|---|---|
| **Static hosting** | Un hosting que solo entrega archivos y no puede correr programas | GitHub Pages. Por eso no puede haber un servidor del juego ahí |
| **Dedicated server** | Una computadora prendida siempre que decide la partida | No se usa: habría que pagarla y mantenerla |
| **Peer-to-peer (P2P)** | Las computadoras de los jugadores se hablan directo, sin nadie en el medio | Así se juega. Como contra, cada uno puede ver la dirección de internet (IP) de los demás |
| **WebRTC** / **data channel** | Lo que usan los navegadores para conectarse entre ellos (es lo de las videollamadas) / un canal para mandar datos | `web/red.js`. Dos canales: uno rápido que puede perder mensajes y otro que no pierde nada |
| **Host** / **authoritative** | El jugador cuya computadora decide lo que pasa | El anfitrión, `scripts/net/host_sync.gd`. Si se va, la partida se termina |
| **Signaling** | La presentación: dos navegadores no pueden conectarse sin pasarse antes unos datos por otro lado | Se dejan un mensaje cifrado en dos carteleras públicas y gratuitas (EMQX y HiveMQ). Con una alcanza |
| **MQTT** / **broker** | Un sistema de mensajes por temas / el servidor que los reparte | Lo que hablan esas carteleras. Son de prueba y sin garantía: solo se usan hasta que empieza la partida |
| **STUN** / **NAT** | El servicio que le dice a cada uno cuál es su dirección de internet / el router, que la esconde | Los de Google y Cloudflare |
| **TURN** | Un servidor que hace de puente cuando dos redes no dejan conectarse directo | No se usa: es pago. Sin él, a algunas personas no les va a conectar (pasa más con datos del celular o redes de oficina) |
| **Matchmaking** / **quick play** | Buscarle compañeros a quien quiere jugar | "Buscar partida": se suma a una sala abierta; si no hay, abre una y sigue mirando |
| **Lobby** / **room code** | La sala de espera / el código para entrar a una privada | `scripts/ui/lobby_screen.gd` |
| **Rematch** / **ready check** | Jugar otra con el mismo equipo / que todos confirmen antes de arrancar | El final de la partida, `scripts/ui/end_menu.gd`. Se puede cambiar de vehículo sin cortar la conexión |
| **Latency** / **ping** | Lo que tarda un mensaje en llegar / en ir y volver | Se mide una vez por segundo |
| **Emote** / **emote wheel** | Un gesto que ven los demás / el menú redondo para elegirlo | La tecla G, `scripts/ui/emote_wheel.gd` |
| **Rate limit** | Un tope para que nadie mande mensajes sin parar | Uno cada 0,4 segundos en la charla y los gestos |
| **Snapshot** / **tick rate** | Una foto de dónde está todo / cuántas se mandan por segundo | 15 por segundo, de 5 o 6 bytes por zombi |
| **Client-side prediction** | Mover lo propio en el acto, sin esperar la respuesta | La camioneta de cada uno. El anfitrión controla que no vaya más rápido de lo posible |
| **Dead reckoning** / **interpolation** | Suponer que lo demás sigue como venía / corregirlo de a poco | Los zombis de los invitados, `scripts/net/guest_sync.gd` |
| **Jitter** | Los mensajes no tardan todos lo mismo en llegar | `GameSync._lateness`: compara la hora de salida con la de llegada, y el que se demoró no hace saltar nada |
| **Difficulty scaling** | Que la dificultad suba con la cantidad de jugadores | Los valores `COOP_...`, y la arena, que crece (`scripts/world/arena.gd`) |
| **Revive** | Levantar a un compañero caído | Quedándose cerca cuatro segundos |

Fuentes: [carteleras públicas de EMQX](https://www.emqx.com/en/mqtt/public-mqtt5-broker) y [de HiveMQ](https://www.hivemq.com/mqtt/free-mqtt-broker/), [lista de otras](https://www.github.com/mqtt/mqtt.org/wiki/public_brokers), [qué es TURN](https://bloggeek.me/webrtcglossary/turn/) y [cuándo hace falta](https://www.metered.ca/blog/what-is-a-turn-server/).

## Cómo se prueba

| Término | Qué es | En La Combinada |
|---|---|---|
| **Unit test** | Prueba automática de una parte chica | `tests/`, con `python herramientas/probar.py` |
| **Regression** | Algo que andaba y se rompió con un cambio | Lo que buscan las pruebas y las fotos |
| **Benchmark** / **baseline** | Medir siempre lo mismo / la medición de partida, contra la que se compara | `medir.py --guardar antes` y `--contra antes` |
| **Profiling** | Medir qué parte tarda | `medir.py motor` |
| **Determinism** | Que con la misma semilla salga siempre la misma partida | Las simulaciones. Si se cambia algo solo por velocidad, tienen que dar idéntico |
| **Visual regression** / **screenshot diff** | Comparar fotos de antes y después | `fotos.py` |
| **Headless browser** | Un navegador sin ventana, que maneja un programa | Lo usa `medir.py`. Hay que pedirle que use la placa de verdad: si no, dibuja con el procesador |
| **Hook** | Una orden que corre sola cuando pasa algo | Las pruebas, cuando Claude termina de trabajar |

Fuentes: [Supercharge web AI testing](https://developer.chrome.com/blog/supercharge-web-ai-testing) (Chrome, sobre la placa en navegadores sin ventana).

## Para seguir buscando

- Ideas de juego: `survivors-like progression design`, `meta progression roguelite`, `synergy design`.
- Choque con los enemigos: `ramming damage design`, `knockback`, `impact force`.
- Más ambiente: `2D rain shader godot`, `fog of war`, `parallax`, `ambient occlusion 2D`.
- Sonido: `adaptive music`, `audio ducking`, `sound variation game audio`.
- Celulares: `virtual joystick godot`, `touch controls`.
