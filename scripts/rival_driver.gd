extends Node
## Водитель-компьютер: едет рядом с игроком, то меняет полосы, то идёт в атаку.

@export var target: Bike

const LEAD := 0.3         # едет почти вровень: иначе его не достать ударом сбоку
const CATCH_UP := 0.8     # как охотно догоняет или ждёт
const LANES: Array[float] = [-3.5, 0.0, 3.5]
const SAFE_SIDE := 2.5    # полосу выбирает не ближе этого к игроку
const LANE_TIME_MIN := 2.5
const LANE_TIME_MAX := 5.0
const ATTACK_CHANCE := 0.5    # как часто вместо смены полосы идёт в атаку
const ATTACK_GAP := 1.8       # на таком расстоянии сбоку держится в атаке
const STRIKE_PAUSE_MIN := 0.9 # отдых между ударами, чтобы игрок успевал ответить
const STRIKE_PAUSE_MAX := 1.8

var _lane := -3.5
var _lane_timer := LANE_TIME_MAX
var _attacking := false
var _strike_timer := STRIKE_PAUSE_MAX

@onready var _bike: Bike = get_parent()


func _ready() -> void:
	process_priority = -1  # сначала команда водителя, потом движение


func _process(delta: float) -> void:
	_lane_timer -= delta
	if _lane_timer <= 0.0:
		_attacking = randf() < ATTACK_CHANCE
		_choose_lane()
	if _attacking:
		_approach()
	_drive()
	_steer_to_lane()
	_strike(delta)


func _choose_lane() -> void:
	_lane_timer = randf_range(LANE_TIME_MIN, LANE_TIME_MAX)
	var free := LANES.filter(func(x: float) -> bool: return absf(x - target.position.x) >= SAFE_SIDE)
	_lane = free.pick_random()


## Подъехать к игроку с той стороны, где уже едем, но не съезжать с дороги.
func _approach() -> void:
	var side := signf(_bike.position.x - target.position.x)
	_lane = target.position.x + (side if side != 0.0 else 1.0) * ATTACK_GAP
	_lane = clampf(_lane, -Track.ROAD_HALF_WIDTH + 0.8, Track.ROAD_HALF_WIDTH - 0.8)


func _strike(delta: float) -> void:
	_strike_timer -= delta
	var place := target.position - _bike.position
	var in_reach := absf(place.x) < _bike.weapon.reach and absf(place.z) < Weapon.LENGTH_ALONG
	if in_reach and target.is_solid() and _strike_timer <= 0.0:
		_strike_timer = randf_range(STRIKE_PAUSE_MIN, STRIKE_PAUSE_MAX)
		_bike.strike(1 if place.x < 0.0 else -1)


func _drive() -> void:
	# Вперёд — это -Z, поэтому «отстал» значит, что z больше.
	var behind := _bike.position.z - (target.position.z - LEAD)
	var wanted := maxf(-target.velocity().z + behind * CATCH_UP, 0.0)
	_bike.gas = _bike.speed < wanted
	_bike.brake = _bike.speed > wanted + 2.0 and _bike.speed > 0.5


func _steer_to_lane() -> void:
	var off_lane := _bike.position.x - _lane
	var turn_limit := 0.3 if Track.is_on_road(_bike.position) else 0.7
	var wanted_angle := clampf(off_lane * 0.12, -turn_limit, turn_limit)
	_bike.steer = clampf(angle_difference(_bike.rotation.y, wanted_angle) * 4.0, -1.0, 1.0)
