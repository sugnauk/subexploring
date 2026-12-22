# Abyssal Atlas

A 2.5D submarine exploration RPG: photograph the reef, map it by sonar, sell what you learn, go deeper.

Built with Godot 4.7 (Forward+), GDScript and Blender. Open `game/project.godot` in Godot 4.7, let it import, press F5.

| | Keyboard and mouse | Pad |
|---|---|---|
| Move / boost / brake | WASD / Shift / Space | Left stick / RT / LT |
| Aim | Mouse | Right stick |
| Trim | Q, E | LB, RB |
| Camera / shoot / hold focus | C / LMB / RMB | D-pad up / A / X |
| Exposure (camera up) | Q, E | LB, RB |
| Sonar / headlights / silent running | R / L / X | Y / D-pad left / D-pad down |
| Dock | F | B |
| Chart / journal / pause | M / J / Esc | Back / D-pad right / Start |

All of these can be rebound under Options.

Tests: `tools/test/playtest.sh logic` (headless, a few seconds). Visual scenarios: `tools/test/playtest.sh tour out_dir visual`.

Documents: [design](docs/GAME_DESIGN.md), [art direction](docs/ART_DIRECTION.md), [architecture](docs/ARCHITECTURE.md), [roadmap](docs/ROADMAP.md), [development log](docs/DEVELOPMENT_LOG.md).
