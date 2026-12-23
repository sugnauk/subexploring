# Roadmap

| Phase | State |
|---|---|
| 0 Reference analysis, documents | Done |
| 1 Submarine and visual foundation | Done; frame rate on real graphics hardware not yet measured |
| 2 Living reef, photography, journal | Done: 23 species, day and night |
| 3 Salvage | Done: claw, tow line, torch, lift bags, hold, 21 item types |
| 4 Sonar and exploration | Sonar, chart, hydrophone and whale and the wreck of the Marigold done; a wider graveyard is not |
| 5 Harbour economy | Contracts, publishing, upgrades, all eight vessels for sale, cargo market, moorings, saves, recovery done |
| 6 Midnight Zone, giant squid | Done: Drowned Observatory, Midnight Canyon and a full giant squid encounter |
| 7 Mining and abyssal vents | Part: volcano, ore and crystals by torch, lava heat; no drills or refining |
| 8 Aquarium, museum, headquarters | Aquarium done: four tanks, bell, visitors, income, rescue, projections. Museum and headquarters not started; the hall cannot be decorated beyond one centrepiece and one projection per tank |
| 9 to 11 Expansion, story, Steam release | Main story done (`data/story.json`, `play/story.gd`): eleven recordings, seven pages, harbour scenes, an ending. Not started: Steam release |

Also built, beyond the original phases: Kelp Cathedral, Garden of Coral Trees, Clam Lagoon, the Fallen Albatross (flying boat), Echo Caverns, the Lumen Garden.

Bosses, one at a time (shared base `life/giant.gd`):

| Boss | Place | State |
|---|---|---|
| City Octopus | The Sleeping City, 280 m | Built from the painting itself (`art/paint/octopus.py`): body, arms, arch, column, stones and set are cut from it and move; three-anchor encounter, calm route, findings, contract |
| Breaker Sawfish | The Breakers' Shelf, 193 m | Done: cut from the painting, its charges open three wrecks, saw to pull free |
| Anvil Crab | Anvil Flats, 3,800 m | Done: cut from the painting, jointed, three attacks, three crusts to scrape off |
| The Old Whale | The Silent Fleet, 1,300 m | Done: cut from the painting, comes to look, a song to answer by sonar |
| Cathedral Jelly | Cathedral Deep, 9,460 m | Done: cut from the painting, a stinging wave to dash or shelter from, a lantern that charges the boat |
| The Ribbon King (oarfish) | Ribbon Deep, 9,850 m | Done: cut from the painting, leads quiet visitors, rings noisy ones |

### Painted places
One screen each, the size of the painting, cut into layers (`art/paint/place.py`, `life/painted_place.gd`, `life/painted_scene.gd`).

| Place | Where | State |
| --- | --- | --- |
| The Lantern Vents | 4,820 m, between Ribbon tunnels and the glass tunnels | Done: string of lanterns answers sonar and comes down in the dark, two gold seams, throwing updraughts |
| The Glass Orchard | 11,620 m, beneath Cathedral Deep | Done: the ray flies beside quiet boats, four globes ring a chord, a pearl to lift |
| The limestone cathedral | 126 m, the great hall of the Echo Caverns | Done: blind fish gather round quiet boats, an amethyst geode |
| Mount Cinder | open water, 1,000 to 2,100 m | Done: the painted volcano grown into a mountain sixty metres high under a column of smoke, with the arch beside it and lava tubes beneath running through to Midnight Canyon |
| The magma chamber | under Mount Cinder, 4,100 m | Done: built from the painted lava, fire and crystals; a lake of melt that rises and falls, three plugged vents to open between tides, and the Heart of Cinder to lift out once it sleeps |
| The great door | 860 m, the Drowned Observatory | Done: three lamps answer sonar, a lever lifts the weight, the wheel turns, the iris opens; replaces the three singing stones |
| The Andromeda | 386 m, through the trench wall | Done: mackerel escort, a whale that sings back, the ship's wheel turns |
| Its boiler room | 418 m | Done: two valves make the boiler breathe and throw the boat upward, the paymaster's locker |
| Its hold and engine | 418 m | Done: the winch lowers the hook and lifts the safe |
| Coral trees | 54 m | Done: the eagle ray visits quiet boats, tangs circle, the giant clam gives pearls |
| Kelp forest | 32 m | Done: two sea lions play round the boat, five starfish to find |
| Home reef | 24 m | Done: painted Overlook; turtle, octopus and angelfish everywhere are cut from the painting |

The giant squid, all eight submarines (`art/paint/squid.py`, `fleet.py`) and both painted aquarium tanks (`reef.py`, `midnight.py`) are cut from the paintings too, so everything painted so far is in the game.

All seven painted animals are in. Not yet known: whether each encounter is fun and fairly pitched, which needs people playing.

Built: course keeping (`sub/nav.gd`): a route through open water to the current contract, home or any point on the chart.

Built: things to do on every dive (`scripts/play`): sunseeds, five kinds of live call, Harrow drones, rank and perks. Next here: more kinds of call per region, and drones that suit the deep.

Next candidates: the museum. Each larger vessel still needs its own signature equipment; for now they differ in depth, hold, speed and noise.

## Metroidvania (now the main direction)

Built: sharp movement here and in the open sea, the winch (it holds on bare rock too), the Drowned Quarter joined to the open sea at both ends, the octopus fight, and The Ink for beating it: a dash that goes through iron bars and leaves a double.

The Breaker's fight is rebuilt in the open sea and gives The Saw.

The Emperor's fight is rebuilt in Midnight Canyon and gives The Long Arm.

Next: rooms to explore on the way into the Breakers' Shelf and Midnight Canyon. Then each great animal in turn gets a zone, an ability found there, and a fight rebuilt around it (Anvil Crab, Old Whale, Oarfish, String of Lanterns).

## Trench dives (paused)

Playable: one run of five rooms with four machines, fifteen gifts and a choice of two ends: the sawfish, or the Drowned Quarter and the Sleeping City. Next: a zone on the way in for the sawfish too, then a zone and a staged fight for each of the other five great animals, rooms of their own, more machines and gifts, lasting unlocks between dives.
