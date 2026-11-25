# Roadster plan

A Tesla Roadster (SpaceX edition) demonstration game: an endless track with unique tracks mixed in, and everything runs on physics.

## Approach
- Physics drives everything: forces, gravity, no air in space.
- The car is a body with two round wheels joined to it by springs. The wheels are what touch the ground.
- The motor and the suction fans use a battery. Thrusters use nitrogen (compressed gas). The battery and the nitrogen are each refilled by their own pickups on the track (phases 12 and 18). Thrusters and suction fans are pushes applied by code at points on the car. Two lift thrusters (tail and nose) push up: one tips the car, both lift it, and Drive leans them forward to fly. Suction pushes toward the surface under the car, so the car can stick to steep, curved or upside-down tracks.
- All car numbers (weight, engine power, grip, suspension, thruster power, nitrogen, fan power, energy, energy use, max surface angle) sit in one list at the top of `car.gd`.
- The track is a list of points made by code. Collision comes from the same points.
- No big pictures. The ground is one small repeating tile plus a thin lit rim line drawn by code. The background is blocks: filled shapes and colours drawn by code. The car is drawn by code.
- Only the part near the camera exists. New pieces appear ahead, old ones are deleted behind.

## Features
- Car with wheels and suspension, driven by left/right
- Two lift thrusters, tail and nose (nitrogen, shown as a short white jet with blurred edges): tip the car in the air, lift it off the ground, and fly it forward with Drive. A rear wing that tilts with them
- Battery that the motor and suction fans drain, with braking giving some back
- Suction fans to stick to steep and looping tracks
- The run ends on a roof landing, a fall into a pit, or an empty battery with the car standing still: controls go dead, the reason shows, any key restarts from the start
- Camera that follows the car
- An invisible wall behind the start, so the car cannot go back past it
- Endless generated track
- Unique hand-made tracks between generated ones, including a loop
- Two kinds of pickup on the track: battery orbs and nitrogen tanks
- Gravity that differs per world
- Ludicrous boost pads
- Gaps to cross
- A glass canopy that breaks apart on a crash
- Runs on phone

## Keys
Left / Right: brake and drive. Z / X: tail / nose thruster (tip the car). Up: both thrusters (lift). Right with thrusters: fly forward. Down (held): suction.

## Phases

| # | Phase | Done when |
|---|---|---|
| 1 | **Body and wheels** | A plain car with the right proportions, cabin and hood collision shapes, and the engine driving the wheels over the ground *(built)* |
| 2 | **Camera** | The camera follows the car, and the track builds around it *(built)* |
| 3 | **Suspension** | The body bounces on springs, with no flipping or stalling on hills *(built)* |
| 4 | **Air check, battery, nitrogen** | The car knows when no wheel touches the ground. The motor drains a battery (braking gives some back), nitrogen (compressed gas) exists for the thrusters, both show as gauges on screen, and a checkbox turns all draining off for testing *(built)* |
| 5 | **Rear thrusters** | Up pushes the car forward in the air, drains nitrogen, shows a flame. Jumps work *(built; replaced by phase 15)* |
| 6 | **Spoiler and air control** | In the air the car tilts and the spin settles instead of tumbling forever *(built; the tilting now comes from phase 15)* |
| 7 | **Suction fans** | Holding Down keeps the car on a steep slope it otherwise slides off. Energy drains. Off past the max angle *(built)* |
| 8 | **Test loop** | One hand-made loop where the car drives all the way round upside-down and comes down *(built)* |
| 9 | **Car looks** | The body and wheels are pictures. Drawn by code on top: nozzle marks, a tilting rear wing, a soft fan glow, and flames with a white-hot core that fade out *(built)* |
| 10 | **Animation states** | One `state` value (driving, airborne, suction, crashed) shown on screen. The wheels, flames and fan glow already follow the physics. Boost joins with the boost pads *(built)* |
| 11 | **Track and background** | Endless track and the sky layers *(built)* |
| 12 | **Unique tracks and pickups** | Hand-made pieces are inserted between generated ones and join cleanly. Battery pickups on the track refill the battery *(built)* |
| 13 | **Space physics** | Gravity and air per world, boost pads, a gap to cross (a pit: falling in ends the run). A run also ends when the battery is empty and the car stands still *(built)* |
| 14 | **Phone** | Touch buttons replace the keys, landscape lock. Exporting to a phone is done from the editor (Project, Export) *(built)* |
| 15 | **Lift thrusters** | A thruster at the tail (Z) and one at the nose (X), both pushing up: the tail one tips the car nose-down, the nose one tips it nose-up, and Up fires both to lift it off the ground. With Drive held as well the jets lean back and the car flies forward. Six touch buttons *(built)* |
| 16 | **Canopy** | A glass roof picture on the car. On a roof crash it breaks into three pieces that fly off and land on the road *(built)* |
| 17 | **Smooth track and wheel fit** | The track has big hills only, no small bumps, with a clean lit edge. The car picture sits so the wheels fill their arches *(built)* |
| 18 | **Pickups and HUD** | Two pickup kinds (battery, nitrogen) refill their own store. The HUD is two round rusted dials in the top corners (battery left, nitrogen right) with ghost, flash and low warning. The buttons show on every device and light up while held; they are six identical round rusted buttons placed for the thumbs *(built)* |
| 19 | **Earth sky** | The sky for EARTH is a red ruined city under a black eclipse sun, with red storm clouds, smoke columns, near ruins and fog, made from your pictures. It fades to the space sky on the other worlds *(built)* |
| 20 | **Story track** | Earth becomes ten chapters in order, each a hand-made piece with its own challenge, ending with a flight through a portal to Adrian. Plan and build order in `story.txt` *(built: all ten chapters, restart at the chapter start, title cards; to tune by playing)* |
| 21 | **Portal** | A glowing front-view portal hangs in the sky past the last ramp. Flying into it shrinks the car into it, flashes white and changes the world. Drawn by code now; your picture replaces it later. Sub-phases below *(planned)* |
| 22 | **Sound** | All 20 sounds from `assets_prompts.txt` play: an electric engine whine that follows the wheel, thrusters, suction, gravel, boulders, ambience by world and one looping music track, `bg_roadster.mp3`, in every world and chapter, and the event sounds (pickups, boost, landing, crash and glass, bridge slabs, portal, title cards). Volumes tuned in the Inspector on the `Sounds` node *(built)* |
| 23 | **Crimson look** | The ground is your olive cratered terrain (`ground_block.png`) with no separate road strip (the ground picture runs right up to the top edge, which only has a thin orange rim line), the sky is the red ruined city, and the portal, boulders, ring, bridge slabs and pillars, lava falls and the roadside truck wreck, guardrail and trees are your pictures. Not used yet: ice, tar and belt patches (still drawn by code), `cliff_wall`, `ramp`, the pipe bridge and the cable bundle *(built)* |
| 24 | **Worn road (level one)** | Chapter 1 is no longer a smooth road: a surface that gets rougher, potholes, raised slabs and two steep climbs ending in a crest. The car is softer and the gas lifts the nose, like Hill Climb Racing. Tested by a simulated driver, to be tuned by playing; the later chapters get the same treatment one by one *(built for chapter 1)* |
| 25 | **Intro card** | The game opens on "EARTH IS DYING / You are the last hope. Drive into the wormhole 'they' left for us."; every title card is typed letter by letter in a narrow ornate card on the left (cut corners, a double rust-gold line, diamond sparkles, a divider under the title, italic accent words; as wide as the Brake and Drive plate and growing deeper as it types) in Playfair Display and EB Garamond, with real keyboard key sounds (`type_tick`, CC0 pack), the card stands right behind the car, and a small letter button next to the battery dial (or the M key) opens a list of every message so far (newest first); choosing one types it out again, and the last chapter is called THE WORMHOLE *(built)* |
| 27 | **Main menu** | The game opens on a menu over `first_page.png`: PLAY (a page of world cards, pick one, START), GARAGE (one car), SETTINGS (Music and Car sounds, on or off, saved) and no UPGRADES. A menu button and Esc in the game go back to it *(built; all four worlds start correctly, tested headless)* |
| 28 | **Menu polish** | Metal buttons (bevel, scan lines, sheen sweep, corner brackets, a spark on PLAY and START, press ripple, hover tick), pages that slide and fade, a drifting picture, keyboard and controller navigation with a bright frame on the chosen item, a world details panel (name and line) and START naming the world, volume sliders with a test sound and RESET in settings, larger touch targets *(built; keyboard navigation and sliders tested headless)* |
### Portal sub-phases
The portal is a flat circle facing the camera, like the sun. The car is drawn in front of it, and a small invisible area in the middle starts the fly-in. Each sub-phase is tested before the next.

| # | Sub-phase | Done when |
|---|---|---|
| 21a | **Look, drawn by code** | `portal.tscn`: a thick fiery ring, a swirling white-gold vortex with a violet edge, drifting sparks, a soft glow. About 560 px wide, 2.5 car-lengths (4 to 5 would not fit the screen). One `picture` slot: when you fill it, your image is shown and the code drawing is hidden *(built)* |
| 21b | **Placed and sensed** | The portal hangs at a set spot past the ramp lip, behind the car. An invisible circle in its middle tells when the car enters. Missing it does nothing, the car falls into the pit and restarts the chapter *(built; it hangs over the pit of chapter 10, 430 px up and 1000 px past the ramp lip)* |
| 21c | **Fly-in** | On entering: controls go off, the car shrinks and fades into the centre, the screen flashes white, the swirl speeds up and a swell plays when the sound exists *(built, without the sound; the run restarts after the flash until 21d)* |
| 21d | **World change** | The flash ends Earth: the sky fades to the next world (the Moon until Adrian exists), the arrival card shows, the car lands at its start *(built, without the chapter list: the portal sends you to the start of the Moon with a card, and a death there reloads the whole game from the Earth start)* |
| 21e | **Tune** | Size and height set by testing: a full tank reaches it with some to spare, and a good ramp run can't pass under it |
