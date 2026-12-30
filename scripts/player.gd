extends Node3D
## Объект, которым управляет игрок. Пока это кубик, потом станет мотоциклом.

const SPEED := 8.0        # метров в секунду
const FIELD_EDGE := 29.5  # дальше начинается край поля


func _process(delta: float) -> void:
	# ui_left и другие — встроенные в Godot названия стрелок на клавиатуре.
	var arrows := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	position += Vector3(arrows.x, 0.0, arrows.y) * SPEED * delta
	position.x = clampf(position.x, -FIELD_EDGE, FIELD_EDGE)
	position.z = clampf(position.z, -FIELD_EDGE, FIELD_EDGE)
