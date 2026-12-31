class_name GameConfig
## Valores de balance del juego. Se cambian acá y valen para todo el proyecto.
##
## Para ver y probar cambios: python herramientas/balance   (o doble clic en Abrir balance.cmd)

# ---------- JUGADOR

## Salud máxima del jugador
const PLAYER_MAX_HEALTH := 135.0
## Salud inicial del jugador
const PLAYER_INITIAL_HEALTH := 135.0
## Combustible máximo del jugador (el tanque de la camioneta)
const PLAYER_MAX_FUEL := 110.0
## Combustible inicial del jugador
const PLAYER_INITIAL_FUEL := 110.0
## Consumo de combustible por segundo mientras se mueve
const FUEL_CONSUMPTION_RATE := 2.5
## Velocidad que se pierde sin combustible (0.5 = queda la mitad)
const NO_FUEL_SPEED_PENALTY := 0.5
## Velocidad del jugador en píxeles por segundo
const PLAYER_SPEED := 190.0
## Tamaño del jugador en píxeles (el dibujo mide 4,5 veces esto)
const PLAYER_SIZE := 32
## Ancho del jugador en píxeles (camioneta)
const PLAYER_WIDTH := 70
## Alto del jugador en píxeles (camioneta)
const PLAYER_HEIGHT := 145

# ---------- VEHÍCULOS

## Cuánto más seguido disparan todas las armas de la camioneta (1.15 = 15 % más)
const PICKUP_FIRE_RATE := 1.2
## Qué parte de cada golpe frena la chapa de la camioneta (0.1 = 10 %)
const PICKUP_ARMOR := 0.10
## Vida del auto
const CAR_HEALTH := 130.0
## Qué parte de cada golpe frena la chapa del auto
const CAR_ARMOR := 0.05
## Tanque del auto
const CAR_FUEL := 80.0
## Velocidad del auto
const CAR_SPEED := 220.0
## Combustible que gasta el auto, comparado con la camioneta
const CAR_CONSUMPTION := 0.8
## Ancho del auto en píxeles
const CAR_WIDTH := 52
## Largo del auto en píxeles
const CAR_HEIGHT := 114
## Vida de la moto
const MOTORCYCLE_HEALTH := 120.0
## Qué parte de cada golpe frena la chapa de la moto
const MOTORCYCLE_ARMOR := 0.0
## Cuánto más seguido disparan las armas de la moto (1.15 = 15 % más)
const MOTORCYCLE_FIRE_RATE := 1.15
## Tanque de la moto
const MOTORCYCLE_FUEL := 45.0
## Velocidad de la moto
const MOTORCYCLE_SPEED := 275.0
## Combustible que gasta la moto, comparado con la camioneta
const MOTORCYCLE_CONSUMPTION := 0.6
## Ancho de la moto en píxeles
const MOTORCYCLE_WIDTH := 42
## Largo de la moto en píxeles
const MOTORCYCLE_HEIGHT := 92
## Vida del blindado
const ARMORED_HEALTH := 165.0
## Qué parte de cada golpe frena la chapa del blindado (0.2 = 20 %)
const ARMORED_ARMOR := 0.20
## Cuánto más lejos llega el arma con la que sale el blindado (1.3 = 30 % más): es tan largo que la llama común casi no pasa de su trompa
const ARMORED_WEAPON_REACH := 1.3
## Blindado: daño al atropellar de frente, en vez de BUMPER_DAMAGE (crece con las oleadas). Mata de un golpe al rápido y al explosivo, y con la Topadora a todos los livianos
const ARMORED_RAM_DAMAGE := 42.0
## Blindado: vida que recupera con cada zombi que muere atropellado
const ARMORED_RAM_REPAIR := 3.0
## Blindado: lo más que recupera así por segundo, si aplasta sin parar. Pasado el tope, los aplastados también lo muerden
const ARMORED_RAM_REPAIR_RATE := 1.2
## Blindado: a cuántos puede aplastar juntos antes de llegar a ese tope
const ARMORED_RAM_REPAIR_BURST := 2
## Tanque del blindado
const ARMORED_FUEL := 137.5
## Velocidad del blindado
const ARMORED_SPEED := 170.0
## Combustible que gasta el blindado, comparado con la camioneta
const ARMORED_CONSUMPTION := 1.0
## Ancho del blindado en píxeles
const ARMORED_WIDTH := 74
## Largo del blindado en píxeles
const ARMORED_HEIGHT := 142

# ---------- SURTIDORES

## Cuántos surtidores hay a la vez jugando solo
const STATION_COUNT := 1
## Cuántos hay jugando en equipo, sean dos, tres o cuatro
const COOP_STATION_COUNT := 3
## A qué distancia se lo arma y carga (píxeles)
const STATION_REACH := 135.0
## Segundos que hay que quedarse cerca para ponerlo en marcha
const STATION_BUILD_TIME := 2.5
## Segundos que tarda en llenar un tanque vacío. Cada surtidor da un tanque entero, sea del vehículo que sea, y se rompe
const STATION_FILL_TIME := 1.5
## Segundos que aguanta sin que nadie cargue, una vez usado, antes de romperse
const STATION_LEFT_TIME := 1.5
## Segundos que tarda en aparecer otro en otro lugar
const STATION_RESPAWN_TIME := 10.0
## Lo más cerca de una camioneta que aparece el nuevo (píxeles)
const STATION_MIN_DISTANCE := 480.0

# ---------- LOOT - CHATARRA

## Cantidad de salud que restaura cada item de chatarra
const SCRAP_HEAL_AMOUNT := 25.0
## Tamaño del item de chatarra en píxeles
const SCRAP_SIZE := 22
## Intervalo mínimo de spawn de chatarra (segundos)
const SCRAP_SPAWN_INTERVAL_MIN := 12.5
## Intervalo máximo de spawn de chatarra (segundos)
const SCRAP_SPAWN_INTERVAL_MAX := 20.0
## Cantidad máxima de items de chatarra en el mapa
const SCRAP_MAX_ON_MAP := 2
## Cantidad inicial de chatarra en el mapa
const SCRAP_INITIAL_SPAWN := 1

# ---------- MUNDO

## Ancho del mundo en píxeles
const WORLD_WIDTH := 1792
## Alto del mundo en píxeles
const WORLD_HEIGHT := 1008
## Margen de spawn de loot desde los bordes del mundo
const LOOT_SPAWN_MARGIN := 75

# ---------- ENEMIGOS - GENERAL

## Cooldown de daño al jugador por contacto (segundos)
const ENEMY_DAMAGE_COOLDOWN := 0.6
## Tiempo entre dos golpes de contacto de un jefe (segundos)
const BOSS_DAMAGE_COOLDOWN := 1.0
## Cuánto más lento va un enemigo congelado (0.5 = la mitad)
const CHILLED_SPEED := 0.5

# ---------- ENEMIGOS - ZOMBIE RÁPIDO

## Velocidad del zombie rápido (píxeles/segundo)
const FAST_ZOMBIE_SPEED := 150.0
## Salud del zombie rápido
const FAST_ZOMBIE_HEALTH := 30.0
## Tamaño del zombie rápido
const FAST_ZOMBIE_SIZE := 24
## Daño del zombie rápido al jugador
const FAST_ZOMBIE_DAMAGE := 6.5

# ---------- ENEMIGOS - ZOMBIE LENTO

## Velocidad del zombie lento (píxeles/segundo)
const SLOW_ZOMBIE_SPEED := 50.0
## Salud del zombie lento
const SLOW_ZOMBIE_HEALTH := 100.0
## Tamaño del zombie lento
const SLOW_ZOMBIE_SIZE := 36
## Daño del zombie lento al jugador
const SLOW_ZOMBIE_DAMAGE := 14.0

# ---------- ENEMIGOS - ZOMBIE EXPLOSIVO

## Velocidad del zombie explosivo (píxeles/segundo)
const EXPLOSIVE_ZOMBIE_SPEED := 80.0
## Salud del zombie explosivo
const EXPLOSIVE_ZOMBIE_HEALTH := 40.0
## Tamaño del zombie explosivo
const EXPLOSIVE_ZOMBIE_SIZE := 28
## Daño del zombie explosivo al jugador (contacto)
const EXPLOSIVE_ZOMBIE_DAMAGE := 17.0
## Radio de explosión al morir
const EXPLOSIVE_ZOMBIE_RADIUS := 80.0
## Daño de la explosión
const EXPLOSIVE_ZOMBIE_EXPLOSION_DAMAGE := 40.0

# ---------- ENEMIGOS - ZOMBIE ESCUPIDOR (SPITTER)

## Velocidad del zombie escupidor (píxeles/segundo)
const SPITTER_ZOMBIE_SPEED := 60.0
## Salud del zombie escupidor
const SPITTER_ZOMBIE_HEALTH := 50.0
## Tamaño del zombie escupidor
const SPITTER_ZOMBIE_SIZE := 28
## Daño del zombie escupidor por contacto
const SPITTER_ZOMBIE_DAMAGE := 11.0
## Daño del proyectil de ácido
const SPITTER_PROJECTILE_DAMAGE := 11.0
## Velocidad del proyectil de ácido
const SPITTER_PROJECTILE_SPEED := 180.0
## Rango de disparo del escupidor
const SPITTER_ATTACK_RANGE := 280.0
## Intervalo entre disparos (segundos)
const SPITTER_FIRE_RATE := 2.5
## Radio del charco corrosivo
const SPITTER_PUDDLE_RADIUS := 35.0
## Duración del charco corrosivo (segundos)
const SPITTER_PUDDLE_DURATION := 4.0
## Daño por segundo del charco corrosivo
const SPITTER_PUDDLE_DAMAGE := 8.0

# ---------- ENEMIGOS - BRUJA (BUFFER)

## Velocidad de la bruja (píxeles/segundo)
const BUFFER_ZOMBIE_SPEED := 55.0
## Salud de la bruja
const BUFFER_ZOMBIE_HEALTH := 70.0
## Tamaño de la bruja
const BUFFER_ZOMBIE_SIZE := 32
## Daño de la bruja por contacto (muy bajo)
const BUFFER_ZOMBIE_DAMAGE := 8.0
## Radio del círculo donde hechiza a los demás
const BUFFER_AURA_RADIUS := 150.0
## Cuánto más rápido van los hechizados (0.3 = 30 %)
const BUFFER_SPEED_BONUS := 0.30
## Cuánto más pegan los hechizados (0.25 = 25 %)
const BUFFER_DAMAGE_BONUS := 0.25
## Cuánto les dura el hechizo al salir del círculo (segundos). Si muere la bruja, se corta en el acto
const BUFFER_BUFF_DURATION := 4.0
## Cuánto más dura en cada oleada desde BUFFER_MIN_WAVE, y hasta cuánto (segundos)
const BUFFER_DURATION_GROWTH := 0.1
const BUFFER_DURATION_MAX := 6.0
## Cada cuánto hechiza a los que están adentro (segundos)
const BUFFER_AURA_PULSE_RATE := 0.5
## Cada cuánto larga su onda, si tiene a alguien adentro del círculo, y cuánto tarda la onda en llegar al borde (segundos)
const BUFFER_WAVE_TIME := 4.0
const BUFFER_WAVE_SPREAD := 0.55
## Qué parte de la vida máxima cura la onda a cada uno que alcanza. Ni a ella misma ni a los jefes
const BUFFER_HEAL := 0.16
## A un mini jefe le cura solo esta parte de lo que curaría: tiene mucha vida
const BUFFER_HEAL_ELITE := 0.35
## Frenesí: al que alcanza la onda, cuánto le dura (segundos) y cuánto más rápido va, además de lo del hechizo. A los jefes no
const BUFFER_FRENZY_TIME := 1.2
const BUFFER_FRENZY_SPEED := 1.4
## Al morir la bruja, los suyos quedan atontados, a media velocidad, este tiempo (segundos)
const WITCH_BACKLASH := 2.0
## Cuánto crece el hechizo en cada oleada desde BUFFER_MIN_WAVE: velocidad, daño (0.008 = 0,8 puntos) y curación
const BUFFER_SPEED_GROWTH := 0.008
const BUFFER_DAMAGE_GROWTH := 0.008
const BUFFER_HEAL_GROWTH := 0.004
## Hasta cuántas veces lo del principio pueden llegar las tres cosas
const BUFFER_GROWTH_MAX := 1.5
## Cuánto crece el círculo en cada oleada, y hasta dónde (píxeles)
const BUFFER_RADIUS_GROWTH := 1.5
const BUFFER_RADIUS_MAX := 180.0

# ---------- ENEMIGOS - BRUJA INVOCADORA (SUMMONER)

## Velocidad de la invocadora (píxeles/segundo)
const SUMMONER_SPEED := 55.0
## Salud de la invocadora
const SUMMONER_HEALTH := 90.0
## Tamaño de la invocadora
const SUMMONER_SIZE := 32
## Daño de la invocadora por contacto (muy bajo)
const SUMMONER_DAMAGE := 8.0
## Cada cuánto invoca una tanda (segundos)
const SUMMONER_TIME := 3.0
## Cuánto antes de que salgan las crías se abren las tumbas en el piso: si la matan en ese rato, no sale ninguna (segundos)
const SUMMONER_WARNING := 1.2
## A qué distancia de la camioneta se abren, y hasta cuánto se alejan de ella (píxeles)
const SUMMONER_TOMB_GAP := 215.0
const SUMMONER_TOMB_REACH := 380.0
## Cuánto tardan en salir de la tierra: mientras tanto no caminan ni lastiman (segundos)
const SUMMONER_RISE := 0.5
## Cuántas crías trae cada tanda
const SUMMONER_BROOD := 5
## Cuántas crías suyas puede haber vivas: con todas, espera a que caiga alguna
const SUMMONER_MAX_BROOD := 10
## A cuánta distancia del centro del ritual se abre cada tumba (píxeles)
const SUMMONER_RADIUS := 78.0
## Vida y daño de las crías, comparados con los del zombi rápido (0.3 = 30 %)
const SUMMONER_BROOD_HEALTH := 0.3
const SUMMONER_BROOD_DAMAGE := 0.35
## Cuántas invocadoras puede haber vivas a la vez
const SUMMONER_MAX_ALIVE := 2

# ---------- ENEMIGOS - INVOCADORA MAYOR (la invocadora que trae zombis con escudo y escupidores)

## Desde qué oleada una invocadora puede salir mayor, y qué parte de ellas (0.35 = 35 %). Nunca hay más de una viva
const GREAT_SUMMONER_MIN_WAVE := 12
const GREAT_SUMMONER_CHANCE := 0.35
## Vida y tamaño, comparados con los de la común
const GREAT_SUMMONER_HEALTH := 3.0
const GREAT_SUMMONER_SIZE := 1.4
## Cada cuánto invoca una tanda (segundos)
const GREAT_SUMMONER_TIME := 4.0
## Cuántos trae cada tanda, y cuántos suyos puede haber vivos
const GREAT_SUMMONER_BROOD := 2
const GREAT_SUMMONER_MAX_BROOD := 4
## A qué distancia de ella nacen (píxeles)
const GREAT_SUMMONER_RADIUS := 100.0
## Vida y daño de los que trae, comparados con los normales. El escudo baja más que la vida, y es siempre el de chapa
const GREAT_SUMMONER_BROOD_HEALTH := 0.5
const GREAT_SUMMONER_BROOD_DAMAGE := 0.6
## Mientras ella vive, los suyos llevan una coraza dorada: qué parte de cada golpe les entra (0.4 = 40 %)
const GREAT_SUMMONER_WARD := 0.4

# ---------- ENEMIGOS - CÓMO PELEAN LAS BRUJAS

## Cuántas puede haber vivas a la vez, contando comunes, invocadoras y mini jefes. Si toca una de más, sale otro zombi
const WITCH_MAX_ALIVE := 5

## Entre qué distancias de la camioneta más cercana se quedan (píxeles). La pantalla llega a 640 a lo ancho y 360 a lo alto
const WITCH_NEAR := 310.0
const WITCH_FAR := 420.0
## A menos de esta distancia de otra bruja se separan (píxeles)
const WITCH_GAP := 420.0
## Cuánto más lejos que el grupo que las tapa
const WITCH_COVER_GAP := 90.0
## Desde qué distancia se van de los bordes del mapa, para que no las encierren
const WITCH_EDGE := 150.0
## Nunca van más rápido que esto, ni hechizadas: menos que el vehículo más lento sin nafta (píxeles/segundo)
const WITCH_TOP_SPEED := 78.0

# ---------- ENEMIGOS - CAZADOR (dispara de lejos y no deja charcos)

## Velocidad, salud, tamaño y daño por contacto
const HUNTER_SPEED := 62.0
const HUNTER_HEALTH := 55.0
const HUNTER_SIZE := 30
const HUNTER_DAMAGE := 9.0
## Desde qué distancia apunta, y entre cuáles se queda (píxeles)
const HUNTER_RANGE := 430.0
const HUNTER_NEAR := 240.0
const HUNTER_FAR := 380.0
## Cuánto apunta antes de tirar, y cuánto espera entre una ráfaga y otra (segundos)
const HUNTER_AIM_TIME := 0.85
const HUNTER_WAIT := 4.2
## La ráfaga: cuántos tiros, cada cuánto (segundos), cuánto se abren (radianes) y cuánto pega cada uno
const HUNTER_SHOTS := 3
const HUNTER_SHOT_GAP := 0.12
const HUNTER_SPREAD := 0.05
const HUNTER_SHOT_DAMAGE := 3.5
## Los tiros: velocidad (píxeles por segundo), tamaño y cuánto viajan (segundos)
const HUNTER_BULLET_SPEED := 460.0
const HUNTER_BULLET_SIZE := 6.0
const HUNTER_BULLET_TIME := 1.5
## Hasta dónde se ve la línea con la que apunta
const HUNTER_LINE := 620.0

# ---------- ENEMIGOS - ZOMBIE PORTADOR (BROOD CARRIER)

## Velocidad del zombie portador (píxeles/segundo)
const BROOD_CARRIER_SPEED := 35.0
## Salud del zombie portador (alta)
const BROOD_CARRIER_HEALTH := 120.0
## Tamaño del zombie portador
const BROOD_CARRIER_SIZE := 40
## Daño del zombie portador por contacto (bajo)
const BROOD_CARRIER_DAMAGE := 15.0
## Cantidad de zombies rápidos generados al morir
const BROOD_CARRIER_SPAWN_COUNT := 6
## Radio de spawn de los zombies pequeños
const BROOD_CARRIER_SPAWN_RADIUS := 50.0
## Factor de salud de los zombies generados (respecto al zombie rápido base)
const BROOD_CARRIER_SPAWN_HEALTH_SCALE := 0.5
## Factor de daño de los zombies generados
const BROOD_CARRIER_SPAWN_DAMAGE_SCALE := 0.6

# ---------- ENEMIGOS - ZOMBIE SALTADOR (LEAPER)

## Velocidad del zombie saltador (píxeles/segundo)
const LEAPER_ZOMBIE_SPEED := 105.0
## Salud del zombie saltador
const LEAPER_ZOMBIE_HEALTH := 45.0
## Tamaño del zombie saltador
const LEAPER_ZOMBIE_SIZE := 28
## Daño del zombie saltador por contacto
const LEAPER_ZOMBIE_DAMAGE := 8.0
## Daño del salto al caer
const LEAPER_LEAP_DAMAGE := 16.0
## Desde qué distancia salta
const LEAPER_LEAP_RANGE := 200.0
## Radio del golpe al caer
const LEAPER_LEAP_RADIUS := 60.0
## Cuánto avisa agazapado antes de saltar (segundos)
const LEAPER_CROUCH_TIME := 0.5
## Cuánto dura en el aire (segundos)
const LEAPER_LEAP_TIME := 0.45
## Altura del salto (píxeles, solo se ve)
const LEAPER_LEAP_HEIGHT := 70.0
## Cuánto queda agotado después de caer (segundos)
const LEAPER_TIRED_TIME := 1.6

# ---------- ENEMIGOS - ZOMBIE BLINDADO (ARMORED)

## Velocidad del zombie blindado (píxeles/segundo)
const ARMORED_ZOMBIE_SPEED := 42.0
## Salud del zombie blindado, sin contar el escudo
const ARMORED_ZOMBIE_HEALTH := 80.0
## Tamaño del zombie blindado
const ARMORED_ZOMBIE_SIZE := 38
## Daño del zombie blindado al jugador
const ARMORED_ZOMBIE_DAMAGE := 16.0
## Cuánto aguanta el escudo del blindado
const ARMORED_SHIELD_HEALTH := 110.0
## Cuánto más rápido que la vida se endurece el escudo con las oleadas (2 = el doble de rápido)
const ARMORED_SHIELD_GROWTH := 1.7
## Qué abanico cubre el escudo (grados): lo que llega de más al costado le entra
const ARMORED_SHIELD_ANGLE := 140.0
## Qué parte de una explosión, del fuego o de un rayo frena el escudo (0.5 = la mitad)
const ARMORED_SHIELD_SPLASH := 0.5
## Cuánto gira por segundo para enfrentar a la camioneta (radianes; 3.14 = media vuelta)
const ARMORED_TURN_SPEED := 0.8
## Cuánto queda aturdido cuando se le rompe el escudo (segundos)
const ARMORED_STUN_TIME := 1.2
## Cuánto más rápido corre después de perder el escudo
const ARMORED_FURY_SPEED := 2.3
## Desde qué oleada traen el escudo reforzado, con púas
const ARMORED_SHIELD_UPGRADE_WAVE := 11
## Cuántas oleadas después traen el de guerra
const ARMORED_SHIELD_UPGRADE_EVERY := 8
## Cuánto más aguanta cada escudo que el anterior
const ARMORED_SHIELD_LEVEL_FACTOR := 1.4

# ---------- SISTEMA DE OLEADAS

## Número base de enemigos por oleada
const WAVE_BASE_ENEMIES := 17
## Incremento de enemigos por oleada
const WAVE_ENEMY_INCREMENT := 10
## Máximo de enemigos simultáneos en el mapa
const MAX_ENEMIES_ON_MAP := 160
## Intervalo de spawn entre enemigos de una oleada (segundos)
const ENEMY_SPAWN_INTERVAL := 0.26
## Lo más que tarda en entrar una oleada entera, por grande que sea (segundos)
const WAVE_SPAWN_TIME := 28.0
## A los cuántos segundos viene la oleada siguiente aunque queden zombis. Con un jefe vivo se espera a que caiga
const WAVE_TIME := 50.0
## Respiro entre una oleada y la siguiente: no entra ningún zombi nuevo (segundos)
const WAVE_BREAK := 5.0
## Desde qué oleada los zombis entran en grupos, todos juntos por el mismo lado
const PACK_MIN_WAVE := 5
## Cuántos trae cada grupo, y cuántos más por cada oleada siguiente
const PACK_SIZE := 7.0
const PACK_PER_WAVE := 0.8
## Cuánto se desparraman alrededor del lugar por donde entran (píxeles)
const PACK_SPREAD := 130.0
## La horda: desde qué oleada, además de los zombis de siempre, entra una avalancha de zombis flojos. En las de un jefe no viene
const HORDE_MIN_WAVE := 9
## Cuántos trae la primera, y cuántos más por cada oleada siguiente
const HORDE_COUNT := 26.0
const HORDE_PER_WAVE := 4.0
## Por cuántos lados entra
const HORDE_SIDES := 2
## Su vida y su daño, comparados con los del zombi rápido, y la experiencia de cada uno
const HORDE_HEALTH := 0.35
const HORDE_DAMAGE := 0.6
const XP_HORDE := 4
## La oleada siguiente empieza cuando quedan estos zombis o menos (y ningún jefe)
const NEXT_WAVE_ENEMIES := 8
## Peso del zombie rápido en el sorteo de aparición
const FAST_ZOMBIE_SPAWN_CHANCE := 50
## Peso del zombie lento en el sorteo de aparición
const SLOW_ZOMBIE_SPAWN_CHANCE := 30
## Peso del zombie explosivo en el sorteo de aparición
const EXPLOSIVE_ZOMBIE_SPAWN_CHANCE := 15
## Peso del zombie escupidor en el sorteo de aparición
const SPITTER_ZOMBIE_SPAWN_CHANCE := 10
## Peso de la bruja en el sorteo de aparición
const BUFFER_ZOMBIE_SPAWN_CHANCE := 8
## Peso de la invocadora en el sorteo de aparición
const SUMMONER_SPAWN_CHANCE := 1.5
## Peso del zombie portador en el sorteo de aparición
const BROOD_CARRIER_SPAWN_CHANCE := 5
## Peso del zombie saltador en el sorteo de aparición
const LEAPER_ZOMBIE_SPAWN_CHANCE := 9
## Peso del zombie blindado en el sorteo de aparición
const ARMORED_ZOMBIE_SPAWN_CHANCE := 7
## Oleada mínima para spawn de escupidores
const SPITTER_MIN_WAVE := 3
## Oleada mínima para spawn de brujas
const BUFFER_MIN_WAVE := 4
## Oleada mínima para spawn de invocadoras
const SUMMONER_MIN_WAVE := 7
## Oleada mínima para spawn de portadores
const BROOD_CARRIER_MIN_WAVE := 6
## Oleada mínima para spawn de saltadores
const LEAPER_MIN_WAVE := 3
## Oleada mínima y probabilidad de aparición del cazador
const HUNTER_MIN_WAVE := 6
const HUNTER_SPAWN_CHANCE := 6
## Cuántos cazadores puede haber vivos a la vez: más que eso y los tiros llegan de todos lados
const HUNTER_MAX_ALIVE := 4
## Oleada mínima para spawn de blindados
const ARMORED_MIN_WAVE := 5

# ---------- ARMAS - PISTOLA

## Daño de la pistola por disparo
const PISTOL_DAMAGE := 38.0
## Rango de la pistola (píxeles)
const PISTOL_RANGE := 300.0
## Delay entre disparos (segundos)
const PISTOL_FIRE_DELAY := 0.6
## Velocidad del proyectil (píxeles/segundo)
const PROJECTILE_SPEED := 400.0
## Tamaño del proyectil (píxeles)
const PROJECTILE_SIZE := 8

# ---------- ARMAS - AMETRALLADORA LIGERA

## Daño de la ametralladora por disparo (bajo, pero con mucha cadencia)
const LMG_DAMAGE := 15.0
## Rango de la ametralladora (medio)
const LMG_RANGE := 240.0
## Delay entre disparos (muy bajo - alta cadencia)
const LMG_FIRE_DELAY := 0.18

# ---------- ARMAS - LANZAGRANADAS

## Daño del lanzagranadas (muy alto)
const GRENADE_DAMAGE := 66.0
## Rango del lanzagranadas (medio)
const GRENADE_RANGE := 200.0
## Delay entre disparos (alto - baja cadencia)
const GRENADE_FIRE_DELAY := 1.6
## Radio de explosión de la granada
const GRENADE_EXPLOSION_RADIUS := 90.0
## Velocidad del proyectil de granada
const GRENADE_PROJECTILE_SPEED := 250.0

# ---------- ARMAS - ESCOPETA

## Daño de la escopeta por proyectil (alto)
const SHOTGUN_DAMAGE := 32.0
## Rango de la escopeta (corto)
const SHOTGUN_RANGE := 200.0
## Delay entre disparos (medio)
const SHOTGUN_FIRE_DELAY := 0.9
## Proyectiles por disparo
const SHOTGUN_PROJECTILE_COUNT := 6
## Ángulo de dispersión total (grados)
const SHOTGUN_SPREAD_ANGLE := 48.0
## Velocidad de los proyectiles
const SHOTGUN_PROJECTILE_SPEED := 350.0

# ---------- ARMAS - LANZALLAMAS

## Daño del lanzallamas por tick
const FLAMETHROWER_DAMAGE := 8.0
## Rango del lanzallamas (corto-medio)
const FLAMETHROWER_RANGE := 130.0
## Ángulo del cono del lanzallamas (grados)
const FLAMETHROWER_CONE_ANGLE := 65.0
## Tick rate del daño del lanzallamas (segundos) - cada cuanto aplica daño
const FLAMETHROWER_TICK_RATE := 0.12

# ---------- ARMAS - RIFLE DE FRANCOTIRADOR (SNIPER RAILGUN)

## Daño del rifle de francotirador (muy alto)
const SNIPER_DAMAGE := 135.0
## Rango del rifle de francotirador (muy largo)
const SNIPER_RANGE := 450.0
## Delay entre disparos (muy alto - cadencia baja)
const SNIPER_FIRE_DELAY := 2.3
## Cantidad de enemigos que atraviesa el proyectil
const SNIPER_PENETRATION := 3
## Velocidad del proyectil del francotirador
const SNIPER_PROJECTILE_SPEED := 800.0
## Ancho del rayo del francotirador para colisiones
const SNIPER_RAY_WIDTH := 3.0

# ---------- ARMAS - LANZASIERRAS

## Daño de cada pasada (pega a la ida y a la vuelta).
const SAW_DAMAGE := 34.0
## Hasta dónde llega antes de volver.
const SAW_RANGE := 230.0
## Segundos entre sierras.
const SAW_FIRE_DELAY := 1.3
## Velocidad de la sierra.
const SAW_PROJECTILE_SPEED := 380.0
## Ancho de la sierra.
const SAW_SIZE := 34.0
## Segundos que se queda girando en la punta antes de volver.
const SAW_SPIN_TIME := 0.3
## Cada cuánto vuelve a morder al que sigue tocando (segundos). A un zombi común lo cruza antes; a un jefe, no.
const SAW_BITE_TIME := 0.25
## Sierra dentada: cuánto más grande es.
const SAW_SPECIAL_SIZE_FACTOR := 1.5
## Sierra dentada: cuánto más pega a la vuelta.
const SAW_SPECIAL_RETURN_FACTOR := 3.0
## Molino de carne: grados entre una sierra y la otra.
const SAW_EVOLUTION_SPREAD_ANGLE := 60.0
## Molino de carne: daño de las sierras de los costados (1 = igual).
const SAW_EVOLUTION_SIDE_DAMAGE := 0.75

# ---------- ARMAS - MINAS DE CHATARRA

## Daño en el centro de la explosión.
const MINE_DAMAGE := 60.0
## A qué distancia tiene que haber un zombi para soltar una.
const MINE_RANGE := 250.0
## Segundos entre minas.
const MINE_FIRE_DELAY := 1.5
## Radio de la explosión.
const MINE_EXPLOSION_RADIUS := 105.0
## A qué distancia la hace reventar un zombi.
const MINE_TRIGGER_RADIUS := 60.0
## Lo más cerca del centro del vehículo que cae una mina: nunca abajo (píxeles).
const MINE_THROW_MIN := 85.0
## Lo más lejos que cae (píxeles).
const MINE_THROW_MAX := 210.0
## Segundos que vuela hasta su lugar. En el aire no explota.
const MINE_THROW_TIME := 0.35
## Cuánto se abren a los costados del zombi al que apuntan (grados).
const MINE_THROW_SPREAD := 20.0
## Segundos hasta que se arma, desde que cae.
const MINE_ARM_TIME := 0.25
## Segundos que dura en el piso.
const MINE_LIFETIME := 12.0
## Máximo de minas en el piso: al pasarse desaparece la más vieja.
const MINE_MAX_COUNT := 16
## Clavos: segundos que quedan lentos.
const MINE_CHILL_TIME := 3.5
## Clavos: cuánto más pega la explosión.
const MINE_SPECIAL_DAMAGE := 2.5
## Campo minado: cuántas suelta por vez.
const MINE_EVOLUTION_COUNT := 3
## Campo minado: daño de cada una (1 = igual).
const MINE_EVOLUTION_DAMAGE := 0.59
## Campo minado: a qué distancia del medio del grupo cae cada una (píxeles).
const MINE_EVOLUTION_GAP := 40.0
## Campo minado: segundos hasta que explota la vecina.
const MINE_CHAIN_DELAY := 0.12

# ---------- SISTEMA DE XP Y NIVELES

## Tamaño del orbe de XP
const XP_ORB_SIZE := 12
## Distancia de atracción magnética del orbe
const XP_ORB_MAGNET_DISTANCE := 120.0
## Velocidad de atracción del orbe
const XP_ORB_MAGNET_SPEED := 250.0
## XP base otorgado por zombie rápido
const XP_FAST_ZOMBIE := 12
## XP base otorgado por zombie lento
const XP_SLOW_ZOMBIE := 30
## XP base otorgado por zombie explosivo
const XP_EXPLOSIVE_ZOMBIE := 22
## XP base otorgado por zombie escupidor
const XP_SPITTER_ZOMBIE := 28
## XP base otorgado por la bruja
const XP_BUFFER_ZOMBIE := 35
## XP que da la invocadora, y cada una de sus crías: casi nada, para que no convenga dejarla viva
const XP_SUMMONER := 60
const XP_SUMMONER_BROOD := 1
## Lo mismo con la invocadora mayor y los que trae
const XP_GREAT_SUMMONER := 150
const XP_GREAT_SUMMONER_BROOD := 3
## XP base otorgado por zombie portador
const XP_BROOD_CARRIER := 40
## XP base otorgado por zombie saltador
const XP_LEAPER_ZOMBIE := 28
## XP base otorgado por el cazador, y por los mini jefes que no son la versión grande de otro (antes de ELITE_XP)
const XP_HUNTER := 32
const XP_SOLO_ELITE := 42
## XP base otorgado por zombie blindado
const XP_ARMORED_ZOMBIE := 42
## XP requerido para nivel 1 -> 2
const XP_BASE_TO_LEVEL_UP := 280
## Factor de incremento de XP por nivel
const XP_LEVEL_SCALING := 1.17

# ---------- MEJORAS/UPGRADES

## Cantidad de mejora de salud máxima
const UPGRADE_HEALTH_AMOUNT := 30.0
## Cantidad de mejora de velocidad
const UPGRADE_SPEED_AMOUNT := 25.0
## Cuántas veces se puede elegir cada una de las dos anteriores en una partida: después no salen más
const MAX_HEALTH_UPGRADES := 5
const MAX_SPEED_UPGRADES := 3
## Factor de mejora de daño de arma
const UPGRADE_WEAPON_DAMAGE_FACTOR := 1.35
## Factor de mejora de cadencia de arma
const UPGRADE_WEAPON_FIRE_RATE_FACTOR := 0.75
## Factor de mejora del radio de explosión del lanzagranadas
const UPGRADE_WEAPON_AREA_FACTOR := 1.3
## Factor de mejora del alcance del lanzallamas
const UPGRADE_FLAMETHROWER_RANGE_FACTOR := 1.3
## Incremento de objetivos simultáneos (multi-target)
const UPGRADE_WEAPON_TARGET_COUNT := 1
## Máximo de mejoras de multi-target por arma
const MAX_MULTI_TARGET_UPGRADES := 2
## Incremento de ángulo del lanzallamas por mejora (grados)
const UPGRADE_FLAMETHROWER_CONE_ANGLE := 25.0
## Ángulo máximo del cono del lanzallamas (grados)
const FLAMETHROWER_MAX_CONE_ANGLE := 180.0
## Máximo de armas que puede tener el jugador
const MAX_WEAPONS := 4

# ---------- MEJORAS PROPIAS DE CADA VEHÍCULO (una sola vez por partida)

## Desde qué nivel es seguro que aparece la primera mejora propia
const OWN_FIRST_LEVEL := 4
## Desde qué nivel es seguro que aparece la segunda
const OWN_SECOND_LEVEL := 9
## Camioneta, Taller a bordo: vida que recupera por segundo
const TOOLBOX_REPAIR := 0.8
## Camioneta, Torreta en la caja: armas de más que entran
const TURRET_WEAPONS := 1
## Camioneta, Torreta en la caja: cuánto más rápido disparan todas las armas (1.2 = 20 % más)
const TURRET_FIRE_RATE := 1.2
## Camioneta, Cinta de munición: cuánto más rápido disparan todas las armas
const AMMO_BELT_RATE := 1.3
## Auto, Nitro: cada cuánto se dispara (segundos)
const NITRO_COOLDOWN := 9.0
## Auto, Nitro: cuánto dura (segundos)
const NITRO_TIME := 1.0
## Auto, Nitro: cuánto más rápido va
const NITRO_SPEED := 1.6
## Auto, Estampido (sale con él): segundos andando que tarda en cargarse
const BOOM_WAIT := 3.0
## Auto, Estampido: daño a los que agarra la onda (crece con las oleadas)
const BOOM_DAMAGE := 90.0
## Auto, Estampido: hasta dónde llega y qué tan rápido viaja (píxeles)
const BOOM_LENGTH := 380.0
const BOOM_SPEED := 760.0
## Auto, Estampido: cuánto abarca a cada lado al salir y al llegar (píxeles)
const BOOM_NEAR := 55.0
const BOOM_FAR := 125.0
## Auto, Estampido: cuánto corre hacia los costados a los que agarra (píxeles)
const BOOM_PUSH := 70.0
## Auto, Doble escape: cuánto más pega el estampido, que además sale para atrás
const TWIN_BOOM_DAMAGE := 1.4
## Auto, Toma de aire: combustible que devuelve cada zombi que agarra el estampido
const AIR_INTAKE_FUEL := 1.0
## Auto, Toma de aire: lo más que devuelve un estampido
const AIR_INTAKE_MAX := 8.0
## Auto, Toma de aire: vida que devuelve cada punto de combustible que junta
const AIR_INTAKE_REPAIR := 2.0
## Moto, Esquive: parte de los golpes que pasan de largo (0.25 = 25 %)
const DODGE_CHANCE := 0.25
## Moto, Racha: segundos sin golpes para llegar al máximo
const STREAK_TIME := 6.0
## Moto, Racha: cuánto más rápido dispara al máximo (0.4 = 40 %)
const STREAK_RATE := 0.4
## Moto, Cadenas: cada cuánto lastiman (segundos)
const CHAINS_TICK := 0.35
## Moto, Cadenas: daño cada vez (crece con las oleadas)
const CHAINS_DAMAGE := 22.0
## Moto, Cadenas: hasta dónde llegan (píxeles)
const CHAINS_RADIUS := 80.0
## Blindado, Coraza explosiva: daño del estallido cuando le pegan (crece con las oleadas)
const BURST_ARMOR_DAMAGE := 110.0
## Blindado, Coraza explosiva: radio del estallido (píxeles)
const BURST_ARMOR_RADIUS := 170.0
## Blindado, Coraza explosiva: cada cuánto puede estallar (segundos)
const BURST_ARMOR_COOLDOWN := 4.0
## Blindado, Topadora: cuánto más pega al atropellar
const BULLDOZER_DAMAGE := 1.8
## Blindado, Topadora: qué parte del golpe recibe al atropellar (0.3 = 30 %)
const BULLDOZER_PROTECTION := 0.3
## Blindado, Trituradora: cuántas veces más cura aplastar zombis, también en el tope
const GRINDER_REPAIR := 2.0

# ---------- MEJORAS ESPECIALES (una sola vez por partida)

## Cuántas mejoras especiales entran en el vehículo, sumando las propias y las comunes: hay que elegir.
## La que trae puesta de fábrica no cuenta
const MAX_VEHICLE_SPECIALS := 3
## En qué parte de los niveles aparece una especial de la camioneta (0.4 = 40 de cada 100)
const VEHICLE_SPECIAL_CHANCE := 0.4
## Nivel que tiene que tener un arma para que aparezca su mejora especial
const SPECIAL_WEAPON_LEVEL := 2
## Nivel del arma desde el que su mejora especial aparece seguro hasta que se elige
const SPECIAL_WEAPON_SURE_LEVEL := 5
## Paragolpes con púas: daño al atropellar (crece con las oleadas)
const BUMPER_DAMAGE := 22.0
## Paragolpes con púas: qué parte del golpe recibe la camioneta (0.5 = la mitad)
const BUMPER_PROTECTION := 0.5
## Electroimán: cuánto más lejos atrae la experiencia
const MAGNET_FACTOR := 3.0
## Escape en llamas: daño por segundo del fuego que deja (crece con las oleadas)
const FIRE_TRAIL_DAMAGE := 30.0
## Escape en llamas: cuánto dura el fuego en el piso (segundos)
const FIRE_TRAIL_DURATION := 2.6
## Chapa reactiva: cada cuánto bloquea un golpe (segundos)
const SHIELD_COOLDOWN := 9.0
## Batería de alto voltaje: daño de cada rayo (crece con las oleadas)
const TESLA_DAMAGE := 55.0
## Batería de alto voltaje: cada cuánto descarga (segundos)
const TESLA_COOLDOWN := 3.0
## Batería de alto voltaje: a cuántos zombis salta el rayo
const TESLA_JUMPS := 5
## Batería de alto voltaje: hasta dónde llega
const TESLA_RANGE := 260.0
## Motor al límite: con qué parte de la vida se activa (0.4 = 40 %)
const ADRENALINE_HEALTH := 0.4
## Motor al límite: cuánto más rápido disparan las armas
const ADRENALINE_FIRE_RATE := 1.6
## Motor al límite: cuánto más rápido anda la camioneta
const ADRENALINE_SPEED := 1.2
## Motor a gas: qué parte del combustible gasta (0.5 = la mitad)
const GAS_ENGINE_CONSUMPTION := 0.5
## Pistola, balas con rebote: a cuántos zombis más salta cada bala
const PISTOL_BOUNCES := 1
## Ametralladora, balas de nitrógeno: cuánto dura el frío (segundos)
const LMG_CHILL_TIME := 1.5
## Escopeta, postas pesadas: cuántos píxeles empuja cada perdigón
const SHOTGUN_PUSH := 24.0
## Lanzagranadas, racimo: granadas chicas que suelta cada explosión
const GRENADE_CLUSTER_COUNT := 4
## Lanzagranadas, racimo: daño y radio de las chicas (0.5 = la mitad)
const GRENADE_CLUSTER_SCALE := 0.5
## Lanzallamas, napalm: cuánto siguen quemándose (segundos)
const NAPALM_DURATION := 3.0
## Lanzallamas, napalm: daño por segundo respecto del daño de cada llama
const NAPALM_DAMAGE_FACTOR := 3.0
## Francotirador, bala explosiva: radio de la explosión
const SNIPER_BLAST_RADIUS := 95.0

# ---------- RELIQUIAS (las tarjetas doradas: únicas, y cada jugador se lleva unas pocas)

## Cuántas reliquias puede tener cada jugador en toda la partida
const MAX_RELICS := 3
## En qué nivel se elige la primera. Si antes se le terminan las mejoras, sale antes
const RELIC_FIRST_LEVEL := 24
## Cuántos niveles después llega cada una de las siguientes
const RELIC_LEVEL_GAP := 8
## Qué parte del daño de las reliquias reciben los jefes (0.4 = 40 %): son para la horda
const RELIC_BOSS_DAMAGE := 0.4
## Hasta dónde se cuenta que un zombi murió cerca (píxeles)
const RELIC_DEATH_REACH := 430.0
## Dron guardián: daño de cada tiro (crece con las oleadas)
const RELIC_DRONE_DAMAGE := 14.0
## Dron guardián: cada cuánto dispara (segundos) y hasta dónde llega (píxeles)
const RELIC_DRONE_DELAY := 0.3
const RELIC_DRONE_RANGE := 340.0
## Bolas de demolición: daño de cada golpe (crece con las oleadas)
const RELIC_BALLS_DAMAGE := 30.0
## Bolas de demolición: cada cuánto golpean a los que tocan (segundos)
const RELIC_BALLS_TICK := 0.15
## Bolas de demolición: a qué distancia giran, qué tan rápido (radianes por segundo) y qué radio tiene cada una (píxeles)
const RELIC_BALLS_ORBIT := 118.0
const RELIC_BALLS_TURN := 3.4
const RELIC_BALLS_RADIUS := 19.0
## Bolas de demolición: cuánto empujan (píxeles)
const RELIC_BALLS_PUSH := 22.0
## Bolas de demolición: qué parte de la velocidad le queda al vehículo (0.9 = 10 % más lento)
const RELIC_BALLS_SPEED := 0.9
## Tormenta propia: cada cuántas bajas cercanas se larga, y cuántos rayos caen
const RELIC_STORM_KILLS := 14
const RELIC_STORM_BOLTS := 4
## Tormenta propia: daño (crece con las oleadas) y radio de cada rayo (píxeles)
const RELIC_STORM_DAMAGE := 80.0
const RELIC_STORM_RADIUS := 95.0
## Reacción en cadena: en qué parte de las muertes cercanas explota el zombi (0.25 = una de cada cuatro)
const RELIC_CHAIN_CHANCE := 0.25
## Reacción en cadena: daño (crece con las oleadas) y radio de cada explosión (píxeles)
const RELIC_CHAIN_DAMAGE := 45.0
const RELIC_CHAIN_RADIUS := 90.0
## Reacción en cadena: lo menos que pasa entre una explosión y la siguiente (segundos)
const RELIC_CHAIN_GAP := 0.14
## Tanque de sangre: cada cuántas bajas cercanas cura, y cuánta vida
const RELIC_BLOOD_KILLS := 5
const RELIC_BLOOD_HEAL := 1.0
## Corazón de hielo: cuánto dura el frío, cada cuánto puede saltar (segundos) y hasta dónde llega (píxeles)
const RELIC_ICE_TIME := 3.0
const RELIC_ICE_COOLDOWN := 7.0
const RELIC_ICE_RADIUS := 300.0
## Segundo aliento: con qué parte de la vida vuelve, y cuánto tiempo no recibe daño (segundos)
const RELIC_WIND_HEALTH := 0.5
const RELIC_WIND_GRACE := 3.0
## Segundo aliento: daño (crece con las oleadas) y radio de la explosión (píxeles)
const RELIC_WIND_DAMAGE := 150.0
const RELIC_WIND_RADIUS := 260.0
## Todo o nada: cuánto más pegan las armas, y qué parte de la vida máxima queda
const RELIC_ALL_IN_DAMAGE := 1.5
const RELIC_ALL_IN_HEALTH := 0.5
## Refinería: nafta que carga cada orbe de experiencia
const RELIC_REFINERY_FUEL := 0.4
## Cable pelado: daño cada vez (crece con las oleadas) y cada cuánto quema (segundos)
const RELIC_BOND_DAMAGE := 20.0
const RELIC_BOND_TICK := 0.2
## Cable pelado: hasta qué distancia del compañero se mantiene, y cuánto mide de ancho a cada lado (píxeles)
const RELIC_BOND_REACH := 620.0
const RELIC_BOND_WIDTH := 24.0
## Buena yunta: vida por segundo para los dos, y desde qué distancia (píxeles)
const RELIC_CREW_HEAL := 1.5
const RELIC_CREW_REACH := 340.0

# ---------- PREMIOS DE NIVEL (cuando ya no queda nada por conseguir)

## Arreglo rápido: qué parte de la vida recupera, y con cuánta vida o menos es el que se elige solo
const PRIZE_REPAIR_PART := 0.35
const PRIZE_REPAIR_BELOW := 0.65
## Bidón lleno: cuánta nafta carga, y con qué parte del tanque o menos es el que se elige solo
const PRIZE_FUEL_AMOUNT := 45.0
const PRIZE_FUEL_BELOW := 0.4
## Furia: cuánto más rápido disparan las armas, y cuánto dura (segundos)
const PRIZE_RAGE_RATE := 1.4
const PRIZE_RAGE_TIME := 12.0

# ---------- EVOLUCIÓN DE ARMAS

## Nivel en el que un arma evoluciona. Es también el último: después no se puede mejorar más
const EVOLUTION_WEAPON_LEVEL := 10
## Pistola, Mano de Dios: balas de más en cada disparo
const PISTOL_EVOLUTION_EXTRA_SHOTS := 1
## Pistola, Mano de Dios: daño de las balas de más (0.4 = 40 % de la principal)
const PISTOL_EVOLUTION_EXTRA_DAMAGE := 0.4
## Pistola, Mano de Dios: rebotes de más de la bala principal
const PISTOL_EVOLUTION_BOUNCES := 1
## Ametralladora, Tormenta de hielo: daño de cada una de las dos balas (0.75 = 75 % de la original)
const LMG_EVOLUTION_DAMAGE := 0.72
## Ametralladora, Tormenta de hielo: zombis que atraviesa cada bala
const LMG_EVOLUTION_PIERCE := 1
## Ametralladora, Tormenta de hielo: separación entre las dos balas (píxeles)
const LMG_EVOLUTION_GAP := 12.0
## Lanzagranadas, Lluvia de fuego: granadas chicas que suelta cada explosión
const GRENADE_EVOLUTION_CLUSTER_COUNT := 6
## Lanzagranadas, Lluvia de fuego: daño por segundo del fuego respecto del daño de la granada
const GRENADE_EVOLUTION_BURN_FACTOR := 0.15
## Lanzagranadas, Lluvia de fuego: cuánto siguen quemándose (segundos)
const GRENADE_EVOLUTION_BURN_TIME := 3.0
## Lanzallamas, Aliento del infierno: cuánto se multiplica el alcance
const FLAMETHROWER_EVOLUTION_RANGE_FACTOR := 1.25
## Lanzallamas, Aliento del infierno: daño fuera del cono original (0.12 = 12 %)
const FLAMETHROWER_EVOLUTION_SIDE_DAMAGE := 0.12
## Escopeta, Perdigonada total: perdigones que salen hacia atrás
const SHOTGUN_EVOLUTION_BACK_PELLETS := 6
## Francotirador, Rayo del juicio: cuánto se multiplica el daño de la bala
const SNIPER_EVOLUTION_DAMAGE_FACTOR := 1.2
## Francotirador, Rayo del juicio: daño de cada explosión respecto de la bala
const SNIPER_EVOLUTION_BLAST_DAMAGE := 0.7

# ---------- ESCALADO DE OLEADAS

## Factor de escalado de vida de enemigos por oleada
const WAVE_HEALTH_SCALING := 1.05
## Factor de escalado de velocidad de enemigos por oleada
const WAVE_SPEED_SCALING := 1.01
## Factor de escalado de daño de enemigos por oleada
const WAVE_DAMAGE_SCALING := 1.03
## Factor de escalado de XP de enemigos por oleada
const WAVE_XP_SCALING := 1.06
## Cada cuántas oleadas pega un salto la experiencia que dejan todos, jefes incluidos
const XP_STEP_WAVES := 5
## Cuánta más dan en cada salto (0.25 = 25 % más desde la oleada 5, 50 % desde la 10...)
const XP_STEP_BONUS := 0.25
## Desde qué oleada, además, la experiencia crece en cada una: ahí los niveles ya piden mucho y subir se hacía lento
const XP_LATE_WAVE := 10
## Cuánto se multiplica en cada oleada desde ahí (1.16 = 16 % más que en la anterior)
const XP_LATE_GROWTH := 1.16

# ---------- BONIFICACIONES DE NIVEL

## Combustible otorgado al subir de nivel
const LEVEL_UP_FUEL_BONUS := 2.0

# ---------- JEFES - GENERAL

## Cada cuántas oleadas vuelve cada jefe
const BOSS_REPEAT_WAVES := 10
## Cuánto se multiplica la vida de un jefe cada vez que vuelve
const BOSS_REPEAT_HEALTH := 1.6
## Cuánto se multiplica el daño de un jefe cada vez que vuelve
const BOSS_REPEAT_DAMAGE := 1.25
## Con qué parte de la vida un jefe se enfurece (0.5 = la mitad)
const BOSS_FURY_HEALTH := 0.5
## Cuánto más rápido camina un jefe furioso
const BOSS_FURY_SPEED := 1.35
## Zombis que llama un jefe al enfurecerse
const BOSS_FURY_HELP := 8
## Cuántas veces más seguido aparecen, en la oleada de un jefe, los zombis de su clase
const BOSS_KIN_FACTOR := 3.0
## Vida que suma además cada vez que vuelve, sin dar más experiencia (1.15 = 15 % más)
const BOSS_RANK_HEALTH := 1.15
## Nivel que se espera en cualquier oleada, antes de sumarle el de cada una: sirve para medir si el personaje está pasado de fuerza
const BOSS_LEVEL_BASE := 12.0
## Niveles de más que se esperan por cada oleada
const BOSS_LEVEL_PER_WAVE := 1.0
## Los que se suman por oleada desde XP_LATE_WAVE: casi toda la experiencia de más queda de ventaja para el jugador
const BOSS_LEVEL_LATE := 0.6
## Vida que suma un jefe por cada nivel del personaje por encima del esperado (0.04 = 4 %)
const BOSS_LEVEL_HEALTH := 0.04
## Lo máximo que se multiplica la vida de un jefe por el nivel del personaje
const BOSS_LEVEL_HEALTH_MAX := 2.0
## Cuánto menos descansa entre ataques cada vez que vuelve (0.07 = 7 %)
const BOSS_RANK_HASTE := 0.07
## Lo mínimo que descansa, por más veces que vuelva (0.6 = 60 %)
const BOSS_RANK_HASTE_MIN := 0.6
## Desde la segunda visita: cuánto dura sin recibir daño al enfurecerse (segundos)
const BOSS_FURY_GUARD := 1.6
## Con qué parte de la vida se transforma por segunda vez y estrena su último ataque, en todas las visitas (0.25 = un cuarto)
const BOSS_LAST_HEALTH := 0.25
## Cuánto dura la transformación: se queda quieto y no recibe daño (segundos)
const BOSS_LAST_GUARD := 1.5
## Cuánto más grande se ve transformado. Solo se ve: tocarlo sigue siendo igual de fácil o difícil
const BOSS_LAST_SIZE := 1.18
## Cuánto pasa entre un último ataque y el siguiente (segundos)
const BOSS_LAST_COOLDOWN := 3.0
## Lo que tira un jefe también aplasta zombis: qué parte de la vida pierde un mini jefe. Los comunes no la cuentan
const BOSS_CRUSH_ELITE := 0.15
## Experiencia por romper lo que un jefe deja clavado en el piso (torretas y capullos)
const XP_BOSS_THING := 10

# ---------- JEFE - EL APLASTADOR (BRUISER)

## Salud del Aplastador (muy alta)
const BRUISER_BOSS_HEALTH := 2000.0
## Velocidad del Aplastador (baja-media)
const BRUISER_BOSS_SPEED := 80.0
## Tamaño del Aplastador
const BRUISER_BOSS_SIZE := 74
## Daño por contacto del Aplastador (alto)
const BRUISER_BOSS_CONTACT_DAMAGE := 18.0
## Radio del golpe al caer del salto
const BRUISER_EARTHQUAKE_RADIUS := 130.0
## Daño del golpe al caer del salto
const BRUISER_EARTHQUAKE_DAMAGE := 20.0
## Cada cuánto salta y parte el piso (segundos)
const BRUISER_EARTHQUAKE_COOLDOWN := 3.6
## Velocidad de la carga frontal
const BRUISER_CHARGE_SPEED := 620.0
## Daño de la carga frontal
const BRUISER_CHARGE_DAMAGE := 26.0
## Duración de la carga (segundos)
const BRUISER_CHARGE_DURATION := 1.3
## Cooldown de la carga (segundos)
const BRUISER_CHARGE_COOLDOWN := 3.6
## Distancia mínima para activar carga
const BRUISER_CHARGE_MIN_DISTANCE := 150.0
## XP otorgado por el Aplastador
const XP_BRUISER_BOSS := 400
## Cuánto avisa antes de embestir (segundos)
const BRUISER_AIM_TIME := 0.75
## Embestidas seguidas cuando está furioso
const BRUISER_FURY_CHARGES := 3
## Primera oleada en la que aparece el Aplastador
const BRUISER_BOSS_WAVE := 5
## Cuánto camina, como mínimo, entre un ataque y otro (segundos)
const BRUISER_BREATHER := 0.5
## Desde cuán lejos salta y parte el piso
const BRUISER_SLAM_RANGE := 430.0
## Grietas de cada salto: una va hacia cada camioneta y las demás se reparten. Suma una furioso y una más por cada visita, hasta dos
const BRUISER_RIFTS := 3
## Grietas: hasta dónde llegan
const BRUISER_RIFT_LENGTH := 640.0
## Grietas: qué tan rápido se abren, desde sus pies hacia afuera
const BRUISER_RIFT_SPEED := 950.0
## Grietas: daño al abrirse, y a cuánta distancia
const BRUISER_RIFT_DAMAGE := 18.0
const BRUISER_RIFT_WIDTH := 52.0
## Grietas: cuánto quedan abiertas (segundos)
const BRUISER_RIFT_TIME := 5.0
## Grietas abiertas: daño cada 0,8 segundos al que se queda encima, y a cuánta distancia
const BRUISER_RIFT_BURN := 6.0
const BRUISER_RIFT_EDGE := 24.0
## Auto que tira: cada cuánto (segundos)
const BRUISER_CAR_COOLDOWN := 6.0
## Auto: desde qué distancia lo tira, y hasta dónde llega
const BRUISER_CAR_MIN_DISTANCE := 230.0
const BRUISER_CAR_RANGE := 950.0
## Auto: cuánto lo tiene levantado antes de tirarlo (segundos)
const BRUISER_LIFT_TIME := 1.1
## Auto: cuánto tarda en caer (segundos)
const BRUISER_CAR_FLIGHT := 0.6
## Auto: cuánto sigue dando vuelcos después de caer (píxeles), y en cuánto tiempo
const BRUISER_CAR_ROLL := 380.0
const BRUISER_CAR_ROLL_TIME := 0.8
## Auto: daño, y a cuánta distancia
const BRUISER_CAR_DAMAGE := 24.0
const BRUISER_CAR_REACH := 66.0
## Desde la segunda visita, quiebres que deja la embestida: radio
const BRUISER_CRACK_RADIUS := 70.0
## Quiebres de la embestida: cuánto tardan en reventar (segundos)
const BRUISER_CRACK_FUSE := 1.0
## Quiebres de la embestida: daño
const BRUISER_CRACK_DAMAGE := 9.0
## Quiebres de la embestida: píxeles entre una y la siguiente
const BRUISER_CRACK_GAP := 150.0
## Último ataque, corrida que rebota en los bordes: cuánto muestra el recorrido antes de salir (segundos)
const BRUISER_ROUTE_AIM := 1.2
## Corrida que rebota: velocidad
const BRUISER_ROUTE_SPEED := 780.0
## Corrida que rebota: píxeles que recorre en total
const BRUISER_ROUTE_LENGTH := 2700.0
## Corrida que rebota: daño cada vez que pasa por encima
const BRUISER_ROUTE_DAMAGE := 22.0
## Corrida que rebota: a cuánta distancia del centro de la franja lastima
const BRUISER_ROUTE_REACH := 62.0
## Corrida que rebota: lo menos que se inclina al rebotar, para que no vaya y vuelva por la misma línea (grados)
const BRUISER_ROUTE_TILT := 24.0

# ---------- JEFE - EL INFECTADOR (INFECTOR)

## Salud del Infectador (media-alta)
const INFECTOR_BOSS_HEALTH := 5500.0
## Velocidad del Infectador (media)
const INFECTOR_BOSS_SPEED := 58.0
## Tamaño del Infectador
const INFECTOR_BOSS_SIZE := 66
## Daño por contacto del Infectador (medio)
const INFECTOR_BOSS_CONTACT_DAMAGE := 16.0
## Radio de la nube tóxica periódica
const INFECTOR_TOXIC_CLOUD_RADIUS := 100.0
## Daño de la nube tóxica en cada tick
const INFECTOR_TOXIC_CLOUD_DAMAGE := 3.0
## Intervalo de tick de la nube tóxica (segundos)
const INFECTOR_TOXIC_TICK_RATE := 0.5
## Radio de la bomba química
const INFECTOR_CHEMICAL_BOMB_RADIUS := 70.0
## Duración de la poza tóxica (segundos)
const INFECTOR_TOXIC_POOL_DURATION := 6.0
## Daño de la poza tóxica en cada tick
const INFECTOR_TOXIC_POOL_DAMAGE := 4.0
## Cooldown de la bomba química (segundos)
const INFECTOR_BOMB_COOLDOWN := 2.4
## Desde cuán lejos tira bombas químicas
const INFECTOR_BOMB_RANGE := 620.0
## Cuánto tarda en caer una bomba química (segundos)
const INFECTOR_BOMB_FUSE := 0.7
## Bombas químicas a la vez cuando está furioso
const INFECTOR_FURY_BOMBS := 3
## Radio de la explosión final al morir
const INFECTOR_DEATH_EXPLOSION_RADIUS := 140.0
## Daño de la explosión final
const INFECTOR_DEATH_EXPLOSION_DAMAGE := 30.0
## XP otorgado por el Infectador
const XP_INFECTOR_BOSS := 750
## Primera oleada en la que aparece el Infectador
const INFECTOR_BOSS_WAVE := 10
## Contagio: cada cuánto le tira el parásito a una camioneta (segundos), y desde cuán lejos
const INFECTOR_CONTAGION_COOLDOWN := 10.5
const INFECTOR_CONTAGION_RANGE := 850.0
## Contagio: cuánto lo lleva encima hasta que se despega (segundos)
const INFECTOR_FEVER_TIME := 5.0
## Contagio: a qué distancia se lo pega a una compañera
const INFECTOR_CONTAGION_REACH := 150.0
## Parásito que se despegó: cuánto tarda en reventar en el piso (segundos)
const INFECTOR_SPORE_FUSE := 1.35
## Parásito: radio y daño del estallido. A los zombis comunes los mata
const INFECTOR_SPORE_RADIUS := 145.0
const INFECTOR_SPORE_DAMAGE := 26.0
## Capullos: cada cuánto los pone (segundos)
const INFECTOR_COCOON_COOLDOWN := 13.0
## Capullos: cuántos. Suma uno por cada compañero y uno más furioso, hasta cinco
const INFECTOR_COCOONS := 2
## Capullos: a qué distancia de él caen, cuánto tardan (segundos), y radio y daño al caer
const INFECTOR_COCOON_SPREAD := 260.0
const INFECTOR_COCOON_FUSE := 0.9
const INFECTOR_COCOON_REACH := 55.0
const INFECTOR_COCOON_DAMAGE := 8.0
## Capullos: cuánto tardan en nacer (segundos), y cuántos zombis salen (uno es escupidor)
const INFECTOR_COCOON_TIME := 7.0
const INFECTOR_COCOON_BROOD := 4
## Capullos: cuánto aguantan, como parte de la vida entera del Infectador, y tamaño
const INFECTOR_COCOON_HEALTH := 0.025
const INFECTOR_COCOON_SIZE := 58
## Desde la segunda visita, una de cada cuántas tandas es un cerco de bombas alrededor
const INFECTOR_RING_EVERY := 4
## Cerco: en cuántos lugares se reparte (uno queda libre para salir)
const INFECTOR_RING_PLACES := 6
## Cerco: a qué distancia caen las bombas
const INFECTOR_RING_RADIUS := 175.0
## Último ataque, chorros de ácido que giran a su alrededor: cuántos
const INFECTOR_ARMS := 3
## Chorros: cuánto avisan antes de salir (segundos)
const INFECTOR_ARMS_AIM := 1.1
## Chorros: cuánto giran (segundos)
const INFECTOR_ARMS_TIME := 4.0
## Chorros: qué tan rápido giran (grados por segundo)
const INFECTOR_ARMS_TURN := 42.0
## Chorros: gotas de cada uno (dos seguidas faltan: es el hueco para pasar)
const INFECTOR_ARMS_DROPS := 8
## Chorros: distancia entre una gota y la siguiente, y radio de cada una
const INFECTOR_ARMS_GAP := 62.0
const INFECTOR_ARMS_RADIUS := 36.0
## Chorros: daño de cada toque, y cuánto tarda en poder volver a tocar (segundos)
const INFECTOR_ARMS_DAMAGE := 13.0
const INFECTOR_ARMS_WAIT := 0.9

# ---------- JEFE - EL ACECHADOR (STALKER)

## Salud del Acechador
const STALKER_BOSS_HEALTH := 4400.0
## Velocidad del Acechador (alta para un jefe)
const STALKER_BOSS_SPEED := 96.0
## Tamaño del Acechador
const STALKER_BOSS_SIZE := 60
## Daño por contacto del Acechador
const STALKER_BOSS_CONTACT_DAMAGE := 14.0
## Desde cuán lejos salta
const STALKER_LEAP_RANGE := 560.0
## Daño al caer
const STALKER_LEAP_DAMAGE := 22.0
## A cuánta distancia de donde cae lastima
const STALKER_LEAP_RADIUS := 105.0
## Cuánto apunta antes de saltar (segundos)
const STALKER_AIM_TIME := 0.7
## Cuánto dura el salto (segundos)
const STALKER_LEAP_TIME := 0.55
## Altura del salto, en píxeles
const STALKER_LEAP_HEIGHT := 150.0
## Cuánto queda agotado después de saltar (segundos)
const STALKER_TIRED_TIME := 1.0
## Cada cuánto vuelve a saltar (segundos)
const STALKER_LEAP_COOLDOWN := 3.0
## Saltos seguidos cuando está furioso
const STALKER_FURY_LEAPS := 3
## Qué parte del tiempo de apuntar usa en los saltos encadenados
const STALKER_FURY_AIM := 0.75
## Cada cuánto aúlla (segundos)
const STALKER_HOWL_COOLDOWN := 11.0
## Saltadores que llegan con cada aullido
const STALKER_HOWL_COUNT := 3
## XP otorgado por el Acechador
const XP_STALKER_BOSS := 550
## Primera oleada en la que aparece el Acechador
const STALKER_BOSS_WAVE := 8
## Cacería: cada cuánto se esconde (segundos), y desde cuán lejos
const STALKER_HUNT_COOLDOWN := 6.5
const STALKER_HUNT_RANGE := 800.0
## Cacería: cuánto da vueltas escondido antes de atacar (segundos)
const STALKER_HUNT_TIME := 3.2
## Cacería: a qué distancia de su presa da vueltas, qué tan rápido la alcanza y qué tan rápido gira
const STALKER_HUNT_REACH := 270.0
const STALKER_HUNT_SPEED := 340.0
const STALKER_HUNT_TURN := 135.0
## Cacería: desde qué distancia lo descubre una camioneta que se le tira encima
const STALKER_HUNT_FIND := 100.0
## Escondido: qué parte del daño le llega. Descubierto: cuánto más daño recibe, y cuánto queda atontado (segundos)
const STALKER_HIDDEN_DAMAGE := 0.4
const STALKER_CAUGHT_DAMAGE := 1.6
const STALKER_CAUGHT_TIME := 2.6
## Zarpazo por la espalda: desde qué distancia aparece y cuánto avisa (segundos); los que siguen avisan esta parte de eso
const STALKER_LURK_REACH := 270.0
const STALKER_LURK_TIME := 0.95
const STALKER_LURK_HASTE := 0.85
## Zarpazo por la espalda: cuánto recorre, en cuánto tiempo, daño y a cuánta distancia
const STALKER_POUNCE_LENGTH := 580.0
const STALKER_POUNCE_TIME := 0.24
const STALKER_POUNCE_DAMAGE := 24.0
const STALKER_POUNCE_WIDTH := 54.0
## Desde la segunda visita, saltos seguidos aunque no esté furioso
const STALKER_RANK_LEAPS := 2
## Desde la segunda visita, zarpazos que revientan alrededor de donde cayó: cuántos
const STALKER_CLAW_COUNT := 4
## Zarpazos: a qué distancia de donde cayó
const STALKER_CLAW_REACH := 165.0
## Zarpazos: radio
const STALKER_CLAW_RADIUS := 60.0
## Zarpazos: cuánto avisan (segundos)
const STALKER_CLAW_FUSE := 0.8
## Zarpazos: daño
const STALKER_CLAW_DAMAGE := 9.0
## Desde la segunda visita, sombras que saltan con él: cuántas
const STALKER_SHADOW_COUNT := 3
## Sombras: a qué distancia de la camioneta caen
const STALKER_SHADOW_REACH := 215.0
## Sombras: segundos entre una caída y la siguiente
const STALKER_SHADOW_GAP := 0.35
## Sombras: radio
const STALKER_SHADOW_RADIUS := 85.0
## Sombras: daño
const STALKER_SHADOW_DAMAGE := 11.0
## Último ataque, se divide en copias que rodean la camioneta y pega una sola: cuántas se ven, contándolo a él
const STALKER_SPLIT_COPIES := 5
## Copias: cuántas veces seguidas lo hace
const STALKER_SPLIT_ROUNDS := 3
## Copias: a qué distancia aparecen
const STALKER_SPLIT_REACH := 270.0
## Copias: cuánto pasa hasta que se delata el verdadero (segundos)
const STALKER_SPLIT_HIDE := 0.7
## Copias: cuánto avisa el verdadero antes de cruzar (segundos)
const STALKER_SPLIT_AIM := 0.7
## Copias: cuánto tarda en cruzar (segundos)
const STALKER_SPLIT_DASH := 0.22
## Copias: daño, y a cuánta distancia del centro de la franja lastima
const STALKER_SPLIT_DAMAGE := 18.0
const STALKER_SPLIT_WIDTH := 48.0

# ---------- JEFE - EL CHATARRERO (SCRAPPER)

## Salud del Chatarrero
const SCRAPPER_BOSS_HEALTH := 5000.0
## Velocidad del Chatarrero (baja)
const SCRAPPER_BOSS_SPEED := 54.0
## Tamaño del Chatarrero
const SCRAPPER_BOSS_SIZE := 72
## Daño por contacto del Chatarrero
const SCRAPPER_BOSS_CONTACT_DAMAGE := 18.0
## Qué parte del daño le llega mientras conserva las chapas
const SCRAPPER_ARMOR := 0.75
## Desde cuán lejos tira
const SCRAPPER_THROW_RANGE := 640.0
## Cuánto apunta antes de tirar (segundos)
const SCRAPPER_AIM_TIME := 0.75
## Cada cuánto tira (segundos)
const SCRAPPER_THROW_COOLDOWN := 2.4
## Cuánto queda quieto después de tirar (segundos)
const SCRAPPER_TIRED_TIME := 0.5
## Pedazos de cada abanico
const SCRAPPER_FAN_SHOTS := 5
## Qué tan abierto es el abanico (grados)
const SCRAPPER_FAN_ANGLE := 64.0
## Pedazos de la ronda que sale para todos lados
const SCRAPPER_RING_SHOTS := 12
## Una de cada cuántas tandas es una ronda
const SCRAPPER_RING_EVERY := 3
## Velocidad de cada pedazo
const SCRAPPER_SHOT_SPEED := 270.0
## Daño de cada pedazo
const SCRAPPER_SHOT_DAMAGE := 8.0
## Cuánto vuela cada pedazo antes de caer (segundos)
const SCRAPPER_SHOT_TIME := 3.0
## XP otorgado por el Chatarrero
const XP_SCRAPPER_BOSS := 900
## Primera oleada en la que aparece el Chatarrero
const SCRAPPER_BOSS_WAVE := 13
## Chatarra tirada: cuánto queda clavada en el piso esperando el imán (segundos)
const SCRAPPER_SCRAP_TIME := 12.0
## Imán que la hace volver: cada cuánto lo prende (segundos), y cuántos pedazos tiene que haber
const SCRAPPER_RECALL_COOLDOWN := 7.0
const SCRAPPER_RECALL_MIN := 5
## Imán que la hace volver: cuánto avisa y cuánto se queda plantado mientras vuelve (segundos)
const SCRAPPER_RECALL_AIM := 1.0
const SCRAPPER_RECALL_TIME := 1.3
## Chatarra que vuelve: velocidad y daño
const SCRAPPER_RECALL_SPEED := 560.0
const SCRAPPER_RECALL_DAMAGE := 11.0
## Torretas: cada cuánto arma una por camioneta (segundos)
const SCRAPPER_BUILD_COOLDOWN := 11.0
## Torretas: cuántas puede tener. Suma una por cada compañero y una más furioso, hasta cinco
const SCRAPPER_TURRETS := 2
## Torretas: a qué distancia de la camioneta caen, cuánto avisan (segundos) y a cuánta distancia lastiman al caer
const SCRAPPER_TURRET_GAP := 250.0
const SCRAPPER_TURRET_FUSE := 0.9
const SCRAPPER_TURRET_REACH := 58.0
## Torretas: cuánto aguantan, como parte de la vida entera del Chatarrero, tamaño y daño por tocarlas
const SCRAPPER_TURRET_HEALTH := 0.03
const SCRAPPER_TURRET_SIZE := 56
const SCRAPPER_TURRET_CONTACT_DAMAGE := 8.0
## Torretas: cada cuánto tira cada una, cuánto avisa con la mira (segundos), velocidad y alcance de lo que tira
const SCRAPPER_TURRET_COOLDOWN := 2.8
const SCRAPPER_TURRET_AIM := 0.75
const SCRAPPER_TURRET_SHOT_SPEED := 460.0
const SCRAPPER_TURRET_RANGE := 640.0
## Desde la segunda visita, una de cada cuántas tandas es una espiral
const SCRAPPER_SPIRAL_EVERY := 4
## Espiral: brazos
const SCRAPPER_SPIRAL_ARMS := 3
## Espiral: pedazos de cada brazo
const SCRAPPER_SPIRAL_SHOTS := 7
## Espiral: segundos entre un pedazo y el siguiente
const SCRAPPER_SPIRAL_GAP := 0.13
## Espiral: cuánto gira entre un pedazo y el siguiente (grados)
const SCRAPPER_SPIRAL_TURN := 15.0
## Desde la tercera visita, se cubre de chapas otra vez al quedarle esta parte de la vida
const SCRAPPER_PLATES_HEALTH := 0.3
## Chapas nuevas: cuánto aguantan, como parte de su vida entera
const SCRAPPER_PLATES_AMOUNT := 0.08
## Último ataque, imán que arrastra a las camionetas y al final revienta: cuánto avisa (segundos)
const SCRAPPER_MAGNET_AIM := 0.8
## Imán: cuánto dura (segundos)
const SCRAPPER_MAGNET_TIME := 2.8
## Imán: píxeles por segundo que arrastra. Menos de lo que anda el más lento, para que siempre se pueda salir
const SCRAPPER_MAGNET_PULL := 80.0
## Imán: radio y daño del estallido del final
const SCRAPPER_MAGNET_RADIUS := 170.0
const SCRAPPER_MAGNET_DAMAGE := 22.0
## Chapas que caen mientras tira el imán: cada cuánto (segundos)
const SCRAPPER_DROP_GAP := 0.42
## Chapas que caen: cuánto avisan (segundos), radio y daño
const SCRAPPER_DROP_FUSE := 0.85
const SCRAPPER_DROP_RADIUS := 58.0
const SCRAPPER_DROP_DAMAGE := 10.0
## Chapas que caen: una de cada dos cae hasta a esta distancia de la camioneta, y la otra encima
const SCRAPPER_DROP_SPREAD := 150.0

# ---------- EN EQUIPO

## Zombis de más por cada compañero (0.75 = con dos camionetas vienen 75 % más)
const COOP_ENEMIES := 0.6
## Cuánto más se endurecen los zombis en cada oleada por cada compañero (0.03 = 3 % más de vida por oleada)
const COOP_WAVE_HEALTH := 0.02
## Tope de zombis a la vez en equipo: la arena es más grande
const COOP_MAX_ENEMIES := 225
## A qué distancia del borde de la pantalla de alguno aparecen los zombis en equipo: afuera, pero cerca (píxeles)
const COOP_ARRIVAL_GAP := 70.0
## Más lejos que esto de todas las camionetas, un zombi que nadie ve vuelve a entrar por un lugar más cercano (píxeles)
const COOP_RECALL_DISTANCE := 950.0
## Vida de más del Sereno por cada compañero (1.0 = con dos camionetas, el doble)
const COOP_BOSS_HEALTH := 0.8
## Vida de más de los jefes de ronda por cada compañero (1.5 = con dos camionetas, dos veces y media)
const COOP_ROUND_BOSS_HEALTH := 1.5
## Desde qué distancia se levanta a un compañero caído
const COOP_REPAIR_REACH := 150.0
## Cuánto hay que quedarse cerca para levantarlo (segundos)
const COOP_REPAIR_TIME := 4.0
## Con qué parte del blindaje vuelve (0.4 = 40 %)
const COOP_REPAIR_HEALTH := 0.4
## Cuánto tiempo no recibe daño recién levantado (segundos)
const COOP_REPAIR_GRACE := 2.0
## Cuánto tiempo hay para elegir una mejora jugando en equipo (segundos)
const COOP_CHOICE_TIME := 15.0

# ---------- MISIONES

## Cuánto tarda en salir la primera misión (segundos)
const MISSION_FIRST_WAIT := 30.0
## Descanso entre una misión y la siguiente (segundos)
const MISSION_WAIT := 30.0
## Lo que se le puede sumar a esa espera, al azar (segundos)
const MISSION_WAIT_EXTRA := 25.0
## Respiro después de un evento, una misión o un jefe: antes de esto no empieza otra cosa (segundos)
const CALM_TIME := 8.0
## Tiempo límite para cumplir cada misión (segundos)
const MISSION_TIME := 75.0
## Zombis que pide matar en la primera oleada
const MISSION_KILLS := 25.0
## Zombis de más que pide por cada oleada
const MISSION_KILLS_PER_WAVE := 4.0
## Zombis pesados que pide matar en la primera oleada
const MISSION_HUNT := 3.0
## Zombis pesados de más que pide por cada oleada
const MISSION_HUNT_PER_WAVE := 0.5
## Desde qué oleada puede pedir zombis pesados
const MISSION_HUNT_WAVE := 4
## Orbes que pide juntar en la primera oleada
const MISSION_ORBS := 20.0
## Orbes de más que pide por cada oleada
const MISSION_ORBS_PER_WAVE := 3.0
## Cuánto hay que aguantar sin recibir golpes en la primera oleada (segundos; suma 1 por oleada)
const MISSION_SURVIVE := 15.0
## Cuánto hay que defender la zona en la primera oleada (segundos; suma 1 por oleada)
const MISSION_ZONE_HOLD := 15.0
## Lo máximo que se pide aguantar o defender (segundos)
const MISSION_HOLD_MAX := 30.0
## Radio de la zona a defender en píxeles
const MISSION_ZONE_RADIUS := 170.0
## Distancia de la zona a los bordes del mapa en píxeles
const MISSION_ZONE_MARGIN := 230.0
## Lo más cerca de la camioneta que aparece la zona en píxeles
const MISSION_ZONE_NEAR := 350.0
## Lo más lejos de la camioneta que aparece la zona en píxeles
const MISSION_ZONE_FAR := 900.0
## Cuánto más se pide por cada compañero en las misiones de matar y de juntar (0.6 = 60 % más). Las de tiempo no cambian
const MISSION_CREW_GROWTH := 0.6
## Premio de experiencia, como parte de un nivel entero (0.35 = 35 %)
const MISSION_XP_SHARE := 0.35
## Premio de blindaje
const MISSION_REPAIR := 30.0
## Premio de combustible
const MISSION_FUEL := 15.0
## Premio de daño: cuánto más pegan las armas (1.5 = 50 % más)
const MISSION_DAMAGE := 1.5
## Premio de cadencia: cuánto más rápido disparan (1.5 = 50 % más)
const MISSION_RATE := 1.5
## Cuánto duran los premios de daño y de cadencia (segundos)
const MISSION_BOOST_TIME := 20.0
## Premio de escudo: cuánto tiempo no se recibe daño (segundos)
const MISSION_SHIELD_TIME := 6.0
## Premio de ralentización: cuánto tiempo va lenta toda la horda (segundos)
const MISSION_SLOW_TIME := 9.0
## Premio de bombardeo: cuántas bombas caen
const MISSION_BOMBS := 10
## Premio de bombardeo: daño de cada bomba (crece con las oleadas)
const MISSION_BOMB_DAMAGE := 130.0
## Premio de bombardeo: radio de cada bomba (píxeles)
const MISSION_BOMB_RADIUS := 115.0
## Puntos por los que hay que pasar en la primera oleada
const MISSION_ROUTE := 3.0
## Puntos de más por cada oleada
const MISSION_ROUTE_PER_WAVE := 0.25
## A qué distancia cuenta haber llegado a un punto (píxeles)
const MISSION_ROUTE_RADIUS := 85.0
## El marcado: cuántas veces más vida tiene que un zombi lento
const MISSION_TARGET_HEALTH := 5.0
## El marcado: cuántas veces más rápido va
const MISSION_TARGET_SPEED := 1.7

# ---------- EVENTOS

## Cuánto tarda en llegar el primer evento (segundos)
const EVENT_FIRST_WAIT := 50.0
## Descanso entre un evento y el siguiente (segundos)
const EVENT_WAIT := 45.0
## Lo que se le puede sumar a esa espera, al azar (segundos)
const EVENT_WAIT_EXTRA := 35.0
## Cuánto dura un evento (segundos)
const EVENT_TIME := 20.0
## Furia: cuánto más pegan las armas (1.35 = 35 % más)
const EVENT_FRENZY_WEAPONS := 1.35
## Furia: cuánto más pegan los zombis
const EVENT_FRENZY_DAMAGE := 1.5
## Todo acelerado: cuánto más rápido van los zombis
const EVENT_RUSH_SPEED := 1.2
## Todo acelerado: cuánto más rápido van los vehículos y disparan las armas
const EVENT_RUSH_TRUCK := 1.2
## Tormenta: cada cuánto cae un rayo (segundos)
const EVENT_STORM_INTERVAL := 0.7
## Tormenta: cuánto avisa el piso antes de cada rayo (segundos)
const EVENT_STORM_WARNING := 1.1
## Tormenta: radio de cada rayo (píxeles)
const EVENT_STORM_RADIUS := 95.0
## Tormenta: daño de cada rayo a un vehículo
const EVENT_STORM_DAMAGE := 16.0
## Tormenta: daño de cada rayo a los zombis (crece con las oleadas)
const EVENT_STORM_ZOMBIE_DAMAGE := 80.0
## Estampida: tandas de zombis rápidos, cada una por un costado distinto
const EVENT_STAMPEDE_GROUPS := 5
## Estampida: segundos entre una tanda y la otra
const EVENT_STAMPEDE_GAP := 2.0
## Estampida: zombis que trae cada tanda
const EVENT_STAMPEDE_COUNT := 24
## Estampida: zombis de más en cada tanda, por cada oleada
const EVENT_STAMPEDE_PER_WAVE := 1.0
## Estampida: cuánta vida tienen, comparados con los rápidos de siempre
const EVENT_STAMPEDE_HEALTH := 0.4
## Estampida: cuánto se multiplica la experiencia mientras dura
const EVENT_STAMPEDE_XP := 1.2
## Estampida: uno de cada tantos es un escupidor, desde SPITTER_MIN_WAVE. Deja lo mismo que un rápido
const EVENT_STAMPEDE_SPITTER_EVERY := 10
## Muralla: desde qué oleada puede venir
const EVENT_SHIELDS_MIN_WAVE := ARMORED_MIN_WAVE
## Muralla: tandas de zombis con escudo, y segundos entre una y la otra
const EVENT_SHIELDS_GROUPS := 3
const EVENT_SHIELDS_GAP := 4.0
## Muralla: cuántos trae cada tanda, y cuántos de más por cada oleada
const EVENT_SHIELDS_COUNT := 4
const EVENT_SHIELDS_PER_WAVE := 0.05
## Muralla: vida, velocidad y daño, comparados con el blindado normal. El escudo baja más que la vida, y es siempre el de chapa
const EVENT_SHIELDS_HEALTH := 0.5
const EVENT_SHIELDS_SPEED := 1.25
const EVENT_SHIELDS_DAMAGE := 0.7
## Muralla: la experiencia de cada uno (el blindado normal deja XP_ARMORED_ZOMBIE)
const EVENT_SHIELDS_XP := 20
## Muralla: cuánto se separan uno del otro en la fila (píxeles)
const EVENT_SHIELDS_SPREAD := 64.0
## Suministros: cuánta chatarra cae junta
const EVENT_SUPPLIES := 3
## Suministros: zombis que los cuidan
const EVENT_SUPPLIES_GUARDS := 8
## Suministros: zombis de más por cada oleada
const EVENT_SUPPLIES_GUARDS_PER_WAVE := 0.8
## Suministros: a qué distancia de la chatarra aparecen, como poco y como mucho (píxeles)
const EVENT_SUPPLIES_GUARDS_NEAR := 150.0
const EVENT_SUPPLIES_GUARDS_FAR := 300.0
## Suministros: lo más cerca de un vehículo que puede aparecer uno (píxeles)
const EVENT_SUPPLIES_GUARDS_GAP := 220.0
## Camiones sin frenos: cada cuánto pasa uno (segundos), y con cuánta anticipación se marca su franja
const EVENT_RUNAWAY_INTERVAL := 2.6
const EVENT_RUNAWAY_WARNING := 1.5
## Camiones sin frenos: a qué velocidad cruzan y qué ancho ocupan (píxeles)
const EVENT_RUNAWAY_SPEED := 1500.0
const EVENT_RUNAWAY_WIDTH := 150.0
## Camiones sin frenos: cuánto le sacan a una camioneta, y a un zombi (crece con las oleadas)
const EVENT_RUNAWAY_DAMAGE := 26.0
const EVENT_RUNAWAY_ZOMBIE_DAMAGE := 260.0
## Zona caliente: cuánto más rápido se dispara adentro, y hasta dónde llega (píxeles)
const EVENT_HOTSPOT_RATE := 1.6
const EVENT_HOTSPOT_RADIUS := 230.0

# ---------- MINI JEFES (zombis de los difíciles, más grandes, más fuertes y con más premio)

## Desde qué oleada aparecen. En las de un jefe no salen
const ELITE_MIN_WAVE := 6
## Cada cuántas oleadas viene uno más
const ELITE_WAVES_PER_EXTRA := 6
## Cuántos mini jefes puede haber a la vez: los demás esperan a que caiga uno, y si la oleada termina antes no vienen
const ELITE_MAX_ALIVE := 2
## Cuántas veces más vida tienen que uno común de su tipo
const ELITE_HEALTH := 6.0
## Cuánto más pegan
const ELITE_DAMAGE := 1.5
## Cuánto más rápido van
const ELITE_SPEED := 1.18
## Cuánto más grandes son
const ELITE_SIZE := 1.5
## Cuántas veces más experiencia dejan
const ELITE_XP := 8.0
## Cuántas veces más zombis salen del portador gigante
const ELITE_BROOD := 2
## En cuántos orbes la dejan
const ELITE_ORBS := 7
## Cuánta chatarra para reparar dejan, además
const ELITE_SCRAP := 1
## Cuántas veces más cura la bruja gigante
const ELITE_HEAL := 1.5
## Al rompérsele el escudo, el blindado gigante golpea a las camionetas que estén más cerca que esto (píxeles)
const ELITE_SHOCK_RADIUS := 130.0
## Qué parte de su golpe de contacto pega ahí
const ELITE_SHOCK_DAMAGE := 0.5
## Su ataque propio: cuánto esperan antes del primero y entre uno y otro (segundos)
const ELITE_ATTACK_FIRST := 1.5
const ELITE_ATTACK_WAIT := 9.0
## Embestida del blindado: desde qué distancia, cuánto avisa, cuánto recorre, a qué velocidad y cuántas veces su golpe
const ELITE_CHARGE_RANGE := 400.0
const ELITE_CHARGE_WARNING := 0.9
const ELITE_CHARGE_LENGTH := 460.0
const ELITE_CHARGE_SPEED := 620.0
const ELITE_CHARGE_DAMAGE := 1.0
## Después de embestir queda clavado este tiempo: es el momento de rodearlo (segundos)
const ELITE_CHARGE_REST := 1.0
## Escupida del portador: tres bombas de ácido. Desde qué distancia, cuánto tardan, su radio, cuánto se abren y cuántas veces su golpe
const ELITE_ACID_RANGE := 440.0
const ELITE_ACID_WARNING := 1.1
const ELITE_ACID_RADIUS := 62.0
const ELITE_ACID_GAP := 125.0
const ELITE_ACID_DAMAGE := 0.6
## Maldición de la bruja: un círculo donde está la camioneta. Desde qué distancia, cuánto tarda, su radio y cuántas veces su golpe
const ELITE_HEX_RANGE := 620.0
const ELITE_HEX_WARNING := 1.3
const ELITE_HEX_RADIUS := 110.0
const ELITE_HEX_DAMAGE := 1.0
## A la camioneta que agarra la deja engrillada: cuánto dura (segundos) y a qué parte de su velocidad anda. La chapa reactiva la salva
const ELITE_HEX_TIME := 3.0
const ELITE_HEX_SPEED := 0.6
## El saltador encadena tantos saltos, y entre uno y otro se agazapa este tiempo (segundos)
const ELITE_LEAPS := 3
const ELITE_LEAP_CROUCH := 0.4
## Los que solo existen como mini jefes. Los números de vida, velocidad y golpe son antes de ELITE_HEALTH, ELITE_SPEED y
## ELITE_DAMAGE. Desde qué oleada viene cada uno, y cuánto miden
const BUTCHER_MIN_WAVE := 6
const ELECTRICIAN_MIN_WAVE := 7
const DIGGER_MIN_WAVE := 9
const SOLO_SIZE := 36
## Carnicero: vida, velocidad y golpe
const BUTCHER_HEALTH := 130.0
const BUTCHER_SPEED := 58.0
const BUTCHER_DAMAGE := 16.0
## Su gancho: desde qué distancia lo tira, cuánto avisa, hasta dónde llega, a qué velocidad, su tamaño y cuántas veces su golpe
const HOOK_RANGE := 430.0
const HOOK_WARNING := 0.85
const HOOK_LENGTH := 480.0
const HOOK_SPEED := 900.0
const HOOK_SIZE := 22.0
const HOOK_DAMAGE := 0.4
## Si agarra: con cuánta fuerza arrastra (píxeles por segundo), cuánto como mucho (segundos) y a qué distancia la deja
const HOOK_PULL := 430.0
const HOOK_PULL_TIME := 1.1
const HOOK_END_GAP := 95.0
## Después baja la cuchilla: cuánto avisa, hasta dónde llega y cuántas veces su golpe
const HOOK_CLEAVE_WARNING := 0.75
const HOOK_CLEAVE_RADIUS := 130.0
const HOOK_CLEAVE_DAMAGE := 1.3
## Electricista: vida, velocidad y golpe
const ELECTRICIAN_HEALTH := 85.0
const ELECTRICIAN_SPEED := 62.0
const ELECTRICIAN_DAMAGE := 12.0
## Su cerco: desde qué distancia, cuánto avisa y cuánto dura prendido
const FENCE_RANGE := 480.0
const FENCE_WARNING := 1.2
const FENCE_TIME := 5.0
## De cuánto a cuánto se achica (píxeles; al final aprieta al que se quedó adentro), qué tan rápido gira y cada cuánto cambia el lado apagado (segundos)
const FENCE_RADIUS := 250.0
const FENCE_RADIUS_END := 36.0
const FENCE_SPIN := 0.35
const FENCE_SWITCH := 1.6
## Qué tan cerca hay que estar para que agarre, cuántas veces su golpe y cada cuánto vuelve a pegar
const FENCE_REACH := 20.0
const FENCE_DAMAGE := 0.7
const FENCE_GRAZE := 0.7
## Sepulturero: vida, velocidad y golpe
const DIGGER_HEALTH := 95.0
const DIGGER_SPEED := 64.0
const DIGGER_DAMAGE := 14.0
## Cuando cava: desde qué distancia, cuánto tarda en hundirse, cuánto corre bajo tierra como mucho y a qué velocidad
const DIG_RANGE := 560.0
const DIG_SINK_TIME := 0.6
const DIG_RUN_TIME := 1.8
const DIG_SPEED := 390.0
## Al salir: cuánto avisa, hasta dónde llega y cuántas veces su golpe
const DIG_RISE_WARNING := 0.85
const DIG_RADIUS := 105.0
const DIG_DAMAGE := 1.2
## Qué parte del daño le llega bajo tierra
const DIGGER_BURIED_DAMAGE := 0.25
## Cuántos zombis salen con él, y qué parte de la vida y el golpe de un rápido tienen
const DIGGER_BROOD := 5
const DIGGER_BROOD_HEALTH := 0.5
const DIGGER_BROOD_DAMAGE := 0.5

# ---------- VARIANTES (zombis comunes que cada tanto salen distintos: otro color y otro tamaño)

## Qué parte de los rápidos, lentos y explosivos sale distinta
const VARIANT_CHANCE := 0.15
## Cuánta más experiencia dejan
const VARIANT_XP := 1.3
## Rabioso (rápido): desde qué oleada, y cuánto cambian su vida, su velocidad y su tamaño
const RABID_MIN_WAVE := 4
const RABID_HEALTH := 0.6
const RABID_SPEED := 1.15
const RABID_SIZE := 0.85
## Tóxico (explosivo): desde qué oleada, y su tamaño. Al explotar deja un charco de ácido
const TOXIC_MIN_WAVE := 6
const TOXIC_SIZE := 1.15
## Coloso (lento): desde qué oleada, y cuánto cambian su vida y su tamaño
const COLOSSUS_MIN_WAVE := 7
const COLOSSUS_HEALTH := 1.8
const COLOSSUS_SIZE := 1.35

# ---------- LA OLEADA FINAL

## La última: la pelea contra el Sereno. El que lo voltea gana la partida
const FINAL_WAVE := 25
## Cuánto tarda en aparecer desde que empieza la oleada (segundos), y a qué distancia de la camioneta
const FINAL_ARRIVAL := 3.5
const FINAL_ARRIVAL_GAP := 390.0
## Cuántos zombis lo acompañan a la vez, como mucho, y cada cuánto entra otro (segundos). Son pocos para que se lo vea a él
const FINAL_ENEMIES := 14
const FINAL_SPAWN_INTERVAL := 0.9
## Vida, velocidad (píxeles por segundo), tamaño (píxeles) y daño si te toca
const FINAL_BOSS_HEALTH := 78000.0
const FINAL_BOSS_SPEED := 64.0
const FINAL_BOSS_SIZE := 108
const FINAL_BOSS_CONTACT_DAMAGE := 20.0
## En equipo aguanta más que otro jefe: cuánta vida se le suma por cada compañero, aparte de COOP_BOSS_HEALTH (0.1 = 10 %)
const FINAL_MATE_HEALTH := 0.1
## Con qué parte de la vida pasa a cada parte de la pelea (0.75 = 75 %)
const FINAL_PHASES: Array[float] = [0.75, 0.5, 0.25]
## Al cambiar de parte (y al llegar), cuánto tiempo no recibe daño ni hace nada (segundos)
const FINAL_PHASE_GUARD := 1.8
## Cuánta chatarra larga cada vez que cambia
const FINAL_SCRAP := 2
## Descanso entre un ataque y el siguiente en cada parte (segundos)
const FINAL_RESTS: Array[float] = [1.8, 1.6, 1.4, 1.1]
## Descanso entre una aparición y la siguiente cuando las encadena (segundos)
const FINAL_CHAIN_REST := 0.12
## A la misma camioneta, la linterna o la barrera le vuelven a pegar recién después de este tiempo (segundos)
const FINAL_GRAZE_WAIT := 1.2
## Linterna: cuánto avisa y cuánto gira (segundos), cuánto recorre y desde cuánto antes de la camioneta arranca (grados)
const FINAL_BEAM_AIM := 1.2
const FINAL_BEAM_TIME := 3.4
const FINAL_BEAM_SWEEP := 128.0
const FINAL_BEAM_LEAD := 50.0
## Su largo, la mitad de su ancho (píxeles) y su daño
const FINAL_BEAM_LENGTH := 640.0
const FINAL_BEAM_WIDTH := 26.0
const FINAL_BEAM_DAMAGE := 22.0
## Barrera: cuánto avisa y cuánto tarda en cerrarse (segundos)
const FINAL_RING_AIM := 1.0
const FINAL_RING_TIME := 2.7
## Desde qué radio, la mitad de su grosor (píxeles), la mitad del hueco (grados) y su daño
const FINAL_RING_RADIUS := 400.0
const FINAL_RING_WIDTH := 14.0
const FINAL_RING_GAP := 25.0
const FINAL_RING_DAMAGE := 26.0
## Descarga: cuánto avisa cada tanda (segundos), cuántas son, el ancho de cada franja (píxeles) y su daño
const FINAL_BAND_FUSE := 1.5
const FINAL_BAND_PULSES := 3
const FINAL_BAND_WIDTH := 200.0
const FINAL_BAND_DAMAGE := 20.0
## Generadores: cuántos con un solo vehículo (uno más por cada compañero) y su radio (píxeles)
const FINAL_GENERATORS := 3
const FINAL_GENERATOR_RADIUS := 34.0
## Sin generadores queda aturdido: cuánto tiempo (segundos), y cuánto más daño recibe
const FINAL_STUN_TIME := 5.0
const FINAL_STUN_WEAKNESS := 1.5
## Grito del apagón: cuánto avisa (segundos) y cuánto lastima al que no esté en un círculo de luz
const FINAL_SCREAM_TIME := 3.4
const FINAL_SCREAM_DAMAGE := 32.0
## Radio de esos círculos, y cada cuánto hay uno (píxeles)
const FINAL_LAMP_RADIUS := 100.0
const FINAL_LAMP_GAP := 600.0
## Alambrado: hasta qué radio se cierra, cuánto más por cada compañero (píxeles), en cuánto tiempo (segundos), y cuánto
## lastima por segundo quedar afuera
const FINAL_ZONE_RADIUS := 430.0
const FINAL_ZONE_PER_MATE := 70.0
const FINAL_ZONE_TIME := 14.0
const FINAL_ZONE_DAMAGE := 9.0
## Multa: cuánto hay para pagarla (segundos), a cuántos segundos de marcha queda la cabina, entre qué distancias, y su radio (píxeles)
const FINAL_TICKET_TIME := 4.4
const FINAL_TICKET_TRIP := 2.2
const FINAL_TICKET_NEAR := 300.0
const FINAL_TICKET_FAR := 600.0
const FINAL_BOOTH_RADIUS := 48.0
## Si no se paga: daño al multado, daño a los compañeros que tenga pegados y hasta dónde los alcanza (píxeles)
const FINAL_TICKET_DAMAGE := 30.0
const FINAL_TICKET_SPLASH := 16.0
const FINAL_TICKET_RADIUS := 170.0
## Semáforo: cuántas vueltas da, y cuánto dura cada luz (segundos)
const FINAL_SIGNAL_ROUNDS := 3
const FINAL_SIGNAL_GREEN := 1.15
const FINAL_SIGNAL_AMBER := 0.7
const FINAL_SIGNAL_RED := 1.25
## Cuánto perdona desde que se pone en rojo (segundos), el daño al que se mueve y cuánto más rápido camina él mientras tanto
const FINAL_SIGNAL_GRACE := 0.42
const FINAL_SIGNAL_DAMAGE := 24.0
const FINAL_SIGNAL_STRIDE := 1.7
## Hora de salida: cuánto avisa (segundos), cuántas tandas de autos, cada cuánto (segundos) y a qué velocidad van
const FINAL_TRAFFIC_AIM := 1.3
const FINAL_TRAFFIC_WAVES := 3
const FINAL_TRAFFIC_GAP := 1.9
const FINAL_TRAFFIC_SPEED := 900.0
## Ancho de cada carril, la mitad del ancho de un auto, su largo (píxeles) y el daño
const FINAL_TRAFFIC_LANE := 180.0
const FINAL_TRAFFIC_HALF := 48.0
const FINAL_TRAFFIC_LENGTH := 170.0
const FINAL_TRAFFIC_DAMAGE := 26.0
## Fogonazo: cuánto avisa el primero y cuánto el segundo (segundos), y el daño al que no esté a la sombra
const FINAL_SHADE_AIM := 3.4
const FINAL_SHADE_AGAIN := 2.7
const FINAL_SHADE_DAMAGE := 28.0
## Cuántos autos deja caer la grúa, a qué distancia de él, hasta dónde llega la luz (píxeles) y la mitad de cada sombra (grados)
const FINAL_SHADE_CARS := 6
const FINAL_SHADE_RING := 290.0
const FINAL_SHADE_REACH := 1100.0
const FINAL_SHADE_HALF := 18.0
## Laberinto: cuántas barreras, cuánto hay entre una y otra (píxeles) y cuánto se corre el hueco (grados)
const FINAL_GATES := 3
const FINAL_GATES_SPACE := 250.0
const FINAL_GATES_TURN := 62.0
## Reflectores: cuánto avisan y cuánto duran (segundos), su radio (píxeles) y qué parte de la velocidad de cada camioneta llevan
const FINAL_SPOT_AIM := 0.9
const FINAL_SPOT_TIME := 7.0
const FINAL_SPOT_RADIUS := 105.0
const FINAL_SPOT_CHASE := 0.74
## A cuánta distancia de cada camioneta se prenden (píxeles), cuánto hay que quedarse en la luz para que caiga el golpe (segundos) y su daño
const FINAL_SPOT_START := 300.0
const FINAL_SPOT_CHARGE := 1.2
const FINAL_SPOT_DAMAGE := 26.0
## Aparición: cuánto tarda en apagarse, desde cuándo pega y cuánto dura (segundos)
const FINAL_AMBUSH_HIDE := 0.35
const FINAL_AMBUSH_STRIKE := 1.4
const FINAL_AMBUSH_TIME := 1.75
## A qué distancia aparece, hasta dónde llega el farolazo (píxeles), la mitad de lo que barre (grados) y el daño
const FINAL_AMBUSH_GAP := 255.0
const FINAL_AMBUSH_REACH := 420.0
const FINAL_AMBUSH_HALF := 34.0
const FINAL_AMBUSH_DAMAGE := 26.0
## El faro del final: cuánto avisa, cuánto dura cada tramo (segundos; en cada uno se suma un haz) y cuánto gira por segundo (grados)
const FINAL_HOUSE_AIM := 1.5
const FINAL_HOUSE_STAGE := 3.2
const FINAL_HOUSE_SPIN := 29.0
## A la misma camioneta le vuelve a pegar recién después de este tiempo (segundos): son muchos haces juntos
const FINAL_HOUSE_GRAZE := 3.0
## Cuánto se frena antes de girar para el otro lado, y cuánto queda agotado al terminar (segundos)
const FINAL_HOUSE_PAUSE := 0.8
const FINAL_HOUSE_STUN := 4.0
## Cuánto tarda en caer (segundos)
const FINAL_DEATH_TIME := 3.4

# ---------- LA NOCHE

## Ventaja de experiencia: cuánto se multiplica
const NIGHT_XP := 1.5
## Ventaja de tanque: qué parte del combustible se gasta (0.4 = 40 %)
const NIGHT_FUEL := 0.6
## La desventaja, todas las noches la misma: cuánto más pegan los zombis (1.1 = 10 % más)
const NIGHT_ZOMBIE_DAMAGE := 1.1

# ---------- EFECTOS VISUALES (VFX)

## Llamas por segundo del lanzallamas
const VFX_FLAME_PARTICLES_PER_SECOND := 90.0

# ---------- DÍA Y NOCHE

## Cuánto dura un día completo (segundos)
const DAY_LENGTH := 240.0
## En qué momento del día empieza la partida (0 = mañana, 0.5 = atardecer, 0.75 = medianoche)
const DAY_START := 0.2
