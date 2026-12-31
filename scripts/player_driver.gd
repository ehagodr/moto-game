extends Node
## Водитель-человек: передаёт нажатия клавиш кубику, внутри которого лежит.

@onready var _bike: Bike = get_parent()


func _ready() -> void:
	process_priority = -1  # сначала команда водителя, потом движение


func _process(_delta: float) -> void:
	# ui_up и другие — встроенные в Godot названия стрелок на клавиатуре.
	_bike.gas = Input.is_action_pressed("ui_up")
	_bike.brake = Input.is_action_pressed("ui_down")
	_bike.steer = Input.get_axis("ui_right", "ui_left")
	# Смотрим на место клавиши, а не на букву: работает и в русской раскладке.
	if Input.is_physical_key_pressed(KEY_A):
		_bike.strike(1)
	elif Input.is_physical_key_pressed(KEY_D):
		_bike.strike(-1)
	if Input.is_physical_key_pressed(KEY_W):
		_bike.shoot()
