extends Node
## Столкновения участников. Физика аркадная: кого ударили, тот отлетает
## сильнее, чем в жизни, а тот, кто ударил, почти не теряет хода.

const RADIUS := 0.6         # участник размера 1 — круг такого радиуса
const BOUNCE := 0.4         # упругость: 0 — слипаются, 1 — отскакивают как мяч
const VICTIM_BOOST := 2.0   # во сколько раз усиливаем толчок для того, кого ударили
const STUN_PER_SPEED := 0.1 # секунд потери управления за 1 м/с силы удара
const MAX_STUN := 0.7


func _ready() -> void:
	process_priority = 1  # после того, как все сдвинулись


func _process(_delta: float) -> void:
	var bikes: Array[Bike] = []
	for node in get_parent().get_children():
		if node is Bike and node.is_solid():
			bikes.append(node)
	for i in bikes.size():
		for j in range(i + 1, bikes.size()):
			_collide(bikes[i], bikes[j])


func _collide(a: Bike, b: Bike) -> void:
	if not a.is_level_with(b):
		return
	var between := b.position - a.position
	between.y = 0.0
	var distance := between.length()
	var touch := RADIUS * (a.size + b.size)
	if distance >= touch:
		return
	var direction := between / distance if distance > 0.001 else Vector3.RIGHT

	# Чем тяжелее участник, тем меньше его доля сдвига.
	var share_a := b.mass / (a.mass + b.mass)
	var share_b := 1.0 - share_a
	var overlap := touch - distance
	a.position -= direction * overlap * share_a
	b.position += direction * overlap * share_b

	# С какой скоростью каждый движется навстречу другому.
	var a_towards := a.velocity().dot(direction)
	var b_towards := -b.velocity().dot(direction)
	var impact := a_towards + b_towards
	if impact <= 0.0:
		return
	var a_attacks := a_towards >= b_towards
	var change := impact * (1.0 + BOUNCE)
	a.add_push(-direction * change * share_a * (1.0 if a_attacks else VICTIM_BOOST))
	b.add_push(direction * change * share_b * (VICTIM_BOOST if a_attacks else 1.0))

	var stun := minf(impact * STUN_PER_SPEED, MAX_STUN)
	if a_attacks:
		b.get_hit(a, stun)
	else:
		a.get_hit(b, stun)
