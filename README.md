# Abyssal Atlas

**Play in the browser:** https://sugnauk.github.io/subexploring/ (desktop browser with a keyboard; about a 110 MB download the first time). Every push is tested, built and published by `.github/workflows/web.yml`.

A 2.5D submarine exploration RPG: photograph the sea, map it by sonar, salvage what it kept, sell what you bring home, go deeper.

Built with Godot 4.7 (Forward+), GDScript and Blender. Open `game/project.godot` in Godot 4.7, let it import, press F5.

| | Keyboard and mouse | Pad |
|---|---|---|
| Move / dash (tap) and boost (hold) / brake | WASD / Shift / Space | Left stick / RT / LT |
| Aim | Mouse | Right stick |
| Trim | Q, E | LB, RB |
| Camera / shoot / hold focus | C / LMB / RMB | D-pad up / A / X |
| Exposure (camera up) | Q, E | LB, RB |
| Sonar / headlights / silent running | R / L / X | Y / D-pad left / D-pad down |
| Dock / attach lift bag / call tender | F | B |
| Fire arc bolts (when drones are near) | Hold LMB | A |
| Use tool / release tow | LMB / RMB | A / X |
| Next tool (claw, torch, specimen bell) | Tab | D-pad right |
| Cargo hold | I | Pause menu |
| In the aquarium: walk / run / use desk or door | A D / Shift / F | Left stick / RT / B |
| Chart / journal / pause | M / J / Esc | Back / pause menu / Start |

On every dive: gather sunseeds, and answer the calls that come in (supply drops, distress calls, buoy runs, buried strongboxes, pictures wanted). What you gather is a haul: it is banked, with its multiplier, only when you get home. From x2 Harrow comes after it. Everything earns rank, and each rank gives a permanent perk.

The aquarium is a tab at the harbour. Buy the Specimen Bell in the Workshop to stock it.

All of these can be rebound under Options.

**The Drowned Quarter** (title screen or harbour) is a zone to explore, with its own saved progress. It can also be reached by boat: down a shaft in the canyon floor, east of the Andromeda. The shaft lies at 165 m, so the first boat needs plating for that way in. Hold LMB to shoot, RMB for harpoon and winch, Shift to dash, R for sonar, hold M for the map.

Beating the Sleeping City gives The Ink. Its dash passes iron bars, so the old drain leads west to the Breakers' Shelf, where the sawfish now fights back if it hears you. Beating it gives The Saw and a hull for Midnight Canyon, where the giant squid does the same.

**Dev mode** (title screen) opens the whole game with everything unlocked, on its own save. T opens the panel, G goes to the next place or boss.

Tests: `tools/test/playtest.sh logic` (headless, under two minutes). Visual scenarios: `tools/test/playtest.sh tour out_dir visual`. Any zone: `AT=kelp,ruins tools/test/playtest.sh zones out_dir visual`. Others: `squid`, `squid_fight`, `squid_dodge`, `whale`, `aquarium` (headless), `AT=reef` with `hall_view`, `AT=grip` with `squid_view`.

Documents: [design](docs/GAME_DESIGN.md), [art direction](docs/ART_DIRECTION.md), [architecture](docs/ARCHITECTURE.md), [roadmap](docs/ROADMAP.md), [development log](docs/DEVELOPMENT_LOG.md).
