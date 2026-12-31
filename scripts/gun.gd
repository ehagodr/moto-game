class_name Gun
extends Node3D
## Пистолет. Стреляет вперёд и сам доводит выстрел до соперника,
## который ближе всего к направлению езды. Красное кольцо показывает, до кого.

# Свойства. Их можно менять в Godot справа, выбрав пистолет.
@export var damage := 20.0
@export var knockback := 1.5   # толчок, м/с, для цели массой 200 кг
@export var pause := 0.35      # секунд между выстрелами
@export var reach := 60.0      # на сколько метров вперёд видит цель
@export var aim_angle := 30.0  # на сколько градусов вбок доводит выстрел

## Патроны. Когда их нет, пистолета в руках тоже нет.
var ammo := 0:
	set(value):
		ammo = value
		visible = value > 0

var _wait := 0.0

@onready var _owner_bike: Bike = owner
@onready var _mark: Node3D = $Mark


func _ready() -> void:
	ammo = 0
	process_priority = 1  # сначала все проехали, потом целимся


func shoot() -> void:
	if ammo <= 0 or _wait > 0.0:
		return
	_wait = pause
	var forward := -_owner_bike.global_basis.z
	var from := _owner_bike.position + forward * 0.9 + Vector3.UP * 0.8
	var bullet: Bullet = preload("res://scenes/bullet.tscn").instantiate()
	bullet.shooter = _owner_bike
	bullet.damage = damage
	bullet.knockback = knockback
	bullet.position = from
	bullet.velocity = _owner_bike.velocity() + _aim(from, forward) * Bullet.SPEED
	_owner_bike.get_parent().add_child(bullet)
	ammo -= 1


func _process(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	var target := find_target() if ammo > 0 and not _owner_bike.is_fallen() else null
	_mark.visible = target != null
	if target != null:
		_mark.global_position = target.position + Vector3.UP * 0.08


func find_target() -> Bike:
	var best: Bike = null
	var best_angle := deg_to_rad(aim_angle)
	for node in _owner_bike.get_parent().get_children():
		var bike := node as Bike
		if bike == null or bike.team == _owner_bike.team or not bike.is_solid():
			continue
		var way := bike.position - _owner_bike.position
		var angle := way.angle_to(-_owner_bike.global_basis.z)
		if way.length() < reach and angle < best_angle:
			best = bike
			best_angle = angle
	return best


## Направление выстрела. Целимся с упреждением: туда, где цель окажется.
func _aim(from: Vector3, forward: Vector3) -> Vector3:
	var target := find_target()
	if target == null:
		return forward
	var way := target.position - from
	way.y = 0.0
	var time := way.length() / Bullet.SPEED
	return (way + (target.velocity() - _owner_bike.velocity()) * time).normalized()
