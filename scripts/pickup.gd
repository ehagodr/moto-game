class_name Pickup
extends Node3D
## Оружие, которое висит над дорогой и крутится. Игрок проезжает и подбирает.

const RADIUS := 1.6      # насколько близко надо проехать
const SPIN := 2.5        # скорость вращения, радиан в секунду
const BOB := 0.15        # насколько покачивается вверх и вниз, метров

var taker: Bike          # кто может подобрать

var _time := 0.0

@onready var _spinner: Node3D = $Spinner
@onready var _height := _spinner.position.y


func _process(delta: float) -> void:
	_time += delta
	_spinner.rotation.y += SPIN * delta
	_spinner.position.y = _height + sin(_time * 3.0) * BOB
	# С таким же оружием в руках проезжаем мимо: пусть висит.
	if taker.is_fallen() or taker.weapon.carried:
		return
	var away := taker.position - position
	if absf(away.x) < RADIUS and absf(away.z) < RADIUS:
		taker.weapon.carried = true
		queue_free()
