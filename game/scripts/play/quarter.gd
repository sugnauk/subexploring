class_name Quarter
extends PaintedPlace
## The Drowned Quarter: streets of the Sleeping City, west of the animal it grew on (art/paint/quarter.py, tools/worldgen/layout.py).
## Any other day it is open and quiet. On a trench dive its gate is shut: two bells lift it, one in the lower street and one in the cistern.
## The four rooms make a loop, so either way round will do: past the arm in the arcade, or down the shaft and through the cracked wall.

const MIDDLE := Vector2(971, -116)
const BOUNDS := Rect2(918, -147, 98, 62)
const HALL := {"upper": Rect2(932, -104, 44, 14), "lower": Rect2(930, -132, 38, 17), "cistern": Rect2(974, -133, 37, 16), "court": Rect2(980, -113, 32, 20)}
const WAYS := [[Vector2(941, -110), "shaft"], [Vector2(971, -124), "breach"], [Vector2(991, -115), "shaft"], [Vector2(978, -99.5), "arcade"], [Vector2(1013, -110), "gate"], [Vector2(961, -134), "trap"]]
const PACKS := {"upper": [["collector", "ram", "collector"]], "lower": [["layer", "ram"], ["bulwark", "collector"]], "cistern": [["ram", "ram", "collector"], ["bulwark", "layer"]], "court": [["bulwark", "ram", "collector", "collector"]]}
const BELLS := {"lower": Vector2(949, -124.9), "cistern": Vector2(993.5, -127.4)}
const CELLAR := Rect2(948, -141, 18, 6)
const START := Vector2(935.5, -97)
const GATE := Vector2(1012.3, -110.4)
## where each arm lies across the street: from its root to its tip
const ARMS := [[Vector2(977.4, -93.6), Vector2(978.6, -105.4)], [Vector2(998.0, -114.2), Vector2(984.0, -115.2)]]

var stops := {}                              # name -> {a, b, r, on, body}
var bells := {}                              # name -> {node, lit, swing}
var done: Array = []                         # rooms cleared
var seen: Array = []
var here_ := ""                              # the room being fought over
var arms: Array = []                         # {limb, foe, gone, bulge, side}
var lift := 1.0                              # the gate: 0 shut .. 1 up
var opened := true
var fell := {}                               # broken walls: seconds since
var cache := false
var _t := 0.0
var _told := {}

func raise(e: Ecosystem) -> void:
	eco = e; id = "quarter"; room = Vector2(52, 32); open_at(MIDDLE, "quarter"); param(["wall"], "front", 3.4); param(["trim"], "front", 3.6); param(["gate", "breach", "trap"], "front", 1.2); param(["mid", "far"], "day", .02)
	_stop("gate", Vector2(1012.3, -117), Vector2(1012.3, -104), 1.5); _stop("breach", Vector2(971.1, -129), Vector2(971.1, -119), 1.3); _stop("trap", Vector2(958, -133.3), Vector2(964, -133.3), 1.0)
	var strips := {}; var am: Node3D = (load("res://models/octo_arms.glb") as PackedScene).instantiate()
	for c in am.find_children("*", "MeshInstance3D", true, false): strips[String(c.name)] = c.mesh
	am.free()
	for i in ARMS.size():
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/painted.gdshader"); m.set_shader_parameter("art", load("res://art/octopus/arm_%s.png" % ["lift", "sweep"][i])); m.set_shader_parameter("rig", 9); m.set_shader_parameter("wide", [1.35, 1.1][i]); m.set_shader_parameter("day", 0.0)
		var l := limb(strips[["lift", "sweep"][i]], m); l.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; arms.append({"limb": l, "foe": null, "gone": 1.0, "bulge": 0.0, "side": 1.0}); _stop("arm%d" % i, ARMS[i][0], ARMS[i][1], 1.25)
	for k in BELLS:
		var n: Node3D = (load("res://models/loot_ship_bell.glb") as PackedScene).instantiate(); add_child(n); n.top_level = true; n.scale = Vector3.ONE * 2.6; n.position = Vector3(BELLS[k].x, BELLS[k].y, -.6)
		for q in n.find_children("*", "MeshInstance3D", true, false): q.material_override = WorldStream._mat("kit", {"key": 1.7})
		var h := Submarine.halo(Style.AMBER, 7.0); h.position = Vector3(BELLS[k].x, BELLS[k].y, -.9); h.top_level = true; add_child(h); bells[k] = {"node": n, "halo": h, "lit": false, "swing": 0.0}
	rest_()

func _stop(k: String, a: Vector2, b: Vector2, r: float) -> void:
	var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0; var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(a.distance_to(b) + r * 1.4, r * 2.0, 6); cs.shape = sh; body.add_child(cs); add_child(body)
	body.top_level = true; body.position = Vector3((a.x + b.x) * .5, (a.y + b.y) * .5, 0); body.rotation.z = (b - a).angle(); stops[k] = {"a": a, "b": b, "r": r, "on": true, "body": body, "cs": cs}
func bar(k: String, on: bool) -> void: stops[k].on = on; stops[k].cs.set_deferred("disabled", not on)
## Open water around p, as far as what can move is concerned.
func clear_of(p: Vector2) -> float:
	var d := 99.0
	for k in stops: var s: Dictionary = stops[k]; if s.on: d = minf(d, Geometry2D.get_closest_point_to_segment(p, s.a, s.b).distance_to(p) - float(s.r))
	return d

## Any other day.
func rest_() -> void:
	tr = null; for k in stops: bar(k, false)
	opened = true; lift = 1.0; fell = {"breach": 99.0, "trap": 99.0}; here_ = ""; cache = true; for a in arms: a.foe = null; a.gone = 1.0
	for k in bells: bells[k].lit = true
	_pose(0.0)
## A dive has come this way.
func begin(t_: Trench) -> void:
	tr = t_; for k in stops: bar(k, true)
	opened = false; lift = 0.0; fell = {}; done.clear(); seen = ["upper"]; here_ = ""; cache = false; _told.clear(); for k in bells: bells[k].lit = false
	for i in arms.size(): var f := tr.spawn("arm", (ARMS[i][0] + ARMS[i][1]) * .5); f.seg = ARMS[i]; f.look = (ARMS[i][1] - ARMS[i][0]).orthogonal().normalized(); arms[i].foe = f; arms[i].gone = 0.0; arms[i].bulge = 0.0
	for k in ["breach", "trap"]: var f := tr.spawn("wall", (stops[k].a + stops[k].b) * .5); f.seg = [stops[k].a, stops[k].b]; f.tag = k
	_pose(0.0)

func lost(f: Foe) -> void:
	if f.kind == "wall":
		bar(f.tag, false); fell[f.tag] = 0.0; Sfx.play("thud", 1.0, .5); Sfx.play("creak", 1.0, .6); Game.thump.emit(.8); for i in 6: Game.puff.emit(f.seg[0].lerp(f.seg[1], i / 5.0), 1.2)
		Fx.keep._burst(f.at, 40, 1.1, Color(.62, .70, .60), Vector2(.25, .9), 7.0, 0); tr.say(f.at, "The wall is down"); return
	for i in arms.size(): if arms[i].foe == f: arms[i].foe = null; bar("arm%d" % i, false); Sfx.play("squid", 1.0, .6); Sfx.play("whale", .6, .5); Game.thump.emit(.7); tr.say(f.at, "It lets go"); for j in 4: Game.puff.emit(f.seg[0].lerp(f.seg[1], j / 3.0), 1.4)

## Between fights: which room is this, and what is there to do in it?
func run(dt: float, p: Vector2) -> void:
	for k in HALL:
		var r: Rect2 = HALL[k]; if not r.has_point(p): continue
		if not k in seen: seen.append(k)
		if not k in done and r.grow(-3.0).has_point(p): _fight(k); return
	for k in bells:
		if not bells[k].lit and k in done and p.distance_to(BELLS[k]) < 3.4: _ring(k)
	if not cache and CELLAR.has_point(p) and p.y < -136.6: cache = true; tr.main.sub.hull = minf(tr.main.sub.hull + 30.0, 100.0); tr.pay += 300; tr.say(p, "Hull +30, +300 cr"); Sfx.play("rare", .8); tr.found()
	if opened and lift > .5 and p.x > 1017.5: bar("gate", true); opened = false; Sfx.play("creak", 1.0, .5); Sfx.play("thud", 1.0, .5); Game.thump.emit(.6); tr.meet()
func _fight(k: String) -> void: here_ = k; tr.lock(HALL[k], PACKS[k].duplicate(true))
func cleared() -> void: done.append(here_); here_ = ""
func _ring(k: String) -> void:
	bells[k].lit = true; bells[k].swing = 1.0; Sfx.play("rare", 1.0, .5); Sfx.play("discover", .8, .6); Game.thump.emit(.4); Game.puff.emit(BELLS[k], 1.0); var n := bells.values().filter(func(b): return b.lit).size()
	if n < bells.size(): tr.say(BELLS[k], "One bell more"); return
	opened = true; bar("gate", false); tr.say(BELLS[k], "The gate is open"); tr.main.hud.announce("The city stirs"); Sfx.play("rumble", 1.0, .7); Game.thump.emit(.9)
## Where to go next, for the compass and for the bot.
func next_stop(p: Vector2) -> Vector2:
	if opened: return GATE + Vector2(7, 0)
	for k in ["lower", "cistern"]: if not bells[k].lit and (p.x < 971) == (k == "lower"): return BELLS[k]
	for k in ["lower", "cistern"]: if not bells[k].lit: return BELLS[k]
	return GATE

func stir(dt: float) -> void:
	for a in arms: if typeof(a.foe) == TYPE_OBJECT and not is_instance_valid(a.foe): a.foe = null
	_t += dt; for k in fell: fell[k] += dt
	lift = move_toward(lift, 1.0 if opened else 0.0, dt * (.55 if opened else 2.4)); if opened and lift > 0 and lift < 1 and tr: Game.thump.emit(.05)
	for a in arms: a.gone = move_toward(a.gone, 0.0 if a.foe else 1.0, dt / 1.5)
	_pose(dt)
func _pose(dt: float) -> void:
	place("gate", (bits.gate.pv as Vector2) + Vector2(sin(_t * 60.0) * 1.5 * float(lift > 0 and lift < 1), -lift * 15.5 * ppm)); bits.gate.n.visible = lift < .98
	for k in ["breach", "trap"]:
		var u: float = fell.get(k, 0.0); bits[k].n.visible = u < 1.0; place(k, (bits[k].pv as Vector2) + Vector2(0, u * u * 130.0), u * .25); bits[k].m.set_shader_parameter("gone", minf(u * 1.1, .98))
	for k in bells:
		var b: Dictionary = bells[k]; b.swing = move_toward(b.swing, 0, dt * .35); b.node.rotation.z = sin(_t * 9.0) * b.swing * .7; b.node.position.y = BELLS[k].y + sin(_t * 1.3) * .08; b.node.visible = tr != null; b.halo.visible = tr != null; b.halo.material_override.set_shader_parameter("power", (.95 if b.lit else .28 + .22 * sin(_t * 3.0)) + b.swing)
	for i in arms.size():
		var a: Dictionary = arms[i]; var l: Dictionary = a.limb; l.mesh.visible = a.gone < .99; if a.gone >= .99: l.new = true; continue
		var A: Vector2 = ARMS[i][0]; var B: Vector2 = ARMS[i][1]; var way := (B - A).normalized(); var n := way.orthogonal(); var f: Foe = a.foe; var out := 0.0; var quiver := 0.0
		if f: a.side = signf(f.look.dot(n) + .001); out = 1.0 if f.lunge > 0 else (-.22 * f.wind / Foe.TELL.arm if f.wind >= 0 else 0.0); quiver = .25 if f.wind >= 0 else 0.0; l.mat.set_shader_parameter("flush", clampf(f.ache + (f.wind if f.wind > 0 else 0.0), 0, 1)); l.mat.set_shader_parameter("glow", .25 + .25 * sin(_t * 4.0) + f.ache * .6)
		a.bulge = lerpf(a.bulge, out, 1.0 - exp(-dt * (16.0 if out > .5 else 5.0))); var K := PackedVector3Array(); var back: float = smoothstep(0, 1, a.gone) * 17.0
		for j in 9:
			var u := j / 8.0; var q := A.lerp(B, u * 1.12 - .06) - way * back + n * (sin(u * 5.0 + _t * .9 + i) * .45 * (1.0 + quiver) + sin(_t * 40.0) * quiver * .3); q += n * a.side * a.bulge * 6.5 * sin(clampf(u, 0, 1) * PI)
			K.append(Vector3(q.x, q.y, lerpf(-1.6, .2, sin(u * PI))))
		lay(l, K, dt, 9.0)

## The dive's own chart: four rooms, two bells, one gate.
func chart(h: Hud, at: Vector2) -> void:
	var k := 3.1; var w := Vector2(104, 60) * k; h.plate(Rect2(at, w)); var S := func(p: Vector2) -> Vector2: return at + Vector2(p.x - 921, -88 - p.y) * k + Vector2(0, 6)
	for n in HALL:
		var r: Rect2 = HALL[n]; var o: Vector2 = S.call(Vector2(r.position.x, r.end.y)); var b := Rect2(o, r.size * k); var known: bool = n in seen
		h.draw_rect(b, Color(Style.CYAN, .30) if n in done else Color(Style.AMBER, .28) if n == here_ else Color(.10, .22, .34, .9 if known else .35)); h.draw_rect(b, Color(Style.LINE, 1.0 if known else .4), false, 2)
	for q in WAYS:
		if q[1] == "trap" and not fell.has("trap"): continue
		var shut: bool = q[1] == "arcade" and arms[0].foe != null or q[1] == "breach" and not fell.has("breach") or q[1] == "gate" and not opened or q[0].x > 985 and q[1] == "shaft" and arms[1].foe != null; h.draw_circle(S.call(q[0]), 6, Style.RED if shut else Style.CYAN)
	for n in BELLS: h.draw_circle(S.call(BELLS[n]), 7, Style.AMBER if bells[n].lit else Color(.02, .05, .1)); h.draw_arc(S.call(BELLS[n]), 7, 0, TAU, 16, Style.AMBER, 2)
	var me: Vector2 = S.call(eco.sub.planar()); h.draw_circle(me, 6 + sin(_t * 5.0), Style.TEXT)
func advice(p: Vector2) -> String:
	if here_ != "": return ""
	if opened: return "The gate is open"
	var n := bells.values().filter(func(b): return b.lit).size()
	for f in tr.foes:
		if f.gone or f.gap(p) > 9.0: continue
		if f.kind == "wall": return "Cracked. Bolts will not do it: dash at it, or throw something through it"
		if f.kind == "arm": return "One of its arms. Hurt it until it lets go"
	return "Two bells lift the gate" if n == 0 else "One bell more"
