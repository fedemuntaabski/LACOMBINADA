class_name GameConfig
## Valores de balance del juego. Se cambian acá y valen para todo el proyecto.
##
## Para ver y probar cambios: python herramientas/balance   (o doble clic en Abrir balance.cmd)

# ---------- JUGADOR

## Salud máxima del jugador
const PLAYER_MAX_HEALTH := 100.0
## Salud inicial del jugador
const PLAYER_INITIAL_HEALTH := 100.0
## Combustible máximo del jugador
const PLAYER_MAX_FUEL := 100.0
## Combustible inicial del jugador
const PLAYER_INITIAL_FUEL := 100.0
## Consumo de combustible por segundo mientras se mueve
const FUEL_CONSUMPTION_RATE := 1.6
## Velocidad que se pierde sin combustible (0.5 = queda la mitad)
const NO_FUEL_SPEED_PENALTY := 0.5
## Velocidad del jugador en píxeles por segundo
const PLAYER_SPEED := 200.0
## Tamaño del jugador en píxeles (el dibujo mide 4,5 veces esto)
const PLAYER_SIZE := 32
## Ancho del jugador en píxeles (camioneta)
const PLAYER_WIDTH := 70
## Alto del jugador en píxeles (camioneta)
const PLAYER_HEIGHT := 145

# ---------- VEHÍCULOS

## Blindaje del auto
const CAR_HEALTH := 85.0
## Velocidad del auto
const CAR_SPEED := 230.0
## Combustible que gasta el auto, comparado con la camioneta
const CAR_CONSUMPTION := 1.1
## Ancho del auto en píxeles
const CAR_WIDTH := 52
## Largo del auto en píxeles
const CAR_HEIGHT := 114
## Blindaje de la moto
const MOTORCYCLE_HEALTH := 82.0
## Velocidad de la moto
const MOTORCYCLE_SPEED := 260.0
## Combustible que gasta la moto, comparado con la camioneta
const MOTORCYCLE_CONSUMPTION := 0.7
## Ancho de la moto en píxeles
const MOTORCYCLE_WIDTH := 42
## Largo de la moto en píxeles
const MOTORCYCLE_HEIGHT := 92
## Blindaje del blindado
const ARMORED_HEALTH := 150.0
## Velocidad del blindado
const ARMORED_SPEED := 168.0
## Combustible que gasta el blindado, comparado con la camioneta
const ARMORED_CONSUMPTION := 1.35
## Ancho del blindado en píxeles
const ARMORED_WIDTH := 74
## Largo del blindado en píxeles
const ARMORED_HEIGHT := 142

# ---------- SURTIDORES

## Cuántos surtidores hay jugando solo
const STATION_COUNT := 3
## Surtidores de más por cada compañero
const STATION_PER_TRUCK := 1
## A qué distancia se lo arma y carga (píxeles)
const STATION_REACH := 135.0
## Segundos que hay que quedarse cerca para ponerlo en marcha
const STATION_BUILD_TIME := 2.5
## Combustible que entrega antes de vaciarse
const STATION_FUEL := 90.0
## Combustible que carga por segundo
const STATION_FLOW := 60.0
## Segundos que tarda en volver a llenarse
const STATION_COOLDOWN := 25.0

# ---------- LOOT - CHATARRA

## Cantidad de salud que restaura cada item de chatarra
const SCRAP_HEAL_AMOUNT := 25.0
## Tamaño del item de chatarra en píxeles
const SCRAP_SIZE := 22
## Intervalo mínimo de spawn de chatarra (segundos)
const SCRAP_SPAWN_INTERVAL_MIN := 14.0
## Intervalo máximo de spawn de chatarra (segundos)
const SCRAP_SPAWN_INTERVAL_MAX := 22.0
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

# ---------- ENEMIGOS - ZOMBIE BUFFER (WAR CRIER)

## Velocidad del zombie buffer (píxeles/segundo)
const BUFFER_ZOMBIE_SPEED := 45.0
## Salud del zombie buffer
const BUFFER_ZOMBIE_HEALTH := 70.0
## Tamaño del zombie buffer
const BUFFER_ZOMBIE_SIZE := 32
## Daño del zombie buffer por contacto (muy bajo)
const BUFFER_ZOMBIE_DAMAGE := 8.0
## Radio del aura de buff
const BUFFER_AURA_RADIUS := 150.0
## Bonus de velocidad para aliados (porcentaje)
const BUFFER_SPEED_BONUS := 0.20
## Bonus de daño para aliados (porcentaje)
const BUFFER_DAMAGE_BONUS := 0.15
## Duración del buff después de salir del aura (segundos)
const BUFFER_BUFF_DURATION := 3.0
## Intervalo de pulso del aura (segundos)
const BUFFER_AURA_PULSE_RATE := 0.5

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
## Salud del zombie blindado
const ARMORED_ZOMBIE_HEALTH := 160.0
## Tamaño del zombie blindado
const ARMORED_ZOMBIE_SIZE := 38
## Daño del zombie blindado al jugador
const ARMORED_ZOMBIE_DAMAGE := 16.0
## Cuánto le descuenta la coraza a cada golpe
const ARMORED_ARMOR := 8.0
## Parte de cada golpe que siempre pasa, por chico que sea (0.3 = 30 %)
const ARMORED_MIN_DAMAGE_PART := 0.3
## La coraza se rompe al quedarle esta parte de la vida
const ARMORED_BREAK_HEALTH := 0.4

# ---------- SISTEMA DE OLEADAS

## Número base de enemigos por oleada
const WAVE_BASE_ENEMIES := 14
## Incremento de enemigos por oleada
const WAVE_ENEMY_INCREMENT := 10
## Máximo de enemigos simultáneos en el mapa
const MAX_ENEMIES_ON_MAP := 140
## Intervalo de spawn entre enemigos de una oleada (segundos)
const ENEMY_SPAWN_INTERVAL := 0.26
## La oleada siguiente empieza cuando quedan estos zombis o menos (y ningún jefe)
const NEXT_WAVE_ENEMIES := 4
## Peso del zombie rápido en el sorteo de aparición
const FAST_ZOMBIE_SPAWN_CHANCE := 50
## Peso del zombie lento en el sorteo de aparición
const SLOW_ZOMBIE_SPAWN_CHANCE := 30
## Peso del zombie explosivo en el sorteo de aparición
const EXPLOSIVE_ZOMBIE_SPAWN_CHANCE := 15
## Peso del zombie escupidor en el sorteo de aparición
const SPITTER_ZOMBIE_SPAWN_CHANCE := 10
## Peso del zombie buffer en el sorteo de aparición
const BUFFER_ZOMBIE_SPAWN_CHANCE := 8
## Peso del zombie portador en el sorteo de aparición
const BROOD_CARRIER_SPAWN_CHANCE := 5
## Peso del zombie saltador en el sorteo de aparición
const LEAPER_ZOMBIE_SPAWN_CHANCE := 9
## Peso del zombie blindado en el sorteo de aparición
const ARMORED_ZOMBIE_SPAWN_CHANCE := 7
## Oleada mínima para spawn de escupidores
const SPITTER_MIN_WAVE := 3
## Oleada mínima para spawn de buffers
const BUFFER_MIN_WAVE := 4
## Oleada mínima para spawn de portadores
const BROOD_CARRIER_MIN_WAVE := 6
## Oleada mínima para spawn de saltadores
const LEAPER_MIN_WAVE := 3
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
const LMG_DAMAGE := 12.0
## Rango de la ametralladora (medio)
const LMG_RANGE := 240.0
## Delay entre disparos (muy bajo - alta cadencia)
const LMG_FIRE_DELAY := 0.18

# ---------- ARMAS - LANZAGRANADAS

## Daño del lanzagranadas (muy alto)
const GRENADE_DAMAGE := 75.0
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
const SHOTGUN_DAMAGE := 22.0
## Rango de la escopeta (corto)
const SHOTGUN_RANGE := 160.0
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
const FLAMETHROWER_DAMAGE := 10.0
## Rango del lanzallamas (corto-medio)
const FLAMETHROWER_RANGE := 130.0
## Ángulo del cono del lanzallamas (grados)
const FLAMETHROWER_CONE_ANGLE := 65.0
## Tick rate del daño del lanzallamas (segundos) - cada cuanto aplica daño
const FLAMETHROWER_TICK_RATE := 0.12

# ---------- ARMAS - RIFLE DE FRANCOTIRADOR (SNIPER RAILGUN)

## Daño del rifle de francotirador (muy alto)
const SNIPER_DAMAGE := 80.0
## Rango del rifle de francotirador (muy largo)
const SNIPER_RANGE := 450.0
## Delay entre disparos (muy alto - cadencia baja)
const SNIPER_FIRE_DELAY := 2.8
## Cantidad de enemigos que atraviesa el proyectil
const SNIPER_PENETRATION := 3
## Velocidad del proyectil del francotirador
const SNIPER_PROJECTILE_SPEED := 800.0
## Ancho del rayo del francotirador para colisiones
const SNIPER_RAY_WIDTH := 3.0

# ---------- ARMAS - LANZASIERRAS

## Daño de cada pasada (pega a la ida y a la vuelta).
const SAW_DAMAGE := 33.0
## Hasta dónde llega antes de volver.
const SAW_RANGE := 230.0
## Segundos entre sierras.
const SAW_FIRE_DELAY := 1.6
## Velocidad de la sierra.
const SAW_PROJECTILE_SPEED := 380.0
## Ancho de la sierra.
const SAW_SIZE := 26.0
## Sierra dentada: cuánto más grande es.
const SAW_SPECIAL_SIZE_FACTOR := 1.35
## Sierra dentada: cuánto más pega a la vuelta.
const SAW_SPECIAL_RETURN_FACTOR := 1.5
## Molino de carne: grados entre una sierra y la otra.
const SAW_EVOLUTION_SPREAD_ANGLE := 28.0
## Molino de carne: daño de las sierras de los costados (1 = igual).
const SAW_EVOLUTION_SIDE_DAMAGE := 0.35

# ---------- ARMAS - MINAS DE CHATARRA

## Daño en el centro de la explosión.
const MINE_DAMAGE := 95.0
## A qué distancia tiene que haber un zombi para soltar una.
const MINE_RANGE := 220.0
## Segundos entre minas.
const MINE_FIRE_DELAY := 1.7
## Radio de la explosión.
const MINE_EXPLOSION_RADIUS := 105.0
## A qué distancia la hace reventar un zombi.
const MINE_TRIGGER_RADIUS := 60.0
## Segundos hasta que se arma.
const MINE_ARM_TIME := 0.5
## Segundos que dura en el piso.
const MINE_LIFETIME := 12.0
## Máximo de minas en el piso: al pasarse desaparece la más vieja.
const MINE_MAX_COUNT := 9
## Clavos: segundos que quedan lentos.
const MINE_CHILL_TIME := 2.0
## Campo minado: cuántas suelta por vez.
const MINE_EVOLUTION_COUNT := 3
## Campo minado: daño de cada una (1 = igual).
const MINE_EVOLUTION_DAMAGE := 0.5
## Campo minado: a qué distancia de la camioneta cae cada una.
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
## XP base otorgado por zombie buffer
const XP_BUFFER_ZOMBIE := 35
## XP base otorgado por zombie portador
const XP_BROOD_CARRIER := 40
## XP base otorgado por zombie saltador
const XP_LEAPER_ZOMBIE := 28
## XP base otorgado por zombie blindado
const XP_ARMORED_ZOMBIE := 42
## XP requerido para nivel 1 -> 2
const XP_BASE_TO_LEVEL_UP := 110
## Factor de incremento de XP por nivel
const XP_LEVEL_SCALING := 1.22

# ---------- MEJORAS/UPGRADES

## Cantidad de mejora de salud máxima
const UPGRADE_HEALTH_AMOUNT := 30.0
## Cantidad de mejora de velocidad
const UPGRADE_SPEED_AMOUNT := 25.0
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

# ---------- MEJORAS ESPECIALES (una sola vez por partida)

## Cuántas mejoras especiales entran en la camioneta: hay que elegir
const MAX_VEHICLE_SPECIALS := 3
## En qué parte de los niveles aparece una especial de la camioneta (0.15 = 15 de cada 100)
const VEHICLE_SPECIAL_CHANCE := 0.15
## Nivel que tiene que tener un arma para que aparezca su mejora especial
const SPECIAL_WEAPON_LEVEL := 2
## Paragolpes con púas: daño al atropellar (crece con las oleadas)
const BUMPER_DAMAGE := 45.0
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
## Motor al límite: con qué parte del blindaje se activa (0.4 = 40 %)
const ADRENALINE_HEALTH := 0.4
## Motor al límite: cuánto más rápido disparan las armas
const ADRENALINE_FIRE_RATE := 1.6
## Motor al límite: cuánto más rápido anda la camioneta
const ADRENALINE_SPEED := 1.2
## Motor a gas: qué parte del combustible gasta (0.5 = la mitad)
const GAS_ENGINE_CONSUMPTION := 0.5
## Pistola, balas con rebote: a cuántos zombis más salta cada bala
const PISTOL_BOUNCES := 2
## Ametralladora, balas de nitrógeno: cuánto dura el frío (segundos)
const LMG_CHILL_TIME := 1.5
## Escopeta, postas pesadas: cuántos píxeles empuja cada perdigón
const SHOTGUN_PUSH := 16.0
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

# ---------- EVOLUCIÓN DE ARMAS

## Nivel que tiene que tener un arma, ya con su mejora especial, para poder evolucionar
const EVOLUTION_WEAPON_LEVEL := 6
## Pistola, Mano de Dios: balas de más en cada disparo
const PISTOL_EVOLUTION_EXTRA_SHOTS := 2
## Pistola, Mano de Dios: daño de las balas de más (0.4 = 40 % de la principal)
const PISTOL_EVOLUTION_EXTRA_DAMAGE := 0.4
## Pistola, Mano de Dios: rebotes de más de la bala principal
const PISTOL_EVOLUTION_BOUNCES := 1
## Ametralladora, Tormenta de hielo: daño de cada una de las dos balas (0.75 = 75 % de la original)
const LMG_EVOLUTION_DAMAGE := 0.75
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
const WAVE_HEALTH_SCALING := 1.06
## Factor de escalado de velocidad de enemigos por oleada
const WAVE_SPEED_SCALING := 1.01
## Factor de escalado de daño de enemigos por oleada
const WAVE_DAMAGE_SCALING := 1.03
## Factor de escalado de XP de enemigos por oleada
const WAVE_XP_SCALING := 1.06

# ---------- BONIFICACIONES DE NIVEL

## Combustible otorgado al subir de nivel
const LEVEL_UP_FUEL_BONUS := 5.0

# ---------- JEFES - GENERAL

## Cada cuántas oleadas vuelve cada jefe
const BOSS_REPEAT_WAVES := 10
## Cuánto se multiplica la vida de un jefe cada vez que vuelve
const BOSS_REPEAT_HEALTH := 2.0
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

# ---------- JEFE - EL APLASTADOR (BRUISER)

## Salud del Aplastador (muy alta)
const BRUISER_BOSS_HEALTH := 1600.0
## Velocidad del Aplastador (baja-media)
const BRUISER_BOSS_SPEED := 80.0
## Tamaño del Aplastador
const BRUISER_BOSS_SIZE := 74
## Daño por contacto del Aplastador (alto)
const BRUISER_BOSS_CONTACT_DAMAGE := 18.0
## Radio del golpe de terremoto
const BRUISER_EARTHQUAKE_RADIUS := 150.0
## Daño del golpe de terremoto
const BRUISER_EARTHQUAKE_DAMAGE := 20.0
## Cooldown del golpe de terremoto (segundos)
const BRUISER_EARTHQUAKE_COOLDOWN := 3.0
## Velocidad de la carga frontal
const BRUISER_CHARGE_SPEED := 620.0
## Daño de la carga frontal
const BRUISER_CHARGE_DAMAGE := 26.0
## Duración de la carga (segundos)
const BRUISER_CHARGE_DURATION := 1.3
## Cooldown de la carga (segundos)
const BRUISER_CHARGE_COOLDOWN := 4.0
## Distancia mínima para activar carga
const BRUISER_CHARGE_MIN_DISTANCE := 150.0
## XP otorgado por el Aplastador
const XP_BRUISER_BOSS := 650
## Cuánto avisa antes de embestir (segundos)
const BRUISER_AIM_TIME := 0.6
## Embestidas seguidas cuando está furioso
const BRUISER_FURY_CHARGES := 3
## Primera oleada en la que aparece el Aplastador
const BRUISER_BOSS_WAVE := 5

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
const INFECTOR_BOMB_COOLDOWN := 2.6
## Desde cuán lejos tira bombas químicas
const INFECTOR_BOMB_RANGE := 620.0
## Cuánto tarda en caer una bomba química (segundos)
const INFECTOR_BOMB_FUSE := 0.7
## Bombas químicas a la vez cuando está furioso
const INFECTOR_FURY_BOMBS := 3
## Cada cuánto llama ayuda cuando está furioso (segundos)
const INFECTOR_HELP_COOLDOWN := 10.0
## Zombis que llama cada vez
const INFECTOR_HELP_COUNT := 4
## Radio de la explosión final al morir
const INFECTOR_DEATH_EXPLOSION_RADIUS := 140.0
## Daño de la explosión final
const INFECTOR_DEATH_EXPLOSION_DAMAGE := 30.0
## XP otorgado por el Infectador
const XP_INFECTOR_BOSS := 750
## Primera oleada en la que aparece el Infectador
const INFECTOR_BOSS_WAVE := 10

# ---------- JEFE - EL ACECHADOR (STALKER)

## Salud del Acechador
const STALKER_BOSS_HEALTH := 3600.0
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
const STALKER_TIRED_TIME := 1.4
## Cada cuánto vuelve a saltar (segundos)
const STALKER_LEAP_COOLDOWN := 3.6
## Saltos seguidos cuando está furioso
const STALKER_FURY_LEAPS := 3
## Qué parte del tiempo de apuntar usa en los saltos encadenados
const STALKER_FURY_AIM := 0.75
## Cada cuánto aúlla (segundos)
const STALKER_HOWL_COOLDOWN := 11.0
## Saltadores que llegan con cada aullido
const STALKER_HOWL_COUNT := 3
## XP otorgado por el Acechador
const XP_STALKER_BOSS := 700
## Primera oleada en la que aparece el Acechador
const STALKER_BOSS_WAVE := 8

# ---------- JEFE - EL CHATARRERO (SCRAPPER)

## Salud del Chatarrero
const SCRAPPER_BOSS_HEALTH := 4200.0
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
const SCRAPPER_TIRED_TIME := 0.8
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

# ---------- EN EQUIPO

## Zombis de más por cada compañero (0.75 = con dos camionetas vienen 75 % más)
const COOP_ENEMIES := 0.75
## Cuánto más se endurecen los zombis en cada oleada por cada compañero (0.03 = 3 % más de vida por oleada)
const COOP_WAVE_HEALTH := 0.03
## Tope de zombis a la vez en equipo: la arena es más grande
const COOP_MAX_ENEMIES := 170
## Vida de más de los jefes por cada compañero (1.0 = con dos camionetas, el doble)
const COOP_BOSS_HEALTH := 1.0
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
const MISSION_WAIT := 25.0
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
## Cuánto más se pide por cada compañero (0.6 = 60 % más)
const MISSION_CREW_GROWTH := 0.6
## Premio de experiencia, como parte de un nivel entero (0.35 = 35 %)
const MISSION_XP_SHARE := 0.35
## Premio de blindaje
const MISSION_REPAIR := 30.0
## Premio de combustible
const MISSION_FUEL := 40.0

# ---------- EFECTOS VISUALES (VFX)

## Llamas por segundo del lanzallamas
const VFX_FLAME_PARTICLES_PER_SECOND := 90.0

# ---------- DÍA Y NOCHE

## Cuánto dura un día completo (segundos)
const DAY_LENGTH := 240.0
## En qué momento del día empieza la partida (0 = mañana, 0.5 = atardecer, 0.75 = medianoche)
const DAY_START := 0.2
