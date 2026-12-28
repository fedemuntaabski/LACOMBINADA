class_name HostSync
extends GameSync
## El anfitrión: recibe cómo manejan los demás y les cuenta la partida.
##
## Las posiciones van en una foto completa, quince veces por segundo y sin confirmar: si una se pierde, la
## siguiente la reemplaza. Lo que pasa una sola vez (un orbe, una mejora) va por el canal que no pierde nada.

const SNAPSHOT_TIME := 1.0 / 15.0
## Cuánto se espera a que todos armen la partida, y cuánto de más al que no eligió su mejora.
const READY_WAIT := 12.0
const CHOICE_GRACE := 4.0
## Sin noticias de alguien por este tiempo, su camioneta frena.
const SILENCE := 0.6
const MAX_ID := 255

var _events := Packet.new()
var _snapshot := Packet.new()
var _clock := 0.0
var _snapshot_timer := 0.0
var _next_id := 0
## Números usados por los zombis vivos.
var _used := PackedByteArray()
var _missing: Array[int] = []
var _wait := 0.0
var _choice_time := 0.0
var _is_over := false
## De cada invitado, por lugar: dónde dijo que estaba, hace cuánto, y la hora de su mensaje (-1: ninguno).
var _points := PackedVector2Array()
var _ages := PackedFloat32Array()
var _times := PackedInt32Array()


func _init(game_: Game, session_: CoopSession) -> void:
	super(game_, session_)
	_used.resize(MAX_ID + 1)
	_points.resize(CoopSession.MAX_CREW)
	_ages.resize(CoopSession.MAX_CREW)
	_times.resize(CoopSession.MAX_CREW)
	_times.fill(-1)
	_missing.assign(session.crew.filter(func(who: int) -> bool: return who != CoopSession.HOST))
	for truck in game.trucks:
		_points[truck.slot] = truck.player.position
	game.waiting = true
	for center in game.loot.fuel:
		_on_item_added(LootManager.Kind.FUEL, center)
	for center in game.loot.scrap:
		_on_item_added(LootManager.Kind.SCRAP, center)
	game.loot.item_added.connect(_on_item_added)
	game.loot.orb_added.connect(_on_orb_added)
	game.loot.taken.connect(_on_taken)
	game.enemies.acid_spat.connect(_on_acid_spat)
	game.enemies.acid_landed.connect(_on_acid_landed)
	game.enemies.bomb_thrown.connect(_on_bomb_thrown)
	session.crew_left.connect(_on_crew_left)


func process(delta: float) -> void:
	if game.waiting:
		_wait += delta
		if _missing.is_empty() or _wait > READY_WAIT:
			game.waiting = false
			_events.add_byte(Event.RESUME)
	elif game.is_choosing():
		_choice_time += delta
		if _choice_time > GameConfig.COOP_CHOICE_TIME + CHOICE_GRACE:
			game.skip_undecided()
	if game.is_lost() and not _is_over:
		_is_over = true
		_events.add_byte(Event.OVER)
	_flush()


## Mueve las camionetas de los demás hasta donde deberían ir ahora.
func drive(delta: float) -> void:
	for truck in game.trucks:
		if truck.slot == CoopSession.HOST:
			continue
		_ages[truck.slot] += delta
		if _ages[truck.slot] > SILENCE:
			truck.direction = Vector2.ZERO
		var guess := minf(_ages[truck.slot] + session.link.delay(truck.slot), MAX_GUESS)
		truck.player.follow(delta, _points[truck.slot] + truck.direction.normalized() * truck.player.current_speed() * guess, truck.direction)


## La partida avanzó un cuadro.
func after_step(delta: float) -> void:
	_clock += delta
	_snapshot_timer += delta
	if _snapshot_timer >= SNAPSHOT_TIME:
		_snapshot_timer = fmod(_snapshot_timer, SNAPSHOT_TIME)
		_send_snapshot()


func receive(from: int, type: CoopSession.Message, packet: Packet) -> void:
	var truck := game.truck_at(from)
	if truck == null or from == CoopSession.HOST:
		return
	match type:
		CoopSession.Message.READY:
			_missing.erase(from)
		CoopSession.Message.PICK:
			var option := read_option(packet)
			if option != null:
				game.choose(from, option)
		CoopSession.Message.DRIVE:
			var time := packet.read_short()
			var point := packet.read_point()
			var direction := unpack_direction(packet.read_byte())
			if packet.broken or (_times[from] >= 0 and not Packet.is_newer(time, _times[from])):
				return
			_times[from] = time
			_points[from] = Player.clamped_to_world(point)
			_ages[from] = 0.0
			truck.direction = direction


func on_choice_opened(level: int) -> void:
	_choice_time = 0.0
	_events.add_byte(Event.CHOOSE)
	_events.add_short(level)


func on_picked(slot: int, option: UpgradeOption) -> void:
	_events.add_byte(Event.PICKED)
	_events.add_byte(slot)
	_events.add_byte(option.type)
	_events.add_byte(option.weapon_type)


func on_resumed() -> void:
	_events.add_byte(Event.RESUME)


func _on_crew_left(slot: int) -> void:
	_missing.erase(slot)
	_events.add_byte(Event.LEFT)
	_events.add_byte(slot)
	game.remove_truck(slot)


func _on_item_added(kind: LootManager.Kind, center: Vector2) -> void:
	_events.add_byte(Event.ITEM_ADDED)
	_events.add_byte(kind)
	_events.add_point(center)


func _on_orb_added(orb: XPOrb) -> void:
	_events.add_byte(Event.ORB_ADDED)
	_events.add_byte(orb.rarity)
	_events.add_point(orb.position)


func _on_taken(kind: LootManager.Kind, index: int) -> void:
	_events.add_byte(Event.TAKEN)
	_events.add_byte(kind)
	_events.add_short(index)


func _on_acid_spat(enemy: Enemy, shot: AcidShot) -> void:
	_events.add_byte(Event.ACID_SPAT)
	_events.add_byte(enemy.net_id)
	_events.add_point(shot.position)
	_events.add_angle(shot.velocity.angle())


func _on_acid_landed(index: int, center: Vector2) -> void:
	_events.add_byte(Event.ACID_LANDED)
	_events.add_byte(index)
	_events.add_point(center)


func _on_bomb_thrown(center: Vector2) -> void:
	_events.add_byte(Event.BOMB)
	_events.add_point(center)


## Todo lo que pasó en el cuadro va en un solo mensaje.
func _flush() -> void:
	if _events.bytes.is_empty():
		return
	var packet := _message(CoopSession.Message.EVENTS)
	packet.bytes.append_array(_events.bytes)
	session.send(NetLink.EVERYONE, true, packet)
	_events.clear()


func _send_snapshot() -> void:
	var packet := _snapshot
	packet.clear()
	packet.add_byte(CoopSession.Message.SNAPSHOT)
	packet.add_byte(_round)
	packet.add_short(int(_clock * 1000.0))
	packet.add_byte(mini(game.enemies.current_wave, 255))
	packet.add_short(game.enemies.total_kills)
	packet.add_short(int(game.day.moment * 65535.0))
	packet.add_byte(mini(game.player.level, 255))
	packet.add_int(game.player.current_xp)
	packet.add_int(game.player.xp_to_next_level)
	packet.add_byte(game.trucks.size())
	for truck in game.trucks:
		_add_truck(packet, truck)
	_number_enemies()
	for enemy in game.enemies.enemies:
		if enemy.net_id > 0 and (enemy.alive or not enemy.can_be_removed()):
			_add_enemy(packet, enemy)
	session.send(NetLink.EVERYONE, false, packet)


func _add_truck(packet: Packet, truck: Truck) -> void:
	var player := truck.player
	packet.add_byte(truck.slot | (TruckFlag.ALIVE if player.alive else 0) | (TruckFlag.MOVING if player.is_moving() else 0)
			| (TruckFlag.SHIELD if player.shield_ready else 0) | (TruckFlag.GRACE if player.grace > 0.0 else 0))
	packet.add_point(player.position)
	packet.add_byte(roundi(fposmod(player.rotation, TAU) / TAU * 8.0) & 7)
	packet.add_short(ceili(player.health * 10.0))
	packet.add_ratio(player.fuel / player.max_fuel)
	packet.add_ratio(player.repair)


func _add_enemy(packet: Packet, enemy: Enemy) -> void:
	packet.add_byte(enemy.net_id)
	var flags := 0
	if enemy.is_chilled():
		flags |= Flag.CHILLED
	if enemy.is_burning():
		flags |= Flag.BURNING
	if not enemy.alive:
		flags |= Flag.DYING
	if enemy is Boss and enemy.enraged:
		flags |= Flag.ENRAGED
	var health := ceili(enemy.health / enemy.max_health * 255.0)
	if health < 255:
		flags |= Flag.WOUNDED
	packet.add_byte(enemy.type | flags)
	packet.add_point(enemy.position)
	if health < 255:
		packet.add_byte(clampi(health, 0, 255))
	if enemy is BruiserBoss:
		packet.add_byte(enemy.state)
		packet.add_ratio(enemy.time_left() / 2.0)
		packet.add_angle(enemy.charge_direction().angle())


## Les pone número a los nuevos. Van en ronda, para que uno no herede enseguida el de otro que acaba de morir.
func _number_enemies() -> void:
	_used.fill(0)
	for enemy in game.enemies.enemies:
		_used[enemy.net_id] = 1
	for enemy in game.enemies.enemies:
		if enemy.net_id > 0:
			continue
		for i in MAX_ID:
			_next_id = _next_id % MAX_ID + 1
			if _used[_next_id] == 0:
				_used[_next_id] = 1
				enemy.net_id = _next_id
				break
