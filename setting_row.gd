extends Control

# One row of the settings page: a name and a hint, an ON/OFF switch at the right, and a volume slider underneath with its percentage.
# Mouse or touch: click the switch (or anywhere in the top part) to flip it, press or drag on the slider to set the volume.
# Keyboard (when it has the focus): Enter flips the switch, Left and Right change the volume by 5%.
# Signals: `toggled(on)`, `volume_changed(volume)` while it moves, `volume_released()` when you let go (the menu plays a test sound then),
# and `hovered` when the pointer arrives. Set `label`, `hint`, `on` and `volume` before adding it; `set_state()` changes them later.

signal toggled(on: bool)
signal volume_changed(volume: float)
signal volume_released
signal hovered

const Style = preload("res://menu_style.gd")
const SWITCH := Vector2(64.0, 32.0)
const SLIDER_Y := 78.0
const SLIDER_ROOM := 70.0                            # width kept at the right for the percentage
const STEP := 0.05

var label := ""
var hint := ""
var on := true
var volume := 1.0

var _slide := 1.0                                    # 0 (off) to 1 (on): the knob's place, eased
var _dragging := false
var _glow := 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(400.0, 100.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_slide = 1.0 if on else 0.0
	mouse_entered.connect(func() -> void: hovered.emit())

func set_state(new_on: bool, new_volume: float) -> void:
	on = new_on
	volume = new_volume

func _process(delta: float) -> void:
	_slide = move_toward(_slide, 1.0 if on else 0.0, delta * 8.0)
	var lit := is_hovered() or _dragging or (has_focus() and Style.using_keys)
	_glow = move_toward(_glow, 1.0 if lit else 0.0, delta * 6.0)
	queue_redraw()

func is_hovered() -> bool:
	return get_global_rect().has_point(get_global_mouse_position()) and not DisplayServer.is_touchscreen_available()

func _track() -> Rect2:
	return Rect2(0.0, SLIDER_Y - 5.0, size.x - SLIDER_ROOM, 10.0)

func _set_volume_from(x: float) -> void:
	var track := _track()
	volume = clampf((x - track.position.x) / track.size.x, 0.0, 1.0)
	volume_changed.emit(volume)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if event.position.y >= SLIDER_Y - 22.0:                 # the slider's strip: a generous target for a finger
				_dragging = true
				_set_volume_from(event.position.x)
			else:
				on = not on
				toggled.emit(on)
		elif _dragging:
			_dragging = false
			volume_released.emit()
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_set_volume_from(event.position.x)
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		on = not on
		toggled.emit(on)
		accept_event()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		volume = clampf(volume + (STEP if event.is_action_pressed("ui_right") else -STEP), 0.0, 1.0)
		volume_changed.emit(volume)
		volume_released.emit()
		accept_event()

func _draw() -> void:
	var title := Style.font(Style.PLAYFAIR, 600)
	var small := Style.font(Style.GARAMOND, 500)
	if has_focus() and Style.using_keys:
		draw_rect(Rect2(-14.0, -6.0, size.x + 28.0, size.y + 4.0), Color(Style.EMBER, 0.14 + 0.1 * sin(Time.get_ticks_msec() / 160.0)), true)
		draw_rect(Rect2(-14.0, -6.0, size.x + 28.0, size.y + 4.0), Color(Style.EMBER, 0.8), false, 1.5)
	elif _glow > 0.0:
		draw_rect(Rect2(-14.0, -6.0, size.x + 28.0, size.y + 4.0), Color(Style.RED, 0.08 * _glow), true)
	draw_string(title, Vector2(0.0, 28.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Style.TEXT)
	draw_string(small, Vector2(0.0, 50.0), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Style.DIM)
	# the switch
	var at := Vector2(size.x - SWITCH.x, 6.0)
	var pill := Style.plate(SWITCH, 13.0)
	for i in pill.size():
		pill[i] += at
	var tone := Style.RED.lerp(Color(0.32, 0.22, 0.22), 1.0 - _slide)
	draw_colored_polygon(pill, Color(tone, 0.30))
	draw_polyline(pill + PackedVector2Array([pill[0]]), Color(tone, 0.95), 2.0, true)
	var knob := at + Vector2(lerpf(19.0, SWITCH.x - 19.0, _slide), SWITCH.y / 2.0)
	draw_circle(knob, 11.0, Color(tone, 0.28))
	draw_circle(knob, 8.5, Style.TEXT.lerp(Color(0.5, 0.45, 0.45), 1.0 - _slide))
	var word := "ON" if on else "OFF"
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string(font, Vector2(at.x + 15.0 if on else at.x + SWITCH.x - 15.0 - width, at.y + SWITCH.y / 2.0 + 4.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(tone, 0.95))
	# the volume slider
	var track := _track()
	var live := 1.0 if on else 0.45                                                   # dimmer while the sound is switched off
	draw_rect(track, Color(0.0, 0.0, 0.0, 0.5), true)
	draw_rect(track, Color(Style.RED, 0.35 * live), false, 1.0)
	var filled := Rect2(track.position, Vector2(track.size.x * volume, track.size.y))
	draw_rect(filled, Color(Style.RED.lerp(Style.EMBER, volume), 0.9 * live), true)
	draw_rect(Rect2(filled.position, Vector2(filled.size.x, 3.0)), Color(1, 1, 1, 0.22 * live), true)                  # a light edge on top of the fill
	for i in range(1, 10):                                                           # ticks
		var tick_x := track.position.x + track.size.x * i / 10.0
		draw_line(Vector2(tick_x, track.position.y + track.size.y), Vector2(tick_x, track.position.y + track.size.y + 4.0), Color(Style.DIM, 0.4), 1.0)
	var knob_at := Vector2(track.position.x + track.size.x * volume, track.position.y + track.size.y / 2.0)
	draw_circle(knob_at, 12.0 + 3.0 * _glow, Color(Style.RED, 0.22 * live))
	draw_circle(knob_at, 8.5, Style.TEXT.darkened(0.1 if on else 0.4))
	draw_arc(knob_at, 8.5, 0.0, TAU, 20, Color(Style.RED, 0.9), 1.5, true)
	var percent := "%d%%" % roundi(volume * 100.0)
	draw_string(font, Vector2(size.x - SLIDER_ROOM + 18.0, SLIDER_Y + 5.0), percent, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Style.TEXT, live))
