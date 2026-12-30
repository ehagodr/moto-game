extends Label
## Надпись на экране: здоровье, скорость и счёт игрока.

@export var bike: Bike


func _process(_delta: float) -> void:
	text = "Здоровье: %d\nСкорость: %d км/ч\nСбито с дороги: %d\nСвалено ударом: %d" % [
		ceili(bike.health), roundi(absf(bike.speed) * 3.6), bike.knock_offs, bike.takedowns]
