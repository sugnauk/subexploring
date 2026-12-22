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
| 9 to 11 Expansion, story, Steam release | Not started |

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

All seven painted animals are in. Not yet known: whether each encounter is fun and fairly pitched, which needs people playing.

Built: course keeping (`sub/nav.gd`): a route through open water to the current contract, home or any point on the chart.

Built: things to do on every dive (`scripts/play`): sunseeds, five kinds of live call, Harrow drones, rank and perks. Next here: more kinds of call per region, and drones that suit the deep.

Next candidates: the hydrothermal vents painting with mining equipment, the wreck exterior painting, the museum. Each larger vessel still needs its own signature equipment; for now they differ in depth, hold, speed and noise.
