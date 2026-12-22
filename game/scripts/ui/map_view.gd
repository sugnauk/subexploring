class_name MapView
extends Control
## Interactive chart: explored geography, depth lines, places, sightings and the course. Wheel zooms, drag moves, click sets a course.
signal chosen
var main: Node
var zoom := 1.0
var mid := Vector2(.5, .5)            # centre of the view, as a fraction of the sheet
var _drag := false
var _moved := 0.0
var _hover := Vector2(-1, -1)

func _ready() -> void: clip_contents = true; texture_filter = TEXTURE_FILTER_NEAREST; mouse_exited.connect(func(): _hover = Vector2(-1, -1)); frame.call_deferred()
func uv(p: Vector2) -> Vector2: var b: Rect2 = main.stream.bounds; return Vector2((p.x - b.position.x) / b.size.x, (b.end.y - p.y) / b.size.y)
func w2m(p: Vector2) -> Vector2: return ((uv(p) - mid) * zoom + Vector2(.5, .5)) * size
func m2w(p: Vector2) -> Vector2: var b: Rect2 = main.stream.bounds; var q := (p / size - Vector2(.5, .5)) / zoom + mid; return Vector2(b.position.x + q.x * b.size.x, b.end.y - q.y * b.size.y)
func _clamp() -> void: zoom = clampf(zoom, 1.0, 8.0); var m := Vector2(.5, .5) / zoom; mid = mid.clamp(m, Vector2.ONE - m)
func zoom_by(k: float, at := size * .5) -> void: var w := uv(m2w(at)); zoom = clampf(zoom * k, 1.0, 8.0); mid = w - (at / size - Vector2(.5, .5)) / zoom; _clamp()

## Open on what matters now: the boat, where it is headed and the waters already known.
func frame() -> void:
	var r := Rect2(uv(main.sub.planar()), Vector2.ZERO)
	if main.nav.goal.has("at"): r = r.expand(uv(main.nav.goal.at))
	for l in Game.landmarks: if l.id in Game.p.visited and absf(l.x - main.sub.position.x) < 260: r = r.expand(uv(Vector2(l.x, l.y)))
	r = r.grow(.045); zoom = minf(1.0 / maxf(r.size.x, r.size.y), 4.5); mid = r.get_center(); _clamp()

## Places the player knows of: visited, or named by a contract in hand.
func places() -> Array:
	var wanted := {}
	for c in Game.p.active: var g: Dictionary = main.nav.goal_of(c); if not g.is_empty() and not g.home and not g.has("site"): wanted[g.name] = true
	return Game.landmarks.filter(func(l): return l.id in Game.p.visited or l.id == "harbour" or wanted.has(l.name))

func _process(_d: float) -> void: queue_redraw()

func _draw() -> void:
	var b: Rect2 = main.stream.bounds; var o := w2m(Vector2(b.position.x, b.end.y))
	draw_rect(Rect2(Vector2.ZERO, size), Color("04101f")); draw_texture_rect(main.chart.texture(), Rect2(o, size * zoom), false); var f := Style.font(); var nav: Nav = main.nav
	for y in [-20, -40, -70, -100, -130, -200, -300, -400]:
		if y in [-20, -40, -70, -130] and zoom < 2.2: continue
		var a := w2m(Vector2(b.position.x, y)); if a.y < 14 or a.y > size.y: continue
		draw_dashed_line(Vector2(0, a.y), Vector2(size.x, a.y), Color(Style.CYAN, .16), 2, 10); draw_string(f, Vector2(6, a.y - 5), "%d m" % int(Data.depth_of(y)), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(Style.DIM, .6))
	for s in Game.p.photos: draw_circle(w2m(Vector2(s.x, s.y)), 4, Style.RARITY[Data.species[s.species].rarity])
	if nav.goal.has("at") and nav.path.size() > 1:
		var pts := PackedVector2Array()
		for i in range(nav.at_i, nav.path.size(), 2): pts.append(w2m(nav.path[i]))
		pts.append(w2m(nav.path[-1])); for i in range(0, pts.size() - 1, 2): draw_line(pts[i], pts[i + 1], Color(Style.CYAN, .9), 3)
		draw_arc(w2m(nav.goal.at), 15 + 3 * sin(Time.get_ticks_msec() * .005), 0, TAU, 24, Style.CYAN, 3)
	if not main.calls.on.is_empty(): var cq := w2m(main.calls.on.at); draw_arc(cq, 11, 0, TAU, 20, Style.AMBER, 4); draw_string(f, cq + Vector2(16, 7), Calls.NAMES[main.calls.on.kind], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Style.AMBER)
	for m in Game.p.markers: _flag(w2m(Vector2(m[0], m[1])))
	if Game.p.nav.mode == "mark": _flag(w2m(Vector2(Game.p.nav.at[0], Game.p.nav.at[1])))
	var e: Emperor = main.eco.emperor(); var taken: Array[Rect2] = []; var list := places(); var hot := _at(_hover)
	list.sort_custom(func(p, q): return _rank(p, hot) > _rank(q, hot))
	for l in list:
		var q := w2m(Vector2(l.x, l.y)); if not Rect2(Vector2.ZERO, size).grow(20).has_point(q): continue
		var seen: bool = l.id in Game.p.visited or l.id == "harbour"; var on: bool = not hot.is_empty() and hot.id == l.id; var r := Rect2(q - Vector2(6, 6), Vector2(12, 12)); taken.append(r)
		if seen: draw_rect(r, Style.AMBER if not on else Style.TEXT)
		else: draw_rect(r.grow(1), Color("04101f")); draw_rect(r, Style.CYAN if not on else Style.TEXT, false, 3)
		var n: String = l.name; var w := f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		for off: Vector2 in [Vector2(14, 7), Vector2(-14 - w, 7), Vector2(-w * .5, -14), Vector2(-w * .5, 30)]:       # first side with room for the name
			var box := Rect2(q + off + Vector2(-3, -19), Vector2(w + 6, 25)); if not on and (taken.any(func(t): return t.intersects(box)) or not Rect2(Vector2.ZERO, size).encloses(box)): continue
			taken.append(box); draw_rect(box, Color(.01, .06, .12, .95 if on else .62)); draw_string(f, q + off, n, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Style.TEXT if seen else Style.CYAN); break
	if e and "tag" in Game.p.emperor.aims: var q := w2m(e.plan()); draw_arc(q, 9, 0, TAU, 20, Style.RARITY.legendary, 3); draw_string(f, q + Vector2(14, 7), "The Emperor", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Style.RARITY.legendary)
	var s := w2m(main.sub.planar()); draw_circle(s, 9, Color("fbb80c")); draw_arc(s, 14 + 4 * sin(Time.get_ticks_msec() * .004), 0, TAU, 24, Style.TEXT, 2)

func _flag(q: Vector2) -> void: draw_colored_polygon(PackedVector2Array([q, q + Vector2(-8, -18), q + Vector2(8, -18)]), Style.RED)
func _rank(l: Dictionary, hot: Dictionary) -> int: return 9 if not hot.is_empty() and hot.id == l.id else (5 if l.name == main.nav.goal.get("name", "") else (4 if l.id == "harbour" else (3 if not l.id in Game.p.visited else 1)))
func _at(p: Vector2) -> Dictionary:
	var best := {}; var bd := 20.0
	for l in places(): var d := w2m(Vector2(l.x, l.y)).distance_to(p); if d < bd: bd = d; best = l
	return best

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_hover = e.position
		if _drag: _moved += e.relative.length(); if _moved > 6: mid -= e.relative / size / zoom; _clamp()
	elif e is InputEventMouseButton:
		if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom_by(1.25, e.position); accept_event()
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom_by(.8, e.position); accept_event()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: _drag = true; _moved = 0.0
			elif _drag:
				_drag = false
				if _moved <= 6: pick(e.position)

func pick(p: Vector2) -> void:
	Sfx.play("ui", .7)
	for m in Game.p.markers: if w2m(Vector2(m[0], m[1])).distance_to(p + Vector2(0, 9)) < 18: Game.p.markers.erase(m); return
	var l := _at(p)
	if l.is_empty(): main.nav.mark(m2w(p), "Marked water")
	elif l.id == "harbour": main.nav.home()
	else: main.nav.mark(Vector2(l.x, l.y), l.name, float(l.r))
	chosen.emit()
