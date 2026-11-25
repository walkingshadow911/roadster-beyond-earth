extends Control

# The first screen. Four pages in one scene, one shown at a time:
#   main      three buttons: PLAY, GARAGE, SETTINGS
#   worlds    (PLAY) a card for each world, a panel about the picked one, and START
#   garage    the cars you have (one for now)
#   settings  music and car sounds: a switch and a volume for each, and RESET (saved on the device, see settings.gd)
# The picture behind it is assets/first_page.png (drawn to cover the screen, whatever its shape). It drifts a little from page to page and
# with the pointer, and darkens on the pages that are not the main one. Pages slide and fade into each other.
# Mouse, touch and keyboard all work: the arrow keys move between things and Enter chooses (a bright frame shows the chosen item once
# you use the keys). Escape and the BACK button (top left) go back to the main page.
# START puts the car at the start of the chosen world (Earth begins with the story's intro; any other world begins with its own title card,
# as after the portal) and loads the game scene.

const Progress = preload("res://progress.gd")
const Settings = preload("res://settings.gd")
const Worlds = preload("res://worlds.gd")
const Style = preload("res://menu_style.gd")
const CardFrame = preload("res://card_frame.gd")
const MenuButtonScript = preload("res://menu_button.gd")
const WorldCard = preload("res://world_card.gd")
const WorldDetails = preload("res://world_details.gd")
const SettingRow = preload("res://setting_row.gd")
const GARAGE_CAR := preload("res://assets/garage_car.png")
const BACKGROUND := preload("res://assets/first_page.png")
const GAME_SCENE := "res://node_2d.tscn"
const MUSIC_FILE := "res://assets/audio/bg_roadster.mp3"
const START_OFFSET := 300.0                          # the car begins this far into a world (like the game's own start)
const MUSIC_DB := -12.0
const CLICK_DB := -8.0
const HOVER_DB := -26.0
const SLIDE := 40.0                                  # px a page slides when it comes or goes
const DRIFT := {"main": Vector2.ZERO, "worlds": Vector2(-16.0, 0.0), "garage": Vector2(16.0, 0.0), "settings": Vector2(0.0, 12.0)}   # where the picture sits for each page
const DIM := {"main": 0.0, "worlds": 0.80, "garage": 0.80, "settings": 0.80}                  # how dark it is for each page
const ZOOM := 1.07                                   # the picture is drawn a little bigger than the screen, so it can drift

var _pages := {}                                     # name -> the page's Control
var _page := ""
var _selected := 0                                   # the picked world on the worlds page
var _cards: Array[Control] = []
var _details: Control
var _start_button: Button
var _play_button: Button
var _music_row: Control
var _car_row: Control
var _back: Control
var _backdrop: Control
var _click: AudioStreamPlayer
var _hover: AudioStreamPlayer
var _test: AudioStreamPlayer
var _tween: Tween
var _drift := Vector2.ZERO                           # where the picture is now (it eases toward the page's place)
var _dim := 0.0
var _starting := false

func _ready() -> void:
	Settings.setup()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop = Control.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.draw.connect(_draw_backdrop)
	add_child(_backdrop)
	_click = _player("res://assets/audio/ui_click.wav", CLICK_DB, 1.0, "Master")
	_hover = _player("res://assets/audio/ui_click.wav", HOVER_DB, 1.5, "Master")
	_test = _player("res://assets/audio/engine_loop.wav", -8.0, 1.0, Settings.CAR_BUS)
	var music := _player(MUSIC_FILE, MUSIC_DB, 1.0, Settings.MUSIC_BUS)          # the game's music, so the Music switch and volume can be heard working
	if music.stream is AudioStreamMP3:
		music.stream.loop = true
	music.play()
	_pages["main"] = _make_main()
	_pages["worlds"] = _make_worlds()
	_pages["garage"] = _make_garage()
	_pages["settings"] = _make_settings()
	for page: Control in _pages.values():
		page.visible = false
		add_child(page)
	_back = _make_button("BACK", "back", false, 19, Vector2(184.0, 54.0))
	_back.position = Vector2(20.0, 16.0)
	_back.pressed.connect(func() -> void: _show("main"))
	_back.visible = false
	add_child(_back)
	_show("main")

func _player(path: String, db: float, pitch: float, bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	player.volume_db = db
	player.pitch_scale = pitch
	player.bus = bus
	add_child(player)
	return player

# The keyboard or the pointer: which one the player is using decides whether the chosen item gets its bright frame.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_TAB]:
			Style.using_keys = true
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		Style.using_keys = true
	elif event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed) or event is InputEventScreenTouch:
		Style.using_keys = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and _page != "main":
		_show("main")
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	var want: Vector2 = DRIFT.get(_page, Vector2.ZERO)
	if not DisplayServer.is_touchscreen_available():                               # a little parallax with the pointer
		var screen := get_viewport_rect().size
		want -= (get_global_mouse_position() / screen - Vector2(0.5, 0.5)) * 14.0
	_drift = _drift.lerp(want, 1.0 - exp(-3.0 * delta))
	_dim = lerpf(_dim, float(DIM.get(_page, 0.0)), 1.0 - exp(-4.0 * delta))
	_backdrop.queue_redraw()

# --- pages ---

# Shows a page: the old one slides out and fades, the new one slides in and fades in, and the first thing on it is chosen.
func _show(page: String) -> void:
	if page == _page:
		return
	var old: Control = _pages.get(_page)
	var old_name := _page
	_page = page
	if _tween != null:
		_tween.kill()
	var incoming: Control = _pages[page]
	for key: String in _pages:
		if _pages[key] != old and _pages[key] != incoming:
			(_pages[key] as Control).visible = false
	incoming.visible = true
	incoming.modulate.a = 0.0 if old != null else 1.0
	incoming.position.x = SLIDE if old != null else 0.0
	_tween = create_tween().set_parallel(true)
	if old != null:
		_tween.tween_property(old, "modulate:a", 0.0, 0.12)
		_tween.tween_property(old, "position:x", -SLIDE, 0.12)
	var delay := 0.1 if old != null else 0.0
	_tween.tween_property(incoming, "modulate:a", 1.0, 0.2).set_delay(delay)
	_tween.tween_property(incoming, "position:x", 0.0, 0.26).set_delay(delay).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	var showing_back := page != "main"
	_back.visible = true
	_tween.tween_property(_back, "modulate:a", 1.0 if showing_back else 0.0, 0.2)
	_tween.chain().tween_callback(func() -> void:
		if old != null and _page != old_name:
			old.visible = false
			old.position.x = 0.0
			old.modulate.a = 1.0
		_back.visible = _page != "main")
	_focus_page.call_deferred()

# Chooses the first thing on the current page, so the keyboard has somewhere to start.
func _focus_page() -> void:
	match _page:
		"main":
			_play_button.grab_focus()
		"worlds":
			_cards[_selected].grab_focus()
		"garage":
			_back.grab_focus()
		"settings":
			_music_row.grab_focus()

# A page: a full-screen Control with a CenterContainer in it, which holds the page's things in the middle of the screen.
func _make_page() -> Array:
	var page := Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(centre)
	return [page, centre]

func _make_main() -> Control:
	var made := _make_page()
	var page: Control = made[0]
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_play_button = _make_button("PLAY", "play", true, 32, Vector2(350.0, 74.0))
	_play_button.pressed.connect(func() -> void: _show("worlds"))
	var garage := _make_button("GARAGE", "car", false, 22, Vector2(290.0, 60.0))
	garage.pressed.connect(func() -> void: _show("garage"))
	var settings := _make_button("SETTINGS", "gear", false, 22, Vector2(290.0, 60.0))
	settings.pressed.connect(func() -> void: _show("settings"))
	for button in [_play_button, garage, settings]:
		var row := CenterContainer.new()                 # keeps each button at its own width, in the middle
		row.add_child(button)
		box.add_child(row)
	(made[1] as Control).add_child(box)
	return page

func _make_worlds() -> Control:
	var made := _make_page()
	var page: Control = made[0]
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	box.add_child(_heading("CHOOSE A WORLD"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in Worlds.WORLDS.size():
		var card: Control = WorldCard.new()
		card.index = i
		card.world = Worlds.WORLDS[i]
		card.picked.connect(_pick_world)
		card.hovered.connect(_tick)
		card.activated.connect(func(_index: int) -> void: _start_button.grab_focus())
		card.selected = i == _selected
		_cards.append(card)
		row.add_child(card)
	box.add_child(row)
	_details = WorldDetails.new()
	_details.world = Worlds.WORLDS[_selected]
	box.add_child(_details)
	_start_button = _make_button("START", "play", true, 26, Vector2(380.0, 66.0))
	_start_button.pressed.connect(_start)
	var start_row := CenterContainer.new()
	start_row.add_child(_start_button)
	box.add_child(start_row)
	_update_start_label()
	(made[1] as Control).add_child(box)
	return page

func _make_garage() -> Control:
	var made := _make_page()
	var page: Control = made[0]
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	box.add_child(_heading("GARAGE"))
	var card := Control.new()
	card.custom_minimum_size = Vector2(540.0, 350.0)
	card.draw.connect(func() -> void:
		CardFrame.draw_frame(card, card.size)
		var fit := minf(480.0 / GARAGE_CAR.get_width(), 168.0 / GARAGE_CAR.get_height())              # the car, as big as fits the top of the card
		var shown := Vector2(GARAGE_CAR.get_width(), GARAGE_CAR.get_height()) * fit
		var at := Vector2((card.size.x - shown.x) / 2.0, 22.0)
		card.draw_set_transform(Vector2(card.size.x / 2.0, at.y + shown.y - 20.0), 0.0, Vector2(1.0, 0.08))       # a pool of light and a shadow under it
		card.draw_circle(Vector2.ZERO, 230.0, Color(Style.RED, 0.16))
		card.draw_circle(Vector2.ZERO, 170.0, Color(0.0, 0.0, 0.0, 0.5))
		card.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		card.draw_texture_rect(GARAGE_CAR, Rect2(at, shown), false)
		CardFrame.draw_divider(card, 246.0, 50.0, card.size.x - 50.0)
		var pill := Style.plate(Vector2(112.0, 24.0), 9.0)
		for i in pill.size():
			pill[i] += Vector2(card.size.x / 2.0 - 56.0, 306.0)
		card.draw_colored_polygon(pill, Color(Style.RED, 0.25))
		card.draw_polyline(pill + PackedVector2Array([pill[0]]), Color(Style.RED, 0.9), 1.5, true)
		card.draw_string(ThemeDB.fallback_font, Vector2(card.size.x / 2.0 - 36.0, 323.0), "SELECTED", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Style.TEXT))
	card.add_child(_card_label("ROADSTER", 30, Style.TEXT, Style.font(Style.PLAYFAIR, 600), 206.0, 540.0))
	card.add_child(_card_label("The SpaceX edition. More cars will come.", 17, Style.DIM, Style.font(Style.GARAMOND, 500), 258.0, 540.0))
	var centre_row := CenterContainer.new()
	centre_row.add_child(card)
	box.add_child(centre_row)
	(made[1] as Control).add_child(box)
	return page

func _make_settings() -> Control:
	var made := _make_page()
	var page: Control = made[0]
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	box.add_child(_heading("SETTINGS"))
	var card := Control.new()
	card.custom_minimum_size = Vector2(480.0, 268.0)
	card.draw.connect(func() -> void:
		CardFrame.draw_frame(card, card.size)
		CardFrame.draw_divider(card, 134.0, 40.0, card.size.x - 40.0))
	_music_row = SettingRow.new()
	_music_row.label = "Music"
	_music_row.hint = "The music and the sound of the world"
	_music_row.on = Settings.music_on
	_music_row.volume = Settings.music_volume
	_music_row.position = Vector2(40.0, 26.0)
	_music_row.toggled.connect(func(on: bool) -> void:
		Settings.set_music(on)
		_click.play())
	_music_row.volume_changed.connect(Settings.set_music_volume)
	_music_row.hovered.connect(_tick)
	card.add_child(_music_row)
	_car_row = SettingRow.new()
	_car_row.label = "Car sounds"
	_car_row.hint = "The motor, the thrusters and the wheels"
	_car_row.on = Settings.car_on
	_car_row.volume = Settings.car_volume
	_car_row.position = Vector2(40.0, 148.0)
	_car_row.toggled.connect(func(on: bool) -> void:
		Settings.set_car(on)
		_click.play())
	_car_row.volume_changed.connect(Settings.set_car_volume)
	_car_row.volume_released.connect(_play_test)
	_car_row.hovered.connect(_tick)
	card.add_child(_car_row)
	var centre_row := CenterContainer.new()
	centre_row.add_child(card)
	box.add_child(centre_row)
	var reset := _make_button("RESET", "", false, 19, Vector2(220.0, 52.0))
	reset.pressed.connect(func() -> void:
		Settings.reset()
		_music_row.set_state(Settings.music_on, Settings.music_volume)
		_car_row.set_state(Settings.car_on, Settings.car_volume))
	var reset_row := CenterContainer.new()
	reset_row.add_child(reset)
	box.add_child(reset_row)
	(made[1] as Control).add_child(box)
	return page

# --- small pieces ---

func _make_button(text: String, icon: String, primary: bool, font_size: int, button_size: Vector2) -> Button:
	var button: Button = MenuButtonScript.new()
	button.label = text
	button.icon_kind = icon
	button.primary = primary
	button.font_size = font_size
	button.custom_minimum_size = button_size
	button.size = button_size
	button.hovered.connect(_tick)
	button.pressed.connect(func() -> void: _click.play())
	button.focus_entered.connect(func() -> void:
		if Style.using_keys:
			_tick())
	return button

func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", Style.font(Style.PLAYFAIR, 700))
	label.add_theme_font_size_override("font_size", 36)
	label.add_theme_color_override("font_color", Style.TEXT)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label

func _card_label(text: String, font_size: int, colour: Color, font: Font, y: float, width: float) -> Label:
	var label := Label.new()
	label.text = text
	label.position = Vector2(0.0, y)
	label.size = Vector2(width, font_size + 10.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label

# A soft tick when the pointer (or the keyboard) arrives on something.
func _tick() -> void:
	_hover.play()

# A short burst of the motor, so the Car sounds volume can be heard when the slider is let go.
func _play_test() -> void:
	_test.play()
	get_tree().create_timer(0.6).timeout.connect(func() -> void: _test.stop())

func _pick_world(index: int) -> void:
	if index != _selected:
		_click.play()
	_selected = index
	for i in _cards.size():
		_cards[i].selected = i == index
	_details.show_world(Worlds.WORLDS[index])
	_update_start_label()

func _update_start_label() -> void:
	_start_button.label = "START:  %s" % str(Worlds.WORLDS[_selected]["name"])

# Sets what the game remembers (progress.gd) for a new run in the chosen world, then loads the game after a short fade to black.
func _start() -> void:
	if _starting:
		return
	_starting = true
	Progress.chapter = -1
	Progress.restart_x = 0.0
	Progress.kicker = ""
	Progress.title = ""
	Progress.line = ""
	Progress.from_white = false
	Progress.messages = []
	Progress.intro_done = false
	if _selected > 0:                                    # another world: start in it, with its own card (Earth starts the story)
		var world: Dictionary = Worlds.WORLDS[_selected]
		Progress.restart_x = Worlds.start_x(_selected) + START_OFFSET
		Progress.title = str(world["name"])
		Progress.line = str(world["blurb"])
	var fade := create_tween()
	fade.tween_property(self, "modulate", Color(0, 0, 0, 1), 0.35)
	fade.tween_callback(func() -> void: get_tree().change_scene_to_file(GAME_SCENE))

# --- drawing ---

# The picture, drawn to cover the whole screen a little over size and moved by `_drift`, with the top darkened and, on the other pages,
# the whole picture darker so the cards read.
func _draw_backdrop() -> void:
	var screen := _backdrop.size
	var scale_to_cover := maxf(screen.x / BACKGROUND.get_width(), screen.y / BACKGROUND.get_height()) * ZOOM
	var shown := Vector2(BACKGROUND.get_width(), BACKGROUND.get_height()) * scale_to_cover
	_backdrop.draw_texture_rect(BACKGROUND, Rect2((screen - shown) / 2.0 + _drift, shown), false)
	var shade := PackedColorArray([Color(0, 0, 0, 0.35), Color(0, 0, 0, 0.35), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0)])
	_backdrop.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(screen.x, 0.0), Vector2(screen.x, screen.y * 0.25), Vector2(0.0, screen.y * 0.25)]), shade)
	if _dim > 0.001:
		_backdrop.draw_rect(Rect2(Vector2.ZERO, screen), Color(0.03, 0.0, 0.01, _dim))
		var cover := clampf(_dim * 1.25, 0.0, 1.0)                                    # the logo in the picture is hidden on the other pages
		var dark := Color(0.03, 0.0, 0.01, cover)
		var clear := Color(0.03, 0.0, 0.01, 0.0)
		_backdrop.draw_rect(Rect2(Vector2.ZERO, Vector2(screen.x, screen.y * 0.3)), dark)
		_backdrop.draw_polygon(PackedVector2Array([Vector2(0.0, screen.y * 0.3), Vector2(screen.x, screen.y * 0.3), Vector2(screen.x, screen.y * 0.55), Vector2(0.0, screen.y * 0.55)]), PackedColorArray([dark, dark, clear, clear]))
