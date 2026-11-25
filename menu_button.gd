extends Button

# A menu button drawn by code: a long hexagon with pointed ends, built up in layers so it looks like a piece of metal: a gradient fill
# (lighter at the top), fine scan lines, a bright top edge and a dark bottom edge (the bevel), a thin inner line, a soft outer glow, a
# border, and bright brackets at the four corners. The main button (`primary`) glows red and pulses softly, with a spark that runs
# round its border; the others are dark with a thin red edge. On hover (or when chosen with the keyboard) it lights up and a streak of
# light sweeps across; when pressed it sinks, dims and sends a ripple out from where it was touched.
# Set `label`, `icon_kind` (play, car, gear, back, or none), `primary` and `font_size`, then add it. It emits `pressed` as any button
# does, and `hovered` when the pointer arrives (the menu plays a soft tick for it).

signal hovered

const Style = preload("res://menu_style.gd")

var label := ""
var icon_kind := ""
var primary := false
var font_size := 20

var _glow := 0.0                                     # 0 to 1: how lit it is (pointer over it, or chosen with the keyboard)
var _press := 0.0                                    # 0 to 1: how far it has sunk
var _sweep := -1.0                                   # the streak of light's place across the button; -1 when idle
var _ripple := -1.0                                  # 0 to 1: how far the press ripple has spread; -1 when idle
var _ripple_at := Vector2.ZERO
var _time := randf() * 10.0

func _ready() -> void:
	flat = true
	focus_mode = Control.FOCUS_ALL
	text = ""
	var empty := StyleBoxEmpty.new()
	for style in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		add_theme_stylebox_override(style, empty)
	mouse_entered.connect(_on_enter)
	button_down.connect(_on_down)

func _on_enter() -> void:
	_sweep = 0.0
	hovered.emit()

func _on_down() -> void:
	_ripple = 0.0
	_ripple_at = size / 2.0 if Style.using_keys else get_local_mouse_position()

func _is_lit() -> bool:
	return is_hovered() or (has_focus() and Style.using_keys)

func _process(delta: float) -> void:
	_time += delta
	_glow = move_toward(_glow, 1.0 if _is_lit() else 0.0, delta * 6.0)
	_press = move_toward(_press, 1.0 if button_pressed or get_draw_mode() == DRAW_PRESSED else 0.0, delta * 14.0)
	if has_focus() and Style.using_keys and _sweep < 0.0 and _glow < 0.2:
		_sweep = 0.0
	if _sweep >= 0.0:
		_sweep += delta * 2.0
		if _sweep > 1.5:
			_sweep = -1.0
	if _ripple >= 0.0:
		_ripple += delta * 2.6
		if _ripple > 1.0:
			_ripple = -1.0
	queue_redraw()

# How far in from the left edge the button's outline is at height y (it is pointed at the middle).
func _edge_at(y: float, inset: float) -> float:
	return inset * absf(y - size.y / 2.0) / (size.y / 2.0)

func _draw() -> void:
	draw_set_transform(Vector2(0.0, _press * 1.5), 0.0, Vector2.ONE)
	var inset := minf(size.y * 0.5, 34.0)
	var outline := Style.plate(size, inset)
	var closed := outline + PackedVector2Array([outline[0]])
	var edge := Style.RED if primary else Style.RED.darkened(0.3)
	var pulse := 0.5 + 0.5 * sin(_time * 2.4) if primary else 0.0
	var lit := _glow
	# the soft glow outside
	draw_polyline(closed, Color(edge, (0.10 if primary else 0.04) + 0.10 * pulse + 0.26 * lit), 14.0, true)
	draw_polyline(closed, Color(edge, (0.16 if primary else 0.06) + 0.12 * pulse + 0.30 * lit), 7.0, true)
	# the metal: lighter on top, darker below
	var tip := Color(0.55, 0.06, 0.07, 0.95) if primary else Color(0.15, 0.05, 0.06, 0.93)
	var top := Color(0.80, 0.11, 0.10, 0.96) if primary else Color(0.26, 0.09, 0.09, 0.94)
	var bottom := Color(0.30, 0.02, 0.04, 0.96) if primary else Color(0.07, 0.02, 0.03, 0.94)
	tip = tip.lightened(0.12 * lit)
	top = top.lightened(0.12 * lit)
	draw_polygon(outline, PackedColorArray([tip, top, top, tip, bottom, bottom]))
	# fine scan lines
	var y := 3.0
	while y < size.y - 2.0:
		var margin := _edge_at(y, inset) + 5.0
		draw_line(Vector2(margin, y), Vector2(size.x - margin, y), Color(0, 0, 0, 0.13), 1.0)
		y += 4.0
	# a soft sheen across the upper half
	draw_polygon(PackedVector2Array([Vector2(inset + 2.0, 2.0), Vector2(size.x - inset - 2.0, 2.0), Vector2(size.x - inset * 0.55, size.y * 0.5), Vector2(inset * 0.55, size.y * 0.5)]),
		PackedColorArray([Color(1, 1, 1, 0.11), Color(1, 1, 1, 0.11), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0)]))
	# the bevel: a bright top edge, a dark bottom edge
	draw_line(outline[1] + Vector2(1.0, 1.5), outline[2] + Vector2(-1.0, 1.5), Color(1.0, 0.85, 0.75, 0.40 + 0.2 * lit), 1.5, true)
	draw_line(outline[0] + Vector2(2.0, 0.0), outline[1] + Vector2(1.5, 1.5), Color(1.0, 0.8, 0.7, 0.22), 1.0, true)
	draw_line(outline[3] + Vector2(-2.0, 0.0), outline[2] + Vector2(-1.5, 1.5), Color(1.0, 0.8, 0.7, 0.12), 1.0, true)
	draw_line(outline[5] + Vector2(1.0, -1.5), outline[4] + Vector2(-1.0, -1.5), Color(0, 0, 0, 0.55), 2.0, true)
	# the thin inner line
	var inner := Style.plate(size - Vector2(12.0, 12.0), maxf(inset - 4.0, 4.0))
	for i in inner.size():
		inner[i] += Vector2(6.0, 6.0)
	draw_polyline(inner + PackedVector2Array([inner[0]]), Color(edge.lightened(0.3), 0.22 + 0.2 * lit), 1.0, true)
	# the streak of light
	if _sweep >= 0.0:
		var centre_x := lerpf(-40.0, size.x + 40.0, clampf(_sweep / 1.3, 0.0, 1.0))
		var row := 2.0
		while row < size.y - 1.0:
			var left := _edge_at(row, inset) + 2.0
			var from := maxf(centre_x + (row - size.y / 2.0) * 0.7 - 18.0, left)
			var to := minf(centre_x + (row - size.y / 2.0) * 0.7 + 18.0, size.x - left)
			if to > from:
				draw_line(Vector2(from, row), Vector2(to, row), Color(1.0, 0.92, 0.85, 0.28), 2.0)
			row += 2.0
	# the border
	draw_polyline(closed, Color(edge.lightened(0.15), (0.95 if primary else 0.6) + 0.4 * lit), 2.0 if primary else 1.5, true)
	# bright brackets at the four corners
	var bracket := Color(Style.EMBER.lightened(0.2), 0.75 + 0.25 * lit)
	for pair in [[1, Vector2(1, 0), Vector2(0.55, 0.9)], [2, Vector2(-1, 0), Vector2(-0.55, 0.9)], [5, Vector2(1, 0), Vector2(0.55, -0.9)], [4, Vector2(-1, 0), Vector2(-0.55, -0.9)]]:
		var corner: Vector2 = outline[pair[0]]
		draw_line(corner, corner + pair[1] * 11.0, bracket, 2.5, true)
		draw_line(corner, corner + pair[2] * 9.0, bracket, 2.5, true)
	for tip_index in [0, 3]:                                                          # small diamonds on the two points
		var point: Vector2 = outline[tip_index] + Vector2(7.0 if tip_index == 0 else -7.0, 0.0)
		draw_colored_polygon(PackedVector2Array([point + Vector2(0, -3.5), point + Vector2(3.5, 0), point + Vector2(0, 3.5), point + Vector2(-3.5, 0)]), Color(Style.EMBER, 0.85))
	# a spark running round the border of the main button
	if primary:
		for i in 14:
			var spot := Style.outline_point(outline, fposmod(_time * 0.22 - i * 0.006, 1.0))
			draw_circle(spot, 2.6 - i * 0.14, Color(1.0, 0.82, 0.5, (1.0 - i / 14.0) * 0.95))
	# the keyboard's choice: an outer frame
	if has_focus() and Style.using_keys:
		var frame := Style.plate(size + Vector2(14.0, 14.0), inset + 4.0)
		for i in frame.size():
			frame[i] -= Vector2(7.0, 7.0)
		draw_polyline(frame + PackedVector2Array([frame[0]]), Color(Style.EMBER, 0.6 + 0.4 * sin(_time * 6.0)), 2.0, true)
	# pressed: darker, with a ripple from the touch
	if _press > 0.0:
		draw_colored_polygon(outline, Color(0, 0, 0, 0.28 * _press))
	if _ripple >= 0.0:
		draw_arc(_ripple_at, 6.0 + _ripple * size.y * 1.1, 0.0, TAU, 40, Color(1.0, 0.85, 0.7, 0.55 * (1.0 - _ripple)), 2.5, true)
	# the icon and the words
	var middle := size / 2.0
	var tint := Style.TEXT if primary else Style.TEXT.darkened(0.08)
	if icon_kind != "":
		Style.draw_icon(self, icon_kind, Vector2(inset + size.y * 0.5, middle.y), size.y * 0.3, Color(Style.TEXT, 0.95) if primary else Color(Style.EMBER, 0.95))
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var base := Vector2(middle.x - width / 2.0 + (size.y * 0.25 if icon_kind != "" else 0.0), middle.y + font_size * 0.36)
	draw_string(font, base + Vector2(1.5, 2.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.65))
	draw_string(font, base, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)
	draw_string(font, base + Vector2(0.6, 0.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(tint, 0.6))     # a touch bolder
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
