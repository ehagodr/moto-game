class_name Gun
extends Node3D
## Пистолет. Целится либо игрок (прицелом на экране, с небольшой помощью),
## либо сама игра: в соперника, который ближе всего к направлению езды.
## Красное кольцо показывает, в кого полетит пуля.

# Свойства. Их можно менять в Godot справа, выбрав пистолет.
@export var damage := 20.0
@export var knockback := 1.5   # толчок, м/с, для цели массой 200 кг
@export var pause := 0.35      # секунд между выстрелами
@export var reach := 60.0      # на сколько метров вперёд видит цель
@export var aim_angle := 30.0  # когда целится игра: на сколько градусов вбок видит цель
@export var aim_help := 20.0   # когда целится игрок: на сколько точек экрана прощает промах
@export var stick_help := 45.0 # то же для геймпада: стиком целиться труднее

## Патроны. Когда их нет, пистолета в руках тоже нет.
var ammo := 0:
	set(value):
		ammo = value
		visible = value > 0

## Для режима тестировщика: патроны не тратятся, пистолет есть сразу.
var endless := false:
	set(value):
		endless = value
		if value and ammo == 0:
			ammo = Pickup.AMMO

var manual := false            # целится игрок, а не игра
var by_stick := false          # прицел двигают стиком, а не мышью
var crosshair := Vector2.ZERO  # где прицел на экране
var target: Bike               # в кого полетит пуля, если выстрелить сейчас

var _wait := 0.0

@onready var _owner_bike: Bike = owner
@onready var _mark: Node3D = $Mark


func _ready() -> void:
	ammo = 0
	process_priority = 3  # сначала все проехали и сдвинулась камера, потом целимся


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
	if not endless:
		ammo -= 1


func _process(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	target = find_target() if ammo > 0 and not _owner_bike.is_fallen() else null
	_mark.visible = target != null
	if target != null:
		_mark.global_position = target.position + Vector3.UP * 0.08
	if ammo > 0:
		_turn_to_aim()


func find_target() -> Bike:
	return _target_under_crosshair() if manual else _target_ahead()


func _target_ahead() -> Bike:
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


## Соперник, на которого наведён прицел. Чуть мимо тоже считается.
func _target_under_crosshair() -> Bike:
	var camera := get_viewport().get_camera_3d()
	var best: Bike = null
	var best_miss := stick_help if by_stick else aim_help
	for node in _owner_bike.get_parent().get_children():
		var bike := node as Bike
		if bike == null or bike.team == _owner_bike.team or not bike.is_solid():
			continue
		var center := bike.position + Vector3.UP * bike.size * 0.5
		if center.distance_to(_owner_bike.position) > reach or camera.is_position_behind(center):
			continue
		var on_screen := camera.unproject_position(center)
		var edge := camera.unproject_position(center + camera.global_basis.x * bike.size * 0.5)
		var miss := on_screen.distance_to(crosshair) - on_screen.distance_to(edge)
		if miss < best_miss:
			best = bike
			best_miss = miss
	return best


## Направление выстрела. Целимся с упреждением: туда, где цель окажется.
func _aim(from: Vector3, forward: Vector3) -> Vector3:
	var goal := find_target()
	if goal == null:
		return _crosshair_way(from, forward) if manual else forward
	var way := goal.position - from
	way.y = 0.0
	var time := way.length() / Bullet.SPEED
	way += (goal.velocity() - _owner_bike.velocity()) * time
	# Если один из двоих в прыжке, стреляем вверх или вниз.
	way.y = goal.position.y + goal.climb * time - _owner_bike.position.y
	return way.normalized()


## Куда показывает прицел, если под ним никого нет. Пуля летит на высоте
## пистолета, поэтому ищем точку под прицелом на этой же высоте.
func _crosshair_way(from: Vector3, forward: Vector3) -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var eye := camera.project_ray_origin(crosshair)
	var ray := camera.project_ray_normal(crosshair)
	var way := ray  # выше горизонта: просто в ту сторону
	if ray.y < -0.01:
		way = eye + ray * ((from.y - eye.y) / ray.y) - from
	way.y = 0.0
	return way.normalized() if way.length() > 0.1 else forward


## Ствол смотрит туда, куда полетит пуля.
func _turn_to_aim() -> void:
	var forward := -_owner_bike.global_basis.z
	var way := _aim(_owner_bike.position + Vector3.UP * 0.8, forward)
	way.y = 0.0
	rotation.y = forward.signed_angle_to(way, Vector3.UP)
