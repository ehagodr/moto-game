extends Label3D
## Число здоровья над кубиком, внутри которого лежит.

@onready var _bike: Bike = get_parent()


func _process(_delta: float) -> void:
	visible = not _bike.is_fallen()
	text = str(ceili(_bike.health))
