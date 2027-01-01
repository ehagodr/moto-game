extends CanvasLayer
## Надписи на экране: состояние игрока, цель в начале и итог в конце.

@export var bike: Bike
@export var race: Race

const GOAL_TIME := 5.0  # сколько секунд видна цель заезда
const KEYS_HELP := "WASD — езда, Q и E — удар палкой, F — пинок\nМышь — прицел и выстрел, Esc — пауза"
const PAD_HELP := "Левый стик — езда и руль, X и B — удар палкой\nПравый стик — прицел, RT — выстрел, LT — пинок, Menu — пауза"

var _pad_hint := 0.0    # сколько ещё секунд видна подсказка про геймпад

@onready var _status: Label = $Status
@onready var _message: Label = $Message


func _ready() -> void:
	Input.joy_connection_changed.connect(_on_pad_changed)


func _process(delta: float) -> void:
	_pad_hint = maxf(_pad_hint - delta, 0.0)
	_status.text = "Здоровье: %d\nЖизни: %d\nОружие: %s\nСкорость: %d км/ч\nСоперников: %d\nДорога: ещё %d м" % [
		ceili(bike.health), race.lives, _weapons(), roundi(absf(bike.speed) * 3.6),
		race.rivals_left(), roundi(race.road_left())]
	if race.result != "":
		_message.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_message.text = "%s\nСвалено: %d из %d, сбито с дороги: %d\nВремя: %d:%02d\n\nEnter или A на геймпаде — ещё раз" % [
			race.result, bike.takedowns, Race.RIVALS.size(), bike.knock_offs,
			floori(race.time / 60.0), floori(race.time) % 60]
	elif race.time < GOAL_TIME:
		# Внизу, чтобы не закрывать соперников впереди.
		_message.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_message.text = "Свали всех, пока не кончилась дорога!\nПроедь по оружию, чтобы взять его\n" + (
				KEYS_HELP if Input.get_connected_joypads().is_empty() else PAD_HELP)
	elif _pad_hint > 0.0:
		_message.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_message.text = "Геймпад подключён\n" + PAD_HELP
	else:
		_message.text = ""


## Браузер замечает геймпад только после первого нажатия на нём.
func _on_pad_changed(_device: int, connected: bool) -> void:
	_pad_hint = GOAL_TIME if connected else 0.0


func _weapons() -> String:
	var list: PackedStringArray = []
	if bike.weapon.carried:
		list.append("палка")
	if bike.gun.ammo > 0:
		list.append("пистолет, патроны не кончаются" if bike.gun.endless
				else "пистолет, патронов %d" % bike.gun.ammo)
	return " + ".join(list) if not list.is_empty() else "нет"
