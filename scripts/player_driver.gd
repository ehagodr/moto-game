extends Node
## Водитель-человек: передаёт клавиши, мышь и геймпад кубику, внутри которого лежит.

const STICK_BRAKE := 0.45       # левый стик вниз сильнее этого — тормоз
const STICK_GAS := 0.2          # вперёд и вбок, почти до этого вниз — газ
const WHEEL_REST := 0.15        # едем прямо, даже если стик чуть отклонён вбок
const WHEEL_FULL := 0.75        # с такого наклона руль повёрнут до упора
const AIM_SPEED := 1100.0       # как быстро стик двигает прицел, точек экрана в секунду
const AIM_SLOW := 0.5           # на сопернике прицел притормаживает, чтобы не проскочить
const AIM_START := Vector2(0.5, 0.38)  # где прицел появляется: доля экрана, чуть впереди игрока

@onready var _bike: Bike = get_parent()


func _ready() -> void:
	process_priority = -1  # сначала команда водителя, потом движение


func _input(event: InputEvent) -> void:
	# Двинули мышь — целится игрок.
	if event is InputEventMouse:
		_bike.gun.manual = true
		_bike.gun.by_stick = false
		_bike.gun.crosshair = event.position


func _process(delta: float) -> void:
	# Левый стик и едет, и рулит. Наклон вбок тоже даёт газ, иначе в повороте теряли бы скорость.
	var wheel := Gamepad.stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	_bike.gas = _key(KEY_W) or _key(KEY_UP) or (wheel != Vector2.ZERO and wheel.y < STICK_GAS)
	_bike.brake = _key(KEY_S) or _key(KEY_DOWN) or wheel.y > STICK_BRAKE
	var keys := float(_key(KEY_A) or _key(KEY_LEFT)) - float(_key(KEY_D) or _key(KEY_RIGHT))
	var turn := signf(wheel.x) * clampf(inverse_lerp(WHEEL_REST, WHEEL_FULL, absf(wheel.x)), 0.0, 1.0)
	_bike.steer = clampf(keys - turn, -1.0, 1.0)
	if _key(KEY_Q) or Gamepad.pressed(JOY_BUTTON_X):
		_bike.strike(1)
	elif _key(KEY_E) or Gamepad.pressed(JOY_BUTTON_B):
		_bike.strike(-1)
	if _key(KEY_F) or Gamepad.trigger(JOY_AXIS_TRIGGER_LEFT):
		_bike.kick()
	_move_crosshair(delta)
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Gamepad.trigger(JOY_AXIS_TRIGGER_RIGHT):
		_bike.shoot()
	elif _key(KEY_SPACE):
		_bike.gun.manual = false  # без мыши целится игра
		_bike.shoot()


## Правый стик двигает прицел по экрану. Пока его не трогали, целится игра.
func _move_crosshair(delta: float) -> void:
	var tilt := Gamepad.stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	if tilt == Vector2.ZERO:
		return
	var gun := _bike.gun
	var screen := get_viewport().get_visible_rect().size
	if not gun.manual:
		gun.crosshair = screen * AIM_START
	gun.manual = true
	gun.by_stick = true
	# Слабый наклон двигает намного медленнее: так легче довести точно.
	var step := tilt * tilt.length() * AIM_SPEED * delta
	if gun.target != null:
		step *= AIM_SLOW
	gun.crosshair = (gun.crosshair + step).clamp(Vector2.ZERO, screen)


## Смотрим на место клавиши, а не на букву: работает и в русской раскладке.
func _key(key: Key) -> bool:
	return Input.is_physical_key_pressed(key)
