class_name Track
extends MeshInstance3D
## Прямая дорога по траве. Идёт от START_Z вперёд, в сторону -Z, до END_Z.

const ROAD_HALF_WIDTH := 6.0  # дорога шириной 12 метров
const GRASS_HALF_WIDTH := 60.0
const START_Z := 60.0
const END_Z := -3000.0
const BARRIER_GAP := 1.5      # на таком расстоянии от края останавливаемся


func _ready() -> void:
	var ground := PlaneMesh.new()
	ground.size = Vector2(GRASS_HALF_WIDTH * 2.0, START_Z - END_Z)
	mesh = ground
	position.z = (START_Z + END_Z) * 0.5
	material_override.set_shader_parameter("road_half_width", ROAD_HALF_WIDTH)
	for z: float in [START_Z, END_Z]:
		_add_barrier(z)


static func is_on_road(point: Vector3) -> bool:
	return absf(point.x) <= ROAD_HALF_WIDTH


## Возвращает ближайшую точку, где ещё можно ехать.
static func keep_inside(point: Vector3) -> Vector3:
	var side := GRASS_HALF_WIDTH - BARRIER_GAP
	return Vector3(clampf(point.x, -side, side), point.y,
			clampf(point.z, END_Z + BARRIER_GAP, START_Z - BARRIER_GAP))


## Красная стенка поперёк: здесь дорога кончается.
func _add_barrier(z: float) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(GRASS_HALF_WIDTH * 2.0, 1.5, 0.5)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.75, 0.15, 0.1)
	box.material = paint
	var barrier := MeshInstance3D.new()
	barrier.mesh = box
	barrier.position = Vector3(0.0, 0.75, z - position.z)
	add_child(barrier)
