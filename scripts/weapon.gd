class_name Weapon
extends Node3D
## Оружие ближнего боя. Пока это палка: замах влево или вправо.

# Свойства. Их можно менять в Godot справа, выбрав оружие.
@export var damage := 25.0
@export var reach := 2.6      # на сколько метров вбок достаёт
@export var knockback := 5.0  # толчок вбок, м/с, для цели массой 200 кг

const LENGTH_ALONG := 1.6     # насколько впереди или сзади может быть цель
const SWING_TIME := 0.3
const PAUSE := 0.25           # отдых между ударами
const HIT_FROM := 0.25        # в какой части взмаха палка бьёт
const HIT_TO := 0.8
const STUN := 0.35
const START_ANGLE := 0.4      # взмах идёт спереди назад, радианы
const END_ANGLE := 2.4

## Есть ли оружие в руках. Без него ударить нельзя.
var carried := true:
	set(value):
		carried = value
		visible = value

var _side := 0                # 1 — влево, -1 — вправо, 0 — покой
var _time := 0.0
var _already_hit: Array[Bike] = []

@onready var _owner_bike: Bike = owner


func _ready() -> void:
	_rest()


## Начать удар: 1 — влево, -1 — вправо.
func strike(side: int) -> void:
	if not carried or _time > 0.0:
		return
	_side = side
	_time = SWING_TIME + PAUSE
	_already_hit.clear()


func cancel() -> void:
	_side = 0
	_rest()


func _process(delta: float) -> void:
	_time = maxf(_time - delta, 0.0)
	if _side == 0:
		return
	var part := 1.0 - (_time - PAUSE) / SWING_TIME
	if part >= 1.0:
		cancel()
		return
	rotation = Vector3(0.0, _side * lerpf(START_ANGLE, END_ANGLE, part), 0.0)
	if part >= HIT_FROM and part <= HIT_TO:
		_hit_targets()


## В покое палка торчит вверх.
func _rest() -> void:
	rotation = Vector3(PI / 2.0, 0.0, 0.0)


func _hit_targets() -> void:
	for node in _owner_bike.get_parent().get_children():
		var target := node as Bike
		if target == null or target.team == _owner_bike.team or target in _already_hit or not target.is_solid() \
				or not target.is_level_with(_owner_bike):
			continue
		# Где цель относительно нас: x — вправо, z — назад.
		var place := _owner_bike.global_basis.inverse() * (target.position - _owner_bike.position)
		var sideways := -place.x * _side
		if sideways < 0.0 or sideways > reach or absf(place.z) > LENGTH_ALONG:
			continue
		_already_hit.append(target)
		var away := -_owner_bike.basis.x * _side
		target.add_push(away * knockback * 200.0 / target.mass)
		target.get_hit(_owner_bike, STUN)
		target.take_damage(damage, _owner_bike)
