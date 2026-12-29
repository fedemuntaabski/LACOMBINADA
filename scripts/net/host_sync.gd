class_name HostSync
extends GameSync
## El anfitrión: recibe cómo manejan los demás y les cuenta la partida.
##
## Las posiciones van en una foto, quince veces por segundo y sin confirmar: si una se pierde, la siguiente la
## reemplaza. En cada una van los zombis que están cerca de alguna camioneta y un cuarto de los demás. Si alguien dobla
## entre dos fotos, sale una chiquita solo con las camionetas. Lo que pasa una sola vez (un orbe, una mejora) va por el
## canal que no pierde nada.

const SNAPSHOT_TIME := 1.0 / 15.0
## Si alguna camioneta dobla, es lo que más se nota: a partir de este momento entre dos fotos sale una chiquita, a lo sumo
## una.
const TURN_TIME := 1.0 / 60.0
## Más cerca que esto de una camioneta, a lo ancho y a lo alto, un zombi viaja en todas las fotos.
const NEAR := 280.0
## En cuántas fotos seguidas se avisa que un zombi murió, por si alguna se pierde.
const GONE_NOTICES := 3
## Al que está sano y sin efectos le alcanza con el lugar. De qué tipo es se dice en sus primeras fotos y, por si se
## perdieron, una vez cada tantas vueltas.
const TYPE_NOTICES := 3
const TYPE_LAPS := 4
## Con menos combustible que esta parte, el tanque viaja en todas las fotos: quedarse seco cambia cómo se maneja.
const LOW_FUEL := 0.1
## Lo que no apura se junta este tiempo: cada mensaje suelto pesa más por el sobre que por lo que lleva.
const EVENT_WAIT := 0.066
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
## El zombi que tiene cada número, y en cuántas fotos falta avisar que murió.
var _by_id: Array[Enemy] = []
var _gone := PackedByteArray()
## Los números de la foto anterior y los de ahora, y los que murieron hace poco.
var _before := PackedByteArray()
var _now := PackedByteArray()
var _gone_ids := PackedByteArray()
## Dónde está cada camioneta, para saber qué zombis tiene cerca.
var _near_points := PackedVector2Array()
var _near_ids := PackedByteArray()
var _group_ids := PackedByteArray()
var _group := 0
## Cuántas vueltas dieron los grupos, y en cuántas fotos falta decir de qué tipo es cada zombi.
var _lap := 0
var _told_wave := 0
var _untold := PackedByteArray()
var _event_timer := 0.0
var _is_urgent := false
var _missing: Array[int] = []
var _wait := 0.0
var _choice_time := 0.0
var _is_over := false
## Alguna camioneta cambió de dirección desde la última foto, y hacia dónde iba cada una.
var _has_turned := false
var _is_turn_told := false
var _directions := PackedVector2Array()
## De cada invitado, por lugar: dónde dijo que estaba, hace cuánto, y la hora de su mensaje (-1: ninguno).
var _points := PackedVector2Array()
var _ages := PackedFloat32Array()
var _times := PackedInt32Array()
## Cuánto se atrasan los avisos de cada uno, y el reloj para medirlo: corre siempre, como el de los invitados.
var _lags := PackedFloat32Array()
var _real_clock := 0.0


func _init(game_: Game, session_: CoopSession) -> void:
	super(game_, session_)
	_by_id.resize(MAX_ID + 1)
	_gone.resize(MAX_ID + 1)
	_untold.resize(MAX_ID + 1)
	_points.resize(CoopSession.MAX_CREW)
	_directions.resize(CoopSession.MAX_CREW)
	_ages.resize(CoopSession.MAX_CREW)
	_times.resize(CoopSession.MAX_CREW)
	_times.fill(-1)
	_lags.resize(CoopSession.MAX_CREW)
	_lags.fill(-1.0)
	_missing.assign(session.crew.filter(func(who: int) -> bool: return who != CoopSession.HOST))
	for truck in game.trucks:
		_points[truck.slot] = truck.player.position
	game.waiting = true
	for station in game.loot.stations:
		_on_item_added(LootManager.Kind.STATION, station.position)
	for center in game.loot.scrap:
		_on_item_added(LootManager.Kind.SCRAP, center)
	game.loot.item_added.connect(_on_item_added)
	game.loot.orb_added.connect(_on_orb_added)
	game.loot.taken.connect(_on_taken)
	game.enemies.acid_spat.connect(_on_acid_spat)
	game.enemies.acid_landed.connect(_on_acid_landed)
	game.enemies.bomb_thrown.connect(_on_bomb_thrown)
	game.enemies.volley_thrown.connect(_on_volley_thrown)
	game.enemies.blast_set.connect(_on_blast_set)
	game.enemies.special_started.connect(_on_special_started)
	game.enemies.leapt.connect(_on_leapt)
	game.enemies.summoned.connect(_on_summoned)
	game.enemies.elite_warned.connect(_on_elite_warned)
	game.missions.started.connect(_on_mission_started)
	game.missions.finished.connect(_on_mission_finished)
	game.events.started.connect(_on_event_started)
	game.events.night_changed.connect(_on_night_changed)
	game.events.strike_warned.connect(_on_strike_warned)
	game.events.hunt_ended.connect(_on_hunt_ended)
	session.crew_left.connect(_on_crew_left)


func process(delta: float) -> void:
	_real_clock += delta
	if game.waiting:
		_wait += delta
		if _missing.is_empty() or _wait > READY_WAIT:
			game.waiting = false
			on_resumed()
	elif game.is_choosing():
		_choice_time += delta
		if _choice_time > GameConfig.COOP_CHOICE_TIME + CHOICE_GRACE:
			game.skip_undecided()
	if game.is_over() and not _is_over:
		_is_over = true
		_events.add_byte(Event.WON if game.is_won else Event.OVER)
		_is_urgent = true
	_event_timer += delta
	if _is_urgent or _event_timer >= EVENT_WAIT:
		_flush()


## Mueve las camionetas de los demás hasta donde deberían ir ahora.
func drive(delta: float) -> void:
	for truck in game.trucks:
		if truck.slot == CoopSession.HOST:
			continue
		_ages[truck.slot] += delta
		if _ages[truck.slot] > SILENCE:
			truck.direction = Vector2.ZERO
		var guess := clampf(_ages[truck.slot] + session.link.delay(truck.slot), 0.0, MAX_GUESS)
		truck.player.follow(delta, _points[truck.slot] + truck.direction.normalized() * truck.player.current_speed() * guess, truck.direction)


## La partida avanzó un cuadro.
func after_step(delta: float) -> void:
	_clock += delta
	_snapshot_timer += delta
	for truck in game.trucks:
		var direction := game.player_direction if truck.slot == CoopSession.HOST else truck.direction
		if direction != _directions[truck.slot]:
			_directions[truck.slot] = direction
			_has_turned = true
	if _snapshot_timer >= SNAPSHOT_TIME:
		_snapshot_timer = fmod(_snapshot_timer, SNAPSHOT_TIME)
		_has_turned = false
		_is_turn_told = false
		_send_snapshot()
	elif _has_turned and not _is_turn_told and _snapshot_timer >= TURN_TIME:
		_has_turned = false
		_is_turn_told = true
		_send_trucks()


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
			_ages[from] = _lateness(_lags, from, time, _real_clock)
			truck.direction = direction


func on_choice_opened(level: int) -> void:
	_choice_time = 0.0
	_events.add_byte(Event.CHOOSE)
	_events.add_short(level)
	_is_urgent = true


func on_picked(slot: int, option: UpgradeOption) -> void:
	_events.add_byte(Event.PICKED)
	_events.add_byte(slot)
	_events.add_byte(option.type)
	_events.add_byte(option.weapon_type)


func on_resumed() -> void:
	_events.add_byte(Event.RESUME)
	_is_urgent = true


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


func _on_volley_thrown(center: Vector2, angle: float, pattern: int) -> void:
	_events.add_byte(Event.VOLLEY)
	_events.add_point(center)
	_events.add_angle(angle)
	_events.add_byte(pattern)


func _on_blast_set(kind: int, center: Vector2, fuse: float) -> void:
	_events.add_byte(Event.BLAST)
	_events.add_byte(kind)
	_events.add_point(center)
	_events.add_ratio(fuse / Boss.MAX_FUSE)


func _on_special_started(center: Vector2, angle: float, kind: int) -> void:
	_events.add_byte(Event.SPECIAL)
	_events.add_point(center)
	_events.add_angle(angle)
	_events.add_byte(kind)


func _on_leapt(enemy: Enemy, target: Vector2) -> void:
	_events.add_byte(Event.LEAPT)
	_events.add_byte(enemy.net_id)
	_events.add_point(target)


func _on_summoned(enemy: Enemy) -> void:
	_events.add_byte(Event.SUMMONED)
	_events.add_byte(enemy.net_id)


func _on_elite_warned(enemy: Enemy, target: Vector2) -> void:
	_events.add_byte(Event.ELITE_WARNED)
	_events.add_byte(enemy.net_id)
	_events.add_point(target)
	_is_urgent = true


func _on_mission_started(mission: Mission) -> void:
	_events.add_byte(Event.MISSION_STARTED)
	_events.add_byte(mission.kind)
	_events.add_byte(mission.reward)
	_events.add_short(int(mission.goal))
	_events.add_short(int(mission.time_left * 10.0))
	_events.add_point(mission.place)


func _on_mission_finished(_mission: Mission, success: bool) -> void:
	_events.add_byte(Event.MISSION_FINISHED)
	_events.add_byte(int(success))


func _on_event_started(kind: EventManager.Kind, place: Vector2) -> void:
	_events.add_byte(Event.EVENT_STARTED)
	_events.add_byte(kind)
	_events.add_point(place)


## Sin ventaja viaja como 255: amaneció.
func _on_night_changed(boon: int) -> void:
	_events.add_byte(Event.NIGHT)
	_events.add_byte(boon & 0xff)


func _on_strike_warned(kind: EventManager.Strike, place: Vector2, delay: float) -> void:
	_events.add_byte(Event.STRIKE)
	_events.add_byte(kind)
	_events.add_point(place)
	_events.add_short(int(delay * 1000.0))


func _on_hunt_ended(caught: bool) -> void:
	_events.add_byte(Event.HUNT_ENDED)
	_events.add_byte(int(caught))


## Todo lo que pasó desde el último va en un solo mensaje.
func _flush() -> void:
	_event_timer = 0.0
	_is_urgent = false
	if _events.bytes.is_empty():
		return
	var packet := _message(CoopSession.Message.EVENTS)
	packet.bytes.append_array(_events.bytes)
	session.send(NetLink.EVERYONE, true, packet)
	_events.clear()


func _start_snapshot(group: int) -> Packet:
	_snapshot.clear()
	_snapshot.add_byte(CoopSession.Message.SNAPSHOT)
	_snapshot.add_byte(_round)
	_snapshot.add_short(int(_clock * 1000.0))
	_snapshot.add_byte(group | game.trucks.size() << 4)
	return _snapshot


## La foto chiquita: hacia dónde van ahora las camionetas.
func _send_trucks() -> void:
	var packet := _start_snapshot(TRUCKS_ONLY)
	for truck in game.trucks:
		_add_truck(packet, truck, false)
	session.send(NetLink.EVERYONE, false, packet)


func _send_snapshot() -> void:
	# Los números del tablero cambian poco: van con el primer grupo, y apenas empieza otra oleada
	var with_board := _group == 0 or game.enemies.current_wave != _told_wave
	var packet := _start_snapshot(_group | (WITH_BOARD if with_board else 0))
	if with_board:
		_told_wave = game.enemies.current_wave
		packet.add_byte(mini(game.enemies.current_wave, 255))
		packet.add_short(game.enemies.total_kills)
		packet.add_short(int(game.day.moment * 65535.0))
		packet.add_byte(mini(game.player.level, 255))
		packet.add_int(game.player.current_xp)
		packet.add_int(game.player.xp_to_next_level)
		packet.add_byte(game.loot.stations.size())
		for station in game.loot.stations:
			packet.add_byte(station.pack())
		var mission := game.missions.current
		packet.add_short(int(mission.progress * 10.0) if mission != null else 0)
		packet.add_short(int(mission.time_left * 10.0) if mission != null else 0)
		packet.add_point(mission.place if mission != null else Vector2.ZERO)
	for truck in game.trucks:
		_add_truck(packet, truck, _group == 0)
	_number_enemies()
	_add_gone(packet)
	_add_near(packet)
	_add_group(packet)
	session.send(NetLink.EVERYONE, false, packet)
	_group = (_group + 1) % GROUPS
	if _group == 0:
		_lap += 1


## Los que murieron hace poco, para que desaparezcan en el acto y no cuando le toque a su grupo.
func _add_gone(packet: Packet) -> void:
	for id in _before:
		if _by_id[id] == null and _gone[id] == 0:
			_gone[id] = GONE_NOTICES
			_gone_ids.append(id)
	packet.add_byte(_gone_ids.size())
	for i in range(_gone_ids.size() - 1, -1, -1):
		var id := _gone_ids[i]
		packet.add_byte(id)
		_gone[id] -= 1
		if _gone[id] == 0:
			_gone_ids.remove_at(i)


func _add_near(packet: Packet) -> void:
	_near_ids.clear()
	_near_points.clear()
	for truck in game.trucks:
		_near_points.append(truck.player.position)
	for id in _now:
		if id % GROUPS == _group:
			continue
		var enemy := _by_id[id]
		var point := enemy.position
		# El recién aparecido no espera a que le toque a su grupo, y los mini jefes embisten desde lejos
		var is_near := enemy.is_boss or enemy.is_elite or _untold[id] > 0
		for center in _near_points:
			if absf(point.x - center.x) < NEAR and absf(point.y - center.y) < NEAR:
				is_near = true
				break
		if is_near:
			_near_ids.append(id)
	packet.add_byte(_near_ids.size())
	for id in _near_ids:
		packet.add_byte(id)
	_add_enemies(packet, _near_ids, false)


## El grupo va completo: el que falta es porque ya no está.
func _add_group(packet: Packet) -> void:
	_group_ids.clear()
	for id in range(_group, MAX_ID + 1, GROUPS):
		if _by_id[id] != null:
			_group_ids.append(id)
	packet.add_byte(_group_ids.size())
	if _group_ids.size() > MAX_LISTED:
		var mask_at := packet.bytes.size()
		packet.add_zeros(GROUP_MASK_BYTES)
		for id in _group_ids:
			var place := id / GROUPS
			packet.bytes[mask_at + place / 8] |= 1 << place % 8
	else:
		packet.bytes.append_array(_group_ids)
	_add_enemies(packet, _group_ids, true)


## Después de los números, un sí o no por cada zombi dice cuáles traen algo más que el lugar.
func _add_enemies(packet: Packet, ids: PackedByteArray, reminds_type: bool) -> void:
	var full_at := packet.bytes.size()
	packet.add_zeros((ids.size() + 7) / 8)
	for i in ids.size():
		var id := ids[i]
		var enemy := _by_id[id]
		if _untold[id] > 0:
			_untold[id] -= 1
		elif not (reminds_type and (id / GROUPS + _lap) % TYPE_LAPS == 0) and _is_plain(enemy):
			packet.add_point(enemy.position)
			continue
		packet.bytes[full_at + i / 8] |= 1 << i % 8
		_add_enemy(packet, enemy)


## Si no hay nada para contar de este zombi, además de dónde está.
func _is_plain(enemy: Enemy) -> bool:
	return enemy.alive and enemy.health >= enemy.max_health and not (enemy is Boss or enemy is ArmoredZombie) \
			and not (enemy.timers_running and (enemy.is_chilled() or enemy.is_burning()))


func _add_truck(packet: Packet, truck: Truck, with_extras: bool) -> void:
	var player := truck.player
	with_extras = with_extras or player.repair > 0.0 or player.fuel < player.max_fuel * LOW_FUEL
	packet.add_byte(truck.slot | (TruckFlag.ALIVE if player.alive else 0) | (TruckFlag.MOVING if player.is_moving() else 0)
			| (TruckFlag.SHIELD if player.shield_ready else 0) | (TruckFlag.GRACE if player.grace > 0.0 else 0)
			| (TruckFlag.REACTION if player.reactions % 2 == 1 else 0)
			| (TruckFlag.EXTRAS if with_extras else 0))
	packet.add_point(player.position)
	# En los cinco bits que sobran, la cuenta de la vida que recuperó aplastando zombis
	packet.add_byte(roundi(fposmod(player.rotation, TAU) / TAU * 8.0) & 7 | (int(player.salvaged) & 31) << 3)
	packet.add_short(ceili(player.health * 10.0))
	if with_extras:
		packet.add_ratio(player.fuel / player.max_fuel)
		packet.add_ratio(player.repair)


func _add_enemy(packet: Packet, enemy: Enemy) -> void:
	var flags := 0
	# Casi ninguno tiene hielo, fuego ni heridas: se mira primero lo que descarta a todos juntos
	if enemy.timers_running:
		if enemy.is_chilled():
			flags |= Flag.CHILLED
		if enemy.is_burning():
			flags |= Flag.BURNING
	if enemy.has_variant_flag():
		flags |= Flag.VARIANT
	elif not enemy.alive:
		flags |= Flag.DYING
	var is_wounded := enemy.health < enemy.max_health
	if is_wounded:
		flags |= Flag.WOUNDED
	packet.add_byte(enemy.type_code() | flags)
	packet.add_point(enemy.position)
	if is_wounded:
		packet.add_ratio(enemy.health / enemy.max_health)
	if enemy is Boss or enemy is ArmoredZombie:
		enemy.write_state(packet)


## Anota quién tiene cada número y les pone uno a los nuevos. Van en ronda, para que uno no herede enseguida el de
## otro que acaba de morir.
func _number_enemies() -> void:
	var swap := _before
	_before = _now
	_now = swap
	_now.clear()
	for id in _before:
		_by_id[id] = null
	var has_new := false
	for enemy in game.enemies.enemies:
		if enemy.net_id == 0:
			has_new = true
		elif enemy.alive or not enemy.can_be_removed():  # el que ya no tiene nada más para mostrar no viaja
			_by_id[enemy.net_id] = enemy
			_now.append(enemy.net_id)
	if not has_new:
		return
	for enemy in game.enemies.enemies:
		if enemy.net_id > 0:
			continue
		for i in MAX_ID:
			_next_id = _next_id % MAX_ID + 1
			if _by_id[_next_id] == null and _gone[_next_id] == 0 and not _before.has(_next_id):
				_by_id[_next_id] = enemy
				enemy.net_id = _next_id
				_untold[_next_id] = TYPE_NOTICES
				_now.append(_next_id)
				break
