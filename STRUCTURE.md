# How the Code Works

Read it top to bottom. Each part builds on the one before it.

## This game: what lives where

Update this section after every change. The roadmap is in `plan.md`. The car is made from the picture-based scenes below. Built: car with wheels, motor, suspension and battery, camera, track from code, endless track, background. Phase 4 is built: air check, battery, nitrogen (it was called fuel) and two bars. Phase 5 and 6 are built (air damping stays), but the thrusters were rewired in phase 15: two lift thrusters, one at the tail and one at the nose. Phase 7 is built: suction fans. Phase 8 is built: the test loop. Phase 9 is built: car looks. Phase 10 is built: car states. Phase 12 is built: battery orbs and hand-made pieces in slots along the track. Also built: crash on a roof landing. Phase 13 is built: worlds with their own gravity and air, boost pads, and a gap. A run now also ends by falling into a pit or by standing still with an empty battery. Phase 14 is built: touch controls and a landscape lock. Phase 15 is built: the two lift thrusters. Also built: the glass canopy that breaks on a crash. Also built: two kinds of pickup (battery and nitrogen), a drawn HUD with segmented gauges, and the buttons shown on desktop too. Also built: a smoother track (no surface bumps, a lit rim line instead of the rocky strip) and the car picture lowered so the wheels fill their arches. Phase 19 is built: a dystopian sky for EARTH that fades to the space sky on other worlds. Phase 20 is built (all ten chapters, restart at the chapter start, title cards), with the portal at the end of chapter 10. Phase 23 is built: the crimson look (ground, road strip, sky, portal, boulders, ring, bridge, props). Phase 22 is built: sound. Phase 21a to 21d are built: the portal, drawn by code, with a sensor, the fly-in on entering it, and the world change (the Moon, until Adrian exists).

**Files**

| File | On which node | Job |
|---|---|---|
| `node_2d.tscn` | | The game scene (the main scene is now `menu.tscn`, which loads this one when START is pressed). Holds the background, an empty `Ground` container, the car and the camera. The ground pieces are added to `Ground` while the game runs |
| `menu.tscn`, `menu.gd` | `Control` | The first screen (the project's main scene). One scene with four pages, one shown at a time, over `assets/first_page.png` (it has the logo and the portal in it; drawn to cover the screen a little over size, so it drifts from page to page and with the pointer, and is darkened, with the logo hidden, on the other pages): **main** (PLAY, GARAGE, SETTINGS), **worlds** (PLAY: a `world_card` for every entry in `worlds.gd`, a `world_details` panel (name and line) for the picked one, and START, which names the world: START: MOON), **garage** (a card with the car picture `assets/garage_car.png` standing on a pool of light, the name ROADSTER and SELECTED: one car for now) and **settings** (two `setting_row`s, Music and Car sounds, and a RESET button). Pages slide and fade into each other (`_show()`). Mouse, touch and keyboard all work: arrows move between things (Godot's own focus navigation), Enter chooses, Escape and BACK (top left, 184 x 54) go back; the first thing on each page is chosen when it opens (`_focus_page()`), moving onto a world card picks it, Enter on a card moves to START, and `Style.using_keys` decides whether the chosen item shows its bright frame (it is on after a key press and off after a mouse move or touch). A soft tick plays when the pointer or keys arrive on something, a click when you press. START (`_start()`) resets `Progress`, then for Earth the story begins (intro card, chapter 1) and for any other world the car starts 300 px into it with that world's name and blurb as its card, then fades to black and loads `node_2d.tscn`. The menu plays the music on the Music bus so the switch and the volume can be heard working; the Car sounds slider plays 0.6 s of the motor when you let go. UPGRADES was left out on purpose |
| `menu_button.gd` | `Button` | A menu button drawn by code in layers, so it looks like metal: a gradient fill (lighter on top), fine scan lines, a soft sheen on the upper half, a bright top edge and dark bottom edge (the bevel), a thin inner line, a soft outer glow, the border, bright brackets at the four corners and small diamonds on the two points. The main button (`primary`) is red, pulses softly and has a spark running round its border. On hover, or when chosen with the keyboard, it lights up and a streak of light sweeps across (keyboard: also an outer frame); pressed, it sinks 1.5 px, darkens and sends a ripple from the touch. Icons (`icon_kind`): play, car, gear, back. Emits `hovered` |
| `menu_style.gd` | static | The menu's colours, `font(file, weight)`, the button outline `plate()`, the line icons `draw_icon()`, `outline_point()` (a point a fraction of the way round an outline, for the spark) and `using_keys` (the player is using the keyboard) |
| `world_card.gd` | `Control` | One world on the worlds page (224 x 196): the glass card of the title cards (`card_frame.gd`) with a planet drawn by code and the world's name, nothing else (Earth ember red with dark land, Moon grey with craters, Mars orange with a polar cap, Adrian blue-green with green land and clouds). The planet grows and lifts when picked. Click or tap emits `picked(index)`; with the keyboard, moving onto it picks it and Enter emits `activated`. The picked card pulses red; the keyboard's choice gets an outer frame |
| `world_details.gd` | `Control` | The panel under the world cards (944 x 92): the picked world's name and its one line (`blurb` in worlds.gd), centred; the words fade in when another world is picked |
| `setting_row.gd` | `Control` | One row of the settings page: a name and a hint, an ON/OFF switch, and a volume slider (0 to 100%, with ticks and the percentage) under them. Click the top part to flip the switch; press or drag the slider strip to set the volume (signals `toggled`, `volume_changed`, `volume_released`). Keyboard: Enter flips the switch, Left and Right change the volume by 5%. `set_state()` sets it from outside (RESET) |
| `settings.gd` | static | The player's sound choices, kept in `user://settings.cfg` and applied at once: `music_on`, `car_on`, `music_volume`, `car_volume` (0 to 1). `setup()` (called by both the menu and `sounds.gd`) loads them and makes the Music and Car audio buses; the `set_...` functions change one, apply it (mute and volume on the bus) and save; `reset()` puts everything back to on and full; `bus_for(name)` says which bus a sound belongs on |
| `background.tscn`, `background.gd` | `Node2D` | The sky: two skies made in code, then layers that move slower than the ground (see the tree below). `background.gd` fades between them: the crimson ruined-city sky on EARTH, the space sky on every other world. It reads `world_name` from the Worlds node and eases `day` toward 1 or 0 over `FADE_TIME` (1.2 s) |
| `stars.gd` | `Node2D` | Draws a tile of random stars. Same `SEED`, same stars every run |
| `day_layer.gd` | `Node2D` | Draws one piece of the dystopian sky from your pictures, picked by `kind`: `pictures` (the pictures in `pictures`, each given a random picture, size and mirror along a tile that repeats; used for the clouds and the mountain ranges; a picture rests on `base_y` or floats up to `height` above it; `tint` fades it into haze; `fill_below` puts a block of colour under a range so it never hangs in the air) or `backdrop` (one wide painted scene, `backdrop_texture`, stretched across the screen and fixed to it like the sky; it rests on `backdrop_bottom` of the screen height and its top `backdrop_fade` fades into the sky) or `sun` (the `sun_texture` picture, drawn at `sun_at` on the screen and sliding with the backdrop so it stays on the painted eclipse). Same `seed_value`, same layout every run. `rest_on_screen_bottom` and `bottom_gap` (pictures): the pictures stand on the bottom edge of the screen, `bottom_gap` px above it, and never move up or down with the camera, only sideways. Each frame (`process_priority` 100, so after the camera and the parallax layer) it works out where its picture bottoms are on the screen (`get_global_transform_with_canvas`) and shifts its own `position.y` by the difference; the layer's `scroll_scale` still sets the sideways speed. The `backdrop` kind also stretches its last row of fog down from `backdrop_bottom` to the bottom edge of the screen, so no flat band shows under it. `equal_area` and `reference_aspect` (pictures): a wide picture is drawn wider and lower, and a tall one narrower and taller, by `sqrt(aspect / reference_aspect)` on its width, so pictures of different shapes fill about the same area (the towers: 0.6 is the shape drawn exactly `picture_width` wide) |
| `assets/backdrop_ruins.png`, `assets/sun_eclipse.png`, `assets/cloud1-7.png`, `assets/smoke1-2.png`, `assets/tower1-7.png` (only 5 to 7 are used; the pink 1 to 4 are left out of the scene), `assets/fog_band.png` | | The crimson sky pictures, made from your downloads by `tools/make_art.py` (listed there): the painted red ruined city (used as it is; the farthest layer, it slides very slowly: `backdrop_parallax` 0.03 of the camera's movement plus `backdrop_drift` 2 px a second, and past its edge it repeats as a mirror image), the black eclipse ring (a sun on top of the one in the backdrop), three storm clouds and the fog band (black background turned into transparency by brightness), two smoke columns (they already had transparency), and two near ruins (magenta background keyed out, pink spill replaced by dark grey, edges faded over 90 px). The old sky pictures (sun, clouds, mountains) were removed from the project; the originals are still in Downloads. Every sky picture that is placed on its own fades to see-through at its left and right ends (fog_band 450 px, cloud7 300, the towers need none, they are cut out to their sides), because a picture that is cut off at its side shows as a hard vertical edge against the sky. The three charcoal smoke plumes in `backdrop_ruins.png` were painted out by hand afterwards (the sky filled in smooth over them); running `tools/make_art.py` again would bring them back. `tower1-7.png` are your towers (1 to 4 purple and orange, 5 to 7 crimson, 5 a wide low compound): cropped to the drawing, and in `tower4.png` the baked-in checkerboard background was cut out (it came as a flat picture, not see-through). `assets/battery.png` (a glowing lightning bolt in a broken ring) and `assets/nitrogen.png` (an N2 gas cylinder in a hexagon) are the two symbols: your downloads cropped to the drawing, shrunk to 96 x 96 and turned in hue (the battery from red to electric blue, the nitrogen from red to green) so they stand out against the red sky, used on the dials and the pickup orbs |
| `loop.tscn`, `loop.gd` | `Node2D` | The hand-made loop (radius 250). `track.gd` makes one in every slot and puts it where the road starts (its position). `loop.gd` builds everything from numbers: the road line (a straight way in, one circle, a straight way out), the solid road under it as many small pieces, the rock picture and the rim lines. The road crosses itself where it comes back down, so it is two lanes: `FirstHalf` (way up, collision layer 2) and `SecondHalf` (way over and down, layer 4). Four sensors (`Area2D`s made in code) tell the car which lane to use through `set_road_layers()`; each only acts on a car in the lane before it, so the sensor at the way out can't catch a car on its way in |
| `track.gd` | top `Node2D` | Makes the ground endless. `_height(x)` gives the hill height for any x. Every physics frame it makes the pieces near its `target` (the car's `CarBody`) and deletes the far ones. It also keeps a list of slots, one every `SLOT_SPACING` (8000) px from `SLOT_START` (1000), each holding a hand-made piece: the story's pieces come from `STORY_PIECES` (slot 1 gap, slot 2 bridge, slot 3 ice, slot 4 tar, slot 5 belt, slot 6 descent, slot 7 wind valley, slot 8 rockfall, slot 9 finale; slot 0, a loop, is skipped by `FIRST_SLOT`), and after them the `PIECES` table (the loop and a gap) repeats, slot k taking piece k % 2, as the endless track. A piece can have a `hill` (`from`, `length`, `height`: `_hill(x)` raises the road by a sine-squared bump, 110 px on the ice) a `pipe` (`from`, `radius`, `angle`: `_pipe(x)` raises the road along the arc of a circle that starts flat and curves up to `angle`, then a straight drop 30 px wide; it is a quarter-pipe: a car with the speed runs up it and leaves the top going steeply up), `vents` and `rings` (`_make_extras()` makes the updraft columns, standing on the road level, and the rings, `above` the road level, in one holder node), a `pads` list (more boost pads, besides `pad_x`) and a `bridge` (`from`, `to`, `sections`: `_make_bridge()` makes that many `bridge_section.tscn` slabs across it, level with the road before the pit, in a holder node, with three of your broken pillars (`bridge_pillar.png`) standing in the pit under it, drawn first so behind the slabs), a `pickups` list (`kind`, `at`, `above`: fixed extra pickups over the road's level, `_add_piece_pickups()`) and a `patch` (`kind` ice, tar or belt, `from`, `to`: `_make_patch()` asks `_height` for the road points every `STEP` and gives them to a `surface_patch.tscn`, added to `HandMade` like the other pieces). Around each piece the ground is flat (the hills fade out over `SLOT_BLEND` px), steps down before it (`drop`, because the loop needs the speed of a downhill) and climbs back after it, so the generated track carries on at its old level; `_level(x)` and `_calm(x)` give those two things and `_height(x)` uses them, so the ground and the piece always agree. The pieces are made when the target is within `SLOTS_NEAR` of them and deleted when it is further, as children of `HandMade`. The gap has no scene: `_pit(x)` makes the pit (steep walls, 600 px deep, 220 px wide) and a short ramp before it right in the ground height, so the collision and picture follow for free. It also places boost pads (`boost_pad.tscn`): `PAD_CHANCE` of a ground piece, and one at `pad_x` in a slot that has one (the gap has one 450 px before the pit; the loop doesn't, because at 1100 px/s its first bend is about 5 g, the springs bottom out and the body hits the ramp). It also keeps the portal (`portal.tscn`, `_update_portal()`): while the target is within `PORTAL_NEAR` (5000) px it exists, as a child of `HandMade` (so it is drawn behind the car), at `PORTAL_ALONG` (4300) px past the start of slot `PORTAL_SLOT` (9, the finale) and `PORTAL_ABOVE` (430) px above the road level: over the pit, 1000 px past the lip of the ramp. When the portal's `finished` arrives, `_on_portal_finished()` ends the story (`Progress.chapter` -1), stores `ARRIVAL_X` (85300, 300 px into the Moon, the next world after Earth's 85000), `ARRIVAL_TITLE` and `ARRIVAL_LINE` in `Progress`, with `from_white`, and reloads the scene (so the new car has a full battery and nitrogen). The chapters: `CHAPTERS` is the story's ordered list (name, line, `number`, and either `trigger_x` and `start_x` or a `slot`, from which `_chapter_trigger()` is the slot's x minus `CHAPTER_LEAD` 600 and `_chapter_start()` is the slot's x): 1 COLD START (open road, starts at 300), 2 THE BROKEN BRIDGE (the gap, slot 1, x 9000), 3 DEAD HIGHWAY (the collapsing bridge, slot 2, x 17000), 4 BLACK ICE (slot 3, 25000), 5 TAR PITS (slot 4, 33000), 6 FACTORY FLOOR (slot 5, 41000), 7 THE DESCENT (slot 6, 49000), 8 WIND VALLEY (slot 7, 57000), 9 ROCKFALL PASS (slot 8, 65000), 10 THE WORMHOLE (slot 9, 73000). Every start is on flat road. The descent (`DESCENT_PIECE`) uses the old `drop`/`climb` machinery for the long slope: the road steps down 800 px over 2200 px (from +300; the car builds about 960 px/s), runs flat for a bit, rises on a 100 px lip over 300 px, then a 330 px pit (700 deep) to jump, then a landing and a 3300 px gentle climb back to the old level. Tested at full throttle: it clears the pit and lands level (roof landings come from tilting it in the air). Braking barely slows the car on it (the brake only acts on the rear wheel), so the jump is hard to miss; tune `pit_width` and `lip_height` in `DESCENT_PIECE`. `_update_chapter()` makes the latest chapter whose `trigger_x` the car has passed current (`_remember_chapter()` stores its start in `Progress`) and shows its card; a death reloads the scene, and `_start_from_progress()` (in `_ready`) puts the car at `Progress.restart_x` (`CAR_ABOVE_GROUND` 55 px over the road) and shows that point's card again. `_show_card()` gives the card the car's body to stand beside (`follow`), keeps the card on screen in `_card_node` and adds its words (`kicker`, `title`, `line`) to `Progress.messages` unless that title and line are already there. `toggle_messages()` (the group `messages`, called by the HUD's message button and the M key) opens the message list (`message_log.gd`, `_log_node`) or closes it; `_on_message_chosen(index)` closes it, frees the card still showing and types the chosen one out again. On the very first start it makes chapter 1 current and shows the intro card (`INTRO_TITLE` "EARTH IS DYING" and `INTRO_LINE` "You are the last hope. Drive into the wormhole ‘they’ left for us.", once, then chapter 1's card follows after `INTRO_TIME` 6.6 s). Roadside props (`_add_props()`, `PROPS`: the truck wreck, the guardrail and the two dead trees from your pictures) are Sprite2Ds on the ground pieces, decoration only: each piece gets one with `PROP_CHANCE` 0.9 and a second with 0.4, at a spot found by trying 16 random places for open road (`_calm` at least 0.99, past x 800) with a slope under 0.28; it stands on the road (sunk 6 px), tilted along the slope, flipped at random, tinted slightly dark so it sits behind the car; the same seed gives the same props. Lava falls (`_update_decor()`, `lava_fall.png`) hang on both walls of every pit 400 px or wider, while the car is near it. `_update_fall_limit()` sets the car's `fall_limit` every physics frame to the road's stepped level (`_level`, not the pits) plus `FALL_BELOW` (450): y 900 on the normal level, as before, and 800 px lower at the bottom of the descent. The finale (`FINALE_PIECE`, chapter 10): a 3300 px flat run with two boost pads (500, 1500; a pad entry can be `{"at", "gain"}` for a weaker or stronger kick) so the car arrives at the ramp at about 1000 px/s, a nitrogen tank at 2900, a 500 px ramp (`lip_length`) rising 150 px, then a pit 5000 px wide and 700 deep (so only a flight through the portal gets you anywhere; a full-tank flight can still cross it, which is a possible shortcut). The portal hangs over the pit. Tested: with no thrusters the car falls into the pit; holding both thrusters and Drive from the start of the ramp enters the portal with about 64% nitrogen left; holding them from the lip hovers about 200 px over the road and passes under the portal (the climb needs the nose thruster to tip the car up), so it needs some aiming. The loop was meant to open the finale but only works for arrival speeds in a narrow band (about 1000 to 1100 px/s with a smooth approach); from a standing start with pads it did not clear it, so the finale uses pads and the loop stays in the endless track. Rockfall Pass (`ROCKFALL_PIECE`): a negative `drop` (-420) makes the road climb 420 px over 1800 px (from +300) to a high ledge, with a descent back from +3000 over 1500 px; a `rockfall` entry (`top` 2100, `interval` 1.4 s) makes a `rockfall.tscn` spawner in `_make_extras()` at the top of the slope, working while the car is between the slot's start and 150 px before the top. Its pickups use `on_road` (placed above the road at that x, not at the road level before the pit). Tested at full throttle with no dodging: the car climbs at about 380 px/s, takes about 2 hits and passes. A piece's `origin` is also the point `_update_unique` measures from to decide when the piece exists (within `SLOTS_NEAR` 3500, deleted past 4000); a long piece like Wind Valley (5400 px) sets it to its middle (2600). Wind Valley (`WIND_PIECE`): flat run-up, a 1100 px pit (from +1000) crossed on three updrafts (x 1250, 1600, 1950; 220 wide), a flat with two boost pads (3150, 3400, so about 1500 px/s), then a quarter-pipe (from 3700, radius 440, 60 degrees: 220 px high) that throws the car to about 550 px over the road; four nitrogen rings (12 each) along that free flight at x 4250, 4555, 4800, 5040, a battery orb and a nitrogen tank at the top. Tested: with no thrusters at all the car crosses the pit on the vents (they cost no nitrogen), flies through every ring and pickup and lands level at about x 5226. `FIRST_SLOT` is 1: slot 0 (the first loop) is not on the road, so the story opens with open road. The loop is on the road again only in the endless track after the story (slot 10, x 81000, and every second slot after). After the portal, the world, gravity and sky then follow from the car's x: the sky fades to space after the white fades. Change `ARRIVAL_*` to point the portal somewhere else (Adrian, later). It also places the pickups (`pickup.tscn`) as children of the ground pieces: always at the same spots. Battery orbs: one at random in about 60% of pieces and one 300 px before every slot. Nitrogen tanks (`kind` = nitrogen): their own random spot in `NITROGEN_CHANCE` (40%) of pieces, at least `NITROGEN_APART` (300) px from the piece's battery orb, and one `NITROGEN_BEFORE` (450) px before every slot (the loop's fans need battery, the gap's jump needs nitrogen); over 100 pieces that is about 0.7 battery orbs and 0.4 tanks a piece. Chapter 1 (the open road before the first slot, x 400 to 9000) is a worn road: `_worn(x)` adds smooth noise that grows rougher from x 700 to 4500 (`WORN_ROUGHNESS` 20 px; Perlin noise with 3 layers, one bump every 150 px at the largest), the `POTHOLES` (smooth bowls, `at`, `width`, `depth`), the `SLABS` (the road steps up by `height` over `edge` px and back down; three: 2700 to 3000, 5200 to 5420 and 7800 to 8000) and the `CLIMBS` (a rise that gets steeper toward the top, a sharp crest, then a steeper drop; the second is about 30 degrees up and 46 down). It is worked out from x alone, fades out through `_calm` before the first slot, and does nothing past it. `STEP` is 8 px (and `OVERLAP` 8), so bowls and ledges are drawn and felt as they are. `_bumpiness(x, half)` measures how far the road is from straight under something that stands on it: props and random boost pads are only placed where it is under 3.5 px (3 for pads), and a prop is turned to the slope across its whole width. `_make_back_wall()` (in `_ready`) puts an invisible wall behind the start: a `StaticBody2D` 40 px wide and 8000 tall (y -3000 to 5000), friction 0, no picture, whose right face is at `BACK_LIMIT` (x 100; the car starts at 300), so nothing can reverse or fly back past it (a reversing car stops with its body at about x 205). |
| `touch_controls.tscn`, `touch_controls.gd` | `CanvasLayer` | Six round touch buttons that press and release the same input actions as the keys (Left, Right, Up, Down, Z, X), so no other script knows about them. All six are the same: `BUTTON_SIZE` 108 px (about 11 mm on a phone), one rust-iron bezel with a light and shadow rim and four rivets, a dark face, and one ember colour `ACCENT` (the battery dial's amber) that glows when held; the picture and the name tell them apart. The `BUTTONS` table gives each one's edge and its distance in and up from the corner (`size_scale` scales it all). Laid out for the thumbs: left thumb Brake and Drive side by side along the bottom (Brake left, Drive right, like the keys); right thumb four buttons in a diamond round an empty middle where the thumb rests, so each is the same short roll away, laid out like the car: Both (Up, lift) on top, Suction (Down) at the bottom, Front (X) on the right (the nose) and Back (Z) on the left (the tail). A faint round plate sits behind the right cluster and a rounded one behind the left. The picture is an arrow for Left, Right and Down, and a small car with an up arrow over the nose, tail or both for the thrusters; the key's name is above it and the job below. A touch counts when it is within the button's radius plus `forgiveness` (12 px); where two zones overlap the nearer centre wins. Each finger is tracked by its own number: two fingers press two buttons, and a finger sliding from one button to another switches. They show on every device (`force_show`, on by default; untick it to hide them on a computer). Without a touchscreen the mouse works as a finger. Each button lights up (its face fills with the colour, the ring brightens, a glow) while its action is held by anything: a finger, the mouse or a key (`_process` checks `Input.is_action_pressed` for each and redraws when one changes). They are drawn by code on a `Pad` control that ignores the mouse |
| `worlds.gd` | `Node` | The worlds along the track. Each world has its own `length` and the next starts after it; the list repeats: EARTH (1.0 g, air 1, 85000 px: it holds the whole story), MOON (0.17 g, no air, 20000), MARS (0.38 g, thin air 0.4, 20000), ADRIAN (1.6 g, air 1, 20000: the old HEAVY numbers, kept until Adrian is designed). `_index_at(x)` counts the laps and the worlds. Each physics frame it works out the world from its `target`'s (the car body's) x, eases the gravity toward the world's over about a second (`EASE_RATE`), sets it on the physics space (`PhysicsServer2D.area_set_param`, a multiple of the project's default gravity), and gives the car the world's `air`. The HUD reads its `world_name` and `gravity`. Each world also has a `tint` (its colour on the worlds page) and a `blurb` (one line about it, also its title card when you start there), and `start_x(index)` gives the x where a world begins (the menu starts the car 300 px in) |
| `boost_pad.tscn`, `boost_pad.gd` | `Area2D` | A lens-shaped strip inlaid in the road that kicks the car forward, following the road's own curve. `track.gd` (`_place_pad`) gives it `surface`: the road under it, a point every `STEP` (8) px over its `length` (160), local to the pad and not turned, so it lies flush on hills, pothole edges and slab edges. Its `Sensor` (a `CollisionPolygon2D` made in `_ready`) follows the same curve from 2 px above the road to `SENSOR_HEIGHT` (36) above it. When any part of the car touches it, the car's `boost(direction, speed_gain)` runs: 500 px/s along the road where the car touched it (`_tangent_at`), at most once per `cooldown`. The car gets the speed on all three bodies at once, and the wheels start turning to match, so the tyres don't fight the ground. The look, all drawn by code each frame and all fading to nothing at both ends (`_envelope`, so the pad grows out of the road): a dark inlay sunk up to `INLAY_DEPTH` (6) px, a glowing edge along its top (a soft wide line and a thin bright one, in `colour` amber), light dashes running forward along it at `FLOW_SPEED` (150 px/s), and a faint curtain of light up to `CURTAIN_HEIGHT` (26) px over the sensor zone. Everything brightens for 0.4 s after it fires. A pad with no `surface` lies flat |
| `pickup.tscn`, `pickup.gd` | `Area2D` | A pickup orb with a `kind`: `battery` (electric blue, your lightning-bolt picture `assets/battery.png` bobbing in a soft glow; +`battery_amount` 20) or `nitrogen` (green glow, your N2 cylinder picture `assets/nitrogen.png`; +`nitrogen_amount` 25; the compressed nitrogen that the thrusters burn). When any part of the car touches it, the car's `collect(kind, amount)` runs (it refills the right store, caps it, and announces `collected`), and the orb pops and goes. It is a child of its ground piece, so it goes with it. Set `kind` before adding it to the tree |
| `progress.gd` | (none: static values) | What the game remembers while it is open, across restarts (a restart loads the scene again, which wipes everything else): `chapter` (the current chapter, an index into `CHAPTERS`; -1 before the story or after the portal), `restart_x` (where the car starts; 0 is the scene's own place), the title card of that restart point (`kicker`, `title`, `line`), `from_white` (used once, after the portal's flash) and `intro_done` and `messages` (every title card shown so far, oldest first, for the message list). Nothing is saved to disk. Used as `Progress` in `track.gd` |
| `title_card.tscn`, `title_card.gd` | `CanvasLayer` (layer 40) | A title card: an ornate card `CARD_WIDTH` 248 px wide that stands right behind the car: `_place_card()` puts its right edge `CAR_GAP` (124) px left of the car's middle (the node in `follow`, which the track sets to the car's body, read with `get_global_transform_with_canvas()`) and the bottom of the finished card `CAR_LIFT` (10) px below the car's middle, about at its wheels, never higher than `TOP_LIMIT`; it follows the car smoothly (`FOLLOW_SPEED`). Without a `follow` it stays at `CARD_AT` (10, 112). It is a plain `Control` drawn by code (`_draw_card()`), with the look from `card_frame.gd` (see below), and, once the title is typed, a divider under the title. Its depth follows the typing: `_grow_card()` sets its height to the bottom of the last visible line (`get_visible_line_count()`, `get_line_offset()`) plus `PAD_TOP` 24 and `PAD_BOTTOM` 26, easing there at `GROW_SPEED`, so it starts as a thin frame and grows downward as lines appear. The words are centred `RichTextLabel`s (BBCode on, `PAD_SIDE` 22 px in): a small `kicker` ("CHAPTER 2", 13 px, orange) and a title (25 px) in Playfair Display (weight 500), and a story line in EB Garamond (weight 500; 20 px; 22 px when there is no title); every part wraps inside the card's width (a long title like THE BROKEN BRIDGE takes two lines). `*word*` in a title or line makes that word italic and brighter (`_label()` turns it into `[i][color]`): coral in the title, peach in the line; used for DYING and ‘they’ in the intro and WORMHOLE in chapter 10. `_font(file, weight)` makes the weight from the variable font. The card is hidden until the delay is over, fades in over 0.3 s and has no box when there are no words (the white fade after the portal). The words are typed out letter by letter, one after the other (`type_time` 0.035 s a letter, `line_pause` 0.25 s between parts, via each label's `visible_characters` and `get_total_character_count()`), and every letter but a space plays `type_tick` in `sounds.gd`. Then they stay `hold` (2.2 s) and the card fades out over 1 s, then deletes itself. The text keeps its place while typing (the layout is made for the full text). `delay` waits before the fade-in (the intro card is followed by chapter 1's card that way). Play does not stop. With `from_white` the screen also starts white and fades away over 1 s (after the portal's flash). Set the fields before adding it |
| `card_frame.gd` | (none: static helpers) | The look shared by the title card and the message list: `draw_frame(canvas, size)` draws a see-through dark red-black glass (`FILL`, 55% opaque) with the four corners cut (`CUT` 13), a rust-gold double line (`GOLD`: the outer 1.5 px with a soft glow, an inner 1 px line), a diamond with a four-point star at the top and bottom middle and small diamonds at the middle of both sides; `draw_divider(canvas, y, from, to)` draws a fine line fading out at both ends with a small star in the middle. Called from inside a Control's draw |
| `message_log.gd` | `CanvasLayer` (layer 45) | The message list, made by the track's `toggle_messages()` and freed by it. An ornate card (`AT` (10, 106), `WIDTH` 248, in the `card_frame.gd` look) headed MESSAGES, listing every title card shown so far, newest first (`ROW` 27 px: the chapter number or a dot, the title, a gold dot on the newest). It is given `entries` (oldest first: `kicker`, `title`, `line`). A tap or click on a row (a mouse hover lights it) plays `ui_click` and sends `chosen(index)`, which makes the track type that card out again; a tap or click anywhere else, or Escape, closes it (a press on the message button is the HUD's: it toggles the list). Play does not stop. Mouse clicks only count when there is no touch screen (a tap would arrive twice). Escape marks itself handled, so the HUD's Esc (to the menu) does not also fire |
| `bridge_section.tscn`, `bridge_section.gd` | `RigidBody2D` | One slab of the dead highway's bridge, 24 px thick, as wide as `track.gd` makes it (100 px). Frozen (static) and level with the road at first. A sensor `Area2D` on it (the slab and 12 px above) notices the first touch of any part of the car; after `fall_delay` (0.6 s) the slab trembles (its cracks open) and then is unfrozen: it falls as a heavy rock (mass 6, friction 1.5, a push down of 60 px/s and a small random spin) onto the pit floor. A car must keep above about 380 px/s to stay ahead of the falling slabs; braking on the bridge is fatal (tested: driving at full throttle crosses it, braking at its start falls). Drawn from your picture `assets/bridge_slab.png` (12 px wider than the slab so neighbours overlap; it tints warmer as the slab is about to fall); with no picture, concrete drawn by code |
| `rockfall.tscn`, `rockfall.gd` | `Node2D` | The boulder spawner, at the top of the rockfall slope (its position is where boulders appear). Every `interval` (1.4 s times 0.7 to 1.4) while the car is between `active_from` and `active_to` and alive, it drops a boulder of a random radius (`smallest` 34 to `biggest` 56) with a small push down the slope, up to `max_boulders` (8) at once. `track.gd` makes it from a piece's `rockfall` entry |
| `boulder.tscn`, `boulder.gd` | `RigidBody2D` | One rolling boulder (a circle that is 92% of its drawn radius, mass 24 scaled by size squared, friction 0.9, bounce 0.15). It is on its own collision layer (32) and collides only with the road (mask 1); the car's three bodies are on its ignore list (`add_collision_exception_with`), so it never rests on the roof and can never cause a roof crash. A sensor `Area2D` 6 px bigger than the rock notices the car and calls `car.knock()` with 75% of the boulder's own velocity plus a 220 px/s hop, at most 950 px/s: it throws the car back down the slope. Deleted after 22 s or below y 2500. Drawn from one of your three pictures (`assets/boulder1-3.png`, picked at random; the longer side is 2.25 radii), which turn with it; with no picture, a lumpy rock drawn by code |
| `vent.tscn`, `vent.gd` | `Area2D` | An updraft: an invisible column (`width` x (`top` + `bottom`) px, set by `setup()`) of rising air. While any part of the car is inside, each body gets a push up of `strength` (1700 px/s2; Earth's gravity is 980) times its mass, full in the lower 55% of the column and fading to nothing at 95% of the way up, so a car rises into the column and hovers just under its top; out of the column gravity takes over. Shown by a faint warm glow (clear at the top and the sides) and dust specks drifting up it (46, from a fixed seed). Only acts on the car (not on the dead car) |
| `ring.tscn`, `ring.gd` | `Area2D` | A glowing ring in the air. Any part of the car passing through its opening (80% of `radius` 52) calls the car's `collect(kind, amount)` (nitrogen or battery, 12) once, and the ring bursts. A sensor only. Drawn with your picture `assets/ring.png` (a mint-teal ring, tinted blue for a battery ring, with a slow pulse) over a soft halo in the gauge's colour; with no `picture` it is drawn by code (halo, ring, sparks) |
| `surface_patch.tscn`, `surface_patch.gd` | `Node2D` | A patch of road with its own grip or push. `track.gd` calls `build(points, kind, target)` with the road's surface points over the stretch (world positions; the node sits at the origin) and the kind; `KINDS` holds each one's numbers. It makes a `StaticBody2D` strip (`THICK` 40 px) `LIFT` (2) px above the road, rising from the road over `TAPER` (48) px at each end so a wheel meets no step, with its own physics material, so the wheels touch the strip and not the road under it, and draws a coloured band (`BAND` 24 px) with an edge line. Ice: friction 0.03, glints that flash. Tar: grip as normal, but `drag` 6 pulls every part of the car back (force = -speed x mass x drag, only while the car is not in the air, so a flight over it is free): at full throttle the car crawls at about 110 px/s; bubbles rise and pop. Belt: the strip's `constant_linear_velocity` is 450 px/s backwards, so the wheels are carried back (at full throttle the car makes about 190 px/s forward); ridges run backwards along it. Colours are drawn by code, to be replaced by `ice.png`, `tar.png`, `belt.png` later |
| `portal.tscn`, `portal.gd` | `Area2D` | The portal, a flat circle facing the camera (the car is drawn in front of it). Drawn by code, from one clock (`_t`): a soft orange halo, a vortex (56 stacked discs fading violet, orange, white-gold toward the middle, with 5 spiral arms turning at `swirl_speed`, which the fly-in will raise), a ring of 240 short arcs in three layers (dark red base, molten orange, thin white-hot line) whose heat is a smooth wave that drifts round the ring, 34 dark cracks across it, and `embers` sparks that drift off and up and fade. `radius` (280, the car is about 210 px long) and `ring_width` (46) set the size. Your picture `assets/portal.png` (the rusty plated gate with the violet world inside) is set as its `picture` and is shown at `radius` x 2 x 1.04 with a soft orange halo behind it (and the white core flaring over it in the fly-in), and the drawing below is hidden; clear `picture` to get the drawing back. It is also the sensor: a `Sensor` circle of `sensor_share` (0.6) of `radius` in the middle. When any part of the car touches it (the body or a wheel), `entered(car)` is sent once and `triggered` turns true; the car on the road under it, or flying past the ring, does nothing. Tick `show_sensor` to draw the circle in green. Then the fly-in (`_start_fly_in`, `_fly_step`): the car's `finished` turns true (controls dead, no more crash checks), its three bodies are frozen (kinematic; a body that becomes kinematic jumps back to where it was first placed, so each is put back at once) and every frame carried to the middle on a spiral: ease in over `fly_time` (1.5 s), swing round by `fly_turn` (2.2 rad) while shrinking to 3% (`body.scale`) and fading (the Car node's `modulate.a`, over the last 45%). The swirl speeds up to `fly_swirl` (6x), the core and halo flare (`_flare`), and a white `ColorRect` on a `CanvasLayer` (layer 50, above the HUD and touch buttons) fades in over the last 40%. `flash_peak` is sent when it is fully white, and `finished` after it has held `flash_hold` (0.4 s) |
| `chunk.tscn`, `chunk.gd` | `Node2D` | One piece of ground, 1600 px long: the rock fill (`ground_block.png`, drawn at `TEXTURE_SCALE` 0.6 so one picture is about 750 world px wide; its picture position comes from the world position, `world_uv()`, so it runs unbroken across pieces and into the loop), the rim (two `Line2D`s drawn by code, now dim: a wide faint `Glow` under a thin `Edge`, both orange-red and see-through) and the collision, all built from the points `track.gd` gives it |
| `car.tscn`, `car.gd` | `Node2D` | The car: puts the body and two wheels together with a groove joint on each wheel. `car.gd` holds the tuning (see the end of this section): it makes each wheel's spring and shock absorber as a push every physics frame, drives the rear wheel with torque from Left/Right, keeps the `battery`, `nitrogen`, `in_air`, `crashed`, `crash_reason`, `finished` (the car has flown into the portal; `controls_dead()` is `crashed or finished`, and the motor, thrusters, fans, wing and crash checks all ask it), `state`, `air` and `road_layers` values. `state` is one value for what the car is doing (`DRIVING`, `AIRBORNE`, `SUCTION`, `BOOST`, `CRASHED`): crashed beats boost (for `boost_duration` after a pad), which beats suction (any node in the group `fans` pulling), which beats airborne, which beats driving (`set_road_layers(layers)` sets which loop lanes the body and wheels touch besides the ground), and drains the battery by the motor's power (twist times wheel speed). `in_air` is true when neither wheel touches anything. Braking gives `regen_share` of its power back. At an empty battery the motor stops but the brake still works. `air` is set by the world and scales the in-air spin damping (0 = space: a spin never settles, and the wing doesn't tilt). The run is over (`crashed`, with a `crash_reason`) when: the body's roof lies on something for `crash_time` (CRASHED); the body falls below `fall_limit` (FELL, into a pit); or the battery is empty and the car stands still (under `stall_speed`) for `stall_time` (OUT OF BATTERY). The roof check: each frame it reads the body's contacts from the physics state, and a contact counts as roof when the surface's normal points against the body's up. Wheels are separate bodies, so a car upside-down on its wheels (top of the loop, hanging from a ceiling) is fine. Once crashed, the motor, thrusters and fans do nothing. `knock(velocity_change)` (a boulder's hit: all three bodies get the same change of speed; ignored for `hurt_cooldown` 0.8 s after a hit, and when the controls are dead; it never hurts or ends the run); `add_battery(amount)` and `add_nitrogen(amount)` refill and cap a store; `collect(kind, amount)` is what the pickups call (it also emits `collected(kind)`, which the HUD listens to). |
| `thruster.tscn`, `thruster.gd` | `Node2D` | One lift thruster, a child of the car body. Its red X axis points the way it pushes the car (up out of the roof; the gas goes the other way). While its key is held (`action`, or `both_action`, default Up, which fires both thrusters) and nitrogen is left, it pushes the body at its own position with `push` and uses `nitrogen_use_rate` nitrogen a second. It works on the ground and in the air. The car has two at the same distance either side of the balance point: a push away from the balance point turns the car (tail thruster: nose tips down; nose thruster: nose tips up), and equal pushes on both ends cancel the turning and lift the car straight up. While Drive (Right) is held, the push leans toward forward by `lean` (eased by `lean_speed`; the jet leans with it), so both together fly the car forward. It exposes `firing` (the wing reads it). It shows the nitrogen as a short white jet with blurred edges, drawn by code and no longer than a wheel is tall: three soft blobs stretched along it (a wide faint one, a denser one, a bright narrow one), each brightest at the nozzle and fading to nothing at the tip and sides (`exhaust_length` 40 px, `exhaust_width` 12, `exhaust_colour` cold white with a trace of blue). Only the clear-to-opaque half of a soft round blob texture is used (`_soft_blob`, made once). There are no puffs and no trail. It leans with the push. The jet's strength eases in fast and out slower (`level`) and is cut at once on a crash; `show_nozzle` draws a nozzle mark (off for both, which sit under the belly). It reads `nitrogen`, `crashed` and `infinite_energy` from the car (the body's parent) |
| `fan.tscn`, `fan.gd` | `Node2D` | One suction fan, a child of the car body, under the belly. Its `Feeler` (a `RayCast2D` along the fan's Y axis, which points out of the underside) finds the surface below. While its key is held (`action`, default Down), the battery is not empty and the surface is not steeper than `max_surface_angle`, it pulls the wheel on its side along the fan's own axis (out of the belly) with `pull`, at full strength within half of `reach` and fading to nothing at `reach`, and uses `battery_use_rate` battery a second. While pulling it draws the suction (`_draw`, all fading with `glow`, which eases in and out and is cut at once on a crash): a soft cone of light from the fan to the road point the feeler touches, 14 streaks of air that are pulled up from the road into the fan (faster as they near it), a spinning six-bladed rotor under the belly seen edge-on, three rings that shrink inward on the road (lying along its surface) and a few specks of dust lifted off it. It adds itself to the group `fans`. The pull goes on the wheel, not the body, so the tyres grip harder and the springs only carry the car's own weight (a pull on the body squashed the springs flat and the belly scraped the road). The body and wheels are excluded from the feeler, and the feeler looks at the same road layers the car does. It reads `battery` and `infinite_energy` from the car |
| `spoiler.tscn`, `spoiler.gd` | `Node2D` | The rear wing, drawn by code on top of the body picture (the picture has none). In the air, firing the nose thruster lifts its back edge and firing the tail thruster lowers it (it reads their `firing`), up to `max_tilt` at `tilt_speed`, easing back when you let go or land. Only the picture moves; the turning comes from the thrusters |
| `canopy.tscn`, `canopy.gd` | `Node2D` | The glass canopy on top of the car: `assets/upper_glass.png` at scale 0.055 (position (-12.72, -30.99) on the body), a picture only, with no weight and no collision, so it changes nothing about how the car drives. The picture is cut along two crack lines into three `Polygon2D` pieces (rear pillar, middle, windshield); their outlines are the `PIECES` list in the script (traced from the picture with a throw-away script; to change the cuts, trace again). When the run ends with CRASHED (a roof landing; not FELL, not OUT OF BATTERY), `_break()` hides the whole canopy and makes three `RigidBody2D` pieces in its place, as children of the scene root: each has the car's speed, a kick up (`kick.y` 260) and sideways (`kick.x` 130; the rear piece goes back, the windshield forward), a random spin up to `spin` 5, a friction 0.8 and `bounce` 0.3, and a shape cut from its outline. They collide only with the ground (layer 1); the car's body and wheels are on that layer too, so each piece ignores them and the other pieces (`add_collision_exception_with`), or they would start inside the car and be thrown out of it. Continuous collision is on, because thin pieces falling fast would pass through the road. The pieces stay until the restart reloads the scene |
| `hud.tscn`, `hud.gd` | `CanvasLayer` | The heads-up display, all drawn by code on a full-screen `Gauges` control (no pictures except the two symbols): two round dials in the top corners, Battery (electric blue ring, your lightning-bolt picture `assets/battery.png` in the middle, tinted red while low) top-left and Nitrogen (green ring, your N2 cylinder picture `assets/nitrogen.png` in the middle, tinted red while low) top-right. Each is a rust-iron bezel with 8 rivets and a light and shadow rim round a dark face (`DIAL_RADIUS` 38, `DIAL_MARGIN` 14), a 270 degree arc cut into `SEGMENTS` 24 by dark notches that fills clockwise from the bottom-left, the icon in the middle and the percentage under it (EMPTY at 0). The arc shows a pale ghost where the level just was (it drains away at `GHOST_FALL` 0.35 a second, so you see what thrust or a climb just cost), the dial flashes and glows in its own colour when a pickup refills it (it listens to the car's `collected` signal), and turns red and pulses below `LOW` 20%.  Nothing sits at the top-centre any more (the state and world texts were removed). A big label with the reason shows after the run ends; 1 second later any key reloads the scene (the car, battery, nitrogen and track start fresh). It only reads the car's `battery`, `nitrogen` and `state` and the worlds' `world_name` and `gravity`; the car doesn't know it exists. The message button (`MESSAGE_AT` (138, 40), a small iron round button with a red letter and an M under it, `_draw_message_button()`): a tap or click on it, or the M key, calls `toggle_messages()` on the group `messages` (the track opens or closes the message list) (`_message_asked()`; not while crashed, `MESSAGE_COOLDOWN` 0.6 s against a tap arriving twice, the letter flashes white when used).; the HUD is in the group `hud`. A menu button (three bars, `MENU_AT`, right of the message button) and the Escape key leave the run for `menu.tscn` |
| `car_body.tscn` | `RigidBody2D` | The body (friction 0, so if its belly ever touches a road it slides and doesn't drag): a `Sprite2D` (`Sleek White Tesla-Style Car Body Shell.png`, no wheels) at scale 0.1 and position (-0.85, -16.5), plus a `CollisionPolygon2D` with 86 points around it. The polygon has the same scale but sits at (-0.85, -24.6): the picture is 8.1 px lower than the collision on purpose, so the wheel arches in the picture are centred on the wheels (the arches are circles of radius 21.4 px, centred 8.1 px above the wheel centres of the old placement). The collision belly stays 8.1 px higher than the picture's belly, so the car clears the road and the inside of the loop as before. (Raising the wheels instead made the belly scrape on the loop curve: the loop failed 3 times in 8.) The polygon is a direct child of the body, because a collision shape only works as a direct child of its physics body. Two instances of `thruster.tscn`, one `spoiler.tscn` at the tail top (-92, -37), one `canopy.tscn` and two fans sit on it. The thrusters: `BackThruster` at the tail (-96, 4) and `FrontThruster` at the nose (96, 4, key X), both pointing up, 96 px either side of the middle and at the height of the balance point (so the forward push of a leaning jet doesn't turn the car). Two fans, `RearFan` and `FrontFan` (instances of `fan.tscn`), sit under the belly at x = -35 and +35 |
| `FrontWheel.tscn`, `RearWheel.tscn` | `RigidBody2D` | One wheel each: its picture (scale 0.0408, so the tyre is 20 px in radius) and a `CircleShape2D` of radius 20. Mass 2, friction 1.5, bounce 0, linear damping 0.1, angular damping 0.5, gravity scale 1. The damping modes are set to Replace, so those two damping values are exact |
| `sounds.gd` | `Node` (in the group `sounds`) | All the game's sound. It only watches the car, the worlds and `Progress.chapter`. Looping sounds run all the time with their volume eased (a silent loop is stopped; music and ambience ease over 2 s, effects over 0.15 s): `engine_loop` (volume 0.3 to 1.0 and pitch 0.7 to 1.5 follow the rear wheel's spin, silent when the controls are dead), `thruster_loop` (any thruster `firing`), `suction_loop` (any fan in the group `fans` is `active`), `wheel_rock_loop` (on the ground, by speed), `boulder_rumble_loop` (by the nearest node in the group `boulders`, silent beyond 900 px), the ambience (`ambience_earth_loop` on EARTH, `ambience_adrian_loop` on a world called ADRIAN, which does not exist yet) and the music (one track, `bg_roadster.mp3`, an `AudioStreamMP3` imported with `loop=true`, 3 minutes, playing all the time in every world and chapter at -17 dB; it steps back to 25% while the car flies into the portal; every other sound is a wav). One-shots come from a pool of 8 players with `play(name, extra_db, pitch, delay)`: pickups (the car's `collected` signal), `boost` (state turns BOOST), `landing` (louder with the fall speed, none under 250 px/s), `crash` plus `glass_break` 0.12 s later on a roof landing, a low `crash` on FELL, and, through `get_tree().call_group("sounds", ...)` from other scripts, `bridge_collapse` (from each slab as it lets go; at most one per 0.9 s), `portal_swell` (when the car enters the portal) and `title_card` (when a card starts to show) and `type_tick` (each letter of a title card: one of four real keyboard key presses, `type_key_1` to `type_key_4`, from the CC0 pack "keyboard soundpack 1" by unicaegames on OpenGameArt, a Cherry switch keyboard, trimmed to 0.14 s and normalised; pitch 0.95 to 1.08, -14 dB). `ui_click` is loaded but not used yet (there are no menus). Volumes are the `db` dictionary in the Inspector (0 is as loud as the file). Every player is put on the bus `Settings.bus_for(name)`: the music and ambience on Music, the motor, thrusters, suction fans and wheel gravel on Car, the rest on Master (see `settings.gd`) |
| `assets/audio/` | | The 20 sounds, made from the generator's downloads by `tools/make_sounds.py` and named as in `assets_prompts.txt`: loops are cross-faded so they join without a click (so they are a little shorter than the download), one-shots have their silence cut and a fade-out, every file's peak is -3 dB. All are 16-bit 48 kHz stereo WAV; Godot compresses them on import (QOA, about 5 times smaller, so the whole set is about 6 MB in the app). The ten loops have `edit/loop_mode=2` (forward) in their `.import` files; if Godot recreates an `.import` file, set it again |
| `tools/make_art.py` | | Not part of the game. Turns the downloaded pictures into `assets/` (cut-outs, crops, soft edges): `python3 tools/make_art.py [folder]` (default `~/Downloads`). Its `ART` list names each download (by the start of its file name), the result and how to cut the background (`alpha`, `black`, `blackfill`, `magenta`, `opaque`; see the top of the file). Used for the sky, the portal, the boulders, the ring, the bridge slab and pillar, the lava fall, the wrecks, the guardrail and the trees. Needs numpy and Pillow |
| `fonts/` | | `playfair_display.ttf` and `playfair_display_italic.ttf` (an elegant serif, for the card's kicker and title, and its italic accent words) and `eb_garamond.ttf` and `eb_garamond_italic.ttf` (a classic book serif, for the story line, and its italic accent words), all variable fonts from Google Fonts (open licence), used by the title cards only. The rest of the game still uses Godot's default font |
| `tools/make_sounds.py` | | Not part of the game. Turns the downloaded WAV files into `assets/audio/`: `python3 tools/make_sounds.py [folder]` (default `~/Downloads`; it matches each sound by the start of its file name). Per sound it lists the kind (loop or one-shot), the cross-fade or length cap. Needs numpy |
| `assets_prompts.txt` | | Not part of the game. Every picture and sound the story track and Adrian need: file name, size, and a generation prompt for each. Tick them off as they are added to `assets/` |
| `story.txt` | | Not part of the game. The plan for the story track: the ten Earth chapters, what each asks of the player, what must be built, the build order and open questions. Update it as the plan changes |
| `PHYSICS.md` | | Not part of the game. Every car push explained in plain words: forward, brake, thrust, suction, then suspension, spin in the air, worlds, boost, loop, battery, crash rules, and which file to open. Update it when the car's behaviour changes |
| `tools/trace_outline.gd` | | Not part of the game. Prints the outline of any picture's opaque part as points. Run: `Godot --headless --path . -s tools/trace_outline.gd -- res://assets/picture.png 8` (the last number is how far, in pixels, the outline may stray from the real edge) |
| `camera.gd` | `Camera2D` | Follows its `target`, set to the car's `CarBody` in the Inspector |
| `assets/` | | Only pictures the game uses are kept here (the unused ones, including the old grounds, rock tiles, far ruins and the big sky originals, were deleted; most originals are still in Downloads). In use: `ground_block.png` (the repeating ground, 1254 px square: your olive-green cratered terrain, used as it is; its left and right edges differ about twice as much as neighbouring columns do, so it may show a faint seam every 750 px), `rock_dark.png` (the dark rusted rock, your `Seamless Charcoal Rock and Rust Texture.png` with its levels lifted: the ground before ground_block, now unused), the crimson sky and prop pictures made by `tools/make_art.py` (listed in the rows above and below), `bg_nebula.png`, `bg_planet_a.png`, `bg_planet_b.png`, `bg_mist.png` (small space-sky layers), `upper_glass.png` (the canopy), the car body picture, and `audio/` (the sounds). The wheel pictures and the wheel with the brake caliper are in the project's top folder |

**Scene tree**

```
Node2D                    track.gd
├─ Background             background.tscn (see below)
├─ Ground (Node2D)        holds the ground pieces. Anything added after it draws in front of the ground
│  └─ Chunk, Chunk, ...   ground pieces added and removed by track.gd while you drive (4 at a time)
├─ HandMade (Node2D)      the hand-made pieces (the loop), made and deleted by track.gd. Drawn after the ground and before the car
├─ Car                    car.tscn (see below)
├─ Camera2D               camera.gd, target = Car/CarBody
├─ Worlds (Node)          worlds.gd: which world, its gravity and air
├─ Hud (CanvasLayer)      hud.tscn: battery dial (top-left), nitrogen dial (top-right)
├─ TouchControls (CanvasLayer)  touch_controls.tscn, on top of the HUD
└─ Sounds (Node)          sounds.gd: all the sound (it only watches the car, the worlds and the chapter)
```

**Ground piece** (`chunk.tscn`)

```
Chunk (Node2D)               chunk.gd
├─ Ground (Polygon2D)        the fill: ground_block.png repeated inside the outline
├─ Glow (Line2D)             a wide (12 px), faint ember-orange line along the top points
├─ Edge (Line2D)             a thin (3 px), bright amber line on top of it: the lit rim. The colours are `default_color` on these two nodes, in `chunk.tscn` and again in `loop.tscn` (keep them the same)
└─ StaticBody2D              solid ground
   └─ CollisionPolygon2D     the outline, plus a few extra points past each end so neighbours overlap
```

Neighbouring pieces ask `_height()` for the same x, so their surfaces match exactly. The collision of each piece reaches 4 points (64 px) into its neighbours, so a wheel never meets a seam. The track also runs flat to the left of x = 400, so it is endless in both directions.

**Background scene** (`background.tscn`), far to near. Each layer is a `Parallax2D`; the number is how much of the camera's movement it follows (0 = fixed to the screen, 1 = moves with the ground). The space layers fade out and the day layers fade in (`background.gd`) when the world changes

```
Background (Node2D)               background.gd: the fade
├─ SkyGradient (CanvasLayer, behind everything)   the space gradient, made in code, always there
├─ StarsLayer    0.02   Stars: stars.gd                     } space: shown
├─ NebulaLayer   0.05   bg_nebula.png, added to the sky     } on every
├─ PlanetsLayer  0.08   bg_planet_a.png, bg_planet_b.png    } world but
├─ MistLayer     0.25   bg_mist.png, added to the sky       } EARTH
├─ DaySky (CanvasLayer, just above SkyGradient)   a deep crimson gradient (`Gradient_day`), the painted `Backdrop` (`backdrop_ruins.png`, bottom at 0.72 of the screen height, fading into the gradient at its top) and the eclipse `Sun` (`sun_eclipse.png`, 120 px wide at 0.835, 0.1 of the screen, on the sun of the backdrop); the gradient is fixed to the screen, the picture and the sun slide slowly together (see `day_layer.gd`)
├─ CloudsFar     0.06   cloud1, 3, 5, 7 (fiery storm clouds, see-through), drifting at 6 px/s    } day: shown
├─ SmokeFar      0.10   two red smoke banks, standing 150 px above the screen bottom  } on EARTH
├─ CloudsNear    0.18   cloud2, 4, 6, bigger, drifting at 14 px/s                      }
├─ RuinsNear     0.28   three towers (tower5 to 7), standing on the screen bottom (equal area) }
└─ FogNear       0.40   the red fog band on the screen bottom, drifting at 10 px/s     }
```

Far things are lighter and nearer things darker. Every layer repeats often enough that something is always on screen.

Where a layer's picture sits is set by the position of the sprite **inside** the layer. A position set on the `Parallax2D` itself is ignored.

**Car scene** (`car.tscn`)

```
Car (Node2D)                  car.gd
├─ RearWheel (RigidBody2D)    RearWheel.tscn, x = -67.45
├─ FrontWheel (RigidBody2D)   FrontWheel.tscn, x = +67.45
├─ CarBody (RigidBody2D)      car_body.tscn (drawn after the wheels, so it covers them when they squash up)
│  ├─ BackThruster, FrontThruster (Node2D)   thruster.tscn, under the belly at the tail and the nose, pointing up, keys Z (back), X (front) and Up (both)
│  ├─ RearFan, FrontFan (Node2D)   fan.tscn, under the belly, key Down (each has a RayCast2D `Feeler`)
│  ├─ Spoiler (Node2D)       spoiler.tscn, the rear wing, tilts when a thruster fires in the air
│  └─ Canopy (Node2D)        canopy.tscn, the glass roof picture; breaks into three pieces on a roof crash
├─ RearSuspension (GrooveJoint2D)   wheel slides up and down a 25 px groove under the body
└─ FrontSuspension (GrooveJoint2D)  same
```

The groove only guides the wheel and stops it at the ends. The spring is a push that `car.gd` adds each frame: `stiffness * (rest_length - length) - damping * squash_speed`, applied to the wheel and, the other way, to the body. At rest each spring carries half the body, so it starts squashed by about 5 px. The ground piece has friction 1.5 too (`chunk.tscn`), because when two surfaces touch Godot uses the lower of their two frictions, so a 1.5 tyre on 1.0 ground would only grip at 1.0.

**Controls** (on a phone, the four touch buttons stand for the arrow keys)

| Key | Does |
|---|---|
| Right (`ui_right`) | Motor torque on the rear wheel, fading to nothing as it nears `max_angular_velocity`. While a thruster fires, it also leans the jets toward forward |
| Left (`ui_left`) | Braking torque while the rear wheel rolls forward, then reverse torque |
| Down (`ui_down`), held | Both fans pull the car toward the surface under it, as long as the battery lasts. Holds the car on a steep slope or upside-down on a ceiling |
| Z (`thrust_back`) | Fires the tail thruster: the tail lifts, the nose tips down. On the ground or in the air, uses nitrogen, shows a flame |
| X (`thrust_front`) | Fires the nose thruster: the nose lifts, the nose tips up |
| Up (`ui_up`) | Fires both thrusters: the car lifts straight up. With Right held as well, it flies forward |

**Who knows what**
- The track knows the ground points and the camera knows where to look. Neither reaches into the other. The scene tells the track and the camera what to follow (their `target`).

**Numbers you can tune**
- `car.gd`, all in the Inspector on the `Car` node: `body_mass`, `center_of_mass` (low and between the axles keeps it from flipping), `motor_torque` 250, `max_angular_velocity` 35, `braking_torque` 150, `reverse_torque` 100, `torque_scale` (turns the Nm numbers into Godot's pixel units; 700: a steep climb needs a run-up and full gas, 900 climbed anything), `torque_reaction` 0.15 (the share of the motor's twist that also turns the body the other way: gas lifts the nose, braking dips it), `spring_stiffness` 450, `spring_damping` 40, `max_travel` 36, `rest_length` 15, `infinite_energy` (ticked = nothing drains, for testing; it starts unticked, because the orbs on the track refill the battery), `battery_capacity` 100, `battery_drain_rate` 2.4 (battery per second at the motor's peak power; hard driving empties it in about a minute), `regen_share` 0.3, `crash_time` 0.2 (seconds the roof must lie on something), `fall_limit` 900 (a body below this y has fallen into a pit), `stall_time` 2 and `stall_speed` 8 (an empty battery and standing still ends the run), `boost_duration` 1.2 (how long BOOST lasts), `air_spin_damping` 6 (how fast the body's spin dies away while no wheel touches the ground; the car's own damping is switched to Replace so it is exact, and goes back to its ground value on landing), `nitrogen_capacity` 100 (compressed nitrogen for the thrusters; tank pickups refill it). On the `Canopy` node: `kick` (130, 260), `spin` 5, `piece_mass` 0.4, `bounce` 0.3. On the `Spoiler` node: `length` 24, `max_tilt` 0.45, `tilt_speed` 4. On each `Fan` node: `action`, `pull` 7000 (two fans give about 1.2 times the car's weight; below about 6500 each, the car falls off a ceiling), `reach` 80, `battery_use_rate` 1.5 (both fans: about 33 s of battery), `max_surface_angle` 180 (turn it down to stop the pull on steeper surfaces), `glow_colour`. On each `Thruster` node (`BackThruster`, `FrontThruster`): `action` (its own key), `both_action` (Up), `push` 6500 (both together are 13000, a bit over the car's weight of about 11800, so a full tank lifts the car about 650 px; HEAVY's 1.6 g needs about 9400 each and can't lift it), `nitrogen_use_rate` 15 (nitrogen per second; both together use 30, so 100 nitrogen lasts about 3.3 s, and a +25 tank gives under a second), `lean` 0.35 (radians, about 20 degrees: with Drive held the push goes up and forward; more than about 0.45 and the car can't hold its height while it flies forward), `lean_speed` 4, flame length, width and colours, `show_nozzle`. Wheel mass, friction and damping are on the wheel scenes
- `stars.gd`: `COUNT`, `SEED`
- `background.tscn`: each `Parallax2D`'s `scroll_scale`, and the sky `Gradient` colours (`Gradient_sky` space, `Gradient_day` Earth); the day pieces' look is the exports on each `day_layer.gd` node (pictures: `picture_width`, `count`, `base_y`, `height`, `tint`, `fill_below`, `seed_value`; backdrop: `backdrop_bottom`, `backdrop_fade`; sun: `sun_width`, `sun_at`)
- `background.gd`: `FADE_TIME`, `DAY_WORLD`. To give another world its own sky later, add the sky as a layer and make `day` one of several amounts
- `pickup.gd` (on the `Pickup` node): `kind`, `battery_amount` 20, `nitrogen_amount` 25
- `touch_controls.gd` (on the `TouchControls` node): `force_show` (on by default), `size_scale` 1, `forgiveness` 12. In `project.godot`: `display/window/handheld/orientation` is 4 (sensor landscape)
- `boost_pad.gd` (on the `BoostPad` node): `speed_gain` 500, `cooldown` 1, `length` 160, `colour`; the look's numbers are constants at the top (`INLAY_DEPTH`, `CURTAIN_HEIGHT`, `FLOW_SPEED`)
- `worlds.gd`: the `WORLDS` list (`name`, `gravity`, `air`), `WORLD_LENGTH` 20000, `EASE_RATE` 3. An `air` above about 1 doesn't help: the damping is only on the body, and the wheels carry some of the spin, so 6 is about the most that works
- `loop.gd` (on the loop scene): `radius` 250, `pitch` 0, `drift` 90, `thickness` 26, `entry_length`, `exit_length`, `lane_margin` 0.9 (radians either side of the top where both lanes are on; about the car's length over the radius). The loop only works with the fans on (hold Down), and it needs the run-down before it (the `drop` in `PIECES`: 250 px deep over 600 px): the car reaches about 740 px/s at the bottom. 250 is about the biggest it can do: at 300 the motor barely beats gravity on the vertical part of the wall and the car crawls up it at a few px/s. A bigger loop needs more speed at the bottom (a deeper, longer run-down, or boost pads) and more pull on the wall
- `track.gd`: `STEP` (a point every this many pixels), `CHUNK_LENGTH`, `PIECES_AHEAD` / `PIECES_BEHIND` (how many pieces exist around the target), `OVERLAP`, `BASE_Y` (average ground height), `HILL_HEIGHT` / `HILL_LENGTH` (big hills), `ROLL_HEIGHT` / `ROLL_LENGTH` (second wave; there are no small surface bumps any more, because the 4 px ripples made the car hop and, with a point every 8 px instead of 16, the loop failed more often), `FLAT_START`, `SLOT_START` / `SLOT_SPACING` / `SLOT_BLEND` / `SLOTS_NEAR`, `PICKUP_CHANCE` / `NITROGEN_CHANCE` / `NITROGEN_APART` / `NITROGEN_BEFORE` / `PICKUP_LOW` / `PICKUP_HIGH` (the orbs float 45 to 65 px above the ground, inside the car's reach: it is about 68 px tall, so no jump is needed), and the numbers of each hand-made piece in the `PIECES` table (`origin`, `drop`, `drop_start`, `drop_length`, `climb_start`, `climb_length`, `zone_start`, `zone_end`) In chapter 1: `WORN_ROUGHNESS`, `WORN_RAMP_FROM`, `WORN_RAMP_TO`, and the `POTHOLES`, `SLABS` and `CLIMBS` lists (what to change to make the first level harder or easier). `BACK_LIMIT` (x of the invisible wall behind the start).

## 1. A game is a loop

Nothing in a game is pre-recorded. About 60 times a second, the computer repeats three steps:

1. **Look**: which keys are pressed?
2. **Update**: move things and check whether anything hit anything.
3. **Draw**: paint the new picture.

One pass through these steps is a **frame**. Every line of game code serves one of the three steps.

## 2. Four building blocks

| Block | Plain meaning | Example |
|---|---|---|
| **Node** | One thing with one job | a picture, a physics body, a text label, a camera |
| **Tree** | Things inside things | the car holds its wheels; the game holds the car |
| **Scene** | A saved group of nodes you can reuse | "Car" saved once, placed anywhere |
| **Script** | The rules attached to a node | "when Space is held, push up" |

A node without a script only does its default job. A physics body, for example, just falls. The script is what makes it behave like *your* game.

**Rule:** a node only exists in the game once it's added to the tree with `add_child(thing)`. Creating it isn't enough.

## 3. Kinds of nodes, and `extends`

Godot comes with hundreds of ready-made kinds of node. Each kind already knows how to do one job. You never write those jobs yourself: you pick a kind and add your own rules on top.

**`extends` means "my script is a kind of ___".**
`extends RigidBody2D` means "this script is a RigidBody2D, plus my rules." It gets everything a RigidBody2D can already do, like falling, bouncing, and being pushed, for free. That's why a car script can call `apply_central_force(...)` without writing it: it came with RigidBody2D.

**Kinds are built on top of kinds.** Each kind gets everything from the kind above it, then adds one more ability. A RigidBody2D has a position because it's a Node2D underneath, and it can sit in the tree because it's a Node underneath.

```
Node                             sits in the tree, runs a script; nothing visible
├─ CanvasItem                    can be drawn
│  ├─ Node2D                     lives in the game world: has a position and rotation
│  │  ├─ Sprite2D                draws a picture
│  │  ├─ Polygon2D               draws a filled shape
│  │  ├─ Camera2D                chooses which part of the world you see
│  │  ├─ RayCast2D               an invisible line that reports what it hits
│  │  ├─ CollisionShape2D        an invisible outline, used for touching
│  │  └─ CollisionObject2D       can touch things
│  │     ├─ Area2D               notices things entering it, doesn't block them
│  │     └─ PhysicsBody2D
│  │        ├─ StaticBody2D      solid, never moves (ground, walls)
│  │        ├─ RigidBody2D       moved by physics: gravity, pushes, bounces
│  │        └─ CharacterBody2D   moved by your code, but still stops at walls
│  └─ Control                    lives on the screen, not in the world (menus, text)
│     ├─ Label                   shows text
│     ├─ Button                  a clickable button
│     └─ ProgressBar             a fill bar (battery, health)
├─ CanvasLayer                   a screen layer that ignores the camera (keeps the score display on top)
├─ Timer                         counts down, then announces "timeout"
└─ AudioStreamPlayer             plays a sound
```
Some in-between kinds are left out to keep it short.

**Which kind to pick:**

| I want… | Use |
|---|---|
| the ground | StaticBody2D |
| the car | RigidBody2D (physics drives it) or CharacterBody2D (your code drives it) |
| a checkpoint or finish line | Area2D |
| the boss script that runs the game | Node2D |
| score or battery on screen | CanvasLayer holding Labels / a ProgressBar |
| a sound | AudioStreamPlayer |

**A body needs a shape.** Physics kinds (StaticBody2D, RigidBody2D, CharacterBody2D, Area2D) don't know their own size. Give each one a CollisionShape2D child, or it can't touch anything. Godot shows a yellow warning triangle until you do.

**A body needs a look.** The collision shape is invisible, so add a Sprite2D or Polygon2D child to show something. A typical car is three nodes:

```
Car (RigidBody2D)       ← the script goes here, and starts with: extends RigidBody2D
├─ CollisionShape2D     ← its outline, for touching
└─ Sprite2D             ← its picture
```

**Rule:** a script with `extends X` only goes on a node that is an X, or a kind built on top of X. An `extends RigidBody2D` script can't go on a Label.

**To see everything a kind can do,** hold Cmd and click its name in the script editor, or press F1 and search for it. The page lists its abilities, including the ones it got from the kinds above it.

## 4. Every script has the same shape

The parts always come in this order:

```gdscript
extends RigidBody2D                 # 1. What I am (here: a physics body)

const THRUST := 3000.0              # 2. Settings: numbers you tune, written in CAPS

var battery := 100.0                # 3. Memory: values that change while playing

func _ready() -> void:              # 4. Setup: runs once, when I enter the game
	battery = 100.0

func _physics_process(delta: float) -> void:   # 5. Every frame: the loop from section 1
	if Input.is_action_pressed("ui_accept"):
		apply_central_force(Vector2.UP * THRUST)
		battery -= 20.0 * delta

func _crash() -> void:              # 6. Helpers: small named jobs the parts above use
	pass
```

Once you know this shape, every script reads the same way. You learn what the thing is, what you can tune, what it remembers, what it does once, and what it does every frame.

## 5. Rules Godot forces (can't be removed)

1. **The first line says what the script is.** `extends Node2D`, `extends RigidBody2D`, and so on. This decides which built-in abilities the script gets.
2. **Godot calls some functions for you, by exact name.** You never call these yourself:
   - `_ready()` runs once, at the start.
   - `_process(delta)` runs every frame. Use it for things like the camera and on-screen text.
   - `_physics_process(delta)` runs every physics step, a steady 60 per second. Use it for anything that moves by physics.
3. **`delta` is the time since the last frame, in seconds** (about 0.016). Multiply by it so things happen *per second*, not per frame. `battery -= 20 * delta` means "lose 20 per second", whether the computer is fast or slow.
4. **Indentation is meaning.** A line pushed in by a tab belongs to the line above it. Wrong indentation gives you a different program or an error.
5. **y goes DOWN.** `(0, 0)` is the top-left corner, and a bigger y is lower on screen. So "up" is negative y: `Vector2.UP` is `(0, -1)`.
6. **Physics bodies move by forces, not by teleporting.** Push them with `apply_force`. If you set their position every frame, the physics fights you.
7. **`:=` creates and `=` changes.**
   - `var speed := 5.0` creates a new value, and Godot guesses its type.
   - `speed = 10.0` changes a value that already exists.
   - Using `:=` on something that already exists is an error. This broke the old car code.
8. **When Godot can't guess a type, write it.** This project treats unclear types as errors. If you see "inferred from a Variant", write the type yourself, like `var t: float = clamp(x, 0.0, 1.0)`. This broke the old code twice.

## 6. Our habits (our choice, followed everywhere)

Godot doesn't force these. We keep them so the code stays easy to find and read.

1. **One file, one job.** Car feel lives in the car file and terrain lives in the terrain file. For any change, there is exactly one place to look.
2. **Tunable numbers sit at the top** as CAPS settings with a short comment. You can change how the game feels without reading any logic.
3. **Things announce, the boss decides.** A **signal** is an announcement. The car says "I crashed" and doesn't care who's listening. The main script hears it and decides what happens: freeze, show a screen, play a sound. The car never touches the score or the screen itself.
   - A parent talking to its child calls it directly: `car.respawn()`.
   - A child talking to its parent announces: `crashed.emit()`.
4. **One boss runs the game's state.** Only the main script knows and changes whether we're in the menu, playing, crashed, or won.
5. **A name's style tells you what it is:**

| Looks like | Means |
|---|---|
| `MAX_SPEED` | a setting |
| `battery`, `apply_thrust()` | a value, or an action |
| `Car`, `TrackGenerator` | a kind of thing you can create |
| `_crash()` | used only inside this file |

## 7. Reading any script in 4 steps

1. First line: what is this thing?
2. CAPS settings: what can be tuned?
3. `_ready()`: what gets set up at the start?
4. `_process` / `_physics_process`: what happens every frame? Follow the helper names it calls.

Skip everything else until you need it.

## 8. How a change travels

**"Make the thruster stronger."**
1. Which job is it? Car movement, so the car file.
2. Is it a number? Yes, so look at the CAPS settings at the top.
3. Change `THRUST`, save, and press F5.

**"Show a different message when I crash."**
1. Who decides what happens on a crash? The boss (the main script), not the car.
2. Find the function that listens for the crash announcement and change its text.

If you can answer "which job is this?", you know which file to open.

## 9. Most-used syntax (cheat sheet)

Copy these shapes. The note after `#` on each line says what it does.

**Notes**
```gdscript
# Anything after # is a note for humans. Godot ignores it.
```

**Storing values**
```gdscript
var lives := 3                   # a value that can change; Godot guesses the type
var speed: float = 200.0         # same, with the type written out
const MAX_SPEED := 600.0         # a setting that never changes
@export var jump := 400.0        # also appears in the editor's Inspector panel, so you can tweak it without code
```

| Type | Holds | Example |
|---|---|---|
| `int` | a whole number | `3` |
| `float` | a number with decimals | `2.5` |
| `bool` | yes or no | `true`, `false` |
| `String` | text | `"Mars"` |
| `Vector2` | a point or direction (x, y) | `Vector2(100, -50)` |
| `Color` | a color (red, green, blue, see-through) | `Color(1, 0, 0)` |
| `Array` | a list | `[10, 20, 30]` |
| `Dictionary` | a list of labeled values | `{"name": "Mars", "gravity": 0.38}` |

**Math**
```gdscript
score = score + 10           # add
score += 10                  # same thing, shorter
battery -= 5 * delta         # lose 5 per second
var half := speed / 2        # / divides, * multiplies
```

**Decisions**
```gdscript
if battery <= 0:
	print("Empty")
elif battery < 20:               # "else if": checked only when the line above was false
	print("Low")
else:                            # when nothing above was true
	print("Fine")

# compare with:  ==  equal   !=  not equal   <  >  <=  >=
# combine with:  and   or   not
if is_grounded and not is_crashed:
	drive()
```

**Repeating**
```gdscript
for i in range(5):           # runs with i = 0, 1, 2, 3, 4
	print(i)

for planet in planets:       # runs once for each item in a list
	print(planet)

while battery > 0:           # repeats until the condition is false (if it never becomes false, the game freezes)
	battery -= 1
```

**Functions**
```gdscript
func add_score(points: int) -> void:     # -> void means "gives nothing back"
	score += points

func is_low() -> bool:                    # -> bool means "gives back yes or no"
	return battery < 20

add_score(100)                            # use (call) a function
if is_low():
	print("Recharge!")
```

**Lists**
```gdscript
var scores := [10, 20]
scores.append(30)                        # add to the end
var count := scores.size()               # how many items: 3
var first: int = scores[0]               # first item: 10 (counting starts at 0)

var planet := {"name": "Mars", "gravity": 0.38}
var gravity: float = planet["gravity"]   # read a labeled value: 0.38
```
Values read from a list always need their type written out (section 5, rule 8).

**Reading keys**
```gdscript
if Input.is_action_pressed("ui_right"):          # true every frame while the key is held
	drive()
if Input.is_action_just_pressed("ui_accept"):    # true only on the frame it's first pressed
	jump()
```
Built in: `ui_left`, `ui_right`, `ui_up`, `ui_down` are the arrow keys, and `ui_accept` is Space or Enter. Add your own keys in Project → Project Settings → Input Map.

**Moving things**
```gdscript
position = Vector2(100, 200)             # place it (x goes right, y goes down)
position.x += 50                         # move it 50 to the right
rotation_degrees = 90                    # turn it, in degrees

# Physics bodies (RigidBody2D): push them, don't place them.
apply_central_force(Vector2(500, 0))     # a steady push, applied every frame
apply_central_impulse(Vector2(0, -300))  # one sudden kick (here: upward)
var how_fast := linear_velocity.length() # current speed, as one number
```

**Finding, creating, removing things**
```gdscript
@onready var car: RigidBody2D = $Car     # grab the child node named "Car" from a scene built in the editor

var label := Label.new()                 # create a node in code
add_child(label)                         # put it in the game; it doesn't exist until you do this

label.queue_free()                       # remove it from the game safely
```

**Announcements (signals)**
```gdscript
# In the script that announces (the car):
signal crashed                           # 1. declare "I can announce this"
crashed.emit()                           # 2. announce it

# In the script that listens (main):
car.crashed.connect(_on_car_crashed)     # 3. "when the car announces crashed, run this function"

func _on_car_crashed() -> void:
	print("Car crashed!")
```

**Waiting**
```gdscript
await get_tree().create_timer(1.5).timeout    # pause this function for 1.5 seconds, the game keeps running
```

**Text on screen**
```gdscript
label.text = "Score: " + str(score)      # join text; str() turns a number into text
label.text = "Score: %d" % score         # same result; %d means a whole number
label.text = "Speed: %.1f" % speed       # %.1f means a number with 1 decimal
```

**Random numbers**
```gdscript
var size := randf_range(1.0, 3.0)        # random decimal between 1 and 3
var roll := randi_range(1, 6)            # random whole number, like a dice roll
```

**Loading files**
```gdscript
var sky: Texture2D = load("res://assets/sky.png")   # res:// means "this project's folder"
```

**Naming a script so others can use it**
```gdscript
class_name Car                           # now other scripts can write Car.new() or var c: Car
```

**Checking your code while it runs**
```gdscript
print("battery is ", battery)            # shows in the Output panel at the bottom of Godot
```
