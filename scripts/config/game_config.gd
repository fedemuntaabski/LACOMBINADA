class_name GameConfig
## Valores de balance del juego. Se cambian acá y valen para todo el proyecto.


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
const FUEL_CONSUMPTION_RATE := 2.0
## Velocidad que se pierde sin combustible (0.5 = queda la mitad)
const NO_FUEL_SPEED_PENALTY := 0.5
## Velocidad del jugador en píxeles por segundo
const PLAYER_SPEED := 200.0
## Tamaño del jugador en píxeles (para compatibilidad - deprecado)
const PLAYER_SIZE := 32
## Ancho del jugador en píxeles (camioneta)
const PLAYER_WIDTH := 70
## Alto del jugador en píxeles (camioneta)
const PLAYER_HEIGHT := 145

# ---------- LOOT - COMBUSTIBLE

## Cantidad de combustible que restaura cada item de fuel
const FUEL_RESTORE_AMOUNT := 25.0
## Tamaño del item de combustible en píxeles
const FUEL_SIZE := 24
## Intervalo mínimo de spawn de combustible (segundos)
const FUEL_SPAWN_INTERVAL_MIN := 3.0
## Intervalo máximo de spawn de combustible (segundos)
const FUEL_SPAWN_INTERVAL_MAX := 6.0
## Cantidad máxima de items de combustible en el mapa
const FUEL_MAX_ON_MAP := 8
## Cantidad inicial de combustible en el mapa
const FUEL_INITIAL_SPAWN := 3

# ---------- LOOT - CHATARRA

## Cantidad de salud que restaura cada item de chatarra
const SCRAP_HEAL_AMOUNT := 20.0
## Tamaño del item de chatarra en píxeles
const SCRAP_SIZE := 22
## Intervalo mínimo de spawn de chatarra (segundos)
const SCRAP_SPAWN_INTERVAL_MIN := 4.0
## Intervalo máximo de spawn de chatarra (segundos)
const SCRAP_SPAWN_INTERVAL_MAX := 9.0
## Cantidad máxima de items de chatarra en el mapa
const SCRAP_MAX_ON_MAP := 5
## Cantidad inicial de chatarra en el mapa
const SCRAP_INITIAL_SPAWN := 2

# ---------- COLISIONES

## Distancia para recoger loot (en píxeles desde el centro)
const LOOT_PICKUP_DISTANCE := 30.0

# ---------- HUD

## Ancho de las barras del HUD
const HUD_BAR_WIDTH := 200
## Alto de las barras del HUD
const HUD_BAR_HEIGHT := 20
## Margen del HUD desde los bordes de la pantalla
const HUD_MARGIN := 20
## Espaciado entre elementos del HUD
const HUD_SPACING := 10

# ---------- MUNDO

## Ancho del mundo en píxeles
const WORLD_WIDTH := 2560
## Alto del mundo en píxeles
const WORLD_HEIGHT := 1440
## Margen de spawn de loot desde los bordes del mundo
const LOOT_SPAWN_MARGIN := 75

# ---------- ENEMIGOS - GENERAL

## Cooldown de daño al jugador por contacto (segundos)
const ENEMY_DAMAGE_COOLDOWN := 0.35
## Tiempo entre dos golpes de contacto de un jefe (segundos)
const BOSS_DAMAGE_COOLDOWN := 1.0
## Distancia de colisión entre jugador y enemigo
const ENEMY_COLLISION_DISTANCE := 25.0
## Margen de spawn de enemigos desde los bordes
const ENEMY_SPAWN_MARGIN := 150
## Distancia mínima de spawn desde el jugador
const ENEMY_MIN_SPAWN_DISTANCE := 150.0

# ---------- ENEMIGOS - ZOMBIE RÁPIDO

## Velocidad del zombie rápido (píxeles/segundo)
const FAST_ZOMBIE_SPEED := 150.0
## Salud del zombie rápido
const FAST_ZOMBIE_HEALTH := 30.0
## Tamaño del zombie rápido
const FAST_ZOMBIE_SIZE := 24
## Daño del zombie rápido al jugador
const FAST_ZOMBIE_DAMAGE := 6.0

# ---------- ENEMIGOS - ZOMBIE LENTO

## Velocidad del zombie lento (píxeles/segundo)
const SLOW_ZOMBIE_SPEED := 50.0
## Salud del zombie lento
const SLOW_ZOMBIE_HEALTH := 100.0
## Tamaño del zombie lento
const SLOW_ZOMBIE_SIZE := 36
## Daño del zombie lento al jugador
const SLOW_ZOMBIE_DAMAGE := 12.0

# ---------- ENEMIGOS - ZOMBIE EXPLOSIVO

## Velocidad del zombie explosivo (píxeles/segundo)
const EXPLOSIVE_ZOMBIE_SPEED := 80.0
## Salud del zombie explosivo
const EXPLOSIVE_ZOMBIE_HEALTH := 40.0
## Tamaño del zombie explosivo
const EXPLOSIVE_ZOMBIE_SIZE := 28
## Daño del zombie explosivo al jugador (contacto)
const EXPLOSIVE_ZOMBIE_DAMAGE := 10.0
## Radio de explosión al morir
const EXPLOSIVE_ZOMBIE_RADIUS := 80.0
## Daño de la explosión
const EXPLOSIVE_ZOMBIE_EXPLOSION_DAMAGE := 25.0

# ---------- ENEMIGOS - ZOMBIE ESCUPIDOR (SPITTER)

## Velocidad del zombie escupidor (píxeles/segundo)
const SPITTER_ZOMBIE_SPEED := 60.0
## Salud del zombie escupidor
const SPITTER_ZOMBIE_HEALTH := 50.0
## Tamaño del zombie escupidor
const SPITTER_ZOMBIE_SIZE := 28
## Daño del zombie escupidor por contacto
const SPITTER_ZOMBIE_DAMAGE := 6.0
## Daño del proyectil de ácido
const SPITTER_PROJECTILE_DAMAGE := 12.0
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
const BUFFER_ZOMBIE_DAMAGE := 4.0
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
const BROOD_CARRIER_DAMAGE := 8.0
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
const WAVE_BASE_ENEMIES := 8
## Incremento de enemigos por oleada
const WAVE_ENEMY_INCREMENT := 4
## Máximo de enemigos simultáneos en el mapa
const MAX_ENEMIES_ON_MAP := 100
## Intervalo de spawn entre enemigos de una oleada (segundos)
const ENEMY_SPAWN_INTERVAL := 0.4
## Peso del zombie rápido en el sorteo de aparición
const FAST_ZOMBIE_SPAWN_CHANCE := 50
## Peso del zombie lento en el sorteo de aparición
const SLOW_ZOMBIE_SPAWN_CHANCE := 30
## Peso del zombie explosivo en el sorteo de aparición
const EXPLOSIVE_ZOMBIE_SPAWN_CHANCE := 15
## Peso del zombie escupidor en el sorteo de aparición
const SPITTER_ZOMBIE_SPAWN_CHANCE := 12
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
const PISTOL_DAMAGE := 18.0
## Rango de la pistola (píxeles)
const PISTOL_RANGE := 280.0
## Delay entre disparos (segundos)
const PISTOL_FIRE_DELAY := 0.65
## Disparos simultáneos de la pistola
const PISTOL_PROJECTILE_COUNT := 1
## Área de impacto de la pistola
const PISTOL_IMPACT_AREA := 0.0
## Velocidad del proyectil (píxeles/segundo)
const PROJECTILE_SPEED := 400.0
## Tamaño del proyectil (píxeles)
const PROJECTILE_SIZE := 8

# ---------- ARMAS - AMETRALLADORA LIGERA

## Daño de la ametralladora por disparo (bajo, pero con mucha cadencia)
const LMG_DAMAGE := 6.0
## Rango de la ametralladora (medio)
const LMG_RANGE := 220.0
## Delay entre disparos (muy bajo - alta cadencia)
const LMG_FIRE_DELAY := 0.18
## Disparos simultáneos de la ametralladora
const LMG_PROJECTILE_COUNT := 1
## Área de impacto de la ametralladora
const LMG_IMPACT_AREA := 0.0

# ---------- ARMAS - LANZAGRANADAS

## Daño del lanzagranadas (muy alto)
const GRENADE_DAMAGE := 65.0
## Rango del lanzagranadas (medio)
const GRENADE_RANGE := 200.0
## Delay entre disparos (alto - baja cadencia)
const GRENADE_FIRE_DELAY := 1.6
## Disparos simultáneos del lanzagranadas
const GRENADE_PROJECTILE_COUNT := 1
## Radio de explosión de la granada
const GRENADE_EXPLOSION_RADIUS := 75.0
## Velocidad del proyectil de granada
const GRENADE_PROJECTILE_SPEED := 250.0

# ---------- ARMAS - ESCOPETA

## Daño de la escopeta por proyectil (alto)
const SHOTGUN_DAMAGE := 20.0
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
const FLAMETHROWER_DAMAGE := 12.0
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
const SNIPER_FIRE_DELAY := 4.0
## Cantidad de enemigos que atraviesa el proyectil
const SNIPER_PENETRATION := 3
## Velocidad del proyectil del francotirador
const SNIPER_PROJECTILE_SPEED := 800.0
## Tamaño del proyectil del francotirador
const SNIPER_PROJECTILE_SIZE := 12
## Ancho del rayo del francotirador para colisiones
const SNIPER_RAY_WIDTH := 3.0
## Duración visual del rastro del francotirador (segundos)
const SNIPER_TRAIL_DURATION := 0.08

# ---------- SISTEMA DE XP Y NIVELES

## Tamaño del orbe de XP
const XP_ORB_SIZE := 12
## Distancia de atracción magnética del orbe
const XP_ORB_MAGNET_DISTANCE := 120.0
## Velocidad de atracción del orbe
const XP_ORB_MAGNET_SPEED := 250.0
## Distancia de recolección del orbe
const XP_ORB_PICKUP_DISTANCE := 25.0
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
const XP_BASE_TO_LEVEL_UP := 80
## Factor de incremento de XP por nivel
const XP_LEVEL_SCALING := 1.25

# ---------- MEJORAS/UPGRADES

## Cantidad de mejora de salud máxima
const UPGRADE_HEALTH_AMOUNT := 25.0
## Cantidad de mejora de velocidad
const UPGRADE_SPEED_AMOUNT := 25.0
## Factor de mejora de daño de arma
const UPGRADE_WEAPON_DAMAGE_FACTOR := 1.25
## Factor de mejora de cadencia de arma
const UPGRADE_WEAPON_FIRE_RATE_FACTOR := 0.8
## Factor de mejora del radio de explosión del lanzagranadas
const UPGRADE_WEAPON_AREA_FACTOR := 1.3
## Factor de mejora del alcance del lanzallamas
const UPGRADE_FLAMETHROWER_RANGE_FACTOR := 1.3
## Incremento de objetivos simultáneos (multi-target)
const UPGRADE_WEAPON_TARGET_COUNT := 1
## Máximo de mejoras de multi-target por arma
const MAX_MULTI_TARGET_UPGRADES := 2
## Incremento de ángulo del lanzallamas por mejora (grados)
const UPGRADE_FLAMETHROWER_CONE_ANGLE := 15.0
## Ángulo máximo del cono del lanzallamas (grados)
const FLAMETHROWER_MAX_CONE_ANGLE := 180.0
## Máximo de armas que puede tener el jugador
const MAX_WEAPONS := 4

# ---------- ESCALADO DE OLEADAS

## Factor de escalado de vida de enemigos por oleada
const WAVE_HEALTH_SCALING := 1.06
## Factor de escalado de velocidad de enemigos por oleada
const WAVE_SPEED_SCALING := 1.015
## Factor de escalado de daño de enemigos por oleada
const WAVE_DAMAGE_SCALING := 1.04
## Factor de escalado de XP de enemigos por oleada
const WAVE_XP_SCALING := 1.06

# ---------- BONIFICACIONES DE NIVEL

## Combustible otorgado al subir de nivel
const LEVEL_UP_FUEL_BONUS := 15.0

# ---------- JEFE - EL APLASTADOR (BRUISER) - OLEADA 5

## Salud del Aplastador (muy alta)
const BRUISER_BOSS_HEALTH := 700.0
## Velocidad del Aplastador (baja-media)
const BRUISER_BOSS_SPEED := 65.0
## Tamaño del Aplastador
const BRUISER_BOSS_SIZE := 74
## Daño por contacto del Aplastador (alto)
const BRUISER_BOSS_CONTACT_DAMAGE := 15.0
## Radio del golpe de terremoto
const BRUISER_EARTHQUAKE_RADIUS := 150.0
## Daño del golpe de terremoto
const BRUISER_EARTHQUAKE_DAMAGE := 20.0
## Cooldown del golpe de terremoto (segundos)
const BRUISER_EARTHQUAKE_COOLDOWN := 3.0
## Velocidad de la carga frontal
const BRUISER_CHARGE_SPEED := 500.0
## Daño de la carga frontal
const BRUISER_CHARGE_DAMAGE := 30.0
## Duración de la carga (segundos)
const BRUISER_CHARGE_DURATION := 2.0
## Cooldown de la carga (segundos)
const BRUISER_CHARGE_COOLDOWN := 5.0
## Distancia mínima para activar carga
const BRUISER_CHARGE_MIN_DISTANCE := 150.0
## XP otorgado por el Aplastador
const XP_BRUISER_BOSS := 650
## Oleada en la que aparece el Aplastador
const BRUISER_BOSS_WAVE := 5

# ---------- JEFE - EL INFECTADOR (INFECTOR) - OLEADA 10

## Salud del Infectador (media-alta)
const INFECTOR_BOSS_HEALTH := 650.0
## Velocidad del Infectador (media)
const INFECTOR_BOSS_SPEED := 60.0
## Tamaño del Infectador
const INFECTOR_BOSS_SIZE := 66
## Daño por contacto del Infectador (medio)
const INFECTOR_BOSS_CONTACT_DAMAGE := 10.0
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
const INFECTOR_TOXIC_POOL_DAMAGE := 3.0
## Cooldown de la bomba química (segundos)
const INFECTOR_BOMB_COOLDOWN := 3.0
## Radio de la explosión final al morir
const INFECTOR_DEATH_EXPLOSION_RADIUS := 100.0
## Daño de la explosión final
const INFECTOR_DEATH_EXPLOSION_DAMAGE := 35.0
## XP otorgado por el Infectador
const XP_INFECTOR_BOSS := 750
## Oleada en la que aparece el Infectador
const INFECTOR_BOSS_WAVE := 10

# ---------- SONIDO

## Habilitar/deshabilitar sonido global
const SOUND_ENABLED := true
## Volumen maestro (0.0 - 1.0)
const SOUND_MASTER_VOLUME := 0.8
## Volumen de efectos de armas (0.0 - 1.0)
const SOUND_WEAPON_VOLUME := 0.55
## Usar loop para armas continuas (lanzallamas)
const SOUND_WEAPON_LOOP_ENABLED := true

# ---------- EFECTOS VISUALES (VFX)

## Duración del efecto de explosión (segundos)
const VFX_EXPLOSION_DURATION := 0.5
## Cantidad de partículas en explosión
const VFX_EXPLOSION_PARTICLE_COUNT := 20
## Cantidad de chispas en explosión
const VFX_EXPLOSION_SPARK_COUNT := 15
## Partículas por segundo del lanzallamas
const VFX_FLAME_PARTICLES_PER_SECOND := 120.0
## Probabilidad de generar brasas (por frame a 60fps)
const VFX_FLAME_EMBER_CHANCE := 0.5
