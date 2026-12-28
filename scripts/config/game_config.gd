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
const FUEL_CONSUMPTION_RATE := 2.5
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

# ---------- LOOT - COMBUSTIBLE

## Cantidad de combustible que restaura cada item de fuel
const FUEL_RESTORE_AMOUNT := 35.0
## Tamaño del item de combustible en píxeles
const FUEL_SIZE := 24
## Intervalo mínimo de spawn de combustible (segundos)
const FUEL_SPAWN_INTERVAL_MIN := 14.0
## Intervalo máximo de spawn de combustible (segundos)
const FUEL_SPAWN_INTERVAL_MAX := 22.0
## Cantidad máxima de items de combustible en el mapa
const FUEL_MAX_ON_MAP := 2
## Cantidad inicial de combustible en el mapa
const FUEL_INITIAL_SPAWN := 2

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
## Oleada mínima para spawn de escupidores
const SPITTER_MIN_WAVE := 3
## Oleada mínima para spawn de buffers
const BUFFER_MIN_WAVE := 4
## Oleada mínima para spawn de portadores
const BROOD_CARRIER_MIN_WAVE := 6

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

# ---------- EFECTOS VISUALES (VFX)

## Llamas por segundo del lanzallamas
const VFX_FLAME_PARTICLES_PER_SECOND := 90.0

# ---------- DÍA Y NOCHE

## Cuánto dura un día completo (segundos)
const DAY_LENGTH := 240.0
## En qué momento del día empieza la partida (0 = mañana, 0.5 = atardecer, 0.75 = medianoche)
const DAY_START := 0.2
