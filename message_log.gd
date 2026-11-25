extends CanvasLayer

# The message list: opens when the message button (or M) is used. It lists every title card shown so far, the newest first, in the same
# ornate card as the title cards. Tap or click a row to see that message again (`chosen(index)` is sent, and the track types it out);
# tap or click anywhere else, or press M or Escape, to close it. Play does not stop. The track makes it, sets `entries` (oldest first,
# each with `kicker`, `title` and `line`) and frees it. Nothing here touches the game itself.

signal chosen(index: int)

const CardFrame = preload("res://card_frame.gd")
const FONT := preload("res://fonts/playfair_display.ttf")

const AT := Vector2(10.0, 106.0)                    # the top-left corner: under the battery dial, in line with the title card
const WIDTH := 248.0
const HEADER := 54.0                                # from the top to the first row
const ROW := 27.0
const FOOT := 22.0
const BUTTON_AT := Vector2(138.0, 40.0)             # the message button (hud.gd): a press on it is the HUD's to handle, not a "click outside"
const BUTTON_REACH := 36.0
const TEXT := Color(1.0, 0.93, 0.78)
const LATEST := Color(1.0, 0.8, 0.6)

var entries: Array = []

var _panel: Control
var _font: FontVariation
var _hover := -1                                    # the row under the mouse (0 is the top row)

func _ready() -> void:
	layer = 45                                       # above the title card, below the portal's flash
	_font = FontVariation.new()
	_font.base_font = FONT
	_font.variation_opentype = {"weight": 500}
	_panel = Control.new()
	_panel.position = AT
	_panel.size = Vector2(WIDTH, HEADER + maxf(entries.size(), 1) * ROW + FOOT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	add_child(_panel)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()            # so the HUD's Esc (back to the menu) does not also fire
		queue_free()
		return
	if event is InputEventMouseMotion:
		_hover = _row_at(event.position)
		_panel.queue_redraw()
		return
	var at := Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		at = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not DisplayServer.is_touchscreen_available():
		at = event.position
	else:
		return
	var row := _row_at(at)
	if row >= 0:
		get_viewport().set_input_as_handled()
		get_tree().call_group("sounds", "play", "ui_click")
		chosen.emit(entries.size() - 1 - row)
	elif Rect2(AT, _panel.size).has_point(at):
		get_viewport().set_input_as_handled()          # on the card but not on a row (the header): nothing happens
	elif at.distance_to(BUTTON_AT) > BUTTON_REACH:
		queue_free()                                   # anywhere else closes it (the message button itself toggles it, in the HUD)

# The row under a screen point, or -1.
func _row_at(at: Vector2) -> int:
	var local := at - AT
	if local.x < 10.0 or local.x > WIDTH - 10.0 or local.y < HEADER - 4.0:
		return -1
	var row := int((local.y - (HEADER - 4.0)) / ROW)
	return row if row < entries.size() else -1

func _draw_panel() -> void:
	CardFrame.draw_frame(_panel, _panel.size)
	_text("MESSAGES", Vector2(0.0, 31.0), 13, CardFrame.GOLD, true)
	CardFrame.draw_divider(_panel, 40.0, 16.0, WIDTH - 16.0)
	if entries.is_empty():
		_text("Nothing yet.", Vector2(0.0, HEADER + 18.0), 14, Color(TEXT, 0.6), true)
		return
	for row in entries.size():
		var entry: Dictionary = entries[entries.size() - 1 - row]
		var top := HEADER - 4.0 + row * ROW
		if row == _hover:
			_panel.draw_rect(Rect2(10.0, top, WIDTH - 20.0, ROW - 2.0), Color(CardFrame.GOLD, 0.16))
		var label := str(entry["title"]).replace("*", "")
		var number := str(entry["kicker"]).replace("CHAPTER ", "")
		var colour := LATEST if row == 0 else TEXT
		_text(number if number != "" else "·", Vector2(14.0, top + 18.0), 13, Color(CardFrame.GOLD, 0.9), false, 22.0, true)
		_text(label, Vector2(42.0, top + 18.0), 14, colour, false, WIDTH - 54.0)
		if row == 0:
			_panel.draw_circle(Vector2(WIDTH - 15.0, top + 13.0), 2.2, CardFrame.GOLD)          # the newest

# Text with a soft shadow. `centred` centres it across the card; `width` cuts it off (and `right` aligns it to the right of that width).
func _text(text: String, at: Vector2, size: int, colour: Color, centred := false, width := -1.0, right := false) -> void:
	var pos := at
	if centred:
		pos.x = (WIDTH - _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) / 2.0
	elif right:
		pos.x = at.x + width - _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		width = -1.0
	_panel.draw_string(_font, pos + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, width, size, Color(0, 0, 0, 0.8))
	_panel.draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, width, size, colour)
