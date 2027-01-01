class_name Ramps
extends Node3D
## Трамплины на дороге и правила прыжка, общие для игрока и соперников.
## Заехать можно только спереди: сбоку и сзади трамплин работает как стенка.

# Свойства. Их можно менять и в режиме тестировщика.
@export var angle := 12.0:       # крутизна, градусов
	set(value):
		angle = value
		_rebuild()
@export var gravity := 14.0      # сила тяжести: больше — прыжок короче
@export var air_control := 0.2   # как слушается руль в воздухе: 0 — никак, 1 — как на дороге
@export var enabled := true:
	set(value):
		enabled = value
		visible = value

const HALF_WIDTH := 2.0       # трамплин шириной 4 метра, дорога 12
const LENGTH := 8.0
const FIRST_Z := -100.0       # между ними висит оружие, см. race.gd
const STEP := 150.0
const LANES: Array[float] = [2.5, -3.0, 3.5, -2.0, 0.0]
const LOW_EDGE := 0.35        # на такую высоту можно заехать и сбоку
const COLOR := Color(0.95, 0.5, 0.1)

var _places: Array[Vector3] = []  # передний край каждого, посередине


func _ready() -> void:
	var z := FIRST_Z
	while z > Track.END_Z + STEP:
		_places.append(Vector3(LANES[_places.size() % LANES.size()], 0.0, z))
		z -= STEP
	_rebuild()


## Высота поверхности под этой точкой: 0 — дорога.
func height_at(point: Vector3) -> float:
	var ramp := _nearest(point)
	return _slope_height(ramp, point.z) if is_ramp(point) else 0.0


func is_ramp(point: Vector3) -> bool:
	var ramp := _nearest(point)
	return (enabled and absf(point.x - ramp.x) <= HALF_WIDTH
			and point.z <= ramp.z and point.z >= ramp.z - LENGTH)


## Участник едет из from в to. Возвращает, где он окажется, если стенка мешает.
## half — половина его ширины, step — как быстро его выталкивает из стенки.
func keep_out(from: Vector3, to: Vector3, half: float, step: float) -> Vector3:
	var ramp := _nearest(to)
	var aside := absf(to.x - ramp.x)
	var end := ramp.z - LENGTH
	if (not enabled or aside >= HALF_WIDTH + half or to.z > ramp.z or to.z <= end - half
			or _slope_height(ramp, to.z) <= to.y + LOW_EDGE):
		return to
	var side := signf(to.x - ramp.x) if to.x != ramp.x else 1.0
	if aside > HALF_WIDTH:
		var out := maxf(step, absf(to.x - from.x))
		to.x = move_toward(to.x, ramp.x + side * (HALF_WIDTH + half), out)
	elif to.z < end:
		to.z = move_toward(to.z, end - half, maxf(step, absf(to.z - from.z)))
	elif absf(from.x - ramp.x) <= HALF_WIDTH and from.z >= end and from.y >= _slope_height(ramp, from.z) - 0.1:
		return to  # въезжает как положено
	elif from.z < end or absf(from.x - ramp.x) > HALF_WIDTH:
		return from
	else:
		to.x += side * step  # оказался внутри, например его втолкнули
	return to


func _slope_height(ramp: Vector3, z: float) -> float:
	return clampf(ramp.z - z, 0.0, LENGTH) * tan(deg_to_rad(angle))


func _nearest(point: Vector3) -> Vector3:
	var i := roundi((FIRST_Z - LENGTH * 0.5 - point.z) / STEP)
	return _places[clampi(i, 0, _places.size() - 1)]


func _rebuild() -> void:
	for child in get_children():
		child.queue_free()
	var wedge := PrismMesh.new()
	wedge.left_to_right = 1.0
	wedge.size = Vector3(LENGTH, LENGTH * tan(deg_to_rad(angle)), HALF_WIDTH * 2.0)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = COLOR
	wedge.material = paint
	for place in _places:
		var ramp := MeshInstance3D.new()
		ramp.mesh = wedge
		ramp.rotation.y = PI / 2.0  # поднимается вперёд, в сторону -Z
		ramp.position = place + Vector3(0.0, wedge.size.y * 0.5, -LENGTH * 0.5)
		add_child(ramp)
