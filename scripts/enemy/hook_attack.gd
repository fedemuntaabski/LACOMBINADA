class_name HookAttack
extends EliteAttack
## El gancho del carnicero: marca una franja, lo tira con su cadena y, si agarra una camioneta, la arrastra hasta él y baja
## la cuchilla. Todo se dibuja y se calcula igual en cada computadora; el anfitrión es el que decide a quién agarró, y lo
## cuenta con un segundo aviso.

const STEEL := Color(0.78, 0.8, 0.84)
const IRON := Color(0.34, 0.33, 0.34)
const BLADE := Color(1.0, 0.3, 0.12)
const LINK := 13.0

## Cuánta cadena salió, y si ya vuelve.
var _reach_now := 0.0
var _is_back := false
var _hooked: Player


func _attack_range() -> float:
	return GameConfig.HOOK_RANGE


func _warning_time() -> float:
	return GameConfig.HOOK_WARNING


## El segundo aviso es que agarró a la que está ahí.
func mirror(new_target: Vector2, late: float) -> void:
	if state == State.WARNING:
		_fire()
	if state == State.RUSHING:
		_grab(Player.closest(players, new_target))
	elif state == State.RESTING:
		super(new_target, late)


func _begin(prey: Vector2) -> void:
	super(prey)
	_reach_now = 0.0
	_is_back = false
	_hooked = null


func _fire() -> void:
	state = State.RUSHING
	# Alcanza para ir y volver; si agarra, lo que dura el arrastre lo dice `_grab`
	_timer = GameConfig.HOOK_LENGTH / GameConfig.HOOK_SPEED * 2.0


func _rush(delta: float) -> void:
	if _hooked != null:
		_pull(delta)
		return
	_reach_now = maxf(0.0, _reach_now + GameConfig.HOOK_SPEED * delta * (-1.0 if _is_back else 1.0))
	if _is_back:
		return
	_is_back = _reach_now >= GameConfig.HOOK_LENGTH
	if _owner.mirrored:
		return
	for player in players:
		if player.alive and player.collides_with_circle(_tip(), GameConfig.HOOK_SIZE):
			player.damage(_owner.contact_damage() * GameConfig.HOOK_DAMAGE, Enemy.NAMES[_owner.type])
			_grab(player)
			warned.emit(_owner, player.position)
			return


func _grab(player: Player) -> void:
	if player == null:
		return
	_hooked = player
	_timer = GameConfig.HOOK_PULL_TIME
	if _is_seen(player.position):
		_owner.effects.scrap_hit(player.position, _way.angle())
		_owner.effects.add_shake(3.0)
		Sound.play_explosion()


## Cada computadora arrastra a la suya: la que maneja otro vuelve adonde esa dice que está.
func _pull(delta: float) -> void:
	var gap := _hooked.position.distance_to(_owner.position)
	_reach_now = gap
	_way = _owner.position.direction_to(_hooked.position)
	if gap <= GameConfig.HOOK_END_GAP or not _hooked.alive:
		_timer = 0.0
		return
	_hooked.position = Player.clamped_to_world(_hooked.position.move_toward(_owner.position, GameConfig.HOOK_PULL * delta))
	if _is_seen(_hooked.position) and randf() < 0.5:
		_owner.effects.charge_dust(_hooked.position, -_way)


## Terminó de volver o de arrastrar: si trajo a alguien, levanta la cuchilla.
func _crash() -> void:
	if _hooked == null:
		cancel()
		return
	state = State.SPENT
	_total = GameConfig.HOOK_CLEAVE_WARNING
	_timer = _total


func cancel() -> void:
	if state == State.SPENT:
		_strike(_owner.position, GameConfig.HOOK_CLEAVE_RADIUS, GameConfig.HOOK_CLEAVE_DAMAGE)
		if _is_seen(_owner.position):
			_owner.effects.heavy_landing(_owner.position, GameConfig.HOOK_CLEAVE_RADIUS)
			Sound.play_explosion()
	_hooked = null
	super()


func is_warning() -> bool:
	return state != State.RESTING and _owner.alive


func threatens(point: Vector2, margin: float) -> bool:
	if not is_warning():
		return false
	if state == State.SPENT:
		return point.distance_to(_owner.position) < GameConfig.HOOK_CLEAVE_RADIUS + margin
	var offset := point - _owner.position
	return _hooked == null and offset.dot(_way) > -margin and offset.dot(_way) < GameConfig.HOOK_LENGTH + margin \
			and absf(offset.cross(_way)) < GameConfig.HOOK_SIZE + margin


func facing(_prey: Vector2) -> Vector2:
	return _owner.position + _way


func _tip() -> Vector2:
	return _owner.position + _way * _reach_now


func draw_ground(item: CanvasItem) -> void:
	if not is_warning():
		return
	match state:
		State.WARNING:
			_draw_lane(item, clampf(1.0 - _timer / _total, 0.0, 1.0), GameConfig.HOOK_LENGTH, GameConfig.HOOK_SIZE * 2.0)
		State.SPENT:
			var progress := clampf(1.0 - _timer / _total, 0.0, 1.0)
			DrawUtil.disc(item, _owner.position, GameConfig.HOOK_CLEAVE_RADIUS, Color(BLADE, 0.2))
			DrawUtil.disc(item, _owner.position, GameConfig.HOOK_CLEAVE_RADIUS * progress, Color(BLADE, 0.28))
		_:
			_draw_chain(item)


## La cadena tirante, eslabón por medio de canto, y el gancho en la punta.
func _draw_chain(item: CanvasItem) -> void:
	var hand := _owner.position + _way * 24.0
	var length := maxf(0.0, _reach_now - 24.0)
	var angle := _way.angle()
	var along := 0.0
	var is_flat := false
	while along < length:
		item.draw_set_transform(hand + _way * along, angle)
		if is_flat:
			DrawUtil.rect(item, Rect2(-1, -2.5, LINK + 2.0, 5.0), IRON)
			DrawUtil.rect(item, Rect2(0, -1.5, LINK, 2.0), STEEL)
		else:
			DrawUtil.oval(item, Rect2(-2, -6, LINK + 4.0, 12.0), IRON)
			DrawUtil.oval(item, Rect2(0, -4.5, LINK, 8.0), STEEL)
			DrawUtil.oval(item, Rect2(3, -2, LINK - 6.0, 4.0), IRON.darkened(0.5))
		is_flat = not is_flat
		along += LINK - 1.0
	# El gancho: una punta que se dobla hacia atrás
	for i in 8:
		var turn := -0.6 + i * 0.5
		item.draw_set_transform(_tip() + Vector2(cos(turn) * 13.0 - 2.0, sin(turn) * 13.0).rotated(angle))
		DrawUtil.disc(item, Vector2.ZERO, 6.5 - i * 0.45, IRON)
		DrawUtil.disc(item, Vector2(-1, -1), 4.8 - i * 0.4, STEEL)
	item.draw_set_transform(Vector2.ZERO)
