class_name GuestSync
extends GameSync
## Un invitado: su camioneta responde al instante y todo lo demás es un reflejo de lo que cuenta el anfitrión.
##
## Entre una foto y la siguiente los zombis siguen caminando a la misma velocidad; cuando llega la próxima, la
## diferencia se corrige de a poco. Por eso alcanzan quince fotos por segundo y no se nota la demora.

## Cada cuánto avisa dónde está. Si cambia de dirección avisa en el acto.
const DRIVE_TIME := 1.0 / 20.0
## Qué tan rápido se corrige un reflejo (partes por segundo).
const BLEND := 14.0
## Más lejos que esto no se corrige de a poco: salta.
const JUMP := 260.0
const MAX_SPEED := 700.0

var _enemies: Array[Enemy] = []
var _points := PackedVector2Array()
var _speeds := PackedVector2Array()
## En qué foto apareció por última vez cada número.
var _seen := PackedInt32Array()
var _snapshot_count := 0
var _time := -1
## Segundos desde la última foto.
var _age := 0.0
var _truck_points := PackedVector2Array()
var _drive_timer := 0.0
var _clock := 0.0
var _last_direction := Vector2.ZERO


func _init(game_: Game, session_: CoopSession) -> void:
	super(game_, session_)
	_enemies.resize(HostSync.MAX_ID + 1)
	_points.resize(HostSync.MAX_ID + 1)
	_speeds.resize(HostSync.MAX_ID + 1)
	_seen.resize(HostSync.MAX_ID + 1)
	_truck_points.resize(CoopSession.MAX_CREW)
	for truck in game.trucks:
		_truck_points[truck.slot] = truck.player.position
		truck.gear.mirrored = true
	game.waiting = true
	game.loot.mirrored = true
	game.loot.fuel.clear()
	game.loot.scrap.clear()
	session.send(CoopSession.HOST, true, _message(CoopSession.Message.READY))


func process(delta: float) -> void:
	_clock += delta
	_drive_timer += delta
	var direction := game.player_direction
	if _drive_timer < DRIVE_TIME and direction == _last_direction:
		return
	_drive_timer = 0.0
	_last_direction = direction
	var packet := _message(CoopSession.Message.DRIVE)
	packet.add_short(int(_clock * 1000.0))
	packet.add_point(game.player.position)
	packet.add_byte(pack_direction(direction))
	session.send(CoopSession.HOST, false, packet)


## Mueve los reflejos un cuadro.
func step(delta: float) -> void:
	_age += delta
	# Se muestra dónde están ahora, no dónde estaban cuando salió la foto; y la corrección suave atrasa un poco más
	var guess := minf(_age + session.link.delay(CoopSession.HOST), MAX_GUESS) + 1.0 / BLEND
	var blend := 1.0 - exp(-BLEND * delta)
	for truck in game.trucks:
		if truck.player != game.player:
			var speed := truck.player.current_speed()
			truck.player.follow(delta, _truck_points[truck.slot] + truck.direction * speed * guess, truck.direction)
	for enemy in game.enemies.enemies:
		var id := enemy.net_id
		enemy.follow(delta, enemy.clamped_to_world(_points[id] + _speeds[id] * guess), blend)
		_keep_out(enemy)
	game.enemies.step_mirror(delta)


## Que ninguno quede encimado con la camioneta propia, que va un poco más adelante que en la del anfitrión.
func _keep_out(enemy: Enemy) -> void:
	var radius := enemy.size / 2.0
	var reach := Player.REACH + radius
	if game.player.alive and enemy.alive and enemy.position.distance_squared_to(game.player.position) < reach * reach \
			and game.player.collides_with_circle(enemy.position, radius):
		enemy.position += game.player.push_vector(enemy.position, radius)


func receive(from: int, type: CoopSession.Message, packet: Packet) -> void:
	if from != CoopSession.HOST:
		return
	if type == CoopSession.Message.SNAPSHOT:
		_read_snapshot(packet)
	elif type == CoopSession.Message.EVENTS:
		while not packet.is_finished():
			_read_event(packet)


func on_picked(slot: int, option: UpgradeOption) -> void:
	if slot != session.slot:
		return
	var packet := _message(CoopSession.Message.PICK)
	packet.add_byte(option.type)
	packet.add_byte(option.weapon_type)
	session.send(CoopSession.HOST, true, packet)


func _read_event(packet: Packet) -> void:
	var event := packet.read_byte()
	match event:
		Event.ITEM_ADDED:
			var kind := packet.read_byte()
			game.loot.add_item(LootManager.Kind.FUEL if kind == LootManager.Kind.FUEL else LootManager.Kind.SCRAP, packet.read_point())
		Event.ORB_ADDED:
			var rarity := mini(packet.read_byte(), XPOrb.Rarity.UNIQUE) as XPOrb.Rarity
			game.loot.orbs.append(XPOrb.new(packet.read_point(), 0, rarity))
		Event.TAKEN:
			var kind := mini(packet.read_byte(), LootManager.Kind.ORB) as LootManager.Kind
			game.loot.remove(kind, packet.read_short())
		Event.ACID_SPAT:
			_on_acid_spat(packet.read_byte(), packet.read_point(), packet.read_angle())
		Event.ACID_LANDED:
			game.enemies.land_acid(packet.read_byte(), packet.read_point())
		Event.BOMB:
			var center := packet.read_point()
			if game.enemies.boss is InfectorBoss:
				game.enemies.boss.add_bomb(center)
		Event.CHOOSE:
			game.open_choice(packet.read_short())
		Event.PICKED:
			var slot := packet.read_byte()
			var option := read_option(packet)
			if option != null and slot != session.slot:
				game.choose(slot, option)
		Event.RESUME:
			game.resume_from_host()
		Event.LEFT:
			game.remove_truck(packet.read_byte())
		Event.OVER:
			for truck in game.trucks:
				truck.player.alive = false
		_:
			packet.broken = true


func _on_acid_spat(id: int, center: Vector2, angle: float) -> void:
	game.enemies.add_acid(AcidShot.new(center, Vector2.from_angle(angle) * GameConfig.SPITTER_PROJECTILE_SPEED, 0.0))
	if _enemies[id] is SpitterZombie:
		_enemies[id].mirror_spit()


func _read_snapshot(packet: Packet) -> void:
	var time := packet.read_short()
	if _time >= 0 and not Packet.is_newer(time, _time):
		return
	var elapsed := (time - _time & 0xffff) / 1000.0 if _time >= 0 else 0.0
	_time = time
	_age = 0.0
	_snapshot_count += 1
	game.enemies.current_wave = packet.read_byte()
	game.enemies.total_kills = packet.read_short()
	game.day.moment = packet.read_short() / 65536.0
	var level := maxi(1, packet.read_byte())
	var xp := packet.read_int()
	var xp_needed := maxi(1, packet.read_int())
	for truck in game.trucks:
		truck.player.level = level
		truck.player.current_xp = xp
		truck.player.xp_to_next_level = xp_needed
	for i in mini(packet.read_byte(), CoopSession.MAX_CREW):
		_read_truck(packet)
	while not packet.is_finished():
		_read_enemy(packet, elapsed)
	if not packet.broken:
		_remove_missing()


func _read_truck(packet: Packet) -> void:
	var header := packet.read_byte()
	var point := packet.read_point()
	var turn := packet.read_byte()
	var health := packet.read_short() / 10.0
	var fuel := packet.read_ratio()
	var repair := packet.read_ratio()
	var truck := game.truck_at(header & 3)
	if truck == null or packet.broken:
		return
	var player := truck.player
	_truck_points[truck.slot] = point
	var alive := header & TruckFlag.ALIVE != 0
	if alive and not player.alive:
		game.raise_truck(truck)
	player.alive = alive
	player.health = health
	player.fuel = fuel * player.max_fuel
	player.repair = repair
	player.grace = 0.2 if header & TruckFlag.GRACE else 0.0
	var shield := header & TruckFlag.SHIELD != 0
	if shield != player.shield_ready:
		player.shield_ready = shield
		player.queue_redraw()
		if not shield:
			game.effects.shield_hit(player.position)
	if player != game.player:
		truck.direction = Vector2.UP.rotated(turn * TAU / 8.0) if header & TruckFlag.MOVING else Vector2.ZERO
	if player.position.distance_to(point) > JUMP or not alive:
		player.position = point


func _read_enemy(packet: Packet, elapsed: float) -> void:
	var id := packet.read_byte()
	var header := packet.read_byte()
	var point := packet.read_point()
	var ratio := packet.read_ratio() if header & Flag.WOUNDED else 1.0
	var type := (header & 7) as Enemy.Type
	if packet.broken or id == 0:
		return
	var enemy := _enemies[id]
	if enemy != null and enemy.type != type:
		_remove(id)
		enemy = null
	if enemy == null:
		enemy = _create(id, type, point)
	elif elapsed > 0.0 and elapsed < 1.0:
		_speeds[id] = ((point - _points[id]) / elapsed).limit_length(MAX_SPEED)
	_points[id] = point
	_seen[id] = _snapshot_count
	if enemy.position.distance_to(point) > JUMP:
		enemy.position = point
	if enemy.health != ratio * enemy.max_health:
		enemy.health = ratio * enemy.max_health
		enemy.queue_redraw()
	if header & Flag.CHILLED:
		enemy.chill(0.25)
	if header & Flag.BURNING:
		enemy.ignite(0.0, 0.25)
	if header & Flag.DYING and enemy.alive:
		if enemy is BroodCarrier or enemy is InfectorBoss:
			enemy.mirror_death()
	if header & Flag.ENRAGED and enemy is Boss and not enemy.enraged:
		enemy.mirror_fury()
	if type == Enemy.Type.BOSS_BRUISER:
		var state := mini(packet.read_byte(), BruiserBoss.State.COOLDOWN) as BruiserBoss.State
		var time_left := packet.read_ratio() * 2.0
		enemy.mirror_state(state, time_left, packet.read_angle())


func _create(id: int, type: Enemy.Type, point: Vector2) -> Enemy:
	var enemy: Enemy
	match type:
		Enemy.Type.BOSS_BRUISER:
			enemy = BruiserBoss.new(point)
		Enemy.Type.BOSS_INFECTOR:
			enemy = InfectorBoss.new(point)
		_:
			enemy = game.enemies.create(type, point)
	enemy.mirrored = true
	enemy.net_id = id
	enemy.position = point
	_enemies[id] = enemy
	_speeds[id] = Vector2.ZERO
	game.enemies.add_enemy(enemy)
	if enemy is Boss:
		game.enemies.boss = enemy
	return enemy


## El que ya no viene en la foto se murió.
func _remove_missing() -> void:
	for id in range(1, _enemies.size()):
		if _enemies[id] != null and _seen[id] != _snapshot_count:
			_remove(id)


func _remove(id: int) -> void:
	var enemy := _enemies[id]
	_enemies[id] = null
	game.enemies.remove_mirror(enemy)
