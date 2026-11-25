extends RefCounted

# The player's sound choices (two switches and two volumes), kept on the device (user://settings.cfg) and applied at once. Static values: use as `Settings.music_on`
# after `const Settings = preload("res://settings.gd")`.
# Two audio buses are made here when the game starts: "Music" (the music track and the world ambience) and "Car" (the motor, thrusters,
# suction fans and the wheels on gravel). Switching one off mutes its bus. Every other sound (pickups, crashes, clicks) stays on.
# `setup()` is safe to call as often as you like; the menu and the game's sound node both call it, so either scene can run first.

const FILE := "user://settings.cfg"
const MUSIC_BUS := "Music"
const CAR_BUS := "Car"
const CAR_SOUNDS := ["engine_loop", "thruster_loop", "suction_loop", "wheel_rock_loop"]

static var music_on := true
static var car_on := true
static var music_volume := 1.0                       # 0 to 1, a share of the full level
static var car_volume := 1.0
static var _loaded := false

static func setup() -> void:
	if not _loaded:
		_loaded = true
		var config := ConfigFile.new()
		if config.load(FILE) == OK:
			music_on = bool(config.get_value("sound", "music", true))
			car_on = bool(config.get_value("sound", "car", true))
			music_volume = clampf(float(config.get_value("sound", "music_volume", 1.0)), 0.0, 1.0)
			car_volume = clampf(float(config.get_value("sound", "car_volume", 1.0)), 0.0, 1.0)
	apply()

static func set_music(on: bool) -> void:
	music_on = on
	apply()
	_save()

static func set_car(on: bool) -> void:
	car_on = on
	apply()
	_save()

static func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	apply()
	_save()

static func set_car_volume(value: float) -> void:
	car_volume = clampf(value, 0.0, 1.0)
	apply()
	_save()

# Both switches on, both volumes full.
static func reset() -> void:
	music_on = true
	car_on = true
	music_volume = 1.0
	car_volume = 1.0
	apply()
	_save()

# Which bus a named sound plays on (the name is the sound's file name without the extension).
static func bus_for(sound: String) -> StringName:
	if sound == "bg_roadster" or sound.begins_with("ambience"):
		return MUSIC_BUS
	if sound in CAR_SOUNDS:
		return CAR_BUS
	return &"Master"

static func apply() -> void:
	AudioServer.set_bus_mute(_bus(MUSIC_BUS), not music_on)
	AudioServer.set_bus_mute(_bus(CAR_BUS), not car_on)
	AudioServer.set_bus_volume_db(_bus(MUSIC_BUS), linear_to_db(maxf(music_volume, 0.0001)))
	AudioServer.set_bus_volume_db(_bus(CAR_BUS), linear_to_db(maxf(car_volume, 0.0001)))

# The index of a bus, made (sending to Master) if it does not exist yet.
static func _bus(bus_name: String) -> int:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, &"Master")
	return index

static func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("sound", "music", music_on)
	config.set_value("sound", "car", car_on)
	config.set_value("sound", "music_volume", music_volume)
	config.set_value("sound", "car_volume", car_volume)
	config.save(FILE)
