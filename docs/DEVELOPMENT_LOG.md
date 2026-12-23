# Development log

## The Emperor, fought in Midnight Canyon

- **Same way in as the Breaker** (`Trench.WILD`, `duel`): with The Saw aboard, lose its patience in the canyon and it fights. Quiet visitors still get the display. A loss throws the boat out above the canyon, and the fight goes on from the stage it had reached.
- **The fight** (`emperor.gd`, painting unchanged): bolts do little. Its two long arms shoot out at what it sees, and a double keeps them stretched tight. Dashing through a stretched arm cuts it, it hangs limp, and the winch goes to its eye. It also sweeps, spreads six arms in a fan with a gap that moves, and charges out of the dark; a sonar pulse finds it before it comes.
- **Three stages**: the open canyon; the same water with the light put out (`WaterMood.pitch`); then it takes hold of the boat and drags it down through the slot into its court.
- **The Long Arm**, for winning: the winch reaches 32 m instead of 18 and pulls faster, in the open sea too. Hull rated to 4,000 m.
- **Fixed on the way**: The Saw rated the hull to 800 m but the next animal lives at 1,500 to 2,100 m, so nobody could have followed the route without buying a 78,000 cr boat. It is 2,200 m now, for saves that already have The Saw as well. Ink in the water is a cloud now, not black discs.
- Not done: the canyon has no rooms of its own.
- Tests: `em_duel` goes through every part; `em_bot` is the simulated pilot (three seeds, one to two tries); `em_view` takes the pictures.

## The Breaker, fought where it lives

- **No door and no menu** (`Trench.duel`, `wild`): with The Ink aboard, a noisy boat on the Breakers' Shelf gets the fight there and then, in the boat it came in. Quiet visitors may still watch it. A loss throws the boat out of the yard at 60 hull and the fight goes on from the stage it had reached.
- **The fight** (`breaker.gd`): bolts skid off. It charges at what it sees, so a double left in front of a wreck gets the wreck: the saw sticks, the winch takes hold of it, and the line runs on up the saw into its head. No wreck holds it twice running. Late dashes make it overrun, a smaller opening. New: it rakes the ground from side to side, and its blows come in strings, with a dash by a hair's breadth counting as a slip.
- **The Saw**, for winning: the dash cuts machines, shields included, and the hull was rated to 800 m (2,200 m since the Emperor, see above).
- Not done: the shelf has no rooms of its own to explore on the way in, as the Drowned Quarter has.
- Tests: `saw_duel` goes through every part; `saw_bot` is the simulated pilot (three seeds, one to two tries, about a minute each).

## The Drowned Quarter joins the sea; The Ink

- **One sea.** A shaft leads down from the canyon and a drain runs west to the Breakers' Shelf (`layout.py: CHUTE, DRAIN`). Crossing either changes `Trench` over without a stop: same boat, same speed (`enter`, `leave`). Boats too long for the streets send the Minnow in.
- **The open sea handles sharply** (`submarine.gd: _sail`): top speed in a third of a second, a short coast to a stop. A load on the line brings the old weight back. The winch and the harpoon work out there once found, and the line now holds on bare rock.
- **The Ink**, for beating the octopus: a dash goes through iron bars and leaves a double that machines aim at; the hull is rated to 450 m, as deep as the drain comes out and the Andromeda lies. After the win you stay in the water. A lost fight goes on from the stage it had reached.
- **The way back**: resting at a lantern brings machines back to rooms already cleared, without shutting them; each one broken mends 4 hull. Four hull plates, each worth 6% less damage, and three barred places to come back for.
- **Teaching the dodge**: the first arm that swings slows time and says which key to press. A dash through leaves the arm stuck, and one pull of the winch tears it loose.
- **Water that answers**: plants, chains, lanterns and bells lean in the boat's wash (`g_wash`). Camera and boat are kept on whole texels while moving.
- **Pictures**: limbs in the fight pass behind the boat; rings hang on chains; the black lines in the rock were steps in the baked rock itself and are gone from the bake (`carve(town=)`); the masonry frays into the natural rock.
- Tests: `city_join`, `sea_moves`, `city_win`. `city_bot` lost two seeds of four to the octopus's second stage; with the fight going on where it was left, it finishes all four, in four to five minutes. That shows it can be finished, not that it is fun.

## Metroidvania: movement, the winch, the Drowned Quarter, a new octopus fight

- **Smoothness.** Everything posed in a shader (spines, bends, lids) was set sixty times a second and shown as set, beside nodes the engine eases between steps. `life/soft.gd` now eases those too, on every painted animal. Limbs follow on springs instead of an exponential chase, so tips arrive late, run past and settle.
- **Movement in a fight** (`def.crisp`, `submarine.gd: _snap`): full speed in 0.15 s, still in 0.23 s, a dash of 6 m within half a degree of where it was pointed. Bumping rock costs no hull there. The open sea keeps its heavier boat.
- **The winch** (`trench.gd: anchors/hook/_haul`), on the harpoon's key: rings, slabs, and anything heavier than the boat pull the boat to them; light machines are still caught and thrown. A dash through a blow gives the dash back, slows time for a moment and sharpens the next bolts.
- **The Drowned Quarter** (`Trench.explore`, `quarter.gd`): six rooms, saved with the company (`Game.p.quarter`). The winch lies at the far end of the crypts and opens two arms, two slabs and two currents seen on the way. Lanterns save and mend, a lost hull goes back to the last one, the chart holds only what has been seen. Trench dives can still end here, with the winch fitted and nothing kept.
- **The Sleeping City** (`ruin_octopus.gd`, "the fight"): blows come in strings aimed at where the boat is by then, arms burst from the ground after it, slams send a wave along the floor. Warnings are about 0.6 s, were 1.5. A late dash through a blow makes the arm stick; hook it and the line runs on into the eye. Shooting the arms alone is slow.
- Found by the tests: the blow clock ran twice per step; a dash into a wall cost hull; hanging on a ring as the gate shut dragged the boat out of the fight.
- `city`, `city_boss` and `moves` test all this. `city_bot` plays the zone from the first street: four of four finished with the final settings, after one to four tries at the octopus. That shows it can be finished, not that it is fun.

## The Drowned Quarter and the Sleeping City's fight

- After the fourth room a dive now offers two bosses. The city's door leads to `play/quarter.gd`: four rooms in a loop, scrolled through without fades. An arm lies across two of the ways, a cracked wall across a third (dash, or throw something through it), another hides a cellar. Two bells lift the gate, and the gate opens straight into the arena.
- The rooms are carved in `tools/worldgen/layout.py`; `art/paint/quarter.py` reads that rock and lays masonry over it from the octopus painting's own stones. Outside a dive the quarter is open and quiet.
- The octopus (`life/ruin_octopus.gd`, "the end of a trench dive"): its lids turn bolts aside, its arms do not. Hurt them enough and the eye opens. Square, rooftops, square again; the fight carries the boat along. A stone it throws can be caught and thrown back.
- `city` tests every lock and stage. `city_bot` plays from the door on, `trench_bot` whole dives. With final settings: 6 of 8 won from the door with a full hull; 3 of 6 through this door on whole dives. None got stuck. The bot first found that a real dash did nothing to a cracked wall.
- Ordinary encounters with the octopus are unchanged.

## Trench dives: the first playable run

- `play/trench.gd` runs a dive of five one-screen rooms: four painted places in a new order each time, then the great sawfish. `Game.p` is a copy while a dive lasts and nothing is saved, so only the pay comes home.
- `play/foe.gd` holds the machines. Each asks for a different answer: collector (leave its line), ram (let it hit a wall), bulwark (pull the plate aside or get behind it), minelayer (use its mines). Every attack is drawn before it lands, and no more than two may attack at once.
- The harpoon catches a machine and throws it; throws, returned shots and wall hits do far more than bolts. After a room: one of three gifts (15 in all), then a choice of two doors by reward.
- The sawfish (`life/breaker.gd`, "the end of a trench dive") has three stages. It is soft only while its saw is stuck in a wreck, and it is worn down, not killed.
- `trench` tests the rules; `trench_bot` plays whole dives with a poor pilot. The last 24 dives all ended, 5 of them won. Still to judge with people: whether it is fun.
- Terrain is unpacked on the main thread now, a millisecond a chunk: the worker threads crashed the desktop engine now and then.

## The Atlas: a main story

- `data/story.json` holds every word; `scripts/play/story.gd` runs it. A step asks for a finding that already exists, by the calm way or the brave one, then a recording turns up near the boat. What was learnt before the story began still counts.
- It opens on the first return to harbour, shows as its own course ahead of the contracts, and can be reread in the Atlas (harbour tab or pause menu). Recordings and grants survive a lost boat.
- `art/paint/story.py` redraws the paintings as ink charts for the pages, and cuts the seven animals out as shapes for the finale.
- Dev mode has a Story page that starts any chapter.

## The web build that did not start

- The export skipped all of `scripts/dev`, so once dev mode lived there the published game stopped on a blank screen. Only the test scripts are skipped now, and `tools/test/exported.sh` starts the packed game before every publish.

## The magma chamber

- A hollow under Mount Cinder, 66 m by 37 m, reached down a shaft from the lava tubes or through a passage from Midnight Canyon. `art/paint/chamber.py` lays it from the lobes, ledges, fire and crystals of the painted volcano; no new painting was needed.
- `life/magma_chamber.gd`: rest 15 s, a 4 s warning, an 11 s tide. Two columns of fire stand on the rising melt, the first where the boat was when the warning began, and small flames mark both spots beforehand. The melt throws a boat upward rather than holding it.
- Each vent opened lowers the next tide by about a quarter. With all three open the lake sleeps for good and the heart can be taken. All of it is saved.
- Fixed on the way: the Emperor cleared the sonar flag as he read it, so anything updated after him near Midnight Canyon never heard a ping.

## Mount Cinder

- The painted volcano was one screen in a small cave, next to a plain modelled cone. They are now one place: 17 painting pixels to the metre instead of 43, in open water.
- The painting shows only a summit, so `art/paint/volcano.py` builds the rest from it: shoulders of the painted lava laid row over row, each throwing a shadow on the one behind, and the painted smoke stacked into a column.
- Half-solid edges show as pale bands over anything but plain water, so smoke and embers now thin out in grains.
- The camera pulls back to 46 m there. Rock you can touch: the ledges under the arch and the crust at the foot. The slopes themselves are scenery behind the boat.

## Painted squid, submarines and midnight tank

- The squid keeps its behaviour. Its body is one cut-out that ripples, and ten arms are strips of painted arm drawn along the simulated curves. The painting ends at the frame, so the tail was extended.
- The submarines are cut from the two line-ups. The modelled boats stay, unseen, as the frame that lamps, claw and cargo hang from. The pilot no longer turns their head: they are part of the picture.
- A flat cut-out never turns fully edge on. It flips past its thinnest third.
- Moon and violet crown jellyfish wear the painted jellyfish everywhere, not only in the tank.

## Painted places

**The three sunlit paintings (coral trees, kelp, home reef).** They stand in open water, so `place.py` gained `sea`: the picture's sides break into grains instead of ending in a line. The home reef is scenery (`home_reef.gd`), not a resident, so the first contracts keep their real animals; `PaintedSkin` gives the turtle, octopus and angelfish cut-outs from the painting wherever they live, aquarium included. The octopus sits in the painted den, which has no collision of its own. Checked: logic, nav, places, aquarium, play_loop, dev, play, place_vents, and views in both renderers. Not checked: frame rate on a real graphics card.
The places in the reference paintings are now rebuilt from the paintings themselves, the way the animals were.

- `art/paint/place.py` cuts a painting into a far plate, middle ground, near ground, a dark front and whatever moves. The painted boat, its lamp beam and the instruments are taken out and the water behind them is filled in from its surroundings.
- Each place is a room 39 x 22 m (`PLACES` in `layout.py`), so the painting fills the screen at the normal camera height and the player's boat is the size of the painted one. The world's rear wall is left out behind it.
- `PaintedScene` runs places from one table: a resident that visits quiet boats and flees loud ones, things to work loose, things that ring. A place needs its own class only for something the table cannot say (`LanternVents`).
- Half-transparent paint shows water colour through it. That is right for glows and wrong for light shafts, which left a grey patch; shafts are opaque paint.
- Ordinary shoals and dark foreground coral no longer appear inside these rooms.
- World streaming crashed now and then (1 `dev` run in 12): the main thread added a key to a dictionary its worker was already writing to. The task id is now kept apart.
- Courses could clip a rock corner on a diagonal step between two just-open cells; cells now need 1.45 m of clear water.
- The `play` test failed after the world was re-baked: its pilot ranked up during a chase and never answered the upgrade screen, which pauses the game. The pilot now answers it.

Tests: `places`, `place_vents`, views `vents`, `orchard`, `cavern` in `giant_view`.

## The whale, the oarfish and the Cathedral Jelly (new)
All three are cut from their paintings like the sawfish, and the drafts in `art/blender` are gone.
- **The Old Whale** (`art/paint/old_whale.py`, `life/old_whale.gd`): comes close to a boat that hangs still, and sings one, two and three calls in turn. Answer each with the same number of sonar pulses (`flags.song`). The modelled grave in front of her was removed; her own painted wreck stands there now.
- **The Ribbon King** (`art/paint/oarfish.py`, `life/ribbon_fish.gd`): the body is one strip drawn along a moving line (`painted.gdshader` rig 4), so it lies as painted at rest and can swim any course. Quiet visitors are led: stay in its wake. Noise makes it close a charged ring; get out or dash through the body. New room Ribbon Deep, off the nave, with contract `ribbon`.
- **The Cathedral Jelly** (`art/paint/lantern_jelly.py`, `life/lantern_jelly.gd`): opacity comes from how far each stroke stands out of the water. The wave now crosses the curtain from right to left; dash through it or shelter beneath the lantern, which charges the boat. All three findings light the bell (`flags.cathedral`). The bell runs off the top of the painting, so its crown is drawn on from the rows below. The nave was moved to the painted depth.
- Near a painted animal the depth outline and water haze are switched off (`view.pick_out`); `giant_view` now does the same.
- Playtests: `giant_whale`, `giant_oarfish`, `giant_oarfish_fight`, `giant_jelly`; views `whale|whale_far|oarfish|oarfish_lead|oarfish_right|oarfish_ring|jelly|jelly_live`.

## The sawfish of the Breakers' Shelf
- `art/paint/cutter.py` holds what every painted animal shares (GrabCut inside a traced band, healing, water veil, rig sheet). `art/paint/sawfish.py` cuts `art/paintings/sawfish.webp` into 15 pieces. The tail runs off the painting; its lobes are the painted dorsal fin again, turned.
- `life/painted_giant.gd` is the matching base class: painting pixels to world, pieces on pivots, and `bends`, handles that bend a piece in the shader (`painted.gdshader` rig 3) and on the CPU, so blows land where the saw is drawn.
- `life/breaker.gd`: charges at noise in a straight line and cannot stop. Stand in front of the mast, the anchor or the hatch, let it commit, move: the wreck opens and its cargo is loose. The third blow wedges the saw; pull it out (`flags.yard`, `flags.saw_freed`) and it never attacks again.
- A ledge was added to the trench wall at 193 m; new contract "The Breakers' Yard". Seeds no longer hang in front of painted animals.
- Playtests: `giant_sawfish`, `giant_sawfish_fight`; views `giant_view` with `at=sawfish|sawfish_run|sawfish_rear|sawfish_turn`.

## Anvil Crab rebuilt from the painting
- `art/paint/crab.py` cuts `art/paintings/anvil_crab.jpg` into 48 pieces (animal, cones, lava field, rocks, tubeworms) and writes `game/art/crab/` with `rig.json` (place, pivot, depth). Outlines are traced by hand and refined by GrabCut (needs `opencv-python-headless`). One far leg is cut off by the edge of the painting and one is hidden by steam; both are the left ones mirrored.
- `life/anvil_crab.gd` works in painting pixels. Legs and the great claw are solved with FABRIK from the painted pose, so at rest every piece is where it was painted.
- Behaviour: quarrying -> holds still for a quiet visitor, or warns and fights a noisy one (snap, slam, ash from the cones), then rests. Three barnacle crusts can be scraped off while it holds still or rests (`flags.crust`, bit mask). Clean, it never minds visitors again. It cannot reach beneath its belly.
- The floor of Anvil Flats was lowered and its two modelled cones removed; the water there is darker, matched to samples from the painting.
- Playtests: `giant_crab`, `giant_crab_fight`; views `giant_view` with `at=crab|crab_snap|crab_slam|crab_ash|crab_spent|crab_show|crab_clean`.

## Dev mode
- `scripts/dev/dev_mode.gd`, from the title screen. A separate save and photo folder, everything unlocked. T opens a panel (places, bosses, animals, events, vessels, world); G steps through every sight. Playtest: `dev` presses every button.
- Building it showed that the camera would not follow the boat into the caverns dug below the sea floor (Silent Fleet, Anvil Flats, Cathedral Deep). Earlier screenshots placed the camera by hand and hid this. Fixed in `main._camera`; `dev` now checks the boat is on screen at every sight.
- Quitting while terrain was still decoding could crash. `WorldStream` now waits for its workers.

## One loop, worth repeating
Feedback: plenty to do, still hard to make fun. So no new activities; the loop under them changed.
- Dash (`Submarine._dash`): tap boost. Untouchable for .42 s, breaks drones, slips darts. Drones and seeds give dashes back, so good flying keeps it going.
- Haul (`Game.earn`, `heat`, `bank`): dive earnings are promised, not paid. The multiplier (to x5) climbs with every success. From x2 `Calls._harrow` sends drones that chase. Lost with the boat, halved by a tow.
- Payday (`Screens._report`): banks, publishes, sells and reports in one go, offers the three cheapest upgrades, then "Dive again". Contracts are topped up to three.
- Playtest: `play_loop`. `main.quiet` scenarios still dock straight into the harbour tabs.
- Not verified: whether it is fun. That needs people playing it.

## Something to do on every dive
- `scripts/play/seeds.gd`: sunseeds. About 370 strings laid along walls and tunnels and through open water from the world seed, drawn in one MultiMesh. They pay credits and battery, more in a chain, and regrow after two days.
- `scripts/play/calls.gd`: live events, one at a time, placed only where the boat can sail at its rated depth (`Nav.route`). Supply drop, distress call, buoy run, buried strongbox, picture wanted. Contracts with goal type `tally` count them. No calls start near a boss.
- `scripts/play/drone.gd`: Harrow drones. They wind up visibly, then fire a dart or lunge. Arc bolts, sonar (stun) and ramming all work.
- Rank and perks live in `Game` (`gain`, `offer`, `take_perk`, `perk`), and change the vessel in `Game.sub_def()`.
- The tender now lowers you at any place already discovered.
- Rendering: texels cover a whole number of screen pixels, solid rock is shaded back, and its edge is drawn from the clearance raster. Boosting in open water builds to a cruise, roughly halving travel time.
- Models: `art/blender/play.py`. Playtests: `play` (each activity with real input or its rules) and `play_view`. `main.quiet` keeps calls and perk choices out of the other scenarios.
- Not verified: payouts, difficulty and pacing over a long session with a real player, and frame rate on real graphics hardware.

## The squid and the aquarium
Midnight Canyon with a full giant squid encounter, then a walkable public aquarium.

Covered: `squid`, `squid_fight`, `squid_dodge` (signs, trust, temper, grips and each way out, strikes can be dodged) and `aquarium` (capture with real input, refusals, docking, funding, stocking, welfare, a day's income, servicing, centrepiece, projection, rescue, walking, desk, door, saving). `logic` and `whale` still pass. Screenshots compared with references 3 and 7.

### Finding your way
- `scripts/sub/nav.gd` lays a course with A* on the baked clearance raster (2 m cells), prefers roomy water, and only goes below the hull rating when there is no other way. Contracts carry `at` (landmark) and `do` (short instruction) in `contracts.json`; animals without a landmark use the nearest site they live at.
- HUD: course lights ahead of the boat and a course panel. N cycles contracts and home. Options can turn the lights off.
- Chart: zoom, drag, click to set a course, and a destination list for keyboard and controller. It also opens in harbour, where Q/E (LB/RB) turn pages and lists keep their place.
- Playtests: `nav` lays a course to every place and steers one by the lights alone.

### Painted bosses and the browser build
- `art/paint/octopus.py` cuts a painting into parts, repairs what stood behind other things from nearby brushwork, and builds relief meshes with the painting's outlines. `RuinOctopus.px()` maps a painting pixel at a depth to the world point that lands on it, so the resting pose is the painting. This replaces the modelled octopus described below.
- `shaders/painted.gdshader` shows paint as painted. The lids are the painted hide drawn down over the painted eye.
- `.github/workflows/web.yml` tests, exports and publishes the game to GitHub Pages on every push. Browsers use Godot's Compatibility renderer, which stores 8-bit screen values and has no normals buffer: `shaders/screen.gdshaderinc` and `post3d.gdshader` handle both. Desktop output is unchanged.
- World images are read as raw files, so their `.import` files say `keep`. Without that no exported build could load them.

### City Octopus
- Four great rooms were dug below the old sea floor (`layout.rooms/tunnels/furnish`), plus the slab the Sleeping City lies on. The bake still asserts every landmark and item can be reached.
- The octopus is built in `art/blender/octopus.py`. Its lids carry their own travel in UV.y (shader rig 10), so the eye opens as skin, not as a ball in a socket.
- Tests `giant_octopus` and `giant_octopus_fight`: each attack lands 4 of 4 on a boat that sits still and 0 of 4 on one that makes the right move.

### Not verified
Hall frame rate on real graphics hardware (it draws the room and one tank each frame), and whether prices and income feel right over a real playthrough.

## The wider sea
Seven new zones in one continuous world, 33 species, salvage, market, moorings.

Covered by `playtest.sh logic`: claw to hold, torching a crystal, clams closing at noise and opening in quiet, taking a pearl, towing a safe, lift bag refused under decks and accepted in open water, cutting a bulkhead, sonar opening the vault, lava heat, tender home, selling, moorings, cargo lost on failure, saves and charts from the earlier version. `squid` and `whale` scenarios pass. A path search confirmed every landmark and every item can be reached from the harbour by a 1.25 m radius hull.

### Fixed along the way
- One invalid pixel bloomed into a white ball; the screen pass now rejects such pixels. The object that emits it was not identified.
- The Old Arch and Moonmilk Grotto had always been sealed in rock. Both can now be entered.

### Not verified
Frame rate on real graphics hardware (now about 3.4 million triangles in the world, streamed), sound by ear, gamepad, exported builds, prices and pacing over a full progression.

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
