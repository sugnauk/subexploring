# Development log

## First playable: the Emerald Reef
Working and covered by `playtest.sh logic`: title, harbour, thrust, boost, coasting, brake, collision, surface limit, population of every species, camera, saving photos, sonar, octopus and shark reactions, survey contract, over-depth damage, publishing, upgrades, buying a vessel, save round trip, recovery, all screens open.

Checked by screenshot at 1600x900: every landmark on the main route, dusk, night, photo card, journal, chart, harbour, whale pass. Also 3440x1440 and internal height 720.

### Fixed along the way
- Rock deeper than the voxel grid left holes in cave walls: depth is now clamped so every wall closes.
- Chunk workers raced the main thread on a shared table.
- Empty water and fogged rock used different colours, so gaps looked like dark objects.
- Cave passages were unreadable: rock in front of them now falls into shade.
- The whale ignored the player's depth; it now drifts toward a quiet submarine.

### Not verified
- Frame rate. Development ran on a software renderer. The Overlook draws about 1.6 million primitives with shadows; if a mid-range card misses 60 FPS, thin the far-layer plants first.
- Audio has only been generated and triggered, not judged by ear.
- Gamepad bindings exist but no pad was tested.
- Game balance beyond arithmetic; no person has played a full progression.
- Exported builds.
