extends CanvasLayer
## Надписи на экране: состояние игрока, цель в начале и итог в конце.

@export var bike: Bike
@export var race: Race

const GOAL_TIME := 5.0  # сколько секунд видна цель заезда

@onready var _status: Label = $Status
@onready var _message: Label = $Message


func _process(_delta: float) -> void:
	_status.text = "Здоровье: %d\nЖизни: %d\nОружие: %s\nСкорость: %d км/ч\nСоперников: %d\nДорога: ещё %d м" % [
		ceili(bike.health), race.lives, "палка" if bike.weapon.carried else "нет", roundi(absf(bike.speed) * 3.6),
		race.rivals_left(), roundi(race.road_left())]
	if race.result != "":
		_message.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_message.text = "%s\nСвалено: %d из %d, сбито с дороги: %d\nВремя: %d:%02d\n\nEnter — ещё раз" % [
			race.result, bike.takedowns, Race.RIVALS.size(), bike.knock_offs,
			floori(race.time / 60.0), floori(race.time) % 60]
	elif race.time < GOAL_TIME:
		# Внизу, чтобы не закрывать соперников впереди.
		_message.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_message.text = "Свали всех, пока не кончилась дорога!\nПроедь по палке, чтобы взять её\nСтрелки — езда, A и D — удар влево и вправо"
	else:
		_message.text = ""
