extends Camera3D
## Камера держится сзади и сверху и едет вместе с объектом.

@export var target: Node3D

@onready var _offset := position - target.position


func _process(_delta: float) -> void:
	position = target.position + _offset
