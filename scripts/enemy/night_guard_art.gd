class_name NightGuardArt
## Cómo se ven en el piso los ataques del Sereno. Todo sale de lo que dice `NightGuard`: acá no se decide nada.

const INK := Color(0.07, 0.06, 0.07)
const HEADLIGHT := Color(1.0, 0.93, 0.65)
const ALARM := Color(1.0, 0.55, 0.1)
## Los autos abandonados: cuál es cada uno y de qué color quedó.
const PAINTS: Array[Color] = [Color(1.0, 0.62, 0.5), Color(0.62, 0.78, 0.95), Color(0.95, 0.85, 0.55), Color(0.72, 0.72, 0.76), Color(0.62, 0.85, 0.62)]
const CAR_SCALE := Vehicle.DRAW_SCALE * 1.5
const SIGNAL_COLORS: Array[Color] = [Color(0.3, 1.0, 0.4), Color(1.0, 0.75, 0.15), Color(1.0, 0.12, 0.08)]
## Cuánto tarda en tocar el piso un auto que suelta la grúa (segundos).
const FALL_TIME := 0.5


static func draw_ground(boss: NightGuard, item: CanvasItem) -> void:
	if not boss.alive:
		_draw_last_rays(boss, item)
		item.draw_set_transform(Vector2.ZERO)
		return
	if boss.phase == NightGuard.Phase.LAST:
		_draw_zone(boss, item)
	if boss.special_time >= 0.0:
		match boss.attack_kind():
			NightGuard.Attack.RING, NightGuard.Attack.GATES:
				for i in boss.gate_count():
					_draw_barrier(boss, item, i)
			NightGuard.Attack.BANDS:
				_draw_bands(boss, item)
			NightGuard.Attack.SCREAM:
				_draw_lamps(boss, item)
			NightGuard.Attack.TICKETS:
				_draw_tickets(boss, item)
			NightGuard.Attack.SIGNAL:
				_draw_signal(boss, item)
			NightGuard.Attack.TRAFFIC:
				_draw_traffic(boss, item)
			NightGuard.Attack.SHADE:
				_draw_shade(boss, item)
			NightGuard.Attack.SPOTS:
				_draw_spots(boss, item)
			NightGuard.Attack.AMBUSH:
				_draw_ambush(boss, item)
			NightGuard.Attack.LIGHTHOUSE:
				_draw_lighthouse(boss, item)
			_:
				_draw_beam(boss, item, 0.0)
				if boss.attack_kind() == NightGuard.Attack.CROSS:
					_draw_beam(boss, item, PI)
	for i in NightGuard.generator_count():
		if boss.generators & 1 << i:
			_draw_generator(boss, item, NightGuard.generator_place(i), i)
	item.draw_set_transform(Vector2.ZERO)


## Mientras avisa, una franja y flechas hacia donde va a girar; después, el haz prendido.
static func _draw_beam(boss: NightGuard, item: CanvasItem, offset: float) -> void:
	var angle := boss.beam_angle(boss.special_time) + offset
	var way := Vector2.from_angle(angle)
	var from := boss.special_center + way * boss.size * 0.45
	var to := boss.special_center + way * GameConfig.FINAL_BEAM_LENGTH
	var is_on := boss.special_time >= GameConfig.FINAL_BEAM_AIM
	if is_on:
		_draw_lit_beam(boss, item, angle)
	else:
		boss._draw_lane(item, from, to, GameConfig.FINAL_BEAM_WIDTH, boss.special_time / GameConfig.FINAL_BEAM_AIM)
	# Hasta dónde va a llegar
	var last := boss.special_angle + offset + boss._turn() * deg_to_rad(GameConfig.FINAL_BEAM_SWEEP)
	var left := absf(angle_difference(angle, last))
	for i in 6:
		var ahead := 0.2 + i * 0.32 + fposmod(boss.special_time * 0.6, 0.32)
		if ahead > left:
			break
		for reach: float in [230.0, 420.0]:
			var turn := angle + boss._turn() * ahead
			NightGuard._draw_chevron(item, boss.special_center + Vector2.from_angle(turn) * reach, turn + boss._turn() * PI / 2.0, 30.0,
					Color(NightGuard.WARNING.lerp(NightGuard.LIGHT, 0.45), 0.75 * (1.0 - i * 0.14)))
	item.draw_set_transform(Vector2.ZERO)


## El haz prendido, desde el Sereno hasta donde llega.
static func _draw_lit_beam(boss: NightGuard, item: CanvasItem, angle: float) -> void:
	var way := Vector2.from_angle(angle)
	var from := boss.special_center + way * boss.size * 0.45
	var to := boss.special_center + way * GameConfig.FINAL_BEAM_LENGTH
	boss._draw_lane(item, from, to, GameConfig.FINAL_BEAM_WIDTH + 14.0, 0.0, Color(NightGuard.WARNING, 1.6))
	boss._draw_lane(item, from, to, GameConfig.FINAL_BEAM_WIDTH, 1.0, Color(NightGuard.LIGHT, 1.8))
	boss._draw_lane(item, from, to, GameConfig.FINAL_BEAM_WIDTH * 0.45, 1.0, Color(1.0, 0.98, 0.86, 2.4))


## El faro: los haces que ya giran, el que está por sumarse y las flechas de para dónde van.
static func _draw_lighthouse(boss: NightGuard, item: CanvasItem) -> void:
	var time := boss.special_time
	var angle := boss.beam_angle(time)
	var is_on := time >= GameConfig.FINAL_HOUSE_AIM
	var spent := maxf(0.0, time - GameConfig.FINAL_HOUSE_AIM)
	var count := boss.arm_count(time)
	var turn := boss.house_turn(time)
	var beat := 0.5 + 0.5 * sin(time * 9.0)
	DrawUtil.disc(item, boss.special_center, 130.0 + beat * 18.0, Color(NightGuard.LIGHT, 0.3))
	for i in count:
		var arm := angle + NightGuard.arm_offset(i)
		var way := Vector2.from_angle(arm)
		if is_on:
			_draw_lit_beam(boss, item, arm)
		else:
			boss._draw_lane(item, boss.special_center, boss.special_center + way * GameConfig.FINAL_BEAM_LENGTH, GameConfig.FINAL_BEAM_WIDTH, time / GameConfig.FINAL_HOUSE_AIM, Color(NightGuard.WARNING, 1.5))
		for step in 3:
			var ahead := arm + turn * (0.2 + step * 0.2 + fposmod(time * 0.5, 0.2))
			for reach: float in [230.0, 420.0]:
				NightGuard._draw_chevron(item, boss.special_center + Vector2.from_angle(ahead) * reach, ahead + turn * PI / 2.0, 30.0, Color(NightGuard.WARNING.lerp(NightGuard.LIGHT, 0.45), 0.8 - step * 0.2))
	# El que se prende en el próximo tramo se ve venir
	var left := GameConfig.FINAL_HOUSE_STAGE - fposmod(spent, GameConfig.FINAL_HOUSE_STAGE)
	if is_on and count < NightGuard.HOUSE_ARMS.size() and left < 1.5:
		var way := Vector2.from_angle(angle + NightGuard.arm_offset(count))
		boss._draw_lane(item, boss.special_center, boss.special_center + way * GameConfig.FINAL_BEAM_LENGTH, GameConfig.FINAL_BEAM_WIDTH, 1.0 - left / 1.5, Color(NightGuard.WARNING, 1.7))
	item.draw_set_transform(Vector2.ZERO)


## La barrera del estacionamiento, roja y blanca, que se cierra. El hueco va marcado en verde.
static func _draw_barrier(boss: NightGuard, item: CanvasItem, index: int) -> void:
	var radius := boss.ring_radius(boss.special_time, index)
	var strength := clampf(boss.special_time / 0.25, 0.0, 1.0)
	if radius <= 0.0:
		return
	var angle := boss.gate_angle(index)
	var pieces := NightGuard.RING_PIECES + index * 14
	var is_moving := boss.special_time >= GameConfig.FINAL_RING_AIM
	DrawUtil.disc(item, boss.special_center, radius, Color(NightGuard.WARNING, (0.1 if boss.gate_count() == 1 else 0.05) * strength))
	var length := radius * TAU / pieces * 0.94
	var half := GameConfig.FINAL_RING_WIDTH
	var gap := deg_to_rad(GameConfig.FINAL_RING_GAP)
	for i in pieces:
		# Arrancan desde los bordes del hueco, para que sea siempre del mismo tamaño
		var turn := angle + gap + (i + 0.5) * (TAU - gap * 2.0) / pieces
		item.draw_set_transform(boss.special_center + Vector2.from_angle(turn) * radius, turn + PI / 2.0)
		DrawUtil.rect(item, Rect2(-length / 2.0, -half, length, half * 2.0), Color(INK, 0.9 * strength))
		var color := Color(0.95, 0.16, 0.1) if i % 2 else Color(0.96, 0.94, 0.88)
		if not is_moving:
			color.a = 0.45 + 0.35 * sin(boss.special_time * 18.0)
		DrawUtil.rect(item, Rect2(-length / 2.0, -half + 4.0, length, half * 2.0 - 8.0), Color(color, color.a * strength))
	if radius < NightGuard.RING_SHUT:
		return
	for i in 4:
		var way := Vector2.from_angle(angle)
		var along := fposmod(boss.special_time * 1.4 + i * 0.25, 1.0)
		NightGuard._draw_chevron(item, boss.special_center + way * (radius - 70.0 + along * 170.0), angle, 46.0, Color(NightGuard.SAFE, 0.95 * sin(along * PI) * strength))


## Franjas como cocheras: las que se llenan van a descargar. La que acaba de hacerlo queda encendida un instante.
static func _draw_bands(boss: NightGuard, item: CanvasItem) -> void:
	var fuse := GameConfig.FINAL_BAND_FUSE
	var pulse := int(boss.special_time / fuse)
	var progress := fposmod(boss.special_time, fuse) / fuse
	var width := GameConfig.FINAL_BAND_WIDTH
	var reach := Arena.size.length()
	var count := ceili(reach / width)
	item.draw_set_transform(boss.special_center, boss.special_angle)
	for i in range(-count, count + 1):
		if posmod(i + pulse, 2) == 0:
			DrawUtil.rect(item, Rect2(i * width - width / 2.0, -reach, width, reach * 2.0), Color(NightGuard.WARNING, 0.17))
			DrawUtil.rect(item, Rect2(i * width - width / 2.0 * progress, -reach, width * progress, reach * 2.0), Color(NightGuard.WARNING, 0.2))
			for side: float in [-0.5, 0.5]:
				DrawUtil.rect(item, Rect2((i + side) * width - 3.0, -reach, 6.0, reach * 2.0), Color(1.0, 0.75, 0.2, 0.85))
		elif pulse > 0 and progress < 0.22:
			var strength := 1.0 - progress / 0.22
			DrawUtil.rect(item, Rect2(i * width - width / 2.0, -reach, width, reach * 2.0), Color(NightGuard.POWER_COLOR, 0.55 * strength))
			for line in 3:
				DrawUtil.rect(item, Rect2((i + (line - 1) * 0.3) * width - 3.0, -reach, 6.0, reach * 2.0), Color(1, 1, 1, 0.9 * strength))
	item.draw_set_transform(Vector2.ZERO)


## Los círculos de luz, que se achican hasta que llega el grito.
static func _draw_lamps(boss: NightGuard, item: CanvasItem) -> void:
	var progress := boss.special_time / GameConfig.FINAL_SCREAM_TIME
	var middle := boss._lamp_cell(Enemy.view.get_center())
	var radius := GameConfig.FINAL_LAMP_RADIUS
	for row in range(middle.y - 2, middle.y + 3):
		for column in range(middle.x - 2, middle.x + 3):
			var lamp := boss._lamp_place(column, row)
			if lamp == NightGuard.NOWHERE:
				continue
			DrawUtil.disc(item, lamp, radius, Color(NightGuard.LIGHT, 0.4))
			DrawUtil.disc(item, lamp, radius * progress, Color(1.0, 0.95, 0.75, 0.4))
			item.draw_arc(lamp, radius, 0.0, TAU, 40, Color(1.0, 0.95, 0.7), 5.0)
			for i in 4:
				var way := Vector2.from_angle(i * PI / 2.0 + PI / 4.0)
				NightGuard._draw_chevron(item, lamp + way * (radius + 16.0 + 10.0 * sin(boss._clock * 7.0)), way.angle() + PI, 26.0, Color(1.0, 0.95, 0.7, 0.95))
			item.draw_set_transform(Vector2.ZERO)
	# El grito que junta fuerza alrededor de él
	item.draw_arc(boss.position, boss.size * (3.0 - 2.0 * progress), 0.0, TAU, 48, Color(NightGuard.WARNING, 0.4 + 0.5 * progress), 6.0)


# ---------- Las multas

static func _draw_tickets(boss: NightGuard, item: CanvasItem) -> void:
	var left := 1.0 - boss.special_time / GameConfig.FINAL_TICKET_TIME
	for i in boss.marks.size():
		if boss.marks[i] == NightGuard.NO_MARK or boss.charges[i] >= 1.0:
			continue
		_draw_booth(boss, item, boss.marks[i])
		if i >= boss.prey.size() or not boss.prey[i].alive:
			continue
		var here := boss.prey[i].position
		# El plazo, que se va cerrando alrededor de la camioneta
		var beat := 0.5 + 0.5 * sin(boss.special_time * lerpf(26.0, 8.0, left))
		item.draw_arc(here, 100.0, 0.0, TAU, 40, Color(INK, 0.55), 11.0)
		item.draw_arc(here, 100.0, -PI / 2.0, -PI / 2.0 + TAU * left, 40, Color(NightGuard.WARNING.lerp(NightGuard.LIGHT, left * 0.8), 0.75 + 0.25 * beat), 7.0)
		var way := here.direction_to(boss.marks[i])
		var gap := here.distance_to(boss.marks[i])
		for step in 4:
			var along := 125.0 + (step + fposmod(boss.special_time * 1.6, 1.0)) * 55.0
			if along < gap - 50.0:
				NightGuard._draw_chevron(item, here + way * along, way.angle(), 34.0, Color(NightGuard.SAFE, 0.9 - step * 0.15))
		_draw_ticket(item, here + Vector2(78, -86), 0.16 + 0.1 * sin(boss.special_time * 7.0))


## El papelito de la multa.
static func _draw_ticket(item: CanvasItem, place: Vector2, turn: float) -> void:
	item.draw_set_transform(place, turn)
	DrawUtil.rect(item, Rect2(-20, -26, 40, 52), INK)
	DrawUtil.rect(item, Rect2(-17, -23, 34, 46), Color(1.0, 0.95, 0.72))
	DrawUtil.rect(item, Rect2(-17, -23, 34, 11), Color(0.85, 0.12, 0.08))
	for i in 3:
		DrawUtil.rect(item, Rect2(-12, -6 + i * 7, 24 - i * 5, 3), Color(0.25, 0.22, 0.2))
	item.draw_set_transform(Vector2.ZERO)


## La cabina del estacionamiento, con la barrera levantada: ahí se paga.
static func _draw_booth(boss: NightGuard, item: CanvasItem, place: Vector2) -> void:
	var beat := 0.5 + 0.5 * sin(boss.special_time * 8.0)
	var radius := GameConfig.FINAL_BOOTH_RADIUS
	DrawUtil.disc(item, place, radius + 26.0 + beat * 8.0, Color(NightGuard.SAFE, 0.2))
	item.draw_arc(place, radius + 20.0, 0.0, TAU, 40, Color(NightGuard.SAFE, 0.95), 5.0)
	for i in 4:
		var way := Vector2.from_angle(i * PI / 2.0 + PI / 4.0)
		NightGuard._draw_chevron(item, place + way * (radius + 30.0 + 10.0 * beat), way.angle() + PI, 24.0, Color(NightGuard.SAFE, 0.95))
	item.draw_set_transform(Vector2.ZERO)
	DrawUtil.rect(item, Rect2(place + Vector2(-32, -38), Vector2(64, 66)), INK)
	DrawUtil.rect(item, Rect2(place + Vector2(-29, -35), Vector2(58, 60)), Color(0.88, 0.66, 0.16))
	DrawUtil.rect(item, Rect2(place + Vector2(-23, -28), Vector2(46, 26)), Color(0.12, 0.2, 0.22))
	DrawUtil.rect(item, Rect2(place + Vector2(-20, -25), Vector2(40, 20)), Color(0.75, 1.0, 0.8).lerp(Color(1, 1, 1), beat))
	for i in 5:
		DrawUtil.rect(item, Rect2(place + Vector2(-29 + i * 12, 14), Vector2(6, 11)), INK)
	# El brazo de la barrera
	for i in 4:
		DrawUtil.rect(item, Rect2(place + Vector2(34, -48 + i * 15), Vector2(7, 15)), Color(0.95, 0.16, 0.1) if i % 2 else Color(0.96, 0.94, 0.88))
	DrawUtil.text_centered(item, Fonts.plate, place.x + 1.0, place.y + 53.0, "PAGÁ ACÁ", 17, INK)
	DrawUtil.text_centered(item, Fonts.plate, place.x, place.y + 52.0, "PAGÁ ACÁ", 17, NightGuard.SAFE)


# ---------- El semáforo

## Todo el piso se tiñe del color de la luz, y alrededor de cada camioneta va un aro igual.
static func _draw_signal(boss: NightGuard, item: CanvasItem) -> void:
	var light := NightGuard.signal_light(boss.special_time)
	var color := SIGNAL_COLORS[light]
	var along := fposmod(boss.special_time, NightGuard.signal_round())
	var strength := 0.1
	if light == NightGuard.StopLight.AMBER:
		strength = 0.1 + 0.12 * absf(sin(along * 14.0))
	elif light == NightGuard.StopLight.RED:
		var spent := along - GameConfig.FINAL_SIGNAL_GREEN - GameConfig.FINAL_SIGNAL_AMBER
		strength = 0.24 + 0.3 * maxf(0.0, 1.0 - spent / 0.3)
	DrawUtil.rect(item, Enemy.view.grow(40.0), Color(color, strength))
	# El rojo sale de su farol y lo cubre todo
	for i in 3:
		var reach := fposmod(boss.special_time * 0.9 + i / 3.0, 1.0)
		item.draw_arc(boss.position, 90.0 + reach * 620.0, 0.0, TAU, 56, Color(color, 0.45 * (1.0 - reach)), 7.0)
	for truck in boss.prey:
		if truck.alive:
			_draw_signal_ring(item, truck.position, light, color, along)


## En verde gira; en amarillo se cierra; en rojo son cuatro topes que no dejan salir.
static func _draw_signal_ring(item: CanvasItem, center: Vector2, light: NightGuard.StopLight, color: Color, along: float) -> void:
	var radius := 98.0
	if light == NightGuard.StopLight.AMBER:
		radius += 40.0 * (1.0 - (along - GameConfig.FINAL_SIGNAL_GREEN) / GameConfig.FINAL_SIGNAL_AMBER)
	var spin := along * 2.5 if light == NightGuard.StopLight.GREEN else PI / 4.0
	for i in 4:
		var turn := spin + i * PI / 2.0
		item.draw_arc(center, radius, turn - 0.5, turn + 0.5, 12, Color(INK, 0.7), 12.0)
		item.draw_arc(center, radius, turn - 0.46, turn + 0.46, 12, color, 7.0)


## El semáforo que lleva sobre la cabeza. Se dibuja en él mismo: `place` es respecto de su centro.
static func draw_signal_head(boss: NightGuard, place: Vector2) -> void:
	var light := NightGuard.signal_light(boss.special_time)
	DrawUtil.rect(boss, Rect2(place + Vector2(-62, -23), Vector2(124, 46)), INK)
	DrawUtil.rect(boss, Rect2(place + Vector2(-58, -19), Vector2(116, 38)), Color(0.2, 0.21, 0.2))
	for i in 3:
		var center := place + Vector2((i - 1) * 37.0, 0)
		var is_on := i == light
		if is_on:
			DrawUtil.disc(boss, center, 31.0, Color(SIGNAL_COLORS[i], 0.35))
		DrawUtil.disc(boss, center, 15.5, INK)
		DrawUtil.disc(boss, center, 13.0, SIGNAL_COLORS[i] if is_on else SIGNAL_COLORS[i].darkened(0.78))
		if is_on:
			DrawUtil.disc(boss, center + Vector2(-3, -4), 5.0, Color(1, 1, 1, 0.75))


# ---------- Los autos

static func _car(index: int) -> Rect2:
	match posmod(index * 7 + 3, 5):
		0, 3:
			return Atlas.PLAYER
		1:
			return Atlas.ARMORED
	return Atlas.CAR


## Un auto abandonado, mirando hacia `angle`, con las balizas que titilan. `lights` es el largo de los faros, o cero.
static func _draw_car(item: CanvasItem, index: int, center: Vector2, angle: float, growth: float, lights: float, time: float) -> void:
	var region := _car(index)
	var side := region.size * CAR_SCALE * growth
	item.draw_set_transform(center, angle + PI / 2.0)
	DrawUtil.sprite(item, Atlas.SHADOW, Rect2(-side * 0.62, side * 1.24))
	if lights > 0.0:
		for edge: float in [-1.0, 1.0]:
			DrawUtil.oval(item, Rect2(edge * side.x * 0.28 - 44.0, -side.y * 0.45 - lights, 88.0, lights + 20.0), Color(HEADLIGHT, 0.2))
			DrawUtil.oval(item, Rect2(edge * side.x * 0.28 - 22.0, -side.y * 0.45 - lights * 0.7, 44.0, lights * 0.7 + 14.0), Color(HEADLIGHT, 0.26))
	DrawUtil.sprite(item, region, Rect2(-side / 2.0, side), PAINTS[posmod(index, PAINTS.size())])
	for edge: float in [-1.0, 1.0]:
		if lights > 0.0:
			DrawUtil.disc(item, Vector2(edge * side.x * 0.32, -side.y * 0.46), 8.0, Color(1.0, 0.98, 0.85))
		if fposmod(time * 3.0 + index * 0.37, 1.0) < 0.5:
			for end: float in [-0.42, 0.44]:
				DrawUtil.disc(item, Vector2(edge * side.x * 0.44, side.y * end), 15.0, Color(ALARM, 0.45))
				DrawUtil.disc(item, Vector2(edge * side.x * 0.44, side.y * end), 5.5, Color(1.0, 0.8, 0.35))
	item.draw_set_transform(Vector2.ZERO)


## Los carriles por los que vienen los autos, en rojo; el libre, en verde. Cada tanda pinta lo que tiene por delante, hasta
## la cola de la anterior.
static func _draw_traffic(boss: NightGuard, item: CanvasItem) -> void:
	var way := boss._traffic_way()
	var width := GameConfig.FINAL_TRAFFIC_LANE
	var half := GameConfig.FINAL_TRAFFIC_HALF + 24.0
	var middle := Enemy.view.get_center() - boss.special_center
	var reach := (Enemy.view.size / 2.0).dot(way.abs()) + 60.0
	var lowest := middle.dot(way) - reach
	var highest := middle.dot(way) + reach
	var lane := roundi(middle.dot(way.orthogonal()) / width)
	var strength := clampf(boss.special_time / 0.3, 0.0, 1.0)
	var ahead := highest
	for wave in GameConfig.FINAL_TRAFFIC_WAVES:
		var front := boss.traffic_front(wave, boss.special_time)
		var from := clampf(front - 40.0, lowest, highest)
		var to := clampf(ahead, lowest, highest)
		ahead = front - GameConfig.FINAL_TRAFFIC_LENGTH
		if to <= from:
			continue
		for i in range(lane - 4, lane + 5):
			# El costado de la pantalla va al revés que el de los carriles
			var row := -i * width
			var is_free := boss.is_free_lane(i, wave)
			item.draw_set_transform(boss.special_center, boss.special_angle)
			if is_free:
				DrawUtil.rect(item, Rect2(from, row - half + 6.0, to - from, half * 2.0 - 12.0), Color(NightGuard.SAFE, 0.13 * strength))
			else:
				DrawUtil.rect(item, Rect2(from, row - half, to - from, half * 2.0), Color(NightGuard.WARNING, 0.26 * strength))
				for edge: float in [-1.0, 1.0]:
					DrawUtil.rect(item, Rect2(from, row + edge * half - 3.0, to - from, 6.0), Color(1.0, 0.75, 0.2, 0.8 * strength))
			var along := from - fposmod(from, 210.0) + fposmod(boss.special_time * 520.0, 210.0)
			while along < to:
				if along > from and not is_free:
					NightGuard._draw_chevron(item, boss.special_center + way * along + way.orthogonal() * i * width, way.angle(), 44.0, Color(1.0, 0.8, 0.3, 0.7 * strength))
				along += 210.0
	for wave in GameConfig.FINAL_TRAFFIC_WAVES:
		var front := boss.traffic_front(wave, boss.special_time)
		if front < lowest - 420.0 or front - GameConfig.FINAL_TRAFFIC_LENGTH > highest:
			continue
		for i in range(lane - 4, lane + 5):
			if not boss.is_free_lane(i, wave):
				_draw_car(item, i * 3 + wave, boss.special_center + way * (front - GameConfig.FINAL_TRAFFIC_LENGTH / 2.0) + way.orthogonal() * i * width, way.angle(), 1.12, 330.0, boss.special_time)


## Cuánto juntó del fogonazo que viene, de 0 a 1.
static func shade_progress(boss: NightGuard) -> float:
	if boss.special_time < GameConfig.FINAL_SHADE_AIM:
		return boss.special_time / GameConfig.FINAL_SHADE_AIM
	return (boss.special_time - GameConfig.FINAL_SHADE_AIM) / GameConfig.FINAL_SHADE_AGAIN


## La luz que junta fuerza, los autos que suelta la grúa y la sombra que deja cada uno.
static func _draw_shade(boss: NightGuard, item: CanvasItem) -> void:
	var pulse := NightGuard.shade_pulse(boss.special_time)
	var progress := shade_progress(boss)
	var spent := boss.special_time - pulse * GameConfig.FINAL_SHADE_AIM
	var strength := clampf(spent / 0.35, 0.0, 1.0)
	var center := boss.special_center
	var reach := GameConfig.FINAL_SHADE_REACH
	var start := GameConfig.FINAL_SHADE_RING + NightGuard.SHADE_START
	var half := deg_to_rad(GameConfig.FINAL_SHADE_HALF)
	DrawUtil.disc(item, center, reach, Color(1.0, 0.72, 0.35, (0.1 + 0.2 * progress) * strength))
	item.draw_arc(center, reach, 0.0, TAU, 80, Color(NightGuard.LIGHT, 0.8 * strength), 6.0)
	for i in 4:
		var ring := 1.0 - fposmod(boss.special_time * 0.5 + i * 0.25, 1.0)
		item.draw_arc(center, 60.0 + ring * 620.0, 0.0, TAU, 60, Color(1.0, 0.9, 0.6, (0.15 + 0.5 * progress) * (1.0 - ring) * strength), 5.0)
	for i in GameConfig.FINAL_SHADE_CARS:
		var angle := boss.shade_angle(i, pulse)
		item.draw_arc(center, (start + reach) / 2.0, angle - half, angle + half, 10, Color(0.02, 0.04, 0.12, 0.62 * strength), reach - start)
		for edge: float in [-1.0, 1.0]:
			var way := Vector2.from_angle(angle + edge * half)
			item.draw_line(center + way * start, center + way * reach, Color(NightGuard.SAFE, 0.85 * strength), 5.0)
		for step in 3:
			var along := fposmod(boss.special_time * 1.1 + step / 3.0, 1.0)
			NightGuard._draw_chevron(item, center + Vector2.from_angle(angle) * (start + 60.0 + along * 260.0), angle + PI, 34.0, Color(NightGuard.SAFE, 0.8 * sin(along * PI) * strength))
		item.draw_set_transform(Vector2.ZERO)
	for i in GameConfig.FINAL_SHADE_CARS:
		var angle := boss.shade_angle(i, pulse)
		var place := center + Vector2.from_angle(angle) * GameConfig.FINAL_SHADE_RING
		var height := maxf(0.0, 1.0 - spent / FALL_TIME) ** 2
		if height > 0.0:
			DrawUtil.oval(item, Rect2(place - Vector2(90, 60) * (1.0 - height * 0.6), Vector2(180, 120) * (1.0 - height * 0.6)), Color(0, 0, 0, 0.5))
			# El cable de la grúa
			item.draw_line(place + Vector2(0, -height * 620.0), place + Vector2(0, -height * 620.0 - 700.0), Color(INK, 0.9), 5.0)
		_draw_car(item, i * 2 + pulse, place + Vector2(0, -height * 620.0), angle + PI / 2.0, 1.18 + height * 0.5, 0.0, boss.special_time)


# ---------- Los reflectores y las apariciones

## Cada reflector, con el haz que baja desde su torre. Se va llenando de rojo mientras tiene a alguien adentro.
static func _draw_spots(boss: NightGuard, item: CanvasItem) -> void:
	var radius := GameConfig.FINAL_SPOT_RADIUS
	var strength := clampf(boss.special_time / 0.4, 0.0, 1.0)
	for i in boss.marks.size():
		var place := boss.marks[i]
		if place == NightGuard.NO_MARK:
			continue
		var tower := Vector2(0.0 if i & 1 else Arena.size.x, 0.0 if i & 2 else Arena.size.y)
		boss._draw_lane(item, tower, place, 13.0, 1.0, Color(NightGuard.LIGHT, 0.55 * strength))
		boss._draw_lane(item, tower, place, 34.0, 1.0, Color(NightGuard.LIGHT, 0.35 * strength))
		var charge := maxf(0.0, boss.charges[i])
		DrawUtil.disc(item, place, radius, Color(1.0, 0.95, 0.75, 0.38 * strength))
		DrawUtil.disc(item, place, radius * charge, Color(NightGuard.WARNING, 0.6))
		item.draw_arc(place, radius, 0.0, TAU, 44, Color(NightGuard.LIGHT.lerp(NightGuard.WARNING, charge), strength), 6.0)
		for step in 4:
			var turn := boss.special_time * 1.4 + step * PI / 2.0
			item.draw_arc(place, radius + 15.0, turn - 0.3, turn + 0.3, 6, Color(NightGuard.WARNING, 0.9 * strength), 5.0)


## Dónde va a aparecer y todo lo que va a barrer con el farol.
static func _draw_ambush(boss: NightGuard, item: CanvasItem) -> void:
	var strike := GameConfig.FINAL_AMBUSH_STRIKE
	var half := deg_to_rad(GameConfig.FINAL_AMBUSH_HALF)
	var reach := GameConfig.FINAL_AMBUSH_REACH
	var center := boss.special_center
	var angle := boss.special_angle
	var progress := clampf(boss.special_time / strike, 0.0, 1.0)
	if boss.special_time < strike:
		item.draw_arc(center, reach / 2.0, angle - half, angle + half, 20, Color(NightGuard.WARNING, 0.26), reach)
		item.draw_arc(center, reach * progress / 2.0, angle - half, angle + half, 20, Color(NightGuard.WARNING, 0.34), reach * progress)
		item.draw_arc(center, reach, angle - half, angle + half, 24, Color(1.0, 0.75, 0.3, 0.95), 6.0)
		for edge: float in [-1.0, 1.0]:
			item.draw_line(center, center + Vector2.from_angle(angle + edge * half) * reach, Color(1.0, 0.75, 0.3, 0.95), 6.0)
	else:
		var fade := 1.0 - (boss.special_time - strike) / (GameConfig.FINAL_AMBUSH_TIME - strike)
		item.draw_arc(center, reach / 2.0, angle - half, angle + half, 20, Color(1.0, 0.95, 0.75, 0.75 * fade), reach)
	if boss.special_time < GameConfig.FINAL_AMBUSH_HIDE:
		# Se prende el farol antes de que se lo vea a él
		var growth := boss.special_time / GameConfig.FINAL_AMBUSH_HIDE
		DrawUtil.disc(item, center, 90.0 * growth, Color(NightGuard.LIGHT, 0.5))
		DrawUtil.disc(item, center, 26.0, Color(1.0, 0.97, 0.85))


## Un generador: motor amarillo y negro que larga chispas, con el cable de luz hasta el Sereno.
static func _draw_generator(boss: NightGuard, item: CanvasItem, place: Vector2, index: int) -> void:
	var beat := 0.5 + 0.5 * sin(boss._clock * 6.0 + index * 2.0)
	var from := place + Vector2(0, -30)
	var to := boss.position + Vector2(0, -boss.size * 0.3)
	var side := from.direction_to(to).orthogonal()
	var last := from
	for i in range(1, 9):
		var next := from.lerp(to, i / 8.0) + side * (sin(boss._clock * 37.0 + i * 2.7 + index) * 14.0 if i < 8 else 0.0)
		item.draw_line(last, next, Color(NightGuard.POWER_COLOR, 0.35), 9.0)
		item.draw_line(last, next, Color(0.9, 1.0, 1.0, 0.85), 3.0)
		last = next
	DrawUtil.disc(item, place, 62.0 + beat * 10.0, Color(NightGuard.LIGHT, 0.22))
	item.draw_arc(place, 58.0 + beat * 8.0, 0.0, TAU, 36, Color(NightGuard.LIGHT, 0.95), 4.0)
	DrawUtil.rect(item, Rect2(place + Vector2(-32, -22), Vector2(64, 46)), INK)
	DrawUtil.rect(item, Rect2(place + Vector2(-29, -19), Vector2(58, 40)), Color(0.86, 0.6, 0.1))
	for i in 4:
		DrawUtil.rect(item, Rect2(place + Vector2(-26 + i * 15, 9), Vector2(8, 12)), INK)
	DrawUtil.rect(item, Rect2(place + Vector2(-20, -40), Vector2(40, 24)), INK)
	DrawUtil.rect(item, Rect2(place + Vector2(-17, -37), Vector2(34, 18)), Color(0.42, 0.45, 0.48))
	DrawUtil.disc(item, from, 9.0 + beat * 4.0, NightGuard.POWER_COLOR)
	DrawUtil.disc(item, from, 5.0, Color.WHITE)
	DrawUtil.text_centered(item, Fonts.plate, place.x + 1.0, place.y + 53.0, "¡CHOCALO!", 17, INK)
	DrawUtil.text_centered(item, Fonts.plate, place.x, place.y + 52.0, "¡CHOCALO!", 17, NightGuard.LIGHT)


## El alambrado: afuera todo rojo, y postes con púas que marcan el borde.
static func _draw_zone(boss: NightGuard, item: CanvasItem) -> void:
	var center := Arena.size / 2.0
	var radius := boss.zone_radius(0.0)
	var outside := Arena.size.length() / 2.0
	item.draw_arc(center, radius + outside / 2.0, 0.0, TAU, 72, Color(0.75, 0.04, 0.02, 0.34), outside)
	item.draw_arc(center, radius, 0.0, TAU, 72, Color(INK, 0.9), 9.0)
	item.draw_arc(center, radius, 0.0, TAU, 72, Color(1.0, 0.3, 0.12), 4.0)
	var posts := 44
	for i in posts:
		var turn := i * TAU / posts
		item.draw_set_transform(center + Vector2.from_angle(turn) * radius, turn)
		DrawUtil.rect(item, Rect2(-13, -5, 26, 10), INK)
		DrawUtil.rect(item, Rect2(-10, -3, 20, 6), Color(0.7, 0.68, 0.62))
	item.draw_set_transform(Vector2.ZERO)


## Mientras cae se le escapa toda la luz que juntó.
static func _draw_last_rays(boss: NightGuard, item: CanvasItem) -> void:
	var progress := 1.0 - clampf(boss._dying / GameConfig.FINAL_DEATH_TIME, 0.0, 1.0)
	if boss._dying <= 0.0:
		return
	DrawUtil.disc(item, boss.position, 90.0 + 330.0 * progress, Color(NightGuard.LIGHT, 0.2 + 0.25 * progress))
	for i in 9:
		if progress * 11.0 < i:
			break
		var way := Vector2.from_angle(i * 2.4 + boss._clock * (0.7 if i % 2 else -0.5))
		var width := (10.0 + 26.0 * progress) * (0.8 + 0.2 * sin(boss._clock * 13.0 + i))
		boss._draw_lane(item, boss.position, boss.position + way * 900.0, width, 1.0, Color(1.0, 0.92, 0.66, 1.2 + progress))
