extends Camera3D
## Камера едет позади объекта и плавно поворачивается вслед за ним.

@export var target: Node3D

const TURN_SMOOTHNESS := 5.0  # больше — камера быстрее догоняет поворот

@onready var _offset := position - target.position
@onready var _tilt := rotation.x


func _ready() -> void:
	process_priority = 2  # сначала езда и столкновения, потом камера


func _process(delta: float) -> void:
	var yaw := lerp_angle(rotation.y, target.rotation.y, 1.0 - exp(-TURN_SMOOTHNESS * delta))
	rotation = Vector3(_tilt, yaw, 0.0)
	position = target.position + _offset.rotated(Vector3.UP, yaw)
