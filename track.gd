extends Node2D

const Chunk := preload("res://chunk.gd")
const CHUNK_SCENE := preload("res://chunk.tscn")
const LOOP_SCENE := preload("res://loop.tscn")
const PICKUP_SCENE := preload("res://pickup.tscn")
const PAD_SCENE := preload("res://boost_pad.tscn")
const PORTAL_SCENE := preload("res://portal.tscn")
const CARD_SCENE := preload("res://title_card.tscn")
const MessageLog = preload("res://message_log.gd")
const PATCH_SCENE := preload("res://surface_patch.tscn")
const SECTION_SCENE := preload("res://bridge_section.tscn")
const VENT_SCENE := preload("res://vent.tscn")
const RING_SCENE := preload("res://ring.tscn")
const ROCKFALL_SCENE := preload("res://rockfall.tscn")
const PILLAR_TEXTURE := preload("res://assets/bridge_pillar.png")
const LAVAFALL_TEXTURE := preload("res://assets/lava_fall.png")
const Progress := preload("res://progress.gd")

const STEP := 8.0             # a point every this many pixels (small, so potholes, ledges and crests are drawn and felt as they are)
const CHUNK_LENGTH := 1600.0  # one piece of ground; a whole number of STEPs
const OVERLAP := 8            # collision points each piece adds past both ends, so wheels never meet a seam
const PIECES_AHEAD := 2       # pieces kept in front of the target
const PIECES_BEHIND := 1      # pieces kept behind it
const BASE_Y := 450.0         # average ground height
const FLAT_START := 400.0     # the track is flat before this x, so whatever starts here starts calmly
const BACK_LIMIT := 100.0     # an invisible wall stands here, behind the start (the car begins at x 300): nothing can reverse past it
const HILL_HEIGHT := 50.0     # how high the big hills rise
const HILL_LENGTH := 900.0    # distance from one big hill to the next
const ROLL_HEIGHT := 25.0     # a second, smaller rolling wave, so hills differ in size
const ROLL_LENGTH := 1300.0
# Chapter 1 (the open road before the first slot) is a worn road: a rough surface that gets rougher, potholes, raised slabs and two steep
# climbs that end in a crest. Everything is worked out from x alone (see _worn), so neighbouring pieces still match, and it fades out
# before the first hand-made piece (through `_calm`).
const WORN_ROUGHNESS := 20.0  # px: how far the rough surface rises and falls at its worst (typically about half of it)
const WORN_RAMP_FROM := 700.0 # the surface is smooth here, and reaches its full roughness at WORN_RAMP_TO
const WORN_RAMP_TO := 4500.0
# Potholes: `at` (the middle, x), `width`, `depth`. Each is a smooth bowl, so it is drawn smooth and a wheel rolls into and out of it.
const POTHOLES := [
	{"at": 2300.0, "width": 100.0, "depth": 26.0},
	{"at": 3450.0, "width": 80.0, "depth": 32.0},
	{"at": 4950.0, "width": 130.0, "depth": 28.0},
	{"at": 5600.0, "width": 70.0, "depth": 34.0},
	{"at": 7500.0, "width": 90.0, "depth": 36.0},
]
# Raised slabs: the road steps up by `height` over `edge` px at `from` and back down at `to`.
const SLABS := [
	{"from": 2700.0, "to": 3000.0, "height": 14.0, "edge": 14.0},
	{"from": 5200.0, "to": 5420.0, "height": 16.0, "edge": 14.0},
	{"from": 7800.0, "to": 8000.0, "height": 12.0, "edge": 12.0},
]
# Climbs: a rise of `height` over `rise` px that gets steeper toward the top (`bend` above 1), a sharp crest, then a steeper drop back
# to the old level over `fall` px.
const CLIMBS := [
	{"from": 3700.0, "height": 160.0, "rise": 650.0, "fall": 400.0, "bend": 1.5},
	{"from": 6000.0, "height": 280.0, "rise": 760.0, "fall": 480.0, "bend": 1.6},
]
const SLOT_START := 1000.0    # x of slot 0 for a hand-made piece (slot k is at SLOT_START + k * SLOT_SPACING)
const FIRST_SLOT := 1         # slot 0 (a loop) is not on the road: the story opens with open road
const SLOT_SPACING := 8000.0  # distance from one slot to the next, with generated track in between
const SLOT_BLEND := 600.0     # px either side of a piece's flat zone over which the hills fade out and back in
const SLOTS_NEAR := 3500.0    # a hand-made piece exists while the target is within this many px of its origin
const PICKUP_CHANCE := 0.6    # the chance that a ground piece has a battery orb in it, as well as the one before every slot
const NITROGEN_CHANCE := 0.4  # the chance that a ground piece has a nitrogen tank in it, as well as the one before every slot
const NITROGEN_APART := 300.0 # a tank is at least this far (px) from the battery orb in the same piece
const NITROGEN_BEFORE := 450.0 # a nitrogen tank sits this far before every slot, and a battery orb 300 px before it
const PICKUP_LOW := 45.0      # how high above the ground the orbs float, between this and PICKUP_HIGH. The car is about 68 px tall,
const PAD_CHANCE := 0.25      # the chance that a ground piece has a boost pad in it, as well as the one before every piece
const PICKUP_HIGH := 65.0     # so every orb is within reach of the roof and the wheels without a jump

# The hand-made pieces. Slot number k holds the piece STORY_PIECES[k] while the story lasts, and after it the pieces repeat as
# PIECES[k % number of pieces]. All x values count from the start of the slot.
# The ground is flat (no hills) between zone_start and zone_end. It steps down by `drop` before the piece (the loop needs the
# speed a downhill gives) and comes back up after it, so the generated track carries on at its old level.
# A piece with a `hill` (`from`, `length`, `height`, px from the slot start) has a smooth bump in the road there.
# A piece with a `patch` (kind ice, tar or belt; `from` and `to`, px from the slot start) gets a surface patch laid on the road there.
const LOOP_PIECE := {
	"scene": LOOP_SCENE,
	"origin": 750.0,                 # where the piece's own origin sits, at the level after the drop
	"drop": 250.0,
	"drop_start": 0.0, "drop_length": 600.0,
	"climb_start": 1200.0, "climb_length": 600.0,
	"zone_start": -100.0, "zone_end": 1900.0,
	# no boost pad: at 1100 px/s the loop's first bend is about 5 g, the springs bottom out and the body hits the ramp
}
# A gap: a pit with steep walls, after a short ramp to launch from. Needs speed (a boost pad, which is placed
# before it), a jump with the thrusters, or both. Falling in ends the run. It has no scene: the pit is part of the ground.
const GAP_PIECE := {
	"scene": null,
	"origin": 0.0,
	"drop": 0.0,
	"drop_start": 0.0, "drop_length": 1.0,
	"climb_start": 0.0, "climb_length": 1.0,
	"zone_start": -100.0, "zone_end": 1500.0,
	"pad_x": 450.0,
	"pit_start": 900.0, "pit_width": 220.0, "pit_depth": 600.0, "pit_edge": 30.0,
	"lip_length": 200.0, "lip_height": 30.0,
}
const ICE_PIECE := {
	"scene": null, "origin": 0.0, "drop": 0.0,
	"drop_start": 0.0, "drop_length": 1.0, "climb_start": 0.0, "climb_length": 1.0,
	"zone_start": -100.0, "zone_end": 2800.0,
	"hill": {"from": 900.0, "length": 900.0, "height": 110.0},     # a smooth bump in the road, all of it on the ice
	"patch": {"kind": "ice", "from": 700.0, "to": 2100.0},
}
const TAR_PIECE := {
	"scene": null, "origin": 0.0, "drop": 0.0,
	"drop_start": 0.0, "drop_length": 1.0, "climb_start": 0.0, "climb_length": 1.0,
	"zone_start": -100.0, "zone_end": 1900.0,
	"pad_x": 150.0,
	"patch": {"kind": "tar", "from": 300.0, "to": 1300.0},
}
const BELT_PIECE := {
	"scene": null, "origin": 0.0, "drop": 0.0,
	"drop_start": 0.0, "drop_length": 1.0, "climb_start": 0.0, "climb_length": 1.0,
	"zone_start": -100.0, "zone_end": 2400.0,
	"patch": {"kind": "belt", "from": 300.0, "to": 1700.0},
}
# The dead highway: a long pit with a bridge of slabs over it (`bridge`: `sections` slabs across `from` to `to`), each of which falls
# `fall_delay` after the car first touches it. `pickups` places extra pickups at `at` px from the slot start and `above` px over the
# bridge's deck (the road's level); the nitrogen tank over the middle is for a lift if you have slowed down.
const BRIDGE_PIECE := {
	"scene": null, "origin": 0.0, "drop": 0.0,
	"drop_start": 0.0, "drop_length": 1.0, "climb_start": 0.0, "climb_length": 1.0,
	"zone_start": -100.0, "zone_end": 2700.0,
	"pit_start": 900.0, "pit_width": 1500.0, "pit_depth": 600.0, "pit_edge": 30.0,
	"lip_length": 100.0, "lip_height": 0.0,
	"bridge": {"from": 900.0, "to": 2400.0, "sections": 15},
	"pickups": [{"kind": "nitrogen", "at": 1650.0, "above": 90.0}],
}
# The descent: a very long steep downhill (`drop` px over `drop_length`) that builds speed, then a short flat, a ramp up (the lip) and a
# wide pit to jump, then a landing, then a long gentle climb back to the old level so the generated road carries on. Only fast enough
# gets across; fast and tilted lands on the roof.
const DESCENT_PIECE := {
	"scene": null, "origin": 0.0,
	"drop": 800.0,
	"drop_start": 300.0, "drop_length": 2200.0,
	"climb_start": 3800.0, "climb_length": 3300.0,
	"zone_start": -100.0, "zone_end": 7100.0,
	"pit_start": 3000.0, "pit_width": 330.0, "pit_depth": 700.0, "pit_edge": 30.0,
	"lip_length": 300.0, "lip_height": 100.0,
}
# Wind Valley: a wide pit crossed on three updrafts (`vents`: `at`, `width`, `top` px above the road, `bottom` px below it), a boost pad
# and a quarter-pipe (`pipe`: from `from`, a circle of `radius` rising to `angle` degrees, then a straight drop) that throws the car high,
# with a ring row (`rings`: `at`, `above`, `kind`) along the flight and pickups at the top. `pads` are extra boost pads.
const WIND_PIECE := {
	"scene": null, "origin": 2600.0, "drop": 0.0,          # origin: the middle of the piece, for deciding when it is near enough to exist
	"drop_start": 0.0, "drop_length": 1.0, "climb_start": 0.0, "climb_length": 1.0,
	"zone_start": -100.0, "zone_end": 5400.0,
	"pit_start": 1000.0, "pit_width": 1100.0, "pit_depth": 600.0, "pit_edge": 30.0,
	"lip_length": 100.0, "lip_height": 0.0,
	"vents": [
		{"at": 1250.0, "width": 220.0, "top": 430.0, "bottom": 300.0},
		{"at": 1600.0, "width": 220.0, "top": 430.0, "bottom": 300.0},
		{"at": 1950.0, "width": 220.0, "top": 430.0, "bottom": 300.0},
	],
	"pads": [3150.0, 3400.0],
	"pipe": {"from": 3700.0, "radius": 440.0, "angle": 60.0},
	"rings": [
		{"at": 4250.0, "above": 395.0, "kind": "nitrogen"},
		{"at": 4555.0, "above": 546.0, "kind": "nitrogen"},
		{"at": 4800.0, "above": 485.0, "kind": "nitrogen"},
		{"at": 5040.0, "above": 262.0, "kind": "nitrogen"},
	],
	"pickups": [
		{"kind": "battery", "at": 4400.0, "above": 515.0},
		{"kind": "nitrogen", "at": 4680.0, "above": 535.0},
	],
}
# Rockfall Pass: a long climb to a high ledge (`drop` is negative, so the road rises), with boulders let loose from the top of the slope
# (`rockfall`: `top` is where they appear, `interval` seconds apart; they work while the car is between `from` and `top` minus 150) and
# a long descent after the ledge. A hit knocks the car back down the slope and does not hurt it. `pickups` with `on_road` sit above the road.
const ROCKFALL_PIECE := {
	"scene": null, "origin": 2300.0, "drop": -420.0,
	"drop_start": 300.0, "drop_length": 1800.0,
	"climb_start": 3000.0, "climb_length": 1500.0,
	"zone_start": -100.0, "zone_end": 4600.0,
	"rockfall": {"from": 0.0, "top": 2100.0, "interval": 1.4},
	"pickups": [
		{"kind": "nitrogen", "at": 900.0, "above": 50.0, "on_road": true},
		{"kind": "battery", "at": 1500.0, "above": 50.0, "on_road": true},
	],
}
# The finale: a long flat run with boost pads that build the speed, a steep ramp (the lip) and a pit so wide that only a flight through the
# portal gets you anywhere: the portal hangs over the pit (see PORTAL_*). A nitrogen tank sits just before the ramp. (The loop was meant
# to build the speed here, but it only works within a narrow band of arrival speeds, so this uses pads; the loop stays in the endless track.)
const FINALE_PIECE := {
	"scene": null, "origin": 2000.0, "drop": 0.0,          # origin: the middle of the piece, for deciding when it is near enough to exist
	"drop_start": 0.0, "drop_length": 1.0, "climb_start": 0.0, "climb_length": 1.0,
	"zone_start": -100.0, "zone_end": 3500.0,
	"pit_start": 3300.0, "pit_width": 5000.0, "pit_depth": 700.0, "pit_edge": 30.0,
	"lip_length": 500.0, "lip_height": 150.0,
	"pads": [500.0, 1500.0],
	"pickups": [
		{"kind": "battery", "at": 1000.0, "above": 50.0, "on_road": true},
		{"kind": "nitrogen", "at": 2900.0, "above": 50.0, "on_road": true},
	],
}
const PIECES := [LOOP_PIECE, GAP_PIECE]                                        # the endless track after the story: these repeat
const STORY_PIECES := [LOOP_PIECE, GAP_PIECE, BRIDGE_PIECE, ICE_PIECE, TAR_PIECE, BELT_PIECE, DESCENT_PIECE, WIND_PIECE, ROCKFALL_PIECE, FINALE_PIECE] # slot 0 is not on the road (see FIRST_SLOT)
# The story's chapters, in order. A chapter begins (its title card shows and it becomes the restart point) when the car reaches
# `trigger_x`; a death puts the car back at `start_x`, on flat road, with a full battery and nitrogen. A chapter with a `slot` gets both
# from it (see `_chapter_trigger` and `_chapter_start`). `number` is the chapter's number in the story (4 to 6 are built before 7 to 10,
# so for now the numbers go 1 to 6 and then stop). Each chapter is one hand-made piece of road (see the pieces and the slots above) or,
# for chapter 1, open road. Add a chapter by adding an entry here in order, and its piece to STORY_PIECES.
const CHAPTERS := [
	{
		"name": "COLD START",
		"line": "The battery is cold, but the road still remembers you. Gather what you can.",
		"number": 1, "trigger_x": 0.0, "start_x": 300.0,
	},
	{
		"name": "THE BROKEN BRIDGE",
		"line": "The old bridge fell in the first storm. Speed will have to do what steel could not.",
		"number": 2, "slot": 1,                                    # the gap
	},
	{
		"name": "DEAD HIGHWAY",
		"line": "Nothing on this road is holding on. Do not stop.",
		"number": 3, "slot": 2,                                    # the collapsing bridge
	},
	{
		"name": "BLACK ICE",
		"line": "Ash fell for ten years and froze. The road forgot how to hold you.",
		"number": 4, "slot": 3,
	},
	{
		"name": "TAR PITS",
		"line": "The refinery burst long ago. The ground is still thick with it, and hungry.",
		"number": 5, "slot": 4,
	},
	{
		"name": "FACTORY FLOOR",
		"line": "The machines still run. Every belt is carrying you back where you started.",
		"number": 6, "slot": 5,
	},
	{
		"name": "THE DESCENT",
		"line": "One way down. All the speed you could want, and one chance to land it.",
		"number": 7, "slot": 6,
	},
	{
		"name": "WIND VALLEY",
		"line": "Heat rises out of the broken ground. Ride it up. The rings show the way.",
		"number": 8, "slot": 7,
	},
	{
		"name": "ROCKFALL PASS",
		"line": "The mountain is coming down to meet you.",
		"number": 9, "slot": 8,
	},
	{
		"name": "THE *WORMHOLE*",
		"line": "They put it there. It is the only way out. Drive.",
		"number": 10, "slot": 9,
	},
]
const CHAPTER_LEAD := 600.0   # a chapter with a `slot` begins this many px before the slot (its card shows then); a death puts the car at the slot's start
const INTRO_TITLE := "EARTH IS *DYING*"
const INTRO_LINE := "You are the last hope.\nDrive into the wormhole *‘they’* left for us."
const INTRO_TIME := 6.6       # seconds the intro card takes, so the first chapter's card can follow it

# The portal hangs over the pit of the finale (slot 9), past the lip of the ramp. It faces the camera, so only its centre matters: this far
# along from the slot's start, and this far above the road level.
const PORTAL_SLOT := 9
const PORTAL_ALONG := 4300.0
const PORTAL_ABOVE := 430.0
const PORTAL_NEAR := 5000.0   # it exists while the target is within this many px of it
# Where the portal leads, for now: the start of the next world (the Moon, until Adrian exists), shown with an arrival card.
const ARRIVAL_X := 85300.0    # the car starts here (in the next world, 300 px in, like the game's own start): Earth is 85000 long (worlds.gd)
const ARRIVAL_TITLE := "THE MOON"
const ARRIVAL_LINE := "Everything weighs less here, and the sky is stars."
const FALL_BELOW := 450.0     # the car has fallen when it is this far under the road's level (see _update_fall_limit)
const CAR_ABOVE_GROUND := 55.0 # the car's origin sits this far above the road when it starts (as in the scene)
# Roadside things on the open road (decoration only: nothing collides with them). Each ground piece gets, with PROP_CHANCE, one of these
# (and with PROP_SECOND_CHANCE a second), standing on the road where it is flat, away from the hand-made pieces. A prop has `width` or
# `height` (px on screen), the picture is scaled to it, and `weight` is how often it is picked.
const PROPS := [
	{"texture": preload("res://assets/wreck_truck.png"), "width": 420.0, "weight": 2},
	{"texture": preload("res://assets/guardrail.png"), "width": 190.0, "weight": 3},
	{"texture": preload("res://assets/dead_tree_big.png"), "height": 400.0, "weight": 2},
	{"texture": preload("res://assets/dead_tree_small.png"), "height": 280.0, "weight": 3},
]
const PROP_CHANCE := 0.9
const PROP_SECOND_CHANCE := 0.4
const PROP_TINT := Color(0.78, 0.66, 0.66)    # a little darker than the car, so they sit behind it
const DEPTH := 1500.0         # how far below the surface the ground fill goes

@export var target: Node2D    # what the track builds around; set in the Inspector

var pieces := {}              # piece number -> its Chunk. Piece 0 covers x from 0 to CHUNK_LENGTH.
var unique := {}              # slot number -> the hand-made piece in it, while it exists
var portal: Node2D            # the portal, while it exists
var decor := {}               # slot number -> the lava falls on that slot's pit walls, while they exist

var _rough := FastNoiseLite.new()   # the smooth noise behind the worn road's rough surface (set up in _ready)

@onready var ground: Node2D = $Ground   # holds the pieces; anything added after it in the scene draws in front of the ground
@onready var hand_made: Node2D = $HandMade   # holds the hand-made pieces, drawn after the ground and before the car

var _card_node: Node                      # the title card on screen now, if any
var _log_node: Node                       # the message list, while it is open

func _ready() -> void:
	add_to_group("messages")
	_make_back_wall()
	_rough.noise_type = FastNoiseLite.TYPE_PERLIN
	_rough.seed = 11
	_rough.frequency = 1.0 / 150.0          # about one bump every 150 px at the largest, with finer ones on top
	_rough.fractal_type = FastNoiseLite.FRACTAL_FBM
	_rough.fractal_octaves = 3
	_rough.fractal_lacunarity = 2.4
	_rough.fractal_gain = 0.5
	_start_from_progress()
	_update_pieces()
	_update_unique()
	_update_decor()
	_update_portal()

func _physics_process(_delta: float) -> void:
	_update_fall_limit()
	_update_chapter()
	_update_pieces()
	_update_unique()
	_update_portal()

# The invisible wall behind the start: a thin, very tall block of nothing (no picture, no friction), so the car, flying or driving, cannot
# go back past BACK_LIMIT. It is in the world, not on the screen, so it stays put as the camera moves.
func _make_back_wall() -> void:
	var wall := StaticBody2D.new()
	var material := PhysicsMaterial.new()
	material.friction = 0.0
	wall.physics_material_override = material
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(40.0, 8000.0)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector2(BACK_LIMIT - 20.0, 1000.0)   # its right face is at BACK_LIMIT; it reaches from y -3000 to y 5000
	add_child(wall)

# Ground height (y) at a given x. A bigger y is lower on screen.
func _height(x: float) -> float:
	var ease_in: float = clampf((x - FLAT_START) / FLAT_START, 0.0, 1.0)
	var hills: float = HILL_HEIGHT * sin(x / HILL_LENGTH * TAU)
	var rolls: float = ROLL_HEIGHT * sin(x / ROLL_LENGTH * TAU + 2.0)
	return BASE_Y + _level(x) + _pit(x) - _hill(x) - _pipe(x) - ease_in * _calm(x) * (hills + rolls) - _worn(x)

# How high the worn road of chapter 1 raises the surface at x (negative: lower), or 0 anywhere else. Rough surface (smooth noise whose
# size grows from WORN_RAMP_FROM to WORN_RAMP_TO), plus the potholes, slabs and climbs above.
func _worn(x: float) -> float:
	if x < FLAT_START or x >= _slot_x(FIRST_SLOT):
		return 0.0
	var ramp := smoothstep(WORN_RAMP_FROM, WORN_RAMP_TO, x)
	var raise: float = WORN_ROUGHNESS * ramp * _rough.get_noise_1d(x)
	for hole: Dictionary in POTHOLES:
		var u: float = (x - float(hole["at"])) / float(hole["width"]) + 0.5
		if u > 0.0 and u < 1.0:
			raise -= float(hole["depth"]) * pow(sin(u * PI), 2.0)
	for slab: Dictionary in SLABS:
		var edge: float = slab["edge"]
		var up: float = smoothstep(0.0, 1.0, (x - float(slab["from"])) / edge)
		var down: float = smoothstep(0.0, 1.0, (x - float(slab["to"])) / edge)
		raise += float(slab["height"]) * (up - down)
	for climb: Dictionary in CLIMBS:
		var u: float = x - float(climb["from"])
		var rise: float = climb["rise"]
		var fall: float = climb["fall"]
		if u <= 0.0 or u >= rise + fall:
			continue
		var top: float = float(climb["height"])
		if u < rise:
			raise += top * pow(u / rise, float(climb["bend"]))
		else:
			raise += top * pow(1.0 - (u - rise) / fall, 1.8)
	return raise * _calm(x)

# The biggest distance (px) the road is from a straight line between the points `half` px either side of x: how bumpy it is under
# something that stands on it, like a prop or a boost pad.
func _bumpiness(x: float, half: float) -> float:
	var left := _height(x - half)
	var right := _height(x + half)
	var worst := 0.0
	for i in range(1, 8):
		var along := i / 8.0
		worst = maxf(worst, absf(_height(x - half + 2.0 * half * along) - lerpf(left, right, along)))
	return worst

func _slot_x(slot: int) -> float:
	return SLOT_START + slot * SLOT_SPACING

func _slot_piece(slot: int) -> Dictionary:
	if slot < STORY_PIECES.size():
		return STORY_PIECES[slot]
	return PIECES[slot % PIECES.size()]

# The slot at or before x, and the next one: the only two that can reach x.
func _first_slot(x: float) -> int:
	return maxi(floori((x - SLOT_START) / SLOT_SPACING), FIRST_SLOT)

# How far the ground is stepped down at x, by the hand-made pieces: down before each one, back up after it.
func _level(x: float) -> float:
	var level := 0.0
	var first := _first_slot(x)
	for slot in [first, first + 1]:
		var piece := _slot_piece(slot)
		var start := _slot_x(slot)
		var down: float = smoothstep(0.0, 1.0, (x - start - float(piece["drop_start"])) / float(piece["drop_length"]))
		var up: float = smoothstep(0.0, 1.0, (x - start - float(piece["climb_start"])) / float(piece["climb_length"]))
		level += float(piece["drop"]) * (down - up)
	return level

# How far the ground is changed at x by a pit and the ramp before it: negative (up) on the ramp, positive (down) in the pit.
func _pit(x: float) -> float:
	var change := 0.0
	var first := _first_slot(x)
	for slot in [first, first + 1]:
		var piece := _slot_piece(slot)
		var width: float = piece.get("pit_width", 0.0)
		if width <= 0.0:
			continue
		var edge: float = piece["pit_edge"]
		var start: float = _slot_x(slot) + float(piece["pit_start"])
		var lip_length: float = piece["lip_length"]
		var lip: float = float(piece["lip_height"]) * smoothstep(0.0, 1.0, (x - (start - lip_length)) / lip_length) * (1.0 - smoothstep(0.0, 1.0, (x - start) / edge))
		var wall_down: float = smoothstep(0.0, 1.0, (x - start) / edge)
		var wall_up: float = smoothstep(0.0, 1.0, (x - (start + width)) / edge)
		change += float(piece["pit_depth"]) * (wall_down - wall_up) - lip
	return change

# How high a quarter-pipe raises the road at x: the arc of a circle that starts flat and curves up to `angle`, then a straight drop
# (30 px wide) back to the road. A car with enough speed runs up the curve and leaves the top going steeply up.
func _pipe(x: float) -> float:
	var raise := 0.0
	var first := _first_slot(x)
	for slot in [first, first + 1]:
		var pipe: Dictionary = _slot_piece(slot).get("pipe", {})
		if pipe.is_empty():
			continue
		var radius: float = pipe["radius"]
		var reach := radius * sin(deg_to_rad(float(pipe["angle"])))       # how far along the curve ends
		var u: float = x - _slot_x(slot) - float(pipe["from"])
		if u <= 0.0 or u > reach + 30.0:
			continue
		var along := minf(u, reach)
		var height := radius - sqrt(radius * radius - along * along)
		raise += height * (1.0 - smoothstep(0.0, 1.0, (u - reach) / 30.0)) if u > reach else height
	return raise

# How high the hand-made hills raise the road at x: a bump shaped like a sine squared, so it joins the flat road smoothly.
func _hill(x: float) -> float:
	var raise := 0.0
	var first := _first_slot(x)
	for slot in [first, first + 1]:
		var hill: Dictionary = _slot_piece(slot).get("hill", {})
		if hill.is_empty():
			continue
		var u: float = (x - _slot_x(slot) - float(hill["from"])) / float(hill["length"])
		if u > 0.0 and u < 1.0:
			raise += float(hill["height"]) * pow(sin(u * PI), 2.0)
	return raise

# How much of the hills is left at x: 0 inside a hand-made piece's flat zone, 1 well away from every one.
func _calm(x: float) -> float:
	var calm := 1.0
	var first := _first_slot(x)
	for slot in [first, first + 1]:
		var piece := _slot_piece(slot)
		var start := _slot_x(slot)
		var away: float = maxf(maxf(start + float(piece["zone_start"]) - x, x - (start + float(piece["zone_end"]))), 0.0)
		calm = minf(calm, smoothstep(0.0, 1.0, away / SLOT_BLEND))
	return calm

# Makes the pieces near the target and deletes the ones far away.
func _update_pieces() -> void:
	if target == null:
		return
	var current: int = floori(target.global_position.x / CHUNK_LENGTH)
	for index in range(current - PIECES_BEHIND, current + PIECES_AHEAD + 1):
		if not pieces.has(index):
			pieces[index] = _make_piece(index)
	for index: int in pieces.keys():
		if index < current - PIECES_BEHIND or index > current + PIECES_AHEAD:
			var old: Chunk = pieces[index]
			old.queue_free()
			pieces.erase(index)

# Makes the hand-made pieces near the target and deletes the ones far away.
func _update_unique() -> void:
	if target == null:
		return
	var x: float = target.global_position.x
	var first := maxi(_first_slot(x) - 1, FIRST_SLOT)
	for slot in range(first, first + 3):
		var piece := _slot_piece(slot)
		var origin := _slot_x(slot) + float(piece["origin"])
		if absf(x - origin) > SLOTS_NEAR or unique.has(slot):
			continue
		var node: Node2D
		if piece["scene"] != null:
			var scene: PackedScene = piece["scene"]
			node = scene.instantiate()
			node.position = Vector2(origin, BASE_Y + float(piece["drop"]))
		elif piece.has("patch"):
			node = _make_patch(slot, piece["patch"])
		elif piece.has("bridge"):
			node = _make_bridge(slot, piece["bridge"])
		elif piece.has("vents") or piece.has("rings") or piece.has("rockfall"):
			node = _make_extras(slot, piece)
		if node != null:
			hand_made.add_child(node)
			unique[slot] = node
	for slot: int in unique.keys():
		var origin := _slot_x(slot) + float(_slot_piece(slot)["origin"])
		if absf(x - origin) > SLOTS_NEAR + 500.0:
			unique[slot].queue_free()
			unique.erase(slot)

# The slabs of a bridge across `bridge["from"]` to `bridge["to"]` (px from the slot's start), level with the road before the pit.
func _make_bridge(slot: int, bridge: Dictionary) -> Node2D:
	var holder := Node2D.new()
	var from: float = _slot_x(slot) + float(bridge["from"])
	var width: float = (float(bridge["to"]) - float(bridge["from"])) / int(bridge["sections"])
	var deck_y := _height(from - 20.0)
	var floor_y := deck_y + float(_slot_piece(slot)["pit_depth"])
	var span: float = float(bridge["to"]) - float(bridge["from"])
	for share in [0.2, 0.5, 0.8]:                                  # broken pillars standing in the pit under the bridge (drawn first, so behind the slabs)
		var pillar := Sprite2D.new()
		pillar.texture = PILLAR_TEXTURE
		pillar.centered = false
		var height := floor_y - deck_y + 20.0
		var scale_factor := height / PILLAR_TEXTURE.get_height()
		pillar.offset = Vector2(-PILLAR_TEXTURE.get_width() / 2.0, -PILLAR_TEXTURE.get_height())
		pillar.scale = Vector2(scale_factor, scale_factor)
		pillar.position = Vector2(from + span * share, floor_y + 6.0)
		pillar.modulate = Color(0.85, 0.7, 0.7)
		holder.add_child(pillar)
	for i in int(bridge["sections"]):
		var slab: RigidBody2D = SECTION_SCENE.instantiate()
		slab.position = Vector2(from + (i + 0.5) * width, deck_y + 12.0)      # its top is 12 px above its middle
		slab.setup(width)
		holder.add_child(slab)
	return holder

# The updrafts and rings of a piece: `vents` (`at`, `width`, `top`, `bottom`; a column standing on the road level) and `rings`
# (`at`, `above` the road level, `kind`), and a `rockfall` spawner, px from the slot's start.
func _make_extras(slot: int, piece: Dictionary) -> Node2D:
	var holder := Node2D.new()
	for item: Dictionary in piece.get("vents", []):
		var vent: Area2D = VENT_SCENE.instantiate()
		vent.position = Vector2(_slot_x(slot) + float(item["at"]), BASE_Y)
		vent.setup(float(item["width"]), float(item["top"]), float(item["bottom"]))
		holder.add_child(vent)
	if piece.has("rockfall"):
		var fall: Dictionary = piece["rockfall"]
		var spawner: Node2D = ROCKFALL_SCENE.instantiate()
		var top_x: float = _slot_x(slot) + float(fall["top"])
		spawner.position = Vector2(top_x, _height(top_x))
		spawner.interval = float(fall["interval"])
		spawner.target = target
		spawner.active_from = _slot_x(slot) + float(fall["from"])
		spawner.active_to = top_x - 150.0
		holder.add_child(spawner)
	for item: Dictionary in piece.get("rings", []):
		var ring: Area2D = RING_SCENE.instantiate()
		ring.kind = item.get("kind", "nitrogen")
		ring.position = Vector2(_slot_x(slot) + float(item["at"]), BASE_Y - float(item["above"]))
		holder.add_child(ring)
	return holder

# Lava falls on the walls of the wide pits (400 px or more: a narrow gap would be filled by them). Decoration only. They hang from the
# road level down the wall that faces the pit, one on each side, and exist while the car is near the pit.
func _update_decor() -> void:
	if target == null:
		return
	var x: float = target.global_position.x
	var first := maxi(_first_slot(x) - 1, FIRST_SLOT)
	for slot in range(first, first + 3):
		var piece := _slot_piece(slot)
		if float(piece.get("pit_width", 0.0)) < 400.0 or decor.has(slot):
			continue
		var middle: float = _slot_x(slot) + float(piece["pit_start"]) + float(piece["pit_width"]) / 2.0
		if absf(x - middle) <= SLOTS_NEAR:
			var holder := Node2D.new()
			var start_x: float = _slot_x(slot) + float(piece["pit_start"])
			var end_x: float = start_x + float(piece["pit_width"])
			var top_y := _height(start_x - 20.0)
			var height := minf(float(piece["pit_depth"]) - 40.0, 420.0)
			var scale_factor := height / LAVAFALL_TEXTURE.get_height()
			var wide := LAVAFALL_TEXTURE.get_width() * scale_factor
			for side in [-1.0, 1.0]:
				var fall := Sprite2D.new()
				fall.texture = LAVAFALL_TEXTURE
				fall.centered = false
				fall.offset = Vector2(-LAVAFALL_TEXTURE.get_width() / 2.0, 0.0)
				fall.scale = Vector2(scale_factor, scale_factor)
				fall.position = Vector2(start_x + 6.0 + wide / 2.0 if side < 0.0 else end_x - 6.0 - wide / 2.0, top_y - 6.0)
				holder.add_child(fall)
			hand_made.add_child(holder)
			decor[slot] = holder
	for slot: int in decor.keys():
		var piece := _slot_piece(slot)
		var middle: float = _slot_x(slot) + float(piece["pit_start"]) + float(piece["pit_width"]) / 2.0
		if absf(x - middle) > SLOTS_NEAR + 500.0:
			decor[slot].queue_free()
			decor.erase(slot)

# A surface patch (ice, tar or belt) laid on the road over the stretch `patch` names, in px from the slot's start.
func _make_patch(slot: int, patch: Dictionary) -> Node2D:
	var points := PackedVector2Array()
	var from: float = _slot_x(slot) + float(patch["from"])
	var to: float = _slot_x(slot) + float(patch["to"])
	var x := from
	while x < to:
		points.append(Vector2(x, _height(x)))
		x += STEP
	points.append(Vector2(to, _height(to)))
	var node: Node2D = PATCH_SCENE.instantiate()
	node.build(points, patch["kind"], target)
	return node

# The car flew through the portal: the story on Earth is over, so the restart point becomes the arrival in the next world, and the
# scene loads again (a fresh car with a full battery and nitrogen). The new scene starts white, so the flash carries over.
func _on_portal_finished() -> void:
	Progress.chapter = -1
	Progress.restart_x = ARRIVAL_X
	Progress.kicker = ""
	Progress.title = ARRIVAL_TITLE
	Progress.line = ARRIVAL_LINE
	Progress.from_white = true
	get_tree().reload_current_scene()

# At the start of the scene: before the story begins this makes chapter 1 the current one (and shows the intro card, once). Then it
# puts the car at the restart point (if it has one) and shows that point's title card, which is how a death restarts a chapter.
func _start_from_progress() -> void:
	var delay := 0.0
	if Progress.title == "" and Progress.chapter < 0:
		_remember_chapter(0)
	if not Progress.intro_done and Progress.chapter == 0:
		Progress.intro_done = true
		_show_card("", INTRO_TITLE, INTRO_LINE, false, 0.0)
		delay = INTRO_TIME
	if Progress.restart_x > 0.0 and target != null:
		var car := target.get_parent()
		car.position = Vector2(Progress.restart_x, _height(Progress.restart_x) - CAR_ABOVE_GROUND)
	_show_card(Progress.kicker, Progress.title, Progress.line, Progress.from_white, delay)
	Progress.from_white = false

# The car's run ends when it falls below `fall_limit`. The descent lowers the road by 700 px, so the limit follows the road's stepped
# level (not the pits in it): FALL_BELOW px under it. On the normal level that is y 900, the car's own default.
func _update_fall_limit() -> void:
	if target == null:
		return
	var car := target.get_parent()
	car.fall_limit = BASE_Y + _level(target.global_position.x) + FALL_BELOW

# Every physics frame: if the car has reached a later chapter, that chapter begins (only the latest one's card shows).
func _update_chapter() -> void:
	if target == null or Progress.chapter < 0:
		return
	var reached: int = Progress.chapter
	while reached + 1 < CHAPTERS.size() and target.global_position.x >= _chapter_trigger(reached + 1):
		reached += 1
	if reached != Progress.chapter:
		_remember_chapter(reached)
		_show_card(Progress.kicker, Progress.title, Progress.line, false, 0.0)

func _chapter_trigger(index: int) -> float:
	var chapter: Dictionary = CHAPTERS[index]
	return _slot_x(int(chapter["slot"])) - CHAPTER_LEAD if chapter.has("slot") else float(chapter["trigger_x"])

func _chapter_start(index: int) -> float:
	var chapter: Dictionary = CHAPTERS[index]
	return _slot_x(int(chapter["slot"])) if chapter.has("slot") else float(chapter["start_x"])

# Makes chapter `index` the current one: a death restarts at its start, and its card is what shows then.
func _remember_chapter(index: int) -> void:
	var chapter: Dictionary = CHAPTERS[index]
	Progress.chapter = index
	Progress.restart_x = _chapter_start(index)
	Progress.kicker = "CHAPTER %d" % int(chapter["number"])
	Progress.title = chapter["name"]
	Progress.line = chapter["line"]

func _show_card(kicker: String, title: String, line: String, from_white: bool, delay: float) -> void:
	if title == "" and line == "" and not from_white:
		return
	var node := CARD_SCENE.instantiate()
	node.kicker = kicker
	node.title = title
	node.line = line
	node.from_white = from_white
	node.delay = delay
	node.follow = target
	if title != "" or line != "":                      # remember it for the message list, unless it is already there
		var seen := false
		for entry in Progress.messages:
			seen = seen or (entry["title"] == title and entry["line"] == line)
		if not seen:
			Progress.messages.append({"kicker": kicker, "title": title, "line": line})
	_card_node = node
	add_child(node)

# The message button (and the M key) call this through the group "messages": the list of every card seen so far opens, or closes if it is
# open. Choosing a row types that card out again, in place of any card still on screen.
func toggle_messages() -> void:
	if is_instance_valid(_log_node) and not _log_node.is_queued_for_deletion():
		_log_node.queue_free()
		return
	if Progress.messages.is_empty():
		return
	_log_node = MessageLog.new()
	_log_node.entries = Progress.messages
	_log_node.chosen.connect(_on_message_chosen)
	add_child(_log_node)

func _on_message_chosen(index: int) -> void:
	if is_instance_valid(_log_node):
		_log_node.queue_free()
	if is_instance_valid(_card_node):
		_card_node.queue_free()
	var entry: Dictionary = Progress.messages[index]
	_show_card(entry["kicker"], entry["title"], entry["line"], false, 0.0)

# Keeps the portal while the target is near it. It is a child of `HandMade`, so it is drawn behind the car.
func _update_portal() -> void:
	if target == null:
		return
	var at := Vector2(_slot_x(PORTAL_SLOT) + PORTAL_ALONG, BASE_Y - PORTAL_ABOVE)
	var near := absf(target.global_position.x - at.x) <= PORTAL_NEAR
	if near and portal == null:
		portal = PORTAL_SCENE.instantiate()
		portal.position = at
		hand_made.add_child(portal)
		portal.finished.connect(_on_portal_finished)
	elif not near and portal != null:
		portal.queue_free()
		portal = null

# Neighbouring pieces get identical heights, because both ask _height() for the same x.
func _make_piece(index: int) -> Chunk:
	var points := PackedVector2Array()
	var start_x: float = index * CHUNK_LENGTH
	for i in range(-OVERLAP, int(CHUNK_LENGTH / STEP) + OVERLAP + 1):
		var x: float = start_x + i * STEP
		points.append(Vector2(x, _height(x)))
	var piece: Chunk = CHUNK_SCENE.instantiate()
	ground.add_child(piece)
	piece.build(points, BASE_Y + DEPTH + 300.0, OVERLAP)
	_add_pickups(piece, index)
	_add_piece_pickups(piece, index)
	_add_pads(piece, index)
	_add_props(piece, index)
	return piece

# Roadside props, always in the same places (the same seed gives the same ones): flat open road only, and not near a boost pad or the
# start of a chapter, where the car begins.
func _add_props(piece: Chunk, index: int) -> void:
	var start_x: float = index * CHUNK_LENGTH
	var rng := RandomNumberGenerator.new()
	rng.seed = index * 3571 + 5
	var total := 0
	for prop: Dictionary in PROPS:
		total += int(prop["weight"])
	for attempt in 2:
		if rng.randf() >= (PROP_CHANCE if attempt == 0 else PROP_SECOND_CHANCE):
			continue
		var pick := rng.randi() % total
		var chosen: Dictionary = PROPS[0]
		for prop: Dictionary in PROPS:
			pick -= int(prop["weight"])
			if pick < 0:
				chosen = prop
				break
		var flip := rng.randf() < 0.5
		var across: float = float(chosen["width"]) if chosen.has("width") else 60.0     # how wide it stands on the road
		var half := clampf(across / 2.0, 25.0, 210.0)
		var x := -1.0
		var slope := 0.0
		for tries in 40:                                             # look for open road that is flat and smooth enough under the whole prop
			var candidate: float = start_x + rng.randf_range(150.0, CHUNK_LENGTH - 150.0)
			var candidate_slope := (_height(candidate + half) - _height(candidate - half)) / (2.0 * half)
			if _calm(candidate) >= 0.99 and absf(candidate_slope) <= 0.28 and candidate >= 800.0 and _bumpiness(candidate, half) <= 3.5:
				x = candidate
				slope = candidate_slope
				break
		if x < 0.0:
			continue
		var texture: Texture2D = chosen["texture"]
		var scale_factor: float = float(chosen["width"]) / texture.get_width() if chosen.has("width") else float(chosen["height"]) / texture.get_height()
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.centered = false
		sprite.offset = Vector2(-texture.get_width() / 2.0, -texture.get_height() + 6.0 / scale_factor)     # standing on the road, sunk 6 px
		sprite.scale = Vector2(-scale_factor if flip else scale_factor, scale_factor)
		sprite.position = Vector2(x, _height(x))
		sprite.rotation = atan(slope)
		sprite.modulate = PROP_TINT
		piece.add_child(sprite)

# Battery orbs and nitrogen tanks, always in the same places: a random one of each in some ground pieces, and one of each just
# before every slot (the loop's fans need battery, the gap's jump needs nitrogen). They are children of the ground piece, so
# they go when it goes.
func _add_pickups(piece: Chunk, index: int) -> void:
	var start_x: float = index * CHUNK_LENGTH
	var rng := RandomNumberGenerator.new()
	rng.seed = index * 7919 + 13
	var battery_x := -INF
	if rng.randf() < PICKUP_CHANCE:
		var x: float = start_x + rng.randf_range(200.0, CHUNK_LENGTH - 200.0)
		if _calm(x) > 0.5:                                          # not inside a hand-made piece
			battery_x = x
			_place_pickup(piece, x, rng.randf_range(PICKUP_LOW, PICKUP_HIGH), "battery")
	var tank_rng := RandomNumberGenerator.new()
	tank_rng.seed = index * 6203 + 41
	if tank_rng.randf() < NITROGEN_CHANCE:
		var x: float = start_x + tank_rng.randf_range(200.0, CHUNK_LENGTH - 200.0)
		if _calm(x) > 0.5 and absf(x - battery_x) >= NITROGEN_APART:
			_place_pickup(piece, x, tank_rng.randf_range(PICKUP_LOW, PICKUP_HIGH), "nitrogen")
	for before in [[300.0, "battery"], [NITROGEN_BEFORE, "nitrogen"]]:
		for slot in range(maxi(floori((start_x - SLOT_START + before[0]) / SLOT_SPACING), FIRST_SLOT), floori((start_x + CHUNK_LENGTH - SLOT_START + before[0]) / SLOT_SPACING) + 1):
			var x: float = _slot_x(slot) - before[0]
			if x >= start_x and x < start_x + CHUNK_LENGTH:
				_place_pickup(piece, x, PICKUP_LOW, before[1])

# Pickups a piece asks for at fixed spots, level with the road before the pit (they hang over a pit, where the ground is far below).
func _add_piece_pickups(piece: Chunk, index: int) -> void:
	var start_x: float = index * CHUNK_LENGTH
	for slot in range(FIRST_SLOT, floori((start_x + CHUNK_LENGTH - SLOT_START) / SLOT_SPACING) + 1):
		for item: Dictionary in _slot_piece(slot).get("pickups", []):
			var x: float = _slot_x(slot) + float(item["at"])
			if x >= start_x and x < start_x + CHUNK_LENGTH:
				var orb: Node2D = PICKUP_SCENE.instantiate()
				orb.kind = item["kind"]
				var y: float = _height(x) - float(item["above"]) if item.get("on_road", false) else BASE_Y - float(item["above"])
				orb.position = Vector2(x, y)
				piece.add_child(orb)

# Boost pads, always in the same places: one at random in some ground pieces, and one at `pad_x` in every slot that has one.
func _add_pads(piece: Chunk, index: int) -> void:
	var start_x: float = index * CHUNK_LENGTH
	var rng := RandomNumberGenerator.new()
	rng.seed = index * 104729 + 7
	if rng.randf() < PAD_CHANCE:
		for tries in 8:                                 # a spot where the road under the pad is not too rough (the pad follows its curve)
			var x: float = start_x + rng.randf_range(300.0, CHUNK_LENGTH - 300.0)
			if _calm(x) > 0.95 and _bumpiness(x, 80.0) <= 10.0:
				_place_pad(piece, x)
				break
	for slot in range(maxi(floori((start_x - SLOT_START) / SLOT_SPACING) - 1, FIRST_SLOT), floori((start_x + CHUNK_LENGTH - SLOT_START) / SLOT_SPACING) + 1):
		var pad_list: Array = []
		if _slot_piece(slot).has("pad_x"):
			pad_list.append(_slot_piece(slot)["pad_x"])
		pad_list.append_array(_slot_piece(slot).get("pads", []))
		for entry in pad_list:                          # a number (px from the slot start) or {"at": px, "gain": px/s} for a weaker or stronger kick
			var pad_x: float = entry["at"] if entry is Dictionary else float(entry)
			var x: float = _slot_x(slot) + pad_x
			if x >= start_x and x < start_x + CHUNK_LENGTH:
				_place_pad(piece, x, float(entry["gain"]) if entry is Dictionary else 0.0)

func _place_pad(piece: Chunk, x: float, gain := 0.0) -> void:
	var pad: Node2D = PAD_SCENE.instantiate()
	if gain > 0.0:
		pad.speed_gain = gain
	pad.position = Vector2(x, _height(x))
	var steps := ceili(pad.length / pad.STEP)                                   # the road under the pad, so it lies flush on it
	var surface := PackedVector2Array()
	for i in steps + 1:
		var along: float = -pad.length / 2.0 + pad.length * i / steps
		surface.append(Vector2(along, _height(x + along) - pad.position.y))
	pad.surface = surface
	piece.add_child(pad)

func _place_pickup(piece: Chunk, x: float, height: float, kind: String) -> void:
	var orb: Node2D = PICKUP_SCENE.instantiate()
	orb.kind = kind
	orb.position = Vector2(x, _height(x) - height)
	piece.add_child(orb)
