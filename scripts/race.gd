class_name Race
extends Node
## Заезд на уничтожение: расставляет соперников, решает, кто из них атакует,
## следит за жизнями, победой и поражением.

# Соперники. Здесь их можно менять, добавлять и убирать.
const RIVALS: Array[Dictionary] = [
	{color = Color(0.1, 0.3, 0.9), size = 1.0, health = 100.0, mass = 200.0, damage = 10.0, speed = 32.0},
	{color = Color(0.95, 0.75, 0.1), size = 0.8, health = 50.0, mass = 110.0, damage = 7.0, speed = 35.0},
	{color = Color(0.1, 0.6, 0.7), size = 1.0, health = 100.0, mass = 200.0, damage = 10.0, speed = 32.0},
	{color = Color(0.45, 0.15, 0.6), size = 1.3, health = 150.0, mass = 420.0, damage = 20.0, speed = 30.0},
]
const LIVES := 3
const ATTACK_TIME_MIN := 3.0  # как часто меняются нападающие
const ATTACK_TIME_MAX := 5.0
const ATTACK_CHANCE := 0.7    # шанс, что с каждой стороны кто-то нападёт

# Оружие на дороге: первой прямо перед игроком висит палка, потом пистолет,
# и дальше они чередуются то слева, то справа.
const PICKUP_FIRST_Z := -45.0
const PICKUP_STEP := 150.0
const PICKUP_LANES: Array[float] = [3.0, -3.0, 0.0, 4.0, -4.0]

@export var player: Bike

var lives := LIVES
var time := 0.0
var result := ""  # пусто, пока заезд идёт

# Для режима тестировщика (tester.gd).
var with_rivals := true:
	set(value):
		if value != with_rivals:
			with_rivals = value
			_drivers.map(_bring_back if value else _take_away)
var attacks := true:
	set(value):
		attacks = value
		for driver in _drivers:
			driver.peaceful = not value
			driver.attacking = driver.attacking and value

var _drivers: Array[RivalDriver] = []
var _attack_timer := 2.0


func _ready() -> void:
	player.fell.connect(_on_player_fell)
	for i in RIVALS.size():
		_add_rival(i)
	_add_pickups()


func _process(delta: float) -> void:
	if result != "":
		# Только Enter: пробелом стреляют, и он мог бы случайно начать заново.
		if (Input.is_physical_key_pressed(KEY_ENTER) or Input.is_physical_key_pressed(KEY_KP_ENTER)
				or Gamepad.pressed(JOY_BUTTON_A)):
			get_tree().reload_current_scene()
		return
	time += delta
	_attack_timer -= delta
	if attacks and _attack_timer <= 0.0:
		_choose_attackers()
	if with_rivals and rivals_left() == 0:
		result = "Победа!"
	elif road_left() <= 0.0:
		result = "Дорога кончилась"


func rivals_left() -> int:
	return _riding().size()


func road_left() -> float:
	return maxf(player.position.z - Track.END_Z - 5.0, 0.0)


func _add_rival(i: int) -> void:
	var kind := RIVALS[i]
	var rival: Bike = preload("res://scenes/rival.tscn").instantiate()
	rival.color = kind.color
	rival.size = kind.size
	rival.max_health = kind.health
	rival.mass = kind.mass
	rival.max_speed = kind.speed
	rival.position = Vector3(-3.5 + 2.4 * i, 0.0, -10.0 - 4.0 * (i % 2))
	var driver: RivalDriver = rival.get_node("Driver")
	driver.target = player
	driver.place_in_pack = i
	_drivers.append(driver)
	# Соперников создаём после того, как готова вся сцена.
	get_parent().add_child.call_deferred(rival)
	rival.ready.connect(func() -> void: rival.weapon.damage = kind.damage)


func _add_pickups() -> void:
	var i := 0
	var z := PICKUP_FIRST_Z
	while z > Track.END_Z + PICKUP_STEP:
		var pickup: Pickup = preload("res://scenes/pickup.tscn").instantiate()
		pickup.taker = player
		pickup.kind = Pickup.Kind.STICK if i % 2 == 0 else Pickup.Kind.GUN
		pickup.position = Vector3(PICKUP_LANES[i % PICKUP_LANES.size()], 0.0, z)
		get_parent().add_child.call_deferred(pickup)
		i += 1
		z -= PICKUP_STEP


func _riding() -> Array[RivalDriver]:
	return _drivers.filter(func(d: RivalDriver) -> bool: return not d.bike.is_fallen() and not d.bike.absent)


## Нападает не больше одного с каждой стороны, иначе от них не отбиться.
func _choose_attackers() -> void:
	_attack_timer = randf_range(ATTACK_TIME_MIN, ATTACK_TIME_MAX)
	var riding := _riding()
	for driver in riding:
		driver.attacking = false
	var anyone := false
	for side: float in [-1.0, 1.0]:
		var here := riding.filter(func(d: RivalDriver) -> bool:
			return (d.bike.position.x - player.position.x) * side > 0.0)
		if not here.is_empty() and randf() < ATTACK_CHANCE:
			here.pick_random().attacking = true
			anyone = true
	if not anyone and not riding.is_empty():
		riding.pick_random().attacking = true


func _take_away(driver: RivalDriver) -> void:
	driver.bike.absent = true


## Соперники появляются снова рядом с игроком, где бы он ни был.
func _bring_back(driver: RivalDriver) -> void:
	var rival := driver.bike
	rival.absent = false
	if rival.is_fallen():
		return
	rival.position = player.position + Vector3(0.0, 0.0, -10.0 - 4.0 * driver.place_in_pack)
	rival.position.x = -3.5 + 2.4 * driver.place_in_pack
	rival.position = Track.keep_inside(rival.position)
	rival.rotation = Vector3.ZERO
	rival.push = Vector3.ZERO
	rival.speed = maxf(player.speed, 0.0)


func _on_player_fell() -> void:
	if result != "":
		return
	lives -= 1
	if lives <= 0:
		player.returns = false
		result = "Поражение"
