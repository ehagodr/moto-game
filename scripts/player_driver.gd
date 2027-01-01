extends Node
## Водитель-человек: передаёт нажатия клавиш кубику, внутри которого лежит.

@onready var _bike: Bike = get_parent()


func _ready() -> void:
	process_priority = -1  # сначала команда водителя, потом движение


func _input(event: InputEvent) -> void:
	# Двинули мышь — целится игрок.
	if event is InputEventMouse:
		_bike.gun.manual = true
		_bike.gun.crosshair = event.position


func _process(_delta: float) -> void:
	# ui_up и другие — встроенные в Godot названия стрелок на клавиатуре.
	_bike.gas = Input.is_action_pressed("ui_up") or _key(KEY_W)
	_bike.brake = Input.is_action_pressed("ui_down") or _key(KEY_S)
	var left := Input.is_action_pressed("ui_left") or _key(KEY_A)
	var right := Input.is_action_pressed("ui_right") or _key(KEY_D)
	_bike.steer = float(left) - float(right)
	if _key(KEY_Q):
		_bike.strike(1)
	elif _key(KEY_E):
		_bike.strike(-1)
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_bike.shoot()
	elif _key(KEY_SPACE):
		_bike.gun.manual = false  # без мыши целится игра
		_bike.shoot()


## Смотрим на место клавиши, а не на букву: работает и в русской раскладке.
func _key(key: Key) -> bool:
	return Input.is_physical_key_pressed(key)
