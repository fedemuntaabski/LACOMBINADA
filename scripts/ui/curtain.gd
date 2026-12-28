class_name Curtain
extends CanvasLayer
## Telón negro entre el menú y la partida. Además tapa el tirón de armar el juego.

const CLOSE_TIME := 0.15
const OPEN_TIME := 0.3

var _cover := Control.new()
var _action := Callable()
var _darkness := 1.0


func _init() -> void:
	layer = 100
	_cover.size = Screen.SCREEN_SIZE
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.draw.connect(func() -> void: _cover.draw_rect(Rect2(Vector2.ZERO, _cover.size), Color.BLACK))
	add_child(_cover)


## Oscurece, llama a `action` con la pantalla ya en negro y vuelve a aclarar.
func change(action: Callable) -> void:
	if is_closing():
		return
	_action = action
	# Mientras se cierra, los clics no llegan a los botones de abajo
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	show()
	set_process(true)


func is_closing() -> bool:
	return _action.is_valid()


func _process(delta: float) -> void:
	delta = minf(delta, FadeIn.MAX_STEP)
	if not is_closing():
		_darkness = maxf(0.0, _darkness - delta / OPEN_TIME)
		visible = _darkness > 0.0
		set_process(visible)
	elif _darkness < 1.0:
		_darkness = minf(1.0, _darkness + delta / CLOSE_TIME)
	else:
		# El cuadro anterior ya se vio todo negro
		var action := _action
		_action = Callable()
		_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		action.call()
	_cover.modulate.a = _darkness
