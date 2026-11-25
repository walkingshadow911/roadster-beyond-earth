# Car Physics, in Plain Words

Everything the car does comes from pushes. Nothing is faked or moved by hand: Godot's physics moves the car, and our code only adds pushes. Distances are in pixels (px). The car is about 212 px long.

Two words used below:
- **Push (force)**: shoves a thing in a straight line.
- **Twist (torque)**: turns a thing round, like a hand on a steering wheel.

## 1. What the car is made of

The car is **three separate physics things**, not one:

| Part | Weight | What it does |
|---|---|---|
| Body (`car_body.tscn`) | 8 | The shell. Slippery (friction 0), so if its belly touches the road it slides and doesn't drag |
| Rear wheel | 2 | Gets the motor's twist |
| Front wheel | 2 | Rolls freely |

Each wheel hangs under the body on a **groove** (a 25 px slot it slides up and down in). The groove only guides it. The springing is our own push (see 6).

The body's balance point is set low, 5 px below the axles (`center_of_mass`). That keeps the car from tipping over on hills.

**Grip:** the tyres and the ground both have friction 1.5. When two surfaces touch, Godot uses the lower of the two numbers, so both must be high.

All the car's code is in `car.gd`. The thrusters and fans have their own small files.

## 2. Forward (Right key, DRIVE button)

**What happens:** the motor twists the rear wheel. The tyre grips the road, and the car is pulled along.

**The twist gets weaker as the wheel speeds up.** At rest it is full strength (250). At 35 turns a second (about 700 px/s) it is zero. That is why the car has a top speed from the motor alone. Downhills and boost pads can still take it faster.

**The cost:** the battery drains by the motor's power (twist times wheel speed). Standing still with the key held costs almost nothing, because the wheel isn't turning. Hard driving empties a full battery in about a minute.

**Empty battery:** the motor does nothing.


Numbers (on the `Car` node): `motor_torque` 250, `max_angular_velocity` 35, `torque_scale` 700 (turns our small numbers into Godot's pixel units; raise it for more climbing power: at 900 the car climbed anything, at 700 a steep climb needs a run-up and full gas), `torque_reaction` 0.15 (the share of the motor's twist that also turns the body the other way, so gas lifts the nose and braking dips it, like Hill Climb Racing; it also works in the air), `battery_drain_rate` 2.4.

## 3. Brake (Left key, BRAKE button)

**What happens depends on how the rear wheel is turning:**
- **Rolling forward:** a twist against the wheel slows it down. It is capped so one frame of braking can never spin the wheel backwards.
- **Stopped or rolling backwards:** the same key now twists it backwards, so the car reverses. This fades out at 35 turns a second backwards.

**Braking gives power back:** 30% of the braking power flows into the battery (`regen_share`).

**Empty battery:** braking still works, but reversing doesn't.

Numbers: `braking_torque` 150, `reverse_torque` 100, `regen_share` 0.3.

## 4. Thrusters (Z back, X front, Up both)

**Two thrusters, both pointing up** out of the car: one at the tail (BACK), one at the nose (FRONT), the same distance from the balance point. They work on the ground and in the air.

| Press | Fires | What the car does |
|---|---|---|
| Z (BACK) | the tail thruster | the tail lifts, the nose tips **down** (forward) |
| X (FRONT) | the nose thruster | the nose lifts, the nose tips **up** (back) |
| Up (BOTH) | both | the whole car lifts straight up, no tipping |

**Why:** a push away from the balance point turns the car, like pushing one end of a seesaw. Two equal pushes at both ends cancel the turning, so the car only goes up. Tipping the car is how you steer in the air.

**Lifting:** each pushes 6500, so both together are 13000 against a car weight of about 11800. That is a slow climb, not a launch. A full tank (3.3 s) lifts the car about 650 px.

**Flying forward:** while Drive (Right) is held, both jets lean back by 20 degrees, so their push goes up *and* forward. With both firing, the car flies forward without tipping, and speeds up by about 370 px/s each second. The lean eases in and out, and the flame leans with it.

**The cost:** nitrogen, 15 a second per thruster, so both together use 30 a second. Nitrogen is compressed gas in a tank: it refills only from the nitrogen tank pickups on the track (+25 each, which is under a second of both thrusters).

**ADRIAN world (was HEAVY):** gravity is 1.6 there, so the car weighs about 18800 and both thrusters can't lift it (they would need about 9400 each). They still tip it.

You see a short white jet of compressed nitrogen with soft, blurred edges under the belly at each end, about as long as a wheel is tall.

Numbers (on each thruster node, `BackThruster` and `FrontThruster` in `car_body.tscn`): `push` 6500, `nitrogen_use_rate` 15, `lean` 0.35 (radians), `action` (its own key), `both_action` (Up).

## 5. Suction (Down key, SUCTION button)

**What happens:** two fans under the belly pull the car toward whatever is below it. That holds the car on steep slopes, and even upside-down on a ceiling.

**How a fan works:**
1. It looks straight out of the belly with an invisible line, 80 px long (`reach`).
2. If the line hits a surface, it pulls. **Full strength** within 40 px, **fading to nothing** at 80 px. So it pulls harder the closer the road is.
3. The pull goes on the **wheel** on that side, not the body. A pull on the body squashed the springs flat and scraped the belly on the road. A pull on the wheels presses the tyres down, so they grip.
4. If no surface is in reach, there's no pull.

**The pull:** each fan pulls 7000. Together that's about 1.2 times the car's weight, so the car can hang from a ceiling. Below about 6500 each, it falls off.

**The cost:** the battery, 1.5 a second per fan, so both together empty a full battery in about 33 seconds. An empty battery turns the fans off.

**The loop only works with Down held.** The car needs the pull to stay on the wall.

Numbers (on each `Fan` node): `pull` 7000, `reach` 80, `battery_use_rate` 1.5.

## 6. Everything else

### Suspension
Each wheel has a spring and a shock absorber (our code, every frame):

```
push = stiffness × (how far squashed) − damping × (how fast it's squashing)
```

The same push goes on the wheel and, the other way, on the body. The spring holds the body up and smooths bumps. The damping stops it bouncing forever. At rest each spring carries half the body, so the car sits about 5 px lower than when empty.

Numbers: `spring_stiffness` 450 (it was 800: softer, so the body sinks about 9 px at rest and rocks on a rough road), `spring_damping` 40, `max_travel` 36, `rest_length` 15.

### Spin slows down in the air
While no wheel touches anything, the body's spin is slowed (`air_spin_damping` 6), so a tip from the thrusters settles instead of going on forever. On landing it goes back to normal. In space (the Moon) there is no air to do this, so a spin never settles.

### The rear wing
It is **only a picture**. In the air it tilts when a thruster fires (the nose thruster lifts its back edge, the tail thruster lowers it) so you can see you are steering. The real turning comes from the thrusters. It doesn't tilt in space or with no fuel.

### Gravity and the worlds
Every 20000 px the world changes, and the list repeats:

| World | Gravity (Earth = 1) | Air |
|---|---|---|
| EARTH | 1.0 | full |
| MOON | 0.17 | none |
| MARS | 0.38 | thin (0.4) |
| ADRIAN | 1.6 | full |

Gravity changes smoothly over about a second, so you feel it drift. Lower gravity means longer jumps and slower falls. Air only changes the spin slowing above.

File: `worlds.gd`.

### Boost pads
A strip on the road. When any part of the car touches it:
- The body and **both wheels** each get +500 px/s along the road.
- The wheels start turning at the matching rate, so the tyres don't fight the ground.
- The state becomes BOOST for 1.2 seconds.
- The pad needs 1 second before it can fire again.

Files: `boost_pad.gd`, and `boost()` in `car.gd`.

### The loop
The road circles once and comes back down across itself. If there were one road, the car would hit the part it is passing through. So the loop is **two roads on two invisible layers**: the way up, and the way over and down. The car only touches the layer it is on, and drives straight through the other.

Four invisible sensors on the road switch the car from one layer to the next, and each only switches a car that is on the right layer to begin with. Near the top both layers are on, so you can't see the switch.

Files: `loop.gd`, and `set_road_layers()` in `car.gd`.

### Battery and nitrogen
| | Used by | Refilled by |
|---|---|---|
| Battery (100) | the motor, the fans | braking (30% back), and the glowing orbs on the track (+20 each) |
| Nitrogen (100) | all thrusters | the mint nitrogen tanks on the track (+25 each) |

### How the run ends
The run is over, and every control goes dead, when:

| Reason | What it takes |
|---|---|
| CRASHED | The **roof** lies on something for 0.2 s. A roof contact means the surface pushes against the body's own up. Wheels are separate, so an upside-down car on its wheels (the top of the loop) is fine |
| FELL | The body falls below y = 900 (into a pit) |
| OUT OF BATTERY | The battery is empty and the car is nearly still (under 8 px/s) for 2 s |

Press any key one second later to start again.

### The glass canopy
The glass roof (`canopy.gd`) is only a picture while you drive: no weight, no collision, so it changes nothing. When a run ends with **CRASHED** (a roof landing), it breaks into three pieces (rear pillar, middle, windshield). Each becomes its own physics body that:
- keeps the car's speed and gets a kick up, sideways (the rear piece goes back, the windshield forward) and a spin;
- falls under the world's gravity (so it floats on the Moon) and lies on the road;
- ignores the car, so it never jams in it.

Falling into a pit or running out of battery doesn't break it.

### What the car is "doing"
`car.gd` keeps one word for it, which the screen label shows. The first that fits wins:

1. **CRASHED**: the run is over
2. **BOOST**: for 1.2 s after a pad
3. **SUCTION**: any fan is pulling
4. **AIRBORNE**: neither wheel touches anything
5. **DRIVING**: otherwise

## 7. What happens every frame

`car.gd` runs these in order, about 60 times a second:

1. Spring pushes on both wheels and the body
2. The motor or brake (Left or Right)
3. Check: is a wheel touching anything? (sets "in the air")
4. Set the body's spin slowing (air or ground)
5. Count down the boost timer
6. Check whether the run is over
7. Work out the car's state

The thrusters and fans each run their own frame check at the same time. They read `in_air`, `nitrogen`, `battery` and `crashed` from the car.

## 8. Which file to open

| To change… | Open |
|---|---|
| Speed, climbing, braking, springs, battery, crash rules | `car.gd` (all in the Inspector on the `Car` node) |
| The thrusters | `thruster.gd`, and the numbers on each thruster in `car_body.tscn` |
| Suction | `fan.gd` |
| Gravity and air | `worlds.gd` |
| Boost | `boost_pad.gd` |
| The loop | `loop.gd` |
| The canopy and how it breaks | `canopy.gd` |
| Grip and wheel weight | `RearWheel.tscn`, `FrontWheel.tscn`, `chunk.tscn` |
