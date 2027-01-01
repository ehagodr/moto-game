extends Control
## Прицел на экране. Бледный, пока стрелять нечем.

@export var bike: Bike
@export var race: Race

const RADIUS := 14.0
const TICK := 9.0
const OUTLINE := Color(0, 0, 0, 0.7)


func _process(_delta: float) -> void:
	# Обычную стрелку мыши прячем на время заезда.
	var riding := race.result == ""
	var wanted := Input.MOUSE_MODE_HIDDEN if riding else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != wanted:
		Input.mouse_mode = wanted
	visible = riding and bike.gun.manual
	modulate.a = 1.0 if bike.gun.ammo > 0 else 0.35
	position = bike.gun.crosshair
	queue_redraw()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _draw() -> void:
	var color := Color(1, 0.25, 0.2) if bike.gun.target != null else Color.WHITE
	for pass_color: Color in [OUTLINE, color]:
		var width := 5.0 if pass_color == OUTLINE else 2.0
		draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 32, pass_color, width, true)
		for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(way * (RADIUS - TICK * 0.5), way * (RADIUS + TICK), pass_color, width, true)
