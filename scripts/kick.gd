class_name Kick
extends Node3D
## Пинок. Оружие для него не нужно. Почти не ранит, зато сталкивает с дороги.
## Сторону выбирает сам: туда, где соперник ближе.

# Свойства. Их можно менять в Godot справа, выбрав пинок.
@export var damage := 5.0
@export var reach := 2.6       # на сколько метров вбок достаёт
@export var knockback := 10.0  # толчок вбок, м/с, для цели массой 200 кг
@export var pause := 1.0       # секунд от пинка до пинка

const LENGTH_ALONG := 1.8      # насколько впереди или сзади может быть цель
const KICK_TIME := 0.25        # сколько видна нога
const STUN := 0.5
const LEG := 1.1               # насколько нога выставляется вбок, метров

var _side := 1                 # 1 — влево, -1 — вправо
var _time := 0.0               # сколько прошло с начала пинка
var _wait := 0.0
var _kicking := false
var _hit_done := false

@onready var _owner_bike: Bike = owner


func _ready() -> void:
	visible = false


func kick() -> void:
	if _wait > 0.0:
		return
	_wait = pause
	_time = 0.0
	_kicking = true
	_hit_done = false
	var near := _nearest()
	if near != null:
		_side = 1 if _place(near).x < 0.0 else -1


func cancel() -> void:
	_kicking = false
	visible = false


func _process(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	if not _kicking:
		return
	_time += delta
	if _time >= KICK_TIME:
		cancel()
		return
	visible = true
	# Нога быстро выходит и возвращается.
	position.x = -_side * LEG * sin(_time / KICK_TIME * PI)
	if not _hit_done:
		_try_hit()


## Бьёт одного: первого, до кого достала нога.
func _try_hit() -> void:
	var target := _nearest()
	if target == null:
		return
	var place := _place(target)
	var sideways := -place.x * _side
	if sideways < 0.0 or sideways > reach or absf(place.z) > LENGTH_ALONG:
		return
	_hit_done = true
	var away := -_owner_bike.basis.x * _side
	target.add_push(away * knockback * 200.0 / target.mass)
	target.get_hit(_owner_bike, STUN)
	target.take_damage(damage, _owner_bike)


func _nearest() -> Bike:
	var best: Bike = null
	for node in _owner_bike.get_parent().get_children():
		var bike := node as Bike
		if bike == null or bike.team == _owner_bike.team or not bike.is_solid() \
				or not bike.is_level_with(_owner_bike):
			continue
		if best == null or _place(bike).length() < _place(best).length():
			best = bike
	return best


## Где он относительно нас: x — вправо, z — назад.
func _place(bike: Bike) -> Vector3:
	return _owner_bike.global_basis.inverse() * (bike.position - _owner_bike.position)
