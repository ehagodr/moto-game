class_name Bike
extends Node3D
## Участник гонки. Пока это кубик, потом станет мотоциклом.
## Сам он ничего не решает: газ, тормоз и руль ему задаёт водитель —
## человек (player_driver.gd) или компьютер (rival_driver.gd).
## Вперёд для него — туда, куда смотрит белая полоска (направление -Z).

signal fell

# Свойства. Их можно менять в Godot справа, выбрав кубик на сцене.
@export var max_health := 100.0
@export var acceleration := 9.0  # разгон: метров в секунду за секунду
@export var max_speed := 25.0    # метров в секунду, 25 — это 90 км/ч
@export var braking := 22.0      # торможение
@export var turning := 1.0       # резкость руля, 1 — обычная
@export var mass := 200.0        # килограммы: тяжёлого труднее сдвинуть
@export var size := 1.0           # размер кубика, 1 — обычный
@export var team := 0            # свои не бьют своих: 0 — игрок, 1 — соперники
@export var armed := true        # есть ли оружие на старте
@export var returns := true      # возвращается на дорогу после падения
@export var color := Color(0.85, 0.12, 0.08)

const MAX_REVERSE := 4.0    # задний ход
const COASTING := 4.0       # замедление, если отпустить газ
const GRASS_SPEED := 0.4    # на траве доступно 40% максимальной скорости
const GRASS_DRAG := 14.0    # как быстро трава тормозит
const TURN_SLOW := 2.0      # поворот на малой скорости, радиан в секунду
const TURN_FAST := 0.9      # поворот на полной скорости
const STEER_RESPONSE := 6.0 # как быстро руль слушается водителя
const EDGE_SPEED := 3.0     # у края тормозим, но оставляем ход, чтобы отвернуть
const PUSH_FRICTION := 9.0  # как быстро гаснет скольжение от толчка
const PUSH_MEMORY := 3.0    # сколько секунд помним, кто толкнул
const FALL_TIME := 1.6      # сколько секунд лежит после падения
const FALL_DRAG := 16.0     # как быстро тормозит, пока кувыркается
const RETURN_SPEED := 0.9   # возвращается с такой долей максимальной скорости
const SAFE_TIME := 1.5      # потом столько секунд мигает и неуязвим
const WALL_PUSH := 6.0       # как быстро выталкивает из стенки трамплина, м/с
const DROP := 0.05          # опора ушла вниз сильнее этого — летим
const TILT_RESPONSE := 10.0 # как быстро наклоняется на трамплине и в полёте
const FLASH_TIME := 0.12    # вспышка, когда получил удар

# Команды водителя.
var gas := false
var brake := false
var steer := 0.0  # от -1 (вправо) до 1 (влево)

var speed := 0.0
var climb := 0.0          # скорость вверх, минус — вниз
var airborne := false     # в воздухе
var push := Vector3.ZERO  # скольжение от толчка, добавляется к обычной езде
var knock_offs := 0       # сколько раз столкнул других с дороги
var takedowns := 0        # сколько раз свалил других ударами

# Для режима тестировщика (tester.gd).
var invulnerable := false # удары не отнимают здоровье
var absent := false:      # убран из заезда: не виден, не едет, не мешает
	set(value):
		absent = value
		visible = not value
		process_mode = PROCESS_MODE_DISABLED if value else PROCESS_MODE_INHERIT

var _wheel := 0.0         # куда руль повёрнут на самом деле
var _stun := 0.0          # сколько ещё секунд не слушается водителя
var _pushed_by: Bike
var _push_memory := 0.0
var _was_on_road := true
var _fall := 0.0          # сколько ещё секунд лежит
var _safe := 0.0          # сколько ещё секунд неуязвим
var _flash := 0.0
var _paint := StandardMaterial3D.new()

@onready var health := max_health
@onready var weapon: Weapon = $Body/Weapon
@onready var gun: Gun = $Body/Gun
@onready var leg: Kick = $Body/Kick
@onready var _body: Node3D = $Body
@onready var _ramps: Ramps = get_parent().get_node("Ramps")


func _ready() -> void:
	weapon.carried = armed
	_paint.albedo_color = color
	$Body/Cube.material_override = _paint
	_body.scale = Vector3.ONE * size
	_body.position.y *= size


func _process(delta: float) -> void:
	_stun = maxf(_stun - delta, 0.0)
	_show_state(delta)
	if is_fallen():
		_update_fall(delta)
		return
	if _stun > 0.0:
		gas = false
		brake = false
		steer = 0.0
	if not airborne:
		_update_speed(delta)
	_update_steering(delta)
	_move(delta)
	_tilt(delta)
	_stay_inside()
	_count_knock_off(delta)


func is_fallen() -> bool:
	return _fall > 0.0


## Можно ли его сейчас ударить или толкнуть.
func is_solid() -> bool:
	return _fall <= 0.0 and _safe <= 0.0 and not absent


## Удар оружием: 1 — влево, -1 — вправо.
func strike(side: int) -> void:
	if not is_fallen() and _stun <= 0.0:
		weapon.strike(side)


## Пинок в сторону ближайшего соперника.
func kick() -> void:
	if not is_fallen() and _stun <= 0.0:
		leg.kick()


## Выстрел. Куда, решает пистолет (gun.gd).
func shoot() -> void:
	if not is_fallen() and _stun <= 0.0:
		gun.shoot()


func take_damage(amount: float, attacker: Bike) -> void:
	if not invulnerable:
		health = maxf(health - amount, 0.0)
	_flash = FLASH_TIME
	if health <= 0.0:
		attacker.takedowns += 1
		_fall = FALL_TIME
		weapon.cancel()
		leg.cancel()
		fell.emit()


## Куда и как быстро движется на самом деле: езда плюс скольжение от толчка.
func velocity() -> Vector3:
	return push - basis.z * speed


## На одной ли они высоте. Если нет, один пролетает над другим.
func is_level_with(other: Bike) -> bool:
	return absf(position.y - other.position.y) < (size + other.size) * 0.5


## Толчок. Вдоль движения он меняет скорость езды, вбок — вызывает скольжение.
func add_push(change: Vector3) -> void:
	change.y = 0.0
	var forward := -basis.z
	var along := change.dot(forward)
	speed = clampf(speed + along, -MAX_REVERSE, max_speed * 1.2)
	push += change - forward * along


## Этого участника толкнул другой: ненадолго теряет управление.
func get_hit(attacker: Bike, stun_time: float) -> void:
	_pushed_by = attacker
	_push_memory = PUSH_MEMORY
	_stun = maxf(_stun, stun_time)


## Упал: кувыркается и тормозит. Кто может, потом возвращается на дорогу.
func _update_fall(delta: float) -> void:
	speed = move_toward(speed, 0.0, FALL_DRAG * delta)
	_move(delta)
	position = Track.keep_inside(position)
	_body.rotation.x -= speed * 0.5 * delta
	_body.rotation.z += speed * 0.2 * delta
	if returns:
		_fall -= delta
		if _fall <= 0.0:
			_return_to_road()


func _return_to_road() -> void:
	position.x = 0.0
	position.y = _ramps.height_at(position)
	climb = 0.0
	airborne = false
	rotation = Vector3.ZERO
	_body.rotation = Vector3.ZERO
	speed = max_speed * RETURN_SPEED
	push = Vector3.ZERO
	health = max_health
	_wheel = 0.0
	_stun = 0.0
	_push_memory = 0.0
	_was_on_road = true
	_safe = SAFE_TIME


## Белая вспышка от удара и мигание после возвращения.
func _show_state(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	_paint.albedo_color = Color.WHITE if _flash > 0.0 else color
	_safe = maxf(_safe - delta, 0.0)
	_body.visible = fmod(_safe, 0.2) < 0.1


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
			speed = move_toward(speed, 0.0, braking * delta)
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
	if airborne:
		grip *= _ramps.air_control
	rotation.y += _wheel * grip * lerpf(TURN_SLOW, TURN_FAST, part) * turning * delta


func _move(delta: float) -> void:
	var wanted := position + velocity() * delta
	push = push.move_toward(Vector3.ZERO, PUSH_FRICTION * delta)
	var free := _ramps.keep_out(position, wanted, size * 0.5, WALL_PUSH * delta)
	if absf(free.z - wanted.z) > 0.001:
		speed = clampf(speed, -EDGE_SPEED, EDGE_SPEED)
	if absf(free.x - wanted.x) > 0.001:
		push.x = 0.0
	position = free
	_update_height(delta)


## По трамплину едем вверх, а когда он кончился, летим с набранной скоростью.
func _update_height(delta: float) -> void:
	var ground := _ramps.height_at(position)
	if not airborne:
		if ground >= position.y - DROP or _ramps.is_ramp(position):
			climb = (ground - position.y) / maxf(delta, 0.001)
			position.y = ground
			return
		airborne = true
	position.y += climb * delta - _ramps.gravity * delta * delta * 0.5
	climb -= _ramps.gravity * delta
	if position.y <= ground:
		position.y = ground
		climb = 0.0
		airborne = false


## Нос вверх на трамплине и на взлёте, вниз перед приземлением.
func _tilt(delta: float) -> void:
	var wanted := atan2(climb, maxf(absf(speed), 5.0)) * (1.0 if speed >= 0.0 else -1.0)
	_body.rotation.x = lerp_angle(_body.rotation.x, wanted, 1.0 - exp(-TILT_RESPONSE * delta))


func _stay_inside() -> void:
	var inside := Track.keep_inside(position)
	if not inside.is_equal_approx(position):
		position = inside
		speed = clampf(speed, -EDGE_SPEED, EDGE_SPEED)
