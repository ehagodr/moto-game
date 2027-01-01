class_name RivalDriver
extends Node
## Водитель-компьютер: едет в стае рядом с игроком, меняет полосы, а когда
## заезд (race.gd) назначает его нападающим, подъезжает сбоку и бьёт.

const PACK: Array[float] = [6.0, -5.0, 11.0, 8.0] # на сколько метров впереди игрока едет в стае
const ATTACK_LEAD := 0.3      # в атаке едет почти вровень: иначе не достать
const CATCH_UP := 0.8         # как охотно догоняет или ждёт
const LANES: Array[float] = [-4.0, -1.5, 1.5, 4.0]
const SAFE_SIDE := 2.0        # полосу выбирает не ближе этого к игроку
const LANE_TIME_MIN := 2.5
const LANE_TIME_MAX := 5.0
const ATTACK_GAP := 1.8       # на таком расстоянии сбоку держится в атаке
const STRIKE_PAUSE_MIN := 0.9 # отдых между ударами, чтобы игрок успевал ответить
const STRIKE_PAUSE_MAX := 1.8

var target: Bike
var place_in_pack := 0
var attacking := false
var peaceful := false  # не бьёт, даже если игрок рядом

var _lane := 0.0
var _lane_timer := 0.0
var _strike_timer := STRIKE_PAUSE_MAX

@onready var bike: Bike = get_parent()


func _ready() -> void:
	process_priority = -1  # сначала команда водителя, потом движение
	_lane = bike.position.x
	_lane_timer = randf_range(LANE_TIME_MIN, LANE_TIME_MAX)


func _process(delta: float) -> void:
	_lane_timer -= delta
	if attacking:
		_approach()
	elif _lane_timer <= 0.0:
		_choose_lane()
	_drive()
	_steer_to_lane()
	_strike(delta)


func _choose_lane() -> void:
	_lane_timer = randf_range(LANE_TIME_MIN, LANE_TIME_MAX)
	var free := LANES.filter(func(x: float) -> bool: return absf(x - target.position.x) >= SAFE_SIDE)
	_lane = free.pick_random()


## Подъехать к игроку с той стороны, где уже едем, но не съезжать с дороги.
func _approach() -> void:
	var side := signf(bike.position.x - target.position.x)
	_lane = target.position.x + (side if side != 0.0 else 1.0) * ATTACK_GAP
	_lane = clampf(_lane, -Track.ROAD_HALF_WIDTH + 0.8, Track.ROAD_HALF_WIDTH - 0.8)


func _strike(delta: float) -> void:
	_strike_timer -= delta
	var place := target.position - bike.position
	var in_reach := absf(place.x) < bike.weapon.reach and absf(place.z) < Weapon.LENGTH_ALONG
	if not peaceful and in_reach and target.is_solid() and bike.is_level_with(target) and _strike_timer <= 0.0:
		_strike_timer = randf_range(STRIKE_PAUSE_MIN, STRIKE_PAUSE_MAX)
		bike.strike(1 if place.x < 0.0 else -1)


func _drive() -> void:
	# Вперёд — это -Z, поэтому «отстал» значит, что z больше.
	var lead := ATTACK_LEAD if attacking else PACK[place_in_pack % PACK.size()]
	var behind := bike.position.z - (target.position.z - lead)
	var wanted := maxf(-target.velocity().z + behind * CATCH_UP, 0.0)
	bike.gas = bike.speed < wanted
	bike.brake = bike.speed > wanted + 2.0 and bike.speed > 0.5


func _steer_to_lane() -> void:
	var off_lane := bike.position.x - _lane
	var turn_limit := 0.3 if Track.is_on_road(bike.position) else 0.7
	var wanted_angle := clampf(off_lane * 0.12, -turn_limit, turn_limit)
	bike.steer = clampf(angle_difference(bike.rotation.y, wanted_angle) * 4.0, -1.0, 1.0)
