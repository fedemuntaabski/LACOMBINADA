class_name HostSync
extends GameSync
## El anfitrión: recibe cómo manejan los demás y les cuenta la partida.
##
## Las posiciones van en una foto, quince veces por segundo y sin confirmar: si una se pierde, la siguiente la
## reemplaza. Cada invitado tiene la suya: trae los zombis que ve en su pantalla y un cuarto de los demás, y siempre la
## lista de los que siguen vivos. Salen en cuadros distintos, para que armarlas no se junte. Si alguien dobla entre dos
## fotos, sale una chiquita solo con las camionetas. Lo que pasa una sola vez (un orbe, una mejora) va por el canal que
## no pierde nada.

const SNAPSHOT_TIME := 1.0 / 15.0
## Al que la conexión no le da abasto le van menos: es preferible ver pocas y frescas que todas y viejas.
const CLOGGED_TIME := 1.0 / 9.0
## Si alguna camioneta dobla, es lo que más se nota: entre dos fotos sale una chiquita, a lo sumo una cada tanto.
const TURN_TIME := 0.04
## Con más zombis que estos en la pantalla, los que están más lejos que CLOSE de su camioneta van foto por medio: así
## la foto siempre entra en un solo paquete de internet, que si se parte en dos se pierde el doble.
const CROWDED := 130
const CLOSE := 250.0
## Cuántas fotos descansa el número de un zombi que murió antes de que lo use otro.
const REST_SNAPSHOTS := 6
## Al que está sano y sin efectos le alcanza con el lugar. De qué tipo es se dice en sus primeras fotos y, por si se
## perdieron, una vez cada tantas vueltas.
const TYPE_NOTICES := 3
const TYPE_LAPS := 4
## En cuántas partes tiene que bajar la vida de un zombi para contarlo de nuevo antes de tiempo.
const HEALTH_STEPS := 60.0
## Cuántos que no vienen en la foto se juntan, a lo sumo, antes de escribirlos.
const MAX_SKIPPED := 4
## Con menos combustible que esta parte, el tanque viaja en todas las fotos: quedarse seco cambia cómo se maneja.
const LOW_FUEL := 0.1
## Lo que no apura (un orbe, la chatarra) se junta este tiempo: cada mensaje suelto pesa más por el sobre que por lo que
## lleva. Lo que hay que esquivar no espera: sale en el mismo cuadro, con todo lo que pasó en él.
const EVENT_WAIT := 0.12
const DANGER_WAIT := 0.0
## Al que pierde más que esta parte de los mensajes, las fotos le llevan una copia de los avisos de recién. Si el primero se
## perdió, llega mucho antes que esperar a que el navegador se dé cuenta y lo mande de nuevo. Cada uno va en dos o tres.
const COPY_LOSS := 0.02
const COPY_TIME := 0.15
const COPIES := 8
const COPY_BYTES := 250
## Cuánto se espera a que todos armen la partida, y cuánto de más al que no eligió su mejora.
const READY_WAIT := 12.0
const CHOICE_GRACE := 4.0
## Sin noticias de alguien por este tiempo, su camioneta frena.
const SILENCE := 0.6
const MAX_ID := 255

var _events := Packet.new()
var _snapshot := Packet.new()
var _clock := 0.0
var _next_id := 0
## El zombi que tiene cada número, y cuántas fotos le faltan descansar a los que quedaron libres.
var _by_id: Array[Enemy] = []
var _resting := PackedByteArray()
## Los números que están en uso, de menor a mayor.
var _alive_ids := PackedByteArray()
## Lo de cada invitado, por lugar: cuándo le toca la próxima foto, y cuántas lleva.
var _next_snapshot := PackedFloat32Array()
var _sent := PackedInt32Array()
var _told_wave := PackedInt32Array()
## En cuántas fotos falta decirle de qué tipo es cada zombi: primero todos los del lugar 0, después los del 1…
var _untold := PackedByteArray()
## Lo último que se le contó de las heridas y los efectos de cada zombi, en el mismo orden, y cuántos veía en su pantalla.
var _told_states := PackedInt32Array()
var _visible := PackedInt32Array()
## Cuánto falta para mandar lo que se juntó.
var _event_wait := INF
## Los avisos van numerados: así las copias no se cuentan dos veces. Los últimos que salieron, y cuándo.
var _event_number := 0
var _copies: Array[PackedByteArray] = []
var _copy_times := PackedFloat32Array()
var _missing: Array[int] = []
var _wait := 0.0
var _choice_time := 0.0
var _is_over := false
## Alguna camioneta cambió de dirección desde la última foto, y hacia dónde iba cada una.
var _has_turned := false
var _turn_told_at := 0.0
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
	_resting.resize(MAX_ID + 1)
	_untold.resize((MAX_ID + 1) * CoopSession.MAX_CREW)
	_told_states.resize((MAX_ID + 1) * CoopSession.MAX_CREW)
	_visible.resize(CoopSession.MAX_CREW)
	_next_snapshot.resize(CoopSession.MAX_CREW)
	_sent.resize(CoopSession.MAX_CREW)
	_told_wave.resize(CoopSession.MAX_CREW)
	for slot in CoopSession.MAX_CREW:
		_next_snapshot[slot] = SNAPSHOT_TIME * slot / CoopSession.MAX_CREW
	_points.resize(CoopSession.MAX_CREW)
	_directions.resize(CoopSession.MAX_CREW)
	_ages.resize(CoopSession.MAX_CREW)
	_times.resize(CoopSession.MAX_CREW)
	_times.fill(-1)
	_lags.resize(CoopSession.MAX_CREW)
	_lags.fill(-1.0)
	_copies.resize(COPIES)
	_copy_times.resize(COPIES)
	_copy_times.fill(-1.0)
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
	game.enemies.tombs_opened.connect(_on_tombs_opened)
	for truck in game.trucks:
		truck.player.cursed.connect(_on_cursed.bind(truck.slot))
	game.missions.started.connect(_on_mission_started)
	game.missions.finished.connect(_on_mission_finished)
	game.events.started.connect(_on_event_started)
	game.events.night_changed.connect(_on_night_changed)
	game.events.strike_warned.connect(_on_strike_warned)
	session.crew_left.connect(_on_crew_left)
	for truck in game.trucks:
		truck.relics.fired.connect(_on_relic_fired.bind(truck.slot))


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
		_event_wait = 0.0
	if _events.bytes.is_empty():
		return
	_event_wait = minf(_event_wait, EVENT_WAIT) - delta
	if _event_wait <= 0.0:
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
	for truck in game.trucks:
		var direction := game.player_direction if truck.slot == CoopSession.HOST else truck.direction
		if direction != _directions[truck.slot]:
			_directions[truck.slot] = direction
			_has_turned = true
	var tells_turn := _has_turned and _clock - _turn_told_at >= TURN_TIME
	if tells_turn:
		_has_turned = false
		_turn_told_at = _clock
	for truck in game.trucks:
		if truck.slot == CoopSession.HOST:
			continue
		if _clock >= _next_snapshot[truck.slot]:
			var wait := CLOGGED_TIME if session.link.is_clogged(truck.slot) else SNAPSHOT_TIME
			_next_snapshot[truck.slot] += wait * (1.0 + floorf((_clock - _next_snapshot[truck.slot]) / wait))
			_send_snapshot(truck)
		elif tells_turn:
			_send_trucks(truck.slot)
	if _event_wait <= 0.0 and not _events.bytes.is_empty():
		_flush()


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


func on_choice_opened(level: int, choosers: Array[int]) -> void:
	_choice_time = 0.0
	var mask := 0
	for slot in choosers:
		mask |= 1 << slot
	_events.add_byte(Event.CHOOSE)
	_events.add_short(level)
	_events.add_byte(mask)
	_event_wait = 0.0


func on_prize_given(slot: int, prize: UpgradeOption) -> void:
	_events.add_byte(Event.PRIZE)
	_events.add_byte(slot)
	_events.add_byte(prize.type)


func on_picked(slot: int, option: UpgradeOption) -> void:
	_events.add_byte(Event.PICKED)
	_events.add_byte(slot)
	_events.add_byte(option.type)
	_events.add_byte(option.weapon_type)


func on_resumed() -> void:
	_events.add_byte(Event.RESUME)
	_event_wait = 0.0


func _on_relic_fired(type: UpgradeOption.Type, center: Vector2, slot: int) -> void:
	_events.add_byte(Event.RELIC)
	_events.add_byte(slot)
	_events.add_byte(type)
	_events.add_point(center)
	_hurry(DANGER_WAIT)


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
	_hurry(DANGER_WAIT)


func _on_acid_landed(index: int, center: Vector2) -> void:
	_events.add_byte(Event.ACID_LANDED)
	_events.add_byte(index)
	_events.add_point(center)


func _on_bomb_thrown(center: Vector2) -> void:
	_events.add_byte(Event.BOMB)
	_events.add_point(center)
	_hurry(DANGER_WAIT)


func _on_volley_thrown(center: Vector2, angle: float, pattern: int) -> void:
	_events.add_byte(Event.VOLLEY)
	_events.add_point(center)
	_events.add_angle(angle)
	_events.add_byte(pattern)
	_hurry(DANGER_WAIT)


func _on_blast_set(kind: int, center: Vector2, fuse: float) -> void:
	_events.add_byte(Event.BLAST)
	_events.add_byte(kind)
	_events.add_point(center)
	_events.add_ratio(fuse / Boss.MAX_FUSE)
	_hurry(DANGER_WAIT)


func _on_special_started(center: Vector2, angle: float, kind: int) -> void:
	_events.add_byte(Event.SPECIAL)
	_events.add_point(center)
	_events.add_angle(angle)
	_events.add_byte(kind)
	_hurry(DANGER_WAIT)


func _on_leapt(enemy: Enemy, target: Vector2) -> void:
	_events.add_byte(Event.LEAPT)
	_events.add_byte(enemy.net_id)
	_events.add_point(target)
	_hurry(DANGER_WAIT)


func _on_summoned(enemy: Enemy) -> void:
	_events.add_byte(Event.SUMMONED)
	_events.add_byte(enemy.net_id)
	_hurry(DANGER_WAIT)


func _on_tombs_opened(enemy: Enemy, center: Vector2) -> void:
	_events.add_byte(Event.TOMBS_OPENED)
	_events.add_byte(enemy.net_id)
	_events.add_point(center)
	_hurry(DANGER_WAIT)


func _on_cursed(slot: int) -> void:
	_events.add_byte(Event.CURSED)
	_events.add_byte(slot)
	_hurry(0.0)


func _on_elite_warned(enemy: Enemy, target: Vector2) -> void:
	_events.add_byte(Event.ELITE_WARNED)
	_events.add_byte(enemy.net_id)
	_events.add_point(target)
	_event_wait = 0.0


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
	_hurry(DANGER_WAIT)


## Que lo que se juntó salga en `seconds`, o antes.
func _hurry(seconds: float) -> void:
	_event_wait = minf(_event_wait, seconds)


## Todo lo que pasó desde el último va en un solo mensaje.
func _flush() -> void:
	_event_wait = INF
	var packet := _message(CoopSession.Message.EVENTS)
	packet.add_byte(_event_number)
	_event_number = (_event_number + 1) & 0xff
	packet.bytes.append_array(_events.bytes)
	session.send(NetLink.EVERYONE, true, packet)
	_events.clear()
	var place := _event_number % COPIES
	_copies[place] = packet.bytes
	_copy_times[place] = _clock


## Con buena conexión no viaja nada de más.
func _start_snapshot(to: int, flags: int) -> Packet:
	var copied := 0
	if session.link.loss(to) > COPY_LOSS:
		for place in COPIES:
			if _copy_times[place] >= 0.0 and _clock - _copy_times[place] < COPY_TIME and _copies[place].size() < COPY_BYTES:
				copied |= 1 << place
	_snapshot.clear()
	_snapshot.add_byte(CoopSession.Message.SNAPSHOT)
	_snapshot.add_byte(_round)
	_snapshot.add_short(int(_clock * 1000.0))
	_snapshot.add_byte(flags | (WITH_EVENTS if copied != 0 else 0) | game.trucks.size() << 4)
	if copied != 0:
		var room := COPY_BYTES
		for i in COPIES:
			# Del más viejo al más nuevo, que es el orden en que se leen
			var place := (_event_number + 1 + i) % COPIES
			if copied & 1 << place and _copies[place].size() <= room:
				room -= _copies[place].size()
				_snapshot.add_byte(_copies[place].size())
				_snapshot.bytes.append_array(_copies[place])
		_snapshot.add_byte(0)
	return _snapshot


## La foto chiquita: hacia dónde van ahora las camionetas.
func _send_trucks(to: int) -> void:
	var packet := _start_snapshot(to, TRUCKS_ONLY)
	for truck in game.trucks:
		_add_truck(packet, truck, false)
	session.send(to, false, packet)


func _send_snapshot(to: Truck) -> void:
	var slot := to.slot
	var group := _sent[slot] % GROUPS
	# Los números del tablero cambian poco: van cada cuatro fotos, y apenas empieza otra oleada
	var with_board := group == 0 or game.enemies.current_wave != _told_wave[slot]
	var packet := _start_snapshot(slot, WITH_BOARD if with_board else 0)
	if with_board:
		_told_wave[slot] = game.enemies.current_wave
		_add_board(packet)
	for truck in game.trucks:
		_add_truck(packet, truck, group == 0)
	_number_enemies()
	_add_alive(packet)
	_add_enemies(packet, to)
	session.send(slot, false, packet)
	_sent[slot] += 1


func _add_board(packet: Packet) -> void:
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


## Los números de todos los vivos, siempre: el que no está se murió, y desaparece en el acto aunque se pierdan fotos.
func _add_alive(packet: Packet) -> void:
	packet.add_byte(_alive_ids.size())
	if _alive_ids.size() <= MAX_LISTED:
		packet.bytes.append_array(_alive_ids)
		return
	var mask_at := packet.bytes.size()
	packet.add_zeros(ALIVE_MASK_BYTES)
	for id in _alive_ids:
		packet.bytes[mask_at + (id >> 3)] |= 1 << (id & 7)


## De cada vivo, en el mismo orden, un sí o no: si en esta foto viene. Los que se ven en la pantalla de `to` vienen en
## todas; los demás, cuando le toca a su grupo.
func _add_enemies(packet: Packet, to: Truck) -> void:
	var sent := _sent[to.slot]
	var group := sent % GROUPS
	var lap := sent / GROUPS
	var told := to.slot * (MAX_ID + 1)
	var me := Packet.rounded_point(to.player.position)
	var corner := screen_corner(me)
	# Los que se veían en la foto anterior: contarlos aparte costaría otra vuelta
	var is_crowded := _visible[to.slot] > CROWDED
	var visible := 0
	# Los "no" se juntan y se escriben con el próximo que viene: son muchos, y cada llamada cuesta
	var skipped := 0
	for id in _alive_ids:
		if skipped == MAX_SKIPPED:
			packet.add_bits(0, skipped)
			skipped = 0
		var enemy := _by_id[id]
		var point := enemy.get_position()
		var local := point - corner
		var is_visible := local.x >= 0.0 and local.y >= 0.0 and local.x < SCREEN_SIZE.x and local.y < SCREEN_SIZE.y
		if is_visible:
			visible += 1
		# El recién aparecido no espera a que le toque a su grupo, y los jefes y mini jefes atacan desde lejos
		if _untold[told + id] == 0 and not enemy.is_boss and not enemy.is_elite and not enemy.is_rooted:
			if is_visible:
				if is_crowded and (id + sent) & 1 and (absf(point.x - me.x) > CLOSE or absf(point.y - me.y) > CLOSE):
					skipped += 1
					continue
			elif id % GROUPS != group:
				skipped += 1
				continue
		# De qué tipo es se dice en sus primeras fotos y, por si se perdieron, una vez cada tantas vueltas
		var tells_type := id % GROUPS == group and (id / GROUPS + lap) % TYPE_LAPS == 0
		if _untold[told + id] > 0:
			_untold[told + id] -= 1
			tells_type = true
		# Las torretas y los capullos también: son pocos, y el que no los ve no sabe qué hay que romper.
		# Los que además cuentan qué están haciendo lo dicen siempre: el que lee tiene que saber qué sigue
		tells_type = tells_type or enemy.is_boss or enemy.type == Enemy.Type.ARMORED or enemy.is_rooted
		# Las heridas y los efectos, solo cuando cambian y, por si se perdió, cuando le toca a su grupo
		var state := 0
		if enemy.health < enemy.max_health:
			state = 1 + int(enemy.health / enemy.max_health * HEALTH_STEPS)
		if enemy.timers_running:
			state |= (256 if enemy.is_chilled() else 0) | (512 if enemy.is_burning() else 0)
		if not enemy.alive:
			state |= 1024
		var is_full := tells_type or state != _told_states[told + id] or state != 0 and id % GROUPS == group
		_told_states[told + id] = state
		# Todo junto en un solo número, que es más rápido que escribirlo por partes: viene, trae algo más, está en la pantalla
		if is_visible:
			packet.add_bits((1 | (2 if is_full else 0) | 4 | roundi(local.x / SCREEN_SIZE.x * SCREEN_STEPS) << 3
					| roundi(local.y / SCREEN_SIZE.y * SCREEN_STEPS) << 3 + SCREEN_BITS) << skipped, skipped + 3 + SCREEN_BITS * 2)
		else:
			packet.add_bits((1 | (2 if is_full else 0) | clampi(roundi(point.x / Arena.size.x * Packet.POINT_STEPS), 0, 4095) << 3
					| clampi(roundi(point.y / Arena.size.y * Packet.POINT_STEPS), 0, 4095) << 15) << skipped, skipped + 27)
		skipped = 0
		if is_full:
			_add_extras(packet, enemy, tells_type)
	packet.add_bits(0, skipped)
	packet.align()
	_visible[to.slot] = visible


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


## Lo que tiene un zombi además del lugar.
func _add_extras(packet: Packet, enemy: Enemy, tells_type: bool) -> void:
	var flags := Flag.TOLD if tells_type else 0
	# Casi ninguno tiene hielo, fuego ni heridas: se mira primero lo que descarta a todos juntos
	if enemy.timers_running:
		if enemy.is_chilled():
			flags |= Flag.CHILLED
		if enemy.is_burning():
			flags |= Flag.BURNING
	if not enemy.alive:
		flags |= Flag.DYING
	var is_wounded := enemy.health < enemy.max_health
	if is_wounded:
		flags |= Flag.WOUNDED
	packet.add_bits(flags, FLAG_BITS)
	if tells_type:
		packet.add_bits(enemy.type | (Look.ELITE if enemy.is_elite else 0) | (Look.VARIANT if enemy.is_variant else 0)
				| (Look.SUMMONED if enemy.is_summoned else 0), LOOK_BITS)
	if is_wounded:
		packet.add_bits(clampi(ceili(enemy.health / enemy.max_health * 255.0), 0, 255), 8)
	if enemy is Boss or enemy is ArmoredZombie:
		packet.align()
		enemy.write_state(packet)


## Anota quién tiene cada número y les pone uno a los nuevos. Van en ronda, para que uno no herede enseguida el de
## otro que acaba de morir.
func _number_enemies() -> void:
	for id in _alive_ids:
		_by_id[id] = null
	var has_new := false
	for enemy in game.enemies.enemies:
		if enemy.net_id == 0:
			has_new = true
		elif enemy.alive or not enemy.can_be_removed():  # el que ya no tiene nada más para mostrar no viaja
			_by_id[enemy.net_id] = enemy
	for id in _alive_ids:
		if _by_id[id] == null:
			_resting[id] = REST_SNAPSHOTS
	if has_new:
		for enemy in game.enemies.enemies:
			if enemy.net_id > 0:
				continue
			for i in MAX_ID:
				_next_id = _next_id % MAX_ID + 1
				if _by_id[_next_id] == null and _resting[_next_id] == 0:
					_by_id[_next_id] = enemy
					enemy.net_id = _next_id
					for slot in CoopSession.MAX_CREW:
						_untold[slot * (MAX_ID + 1) + _next_id] = TYPE_NOTICES
					break
	_alive_ids.clear()
	for id in range(1, MAX_ID + 1):
		if _by_id[id] != null:
			_alive_ids.append(id)
		elif _resting[id] > 0:
			_resting[id] -= 1
