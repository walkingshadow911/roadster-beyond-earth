extends CanvasLayer

# A title card: a narrow, ornate card on the left, as wide as the Brake and Drive plate, in which the kicker, title and line of story
# are typed out letter by letter (a key sound for each letter). The card grows deeper as the text comes. The words stay a few
# seconds, then the card fades out. Play does not stop.
# The card is drawn by code (`_draw_card`, with the look from card_frame.gd): a see-through dark glass with cut corners, a double
# rust-gold line, small diamond sparkles at the top, the bottom and the sides, and a fine divider with a sparkle under the title.
# In the title and the line, `*word*` makes that word italic and bright (coral in the title, peach in the line).
# With `from_white` the screen also starts white and fades away (used after the portal's flash).
# `kicker` is a small line above the title ("CHAPTER 2"); an empty title or line is left out, and a card with only a line shows it bigger.
# `delay` waits before the fade-in, so a second card can follow the first. Set the fields before adding it to the tree. It deletes
# itself when done.

@export var kicker := ""
@export var title := ""
@export var line := ""
@export var from_white := false
@export var delay := 0.0
@export var type_time := 0.035      # seconds per letter
@export var line_pause := 0.25      # seconds of quiet between the kicker, the title and the line
@export var hold := 2.2             # seconds the finished text stays
@export var fade_out := 1.0
@export var white_fade := 1.0
@export var follow: Node2D         # the car's body: the card stands beside it. Without one the card stays at `CARD_AT`

const CardFrame = preload("res://card_frame.gd")      # the glass, the lines and the sparkles (shared with the message list)

const CARD_AT := Vector2(10.0, 112.0)               # where the card stands when there is no car to follow
const CAR_GAP := 124.0                               # the card's right edge is this far left of the car's middle (half the car, plus a gap)
const CAR_LIFT := 10.0                               # the finished card's bottom edge is this far below the car's middle: about at the car's wheels
const TOP_LIMIT := 8.0                               # the card never goes higher than this
const FOLLOW_SPEED := 5.0                            # how smoothly it follows the car (higher is tighter)
const CARD_WIDTH := 248.0                            # the same width as that plate (touch_controls.gd: 20 to 248 px, grown by 10 each side)
const PAD_SIDE := 22.0                               # room for the border and the side sparkles
const PAD_TOP := 24.0
const PAD_BOTTOM := 26.0
const SEPARATION := 14.0                             # between the parts; the divider sits in the gap under the title
const GROW_SPEED := 14.0                             # how quickly the card follows the text down (higher is quicker)
const CAPITALS := preload("res://fonts/playfair_display.ttf")           # the kicker and title
const CAPITALS_ITALIC := preload("res://fonts/playfair_display_italic.ttf")
const READING := preload("res://fonts/eb_garamond.ttf")                 # the story line
const READING_ITALIC := preload("res://fonts/eb_garamond_italic.ttf")
const TITLE_COLOUR := Color(1.0, 0.93, 0.78)
const TITLE_ACCENT := Color(1.0, 0.45, 0.33)
const LINE_COLOUR := Color(0.95, 0.85, 0.72)
const LINE_ACCENT := Color(1.0, 0.8, 0.6)
const KICKER_COLOUR := Color(1.0, 0.55, 0.25)

var _t := 0.0
var _announced := false                              # the sound has played
var _white: ColorRect
var _card: Control
var _text: VBoxContainer
var _labels: Array[RichTextLabel] = []
var _title_label: RichTextLabel
var _line_label: RichTextLabel
var _starts: Array[float] = []                       # when each label starts typing, in seconds after the delay
var _typed_end := 0.0                                # when the last letter lands
var _placed := false                              # the card has been put beside the car at least once
var _shown := 0                                      # letters shown so far, over all labels (for the key sound)

func _ready() -> void:
	layer = 40                                        # above the HUD and touch buttons, below the portal's flash
	_card = Control.new()                             # not a container: its height is set by the typing, see _process
	_card.position = CARD_AT
	_card.size = Vector2(CARD_WIDTH, PAD_TOP + PAD_BOTTOM)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.modulate.a = 0.0                            # hidden until the delay is over
	_card.draw.connect(_draw_card)
	add_child(_card)
	_text = VBoxContainer.new()
	_text.position = Vector2(PAD_SIDE, PAD_TOP)
	_text.size = Vector2(CARD_WIDTH - PAD_SIDE * 2.0, 0.0)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_theme_constant_override("separation", int(SEPARATION))
	_card.add_child(_text)
	if kicker != "":
		_text.add_child(_label(kicker, 13, KICKER_COLOUR, KICKER_COLOUR, CAPITALS, CAPITALS_ITALIC))
	if title != "":
		_title_label = _label(title, 25, TITLE_COLOUR, TITLE_ACCENT, CAPITALS, CAPITALS_ITALIC)
		_text.add_child(_title_label)
	if line != "":
		_line_label = _label(line, 20 if title != "" else 22, LINE_COLOUR, LINE_ACCENT, READING, READING_ITALIC)
		_text.add_child(_line_label)
	_card.visible = not _labels.is_empty()            # a card with no words (only the white fade) has no box
	var at := 0.0
	for label in _labels:
		label.visible_characters = 0
		_starts.append(at)
		at += label.get_total_character_count() * type_time + line_pause
	_typed_end = at - line_pause if not _labels.is_empty() else 0.0
	_white = ColorRect.new()
	_white.color = Color(1, 1, 1, 1.0 if from_white else 0.0)
	_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_white)

# A variable font at one weight (400 normal, 700 bold).
func _font(file: Font, weight: int) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = file
	font.variation_opentype = {"weight": weight}
	return font

# One centred part of the card. `*word*` in the text becomes an italic word in the accent colour.
func _label(text: String, size: int, colour: Color, accent: Color, font: Font, italic: Font) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = CARD_WIDTH - PAD_SIDE * 2.0
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("normal_font", _font(font, 500))
	label.add_theme_font_override("italics_font", _font(italic, 500))
	for name in ["normal_font_size", "italics_font_size"]:
		label.add_theme_font_size_override(name, size)
	label.add_theme_color_override("default_color", colour)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))   # keeps the words readable on the see-through card
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	var marked := RegEx.create_from_string("\\*(.+?)\\*").sub(text, "[i][color=#%s]$1[/color][/i]" % accent.to_html(false), true)
	label.text = "[center]%s[/center]" % marked
	_labels.append(label)
	return label

func _process(delta: float) -> void:
	_t += delta
	if from_white:
		_white.color.a = 1.0 - smoothstep(0.0, white_fade, _t)
	if _t < delay:
		return
	var t := _t - delay
	if not _announced:
		_announced = true
		get_tree().call_group("sounds", "title_card")
	var shown := 0
	for i in _labels.size():
		var label := _labels[i]
		var letters := clampi(int((t - _starts[i]) / type_time) + 1 if t >= _starts[i] else 0, 0, label.get_total_character_count())
		label.visible_characters = letters
		shown += letters
	if shown > _shown:                                # one sound per frame at most, none for a space or a line break
		var last := _newest_letter()
		_shown = shown
		if last.strip_edges() != "":
			get_tree().call_group("sounds", "type_tick")
	_place_card(delta)
	_grow_card(delta)
	var fade_start := _typed_end + hold
	_card.modulate.a = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(fade_start, fade_start + fade_out, t))
	_card.queue_redraw()
	if t >= fade_start + fade_out:
		queue_free()

# Stands the card just behind the car, on its left: its right edge a little left of the car and the finished card's bottom about level
# with the car's wheels, so it grows downward toward the road. It follows the car smoothly (the road rises and falls under it).
func _place_card(delta: float) -> void:
	if follow == null or not is_instance_valid(follow):
		return
	var car := follow.get_global_transform_with_canvas().origin
	var full := PAD_TOP + _text.get_combined_minimum_size().y + PAD_BOTTOM
	var want := Vector2(maxf(car.x - CAR_GAP - CARD_WIDTH, 4.0), maxf(car.y + CAR_LIFT - full, TOP_LIMIT))
	_card.position = want if not _placed else _card.position.lerp(want, 1.0 - exp(-FOLLOW_SPEED * delta))
	_placed = true

# The card is only as deep as the text typed so far: it reaches down to the bottom of the last visible line and follows it as more
# lines come. (The text itself is laid out for the full words, so nothing moves while typing.)
func _grow_card(delta: float) -> void:
	var bottom := 0.0
	for label in _labels:
		var lines := label.get_visible_line_count()
		if label.visible_characters > 0 and lines > 0:
			var seen := label.get_line_offset(lines) if lines < label.get_line_count() else float(label.get_content_height())
			bottom = maxf(bottom, label.position.y + seen)
	var want := PAD_TOP + bottom + PAD_BOTTOM
	_card.size.y = lerpf(_card.size.y, want, 1.0 - exp(-GROW_SPEED * delta))

# The letter that was typed last, to decide whether it makes a sound.
func _newest_letter() -> String:
	var newest := ""
	var newest_start := -1.0
	for i in _labels.size():
		var label := _labels[i]
		if label.visible_characters > 0 and _starts[i] > newest_start:
			newest_start = _starts[i]
			newest = label.get_parsed_text()[label.visible_characters - 1]
	return newest

# --- drawing the card ---

func _draw_card() -> void:
	CardFrame.draw_frame(_card, _card.size)
	if _title_label != null and _line_label != null and _title_label.visible_characters >= _title_label.get_total_character_count():
		var y := _text.position.y + _title_label.position.y + _title_label.size.y + SEPARATION / 2.0       # the divider, once the title is typed
		CardFrame.draw_divider(_card, y, PAD_SIDE - 6.0, _card.size.x - PAD_SIDE + 6.0)
