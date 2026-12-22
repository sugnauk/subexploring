# Architecture

```
art/blender/        Python models, exported to game/models (needs the bpy package)
tools/worldgen/     layout.py (geography), zones.py (set pieces, loot), wreck.py (the Marigold) + build_world.py -> game/world/
tools/audio/        synthesised sound -> game/audio/
tools/test/         scripted playtest runner
game/data/          species, submarines, upgrades, contracts, items, aquarium (JSON, no code changes needed)
game/scripts/core/  autoloads: Data, Game (profile and saves), Settings, Sfx
game/scripts/world/ PixelView, WorldStream, WaterMood, Chart, Fx, Scenery, Loot
game/scripts/life/  Ecosystem, School, Creature, Emperor (the giant squid), Giant (shared boss base) with RuinOctopus, AnvilCrab and PaintedGiant (Breaker, OldWhale, RibbonFish, LanternJelly)
game/scripts/harbour/ Aquarium (rules, no nodes), Tank, Hall
game/scripts/sub/   Submarine, PhotoCamera, Sonar, Salvage
game/scripts/ui/    Style, Hud, Screens, MapView
game/scripts/dev/   capture and playtest rigs, reachable only from scenes/dev
```

**Rendering.** 3D scene in a low-resolution SubViewport. The camera snaps to texels and `upscale.gdshader` scrolls the remainder, so pixels never shimmer. `world_warp()` in `common.gdshaderinc` keeps |z| <= 2.5 exactly orthographic and scales deeper layers; `PixelView.warp()` is its script twin and the two must change together. The interface is drawn at native resolution.

**World.** Shapes are signed distance fields, carved into blocks, meshed in 32 m chunks and packed. `solid.png` is the clearance raster used by AI, sonar and chart; `cutaway.png` shades rock in front of enclosed passages. Chunks decode on worker threads, which write only to their own job object; one uploads per frame. After editing `layout.py`: `python3 tools/worldgen/build_world.py` (about 50 s).

The world is 1600 x 512 m, baked in 128-voxel tiles held in shared memory. The original reef keeps its own grid and noise, so edits further out never move it. A second raster, `wreck.png`, holds the Marigold: signed distance of structure, hanging plates and back wall in R, G and B.

**Scenery.** `scenery.gd` owns everything hand-placed that acts: wreck, clams, vault, lava, eruptions, lamps. `salvage.gd` spawns `Loot` bodies near the boat. An item is gone from the sea only after `Game.land()`; until then it is in `p.hold` and returns to its place if the boat is lost.

**Water by place.** `WaterMood.REGIONS` lists painted places with their own palette, light and fog, blended over the depth palette.

**Life.** Sites are seeded and deterministic per profile. Only sites near the camera are simulated. Schools are one MultiMesh each; animation is in the vertex shader.

**Aquarium.** `Aquarium` holds every rule as static functions over `Game.p.aquarium`. A `Tank` is a small second sea: its own viewport with a WorldStream looking at a real place in the world, a WaterMood, and an Ecosystem confined to `pen`. Shader globals are shared by all viewports, so `Hall` draws one tank per frame and sets the globals just before; never add a second tank render to the same frame. Tanks exist only while the hall is open. `hall.gdshader` uses no globals.

**Saves.** `user://profile.json`, versioned, written to a temporary file then renamed. Missing fields take defaults; unknown fields survive.

**Vertex contract.** COLOR.rgb albedo x occlusion (sRGB), COLOR.a = 1 - emission, UV.x rig channel, UV.y rig weight.
