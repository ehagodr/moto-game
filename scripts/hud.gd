extends CanvasLayer
## Надписи на экране: состояние игрока, цель в начале и итог в конце.

@export var bike: Bike
@export var race: Race

const GOAL_TIME := 5.0  # сколько секунд видна цель заезда

@onready var _status: Label = $Status
@onready var _message: Label = $Message


func _process(_delta: float) -> void:
	_status.text = "Здоровье: %d\nЖизни: %d\nОружие: %s\nСкорость: %d км/ч\nСоперников: %d\nДорога: ещё %d м" % [
		ceili(bike.health), race.lives, _weapons(), roundi(absf(bike.speed) * 3.6),
		race.rivals_left(), roundi(race.road_left())]
	if race.result != "":
		_message.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_message.text = "%s\nСвалено: %d из %d, сбито с дороги: %d\nВремя: %d:%02d\n\nEnter — ещё раз" % [
			race.result, bike.takedowns, Race.RIVALS.size(), bike.knock_offs,
			floori(race.time / 60.0), floori(race.time) % 60]
	elif race.time < GOAL_TIME:
		# Внизу, чтобы не закрывать соперников впереди.
		_message.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_message.text = "Свали всех, пока не кончилась дорога!\nПроедь по оружию, чтобы взять его\nWASD — езда, Q и E — удар палкой, мышь — прицел и выстрел"
	else:
		_message.text = ""


func _weapons() -> String:
	var list: PackedStringArray = []
	if bike.weapon.carried:
		list.append("палка")
	if bike.gun.ammo > 0:
		list.append("пистолет, патронов %d" % bike.gun.ammo)
	return " + ".join(list) if not list.is_empty() else "нет"
