class_name Hud
extends Control
## In-dive instruments. Everything is drawn; the centre of the screen stays clear.

var main: Node
var toasts: Array = []
var shot := {}               # last photo result, shown briefly
var shot_tex: Texture2D
var shot_life := 0.0
var _hull_show := 0.0
var _place := ""
var _place_life := 0.0
var f: Font

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; f = Style.font(); texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	Game.toast.connect(func(t: String, k: String): toasts.append([t, k, 4.5]); if toasts.size() > 4: toasts.pop_front())

func announce(place: String) -> void: _place = place; _place_life = 5.0
func show_shot(s: Dictionary, img: Image) -> void: shot = s; shot_tex = ImageTexture.create_from_image(img); shot_life = 6.5
var pops: Array = []         # [world point, text, age]
func pop(at: Vector2, t: String) -> void: pops.append([at, t, 0.0]); if pops.size() > 14: pops.pop_front()
func hit() -> void: _hull_show = 5.0

func _process(dt: float) -> void:
	for t in toasts: t[2] -= dt
	for q in pops: q[2] += dt
	pops = pops.filter(func(q): return q[2] < 1.1)
	toasts = toasts.filter(func(t): return t[2] > 0); shot_life -= dt; _hull_show -= dt; _place_life -= dt; queue_redraw()

func txt(p: Vector2, s: String, sz := 22, c := Style.TEXT, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string(f, p + Vector2(2, 2), s, al, w, sz, Color(0, .05, .12, .7 * c.a)); draw_string(f, p, s, al, w, sz, c)
func plate(r: Rect2, bg := Color(.03, .10, .22, .88), line := Style.LINE) -> void: draw_style_box(Style.box(bg, line, 3), r)
func width(s: String, sz: int) -> float: return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x

func _draw() -> void:
	if main == null or main.sub == null or not main.playing or main.screens.current != "": return
	var sub: Submarine = main.sub
	if main.trench.on: main.trench.draw(self); _messages(sub); main.trench.veil(self); return
	main.trench.draw_sea(self); if Settings.v.guide and not main.cam_tool.on: _trail(sub)
	if not main.cam_tool.on: _glints(sub)
	_reel(); _call(sub); _depth(sub); _radar(sub, Vector2(size.x - 118, 118))
	if not main.cam_tool.on and shot_life <= 0: _course()
	if main.cam_tool.on: _viewfinder()
	if not main.cam_tool.on: _tool(sub)
	_messages(sub)
	if shot_life > 0: _shot_card()

func _depth(sub: Submarine) -> void:
	var d := int(sub.depth()); var s := Style.money(d).trim_suffix(" cr") + " m"; var over: bool = d > sub.def.max_depth; var w := maxf(96 + width(s, 44), 214)
	plate(Rect2(28, 24, w, 62)); var c := Style.CYAN if not over else Style.RED; var a := Vector2(62, 38)
	draw_rect(Rect2(a.x - 4, a.y, 9, 20), c); draw_colored_polygon(PackedVector2Array([a + Vector2(-14, 17), a + Vector2(15, 17), a + Vector2(.5, 34)]), c)
	txt(Vector2(92, 70), s, 44, Style.TEXT if not over else (Style.RED if fmod(Time.get_ticks_msec() / 400.0, 2) < 1 else Style.TEXT))
	_cells(Vector2(36, 96), sub.battery / float(sub.def.battery), Style.TEAL if sub.battery > sub.def.battery * .2 else Style.AMBER)
	var y := 132.0; var rk := "Rank %d" % Game.p.rank; plate(Rect2(28, y - 4, 240, 82)); txt(Vector2(38, y + 18), rk, 22, Style.TEXT); _bar(Vector2(50 + width(rk, 22), y + 4), float(Game.p.xp) / Game.need(), Style.AMBER); y += 28
	var hot: float = Game.p.mult; var mc := Style.TEXT if hot < 2 else (Style.AMBER if hot < 3.5 else Style.RED); txt(Vector2(38, y + 18), "+" + Style.money(Game.p.haul), 22, Style.AMBER); if hot > 1.0: var ms := "x%.1f" % hot; txt(Vector2(256 - width(ms, 33), y + 22), ms, 33, mc)
	for i in int(sub.def.dash): var k := clampf(sub.dashes - i, 0, 1); var q := Rect2(38 + i * 34, y + 32, 28, 9); draw_rect(q, Color(.03, .12, .20, .9)); draw_rect(Rect2(q.position, Vector2(28 * k, 9)), Style.CYAN if k >= 1 else Color(Style.CYAN, .4))
	y += 58
	if sub.oxygen < 60: txt(Vector2(38, y + 16), "O2", 22, Style.DIM); _bar(Vector2(74, y + 2), sub.oxygen / 100, Style.CYAN if sub.oxygen > 25 else Style.RED); y += 28
	if sub.hull < 99.5 or _hull_show > 0: txt(Vector2(38, y + 16), "HULL", 22, Style.DIM); _bar(Vector2(98, y + 2), sub.hull / 100, Style.AMBER if sub.hull > 30 else Style.RED); y += 28
	if sub.silent: txt(Vector2(38, y + 18), "SILENT RUNNING", 22, Style.CYAN); y += 28
	if main.unpub > 0: txt(Vector2(38, y + 18), "%d unpublished photo%s" % [main.unpub, "" if main.unpub == 1 else "s"], 22, Style.DIM)

func _tool(sub: Submarine) -> void:
	var s: Salvage = main.salvage; var w := 312.0; if main.calls.hostile(sub.planar()): var oo := Vector2(size.x - w - 28, size.y - 96); plate(Rect2(oo, Vector2(w, 68)), Color(.10, .08, .16, .9), Style.RED); txt(oo + Vector2(16, 30), "Arc bolts", 22); txt(oo + Vector2(16, 56), "Hold %s" % (Settings.key_name("primary") if not Settings.using_pad else "A"), 22, Style.DIM); return
	var o := Vector2(size.x - w - 28, size.y - 96); plate(Rect2(o, Vector2(w, 68)))
	txt(o + Vector2(16, 28), Salvage.NAMES[s.tool], 22); txt(o + Vector2(16, 54), "%s next tool" % Settings.key_name("equipment"), 11, Style.DIM); var cap: int = s.capacity() if s.tool != "bell" else int(sub.def.well); var u: int = s.used() if s.tool != "bell" else Game.p.livewell.size(); var n := mini(cap, 12)
	txt(o + Vector2(w - 16 - width("%d / %d" % [u, cap], 22), 28), "%d / %d" % [u, cap], 22, Style.TEXT if u < cap else Style.AMBER)
	for i in n: draw_rect(Rect2(o + Vector2(w - 16 - (n - i) * 11, 40), Vector2(8, 10)), Style.TEAL if i < ceili(float(u) / cap * n) else Color(.05, .20, .28))
	if s.bell_k > .02: _bar(Vector2(size.x * .5 - 64, size.y * .5 + 90), s.bell_k, Style.CYAN)
	if s.burning and s.target != null: var full := 2.2 if s.target is Loot else 2.6; var left: float = s.target.cut if s.target is Loot else s.target.hp; _bar(Vector2(size.x * .5 - 64, size.y * .5 + 90), 1.0 - left / full, Style.AMBER)

func _cells(p: Vector2, k: float, c: Color) -> void:
	var n := 7; plate(Rect2(p, Vector2(n * 26 + 14, 28))); var lit := k * n
	for i in n:
		var a := clampf(lit - i, 0, 1); draw_rect(Rect2(p + Vector2(9 + i * 26, 7), Vector2(22, 14)), Color(.05, .20, .28)); if a > .05: draw_rect(Rect2(p + Vector2(9 + i * 26, 7), Vector2(22 * a, 14)), c); draw_rect(Rect2(p + Vector2(9 + i * 26, 7), Vector2(22 * a, 4)), c.lightened(.35))

func _bar(p: Vector2, k: float, c: Color) -> void: draw_rect(Rect2(p, Vector2(128, 14)), Color(.03, .12, .20, .9)); draw_rect(Rect2(p + Vector2(2, 2), Vector2(124 * clampf(k, 0, 1), 10)), c)

func _radar(sub: Submarine, c: Vector2) -> void:
	var r := 88.0; var s: Sonar = main.sonar; var rng := s.reach; var line := Color(Style.CYAN, .38)
	draw_circle(c, r, Color(.01, .16, .20, .78))
	for k in [.33, .66]: draw_arc(c, r * k, 0, TAU, 40, line, 2)
	draw_line(c - Vector2(r, 0), c + Vector2(r, 0), line, 2); draw_line(c - Vector2(0, r), c + Vector2(0, r), line, 2)
	var sw := -s.sweep; var pts := PackedVector2Array([c]); var cols := PackedColorArray([Color(Style.CYAN, .75)])
	for i in 9: var a := sw + i * .075; pts.append(c + Vector2.from_angle(a) * r * .97); cols.append(Color(.2, .95, .8, .55 * (1.0 - i / 9.0)))
	draw_polygon(pts, cols)
	for b in s.blips:
		var q: Vector2 = (b.at - sub.planar()) * Vector2(1, -1) / rng * r
		if q.length() > r * .96: continue
		var a: float = clampf(b.life / 3.0, 0, 1)
		if b.kind == "rock": draw_rect(Rect2(c + q - Vector2(1.5, 1.5), Vector2(4, 4)), Color(.25, .75, .72, .75 * a))
		elif b.kind == "metal": draw_colored_polygon(PackedVector2Array([c + q + Vector2(0, -5), c + q + Vector2(5, 0), c + q + Vector2(0, 5), c + q + Vector2(-5, 0)]), Color(Style.AMBER, a))
		else: draw_circle(c + q, 2.5 + b.size * 1.6, Color(.55, 1, .85, a))
	for b in s.bearings:
		if b.vol < .04: continue
		var ang: float = -b.ang; var col := Color(Style.AMBER if b.kind == "song" else Style.TEAL, clampf(b.vol * 1.4, .15, .95) * clampf(b.life * 2, 0, 1)); draw_arc(c, r + 7, ang - .16, ang + .16, 8, col, 6)
		if b.vol > .25: txt(c + Vector2.from_angle(ang) * (r + 34) - Vector2(width(b.kind, 11) * .5, -4), b.kind, 11, col)
	draw_arc(c, r, 0, TAU, 56, Style.CYAN, 3.5); draw_circle(c, 4.5, Color(.8, 1, 1))

## What can be taken twinkles; gains float up from where they were made.
func _glints(sub: Submarine) -> void:
	var v: PixelView = main.view; var t := Time.get_ticks_msec() * .001
	if sub.safe > 0:       # a dash leaves the water torn behind it
		var d := sub.velocity().normalized(); var k := clampf(sub.safe / .42, 0, 1); var tail: Vector2 = sub.planar() - d * sub.rig.length * .45
		for i in 7: var o := d.orthogonal() * (i - 3) * .42; var a := v.world_to_screen(tail + o - d * absf(i - 3) * .3); var b := v.world_to_screen(tail + o - d * (7.5 - absf(i - 3) * 1.1) * k); var n := (b - a).orthogonal().normalized() * (5.5 - absf(i - 3) * .9); draw_colored_polygon(PackedVector2Array([a + n, a - n, b]), Color(.85, .98, 1.0, .7 * k))
	for l: Loot in main.salvage.live.values():
		if l.bagged or l.held or l.plan().distance_to(sub.planar()) > 30: continue
		var k := pow(maxf(sin(t * 2.2 + l.position.x), 0), 6.0); if k < .05: continue
		var p := v.world_to_screen(l.plan() + Vector2(l.r * .3, l.r * .5)); var c := Color("fff2b0", k); draw_line(p - Vector2(15 * k, 0), p + Vector2(15 * k, 0), c, 3); draw_line(p - Vector2(0, 22 * k), p + Vector2(0, 22 * k), c, 3)
	for q in pops: var p := v.world_to_screen(q[0]) - Vector2(width(q[1], 22) * .5, 24 + q[2] * 46); txt(p, q[1], 22, Color(Color("ffe58a"), clampf((1.1 - q[2]) * 3, 0, 1)))

## The live call: what it wants, and which way.
func _call(sub: Submarine) -> void:
	var c: Calls = main.calls; var tx := c.text(); if tx.is_empty(): return
	var v: PixelView = main.view; var p := v.world_to_screen(c.on.at); var foe: bool = c.on.kind == "poachers" and c.drones.size() > 0; var col := Style.RED if foe else Style.AMBER; var pulse := 4 * sin(Time.get_ticks_msec() * .006); var d := sub.planar().distance_to(c.on.at); var known: bool = c.on.kind != "hunt" or c.on.seen
	if known and not main.cam_tool.on:
		var safe := Rect2(Vector2(70, 230), size - Vector2(140, 350))
		if Rect2(Vector2.ZERO, size).grow(-20).has_point(p):
			if c.on.kind != "run" or not c.on.go: draw_arc(p, 42 + pulse, 0, TAU, 32, Color(0, .05, .12, .5), 8); draw_arc(p, 42 + pulse, 0, TAU, 32, col, 3)
		else:
			var o := size * .5; var dir := (p - o).normalized(); var kx := (safe.size.x * .5) / maxf(absf(dir.x), .001); var ky := (safe.size.y * .5) / maxf(absf(dir.y), .001); var q := safe.get_center() + dir * minf(kx, ky); draw_circle(q, 30, Color(.03, .10, .22, .85)); draw_arc(q, 30, 0, TAU, 28, col, 3); draw_colored_polygon(PackedVector2Array([q + dir * (17 + pulse * .4), q - dir * 10 + dir.orthogonal() * 12, q - dir * 10 - dir.orthogonal() * 12]), col); var ds := "%d m" % int(d); txt(q + Vector2(-width(ds, 22) * .5, 56), ds, 22, col)
	for dr: Drone in c.drones: if dr.hp < 3.0 + int(Game.p.rank) / 4: var a := v.world_to_screen(dr.at + Vector2(0, 1.5)); draw_rect(Rect2(a - Vector2(25, 3), Vector2(50, 7)), Color(.03, .08, .16, .9)); draw_rect(Rect2(a - Vector2(24, 2), Vector2(48 * clampf(dr.hp / (3.0 + int(Game.p.rank) / 4), 0, 1), 5)), Style.RED)
	var w := maxf(width(tx[0], 22), width(tx[1], 22)) + 60; var r := Rect2(size.x * .5 - w * .5, 24, w, 76); plate(r, Color(.05, .10, .20, .9), col); txt(r.position + Vector2(30, 32), tx[0], 22, col); txt(r.position + Vector2(30, 60), tx[1], 22)

## The recording: found, then heard, one line at a time, with the sea still going on behind it.
func _reel() -> void:
	var s: Story = main.story; var t := Time.get_ticks_msec() * .001
	if s.reel and not main.cam_tool.on: var p: Vector2 = main.view.world_to_screen(s.at); var r := 40.0 + 5 * sin(t * 4); draw_arc(p, r, 0, TAU, 32, Color(0, .05, .12, .5), 8); draw_arc(p, r, 0, TAU, 32, Style.AMBER, 3)
	if s.now.is_empty(): return
	var w := minf(940.0, size.x - 1000.0) if size.x > 1800 else minf(940.0, size.x - 640.0); var top := 24.0 if main.calls.text().is_empty() else 112.0; var ls: Array = lines_of(s.now.lines[s.now.i], w - 60, 22); var o := Vector2((size.x - w) * .5, top); plate(Rect2(o, Vector2(w, 62 + ls.size() * 28)), Color(.07, .09, .16, .93), Style.AMBER)
	txt(o + Vector2(30, 32), "The Halcyon, reel %d   %s" % [s.now.n, s.now.title], 22, Style.AMBER); var talking: bool = s.now.t > 0 and s.now.t * Story.PACE < s.now.lines[s.now.i].length()
	for i in 12: var a := (3.0 + 11.0 * absf(sin(t * (5.0 + i * 1.3) + i * 2.0))) if talking else 2.0; draw_rect(Rect2(o + Vector2(w - 120 + i * 8, 25 - a), Vector2(4, a * 2)), Color(Style.AMBER, .8))
	var left := int(maxf(s.now.t, 0) * Story.PACE)
	for i in ls.size(): txt(o + Vector2(30, 64 + i * 28), ls[i].left(maxi(left, 0)), 22); left -= ls[i].length() + 1
func lines_of(s: String, w: float, sz: int) -> Array:
	var o: Array = [""]
	for k in s.split(" "):
		if o[-1] != "" and width(o[-1] + " " + k, sz) > w: o.append(k)
		else: o[-1] = k if o[-1] == "" else o[-1] + " " + k
	return o

## Small lights running ahead along the course, and a ring where it ends.
func _trail(sub: Submarine) -> void:
	var n: Nav = main.nav; var v: PixelView = main.view
	if not n.goal.has("at") or n.path.size() < 2: return
	var end := v.world_to_screen(n.goal.at); var c := Style.RED if n.too_deep else Color("ffe58a"); var px := size.y / 500.0
	if not n.arrived and n.left < 60:
		var r := 20.0 + 4 * sin(Time.get_ticks_msec() * .004); draw_arc(end, r, 0, TAU, 28, Color(0, .05, .12, .6), 9); draw_arc(end, r, 0, TAU, 28, c, 4); draw_rect(Rect2(end - Vector2(4, 4), Vector2(8, 8)), Color(c, .9))
	if n.arrived: return
	var s := 5.0 + fmod(Time.get_ticks_msec() * .0016, 1.0) * 3.0
	while s < minf(34.0, n.left - 1.0):
		var p := v.world_to_screen(n.ahead(s)); var q := v.world_to_screen(n.ahead(s + .8)); var d := (q - p).normalized(); var a := smoothstep(4.5, 8.0, s) * smoothstep(34.0, 18.0, s) * .95; var k := px * 3.6
		if d != Vector2.ZERO:
			var arrow := PackedVector2Array([p + (d.orthogonal() - d) * k, p, p - (d.orthogonal() + d) * k]); draw_polyline(arrow, Color(0, .05, .12, a * .6), px * 3.4); draw_polyline(arrow, Color(c, a), px * 1.5)
		s += 3.0

## Where to, how far, what for.
func _course() -> void:
	var n: Nav = main.nav; var g := n.goal
	if g.is_empty(): return
	var over := n.too_deep > 0; var here := n.arrived; var note: String = "Goes to %s m, hull rated %s m" % [Style.money(n.too_deep).trim_suffix(" cr"), Style.money(main.sub.def.max_depth).trim_suffix(" cr")] if over else String(g.do)
	var far := "" if not g.has("at") else "You are here" if here else "%s m" % Style.money(roundi(n.left / 5.0) * 5).trim_suffix(" cr"); var w := maxf(maxf(width(g.name, 22), width(note, 22)) + 36, maxf(width(g.title, 22) + width(far, 22) + 90, 260)); var r := Rect2(size.x - 28 - w, 226, w, 104 if note != "" else 76); plate(r); var o := r.position
	txt(o + Vector2(18, 30), g.title, 22, Style.DIM); txt(o + Vector2(w - 18 - width(far, 22), 30), far, 22, Style.TEAL if here else Style.CYAN)
	if not here and n.path.size() > 1:
		var d: Vector2 = (n.ahead(10.0) - main.sub.planar()) * Vector2(1, -1); d = d.normalized(); var c := o + Vector2(w - 36 - width(far, 22), 22); draw_colored_polygon(PackedVector2Array([c + d * 11, c - d * 8 + d.orthogonal() * 8, c - d * 8 - d.orthogonal() * 8]), Style.CYAN)
	txt(o + Vector2(18, 58), g.name, 22); if note != "": txt(o + Vector2(18, 86), note, 22, Style.AMBER if over else Style.DIM)

func _messages(sub: Submarine) -> void:
	var cx := size.x * .5; var pr: String = main.prompt
	if pr != "":
		var w := width(pr, 22) + 48; var up := 0.0
		for t in toasts: if cx - w * .5 < 96 + width(t[0], 22): up = toasts.size() * 50.0       # step over the notices, never onto them
		if up == 0 and cx + w * .5 > size.x - 352: up = 24.0
		plate(Rect2(cx - w * .5, size.y - 92 - up, w, 44)); txt(Vector2(cx - w * .5 + 24, size.y - 63 - up), pr)
	var warn := ""
	if sub.depth() > sub.def.max_depth: warn = "HULL RATED TO %d m" % int(sub.def.max_depth)
	elif sub.battery <= 0: warn = "BATTERY EMPTY  -  BALLAST BLOWN"
	elif sub.oxygen < 20: warn = "OXYGEN LOW  -  SURFACE"
	elif sub.battery < sub.def.battery * .15: warn = "BATTERY LOW"
	if warn != "" and fmod(Time.get_ticks_msec() / 500.0, 2) < 1.4: txt(Vector2(cx - width(warn, 33) * .5, 160), warn, 33, Style.AMBER)
	if _place_life > 0:
		var a := clampf(_place_life, 0, 1) * clampf((5.0 - _place_life) * 2, 0, 1); var w := width(_place, 44)
		txt(Vector2(cx - w * .5 + 3, 243), _place, 44, Color(0, .05, .12, a * .8)); txt(Vector2(cx - w * .5, 240), _place, 44, Color(Style.TEXT, a)); draw_rect(Rect2(cx - 60, 258, 120, 3), Color(Style.CYAN, a))
	for i in toasts.size():
		var t: Array = toasts[i]; var y := size.y - 60 - (toasts.size() - 1 - i) * 50; var a := clampf(t[2] * 2, 0, 1); var c: Color = {"good": Style.TEAL, "warn": Style.AMBER}.get(t[1], Style.CYAN)
		plate(Rect2(28, y - 32, width(t[0], 22) + 52, 42), Color(.03, .10, .22, .85 * a), Color(c, a * .7)); draw_rect(Rect2(42, y - 16, 8, 8), Color(c, a)); txt(Vector2(62, y - 4), t[0], 22, Color(Style.TEXT, a))

func _viewfinder() -> void:
	var pc: PhotoCamera = main.cam_tool; var v: PixelView = main.view; var fr := pc.frame()
	var a := v.world_to_screen(Vector2(fr.position.x, fr.end.y)); var b := v.world_to_screen(Vector2(fr.end.x, fr.position.y)); var r := Rect2(a, b - a); var c := Color(1, 1, 1, .85)
	for q in [[r.position, 1, 1], [Vector2(r.end.x, r.position.y), -1, 1], [Vector2(r.position.x, r.end.y), 1, -1], [r.end, -1, -1]]: draw_line(q[0], q[0] + Vector2(44 * q[1], 0), c, 4); draw_line(q[0], q[0] + Vector2(0, 44 * q[2]), c, 4)
	for k in [1 / 3.0, 2 / 3.0]: draw_line(r.position + Vector2(r.size.x * k, 0), r.position + Vector2(r.size.x * k, r.size.y), Color(1, 1, 1, .10), 1); draw_line(r.position + Vector2(0, r.size.y * k), r.position + Vector2(r.size.x, r.size.y * k), Color(1, 1, 1, .10), 1)
	if not pc.target.is_empty():
		var q := v.world_to_screen(pc.target.q); var rr: float = clampf(pc.target.rr / v.size * size.y * .7, 18, 260); var g := (1.0 - pc.focus) * 46.0; var col := Style.AMBER.lerp(Style.TEAL, pc.focus)
		for i in 4: draw_arc(q, rr + g + 8, i * PI / 2 + .25, i * PI / 2 + 1.0, 8, col, 3)
		var id: String = pc.target.id; var n: String = Data.species[id].name if Game.known(id) else "Unidentified"; txt(q + Vector2(-width(n, 22) * .5, rr + g + 38), n, 22, Color(Style.TEXT, .9))
		if Game.known(id): txt(q + Vector2(-width(pc.target.state, 22) * .5, rr + g + 62), pc.target.state, 22, Color(Style.DIM, .9))
	var ex := r.position + Vector2(r.size.x + 26, r.size.y * .5); var gd: float = pc.ideal_ev(pc.target.q if not pc.target.is_empty() else pc.center); draw_line(ex - Vector2(0, 90), ex + Vector2(0, 90), Color(1, 1, 1, .4), 2)
	draw_rect(Rect2(ex + Vector2(-9, -gd * 45 - 11), Vector2(18, 22)), Color(Style.TEAL, .35)); draw_rect(Rect2(ex + Vector2(-13, -pc.ev * 45 - 3), Vector2(26, 6)), Style.TEXT); txt(ex + Vector2(-16, 118), "EV", 22, Style.DIM)
	var hint := "%s shoot   %s focus   %s/%s exposure   wheel zoom   %s stow" % [Settings.key_name("primary"), Settings.key_name("secondary"), Settings.key_name("rotate_left"), Settings.key_name("rotate_right"), Settings.key_name("camera")] if not Settings.using_pad else "A shoot   X focus   LB/RB exposure   RS/LS zoom   D-pad up stow"
	txt(Vector2(size.x * .5 - width(hint, 22) * .5, size.y - 28), hint, 22, Color(Style.TEXT, .75))

func _shot_card() -> void:
	var w := 430.0; var slide := smoothstep(0, .35, 6.5 - shot_life) * smoothstep(0, .35, shot_life); var x := size.x - (w + 28) * slide; var d: Dictionary = Data.species[shot.species]; var news: Dictionary = shot.news
	var tags: Array[String] = []
	if news.first: tags.append("NEW SPECIES")
	if news.behaviour and not news.first: tags.append("NEW BEHAVIOUR")
	if shot.variant > 0: tags.append(Ecosystem.VARIANT[shot.variant].to_upper())
	if news.record: tags.append("SIZE RECORD")
	plate(Rect2(x, 236, w, 560), Color(.03, .10, .22, .93), Style.RARITY[d.rarity] if news.first or shot.variant > 0 else Style.LINE)
	draw_texture_rect(shot_tex, Rect2(x + 20, 256, w - 40, (w - 40) / 1.5), false); var y := 256 + (w - 40) / 1.5 + 34
	txt(Vector2(x + 20, y), d.name, 22, Style.TEXT); txt(Vector2(x + 20, y + 24), "%s, %s" % [d.sci, shot.state], 11, Style.DIM); y += 54
	for k in shot.parts: txt(Vector2(x + 20, y), k, 11, Style.DIM); draw_rect(Rect2(x + 150, y - 9, 170, 8), Color(.05, .20, .28)); draw_rect(Rect2(x + 150, y - 9, 170 * shot.parts[k], 8), Style.TEAL.lerp(Style.AMBER, 1.0 - shot.parts[k])); y += 19
	txt(Vector2(x + 340, y - 40), str(shot.score), 44, Style.TEXT); txt(Vector2(x + 20, y + 16), " / ".join(tags) if tags.size() else "Est. %s" % Style.money(shot.value), 22, Style.AMBER if tags.size() else Style.DIM)
	if tags.size(): txt(Vector2(x + 20, y + 42), "Est. %s" % Style.money(shot.value), 22, Style.DIM)
