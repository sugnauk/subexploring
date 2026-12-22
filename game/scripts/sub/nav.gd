class_name Nav
extends Node
## Course keeping: picks where the player is headed and finds a way there through open water.
## Destination lives in Game.p.nav: {"mode": "contract" | "home" | "mark" | "story", "id", "at", "name"}.

const CELL := 2.0
const ROOM := 1.45                    # metres of clear water a course needs: half a diagonal step, so nothing pokes in between two cells
const STEP := 2.0                     # spacing of the finished course
var main: Node
var path := PackedVector2Array()      # the course, STEP apart
var at_i := 0                         # where on it the boat is
var goal := {}                        # {title, name, at, r, do, home}
var left := 0.0                       # metres still to run
var arrived := false
var too_deep := 0                     # gauge depth of the course where it passes the hull rating, else 0
var _grid: AStarGrid2D
var _rated := -1.0
var _tick := 0.0
var _wait := 0.0
var _planned := Vector2.INF

# ------------------------------------------------------------ choosing
func home() -> void: _choose({"mode": "home"})
func follow(c: String) -> void: _choose({"mode": "contract", "id": c})
func story() -> void: _choose({"mode": "story", "id": ""})
func mark(at: Vector2, n: String, r := 5.0) -> void: _choose({"mode": "mark", "at": [at.x, at.y], "name": n, "r": r})
func _choose(d: Dictionary) -> void: Game.p.nav = d; refresh()

## The quick key: each contract in turn, then home.
func cycle() -> void:
	var l: Array = Game.p.active.filter(func(c): return not Game.is_ready(c)); l.append(""); var n: Dictionary = Game.p.nav; if main.story.live(): l.push_front("@")
	var i := l.find("@") if n.mode == "story" else l.find(_contract()) if n.mode == "contract" else (l.size() - 1 if n.mode == "home" else -1)
	var c: String = l[(i + 1) % l.size()]
	if c == "@": story()
	elif c == "": home()
	else: follow(c)

func _contract() -> String:
	var c: String = Game.p.nav.get("id", "")
	if c in Game.p.active: return c
	for x in Game.p.active: if not Game.is_ready(x): return x
	return Game.p.active[0] if Game.p.active.size() else ""

func place(id: String) -> Dictionary:
	for l in main.stream.index.landmarks: if l.id == id: return l
	return {}

## Where a contract wants the boat next, and what to do there.
func goal_of(c: String) -> Dictionary:
	var d: Dictionary = Data.contracts[c]; var g: Dictionary = d.goal; var o := {"title": d.title, "do": d.get("do", ""), "home": false}
	if Game.is_ready(c): return _home(d.title, "Report to the harbour")
	if g.type == "salvage" and Game.p.hold.filter(func(h): return h.item == g.item).size() + int(Game.p.progress.get(c, {}).get("n", 0)) >= int(g.count): return _home(d.title, "Bring it to the harbour")
	if g.type == "tally":            # wherever the call is
		if main.calls.on.is_empty(): o.merge({"name": "Waiting for a call"}); return o
		o.merge({"name": Calls.NAMES[main.calls.on.kind], "at": main.calls.on.at, "r": 4.0, "site": true}); return o
	var id: String = d.get("at", "")
	if g.type == "visit":
		for x in g.places: if not x in Game.p.progress.get(c, {}).get("list", []): id = x; break
	if id != "": var l := place(id); o.merge({"name": l.name, "at": Vector2(l.x, l.y), "r": float(l.r)}); return o
	var from: Vector2 = main.sub.planar(); var best := Vector2.INF       # an animal: the nearest water it keeps to
	for s in main.eco.sites: if s.id == g.species and s.at.distance_to(from) < best.distance_to(from): best = s.at
	if best == Vector2.INF: return {}
	if goal.get("title", "") == d.title and goal.has("site") and goal.has("at"): best = goal.at       # stay with the first choice
	o.merge({"name": "Seen near here", "at": best, "r": 9.0, "site": true}); return o

func _home(title: String, what: String) -> Dictionary: return {"title": title, "name": "Lantern Harbour", "at": main.HARBOUR, "r": 7.0, "do": what, "home": true}

func refresh() -> void:
	var n: Dictionary = Game.p.nav; var g := {}
	if n.mode == "mark": g = {"title": "Your course", "name": n.name, "at": Vector2(n.at[0], n.at[1]), "r": float(n.r), "do": "", "home": false}
	elif n.mode == "story" and main.story.live(): g = main.story.goal()
	elif n.mode == "home": g = _home("Heading home", "Dock at the harbour")
	else:
		var c := _contract(); g = goal_of(c) if c != "" else _home("No contracts in hand", "More work at the harbour")
	goal = g
	if not g.has("at"): path.clear(); left = 0; arrived = false; too_deep = 0; return
	if g.at.distance_to(_planned) > 5.0: plan()

# ------------------------------------------------------------ the way there
func _build() -> void:
	var s: WorldStream = main.stream; var b := s.bounds; var w := int(b.size.x / CELL); var h := int(b.size.y / CELL); _rated = float(main.sub.def.max_depth)
	_grid = AStarGrid2D.new(); _grid.region = Rect2i(0, 0, w, h); _grid.cell_size = Vector2.ONE; _grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; _grid.update(); _grid.fill_solid_region(_grid.region, true)
	var raw := s.solid.get_data(); var sw := s.solid.get_width(); var px := s.solid.get_data().size() / (sw * s.solid.get_height()); var k := int(CELL / s._h)
	for y in h:
		var wy := b.end.y - (y + .5) * CELL
		if wy > -.9: continue
		var deep := Data.depth_of(wy) > _rated; var row := (y * k + k / 2) * sw
		for x in w:
			var c := (raw[(row + x * k + k / 2) * px] - 128) / 40.0
			if c < ROOM: continue
			var id := Vector2i(x, y); _grid.set_point_solid(id, false)
			if deep: _grid.set_point_weight_scale(id, 25.0)          # only if there is no other way
			elif c < 3.0: _grid.set_point_weight_scale(id, 1.0 + (3.0 - c) * 1.6)

func _cell(p: Vector2) -> Vector2i:
	var b: Rect2 = main.stream.bounds; var c := Vector2i(int((p.x - b.position.x) / CELL), int((b.end.y - p.y) / CELL)); var best := c; var bd := INF
	for r in range(0, 14):         # nearest open water
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				var q := c + Vector2i(i, j)
				if maxi(absi(i), absi(j)) == r and _grid.is_in_boundsv(q) and not _grid.is_point_solid(q) and Vector2(i, j).length() < bd: bd = Vector2(i, j).length(); best = q
		if bd < INF: break
	return best.clamp(Vector2i.ZERO, _grid.region.size - Vector2i.ONE)

func _world(c: Vector2i) -> Vector2: var b: Rect2 = main.stream.bounds; return Vector2(b.position.x + (c.x + .5) * CELL, b.end.y - (c.y + .5) * CELL)

func open_water(p: Vector2) -> Vector2:
	if _grid == null: _build()
	return p if main.stream.clearance(p) > 1.8 else _world(_cell(p))

func _clear(a: Vector2, b: Vector2) -> bool:
	var n := int(ceilf(a.distance_to(b))); var need := minf(2.4, minf(main.stream.clearance(a), main.stream.clearance(b)) * .95)      # never cut a corner closer than its ends
	for i in range(1, n): if main.stream.clearance(a.lerp(b, float(i) / n)) < need: return false
	return true

## A course from a to b through open water, evenly spaced. Empty when there is none.
func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	if _grid == null or _rated != float(main.sub.def.max_depth): _build()
	var out := PackedVector2Array(); var raw: Array[Vector2] = [from]
	for c in _grid.get_id_path(_cell(from), _cell(to), true): raw.append(_world(c))
	if raw.size() > 1 and raw[-1].distance_to(to) < 4.0: raw[-1] = to
	var i := 0; var carry := 0.0; out.append(raw[0])         # pull the course straight, then space it evenly
	while i < raw.size() - 1:
		var j := i + 1
		while j + 1 < raw.size() and j - i < 24 and _clear(raw[i], raw[j + 1]): j += 1
		var d := raw[i].distance_to(raw[j]); var t := STEP - carry
		while t <= d: out.append(raw[i].lerp(raw[j], t / d)); t += STEP
		carry = d - (t - STEP); i = j
	return out

func plan() -> void:
	if not goal.has("at"): return
	_planned = goal.at; _wait = 1.5; at_i = 0; too_deep = 0; path = route(main.sub.planar(), goal.at)
	for p in path: too_deep = maxi(too_deep, int(Data.depth_of(p.y)))
	too_deep = too_deep if too_deep > _rated + 1 else 0; _along()

func _along() -> void:
	var p: Vector2 = main.sub.planar(); var bd := INF
	for i in range(maxi(at_i - 12, 0), mini(at_i + 24, path.size())):
		var d := path[i].distance_squared_to(p)
		if d < bd: bd = d; at_i = i
	left = maxf((path.size() - 1 - at_i) * STEP, 0) + sqrt(bd) if path.size() else 0.0
	arrived = p.distance_to(goal.at) < goal.r
	if bd > 150.0 and _wait <= 0: plan()

func step(dt: float) -> void:
	_tick -= dt; _wait -= dt
	if _tick > 0: return
	_tick = .2; refresh()
	if goal.has("at"): _along()

## A point s metres further along, easing out from the boat onto the course.
func ahead(s: float) -> Vector2:
	var f := at_i + s / STEP; var i := mini(int(f), path.size() - 1); var q := path[i].lerp(path[mini(i + 1, path.size() - 1)], f - int(f))
	return q + (main.sub.planar() - path[at_i]) * exp(-s / 7.0)
