class_name Bullet
extends Node3D
## Пуля: летит прямо, попадает в первого соперника на пути или исчезает.

const SPEED := 70.0      # метров в секунду, сверх скорости стрелка
const LIFE := 1.0        # сколько секунд летит
const THICKNESS := 0.3   # запас, чтобы попадать было легче
const STUN := 0.1

var shooter: Bike
var damage := 0.0
var knockback := 0.0
var velocity := Vector3.ZERO

var _life := LIFE


func _ready() -> void:
	process_priority = 1  # сначала все проехали, потом летит пуля
	look_at(position + velocity)


func _process(delta: float) -> void:
	var from := position
	position += velocity * delta
	_life -= delta
	var target := _first_on_way(from, position)
	if target != null:
		target.add_push(velocity.normalized() * knockback * 200.0 / target.mass)
		target.get_hit(shooter, STUN)
		target.take_damage(damage, shooter)
		queue_free()
	elif _life <= 0.0:
		queue_free()


## Проверяем весь путь за кадр: пуля быстрая и могла бы проскочить насквозь.
func _first_on_way(from: Vector3, to: Vector3) -> Bike:
	var first: Bike = null
	for node in get_parent().get_children():
		var bike := node as Bike
		if bike == null or bike.team == shooter.team or not bike.is_solid():
			continue
		# Ближайшая к пуле высота кубика: над ним и под ним пуля пролетает мимо.
		var height := clampf((from.y + to.y) * 0.5, bike.position.y, bike.position.y + bike.size)
		var center := Vector3(bike.position.x, height, bike.position.z)
		var near := Geometry3D.get_closest_point_to_segment(center, from, to)
		if near.distance_to(center) > bike.size * 0.5 + THICKNESS:
			continue
		if first == null or from.distance_to(center) < from.distance_to(first.position):
			first = bike
	return first
