class_name GuestSync
extends GameSync
## Un invitado: su camioneta responde al instante y todo lo demás es un reflejo de lo que cuenta el anfitrión.
##
## Entre una foto y la siguiente los zombis siguen caminando a la misma velocidad; cuando llega la próxima, la
## diferencia se corrige de a poco. Por eso alcanzan quince fotos por segundo y no se nota la demora.

## Cada cuánto avisa dónde está, andando y quieto. Si cambia de dirección avisa en el acto.
const DRIVE_TIME := 1.0 / 10.0
const STILL_TIME := 1.0 / 4.0
## Si se pierden mensajes, el que cuenta que dobló se repite enseguida: es el que más se nota si falta.
const REPEAT_TIME := 0.035
const REPEATS := 2
## Cuántos avisos adelantados se guardan, a la espera del que falta en el medio.
const MAX_EARLY := 32
## Qué tan rápido se corrige un reflejo (partes por segundo).
const BLEND := 14.0
## Lo mismo para las camionetas de los demás: más suave, porque se las mira de cerca.
const TRUCK_BLEND := 10.0
## Cuánto dura el hielo o el fuego de un reflejo si no llegan noticias: más que la vuelta de un grupo entero, para
## que no parpadee aunque se pierda una foto.
const EFFECT_TIME := 0.6
## Más lejos que esto no se corrige de a poco: salta.
const JUMP := 260.0
const MAX_SPEED := 700.0
## Un zombi común no camina más rápido que esto respecto de lo suyo: lo que pase de ahí fue un empujón, y no sigue.
const PUSHED := 1.15
## Si avanza al menos esta parte de lo que camina hacia la camioneta más cercana, se confía en que va a seguirla.
const FOLLOWS := 0.5
## Más cerca que esto ya la está tocando: ahí lo empujan, y no camina derecho.
const TOUCHING := 10.0
## Más lejos que esto a lo ancho o a lo alto, ni el más grande llega a tocar la camioneta.
const NEAR_ME := 220.0
## Lo más rápido que la camioneta propia corre a un reflejo que quedó encimado.
const PUSH_SPEED := 900.0

var _enemies: Array[Enemy] = []
var _points := PackedVector2Array()
var _speeds := PackedVector2Array()
## La hora de la última foto en la que vino cada número, y los que siguen vivos según la que se está leyendo.
var _when := PackedInt32Array()
var _ids := PackedByteArray()
var _is_alive := PackedByteArray()
## A los que van caminando a la camioneta más cercana se los hace doblar con ella, en vez de seguir derecho.
var _follows := PackedByteArray()
## A cuál camioneta persigue cada uno, y dónde se ve cada una, por lugar (en el infinito, la que no está en pie).
var _preys := PackedByteArray()
var _truck_places := PackedVector2Array()
var _time := -1
## Segundos desde la última foto.
var _age := 0.0
var _truck_points := PackedVector2Array()
## El reloj de lo que se ve: frena con la partida, como el del anfitrión. Y cuánto se atrasan sus fotos.
var _play_clock := 0.0
var _lags := PackedFloat32Array([-1.0])
var _drive_timer := 0.0
var _repeats := 0
## El número del aviso que sigue, y los que llegaron antes de que les toque.
var _next_event := 0
var _early := {}
var _was_cut := false
var _clock := 0.0
var _last_direction := Vector2.ZERO


func _init(game_: Game, session_: CoopSession) -> void:
	super(game_, session_)
	_enemies.resize(HostSync.MAX_ID + 1)
	_points.resize(HostSync.MAX_ID + 1)
	_speeds.resize(HostSync.MAX_ID + 1)
	_when.resize(HostSync.MAX_ID + 1)
	_is_alive.resize(HostSync.MAX_ID + 1)
	_follows.resize(HostSync.MAX_ID + 1)
	_preys.resize(HostSync.MAX_ID + 1)
	_truck_points.resize(CoopSession.MAX_CREW)
	_truck_places.resize(CoopSession.MAX_CREW)
	for truck in game.trucks:
		_truck_points[truck.slot] = truck.player.position
		_truck_places[truck.slot] = truck.player.position
		truck.gear.mirrored = true
		truck.relics.mirrored = true
	game.waiting = true
	game.loot.mirrored = true
	game.missions.mirrored = true
	game.events.mirrored = true
	game.loot.clear_stations()
	game.loot.scrap.clear()
	session.send(CoopSession.HOST, true, _message(CoopSession.Message.READY))


func process(delta: float) -> void:
	_clock += delta
	_drive_timer += delta
	var direction := game.player_direction
	var wait := STILL_TIME if direction == Vector2.ZERO else DRIVE_TIME
	if session.is_cut != _was_cut:
		_was_cut = session.is_cut
		game.hud.announce("SE CORTÓ: RECONECTANDO" if _was_cut else "CONEXIÓN RECUPERADA", "", true)
	if direction != _last_direction:
		_repeats = REPEATS if session.link.loss(CoopSession.HOST) > HostSync.COPY_LOSS else 0
	elif _repeats > 0 and _drive_timer >= REPEAT_TIME:
		_repeats -= 1
	elif _drive_timer < wait:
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
	_play_clock += delta
	# Se muestra dónde están ahora, no dónde estaban cuando salió la foto
	var late_by := clampf(_age + session.link.delay(CoopSession.HOST), 0.0, MAX_GUESS)
	# La corrección suave atrasa un poco más
	var guess := late_by + 1.0 / BLEND
	var truck_guess := late_by + 1.0 / TRUCK_BLEND
	var truck_blend := 1.0 - exp(-TRUCK_BLEND * delta)
	var blend := 1.0 - exp(-BLEND * delta)
	for truck in game.trucks:
		if truck.player != game.player:
			var speed := truck.player.current_speed()
			truck.player.follow(delta, _truck_points[truck.slot] + truck.direction * speed * truck_guess, truck.direction, truck_blend)
	var me := game.player.position
	var pace := game.enemies.pace
	_find_prey()
	for enemy in game.enemies.enemies:
		var id := enemy.net_id
		# Los que no vinieron en la última foto llevan más tiempo caminando
		var late := (_time - _when[id] & 0xffff) / 1000.0
		var ahead := minf(guess + late, MAX_GUESS)
		var point := _points[id]
		if _follows[id] == 1 and Enemy.view.has_point(point):
			var prey := _truck_places[_preys[id]]
			if prey == Vector2.INF:  # recién cayó: va por otra
				_preys[id] = _closest_prey(point)
				prey = _truck_places[_preys[id]] if _truck_places[_preys[id]] != Vector2.INF else point
			var gap := point.distance_to(prey) if prey != point else INF
			ahead = minf(ahead * enemy.speed * pace, maxf(0.0, gap - TOUCHING))
			point += enemy.heading(point, prey) * ahead
			if gap < Player.REACH + enemy.size / 2.0:
				enemy.mirror_bite()
		else:
			point += _speeds[id] * ahead
		# Con el ritmo que les marca el evento, igual que en el anfitrión: si no, los ataques se desfasan
		enemy.follow(delta * pace, enemy.clamped_to_world(point), blend)
		if absf(enemy.position.x - me.x) < NEAR_ME and absf(enemy.position.y - me.y) < NEAR_ME:
			_keep_out(enemy, delta)
	game.enemies.step_mirror(delta)


func _find_prey() -> void:
	for slot in CoopSession.MAX_CREW:
		_truck_places[slot] = Vector2.INF
	for truck in game.trucks:
		if truck.player.alive:
			_truck_places[truck.slot] = truck.player.position


## El lugar de la camioneta en pie más cercana, como en el anfitrión.
func _closest_prey(from: Vector2) -> int:
	var best := 0
	var best_gap := INF
	for slot in CoopSession.MAX_CREW:
		var gap := from.distance_squared_to(_truck_places[slot])
		if gap < best_gap:
			best_gap = gap
			best = slot
	return best


## Que ninguno quede encimado con la camioneta propia, que va un poco más adelante que en la del anfitrión. Sale por el
## costado que tiene más cerca y de a poco: si cruzara de un lado al otro, temblaría en cada cuadro.
func _keep_out(enemy: Enemy, delta: float) -> void:
	var player := game.player
	if not player.alive or not enemy.alive or enemy.is_rooted:
		return
	var radius := enemy.size / 2.0
	var half := player.half_hitbox
	var local := (enemy.position - player.position).rotated(-player.rotation)
	var away := local - local.clamp(-half, half)
	if away != Vector2.ZERO:
		var distance := away.length()
		if distance >= radius:
			return
		away *= radius / distance - 1.0
	elif half.x - absf(local.x) < half.y - absf(local.y):
		away.x = (half.x + radius - absf(local.x)) * (1.0 if local.x > 0.0 else -1.0)
	else:
		away.y = (half.y + radius - absf(local.y)) * (1.0 if local.y > 0.0 else -1.0)
	enemy.position += away.rotated(player.rotation).limit_length(PUSH_SPEED * delta)


func receive(from: int, type: CoopSession.Message, packet: Packet) -> void:
	if from != CoopSession.HOST:
		return
	if type == CoopSession.Message.SNAPSHOT:
		_read_snapshot(packet)
	elif type == CoopSession.Message.EVENTS:
		_read_events(packet)


## Los avisos que vienen repetidos en una foto: cada uno con su largo adelante, hasta un cero.
func _read_copies(packet: Packet) -> void:
	for i in HostSync.COPIES + 1:
		var size := packet.read_byte()
		if size == 0:
			return
		var copy := packet.read_part(size)
		if copy.read_byte() == CoopSession.Message.EVENTS and copy.read_byte() == _round:
			_read_events(copy)


## Todos los avisos se leen una sola vez y en orden, lleguen por donde lleguen.
func _read_events(packet: Packet) -> void:
	var number := packet.read_byte()
	if packet.broken or number - _next_event & 0xff >= MAX_EARLY:
		return
	_early[number] = packet
	while _early.has(_next_event):
		var next: Packet = _early[_next_event]
		_early.erase(_next_event)
		_next_event = (_next_event + 1) & 0xff
		while not next.is_finished():
			_read_event(next)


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
			game.loot.add_item(LootManager.Kind.STATION if kind == LootManager.Kind.STATION else LootManager.Kind.SCRAP, packet.read_point())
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
		Event.VOLLEY:
			var center := packet.read_point()
			var angle := packet.read_angle()
			var pattern := packet.read_byte()
			if game.enemies.boss != null and not packet.broken:
				# Lo que tardó en llegar ya pasó
				game.enemies.boss.add_volley(center, angle, pattern, session.link.delay(CoopSession.HOST))
		Event.BLAST:
			var kind := mini(packet.read_byte(), Boss.Blast.Kind.COCOON) as Boss.Blast.Kind
			var center := packet.read_point()
			var fuse := packet.read_ratio() * Boss.MAX_FUSE
			if game.enemies.boss != null and not packet.broken:
				game.enemies.boss.add_blast(kind, center, maxf(0.05, fuse - session.link.delay(CoopSession.HOST)))
		Event.SPECIAL:
			var center := packet.read_point()
			var angle := packet.read_angle()
			var kind := packet.read_byte()
			if game.enemies.boss != null and not packet.broken:
				game.enemies.boss.special_kind = kind
				# Lo que tardó en llegar ya pasó
				game.enemies.boss.begin_special(center, angle, session.link.delay(CoopSession.HOST))
		Event.CHOOSE:
			var level := packet.read_short()
			game.open_choice(level, packet.read_byte() & 1 << session.slot != 0)
		Event.PICKED:
			var slot := packet.read_byte()
			var option := read_option(packet)
			if option != null and slot != session.slot:
				game.choose(slot, option)
		Event.PRIZE:
			var truck := game.truck_at(packet.read_byte())
			var type := packet.read_byte()
			if truck != null and type in UpgradeOption.PRIZES:
				game.give_prize(truck, UpgradeOption.new(type as UpgradeOption.Type, "", ""))
		Event.RELIC:
			var truck := game.truck_at(packet.read_byte())
			var type := packet.read_byte()
			var center := packet.read_point()
			if truck != null and type in UpgradeOption.RELICS and not packet.broken:
				truck.relics.show_fired(type as UpgradeOption.Type, center)
		Event.RESUME:
			game.resume_from_host()
		Event.LEFT:
			game.remove_truck(packet.read_byte())
		Event.OVER:
			for truck in game.trucks:
				truck.player.alive = false
		Event.WON:
			game.is_won = true
		Event.LEAPT:
			var leaper := _enemies[packet.read_byte()]
			var target := packet.read_point()
			if leaper is LeaperZombie:
				leaper.mirror_leap(target)
		Event.SUMMONED:
			var witch := _enemies[packet.read_byte()]
			if witch is SummonerZombie:
				witch.start_over()
			elif witch is BufferZombie:
				witch.release_wave(session.link.delay(CoopSession.HOST))
		Event.TOMBS_OPENED:
			var witch := _enemies[packet.read_byte()]
			var center := packet.read_point()
			if witch is SummonerZombie and not packet.broken:
				witch.open_tombs(center, session.link.delay(CoopSession.HOST))
		Event.CURSED:
			var truck := game.truck_at(packet.read_byte())
			if truck != null and not packet.broken:
				truck.player.curse_left = GameConfig.ELITE_HEX_TIME - session.link.delay(CoopSession.HOST)
		Event.ELITE_WARNED:
			var elite := _enemies[packet.read_byte()]
			var target := packet.read_point()
			if elite != null and elite.attack != null and not packet.broken:
				elite.attack.mirror(target, session.link.delay(CoopSession.HOST))
		Event.MISSION_STARTED:
			var kind := mini(packet.read_byte(), Mission.Kind.size() - 1)
			var reward := mini(packet.read_byte(), Mission.Reward.size() - 1)
			var goal := maxi(1, packet.read_short())
			var seconds := packet.read_short() / 10.0
			var place := packet.read_point()
			if not packet.broken:
				game.missions.mirror_start(kind, goal, place, seconds, reward)
		Event.MISSION_FINISHED:
			game.missions.mirror_finish(packet.read_byte() == 1)
		Event.EVENT_STARTED:
			var kind := mini(packet.read_byte(), EventManager.Kind.size() - 1) as EventManager.Kind
			game.events.begin(kind, packet.read_point())
		Event.NIGHT:
			var boon := packet.read_byte()
			game.events.set_night(boon if boon < EventManager.Boon.size() else EventManager.NONE)
		Event.STRIKE:
			var kind := mini(packet.read_byte(), EventManager.Strike.size() - 1) as EventManager.Strike
			var place := packet.read_point()
			# Lo que tardó en llegar ya pasó
			var delay := packet.read_short() / 1000.0 - session.link.delay(CoopSession.HOST)
			if not packet.broken:
				game.events.warn(kind, place, delay)
		_:
			packet.broken = true


func _on_acid_spat(id: int, center: Vector2, angle: float) -> void:
	game.enemies.add_acid(AcidShot.new(center, Vector2.from_angle(angle) * GameConfig.SPITTER_PROJECTILE_SPEED, 0.0))
	if _enemies[id] is SpitterZombie:
		_enemies[id].mirror_spit()


func _read_snapshot(packet: Packet) -> void:
	var time := packet.read_short()
	var header := packet.read_byte()
	if header & WITH_EVENTS:
		_read_copies(packet)
	if packet.broken or _time >= 0 and not Packet.is_newer(time, _time):
		return
	_time = time
	_age = _lateness(_lags, 0, time, _play_clock)
	if header & WITH_BOARD:
		_read_board(packet)
	for i in mini(header >> 4, CoopSession.MAX_CREW):
		_read_truck(packet)
	if header & TRUCKS_ONLY == 0 and not packet.broken:
		_read_alive(packet)
		_read_enemies(packet)


## Los que siguen vivos: los demás desaparecen.
func _read_alive(packet: Packet) -> void:
	_ids.clear()
	_is_alive.fill(0)
	var count := packet.read_byte()
	if count > MAX_LISTED:
		for i in ALIVE_MASK_BYTES:
			var mask := packet.read_byte()
			for bit in 8:
				if mask & 1 << bit:
					_ids.append(i * 8 + bit)
	else:
		for i in count:
			_ids.append(packet.read_byte())
	if packet.broken:
		return
	for id in _ids:
		_is_alive[id] = 1
	for id in range(1, _enemies.size()):
		if _enemies[id] != null and _is_alive[id] == 0:
			_remove(id)


func _read_board(packet: Packet) -> void:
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
	for i in packet.read_byte():
		var state := packet.read_byte()
		# La lista de surtidores viaja por otro camino y puede no haber llegado
		if i < game.loot.stations.size() and not packet.broken:
			game.loot.stations[i].unpack(state)
	var progress := packet.read_short() / 10.0
	var time_left := packet.read_short() / 10.0
	var place := packet.read_point()
	if not packet.broken:
		game.missions.mirror_progress(progress, time_left, place)


## De cada vivo, si vino en esta foto. En la pantalla el lugar se mide desde la esquina de lo que se ve.
func _read_enemies(packet: Packet) -> void:
	var corner := screen_corner(_truck_points[session.slot])
	for id in _ids:
		if packet.read_bits(1) == 0:
			continue
		var is_full := packet.read_bits(1) == 1
		var point: Vector2
		if packet.read_bits(1) == 1:
			var place := packet.read_bits(SCREEN_BITS * 2)
			point = corner + Vector2(place & 1023, place >> SCREEN_BITS) / SCREEN_STEPS * SCREEN_SIZE
		else:
			var place := packet.read_bits(24)
			point = Vector2(place & 4095, place >> 12) / Packet.POINT_STEPS * Arena.size
		_read_enemy(packet, id, point, is_full)
		if packet.broken:
			return


func _read_truck(packet: Packet) -> void:
	var header := packet.read_byte()
	var point := packet.read_point()
	var turn := packet.read_byte()
	var health := packet.read_short() / 10.0
	var has_extras := header & TruckFlag.EXTRAS != 0
	var fuel := packet.read_ratio() if has_extras else 0.0
	var repair := packet.read_ratio() if has_extras else 0.0
	var truck := game.truck_at(header & 3)
	if truck == null or packet.broken:
		return
	var player := truck.player
	_truck_points[truck.slot] = point
	var alive := header & TruckFlag.ALIVE != 0
	if alive and not player.alive:
		game.raise_truck(truck)
	player.alive = alive
	if health < player.health - 0.05:
		player.unhurt_time = 0.0
	player.health = health
	if has_extras:
		player.fuel = fuel * player.max_fuel
	player.repair = repair
	if header & TruckFlag.GRACE:
		player.protect(0.2)
	if (header & TruckFlag.REACTION != 0) != (player.reactions % 2 == 1):
		player.reactions += 1
	player.salvaged += posmod((turn >> 3) - int(player.salvaged), 32)
	var shield := header & TruckFlag.SHIELD != 0
	if shield != player.shield_ready:
		player.shield_ready = shield
		player.queue_redraw()
		if not shield:
			game.effects.shield_hit(player.position)
	if player != game.player:
		truck.direction = Vector2.UP.rotated((turn & 7) * TAU / 8.0) if header & TruckFlag.MOVING else Vector2.ZERO
	if player.position.distance_to(point) > JUMP or not alive:
		player.position = point


## Si no trae nada más que el lugar, sigue como estaba: del mismo tipo, con la misma vida y los mismos efectos.
func _read_enemy(packet: Packet, id: int, point: Vector2, is_full: bool) -> void:
	var known := _enemies[id]
	var flags := packet.read_bits(FLAG_BITS) if is_full else 0
	var look := packet.read_bits(LOOK_BITS) if flags & Flag.TOLD else _known_look(known)
	var ratio := packet.read_bits(8) / 255.0 if flags & Flag.WOUNDED else 1.0
	# Del que todavía no se sabe de qué tipo es, se espera a que lo digan
	if packet.broken or id == 0 or look < 0 or look & TYPE_MASK >= Enemy.Type.size():
		return
	var type := (look & TYPE_MASK) as Enemy.Type
	var is_elite := look & Look.ELITE != 0 and type in Enemy.ELITES
	var is_variant := look & Look.VARIANT != 0 and not is_elite and (type in Enemy.VARIANTS or type == Enemy.Type.SUMMONER)
	var is_summoned := look & Look.SUMMONED != 0
	var enemy := known
	if enemy != null and (enemy.type != type or enemy.is_elite != is_elite or enemy.is_variant != is_variant or enemy.is_summoned != is_summoned):
		_remove(id)
		enemy = null
	if enemy == null:
		enemy = _create(id, type, is_elite, is_variant, point)
		if is_summoned:
			SummonerZombie.bring_out(enemy)
	var elapsed := (_time - _when[id] & 0xffff) / 1000.0
	if elapsed > 0.0 and elapsed < 1.0:
		var top := MAX_SPEED if enemy.is_boss or enemy.airborne or enemy.rushing else enemy.speed * game.enemies.pace * PUSHED
		_speeds[id] = ((point - _points[id]) / elapsed).limit_length(top)
		if enemy.is_walker:
			var prey := _closest_prey(point)
			_preys[id] = prey
			_follows[id] = int(_truck_places[prey] != Vector2.INF and _speeds[id].dot(enemy.heading(point, _truck_places[prey])) > enemy.speed * game.enemies.pace * FOLLOWS)
	_points[id] = point
	_when[id] = _time
	if enemy.position.distance_to(point) > JUMP:
		enemy.position = point
	if not is_full:
		return
	if enemy.health != ratio * enemy.max_health:
		enemy.health = ratio * enemy.max_health
		enemy.queue_redraw()
	if flags & Flag.CHILLED:
		enemy.chill(EFFECT_TIME)
	if flags & Flag.BURNING:
		enemy.ignite(0.0, EFFECT_TIME)
	if flags & Flag.DYING and enemy.alive:
		if enemy is BroodCarrier or enemy is InfectorBoss:
			enemy.mirror_death()
	if enemy is Boss and not enemy.enraged and ratio <= GameConfig.BOSS_FURY_HEALTH:
		enemy.mirror_fury()
	if flags & Flag.TOLD and (enemy is Boss or enemy is ArmoredZombie):
		packet.align()
		enemy.read_state(packet)


## Lo que ya se sabe de cómo es, o -1 si todavía no llegó.
static func _known_look(known: Enemy) -> int:
	if known == null:
		return -1
	return known.type | (Look.ELITE if known.is_elite else 0) | (Look.VARIANT if known.is_variant else 0) | (Look.SUMMONED if known.is_summoned else 0)


func _create(id: int, type: Enemy.Type, is_elite: bool, is_variant: bool, point: Vector2) -> Enemy:
	var enemy: Enemy = Boss.of_type(type, point) if type in Boss.FIRST_WAVES or type == Enemy.Type.BOSS_NIGHT_GUARD else game.enemies.create(type, point)
	if is_elite:
		enemy.promote()
	elif is_variant:
		enemy.mutate()
	enemy.mirrored = true
	enemy.net_id = id
	enemy.position = point
	_enemies[id] = enemy
	_points[id] = point
	_when[id] = _time
	_speeds[id] = Vector2.ZERO
	_follows[id] = 0
	game.enemies.add_enemy(enemy)
	if enemy is Boss:
		game.enemies.boss = enemy
	return enemy


func _remove(id: int) -> void:
	var enemy := _enemies[id]
	_enemies[id] = null
	game.enemies.remove_mirror(enemy)
