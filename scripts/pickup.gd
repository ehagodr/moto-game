class_name Pickup
extends Node3D
## Оружие, которое висит над дорогой и крутится. Игрок проезжает и подбирает.

enum Kind {STICK, GUN}

const AMMO := 8          # патронов в одном пистолете
const RADIUS := 1.6      # насколько близко надо проехать
const SPIN := 2.5        # скорость вращения, радиан в секунду
const BOB := 0.15        # насколько покачивается вверх и вниз, метров

var kind := Kind.STICK
var taker: Bike          # кто может подобрать

var _time := 0.0

@onready var _spinner: Node3D = $Spinner
@onready var _height := _spinner.position.y


func _ready() -> void:
	$Spinner/Stick.visible = kind == Kind.STICK
	$Spinner/Gun.visible = kind == Kind.GUN


func _process(delta: float) -> void:
	_time += delta
	_spinner.rotation.y += SPIN * delta
	_spinner.position.y = _height + sin(_time * 3.0) * BOB
	# Со второй палкой делать нечего: пусть висит. Пистолет добавляет патроны.
	if taker.is_fallen() or (kind == Kind.STICK and taker.weapon.carried):
		return
	var away := taker.position - position
	if absf(away.x) < RADIUS and absf(away.z) < RADIUS and away.y < RADIUS:
		if kind == Kind.STICK:
			taker.weapon.carried = true
		else:
			taker.gun.ammo += AMMO
		queue_free()
