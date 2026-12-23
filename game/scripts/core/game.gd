extends Node
## Player profile: money, knowledge, equipment, contracts. Emits events the world and UI listen to.

signal puff(at: Vector2, strength: float)      # sediment
signal ink(at: Vector2)
signal thump(strength: float)                  # camera kick
signal toast(text: String, kind: String)       # kind: info | good | warn
signal discovery(info: Dictionary)
signal changed

const SAVE_VERSION := 1
const START_MONEY := 150
var save_path := "user://profile.json"
var photo_dir := "user://photos/"
var p := {}

func _ready() -> void: reset()

func reset() -> void:
	p = {"version": SAVE_VERSION, "seed": randi() & 0x7fffffff, "money": START_MONEY, "sub": "minnow", "subs": ["minnow"], "upgrades": [], "species": {}, "photos": [], "next_photo": 1,
		"active": ["first_light", "arch", "harrow"], "haul": 0, "mult": 1.0, "best": 0, "xp": 0, "rank": 1, "picks": 0, "perks": {}, "seeds": {}, "tallies": {}, "progress": {}, "story": {"open": false, "step": 0, "paid": 0, "told": 0, "done": false}, "trench": {"dives": 0, "wins": 0, "best": 0}, "done": [], "visited": [], "markers": [], "nav": {"mode": "contract", "id": ""}, "hour": 9.0, "days": 1, "explored": "", "hold": [], "landed": [], "salvaged": [], "harvest": {}, "flags": {}, "tales": {}, "emperor": {"aims": [], "met": 0}, "livewell": [], "nursery": [], "aquarium": {"tanks": {}, "till": 0.0, "clock": -1.0, "keeper": false, "earned": 0}, "stats": {"expeditions": 0, "distance": 0.0, "deepest": 0.0}}

func has_save() -> bool: return FileAccess.file_exists(save_path)

var trial := false            # a trench dive: a copy of the company is out, nothing is written
func save() -> void:
	if trial: return
	# write-then-rename so a crash never leaves a half-written profile
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null: push_error("save failed: %s" % error_string(FileAccess.get_open_error())); toast.emit("Could not write the save file", "warn"); return
	f.store_string(JSON.stringify(p)); f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(save_path))

func load_save() -> bool:
	if not has_save(): return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not d is Dictionary or not d.has("version"): return false
	reset()
	for k in d: p[k] = d[k]          # unknown fields survive, missing ones keep defaults
	p.version = SAVE_VERSION; p.seed = int(p.seed); p.next_photo = int(p.next_photo); p.money = int(p.money)
	return true

# ------------------------------------------------------------ vessel
func sub_def() -> Dictionary:
	var d: Dictionary = Data.subs[p.sub].duplicate()
	d.zoom = 1.0; d.sonar = 1.0; d.hydro = false; d.reach = 1.0; d.tow = 1.0; d.cut = 1.0; d.bags = 1; d.well = 0; d.dash = 3; d.twin = false; d.heat = d.max_depth > 2000
	for u in p.upgrades:
		var s: Dictionary = Data.upgrades[u].stat
		d.max_depth += float(s.get("max_depth_add", 0)); d.battery *= float(s.get("battery_mul", 1)); d.thrust *= float(s.get("thrust_mul", 1))
		d.noise *= float(s.get("noise_mul", 1)); d.zoom *= float(s.get("zoom_mul", 1)); d.sonar *= float(s.get("sonar_mul", 1)); d.hydro = d.hydro or s.has("hydro")
		d.cargo += float(s.get("cargo_add", 0)); d.reach *= float(s.get("reach_mul", 1)); d.tow *= float(s.get("tow_mul", 1)); d.cut *= float(s.get("cut_mul", 1)); d.bags += int(s.get("bags_add", 0)); d.well += (4 if s.has("bell") else 0) + int(s.get("well_add", 0)); d.heat = d.heat or s.has("heat"); d.dash += int(s.get("dash_add", 0)); d.twin = d.twin or s.has("twin")
	d.thrust *= 1.0 + .10 * perk("motor"); d.battery *= 1.0 + .20 * perk("cells"); d.max_depth += 20.0 * perk("keel"); if p.get("quarter", {}).get("won", false): d.max_depth = maxf(d.max_depth, 4000.0 if p.flags.get("squid_beat", false) else 2200.0 if p.flags.get("saw_beat", false) else 450.0)          # what the Sleeping City gave
	d.cargo += 2 * perk("hold"); d.sonar *= 1.0 + .2 * perk("echo"); d.reach *= 1.0 + .2 * perk("arms"); d.tough = 1.0 / (1.0 + .25 * perk("plate"))
	return d

# ------------------------------------------------------------ the haul
## Everything made on a dive is only promised until the boat is home. The multiplier climbs with each good thing done, and so does the attention it draws.
const MULT_MAX := 5.0
func earn(n: int) -> void: p.haul += n
func heat(k: float) -> void: p.mult = snappedf(minf(float(p.mult) + k, MULT_MAX), .01)
func haul_worth() -> int: return int(p.haul * float(p.mult))
func bank() -> int: var t := haul_worth(); p.money += t; p.haul = 0; p.mult = 1.0; return t

# ------------------------------------------------------------ rank
const PERKS := {"motor": ["Hotter motors", "Thrust up 10%"], "cells": ["Deep cells", "Battery up 20%"], "plate": ["Double plating", "Hull takes a fifth less damage"], "magnet": ["Seed lure", "Sunseeds come from further away"], "rich": ["Good buyers", "Sunseeds pay 30% more"], "arc": ["Hot arc", "Arc bolts hit half as hard again"], "echo": ["Loud sonar", "Pulses reach further and stun for longer"], "ram": ["Ram bow", "Ramming hits harder"], "keel": ["Stiffened keel", "Rated 20 m deeper"], "hold": ["Extra racks", "Two more cargo spaces"], "arms": ["Long claw", "Claw reach up 20%"], "lens": ["Front pages", "Photographs pay 20% more"]}
const PERK_MAX := 4
func perk(k: String) -> int: return int(p.perks.get(k, 0))
func need() -> int: return 40 + int(p.rank) * 35
func gain(n: int) -> void:
	p.xp += n
	while p.xp >= need(): p.xp -= need(); p.rank += 1; p.picks += 1
## Three perks to choose from; the same three until one is taken.
func offer() -> Array:
	var l: Array = PERKS.keys().filter(func(k): return perk(k) < PERK_MAX); var r := RandomNumberGenerator.new(); r.seed = int(p.seed) + (int(p.rank) - int(p.picks)) * 977; var o := []
	while o.size() < 3 and l.size(): o.append(l.pop_at(r.randi() % l.size()))
	return o
func take_perk(k: String) -> void: p.perks[k] = perk(k) + 1; p.picks -= 1; changed.emit()
## Counted deeds: calls answered, drones broken.
func tally(k: String) -> void:
	p.tallies[k] = int(p.tallies.get(k, 0)) + 1
	for c in p.active:
		var g: Dictionary = Data.contracts[c].goal; if g.type != "tally" or g.kind != k or is_ready(c): continue
		var q: Dictionary = p.progress.get(c, {}); q.n = int(q.get("n", 0)) + 1; _mark(c, q, q.n >= g.count)

func buy_upgrade(u: String) -> bool:
	var d: Dictionary = Data.upgrades[u]
	if u in p.upgrades or p.money < d.price or (d.has("needs") and not d.needs in p.upgrades): return false
	p.money -= int(d.price); p.upgrades.append(u); changed.emit(); return true

func buy_sub(s: String) -> bool:
	if s in p.subs or p.money < Data.subs[s].price: return false
	p.money -= int(Data.subs[s].price); p.subs.append(s); p.sub = s; changed.emit(); return true

# ------------------------------------------------------------ knowledge
func record(id: String) -> Dictionary:
	if not p.species.has(id): p.species[id] = {"seen": 0, "best": 0, "best_photo": "", "behaviours": [], "variants": [], "max_cm": 0.0, "min_cm": 0.0, "deepest": 0.0, "first": ""}
	return p.species[id]

func known(id: String) -> bool: return p.species.has(id) and p.species[id].seen > 0
func species_known() -> int: return p.species.values().filter(func(r): return r.seen > 0).size()

func behaviours_for(id: String) -> Array:
	return {"school": ["schooling", "scattering"], "loner": ["roaming", "resting", "fleeing"], "turtle": ["roaming", "feeding", "breathing"], "octopus": ["roaming", "camouflaged", "feeding", "fleeing"], "sealion": ["roaming", "playing", "breathing"], "crab": ["roaming", "feeding", "defending territory"],
		"ray": ["roaming", "feeding", "buried"] if id == "eagle_ray" else ["roaming", "following"], "jelly": ["drifting"], "shark": ["roaming", "investigating", "hunting"], "whale": ["migrating"], "giant": TALES.get(id, {}).get("_acts", []), "emperor": ["stalking", "investigating", "displaying", "defending territory", "fleeing", "resting"]}[Data.species[id].kind]

## Applies a scored photograph (see PhotoCamera.assess). Returns what was new about it.
func add_photo(shot: Dictionary, img: Image) -> Dictionary:
	var d: Dictionary = Data.species[shot.species]; var r := record(shot.species); var news := {"first": r.seen == 0, "behaviour": false, "variant": false, "record": false}
	r.seen += 1
	if r.first == "": r.first = "Day %d, %d m" % [p.days, int(shot.depth)]
	if not shot.state in r.behaviours: r.behaviours.append(shot.state); news.behaviour = true
	if shot.variant > 0 and not int(shot.variant) in r.variants.map(func(v): return int(v)): r.variants.append(int(shot.variant)); news.variant = true
	if shot.cm > r.max_cm: news.record = r.max_cm > 0; r.max_cm = shot.cm
	r.min_cm = shot.cm if r.min_cm == 0 else minf(r.min_cm, shot.cm); r.deepest = maxf(r.deepest, shot.depth)
	# value: quality x rarity, boosted by novelty and discounted when the subject is over-photographed
	var v := pow(shot.score / 100.0, 1.4) * 60.0 * float(Ecosystem.RARITY[d.rarity])
	if news.first: v = v * 2.0 + 40.0 * float(Ecosystem.RARITY[d.rarity])
	elif news.behaviour: v *= 2.2
	elif shot.score <= r.best: v *= .25
	if shot.variant > 0: v = v * (5.0 if news.variant else 2.0) + (400.0 if news.variant else 0.0)
	shot.value = int(v * (1.0 + .2 * perk("lens"))); shot.id = p.next_photo; shot.file = "%04d.png" % p.next_photo; shot.day = p.days; shot.published = false; p.next_photo += 1
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(photo_dir)); img.save_png(photo_dir + shot.file)
	if shot.score > r.best: r.best = shot.score; r.best_photo = shot.file
	p.photos.append(shot); shot.news = news
	if TALES.has(shot.species) and shot.score >= 50: tale(shot.species, "portrait")
	if shot.species == "giant_squid":
		if shot.score >= 50: aim("portrait")
		if shot.state == "defending territory": aim("defence")
	check_contracts(shot); changed.emit()
	return news

func unpublished() -> Array: return p.photos.filter(func(s): return not s.published)
func publish_all() -> int:
	var t := 0
	for s in unpublished(): s.published = true; t += int(s.value)
	p.money += t; changed.emit(); return t

# ------------------------------------------------------------ contracts
func available() -> Array:
	return Data.contracts.keys().filter(func(c): return not c in p.active and not c in p.done and (not Data.contracts[c].has("needs") or Data.contracts[c].needs in p.done))

func accept(c: String) -> void:
	p.active.append(c); var g: Dictionary = Data.contracts[c].goal
	if g.type == "salvage": var n: int = p.landed.filter(func(h): return h.item == g.item).size(); _mark(c, {"n": n}, n >= g.count)      # already in the warehouse counts
	elif g.type == "research": _mark(c, {}, findings(g.of).size() >= g.count)
	elif g.type == "visit": for x in g.places: if x in p.visited: visit(x)
	changed.emit()

const TALES := {
	"ruin_octopus": {"_acts": ["resting", "stirring", "investigating", "offering", "defending territory"], "wake": ["The hill opens its eye", 2200], "gift": ["What it hands to a patient visitor", 3000], "anchors": ["Three anchors, drawn", 4500], "portrait": ["A clear portrait, quality 50+", 2000]},
	"anvil_crab": {"_acts": ["feeding", "roaming", "displaying", "defending territory", "resting"], "quarry": ["How it quarries basalt", 3600], "belly": ["The safe place beneath it", 3200], "bout": ["Winded, its claws at rest", 4200], "crust": ["Scraped clean, and grateful", 4800], "portrait": ["A clear portrait, quality 50+", 3600]},
	"breaker": {"_acts": ["roaming", "displaying", "defending territory", "resting", "investigating"], "watch": ["At its rounds, undisturbed", 1400], "smash": ["How it opens a ship", 1800], "yard": ["Mast, anchor and hatch, all in one place", 3000], "freed": ["Its saw, worked loose", 3600], "portrait": ["A clear portrait, quality 50+", 1600]},
	"magma_heart": {"_acts": ["resting", "about to rise", "rising", "asleep"], "answer": ["It answers sonar with its own beat", 2200], "tide": ["A whole tide of melt, ridden out", 3600], "scorched": ["How hot the melt is, from the hull", 900], "vent": ["What a plug holds back", 2400], "asleep": ["The mountain, breathing easily", 5200], "heart": ["The heart itself", 6000], "portrait": ["A clear portrait, quality 50+", 3000]},
	"young_cone": {"_acts": ["resting", "about to blow", "erupting"], "eruption": ["A whole eruption, watched from the open", 3400], "shelter": ["The arch keeps the stones off", 2600], "burnt": ["What its stones feel like", 900], "crystal": ["Crystals that grew within its reach", 1800], "answer": ["The cone hums before it blows", 1600], "portrait": ["A clear portrait, quality 50+", 2600]},
	"doorkeeper": {"_acts": ["roaming", "investigating", "fleeing"], "visit": ["They show visitors to the door", 1500], "answer": ["They turn toward sound, all at once", 1200], "door": ["The door, open", 3000], "portrait": ["A clear portrait, quality 50+", 1500]},
	"deck_mackerel": {"_acts": ["roaming", "investigating", "fleeing"], "visit": ["They escort small boats", 1100], "answer": ["Something very large sang back", 1400], "wheel": ["The wheel still turns", 1500], "portrait": ["A clear portrait, quality 50+", 1200]},
	"stoker": {"_acts": ["roaming"], "answer": ["They keep to the warm side", 900], "valve": ["The valves were never seized", 700], "steam": ["The boiler, breathing out", 2200], "locker": ["The paymaster's locker", 1600], "portrait": ["A clear portrait, quality 50+", 1200]},
	"purser": {"_acts": ["roaming"], "answer": ["They count the portholes", 900], "winch": ["The winch holds", 900], "safe": ["The safe, off the deck at last", 2400], "portrait": ["A clear portrait, quality 50+", 1200]},
	"garden_ray": {"_acts": ["roaming", "investigating", "fleeing"], "visit": ["It flew over to look", 600], "answer": ["It banks toward sound", 450], "clam": ["The clam gives up its pearls", 600], "portrait": ["A clear portrait, quality 50+", 500]},
	"kelp_dancer": {"_acts": ["roaming", "investigating", "fleeing"], "visit": ["Round and round the boat", 500], "answer": ["They bark back", 350], "stars": ["Five starfish, one forest", 700], "portrait": ["A clear portrait, quality 50+", 450]},
	"ghost_ray": {"_acts": ["roaming", "investigating", "fleeing"], "visit": ["It flew beside you", 6800], "answer": ["Its stars answer sonar", 5200], "chord": ["Four globes, one chord", 6400], "pearl": ["What the last shell was keeping", 5600], "portrait": ["A clear portrait, quality 50+", 5200]},
	"cave_shoal": {"_acts": ["roaming", "investigating", "fleeing"], "visit": ["They gather around quiet boats", 900], "answer": ["Blind, and they still turned to look", 800], "geode": ["The geode in the cathedral wall", 700], "portrait": ["A clear portrait, quality 50+", 900]},
	"lantern_string": {"_acts": ["drifting", "investigating"], "answer": ["It answers sound with light", 2600], "dark": ["With the lamps out, it comes down", 5200], "seam": ["Gold, grown by the vents", 2400], "portrait": ["A clear portrait, quality 50+", 3400]},
	"oarfish": {"_acts": ["resting", "roaming", "displaying", "defending territory"], "watch": ["Looked over, and allowed to stay", 4200], "ride": ["A lap of the deep in its wake", 7600], "ring": ["Out of the ring before it shut", 6200], "portrait": ["A clear portrait, quality 50+", 5200]},
	"old_whale": {"_acts": ["migrating", "investigating"], "gaze": ["Eye to window", 3200], "song": ["She answers sonar with her own", 2800], "duet": ["The whole song, sung together", 4200], "portrait": ["A clear portrait, quality 50+", 2600]},
	"lantern_jelly": {"_acts": ["drifting", "defending territory"], "lantern": ["The light under the bell gives charge", 5200], "curtain": ["A way through the threads, unstung", 6000], "wave": ["Through the live wave at a dash", 5600], "portrait": ["A clear portrait, quality 50+", 5000]}}
func findings(of: String) -> Array: return p.emperor.aims if of == "emperor" else p.tales.get(of, [])
func finding_table(of: String) -> Dictionary: var d: Dictionary = (AIMS if of == "emperor" else TALES[of]).duplicate(); d.erase("_acts"); return d
func _research(c: String) -> void:
	var g: Dictionary = Data.contracts[c].goal; if g.type == "research" and not is_ready(c): _mark(c, {}, findings(g.of).size() >= g.count)
## A finding about one of the great animals. Paid once.
func tale(of: String, k: String) -> bool:
	if trial: return false
	if not p.tales.has(of): p.tales[of] = []
	if k in p.tales[of]: return false
	gain(60); p.tales[of].append(k); var q: Array = TALES[of][k]; p.money += int(q[1]); Sfx.play("discover", .8); toast.emit("Finding: %s. Grant %s" % [q[0], Style.money(q[1])], "good"); for c in p.active: _research(c)
	changed.emit(); return true

const AIMS := {"signs": ["Evidence of its strength", 1200], "portrait": ["A clear portrait, quality 50+", 2500], "defence": ["Its defences, recorded or survived", 2000], "tag": ["A tracking tag attached", 2500], "sample": ["A tissue sample brought home", 1800], "court": ["Where it sleeps", 3000]}
## A finding about the Emperor. Each is paid once, whatever else happens on the dive.
func aim(id: String, _survived := false) -> bool:
	if id in p.emperor.aims: return false
	gain(60); p.emperor.aims.append(id); p.money += int(AIMS[id][1]); Sfx.play("discover", .8); toast.emit("Finding: %s. Grant %s" % [AIMS[id][0], Style.money(AIMS[id][1])], "good")
	for c in p.active: _research(c)
	changed.emit(); return true

# ------------------------------------------------------------ salvage
## Cargo that reached the harbour. Only now is it gone from the sea for good.
func land(list: Array) -> void:
	for h in list:
		p.landed.append(h); gain(12)
		if Data.items[h.item].has("regrow"): p.harvest[h.uid] = p.days
		else: p.salvaged.append(h.uid)
		if h.item == "hydrophone": aim("signs")
		elif h.item == "sucker_ring": aim("sample")
		for c in p.active:
			var g: Dictionary = Data.contracts[c].goal
			if g.type != "salvage" or g.item != h.item or is_ready(c): continue
			var q: Dictionary = p.progress.get(c, {}); q.n = int(q.get("n", 0)) + 1; _mark(c, q, q.n >= g.count)
	changed.emit()

func sell(it := "") -> int:
	var t := 0
	for h in p.landed.duplicate(): if it == "" or h.item == it: t += int(Data.items[h.item].value); p.landed.erase(h)
	p.money += t; changed.emit(); return t

func is_ready(c: String) -> bool: return p.progress.get(c, {}).get("ready", false)

func progress_text(c: String) -> String:
	var g: Dictionary = Data.contracts[c].goal; var q: Dictionary = p.progress.get(c, {})
	if q.get("ready", false): return "Ready to report"
	match g.type:
		"species": return "%d of %d species photographed" % [q.get("list", []).size(), g.count]
		"visit": return ", ".join(g.places.map(func(x): return ("%s done" if x in q.get("list", []) else "%s") % place_name(x)))
		"tally": return "%d of %d so far" % [int(q.get("n", 0)), g.count]
		"salvage": return "%s landed: %d of %d" % [Data.items[g.item].name, int(q.get("n", 0)), g.count]
		"research": return "%d of %d findings: %s" % [findings(g.of).size(), g.count, ", ".join(finding_table(g.of).keys().map(func(k): return finding_table(g.of)[k][0].to_lower() + (" done" if k in findings(g.of) else "")))]
		"behaviour": return "Photograph it " + " or ".join(g.states)
	return "Photograph needed" + ("" if g.get("count", 1) < 2 else ", %d in frame" % g.count) + ("" if not g.has("min_score") else ", quality %d+" % g.min_score)

func place_name(id: String) -> String:
	for l in landmarks: if l.id == id: return l.name
	return id
var landmarks: Array = []

func check_contracts(shot: Dictionary) -> void:
	for c in p.active:
		if is_ready(c): continue
		var g: Dictionary = Data.contracts[c].goal; var q: Dictionary = p.progress.get(c, {}); var ok := false
		match g.type:
			"species":
				var l: Array = q.get("list", []); if not shot.species in l and shot.score >= 25: l.append(shot.species)
				q.list = l; ok = l.size() >= g.count
			"photo": ok = shot.species == g.species and shot.count >= g.get("count", 1) and shot.score >= g.get("min_score", 0)
			"behaviour": ok = shot.species == g.species and shot.state in g.states
		_mark(c, q, ok)

func visit(place: String) -> void:
	if not place in p.visited: p.visited.append(place); gain(20 if place != "harbour" else 0)
	for c in p.active:
		var g: Dictionary = Data.contracts[c].goal
		if g.type != "visit" or is_ready(c) or not place in g.places: continue
		var q: Dictionary = p.progress.get(c, {}); var l: Array = q.get("list", [])
		if not place in l: l.append(place)
		q.list = l; _mark(c, q, l.size() >= g.places.size())

func _mark(c: String, q: Dictionary, ok: bool) -> void:
	p.progress[c] = q
	if ok: q.ready = true; toast.emit("Contract ready: %s" % Data.contracts[c].title, "good")

func turn_in() -> int:
	var t := 0
	for c in p.active.duplicate():
		if is_ready(c): t += int(Data.contracts[c].reward); p.active.erase(c); p.done.append(c)
	p.money += t; if t: changed.emit()
	return t
