class_name Salvage
extends Node3D
## Claw, tow line, cutting torch and lift bags, plus every salvageable object near the submarine.

signal cargo_changed
const TOOLS := ["claw", "torch"]
const NAMES := {"claw": "Claw", "torch": "Cutting torch", "bell": "Specimen bell"}
var main: Node
var tool := "claw"
var sites: Array = []            # {uid, item, at, sits, z, clam}
var live := {}                   # uid -> Loot
var weak: Array = []             # {id, at, half, hp, body} cut-away panels
var towing: Loot
var bags := 1
var state := "idle"              # idle | out | back
var tip := Vector2.ZERO
var tipv := Vector2.ZERO
var grabbed: Loot
var burning := false
var target = null                # Loot or weak panel under the torch
var _claw: Node3D
var _rope: MeshInstance3D
var _spark: MeshInstance3D
var _light: OmniLight3D
var _bub: GPUParticles3D
var _flame: MeshInstance3D
var _t := 0.0
var _said := 0.0

func _ready() -> void:
	_claw = (load("res://models/claw.glb") as PackedScene).instantiate(); add_child(_claw)
	for c in _claw.find_children("*", "MeshInstance3D", true, false): c.material_override = WorldStream._mat("kit")
	_rope = _line(.07, Submarine.rig_mat()); _flame = _line(.10, _glow(Color(.45, .95, 1.0)))
	_spark = Submarine.halo(Color(1, .75, .35), 3.2); add_child(_spark); _light = OmniLight3D.new(); _light.omni_range = 7; _light.light_color = Color("9fe8ff"); add_child(_light)
	_bub = Submarine.make_bubbles(30, 1.4, 60.0, Vector2(.4, 1.6), Vector3(0, 1, 0)); add_child(_bub)

func _glow(c: Color) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/halo.gdshader"); m.set_shader_parameter("tint", c); return m
func _line(w: float, m: Material) -> MeshInstance3D:
	var l := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(1, w, w); l.mesh = b; l.material_override = m; l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(l); return l
func _stretch(l: MeshInstance3D, a: Vector2, b: Vector2, z := .5) -> void:
	l.position = Vector3((a.x + b.x) * .5, (a.y + b.y) * .5, z); l.rotation = Vector3(0, 0, (b - a).angle()); l.scale = Vector3(maxf(a.distance_to(b), .01), 1, 1)

func populate() -> void:
	for l in live.values(): l.queue_free()
	live.clear(); sites.clear(); towing = null; grabbed = null; state = "idle"
	var ix: Dictionary = main.stream.index
	for q in ix.wreck.loot: sites.append({"uid": "marigold_" + q[0], "item": q[1], "at": Vector2(q[2], q[3]), "sits": false, "z": 0.0})
	for q in ix.loot: sites.append({"uid": q[0], "item": q[1], "at": Vector2(q[2], q[3]), "sits": true, "z": 0.0})
	for q in ix.nodes: sites.append({"uid": q[0], "item": q[1], "at": Vector2(q[2], q[3]), "sits": true, "z": 0.0})
	for c in main.scenery.clams: sites.append({"uid": "clam_%d" % c.i, "item": c.pearl, "at": c.at + Vector2(0, .62 * c.s), "sits": false, "z": c.z + 1.25 * c.s, "clam": c})

## Something shed into open water: exists only while you are there to catch it.
func spawn(item: String, uid: String, at: Vector2) -> void:
	if live.has(uid): return
	var l := Loot.new(); l.setup(uid, item, at, false); add_child(l); live[uid] = l; l.free_it()

func belly() -> Vector2: return Submarine.to2(main.sub.model.global_transform * Vector3(.2, -float(main.sub.rig.radius) * .9, 0))
func reach() -> float: return 7.0 * float(main.sub.def.reach)
func capacity() -> int: return int(main.sub.def.cargo)
func used() -> int: return Game.p.hold.reduce(func(a, h): return a + int(Data.items[h.item].size), 0)

func tools() -> Array: return TOOLS + (["bell"] if int(main.sub.def.well) > 0 else [])
func cycle(d := 1) -> void:
	var all := tools(); tool = all[wrapi(all.find(tool) + d, 0, all.size())]; Sfx.play("ui", .6, 1.2); Game.toast.emit("%s ready" % NAMES[tool], "info")

func primary() -> void:
	if tool != "claw": return
	if towing: drop(); return
	if state != "idle": return
	state = "out"; tip = belly(); tipv = (main.aim - tip).normalized() * 17.0 + main.sub.velocity(); Sfx.play("claw", .6)

func drop() -> void:
	if towing: towing.held = false; towing = null; Sfx.play("claw", .5, .7)

func has_gone(uid: String, it: String) -> bool:
	if uid in Game.p.salvaged or Game.p.hold.any(func(h): return h.uid == uid): return true
	return Game.p.harvest.has(uid) and Game.p.days - int(Game.p.harvest[uid]) < int(Data.items[it].get("regrow", 9999))

func step(dt: float) -> void:
	_t += dt; _said -= dt; var s: Submarine = main.sub; var pos := s.planar()
	for q in sites:
		var near: bool = q.at.distance_to(pos) < 62.0
		if near and not live.has(q.uid) and not has_gone(q.uid, q.item):
			var l := Loot.new(); l.setup(q.uid, q.item, q.at, q.sits, q.z); l.clam = q.get("clam", {}); add_child(l); live[q.uid] = l
		elif not near and live.has(q.uid) and live[q.uid] != towing and live[q.uid] != grabbed and live[q.uid].plan().distance_to(pos) > 70: live[q.uid].queue_free(); live.erase(q.uid)
	for u in live.keys():
		var l: Loot = live[u]
		if l.bagged and (l.position.y > -2 or l.plan().distance_to(pos) > 60): l.queue_free(); live.erase(u)
	_claw_step(dt, s); _tow(dt, s); _torch(dt, s); _bell_step(dt, s)
	s.mass = float(s.def.mass) + Game.p.hold.reduce(func(a, h): return a + float(Data.items[h.item].mass), 0.0) * .35

func _nearest(p: Vector2, d: float) -> Loot:
	var best: Loot = null
	for l: Loot in live.values():
		if l.bagged or l == towing: continue
		var q := l.centre().distance_to(p) - l.r * .7
		if q < d: d = q; best = l
	return best

func _claw_step(dt: float, s: Submarine) -> void:
	main.sub.towed = towing != null; var b := belly(); _claw.visible = tool == "claw" or state != "idle"; _rope.visible = state != "idle" or towing != null
	if state == "out":
		tip += tipv * dt; var hit := _nearest(tip, .55)
		if hit:
			if hit.cut > 0: _say("Fixed fast. The torch will free it"); state = "back"
			elif not hit.clam.is_empty() and not hit.reachable(): _say("The clam has shut. Give it quiet"); Sfx.play("thud", .4, 1.6); state = "back"
			else:
				var c: Dictionary = hit.clam; hit.free_it(); hit.held = true; Sfx.play("claw", .8, 1.3); state = "back"
				if not c.is_empty(): c.shy = 9.0
				if hit.def.heavy or used() + int(hit.def.size) > capacity():
					towing = hit; state = "idle"
					_say(("Too heavy to lift aboard. Tow it to open water, then %s for a lift bag" if hit.def.heavy else "The hold is full. Towing: %s sends it up on a lift bag") % Settings.key_name("interact"), true)
				else: grabbed = hit
		elif tip.distance_to(b) > reach() or main.stream.clearance(tip) < 0:
			state = "back"
			if main.stream.clearance(tip) < 0: Game.puff.emit(tip, .35)
	elif state == "back":
		tip = tip.move_toward(b, dt * 13.0)
		if grabbed: grabbed.global_position = Vector3(tip.x, tip.y - .3, 0); grabbed.linear_velocity = Vector3.ZERO
		if tip.distance_to(b) < .35:
			state = "idle"
			if grabbed: _stow(grabbed); grabbed = null
	else: tip = towing.plan() + Vector2(0, towing.r * .8) if towing else b
	var d := (tip - b); _claw.position = Vector3(tip.x, tip.y, .4); _claw.rotation.z = lerp_angle(_claw.rotation.z, d.angle() + PI / 2 if d.length() > .6 and not towing else 0.0, minf(dt * 12, 1)); _claw.scale = Vector3.ONE * .85
	var grip := .55 if state == "out" else (.15 if grabbed or towing else -.05); _claw.get_node("JawA").rotation.z = -grip; _claw.get_node("JawB").rotation.z = grip
	if _rope.visible: _stretch(_rope, b, tip, .38)

func _stow(l: Loot) -> void:
	Game.p.hold.append({"uid": l.uid, "item": l.item}); live.erase(l.uid); l.queue_free(); Sfx.play("coin", .35, .8); Game.toast.emit("%s aboard  (%d / %d)" % [l.def.name, used(), capacity()], "good"); cargo_changed.emit()

func _tow(_dt: float, s: Submarine) -> void:
	if towing == null: return
	if not is_instance_valid(towing): towing = null; return
	var b := belly(); var d := towing.plan() + Vector2(0, towing.r * .8) - b; var L := 3.0; var x := d.length() - L
	if x > 9.0: _say("The line parted"); drop(); return
	if x > 0:      # damped spring: the load leads its own life
		var n := d.normalized(); var rel := (Submarine.to2(towing.linear_velocity) - s.velocity()).dot(n); var f := n * (x * 62.0 + rel * 13.0) * float(s.def.tow)
		towing.apply_central_force(Vector3(-f.x, -f.y, 0)); s.apply_central_force(Vector3(f.x, f.y, 0) * .55)

func can_bag() -> bool: return towing != null and bags > 0 and main.stream.march(towing.plan() + Vector2(0, towing.r + 1.2), Vector2.UP * -1.0, 520.0) > -towing.position.y - towing.r - 4.0
func bag() -> void:
	var l := towing; bags -= 1; towing = null; l.float_away(); Game.land([{"uid": l.uid, "item": l.item}]); Sfx.play("boost", .5, .6); Game.toast.emit("%s on its way up. The harbour will collect it" % l.def.name, "good")

func prompt() -> String:
	if towing == null: return ""
	if bags <= 0: return "No lift bags left. %s to let go" % Settings.key_name("primary")
	return "%s  Attach lift bag  (%d left)" % [Settings.key_name("interact"), bags] if can_bag() else "Towing %s. Find clear water overhead" % towing.def.name

func _say(t: String, force := false) -> void:
	if _said > 0 and not force: return
	_said = 2.0; Game.toast.emit(t, "info")

# ---------------------------------------------------------------- specimen bell
var bell_at := Vector2.ZERO
var bell_k := 0.0                # how far the bell has closed over something
var _bell: MeshInstance3D
var _bell_on := {}               # {a: School|Creature, i: member}

## Whatever small creature is under the bell, if it may be taken.
func _under(p: Vector2) -> Dictionary:
	var best := {}; var bd := 1.15
	for a in main.eco.active:
		if a is School:
			for i in a.n: var d := Vector2(a.P[i].x, a.P[i].y).distance_to(p); if d < bd and absf(a.P[i].z) < 5.0: bd = d; best = {"a": a, "i": i}
		elif a.mesh.visible and not a.def.kind in ["whale", "emperor", "giant"]: var d: float = a.plan().distance_to(p) - a.radius() * .5; if d < bd and absf(a.pos.z) < 6.0: bd = d; best = {"a": a, "i": -1}
	return best

func _refuse(q: Dictionary) -> String:
	var a = q.a
	if not Game.known(a.id): return "Photograph it first, so you know what it needs"
	if not Aquarium.keepable(a.id): return "Too large to keep well. The aquarium can project it instead"
	if Game.p.livewell.size() >= int(main.sub.def.well): return "The livewell is full"
	if a is School and a.taken >= maxi(1, int((a.n + a.taken) * .4)): return "Leave the rest of the shoal together"
	return ""

func _bell_step(dt: float, s: Submarine) -> void:
	if _bell == null:
		_bell = MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = .95; sm.height = 1.9; _bell.mesh = sm; var m := ShaderMaterial.new(); m.shader = load("res://shaders/orb.gdshader"); _bell.material_override = m; _bell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_bell)
	var ready: bool = tool == "bell" and main.playing and not main.cam_tool.on and not s.docked and main.screens.current == ""; _bell.visible = ready
	if not ready: bell_k = 0; return
	var n := s.nose(); var want: Vector2 = n + (main.aim - n).limit_length(4.2); bell_at = bell_at.lerp(want, clampf(dt * 9, 0, 1)) if bell_at.distance_to(n) < 9 else want
	var hold := Input.is_action_pressed("primary"); var q := _under(bell_at)
	if hold and not q.is_empty() and (_bell_on.is_empty() or is_same(_bell_on.a, q.a)):
		var no := _refuse(q)
		if no != "": _say(no); bell_k = 0
		else:
			if bell_k == 0: _bell_on = q
			bell_k += dt / .8
			if q.a is Creature: q.a.vel *= 1.0 - minf(dt * 4, 1)       # a gentle draw holds it in place
			if bell_k >= 1.0: _collect(q)
	else: bell_k = move_toward(bell_k, 0, dt * 2); if bell_k <= 0: _bell_on = {}
	_bell.position = Vector3(bell_at.x, bell_at.y, .6); _bell.scale = Vector3.ONE * lerpf(1.0, .62, bell_k)

func _collect(q: Dictionary) -> void:
	var a = q.a; var v := 0; bell_k = 0; _bell_on = {}; var nm: String = a.def.name
	if a is School: v = a.take(q.i)
	else:
		v = a.variant
		for st in main.eco.sites: if is_same(st.node, a): st.gone = Game.p.days + 2; st.node = null
		main.eco.active.erase(a); a.queue_free()
	Game.p.livewell.append({"id": a.id, "variant": v}); Sfx.play("coin", .4, 1.4); Game.toast.emit("%s in the livewell  (%d / %d)" % [nm, Game.p.livewell.size(), int(main.sub.def.well)], "good")

func _torch(dt: float, s: Submarine) -> void:
	burning = tool == "torch" and main.playing and not main.cam_tool.on and Input.is_action_pressed("primary") and s.battery > 1 and not s.docked and main.screens.current == ""
	var nose := s.nose(); var dir: Vector2 = (main.aim - nose).normalized(); var len := minf(3.4, nose.distance_to(main.aim)); target = null; var best := 1.5
	for l: Loot in live.values(): 
		if l.cut > 0 and l.centre().distance_to(nose) < 4.6 + l.r: 
			var k: float = l.centre().distance_to(nose + dir * len) - l.r
			if k < best: best = k; target = l
	for w in weak:
		if w.hp <= 0: continue
		var c := Vector2(clampf(nose.x, w.at.x - w.half.x, w.at.x + w.half.x), clampf(main.aim.y, w.at.y - w.half.y, w.at.y + w.half.y)); if c.distance_to(nose) < 4.4 and c.distance_to(main.aim) < 3.2: target = w; best = 0
	for l: Loot in live.values(): l.mat.set_shader_parameter("pick", 1.0 if l != towing and not l.bagged and (is_same(l, target) or tool == "claw" and l.reachable() and l.centre().distance_to(main.aim) < l.r + .8 and l.centre().distance_to(s.planar()) < reach() + 1) else 0.0)
	_flame.visible = burning; _spark.visible = burning; _light.visible = burning; _bub.emitting = burning
	if not burning: Sfx.bed("torch", 0.0); return
	s.battery -= dt * 1.6; s.noise = maxf(s.noise, .6); Sfx.bed("torch", .5, 1.0)
	var end := nose + dir * len
	if target is Loot: end = target.centre()
	elif target is Dictionary: end = Vector2(target.at.x, clampf(main.aim.y, target.at.y - target.half.y, target.at.y + target.half.y))
	_stretch(_flame, nose, end, .5); _spark.position = Vector3(end.x, end.y, .9); _light.position = Vector3(end.x, end.y, 1.6); var f := .7 + .5 * sin(_t * 71.0) * sin(_t * 43.0); _light.light_energy = 5.0 * f; _spark.material_override.set_shader_parameter("power", (.9 if target else .4) * f); _bub.position = Vector3(end.x, end.y, .2)
	if target is Loot:
		target.cut -= dt * float(s.def.cut)
		if target.cut <= 0: target.free_it(); target.linear_velocity = Vector3((s.position.x - target.position.x) * .25, 1.0, 0); Sfx.play("thud", .6, 1.5); Game.puff.emit(target.plan(), .5); _said = 0; _say("Loose. Bring it in with the claw"); tool = "claw"
	elif target is Dictionary:
		target.hp -= dt * float(s.def.cut)
		if target.hp <= 0: main.scenery.breach(target); _said = 0; _say("Cut through")
