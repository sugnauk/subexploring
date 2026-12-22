class_name Aquarium
## Rules of the aquarium: what may live where, how well it is doing, and what the town pays to see it.
## State lives in Game.p.aquarium. Nothing here draws anything. Animals never die: neglect costs visitors, not lives.

const SPACE := {"school": 2.0, "loner": 5.0, "jelly": 3.0, "crab": 2.0, "octopus": 12.0, "turtle": 16.0, "ray": 16.0}
const KEEPER := 1600

static func book() -> Dictionary: return Game.p.aquarium
static func built(id: String) -> bool: return book().tanks.has(id)
static func rec(id: String) -> Dictionary: return book().tanks.get(id, {})
static func any_built() -> bool: return book().tanks.size() > 0

static func build(id: String) -> bool:
	var d: Dictionary = Data.aquarium[id]
	if built(id) or Game.p.money < d.price: return false
	settle(); Game.p.money -= int(d.price); book().tanks[id] = {"stock": {}, "water": 1.0, "piece": "", "show": ""}; Game.changed.emit(); return true

# ---------------------------------------------------------------- animals
static func homes(sp: String) -> Array: return Data.aquarium.keys().filter(func(t): return sp in Data.aquarium[t].live)
static func keepable(sp: String) -> bool: return homes(sp).size() > 0
static func room(sp: String) -> float: return SPACE.get(Data.species[sp].kind, 4.0) * clampf(float(Data.species[sp].scale), .6, 2.0)
static func used(id: String) -> float:
	var u := 0.0; var s: Dictionary = rec(id).get("stock", {})
	for k in s: u += room(k) * float(s[k].n)
	return u
## Documented animals no tank could hold, plus anything else on record: shown as light instead.
static func projectable() -> Array: return Data.species.keys().filter(func(s): return Game.known(s) and not keepable(s))

static func waiting(sp: String) -> Array: return Game.p.nursery.filter(func(a): return a.id == sp)
static func add(id: String, sp: String) -> bool:
	if not built(id) or not sp in Data.aquarium[id].live or waiting(sp).is_empty() or used(id) + room(sp) > float(Data.aquarium[id].space) * 1.35: return false
	settle(); var a: Dictionary = waiting(sp)[0]; Game.p.nursery.erase(a); var s: Dictionary = rec(id).stock
	if not s.has(sp): s[sp] = {"n": 0, "variants": []}
	s[sp].n = int(s[sp].n) + 1
	if int(a.get("variant", 0)) > 0: s[sp].variants.append(int(a.variant))
	Game.changed.emit(); return true
static func take_out(id: String, sp: String) -> bool:
	var s: Dictionary = rec(id).get("stock", {})
	if not s.has(sp) or sp == "turtle": return false
	settle(); s[sp].n = int(s[sp].n) - 1; var v := 0
	if s[sp].variants.size() > int(s[sp].n): v = int(s[sp].variants.pop_back())
	if int(s[sp].n) <= 0: s.erase(sp)
	Game.p.nursery.append({"id": sp, "variant": v}); Game.changed.emit(); return true
static func release(sp: String) -> bool:
	var w := waiting(sp)
	if w.is_empty(): return false
	Game.p.nursery.erase(w[0]); Game.changed.emit(); return true

static func show_piece(id: String, item: String) -> void:       # salvage from the warehouse as a centrepiece
	settle(); var r := rec(id)
	if r.piece != "": Game.p.landed.append({"uid": "returned_" + r.piece, "item": r.piece})
	r.piece = ""
	for h in Game.p.landed: if h.item == item: Game.p.landed.erase(h); r.piece = item; break
	Game.changed.emit()
static func project(id: String, sp: String) -> void: settle(); rec(id).show = sp; Game.changed.emit()

## The harbour brings in a hurt turtle once somebody there knows how turtles live.
static func maybe_rescue() -> bool:
	if book().get("rescue", false) or not built("reef") or not Game.known("turtle") or Game.p.species.turtle.behaviours.size() < 2: return false
	settle(); book().rescue = true; rec("reef").stock["turtle"] = {"n": 1, "variants": []}; return true

# ---------------------------------------------------------------- care and custom
static func crowding(id: String) -> float: return clampf(float(Data.aquarium[id].space) / maxf(used(id), 1.0), .5, 1.0)
static func company(sp: String, n: int) -> float: return 1.0 if Data.species[sp].kind != "school" else clampf(.55 + .15 * (n - 1), .55, 1.0)      # shoaling fish pine alone
static func welfare(id: String) -> float:
	var s: Dictionary = rec(id).get("stock", {}); if s.is_empty(): return 1.0
	var w := 0.0
	for k in s: w += company(k, int(s[k].n))
	return w / s.size() * crowding(id) * (.45 + .55 * float(rec(id).water))
static func appeal(id: String) -> float:
	if not built(id): return 0.0
	var r := rec(id); var a := 0.0; var s: Dictionary = r.stock
	for k in s: a += float(Ecosystem.RARITY[Data.species[k].rarity]) * (1.0 + .35 * log(float(s[k].n)) / log(2.0)) + 3.0 * s[k].variants.size()
	a *= (1.0 + .12 * maxi(s.size() - 1, 0)) * welfare(id)
	if r.show != "": a += float(Ecosystem.RARITY[Data.species[r.show].rarity]) * .4
	if r.piece != "" and s.size(): a += log(1.0 + float(Data.items[r.piece].value) / 100.0) * .8
	return a * float(Data.aquarium[id].draw)
static func per_day() -> int:
	var a := 0.0
	for t in book().tanks: a += appeal(t)
	return int(a * 24.0 * (1.0 + .02 * Game.species_known()))
static func visitors() -> int: return int(per_day() / 9.0)
static func service_cost(id: String) -> int: return int(35.0 * float(Data.aquarium[id].draw) * (1.0 - float(rec(id).water)) / .5) + 5

static func service(id: String) -> bool:
	var c := service_cost(id); if Game.p.money < c or float(rec(id).water) > .97: return false
	settle(); Game.p.money -= c; rec(id).water = 1.0; Game.changed.emit(); return true
static func hire() -> bool:
	if book().keeper or Game.p.money < KEEPER: return false
	settle(); Game.p.money -= KEEPER; book().keeper = true; Game.changed.emit(); return true

## Brings takings and water up to date with the harbour clock. Safe to call at any time.
static func settle(hour := -1.0) -> void:
	var b := book(); var now := float(Game.p.days) * 24.0 + (hour if hour >= 0 else float(Game.p.hour)); var last := float(b.clock)
	if last < 0: b.clock = now; return
	var dt := now - last
	if dt < 0: dt = dt + 24.0 if dt > -24.0 else 0.0           # the clock passed midnight in harbour
	b.clock = now; if dt <= 0 or not any_built(): return
	b.till = float(b.till) + per_day() * dt / 24.0
	for t in b.tanks: var r: Dictionary = b.tanks[t]; r.water = 1.0 if b.keeper else maxf(float(r.water) - dt / 24.0 * .08 / crowding(t), .1)
static func collect() -> int:
	settle(); var t := int(book().till); if t <= 0: return 0
	book().till = 0.0; book().earned = int(book().earned) + t; Game.p.money += t; Game.changed.emit(); return t
