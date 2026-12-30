class_name Bike
extends Node3D
## Участник гонки. Пока это кубик, потом станет мотоциклом.
## Сам он ничего не решает: газ, тормоз и руль ему задаёт водитель —
## человек (player_driver.gd) или компьютер (rival_driver.gd).
## Вперёд для него — туда, куда смотрит белая полоска (направление -Z).

# Свойства. Их можно менять в Godot справа, выбрав кубик на сцене.
@export var max_health := 100.0
@export var acceleration := 9.0  # разгон: метров в секунду за секунду
@export var max_speed := 25.0    # метров в секунду, 25 — это 90 км/ч
@export var mass := 200.0        # килограммы: тяжёлого труднее сдвинуть
@export var color := Color(0.85, 0.12, 0.08)

const MAX_REVERSE := 4.0    # задний ход
const BRAKING := 22.0       # торможение
const COASTING := 4.0       # замедление, если отпустить газ
const GRASS_SPEED := 0.4    # на траве доступно 40% максимальной скорости
const GRASS_DRAG := 14.0    # как быстро трава тормозит
const TURN_SLOW := 2.0      # поворот на малой скорости, радиан в секунду
const TURN_FAST := 0.9      # поворот на полной скорости
const STEER_RESPONSE := 6.0 # как быстро руль слушается водителя
const EDGE_SPEED := 3.0     # у края тормозим, но оставляем ход, чтобы отвернуть
const PUSH_FRICTION := 9.0  # как быстро гаснет скольжение от толчка
const PUSH_MEMORY := 3.0    # сколько секунд помним, кто толкнул

# Команды водителя.
var gas := false
var brake := false
var steer := 0.0  # от -1 (вправо) до 1 (влево)

var speed := 0.0
var push := Vector3.ZERO  # скольжение от толчка, добавляется к обычной езде
var knock_offs := 0       # сколько раз столкнул других с дороги

var _wheel := 0.0         # куда руль повёрнут на самом деле
var _stun := 0.0          # сколько ещё секунд не слушается водителя
var _pushed_by: Bike
var _push_memory := 0.0
var _was_on_road := true

@onready var health := max_health


func _ready() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	$Cube.material_override = paint


func _process(delta: float) -> void:
	_stun = maxf(_stun - delta, 0.0)
	if _stun > 0.0:
		gas = false
		brake = false
		steer = 0.0
	_update_speed(delta)
	_update_steering(delta)
	position += velocity() * delta
	push = push.move_toward(Vector3.ZERO, PUSH_FRICTION * delta)
	_stay_inside()
	_count_knock_off(delta)


## Куда и как быстро движется на самом деле: езда плюс скольжение от толчка.
func velocity() -> Vector3:
	return push - basis.z * speed


## Толчок. Вдоль движения он меняет скорость езды, вбок — вызывает скольжение.
func add_push(change: Vector3) -> void:
	var forward := -basis.z
	var along := change.dot(forward)
	speed = clampf(speed + along, -MAX_REVERSE, max_speed * 1.2)
	push += change - forward * along


## Этого участника толкнул другой: ненадолго теряет управление.
func get_hit(attacker: Bike, stun_time: float) -> void:
	_pushed_by = attacker
	_push_memory = PUSH_MEMORY
	_stun = maxf(_stun, stun_time)


func _count_knock_off(delta: float) -> void:
	_push_memory = maxf(_push_memory - delta, 0.0)
	var on_road := Track.is_on_road(position)
	if _was_on_road and not on_road and _push_memory > 0.0:
		_pushed_by.knock_offs += 1
		_push_memory = 0.0
	_was_on_road = on_road


func _update_speed(delta: float) -> void:
	var limit := max_speed if Track.is_on_road(position) else max_speed * GRASS_SPEED
	if brake:
		if speed > 0.0:
			speed = move_toward(speed, 0.0, BRAKING * delta)
		else:
			speed = move_toward(speed, -MAX_REVERSE, acceleration * 0.5 * delta)
	elif speed > limit:
		speed = move_toward(speed, limit, GRASS_DRAG * delta)
	elif gas:
		speed = move_toward(speed, limit, acceleration * delta)
	else:
		speed = move_toward(speed, 0.0, COASTING * delta)


func _update_steering(delta: float) -> void:
	_wheel = move_toward(_wheel, steer, STEER_RESPONSE * delta)
	# Стоя на месте повернуть нельзя, а задним ходом руль работает наоборот.
	var grip := clampf(speed / 3.0, -1.0, 1.0)
	var part := clampf(absf(speed) / max_speed, 0.0, 1.0)
	rotation.y += _wheel * grip * lerpf(TURN_SLOW, TURN_FAST, part) * delta


func _stay_inside() -> void:
	var inside := Track.keep_inside(position)
	if not inside.is_equal_approx(position):
		position = inside
		speed = clampf(speed, -EDGE_SPEED, EDGE_SPEED)
