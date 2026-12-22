# Architecture

```
art/blender/        Python models, exported to game/models (needs the bpy package)
tools/worldgen/     layout.py (geography) + build_world.py -> game/world/
tools/audio/        synthesised sound -> game/audio/
tools/test/         scripted playtest runner
game/data/          species, submarines, upgrades, contracts (JSON, no code changes needed)
game/scripts/core/  autoloads: Data, Game (profile and saves), Settings, Sfx
game/scripts/world/ PixelView, WorldStream, WaterMood, Chart, Fx
game/scripts/life/  Ecosystem, School, Creature
game/scripts/sub/   Submarine, PhotoCamera, Sonar
game/scripts/ui/    Style, Hud, Screens, MapView
game/scripts/dev/   capture and playtest rigs, reachable only from scenes/dev
```

**Rendering.** 3D scene in a low-resolution SubViewport. The camera snaps to texels and `upscale.gdshader` scrolls the remainder, so pixels never shimmer. `world_warp()` in `common.gdshaderinc` keeps |z| <= 2.5 exactly orthographic and scales deeper layers; `PixelView.warp()` is its script twin and the two must change together. The interface is drawn at native resolution.

**World.** Shapes are signed distance fields, carved into blocks, meshed in 32 m chunks and packed. `solid.png` is the clearance raster used by AI, sonar and chart; `cutaway.png` shades rock in front of enclosed passages. Chunks decode on worker threads, which write only to their own job object; one uploads per frame. After editing `layout.py`: `python3 tools/worldgen/build_world.py` (about 9 s).

**Life.** Sites are seeded and deterministic per profile. Only sites near the camera are simulated. Schools are one MultiMesh each; animation is in the vertex shader.

**Saves.** `user://profile.json`, versioned, written to a temporary file then renamed. Missing fields take defaults; unknown fields survive.

**Vertex contract.** COLOR.rgb albedo x occlusion (sRGB), COLOR.a = 1 - emission, UV.x rig channel, UV.y rig weight.
