# The Last Roadster

**▶ Play in your browser: https://walkingshadow911.github.io/roadster-beyond-earth/**
(about 100 MB, so the first load takes a moment; works best in Chrome on a computer)

A 2D physics driving game made in Godot 4. Earth is dying, and you drive the last Roadster across ten story chapters to a wormhole, then on to the Moon, Mars and Adrian, each with its own gravity and air.

## Controls

| Key | Does |
|---|---|
| Right / Left | Drive / brake and reverse |
| Up | Both lift thrusters (fly) |
| Z / X | Tail / nose thruster (tip the car in the air) |
| Down | Suction fans (stick to steep, looping or upside-down road) |
| M | Story messages |

On-screen buttons do the same on a phone or tablet.

## What's inside

- **Everything runs on physics:** the car is a body on two spring-mounted wheels, thrusters and suction fans are forces applied at points on the car, and each world sets its own gravity.
- **Endless track made by code:** only the ground near the camera exists; new pieces are generated ahead and deleted behind, with hand-made pieces (loop, broken bridge, black ice, tar, wind valley, rockfall, wormhole) placed in slots between them.
- **Resources to manage:** the motor and fans drain the battery, the thrusters burn nitrogen, and pickups on the track refill both.
- **Story mode:** ten chapters with title cards and checkpoints; a crash restarts the chapter.
- **Menus, sound and settings** drawn by code, with keyboard, mouse and touch support.

About 4,700 lines of GDScript in 36 scripts. `STRUCTURE.md` explains how the code fits together and `PHYSICS.md` the car's physics.

## Run from source

Install Godot 4.7, open this folder (`project.godot`) and press F5.

---
A fan project, not affiliated with Tesla or SpaceX.
