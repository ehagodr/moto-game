extends Label
## Надпись на экране: здоровье и скорость игрока.

@export var bike: Bike


func _process(_delta: float) -> void:
	text = "Здоровье: %d\nСкорость: %d км/ч" % [ceili(bike.health), roundi(absf(bike.speed) * 3.6)]
