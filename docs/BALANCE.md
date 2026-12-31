# Balance: qué se cambió y por qué

Los números salen de `python herramientas/balance simular`, que hace jugar al juego de verdad a un conductor automático. Sirven para comparar versiones entre sí. No dicen hasta dónde llega una persona. Cómo funciona, con qué se ajustó y cómo leerlo está en [SIMULADOR.md](SIMULADOR.md). El conductor es nuevo desde el 29 de diciembre de 2026: las oleadas de las secciones anteriores a esa fecha no se comparan con las de ahora.

Con la misma semilla sale siempre la misma partida, golpe por golpe. Antes no: los sonidos le sacaban números al azar al juego según el reloj de la computadora, y ahora tienen su propio azar. Los valores de balance no cambiaron. Las optimizaciones del 28 de diciembre de 2026 se controlaron así: las mismas semillas, antes y después, dieron partidas idénticas.

## Partidas con ritmo y final distinto (31 de diciembre de 2026)

Fede jugó de a dos, él con el auto y un compañero con la moto. El auto, el combustible, los niveles y los mini jefes le gustaron: no se tocaron. Lo que cambió:

- **Las oleadas tienen tiempo:** de la 20 a la 25 se hacían eternas, porque la siguiente esperaba a que casi no quedaran zombis. Ahora viene a los 50 segundos como mucho (`WAVE_TIME`), o cuando quedan 8 (antes 4), y entre una y otra hay 5 segundos sin que entre nadie (`WAVE_BREAK`). Una oleada entera entra en 28 segundos, por grande que sea. Con un jefe vivo se lo espera.
- **Hordas:** desde la 5 los zombis entran en grupos por el mismo lado (`PACK_...`), y desde la 9 cada oleada trae además una avalancha de zombis flojos, de 26 y 4 más por oleada (`HORDE_...`). Dejan 4 de experiencia cada uno, para que no suban los niveles. Tope a la vez: 160 solo (antes 140) y 225 en equipo (antes 170).
- **En equipo llegan más cerca:** aparecen a 70 píxeles de la pantalla de alguno, y el que quedó lejos de todos vuelve a entrar por un lugar cercano (`COOP_ARRIVAL_GAP`, `COOP_RECALL_DISTANCE`).
- **Menos carteles:** los mini jefes, las brujas y la mañana ya no se anuncian. Entre eventos pasan 45 segundos (antes 25) y entre misiones 30 (antes 20). Se fue la cacería, que era puro cartel, y entraron dos: **camiones sin frenos** (cruzan por una franja marcada y pisan a todos) y **zona caliente** (adentro se dispara 60 % más rápido).
- **Chatarra para reparar:** una cada 12,5 a 20 segundos (antes 14 a 22).
- **Tres mini jefes nuevos:** el **carnicero** engancha, arrastra y baja la cuchilla; el **electricista** encierra con un cerco que siempre tiene un lado apagado; el **sepulturero** va por abajo de la tierra y sale con otros cinco. Nunca sale dos veces seguidas el mismo.
- **Cazador,** desde la 6: apunta 0,85 segundos con una línea roja y tira tres veces, de 3,5 cada tiro. No deja charcos, y nunca hay más de 4 vivos: en la primera prueba, sin ese tope y con tiros de 6, eran el 62 % de todo el daño recibido.
- **Brujas que se notan:** la común acelera 30 % y fortalece 25 % (antes 20 y 15), y cada 4 segundos larga una onda que cura el 16 % de la vida (a un mini jefe, un tercio) y pone frenéticos a los suyos. La invocadora abre tumbas 1,2 segundos antes de cada tanda, ahora cada 3 segundos (antes 2), y si cae sus crías se deshacen. A los de la mayor les entra el 40 % de cada golpe mientras ella vive. La maldición de la Bruja Mayor deja a la camioneta al 60 % de velocidad por 3 segundos. Al morir cualquiera, los suyos quedan 2 segundos a media velocidad.
- **Reliquias:** al que ya tenía todo solo le salían las comunes. Ahora Vida + se elige hasta 5 veces y Motor hasta 3, y se sacó la que daba mitad de cada una. En los niveles 24, 32 y 40 se elige una reliquia: son 11 (dos, solo en equipo), no se repiten y cada jugador se lleva 3. Su daño crece con las oleadas, y a los jefes les entra el 40 %. La excepción es Todo o nada: 50 % más de daño en las armas, también contra jefes, a cambio de media vida. Al que ya consiguió todo, subir de nivel le da un premio en el acto, sin frenar la partida.
- **Jefes de ronda, duros y distintos:** entre 20 y 25 % más de vida jugando solo, y cada compañero les suma una vez y media más (`COOP_ROUND_BOSS_HEALTH`; antes 0,8). El Aplastador abre grietas que queman y tira autos; el Acechador se esconde y caza al que está solo; el Infectador contagia un parásito y pone capullos; el Chatarrero arma torretas y junta con el imán lo que tiró. Todo desde su primera visita. En 16 partidas de a dos, las peleas pasaron de 22 a 44 segundos a 34 a 68. En la oleada 18 el Acechador ganó 3 de cada 10: es el primero para mirar si se siente injusto.
- **El Sereno, más difícil y más suyo:** 78000 de vida (antes 54000) y 10 % más por compañero, aparte de lo que ya sumaba. Descansa entre 25 y 35 % menos. Estrena ocho ataques: multas que se pagan en una cabina, semáforo (con el rojo no te muevas), autos por los carriles, un fogonazo del que hay que taparse, apariciones en la oscuridad, reflectores que persiguen a cada uno, un laberinto de barreras y el faro del final. Después del faro queda agotado 4 segundos: es el momento de pegarle. En cuatro peleas de prueba el conductor ganó siempre, en unos 2 minutos solo y de 3 a 4 de a dos. Para ajustarlo: `FINAL_BOSS_HEALTH`, `FINAL_RESTS`, los `FINAL_..._DAMAGE` y `ROUTINES` en `night_guard.gd`.

**Resultado:** Fede pidió probarlo jugando, sin simular. Solo se midió de pasada que las oleadas duran de 40 a 50 segundos, y 16 partidas de a dos con las brujas nuevas contra las viejas: oleada 16 contra 16,4, que con tan pocas es suerte. Lo primero para mirar es cuánto dura el Sereno, si se llega al nivel 40 y si las hordas pasan de divertidas a injustas (`HORDE_COUNT`, `HORDE_PER_WAVE`).

**Red y animaciones:** el balance no cambia. Los avisos de peligro salen en el mismo cuadro y se repiten para el que pierde mensajes. Al que no le da la conexión le van 9 fotos por segundo en vez de 15. Si se corta, se reconecta solo hasta 20 segundos.

## Más experiencia desde la 10, surtidores y Toma de aire (29 de diciembre de 2026)

Fede jugó con tres vehículos: llegó a la 18 con la camioneta y a la 21 o 22 con el auto. Sintió que desde la oleada 10 se subía poco de nivel.

- **Experiencia:** desde la oleada 10 cada una deja 16 % más que la anterior (`XP_LATE_GROWTH`), además de los saltos de cada cinco. Antes se pasaba de 3 niveles por oleada a 1 o 1,5; ahora son 2 o más. Los jefes se endurecen con parte de esos niveles (`BOSS_LEVEL_LATE`).
- **Surtidores:** llenan el tanque de cualquier vehículo (antes, 60 litros). En equipo hay siempre 3 (antes, 2 de a dos y de a tres).
- **Toma de aire:** 2 de vida por cada zombi que agarra el estampido (antes 0,6), hasta 16 por onda, y se ve en un número verde.

Medido con el experto solo, 24 partidas, con la experiencia creciendo 12 % (la primera prueba) y sin los cambios de armas ni del blindado: la camioneta pasó de 12,5 a 15,1 oleadas y el auto de 8,4 a 11,7. Con 16 %, la camioneta dio 16,1 y ganó el 46 %. **Con el tanque lleno en cada surtidor, la nafta pesa mucho menos:** la camioneta pasó de estar 7 % del tiempo sin combustible a 1 %. Que el surtidor tarde 20 segundos en vez de 10 en volver no lo cambió.

No se midió todo junto: Fede pidió publicarlo así. Las armas y el blindado también ayudan, así que lo más probable es que haya quedado más fácil. Lo primero para tocar es `XP_LATE_GROWTH` y `WAVE_BASE_ENEMIES`.

## Minas y sierras más fuertes (29 de diciembre de 2026)

Fede jugó partidas enteras y las sintió muy débiles. El banco de armas las veía casi normales porque solo probaba dar vueltas en el medio de la horda. Ahora `armas` mide también escapando y contra un jefe, y ahí apareció el problema: contra un jefe las minas sacaban un tercio de lo normal, y las sierras, dos tercios.

- **Minas, dónde caen:** antes caían en ronda alrededor del vehículo, hubiera zombis o no. Ahora van al camino del zombi más cercano, donde va a estar cuando la mina se arme: una derecho y las otras a 20 grados de cada lado (`MINE_THROW_SPREAD`). Siguen sin caer nunca debajo.
- **Minas, cuándo:** se arman en 0,25 segundos (antes 0,5), sale una cada 1,5 (antes 1,7), caen hasta a 210 píxeles (antes 170) y se tiran con un zombi a 250 (antes 220).
- **Minas, el daño se cuenta hasta el cuerpo y no hasta el centro.** El Sereno es tan grande que las hacía reventar sin recibir nada.
- **Minas, números:** el daño baja de 78 a 60, porque ahora pegan casi siempre. Clavos además multiplica el daño por 2,5 (`MINE_SPECIAL_DAMAGE`) y frena 3,5 segundos (antes 2).
- **Sierras:** daño 32 → 34, una cada 1,3 segundos (antes 1,6) y más anchas (26 → 34). Giran 0,3 segundos en la punta antes de volver, y vuelven a morder cada 0,25 al que siguen tocando: a un jefe le entran varias veces.
- **Sierra dentada:** 1,5 veces más grande (antes 1,35) y a la vuelta pega el triple (antes 1,5 veces). **Molino de carne:** el abanico se abre 60 grados (antes 28) y las de los costados pegan 0,75 (antes 0,6).

**Resultado** en el banco (100 = normal; recién conseguida / por la mitad / evolucionada). «Nota» es rodeado por la horda; las otras dos son la vida que saca:

| | Nota | Escapando | Contra un jefe |
|---|---:|---:|---:|
| Minas, antes | 111 / 83 / 90 | 92 / 83 / 110 | 40 / 32 / 41 |
| Minas, ahora | 126 / 112 / 112 | 134 / 125 / 120 | 44 / 77 / 94 |
| Sierras, antes | 111 / 94 / 86 | 105 / 108 / 92 | 63 / 70 / 71 |
| Sierras, ahora | 119 / 116 / 109 | 141 / 131 / 103 | 97 / 152 / 180 |

Antes, 4 veces cada una; ahora, 12. Un par de puntos de diferencia es suerte. Contra jefes la escopeta sigue primera (205 a 211), y las minas recién conseguidas siguen flojas.

Con 30 partidas de a dos (normal, vehículos mezclados) y las mismas semillas, la oleada promedio pasó de 16,4 a 19,0 (la diferencia está entre 0,2 y 5,1). Son pocas: que el juego quedó algo más fácil es una pista, y cuánto, no se sabe.

## El blindado se cura aplastando (29 de diciembre de 2026)

Fede probó los cuatro vehículos y el blindado le pareció el peor: todas sus mejoras empujan a chocar, pero no había forma de curarse. También pidió que el tanque dure 55 segundos.

- **Aplastar cura:** cada zombi que muere atropellado de frente le devuelve 3 de vida (`ARMORED_RAM_REPAIR`) y no llega a morderlo. Se ve un destello y un número verde.
- **Tiene un tope:** dos zombis juntos, y después uno cada 2,5 segundos (`ARMORED_RAM_REPAIR_BURST` y `_RATE`). Los que sobran mueren igual, pero muerden la mitad, como antes.
- **Atropellar mata:** su golpe es de 42 (antes 22, que es lo que sigue pegando el paragolpes en los demás vehículos). Mata de una al rápido y al explosivo en cualquier oleada, porque crece igual que la vida de ellos. Con la Topadora, a todos los livianos. Al lento, a los que tienen escudo y a los mini jefes no los mata de una, y muerden la mitad. A los jefes no les hace nada y pegan entero.
- **Trituradora en lugar de Acero doble:** cada aplastado cura 6. Acero doble era la única de las tres que no tenía que ver con chocar: solo frenaba un poco más y no se notaba al jugar.
- **Vida 165** (antes 180): con 180 el experto llegaba a 16,9. Sigue siendo el que más tiene.
- **Tanque:** 137,5 litros (antes 125), 55 segundos.

**Resultado**, 30 partidas con el experto solo: de 10,4 oleadas (8,8 a 12,5) a **15,7** (13,0 a 18,4). Gana el 23 %, antes el 7 %. La moto estaba en 14,8 y la camioneta en 12,1, medidas antes de los demás cambios del día.

El conductor aprendió a chocar: con el blindado va a buscar a los que puede aplastar de un golpe, más cuanto más golpeado está. Con los demás vehículos maneja igual que antes. Apunta mejor que una persona, así que el número exagera algo lo que se gana chocando. Parte de la mejora viene de eso y no se separó.

Lo que se probó y no quedó, 30 partidas cada una:

| Golpe | Cura | Tope | Vida | Oleada promedio |
|---:|---:|---|---:|---:|
| 60 | 3 | 9 por segundo | 180 | 23,5 |
| 60 | 1 | 3 por segundo | 180 | 19,6 |
| 56 | 2 | uno por segundo | 180 | 14,8 |
| 56 | 3 | dos juntos, uno cada 2,5 s | 180 | 18,7 |
| 42 | 3 | dos juntos, uno cada 2,5 s | 180 | 16,9 |

Con uno por segundo el número daba bien, pero meterse en un grupo salía a pérdida. Lo que más pesa es que el aplastado no muerda, más que cuánto cura. Si queda flojo, lo primero para tocar es `ARMORED_RAM_REPAIR_BURST`; si queda fuerte, `ARMORED_RAM_DAMAGE`. No se midió en equipo.

## Tanque y velocidad de cada vehículo (29 de diciembre de 2026)

Fede pidió que la moto no dure lo mismo que el auto con el tanque lleno, y que el auto y la camioneta vayan más lento: si no, nadie elegiría la moto.

| | Tanque lleno | Velocidad | Oleada promedio |
|---|---:|---:|---:|
| Camioneta | 44 s | 205 → 190 | 16,8 → 12,1 (9,1 a 15,4) |
| Auto | 40 s | 240 → 220 | 11,5 → 8,8 (6,9 a 11,2) |
| Moto | 40 → 30 s | 275 | 16,5 → 14,8 (12,0 a 17,9) |
| Blindado | 64 → 50 s | 172 → 170 | 12,8 → 10,5 (8,4 a 13,0) |

La moto lleva 45 litros (antes 55) y gasta 0,6 (antes 0,55); el blindado lleva 125 (antes 160). Lo medido es con el experto solo y 16 partidas por vehículo (antes, 30): es una pista. Los cuatro bajan, así que el juego quedó más difícil, y el auto sigue último. Si se siente demasiado, lo primero para tocar es `BOOM_DAMAGE` en el auto y `WAVE_BASE_ENEMIES` para todos.

## Después de la partida con el auto: cómo quedó todo junto (29 de diciembre de 2026)

Fede jugó una partida entera con el auto y una corta con el blindado. Las dos secciones que siguen (brujas y jefe final) son de la misma tanda; acá está el resto y la medición de todo junto.

- **Auto:** el Nitro dura 1 segundo (antes 1,6). El Derrape se fue: en su lugar está el Estampido, una onda hacia adelante cada 3 segundos que hace 90 de daño y corre a los zombis a los costados (`BOOM_...`). Sus mejoras son Doble escape (también para atrás, 40 % más de daño) y Toma de aire (combustible y vida por cada zombi que agarra).
- **Nafta:** se gastan 2,5 por segundo (antes 2,3). La camioneta anda 44 segundos con el tanque lleno y el auto 40.
- **Blindado:** sale con lanzallamas y la chapa frena 20 % (antes 25 %). Así solo, el experto hacía 5,5 oleadas, y ya eran 5,5 con el lanzagranadas: el vehículo es tan largo que la llama casi no pasaba de su trompa. Ahora la llama con la que sale llega 30 % más lejos (`ARMORED_WEAPON_REACH`), tiene 180 de vida (antes 150), va a 172 (antes 162) y dispara al ritmo normal (antes 8 % más lento). El paragolpes recibe la mitad del golpe, como decía el texto: recibía el 85 %. Topadora baja a 30 % (antes 45 %).
- **De a una cosa por vez:** mientras hay un jefe, un evento o una misión no empieza otra cosa, y después hay 8 segundos de respiro (`CALM_TIME`). Las esperas son al azar: 25 a 60 segundos entre eventos (antes 40 fijos) y 20 a 45 entre misiones (antes 25). No se repite un evento hasta que pasaron todos. Durante la estampida y la muralla no entra el resto de la oleada. Hay hasta 2 mini jefes a la vez (`ELITE_MAX_ALIVE`).

**Resultado**, 30 partidas por fila. La versión que jugó Fede se midió con 24 por vehículo, y el de a dos es el de la sección de la tanda anterior:

| | Versión que jugó Fede | Ahora | Gana ahora |
|---|---:|---:|---:|
| Camioneta, experto solo | 15,6 | 16,8 (14,0 a 19,4) | 30 % |
| Auto, experto solo | 12,9 | 11,5 (9,2 a 14,3) | 13 % |
| Moto, experto solo | sin medir | 16,5 (13,9 a 19,2) | 33 % |
| Blindado, experto solo | 5,5 | 12,8 (10,4 a 15,5) | 17 % |
| De a dos, normal, vehículos mezclados | 14,0 | 14,3 (12,2 a 16,5) | 13 % |

Salvo la del blindado, las diferencias entran en el azar. El auto quedó último: si se siente flojo, lo primero para tocar es `BOOM_DAMAGE` y `BOOM_WAIT`.

Los que llegan al Sereno ganan todos: 32 de 32, en 80 a 110 segundos solos y 160 de a dos. El conductor conoce todos los ataques y una persona no, así que se dejó así hasta que Fede lo juegue. Para hacerlo más bravo: `FINAL_BOSS_HEALTH` y los daños `FINAL_...`.

## Brujas repartidas, invocadora mayor y muralla (29 de diciembre de 2026)

Fede jugó una partida entera con el auto. Las brujas le encantaron, pero se quedaban todas juntas. La dificultad se midió con todo junto, en la sección de arriba.

- **Brujas repartidas:** cada una se aparta de las que tiene a menos de 420 píxeles (`WITCH_GAP`), y pelean entre 310 y 420 de la camioneta (antes, entre 380 y 500).
- **Nunca más de 5 vivas** (`WITCH_MAX_ALIVE`), contando comunes, invocadoras y mini jefes. Si toca una de más, sale un rápido; en lugar de una bruja mini jefe, sale otro mini jefe.
- **El hechizo dura más:** 4 segundos fuera del círculo (antes 3), y una décima más por oleada hasta 6. Si muere la bruja se sigue cortando en el acto.
- **Invocadora mayor:** desde la oleada 12, el 35 % de las invocadoras sale mayor, y nunca hay dos vivas (`GREAT_SUMMONER_...`). Tiene el triple de vida y deja 150 de experiencia (la común, 60). Cada 4 segundos trae dos zombis con escudo o escupidores, con un tope de 4 vivos, la mitad de la vida y el 60 % del golpe. Cada uno deja 3 de experiencia.
- **Estampida:** uno de cada diez es un escupidor, con el 40 % de la vida, y deja lo mismo que un rápido.
- **Muralla**, un evento nuevo desde la oleada 5: tres filas de 4 zombis con escudo (5 desde la 21), una cada 4 segundos (`EVENT_SHIELDS_...`). Tienen la mitad de la vida, pegan el 70 %, van 25 % más rápido para llegar mientras dura el evento, y dejan 20 de experiencia (el blindado normal, 42).

Lo único medido es cuánto se separan las brujas, con una horda de prueba y sin armas (promedio de cuatro sorteos; la primera columna es sin el castigo por estar cerca):

| Tres brujas, camioneta en movimiento | Sin separarse | Ahora |
|---|---:|---:|
| Distancia a la bruja más cercana, horda de un solo lado | 34 | 309 |
| Lo mismo, horda alrededor | 26 | 316 |
| Distancia a la camioneta, horda alrededor | 435 | 410 |

Con cinco brujas y toda la horda de un solo lado no entran todas atrás: a la mitad las tapan menos de dos zombis.

## Un jefe final único: el Sereno (29 de diciembre de 2026)

Fede sintió rara la oleada 25: venían los cuatro jefes de siempre en fila. Ahora es una sola pelea contra un jefe nuevo, con pocos zombis alrededor (`FINAL_...` en `game_config.gd`).

- **Cuatro partes**, al 75, 50 y 25 % de la vida. Un golpe enorme no las saltea: al cambiar se protege 1,8 segundos y larga 2 de chatarra.
- **Ataques**, siempre de a uno: linterna que barre (22), barrera que se cierra y deja un hueco (26), tres descargas por franjas (20 cada una), grito del apagón (32, salvo en un círculo de luz) y linterna doble.
- **Lo que hay que hacer:** en la segunda parte no recibe daño hasta que se chocan los generadores (3, y uno más por compañero). Después queda aturdido 5 segundos y recibe 50 % más.
- **Horda:** hasta 14 zombis comunes a la vez, sin mini jefes. Antes eran 140 y 4 mini jefes.
- **Vida:** 54.000, más lo que suma cada compañero y el nivel, igual que en los demás jefes.

Medido con `tests/simulacion.gd` arrancando directo en la oleada 25, con nivel 37, mejoras elegidas por el conductor y la vida llena. Son 12 peleas por casillero, así que es una pista y no más. Los segundos son la mitad de las peleas ganadas, sin contar los 3,5 que tarda en aparecer.

| Vehículo | Experto: gana, dura | Normal: gana, dura |
|---|---:|---:|
| Camioneta | 12 de 12, 94 s | 9 de 12, 101 s |
| Auto | 11 de 12, 117 s | 7 de 12, 115 s |
| Moto | 12 de 12, 109 s | 10 de 12, 109 s |
| Blindado | 11 de 12, 191 s | 9 de 12, 208 s |

En equipo, con expertos en camioneta y 6 peleas por casillero: 130 s de a dos, 161 de a tres y 180 de a cuatro. Ganaron todas.

La meta era 90 a 150 segundos: **el blindado y los equipos de tres o más se pasan.** El blindado se midió con el lanzagranadas. Con 48.000 de vida, la camioneta experta tardaba 82 segundos.

La partida entera se midió con todo junto: ver más arriba.

## Después de la partida de Fede: nafta, límite de mejoras, enjambre y arranque (29 de diciembre de 2026)

Fede jugó solo con la camioneta y llegó a la oleada 20. Contó que cargar nafta era casi opcional, que en las primeras diez oleadas no se podía perder, que el nivel subía demasiado rápido al principio y que pudo elegir más de tres mejoras del vehículo. Las dos secciones que siguen a esta son de la misma tanda y se midieron por separado; acá está cómo quedó todo junto.

- **Nafta:** se gastan 2,3 por segundo en vez de 1,6. Un tanque de la camioneta dura 48 segundos (antes 69). El auto y la moto gastan una parte menor (1,1 → 0,8 y 0,65 → 0,55) y duran 43; el blindado (1,25 → 1), 70. El surtidor carga 60 en vez de 45, y subir de nivel regala 2 en vez de 5. La noche que ahorra nafta deja el gasto en 60 % y no en 40 %.
- **Tres mejoras por vehículo de verdad:** era un error. Las propias no se contaban, así que entraban tres comunes más tres propias. Ahora son tres en total, sin contar la que viene de fábrica, y la tarjeta dice qué lugar ocupa.
- **Estampida:** un enjambre de cinco tandas en ocho segundos, cada una por un lado al azar, con 24 zombis más uno por oleada. Tienen el 40 % de la vida de un rápido. Deja 20 % más de experiencia, antes 60 %.
- **Menos nivel al principio:** el primer nivel pide 280 de experiencia (antes 110) y cada uno pide 1,17 veces el anterior (antes 1,22). El Aplastador deja 400 (antes 650) y el Acechador 550 (antes 700).
- **Más zombis al principio, y después más suave:** la primera oleada trae 17 (antes 14), y la vida de los zombis crece 5 % por oleada (antes 6 %). Los jefes que vuelven multiplican su vida por 1,6 (antes 1,8).
- **En equipo**, cada vehículo de más suma 60 % de zombis (antes 75 %) y 80 % de vida a los jefes (antes 100 %). Sin esto, con todo junto, de a dos se bajaba de 14,9 oleadas a 9,8 (44 partidas).
- **Mini jefes:** la vida quedó en 6 veces, los ataques cada 9 segundos y la experiencia en 8 veces. La sección de más abajo cuenta la primera versión: 7 veces, 7 segundos y 10 veces.

**Resultado, solo con la camioneta y el conductor experto**, el más parecido a Fede. 60 partidas contra la versión que él jugó:

| | Antes | Ahora |
|---|---|---|
| Oleada promedio | 22,0 (20,9 a 23,0) | 15,1 (13,3 a 16,9) |
| Siguen vivos después de la 5 | 100 % | 87 % |
| Siguen vivos después de la 10 | 93 % | 62 % |
| Siguen vivos después de la 20 | 63 % | 26 % |
| Ganan | 50 % | 15 % |
| Tiempo con menos de un quinto de tanque | 2 % | 11 % |
| Aplastador de la 5 | 18 s, le ganan siempre | 29 s, le gana el 90 % |
| Nivel al empezar la 6 / la 11 | 15 / 24 | 12 / 24 |

El conductor no sabe ir a buscar a las brujas, así que una persona debería llegar algo más lejos.

**De a dos**, conductor normal: 14,0 oleadas (12,0 a 16,1) con 30 partidas, contra 14,9 (13,5 a 16,3) con 44 de la versión anterior. Se midió antes de agrandar la estampida, y no se repitió después: Fede prefirió probarlo jugando. Los otros vehículos solos y el novato tampoco se midieron con todo junto.

Si resulta demasiado difícil, lo primero para tocar es `WAVE_BASE_ENEMIES`, `EVENT_STAMPEDE_COUNT` y `ELITE_HEALTH`.

## Los jefes se transforman en el último cuarto (29 de diciembre de 2026)

Fede pidió una tercera evolución de los jefes, con ataques nuevos: en los primeros niveles caían muy fácil. No se tocó la vida ni el daño que ya tenían.

- **Tercera fase:** con el 25 % de la vida (`BOSS_LAST_HEALTH`), en todas las visitas. Se queda quieto 1,5 segundos sin recibir daño, cambia de color, tamaño y nombre, y estrena un ataque que repite 4 segundos después de terminarlo.
- **Ningún golpe se saltea una fase**, tampoco la primera vez que viene. Antes eso valía recién desde la segunda, y solo para la furia. En la primera visita, enfurecerse sigue sin dar un momento sin daño.

| Jefe | Ataque nuevo | Daño | Cómo se esquiva |
|---|---|---|---|
| Aplastador desatado | Muestra un recorrido de 2700 píxeles y lo corre rebotando en los bordes | 22 cada pasada | Salir de la franja. Avisa 1,2 s |
| Acechador dividido | Cinco lo rodean y cruza uno solo; tres veces seguidas | 18 | El verdadero se delata en rojo 0,7 s antes |
| Infectador desbordado | Tres chorros de ácido giran 4 segundos a su alrededor | 13 cada toque | Girar con ellos o pasar por el hueco. Avisa 1,1 s |
| Chatarrero imantado | Arrastra 2,8 segundos mientras caen chapas, y revienta | 10 cada chapa, 22 el estallido | Salir del círculo: arrastra a 80 y el vehículo más lento anda a 162 |

Como referencia, la embestida del Aplastador pega 26 y el salto del Acechador, 22. Al vehículo que se queda quieto, un ataque entero no le saca más de tres cuartos de la vida (lo controla una prueba).

**Pasan de la tercera visita a la segunda**, porque la tercera solo se ve en la oleada final: las grietas del Aplastador, las sombras del Acechador y las esporas del Infectador, estas solo cuando está furioso. Las chapas nuevas del Chatarrero quedan en la tercera: son más vida, y eso no se quería tocar.

Medido con 40 partidas de a dos, vehículos mezclados y conductor normal, contra la versión anterior y con las mismas semillas:

| Oleada | Dura el jefe | Le ganan | Peleas antes / ahora |
|---|---|---|---|
| 5 | 30 → 34 s | 100 % → 100 % | 40 / 40 |
| 8 | 33 → 39 s | 95 % → 85 % | 39 / 40 |
| 10 | 49 → 64 s | 86 % → 73 % | 36 / 33 |
| 13 | 53 → 67 s | 83 % → 62 % | 24 / 24 |
| 15 | 31 → 37 s | 100 % → 85 % | 17 / 13 |
| 18 | 40 → 45 s | 93 % → 80 % | 14 / 10 |

Oleada promedio: 14,6 → 13,4. La diferencia es de −1,2, con un margen de −2,9 a +0,3: puede ser suerte. Desde la 20 hay diez peleas o menos y no se puede decir nada. Todos los jefes apuntan a más difíciles; el de la 5 sigue cayendo siempre.

Con el imán de 3,4 segundos y 190 de radio y los chorros de 5 segundos, lo primero que se probó, el Chatarrero duraba 74 segundos y le ganaba el 56 %. Se acortaron para que la pelea no se estirara.

## Brujas que se esconden, invocadora y mini jefes con ataque propio (29 de diciembre de 2026)

Fede pidió que el hechizo de la bruja se note más con las oleadas, una bruja nueva que invoque, que las dos peleen de lejos, y mini jefes que no pasen desapercibidos.

### Qué cambió

- **Bruja común:** desde la oleada 4 suma por oleada 0,8 puntos de velocidad, 0,8 de daño y 0,1 de curación, hasta el doble de lo que tenía (`BUFFER_..._GROWTH`, `BUFFER_GROWTH_MAX`). En la 25 son 37 % de velocidad, 30 % de daño y 4 % de vida por segundo; en la 4 siguen siendo 20 %, 15 % y 2 %. El círculo crece de 150 a 180.
- **Invocadora:** desde la oleada 7, y nunca más de dos vivas. Cada 2 segundos trae hasta 5 crías, con un tope de 10 vivas por invocadora (`SUMMONER_...`). Una cría tiene el 30 % de la vida y pega el 35 % de lo que pega un zombi rápido. Deja 1 de experiencia (el rápido, 12), no cuenta para las misiones y la oleada siguiente no la espera.
- **Cómo pelean las dos:** se quedan a entre 380 y 500 de la camioneta, con zombis en el medio y lejos de los bordes (`WITCH_...`). Van a 55 en vez de 45, y nunca a más de 78: el blindado sin nafta va a 81.
- **Mini jefes:** 7 veces la vida (antes 4,8). Embestida del blindado, tres bombas de ácido del portador, maldición de la bruja y tres saltos seguidos del saltador, cada 7 segundos (los saltos, cada vez que está cerca). Dejan 10 veces la experiencia (antes 6) y una chatarra. La bruja mini jefe cura una vez y media lo que cura la común, antes el doble, porque ahora la común cura más.

### Resultado

60 partidas por casillero, de a uno, con vehículos mezclados y las mismas semillas. El conductor esquiva lo que marcan los mini jefes, pero no sabe ir a buscar a una bruja.

| | Novato | Normal |
|---|---:|---:|
| Oleada promedio, antes | 5,9 | 10,9 |
| Oleada promedio, ahora | 5,2 | 9,8 |
| Diferencia, con 95 % de seguridad | −0,8 (−1,8 a 0,0) | −1,1 (−2,8 a +0,6) |
| Ganan la partida | 2 → 0 % | 8 → 0 % |

De a uno queda algo más difícil, dentro de lo que puede ser suerte. **De a dos se nota:** el conductor normal pasa de 15,7 a 13,4 oleadas (−2,2, entre −3,4 y −1,1), un poco por debajo de la meta de 15 ± 1,5 de `objetivos.json`, y gana 0 % en vez de 3 %. Si al jugarlo resulta demasiado, lo primero para aflojar es `ELITE_ATTACK_WAIT` y `ELITE_HEALTH`. Con el experto y de a tres o cuatro no se midió.

Lo que se probó y no quedó, con el conductor normal:

- La primera versión, con la maldición pegando el doble y en un círculo más grande, ataques cada 5 segundos y crías más duras (40 % de vida, 50 % de golpe): 8,7 de promedio. Sin los ataques subía 1,9 oleadas (0,6 a 3,3) y sin la invocadora 0,9 (−0,3 a +1,9): lo que más pesaba eran los ataques.
- Con ataques cada 6 segundos, golpes más suaves y crías al 40 %: 9,2, todavía 1,7 menos que antes (−3,3 a −0,2).

**Velocidad:** en `medir.py motor`, tres veces cada versión, mover a los zombis tarda 1,07 ms por cuadro y antes 0,98. Menos del 10 %: es ruido. No se midió en el navegador.

## Armas, vehículos y jefes medidos con el simulador nuevo (29 de diciembre de 2026)

Fede contó que dos personas con experiencia llegaron juntas solo a la oleada 10. Todo se midió con equipos de dos, vehículos mezclados y el conductor normal.

### Vehículos

| | Vida | Blindaje | Vida efectiva | Cadencia | Otros |
|---|---|---|---|---|---|
| Camioneta | 115 → 135 | 10 % | 150 | +15 % → +20 % | |
| Auto | 85 → 130 | 0 → 5 % | 137 | Normal | El derrape pega 35 → 60 |
| Moto | 72 → 120 | 0 | 120 | Normal → +15 % | |
| Blindado | 195 → 150 | 30 % → 25 % | 200 | Normal → −8 % | Velocidad 172 → 162. Atropellar pega 45 → 22 y deja pasar 50 % → 85 % del golpe |

Vida efectiva es lo que hay que pegarle para romperlo: vida / (1 − blindaje).

**En equipos de dos.** La primera columna es cuántas oleadas suma cada uno en equipos mezclados, contra el promedio. Las otras, hasta dónde llegan dos con el mismo vehículo, que es la prueba más sensible. Entre paréntesis, el margen de 95 %.

| | Aporte antes | Aporte ahora | Dos iguales, a mitad del ajuste | Dos iguales, ahora |
|---|---|---|---|---|
| Camioneta | −1,5 | +0,4 (−1,2 a +2,0) | 13,7 | 15,5 (14,2 a 16,9) |
| Auto | −1,7 | −1,3 (−2,4 a +0,1) | 11,0 | 13,5 (12,4 a 14,7) |
| Moto | −2,8 | +0,6 (−0,8 a +1,9) | 9,9 | 12,2 (10,6 a 13,9) |
| Blindado | +6,0 | +0,3 (−1,3 a +1,5) | 17,2 | 13,9 (12,3 a 15,5) |

Mezclados, ninguno se despega del error. Con dos iguales, entre el mejor y el peor hay 3,3 oleadas; a mitad del ajuste eran 7,3. Bajarle la vida no lo arreglaba sin quitarle la gracia. Lo que sirvió fue que pague con menos disparos y que la Topadora no lo haga intocable.

**Solo**, con 30 partidas de cada uno, y lo que los hace distintos:

| | Oleada promedio | Golpes por minuto | Combustible por minuto | Velocidad |
|---|---|---|---|---|
| Camioneta | 13,1 (10,8 a 15,4) | 133 | 64 | 189 |
| Auto | 8,8 (7,5 a 10,4) | 136 | 68 | 214 |
| Moto | 10,0 (8,1 a 12,5) | 120 | 39 | 221 |
| Blindado | 8,8 (6,9 a 11,1) | 170 | 90 | 153 |

Solo, la camioneta quedó algo adelante. Se eligió dejarlo así: se juega de a dos, y ahí está pareja.

**Cuánto pesa cada cosa.** Al blindado, jugando solo, se le sacó una por vez con las mismas semillas. Fue antes de cambiarle la cadencia, con 135 de vida:

| Qué se le cambió | Oleadas que pierde | Margen de 95 % | Partidas |
|---|---|---|---|
| Sin blindaje (25 % → 0) | 6,3 | 3,1 a 9,5 | 20 |
| Con menos vida (135 → 85) | 5,7 | 1,8 a 9,2 | 20 |
| Con el tanque de la moto (160 → 55) | 3,2 | 1,1 a 5,3 | hasta 60, con tope de tiempo |

Las tres pasan el margen de error.

### Armas

Nota de cada arma contra una horda, donde 100 es lo normal. Junta la vida que saca y los golpes que evita.

| | Recién conseguida | Por la mitad | Evolucionada |
|---|---|---|---|
| Pistola | 67 → 77 | 145 → 117 | 158 → 134 |
| Ametralladora | 83 → 91 | 80 → 98 | 105 → 108 |
| Granadas | 114 → 107 | 118 → 108 | 113 → 107 |
| Lanzallamas | 134 → 122 | 119 → 107 | 112 → 106 |
| Escopeta | 99 → 122 | 79 → 97 | 65 → 84 |
| Francotirador | 61 → 63 | 83 → 101 | 92 → 104 |
| Sierras | 109 → 110 | 94 → 95 | 89 → 84 |
| Minas | 129 → 105 | 90 → 81 | 93 → 89 |

Medido con la versión publicada, 12 veces cada una. La pistola evolucionada (134) sigue siendo la mejor, y la escopeta y las sierras evolucionadas (84), las más flojas; antes la distancia era de 158 a 65.

- **Pistola:** rebota una vez en lugar de dos, y evolucionada suma una bala en lugar de dos. Multi-Objetivo la hacía la mejor por lejos.
- **Ametralladora:** daño 12 → 15; evolucionada, 0,75 → 0,72 por bala.
- **Escopeta:** daño 22 → 32, alcance 160 → 200, empuje 16 → 24.
- **Francotirador:** daño 80 → 135, y tira cada 2,3 segundos en vez de 2,8.
- **Lanzallamas:** daño 10 → 8. **Granadas:** 75 → 66. **Sierras:** 33 → 32, y las de los costados pegan 0,35 → 0,6.
- **Minas:** daño 95 → 78, y puede haber 16 en el piso en vez de 9.

### Mejoras propias

Cada una puesta desde el inicio, contra la misma mejora apagada. Cuarenta partidas de cada lado, equipos de dos con el mismo vehículo. La meta era que todas sumen de 1 a 3 oleadas:

| Vehículo | Mejora | Suma | Margen de 95 % | Qué cambió |
|---|---|---|---|---|
| Camioneta | Taller a bordo | +1,6 | −0,1 a +3,3 | Repara 0,5 → 0,8 por segundo |
| | Torreta en la caja | −0,7 → +1,2 | −0,9 a +3,5 | Además del arma, todas disparan 20 % más rápido |
| | Cinta de munición | +1,1 | −0,3 a +2,6 | 20 % → 30 % más rápido |
| Auto | Nitro | +1,9 | +0,2 a +3,6 | |
| | Goma quemada | +2,6 | +1,4 a +3,9 | El derrape pega ×2 → ×1,8 |
| | Toma de aire | −0,8 → +1,0 | −0,8 a +2,7 | Además de combustible, devuelve vida |
| Moto | Esquive | +2,2 | +0,7 a +3,6 | |
| | Racha | −0,5 → +1,5 | −0,9 a +3,8 | Llega al máximo en 12 → 6 segundos, y da 30 % → 40 % |
| | Cadenas | +2,1 | +0,1 a +4,2 | |
| Blindado | Coraza explosiva | +2,1 | 0,0 a +4,3 | Daño 80 → 110 |
| | Topadora | +6,0 → +2,5 | +1,1 a +4,0 | Pega ×2,5 → ×1,8 y deja pasar 10 % → 45 % del golpe |
| | Acero doble | +0,3 → +3,0 | +1,9 a +4,3 | Frena 10 % → 15 % de cada golpe |

En cinco el margen todavía incluye el cero: son las que menos seguro es que ayuden.

### Eventos

Qué cambia si en toda la partida sale un solo tipo de evento, contra que no salga ninguno. Cuarenta partidas de cada uno, equipos de dos:

| Evento | Oleadas | Margen de 95 % |
|---|---|---|
| Furia | +0,6 | −1,1 a +2,2 |
| Todo acelerado | −2,5; con el cambio, −0,9 | −2,7 a +0,8 |
| Tormenta | −0,5 | −2,0 a +1,2 |
| Estampida | −0,1 | −1,7 a +1,4 |
| Suministros | +0,6 | −1,3 a +2,5 |
| Cacería | +1,1 | −0,6 a +2,8 |

Ninguno regala la partida ni la arruina. **Todo acelerado** era el único que se pasaba, para mal: los zombis ahora van 20 % más rápido en vez de 30 %, igual que los vehículos y las armas. Los demás se midieron justo antes del último ajuste de vehículos.

### Jefes

- **Infector (oleada 10):** vida 5500 → 4600. Ahí perdía el 42 % de los que llegaban, mucho más que en las oleadas vecinas.
- **Jefes que vuelven:** vida ×2 → ×1,8. En la 15 y la 20 pasaba lo mismo.

Con la versión publicada, 100 partidas de a dos con el conductor normal:

| Oleada | Siguen vivos al terminarla | Le ganan al jefe |
|---|---|---|
| 5 | 100 % | 100 % |
| 8 | 95 % | 96 % |
| 10 | 74 % | 83 % (antes 58 %) |
| 13 | 54 % | 81 % |
| 15 | 40 % | 92 % |
| 18 | 27 % | 81 % |
| 20 | 11 % | 56 % |
| 25 | 2 % | |

Se pierde de a poco y casi siempre contra un jefe; entre uno y otro hay respiro. La 20 es el escalón más alto que queda, y llega uno de cada cuatro.

### Resultado

Oleada promedio con vehículos mezclados. La versión que probó Fede daba 9,9.

| | Oleada promedio | Ganan |
|---|---|---|
| Normal, de a dos | 15,0 (14,1 a 15,9), con 100 partidas | 2 % |
| Normal, de a tres | 13,8 (12,3 a 15,3) | 0 % |
| Normal, de a cuatro | 13,5 (12,5 a 14,5) | 0 % |
| Novato, de a dos | 7,2 (6,1 a 8,4) | 0 % |
| Experto, de a dos | 20,0 (18,5 a 21,4) | 12 % |

Los últimos cuatro se midieron antes de retocar las mejoras propias, cuando de a dos daba 13,9. Ser más no lo hacía más fácil ni más difícil, y jugar mejor se nota mucho.

## Blindaje, tanques y tres mejoras propias por vehículo (29 de diciembre de 2026)

Lo que antes se llamaba blindaje en la pantalla ahora se llama vida. El blindaje es otra cosa: qué parte de cada golpe no entra.

| | Blindaje | Tanque | Segundos con el tanque lleno | Mejora propia nueva |
|---|---|---|---|---|
| Camioneta | 10 % | 100 → 110 | 63 → 69 | Ya tenía tres |
| Auto | 0 | 100 → 80 | 57 → 45 | Toma de aire: 1 de combustible por zombi barrido, hasta 6 por derrape |
| Moto | 0 | 100 → 55 | 96 → 53 | Cadenas: 22 de daño cada 0,35 segundos a los que pasa rozando |
| Blindado | 30 % | 100 → 160 | 50 → 80 | Acero doble: 15 % más de blindaje |

- **Minas:** caen entre 85 y 170 píxeles del vehículo, nunca debajo, y tardan 0,35 segundos en llegar.
- **Campo minado:** cada mina pega 0,6 de lo normal en vez de 0,5. Tirándolas lejos, la evolución mejoraba solo 1,24 veces, y el resto de las armas está entre 1,4 y 1,8.

Esos fueron los números de partida. Medidos, el blindado sumaba 6 oleadas a su equipo y la moto restaba casi 3, así que se corrigieron: ver la sección de arriba.

## Eventos con riesgo y recompensa (29 de diciembre de 2026)

Los eventos hacían la partida demasiado fácil: casi todos daban más de lo que sacaban.

| Evento | A favor | En contra |
|---|---|---|
| Furia | Las armas pegan 50 % → 35 % más | Los zombis pegan 50 % más, igual que antes |
| Todo acelerado | Vehículos y armas 30 % → 20 % más rápidos | Los zombis van 30 % → 20 % más rápido |
| Tormenta | Cada rayo les saca 150 → 80 a los zombis | Cada rayo le saca 14 → 16 al vehículo |
| Estampida | Experiencia x2 → x1,6 | Llegan 16 → 20 zombis, más 1,5 por oleada |
| Suministros | 3 de chatarra, igual que antes | Nuevo: la cuidan 8 zombis, más 0,8 por oleada |
| Cacería (nuevo, desde la oleada 5) | Si el mini jefe cae a tiempo deja 2 de chatarra, además de su experiencia | Si no, sigue vivo y va 20 % más rápido |

La primera medición está arriba, y es corta.

## Vehículos bien distintos (28 de diciembre de 2026)

Con los números más parejos los cuatro se sentían iguales. Fede pidió que se note más la diferencia, sin perder el equilibrio.

| | Blindaje | Velocidad | Gasto | Lo suyo desde el arranque |
|---|---|---|---|---|
| Camioneta | 120 → 115 | 208 → 205 | 1 | Nuevo: todas sus armas disparan 15 % más seguido |
| Auto | 85 | 214 → 240 | 1,1 | Sale con el Derrape, en lugar de Motor al límite |
| Moto | 96 → 72 | 232 → 275 | 0,7 → 0,65 | Imán, igual que antes |
| Blindado | 150 → 195 | 196 → 172 | 1,15 → 1,25 | Aplasta, igual que antes |

- **Derrape:** como ahora viene puesto, pega 35 en vez de 50 y llega a 110 en vez de 125.
- **Goma quemada:** mejora nueva, solo del auto. El derrape pega el doble y llega 40 % más lejos.

Oleada promedio del conductor normal, con 30 partidas por vehículo después del cambio. El margen es de más o menos 1,2 oleadas.

| | Antes | Ahora | Pasan la oleada 10 | Ganan |
|---|---|---|---|---|
| Camioneta | 15,5 | 16,9 | 80 % | 13 % |
| Auto | 14,8 | 14,8 | 63 % | 7 % |
| Moto | 16,6 | 13,3 | 53 % | 3 % |
| Blindado | 12,6 | 14,5 | 63 % | 7 % |

Entre el mejor y el peor hay 3,6 oleadas; antes, 4. La camioneta quedó algo arriba y la moto algo abajo. **Falta medir al novato y al experto con estos números:** la simulación se cortó antes. Con los números anteriores el experto llegaba a 12 con la camioneta, 13,2 con el auto, 15,4 con la moto y 10,8 con el blindado (24 partidas cada uno).

En la misma tanda se aceleraron los orbes, la bruja y los choques. Ocho partidas con las mismas semillas, antes y después de eso, salieron idénticas.

## Vehículos más parejos, y eventos y noches más suaves (28 de diciembre de 2026)

Fede encontró los cuatro vehículos poco balanceados, y los eventos y la noche demasiado bruscos.

### Eventos, noche y premios

- **Furia:** todos pegan 50 % más, antes 60 %.
- **Noche:** en contra, solo que los zombis pegan 10 % más; antes era una de tres desventajas, de hasta 30 o 35 %. A favor, más experiencia o menos gasto de nafta: ya no hay noches con más daño ni más cadencia. De noche y con Furia los zombis suman 60 %; antes se multiplicaba y era más del doble.
- **Premio de daño:** 50 % más, antes el doble.
- **Premio de escudo:** 6 segundos, antes 8.
- **Premio de ralentizar:** es el que decía "congela". Los zombis van a la mitad de velocidad 9 segundos, igual que antes; cambió el nombre.
- Los rayos de la tormenta pegan siempre lo mismo. Antes de noche pegaban más, por error.

### Vehículos

| | Blindaje | Velocidad | Gasto | Sus mejoras |
|---|---|---|---|---|
| Camioneta | 100 → 120 | 200 → 208 | 1 | Taller: repara 0,35 → 0,5 por segundo |
| Auto | 85 | 230 → 214 | 1,1 | Nitro: cada 7 → 9 segundos |
| Moto | 82 → 96 | 260 → 232 | 0,7 | Esquive: 30 → 25 %. Racha: 50 → 30 % |
| Blindado | 150 | 168 → 196 | 1,35 → 1,15 | Igual |

Oleada promedio, con 45 partidas por casillero antes y 36 después. El margen de cada una es de más o menos una oleada en el conductor normal y media en el novato. El "después" incluye también los cambios de eventos, noche y premios.

| | Novato | Normal | Novatos que pierden antes del primer jefe |
|---|---|---|---|
| Camioneta | 5,9 → 5,8 | 13,3 → 15,5 | 24 → 31 % |
| Auto | 6,6 → 5,7 | 16,8 → 14,8 | 7 → 17 % |
| Moto | 5,1 → 5,7 | 15,6 → 16,6 | 56 → 28 % |
| Blindado | 7,1 → 6,9 | 11,2 → 12,6 | 7 → 6 % |

Entre el mejor y el peor, el conductor normal pasó de 5,6 oleadas de diferencia a 4, y el novato de 2 a 1,2. Todavía queda la moto algo arriba y el blindado algo abajo con el conductor normal; con el novato es al revés. Con el experto no se midió después del cambio.

## Bruja que cura, mini jefes más fuertes y variantes (29 de diciembre de 2026)

- **Bruja:** a los heridos de su círculo les cura 2 % de la vida máxima por segundo (`BUFFER_HEAL`). Ni a ella misma ni a los jefes.
- **Mini jefes:** 4,8 veces la vida (antes 4) y 18 % más veloces (antes 15 %). Se les ve siempre la barra y tienen un aro en el piso. El blindado golpea alrededor al rompérsele el escudo (la mitad de su golpe), la bruja cura el doble, y el portador al morir y el saltador al caer dejan un charco de ácido.
- **Variantes:** el 15 % de los rápidos, lentos y explosivos sale distinto (`VARIANT_CHANCE`) y deja 30 % más de experiencia. Rabioso, desde la oleada 4: 15 % más veloz y con el 60 % de la vida; más veloz alcanzaría a las camionetas sin mejoras mucho antes de la 20. Tóxico, desde la 6: deja un charco al explotar. Coloso, desde la 7: 1,8 veces la vida y 35 % más grande.
- **Resultado:** con 40 partidas del conductor normal, mezclando vehículos, la oleada promedio cambió -0,1 (entre -1,4 y +1,1): no se nota la diferencia. Con el novato, +0,3 (entre -0,5 y +1,2): tampoco. Falta medirlo con el experto y en equipo.

## Jefes que cambian, mini jefes, eventos y un solo surtidor (28 de diciembre de 2026)

Fede encontró demasiados surtidores, premios repetidos, jefes fáciles en las rondas altas, un blindado que solo era una esponja y una bruja que no se entendía. Pidió eventos, noches con ventaja y desventaja, mejoras propias de cada vehículo y más experiencia cada cinco rondas.

### Qué cambió

- **Surtidores:** de tres a uno (uno más cada dos vehículos). Carga 45 en vez de 90, se rompe, y a los 10 segundos aparece otro, lejos.
- **Misiones:** el combustible es uno de ocho premios y da 15.
- **Eventos:** el primero a los 50 segundos, y después cada 40. Duran 20. En Furia todos pegan 60 % más.
- **Noche:** una ventaja y una desventaja al azar (`NIGHT_...`).
- **Armas:** la evolución pasa del nivel 6 al 10, y ahí termina el arma. Su especial aparece seguro desde el nivel 5.
- **Vehículos:** siempre hay una tarjeta del vehículo. Las especiales salen el 40 % de las veces, antes 15 %. Desde el nivel 4 y desde el 9 aparece seguro una mejora propia, hasta que se elige: son dos aseguradas.
- **Experiencia:** 25 % más desde la oleada 5, 50 % desde la 10, y así cada cinco. Con esto se llega a la oleada 10 en nivel 23 en vez de 21.
- **Blindado:** 80 de vida y 110 de escudo, que se endurece más rápido que la vida. De frente frena las balas; de costado y de atrás no.
- **Mini jefes:** desde la oleada 6, uno por oleada sin jefe y otro más cada seis. Tienen 4 veces la vida, pegan 50 % más y dejan 6 veces la experiencia.
- **Jefes:** la primera vez son los de siempre. En cada vuelta suman un ataque, 15 % más de vida además del doble que ya sumaban, y descansan menos. También tienen 4 % más de vida por cada nivel que el personaje esté por encima de 12 más la oleada.

- **Final:** la oleada 25 es la última. Trae 140 zombis, 4 mini jefes y los cuatro jefes de a uno, con todos sus ataques pero con el 45 % de la vida de su segunda visita. Cada jefe que cae repara medio blindaje y da 8 segundos de respiro.
- **Todo conseguido:** las tres tarjetas pasan a ser blindaje, velocidad, o la mitad de cada una.

### Cómo quedó

60 partidas por conductor, solo y en camioneta. Antes no había final: las partidas seguían, y las más largas llegaron a la oleada 30.

| | Novato | Normal | Experto |
|---|---:|---:|---:|
| Oleada promedio, antes | 5,9 | 14,5 | 14,9 |
| Oleada promedio, ahora | 5,8 | 13,7 | 12,5 |
| Pierden antes del primer jefe, antes | 20 % | 0 % | 0 % |
| Pierden antes del primer jefe, ahora | 25 % | 0 % | 2 % |
| Ganan la partida | 0 % | 10 % | 3 % |

| Conductor normal: segundos, y cuántas veces le gana | Antes | Ahora |
|---|---:|---:|
| Oleada 10, Infectador | 34 s, 90 % | 38 s, 86 % |
| Oleada 15, Aplastador II | 22 s, 83 % | 30 s, 91 % |
| Oleada 18, Acechador II | 19 s, 100 % | 31 s, 100 % |
| Oleada 20, Infectador II | 33 s, 85 % | 43 s, 53 % |
| Oleada 23, Chatarrero II | 43 s, 69 % | 76 s, 78 % (9 partidas) |

La oleada final se midió aparte, con 24 partidas por conductor que arrancaban ahí con 38 mejoras y el blindaje lleno: la ganan el 87 % de los normales y el 67 % de los expertos, en unos dos minutos. De las 8 partidas completas que llegaron, la ganaron las 8.

El experto llega menos lejos que antes, sobre todo porque el Infectador lo castiga. No se simuló en equipo ni con los otros vehículos.

Lo que se probó y no quedó:

- 60 % más de vida por vuelta en los jefes: al Chatarrero II el normal no le ganaba nunca. Con 30 % y el cerco de bombas del Infectador cada tres tandas, al Infectador II le ganaba el 36 a 40 %.
- La oleada final con 200 zombis y jefes al 60 %: la ganaba 1 de cada 4.

## Vehículos, surtidores, misiones y evoluciones (28 de diciembre de 2026)

Fede pidió vehículos para elegir, otro sistema de combustible, misiones, armas que evolucionan, zombis y jefes nuevos, y un mapa un poco más grande en equipo. La meta fue que la dificultad quedara donde estaba.

### Combustible

Ya no hay bidones. Hay surtidores que se arman quedándose cerca 2,5 segundos; entregan 90 de combustible y tardan 25 segundos en volver a llenarse. Son tres jugando solo, y uno más por compañero. Se gasta 1,6 por segundo en vez de 2,5. Con esto el conductor automático no se queda sin combustible casi nunca: 0 % del tiempo, contra 8 % de a dos y 15 % de a cuatro que daba antes.

### Vehículos

| | Blindaje | Velocidad | Gasto | Arma | Propio |
|---|---:|---:|---:|---|---|
| Camioneta | 100 | 200 | 1 | Pistola | Nada: es la pareja |
| Auto | 85 | 230 | × 1,1 | Ametralladora | Motor al límite |
| Moto | 82 | 260 | × 0,7 | Escopeta | Electroimán |
| Blindado | 150 | 168 | × 1,35 | Lanzagranadas | Paragolpes con púas |

Oleada promedio con cada uno, 45 partidas por conductor (60 la moto, 120 la camioneta):

| | Novato | Normal | Experto |
|---|---:|---:|---:|
| Camioneta | 5,7 | 14,0 | 14,8 |
| Auto | 5,7 | 15,6 | 14,6 |
| Moto | 4,0 | 11,6 | 12,8 |
| Blindado | 6,1 | 13,0 | 11,2 |

La moto es la difícil: el 57 % de los novatos pierde antes del primer jefe. Con 65 de blindaje, lo primero que se probó, era el 69 %, y el normal llegaba a la oleada 8,3.

### Zombis, jefes y armas

- Desde la oleada 3 aparece el saltador, y desde la 5 el blindado, que descuenta 8 a cada golpe hasta que se le rompe la coraza.
- Los jefes son cuatro: Aplastador (oleada 5), Acechador (8), Infectador (10) y Chatarrero (13). Cada uno vuelve diez oleadas después. En su oleada aparecen tres veces más de los suyos.
- Un arma con su especial y en nivel 6 puede evolucionar.

| Le ganan, solo y en camioneta | Novato | Normal | Experto |
|---|---:|---:|---:|
| Oleada 5, Aplastador | 27 % | 72 % | 87 % |
| Oleada 8, Acechador | 80 % | 92 % | 88 % |
| Oleada 10, Infectador | 46 % | 84 % | 69 % |
| Oleada 13, Chatarrero | – | 73 % | 84 % |

Lo que se probó y no quedó:

- El Chatarrero con 7000 de vida y chatarra de 13 de daño: solo le ganaba el 20 a 33 %. Quedó en 4200 y 8.
- El Lanzasierras y las Minas con el daño inicial llegaban a la oleada 9 a 10, contra 14 de la Ametralladora. Se subieron a 33 y 95.

### En equipo

| | 1 | 2 | 3 | 4 |
|---|---:|---:|---:|---:|
| Arena | 1792 × 1008 | 2584 × 1416 | 2584 × 1824 | 3376 × 1824 |

| Conductor normal | Antes | Ahora |
|---|---:|---:|
| Dos: oleada promedio | 20,7 | 21,0 |
| Cuatro: oleada promedio | 18,2 | 19,9 |

Son 24 partidas de a dos y 7 de a cuatro. Las otras 5 de a cuatro se cortaron por tiempo, así que ese número es una pista y nada más.

## Menos difícil, y en equipo (28 de diciembre de 2026)

Fede encontró el juego demasiado difícil, y pidió poder jugar en equipo con una dificultad pensada para eso.

### Jugando solo

Lo que mataba no era la cantidad de zombis sino cuánto pega cada uno: al novato, más de la mitad del blindaje se lo sacaba el zombi rápido, y al normal, el Aplastador. La cantidad de zombis quedó igual.

| | Antes | Ahora |
|---|---:|---:|
| Golpe del zombi rápido / lento | 10 / 21 | 6,5 / 14 |
| Escupitajo / charco por segundo | 15 / 11 | 11 / 8 |
| Daño que suman los zombis en cada oleada | 4 % | 3 % |
| Aparece chatarra cada | 20 a 32 s | 14 a 22 s |
| Blindaje que repara | 20 | 25 |
| Aplastador: vida | 2300 | 1600 |
| Aplastador: tocarlo / terremoto / embestida | 25 / 30 / 38 | 18 / 20 / 26 |
| Infectador: vida | 7500 | 5500 |
| Infectador: nube / poza / explosión al morir | 4 / 5 / 45 | 3 / 4 / 30 |
| Cada vez que vuelve un jefe: vida / daño | × 2,2 / × 1,35 | × 2 / × 1,25 |

Antes, 120 partidas por conductor; ahora, 200:

| | Novato | Normal | Experto |
|---|---:|---:|---:|
| Oleada promedio | 3,8 → 5,2 | 8,8 → 16,7 | 8,3 → 13,5 |
| Pierden antes del primer jefe | 59 % → 20 % | 2 % → 0 % | 2 % → 1 % |
| Le ganan al primer jefe | 0 % → 23 % | 50 % → 78 % | 51 % → 76 % |
| Le ganan al segundo | – → 42 % | 72 % → 80 % | 33 % → 61 % |

Los porcentajes de cada jefe son sobre los que llegaron a pelearlo. Si ahora queda fácil, lo primero para subir es `FAST_ZOMBIE_DAMAGE`.

### En equipo

Todo está en la sección "En equipo" de `game_config.gd`, y el tamaño de la arena en `scripts/world/arena.gd`. Después la arena se agrandó otra vez: los tamaños de ahora están arriba.

| | 1 | 2 | 3 | 4 |
|---|---:|---:|---:|---:|
| Arena | 1792 × 1008 | 1792 × 1416 | 2584 × 1416 | 2584 × 1824 |
| Superficie, comparada con la de uno | | × 1,4 | × 2 | × 2,6 |
| Zombis por oleada, y experiencia para subir de nivel | | × 1,75 | × 2,5 | × 3,25 |
| Vida que suman los zombis en cada oleada, de más | | 3 % | 6 % | 9 % |
| Vida de los jefes | | × 2 | × 3 | × 4 |
| Zombis a la vez, como máximo | 140 | 170 | 170 | 170 |

- **La experiencia es de todos.** Lo que junta uno suma para el equipo entero, y suben de nivel juntos. Como hay más zombis, cada nivel pide más en la misma proporción: se sube al mismo ritmo que jugando solo.
- Con más camionetas hay más surtidores y aparece más chatarra.
- A una caída se la levanta quedándose cerca 4 segundos, y vuelve con el 40 % del blindaje.

Partidas de hasta 12 minutos, 24 por conductor con dos camionetas y 12 con tres y con cuatro. Son pocas: sirven para ver que no haya nada roto, no para diferencias chicas.

| Le ganan al jefe 1 / al jefe 2 | Novato | Normal | Experto |
|---|---:|---:|---:|
| Solo | 23 % / 42 % | 78 % / 80 % | 76 % / 61 % |
| Dos | 62 % / 46 % | 100 % / 96 % | 92 % / 73 % |
| Tres | 91 % / 70 % | 100 % / 100 % | 100 % / 92 % |
| Cuatro | 83 % / 80 % | 100 % / 100 % | 100 % / 83 % |

**En equipo sigue siendo más fácil que solo**, sobre todo para el novato, porque los compañeros se levantan entre ellos. Los conductores automáticos van siempre a ayudar; las personas no tanto. Para endurecerlo, `COOP_WAVE_HEALTH` (los zombis de las últimas oleadas) o `COOP_ENEMIES` (cuántos vienen).

Lo que se probó y no quedó:

- El 60 % más de zombis por compañero, en la arena de siempre: dos camionetas normales llegaban en promedio a la oleada 29.
- El doble de zombis por compañero, con cuatro novatos: la mitad perdía antes del primer jefe, tapada por la primera oleada.

## Primero las armas (28 de diciembre de 2026)

Fede pidió que las especiales de la camioneta (paragolpes, electroimán, escape en llamas y las demás) no salgan tan seguido, que las armas tengan prioridad siempre y que entren tres en vez de cuatro.

- Al menos dos de las tres tarjetas son de armas, y una es un arma nueva o la especial de un arma mientras quede alguna.
- Una especial de la camioneta aparece en 15 de cada 100 niveles (`VEHICLE_SPECIAL_CHANCE`). Antes salía en la mayoría.
- `MAX_VEHICLE_SPECIALS`: 4 → 3.

Cien partidas por conductor, con las mismas semillas:

| | Novato | Normal | Experto |
|---|---:|---:|---:|
| Oleada promedio | 4,1 → 4,0 | 9,9 → 8,2 | 9,1 → 8,1 |
| Le ganan al primer jefe | 0 % → 2 % | 61 % → 43 % | 71 % → 47 % |
| Pierden antes del primer jefe | 45 % → 59 % | 4 % → 2 % | 1 % → 2 % |

**El juego quedó más difícil**, porque esas mejoras también lastimaban y protegían. Con 25 de cada 100 da casi lo mismo (8,4 oleadas y 49 %), dentro de lo que cambia por suerte.

Para compensar, Fede pidió bajar un poco al primer jefe: `BRUISER_BOSS_HEALTH`, 2600 → 2300. Cien partidas del conductor normal:

| Vida del jefe | 2600 | **2300** | 2000 |
|---|---:|---:|---:|
| Le ganan al primer jefe | 43 % | **48 %** | 50 % |
| Segundos que dura | 47 | **43** | 40 |
| Oleada promedio | 8,2 | **8,6** | 8,9 |

Recupera solo una parte de lo perdido. Bajarle más vida casi no ayuda: si sigue difícil, lo próximo para probar es cuánto pega, no cuánto aguanta.

## Segunda versión, después de que Fede la probara

Fede jugó y encontró que los zombis lastimaban poco, la pistola era débil, sobraba chatarra, faltaban zombis, el mapa era enorme, las mejoras se parecían entre sí y los jefes caían enseguida. El simulador le dio la razón: con aquellos valores, el conductor experto llega en promedio a la oleada 27 y les gana a los dos primeros jefes en todas las partidas.

### Qué cambió

| | Antes | Ahora |
|---|---:|---:|
| Mapa | 2560 × 1440 | 1792 × 1008 (la mitad de superficie) |
| Zombis en la oleada 1 / 5 / 10 | 8 / 24 / 44 | 14 / 54 / 104 |
| Aparece uno cada | 0,4 s | 0,26 s |
| Zombis a la vez, como máximo | 100 | 140 |
| Golpe del zombi rápido / lento | 6 / 12 | 10 / 21 |
| Explosión del explosivo | 25 | 40 |
| Daño de la pistola por segundo | 28 | 63 |
| Chatarra: aparece cada | 4 a 9 s | 20 a 32 s |
| Chatarra en el mapa, como máximo | 5 | 2 |
| Vida del Aplastador | 700 | 2600 |
| Vida del Infectador | 650 | 7500 |

Un zombi pegado ahora golpea cada 0,6 segundos y no cada 0,35. Es a propósito: cada golpe duele casi el doble, pero quedar rodeado un instante no termina la partida.

Los zombis aparecen por el borde del mapa y siempre fuera de la pantalla, y cada uno llega por su lado preferido en vez de hacer fila. La oleada siguiente arranca cuando quedan cuatro o menos: ya no hay que salir a buscar al último.

### Los jefes

- Vuelven cada diez oleadas (el Aplastador en la 5, la 15, la 25; el Infectador en la 10, la 20, la 30), con 2,2 veces más vida y 35 % más daño cada vez.
- A la mitad de la vida **se enfurecen**: caminan más rápido y llaman ocho zombis.
- El Aplastador marca en el piso por dónde va a embestir y apunta hasta un instante antes de salir. Furioso, encadena tres embestidas. Si choca contra el borde, queda atontado.
- El Infectador tira bombas desde lejos, con un círculo que avisa dónde caen. Furioso, tira tres juntas y pide ayuda cada 10 segundos.

Los segundos de la tabla de abajo son de conductores que esquivan. En una prueba en el navegador con la camioneta invencible, en nivel 20 y pegada al Infectador, el jefe duró unos 20 segundos. Alguien que juegue muy de cerca lo va a sentir más corto; si pasa, subir `INFECTOR_BOSS_HEALTH`.

### Mejoras especiales

Hay 13, cada una sale una sola vez y cambia la forma de jugar: 7 para la camioneta y una por arma, desde el nivel 2 de esa arma. Cuándo salen se cambió después: ver «Primero las armas».

### Resultado

Con 100 partidas por conductor:

| | Novato | Normal | Experto |
|---|---:|---:|---:|
| Oleada promedio | 4,2 | 9,4 | 8,9 |
| Le gana al primer Aplastador | 5 % | 59 % | 63 % |
| Le gana al primer Infectador | – | 60 % | 24 % |
| Segundos que tarda el primer Aplastador | 36 | 48 | 55 |
| Segundos que tarda el primer Infectador | – | 52 | 50 |

Con los valores de antes (40 partidas), esas peleas duraban 35 y 22 segundos, y el conductor las ganaba todas. Esa comparación usa los números viejos en el juego nuevo, que ya tiene los ataques y las mejoras especiales; no es la versión exacta que probó Fede.

- **Armas.** Empezando con cualquiera de las cinco se llega en promedio a entre la 8 y la 10. El francotirador, que antes estaba arriba y con las hordas nuevas quedaba abajo, dispara cada 2,8 segundos en vez de cada 4.
- **Combustible.** Con el mapa a la mitad sobraba, así que hay menos bidones y subir de nivel carga menos. Aun así falta poco: el conductor anda con menos de 20 % el 3 % del tiempo.
- **Ácido.** Es la segunda causa de daño. Si molesta, bajar `SPITTER_ZOMBIE_SPAWN_CHANCE`.
- **El experto no saca mucha ventaja** sobre el normal, y contra el Infectador le va peor. No está claro por qué, así que esa diferencia dice más del conductor que del juego.

**Si resulta demasiado difícil**, lo primero para tocar es `WAVE_ENEMY_INCREMENT` (zombis de más por oleada) y después `FAST_ZOMBIE_DAMAGE`, que es lo que más blindaje saca.

---

Lo que sigue es de la primera versión. Las razones siguen valiendo; los números, no.

## Combustible

**Problema.** Aparecía 2,8 veces lo que se gastaba. El tanque se podía ignorar toda la partida.

**Cambio.** Menos bidones, pero cada uno rinde más, y la camioneta gasta un poco más.

| | Antes | Ahora |
|---|---:|---:|
| Gasto por segundo de manejo | 2 | 2,5 |
| Un bidón cada | 3 a 6 s | 8 a 14 s |
| Bidones en el mapa, como máximo | 8 | 4 |
| Lo que carga un bidón | 25 | 35 |
| Tiempo con menos de 20 % de nafta | 4 % | 9 % |
| Tiempo sin nada | 1 % | 4 % |

Ahora cada tanto hay que desviarse a buscar un bidón, y la dificultad general no cambió. Se probaron otras tres combinaciones. Subir solo el gasto a 3 dejaba la camioneta seca entre el 7 y el 9 % del tiempo: demasiado, porque sin nafta va a la mitad de la velocidad y la partida suele terminar ahí.

## Armas

En cada partida simulada el conductor recibe un arma distinta como primera mejora. Oleada promedio a la que llegó con cada una:

| Arma | Antes | Ahora | Qué se tocó |
|---|---:|---:|---|
| Ametralladora | 14,7 | 16,0 | Daño 6 → 8, alcance 220 → 240 |
| Escopeta | 14,2 | 14,9 | Nada |
| Lanzagranadas | 14,3 | 15,6 | Daño 65 → 75, radio 75 → 90 |
| Lanzallamas | 15,1 | 14,7 | Daño 12 → 10: pegaba 2,6 veces lo normal |
| Francotirador | 17,1 | 18,3 | Nada: ver abajo |

"Antes" son 250 partidas con el combustible nuevo; "ahora", 300. Son 50 o 60 por arma, así que una diferencia de menos de dos oleadas puede ser suerte.

**El francotirador** queda arriba en todas las pruebas, incluso bajándole el daño de 80 a 60 o el alcance de 450 a 400. En parte es por cómo maneja el conductor automático: se mantiene lejos, donde las demás armas llegan poco. Por eso no se tocó. Si jugando se siente obligatorio, lo primero para probar es `SNIPER_FIRE_DELAY`.

## Oleadas

La velocidad de los zombis crecía 1,5 % por oleada, y desde la 21 los rápidos alcanzaban a una camioneta sin mejoras: no había forma de escapar. Con 1 %, eso recién pasa en la 30.

Resultado general, con 300 partidas: oleada promedio 15,9, unos 12 minutos, y un 7 % termina en la oleada 6 o antes.

## ¿Vale la pena atropellar zombis?

**Entonces** chocar solo lastimaba a la camioneta. Al conductor que se tiraba encima de los zombis le iba muy mal: 8,5 oleadas contra 14,6 del que esquivaba.

Se probó que embestir de frente también lastimara al zombi (60 partidas por fila):

| Prueba | Esquiva | Se tira encima |
|---|---:|---:|
| Como está | 14,6 | 8,5 |
| Embestir hace 25 de daño y la camioneta recibe la mitad | 15,1 | 13,9 |
| Hace 40, recibe la mitad y gasta nafta | 15,0 | 12,1 |

**Sí, vale la pena**, con la primera variante. Embestir pasa a ser una forma de jugar posible sin convertirse en la mejor, y no cambia nada para el que esquiva. Además es una camioneta: atropellar es lo primero que cualquiera intenta. La que gasta nafta no conviene, porque castiga dos veces.

**Al final entró como mejora especial**, el paragolpes con púas: 45 de daño, que crece con las oleadas, y la camioneta recibe la mitad del golpe.

Lo que se le pidió antes de hacerla. Lo único que no quedó es que el daño crezca con la velocidad: es fijo.

- Cuenta solo de frente y en movimiento.
- Los jefes no se atropellan.
- El explosivo explota igual.
- Se nota: golpe seco, sacudida corta y el zombi sale despedido (*knockback*).
- Abre lugar a una mejora nueva, por ejemplo un paragolpes reforzado.
