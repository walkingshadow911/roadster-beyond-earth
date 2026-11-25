extends Node

# All the game's sound. It only watches the car, the worlds and the chapter, and never changes them; other scripts reach it only with
# `get_tree().call_group("sounds", "bridge_collapse")` style calls for events that have no owner to watch (see the functions at the end).
# Looping sounds run all the time and have their volume eased up and down (a loop that is silent is stopped); one-shots use a small pool.
#   engine: a steady electric whine whose pitch follows how fast the rear wheel turns, and whose volume follows it too
#   thrusters, suction fans: loops while any thruster fires / any fan pulls
#   wheels: gravel rolling, louder and higher with speed, only on the ground
#   boulders: a rumble that grows as the nearest boulder gets closer
#   ambience: by world (EARTH has its own; the other worlds use the Adrian one for now)
#   music: one track, `bg_roadster` (an mp3, looping), plays all the time in every world and chapter, and steps back while the car flies into the portal
#   one-shots: pickups, boost pad, landing (by how hard), crash (+ glass on a roof landing), bridge slabs, portal, title cards
# Volumes are in `db` (decibels, 0 is as loud as the file; -6 is half as loud), so they can be tuned in the Inspector.

const Settings = preload("res://settings.gd")         # the music and car-sound switches (the menu sets them)
const FOLDER := "res://assets/audio/%s.wav"          # every sound is a wav, except the music (an mp3, see MUSIC_FILE)
const MUSIC := "bg_roadster"
const MUSIC_FILE := "res://assets/audio/bg_roadster.mp3"
const LOOPS := ["engine_loop", "thruster_loop", "suction_loop", "wheel_rock_loop", "boulder_rumble_loop",
		"ambience_earth_loop", "ambience_adrian_loop", "bg_roadster"]
const SHOTS := ["boost", "landing", "pickup_battery", "pickup_nitrogen", "crash", "glass_break", "bridge_collapse", "portal_swell", "title_card", "ui_click", "type_key_1", "type_key_2", "type_key_3", "type_key_4"]
const POOL := 8
const LANDING_MIN := 250.0                          # px/s of downward speed below which a landing makes no sound
const BOULDER_RANGE := 900.0                        # px: a boulder further than this is silent

@export var car_path: NodePath = ^"../Car"
@export var worlds_path: NodePath = ^"../Worlds"
@export var db := {
	"engine_loop": -9.0, "thruster_loop": -8.0, "suction_loop": -12.0, "wheel_rock_loop": -14.0, "boulder_rumble_loop": -6.0,
	"ambience_earth_loop": -14.0, "ambience_adrian_loop": -14.0, "bg_roadster": -17.0,
	"boost": -4.0, "landing": -4.0, "pickup_battery": -6.0, "pickup_nitrogen": -6.0, "crash": -2.0, "glass_break": -6.0,
	"bridge_collapse": -4.0, "portal_swell": -2.0, "title_card": -8.0, "ui_click": -8.0, "type_key_1": -14.0, "type_key_2": -14.0, "type_key_3": -14.0, "type_key_4": -14.0,
}

@onready var car: Node2D = get_node_or_null(car_path)
@onready var worlds: Node = get_node_or_null(worlds_path)

var _loops := {}                                    # name -> {"player": AudioStreamPlayer, "level": 0..1 (eased), "target": 0..1}
var _pool: Array[AudioStreamPlayer] = []
var _thrusters: Array[Node] = []
var _was_in_air := false
var _fall_speed := 0.0                              # the fastest downward speed in this stretch of air
var _was_boosting := false
var _was_crashed := false
var _bridge_cooldown := 0.0

func _ready() -> void:
	add_to_group("sounds")
	Settings.setup()                                 # makes the Music and Car buses if the menu has not
	for name: String in LOOPS:
		var player := _make_player(name)
		_loops[name] = {"player": player, "level": 0.0, "target": 0.0}
	for i in POOL:
		_pool.append(_make_player(""))
	if car != null:
		car.collected.connect(func(kind: StringName) -> void: play("pickup_nitrogen" if kind == &"nitrogen" else "pickup_battery"))
		for node_name in ["BackThruster", "FrontThruster"]:
			var thruster: Node = car.body.get_node_or_null(node_name)
			if thruster != null:
				_thrusters.append(thruster)

func _make_player(name: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	if name != "":
		player.stream = load(MUSIC_FILE if name == MUSIC else FOLDER % name)
		player.bus = Settings.bus_for(name)
	add_child(player)
	return player

func _process(delta: float) -> void:
	_bridge_cooldown = maxf(_bridge_cooldown - delta, 0.0)
	if car == null:
		return
	var alive: bool = not car.controls_dead()
	var speed: float = car.body.linear_velocity.length()
	var grounded: bool = not car.in_air

	# the motor: steady whine, pitch and volume follow the rear wheel
	var wheel := clampf(absf(car.rear_wheel.angular_velocity) / 35.0, 0.0, 1.0)
	_aim("engine_loop", (0.3 + 0.7 * wheel) if alive else 0.0, 0.7 + 0.8 * wheel)
	var firing := false
	for thruster in _thrusters:
		firing = firing or thruster.firing
	_aim("thruster_loop", 1.0 if firing else 0.0, 1.0)
	var pulling := false
	for fan in get_tree().get_nodes_in_group("fans"):
		pulling = pulling or fan.active
	_aim("suction_loop", 1.0 if pulling else 0.0, 1.0)
	_aim("wheel_rock_loop", clampf(speed / 600.0, 0.0, 1.0) if grounded and alive else 0.0, 0.8 + clampf(speed / 1200.0, 0.0, 0.6))
	_aim("boulder_rumble_loop", _boulder_level(), 1.0)

	# ambience by world, and the one music track all the time
	var world: String = worlds.world_name if worlds != null else "EARTH"
	var earth := world == "EARTH"
	var ducked := 0.25 if car.finished else 1.0     # music steps back while the car flies into the portal
	_aim("ambience_earth_loop", 1.0 if earth else 0.0, 1.0)
	_aim("ambience_adrian_loop", 1.0 if world == "ADRIAN" else 0.0, 1.0)
	_aim(MUSIC, ducked, 1.0)
	_ease_loops(delta)

	# one-shots from changes in the car
	if car.in_air:
		_fall_speed = maxf(_fall_speed, car.body.linear_velocity.y)
	elif _was_in_air and _fall_speed > LANDING_MIN:
		play("landing", lerpf(-8.0, 0.0, clampf((_fall_speed - LANDING_MIN) / 700.0, 0.0, 1.0)))
	if not car.in_air:
		_fall_speed = 0.0
	_was_in_air = car.in_air
	var boosting: bool = car.state == car.State.BOOST
	if boosting and not _was_boosting:
		play("boost")
	_was_boosting = boosting
	if car.crashed and not _was_crashed:
		if car.crash_reason == "CRASHED":
			play("crash")
			play("glass_break", 0.0, 1.0, 0.12)
		elif car.crash_reason == "FELL":
			play("crash", -8.0, 0.7)
	_was_crashed = car.crashed

# Where a loop should be (0 to 1) and its pitch. The level is eased in _ease_loops.
func _aim(name: String, level: float, pitch: float) -> void:
	var loop: Dictionary = _loops[name]
	loop["target"] = level
	(loop["player"] as AudioStreamPlayer).pitch_scale = clampf(pitch, 0.5, 2.0)

# Music and ambience fade slowly; the effects respond quickly.
func _ease_loops(delta: float) -> void:
	for name: String in _loops:
		var loop: Dictionary = _loops[name]
		var player: AudioStreamPlayer = loop["player"]
		var slow := name == MUSIC or name.begins_with("ambience")
		loop["level"] = move_toward(loop["level"], loop["target"], delta / (2.0 if slow else 0.15))
		if loop["level"] <= 0.001:
			if player.playing:
				player.stop()
		else:
			player.volume_db = float(db[name]) + linear_to_db(loop["level"])
			if not player.playing:
				player.play()

# 0 to 1: how loud the rolling boulders are, from the nearest one.
func _boulder_level() -> float:
	var nearest := INF
	for rock in get_tree().get_nodes_in_group("boulders"):
		nearest = minf(nearest, rock.global_position.distance_to(car.body.global_position))
	if nearest == INF:
		return 0.0
	return pow(clampf(1.0 - nearest / BOULDER_RANGE, 0.0, 1.0), 1.5)

# Plays a one-shot from the pool. `extra_db` and `pitch` adjust it, `delay` waits first.
func play(name: String, extra_db := 0.0, pitch := 1.0, delay := 0.0) -> void:
	if delay > 0.0:
		get_tree().create_timer(delay).timeout.connect(play.bind(name, extra_db, pitch))
		return
	var chosen: AudioStreamPlayer = null
	for player in _pool:
		if not player.playing:
			chosen = player
			break
	if chosen == null:
		chosen = _pool[0]                           # all busy: cut the oldest-started one
	chosen.stream = load(FOLDER % name)
	chosen.volume_db = float(db[name]) + extra_db
	chosen.pitch_scale = pitch
	chosen.play()

# Called by other scripts through the group "sounds": events that nothing here can watch.
func bridge_collapse() -> void:                      # a bridge slab lets go (fifteen of them in a row, so only one sound per moment)
	if _bridge_cooldown <= 0.0:
		_bridge_cooldown = 0.9
		play("bridge_collapse", 0.0, randf_range(0.92, 1.08))

func portal_swell() -> void:                         # the car flies into the portal
	play("portal_swell")

func title_card() -> void:                           # a title card starts to appear
	play("title_card")

func type_tick() -> void:                            # a letter of a title card appears
	play("type_key_%d" % (randi() % 4 + 1), 0.0, randf_range(0.95, 1.08))   # one of four keys, a little different each time
