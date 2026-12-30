extends Node3D
## Объект, которым управляет игрок. Пока это кубик, потом станет мотоциклом.
## Вперёд для него — туда, куда смотрит белая полоска (направление -Z).

# Скорости в метрах в секунду: 1 м/с = 3,6 км/ч.
const MAX_SPEED := 25.0     # 90 км/ч
const MAX_REVERSE := 4.0    # задний ход
const ACCELERATION := 9.0   # разгон
const BRAKING := 22.0       # торможение
const COASTING := 4.0       # замедление, если отпустить газ
const TURN_SLOW := 2.0      # поворот на малой скорости, радиан в секунду
const TURN_FAST := 0.9      # поворот на полной скорости
const STEER_RESPONSE := 6.0 # как быстро руль слушается клавиш
const FIELD_EDGE := 149.0   # дальше начинается край поля
const EDGE_SPEED := 3.0     # у края тормозим, но оставляем ход, чтобы отвернуть

var speed := 0.0

var _steer := 0.0


func _process(delta: float) -> void:
	_update_speed(delta)
	_update_steering(delta)
	position -= basis.z * speed * delta
	_stay_on_field()


func _update_speed(delta: float) -> void:
	# ui_up и другие — встроенные в Godot названия стрелок на клавиатуре.
	if Input.is_action_pressed("ui_down"):
		if speed > 0.0:
			speed = move_toward(speed, 0.0, BRAKING * delta)
		else:
			speed = move_toward(speed, -MAX_REVERSE, ACCELERATION * 0.5 * delta)
	elif Input.is_action_pressed("ui_up"):
		speed = move_toward(speed, MAX_SPEED, ACCELERATION * delta)
	else:
		speed = move_toward(speed, 0.0, COASTING * delta)


func _update_steering(delta: float) -> void:
	_steer = move_toward(_steer, Input.get_axis("ui_right", "ui_left"), STEER_RESPONSE * delta)
	# Стоя на месте повернуть нельзя, а задним ходом руль работает наоборот.
	var grip := clampf(speed / 3.0, -1.0, 1.0)
	rotation.y += _steer * grip * lerpf(TURN_SLOW, TURN_FAST, absf(speed) / MAX_SPEED) * delta


func _stay_on_field() -> void:
	var inside := position.clamp(Vector3(-FIELD_EDGE, 0, -FIELD_EDGE), Vector3(FIELD_EDGE, 0, FIELD_EDGE))
	if not inside.is_equal_approx(position):
		position = inside
		speed = clampf(speed, -EDGE_SPEED, EDGE_SPEED)
