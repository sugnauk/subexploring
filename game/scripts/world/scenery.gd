class_name Scenery
extends Node3D
## Everything hand-placed that does something: the Marigold, giant clams, the Tide Vault, lava, lamps and light shafts.

var main: Node
var stream: WorldStream
var clams: Array = []            # {i, at, z, s, pearl, open, shy, node, upper}
var locks: Array = []            # {at, lit, mat, light}
var sets: Array = []             # [node, centre, radius]: shown only when near
var vault: Node3D
var vault_body: StaticBody3D
var _vault_k := 0.0
var _bombs: GPUParticles3D
var _erupt := 9.0
var _heat_said := 0.0
var _blast: OmniLight3D

static func paint(col: Color, emit := 0.0, sid := 0.0) -> Array: return [Color(col.r, col.g, col.b, 1.0 - emit), Vector2(sid, 0)]
static func poly(st: SurfaceTool, v: Array, p: Array, uv = null) -> void:
	for t in range(1, v.size() - 1):
		for k in [0, t, t + 1]: st.set_color(p[0]); st.set_uv(p[1] if uv == null else uv[k]); st.add_vertex(v[k])
static func instance(st: SurfaceTool, m: Material, margin := 30.0) -> MeshInstance3D:
	st.generate_normals(); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m; mi.extra_cull_margin = margin; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return mi
static func ring(r0: float, r1: float, p: Array, m: Material, n := 26) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a := TAU * i / n; var b := TAU * (i + 1) / n; var A := Vector3(cos(a), sin(a), 0); var B := Vector3(cos(b), sin(b), 0)
		if r0 <= 0: poly(st, [Vector3.ZERO, A * r1, B * r1], p)
		else: poly(st, [A * r0, A * r1, B * r1, B * r0], p)
	return instance(st, m)
static func shaft(w0: float, w1: float, l: float, lean: float, c: Color, power: float, day := 0.0) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 6
	for i in N:      # split across so the taper does not skew the texture
		var u := float(i) / N; var v := float(i + 1) / N; var a := u - .5; var b := v - .5
		poly(st, [Vector3(a * w0, 0, 0), Vector3(b * w0, 0, 0), Vector3(b * w1 - lean * l, -l, 0), Vector3(a * w1 - lean * l, -l, 0)], paint(Color.WHITE), [Vector2(u, 0), Vector2(v, 0), Vector2(v, 1), Vector2(u, 1)])
	return instance(st, WorldStream._mat("shaft", {"tint": c, "power": power, "day": day}), 60)
static func slab(sz: Vector3, col: Color, sid: float, m: Material) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var h := sz * .5; var p := paint(col, 0, sid)
	for q in [[Vector3(-1,-1,1), Vector3(1,-1,1), Vector3(1,1,1), Vector3(-1,1,1)], [Vector3(-1,1,1), Vector3(1,1,1), Vector3(1,1,-1), Vector3(-1,1,-1)], [Vector3(1,-1,1), Vector3(1,-1,-1), Vector3(1,1,-1), Vector3(1,1,1)], [Vector3(-1,-1,-1), Vector3(-1,-1,1), Vector3(-1,1,1), Vector3(-1,1,-1)]]: poly(st, q.map(func(v): return v * h), p)
	return instance(st, m)

func _model(n: String, at: Vector3, s := 1.0) -> Node3D:
	var m: Node3D = (load("res://models/%s.glb" % n) as PackedScene).instantiate(); m.position = at; m.scale = Vector3.ONE * s; var mt := WorldStream._mat("kit")
	for c in m.find_children("*", "MeshInstance3D", true, false): c.material_override = mt; c.extra_cull_margin = 14
	return m
func _place(n: Node3D, c: Vector2, r: float) -> void: add_child(n); sets.append([n, c, r])

func build() -> void:
	var ix: Dictionary = stream.index; _wreck(ix.wreck)
	for l in ix.lamps: _lamp(l[0], l[1], l[2], l[3], l[4], l[5])
	for q in ix.shafts: var s := shaft(q[2], q[2] * 1.9, q[3], q[4], Color(q[5]), .20 if q[1] > -5 else .34, 1.0 if q[1] > -5 else 0.0); s.position = Vector3(q[0], q[1], -4.5); _place(s, Vector2(q[0], q[1] - q[3] * .5), q[3] * .6)
	for q in ix.clams:
		var n := _model("giant_clam", Vector3(q[0], q[1] + .5 * q[3], q[2]), q[3]); n.rotation.x = .16; for k in ["Upper", "Lower", "Mantle"]: n.get_node(k).material_override = Submarine.rig_mat({"grain": .2, "glow": .55 if q[1] > -100 else 1.0})
		clams.append({"i": int(q[5]), "at": Vector2(q[0], q[1]), "z": float(q[2]), "s": float(q[3]), "pearl": q[4], "open": 0.0, "shy": 0.0, "node": n, "upper": n.get_node("Upper"), "ph": q[0] * .37}); _place(n, Vector2(q[0], q[1]), 4)
		var o := OmniLight3D.new(); o.position = Vector3(0, 1.0, 1.4); o.omni_range = 4.5; o.light_color = Color("4ac8ff"); o.light_energy = .9; n.add_child(o)
	# the Tide Vault
	var v: Dictionary = ix.vault; vault = _model("ruin_vault", Vector3(v.x, v.y, -1.7), .96); _place(vault, Vector2(v.x, v.y), 8); vault_body = _wall(Vector2(v.x, v.y), Vector2(.8, 5.6))
	for q in v.locks:
		var r := _model("ruin_resonator", Vector3(q[0], q[1], -2.2), 1.1); var gm := WorldStream._mat("kit", {"glow": .12}); r.get_node("Glow").material_override = gm; _place(r, Vector2(q[0], q[1]), 5)
		var o := OmniLight3D.new(); o.position = Vector3(0, 2.4, 1.2); o.omni_range = 8; o.light_color = Color("5affe0"); o.light_energy = .3; r.add_child(o); locks.append({"at": Vector2(q[0], q[1] + 2.4), "lit": false, "mat": gm, "light": o})
	for q in ix.lava: _lava(q[0], q[1], q[2])
	for q in ix.hero.get("lava_smoker", []): var p := _plume(1.0 * float(q[3]), 22); p.position = Vector3(q[0], q[1] + 5.2 * q[3], q[2]); _place(p, Vector2(q[0], q[1] + 8), 14)
	var big := _plume(4.2, 44); big.position = Vector3(1336, -306, -5); _place(big, Vector2(1336, -290), 30)
	_bombs = GPUParticles3D.new(); _bombs.amount = 34; _bombs.lifetime = 3.6; _bombs.one_shot = true; _bombs.explosiveness = .86; _bombs.emitting = false; _bombs.position = Vector3(1336, -309, -2)
	var pm := ParticleProcessMaterial.new(); pm.direction = Vector3(0, 1, 0); pm.spread = 27; pm.initial_velocity_min = 8; pm.initial_velocity_max = 21; pm.gravity = Vector3(0, -8.5, 0); pm.scale_min = .25; pm.scale_max = 1.1; pm.damping_min = .4; pm.damping_max = 1.2; pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(3, .2, 1.4); _bombs.process_material = pm
	var bm := SphereMesh.new(); bm.radius = .42; bm.height = .7; bm.radial_segments = 7; bm.rings = 4; _bombs.draw_pass_1 = bm; _bombs.material_override = WorldStream._mat("lava"); _bombs.visibility_aabb = AABB(Vector3(-40, -20, -10), Vector3(80, 60, 20)); add_child(_bombs)
	_blast = OmniLight3D.new(); _blast.position = Vector3(1336, -298, 1); _blast.omni_range = 34; _blast.light_color = Color("ff7a2a"); _blast.light_energy = 0; add_child(_blast)

func reset() -> void:
	for l in locks: l.lit = Game.p.flags.get("vault", false)
	_vault_k = 1.0 if Game.p.flags.get("vault", false) else 0.0; _pose_vault()
	for w in main.salvage.weak:
		var gone: bool = Game.p.flags.get("cut_" + w.id, false); w.hp = 0.0 if gone else 2.6; w.node.visible = not gone; w.body.collision_layer = 0 if gone else 1

func _lamp(x: float, y: float, z: float, c: String, e: float, r: float) -> OmniLight3D:
	var o := OmniLight3D.new(); o.position = Vector3(x, y, z); o.light_color = Color(c); o.light_energy = e; o.omni_range = r; o.omni_attenuation = .8;
	_place(o, Vector2(x, y), r); return o
func _wall(at: Vector2, half: Vector2) -> StaticBody3D:
	var b := StaticBody3D.new(); b.collision_layer = 1; var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(half.x * 2, half.y * 2, 6); c.shape = s; b.position = Vector3(at.x, at.y, 0); b.add_child(c); add_child(b); return b
static func _plume(s: float, n: int) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = 7.0; p.preprocess = 7.0; p.randomness = .3; var m := ParticleProcessMaterial.new(); m.direction = Vector3(.12, 1, 0); m.spread = 9; m.initial_velocity_min = 1.5 * s ** .6; m.initial_velocity_max = 2.6 * s ** .6; m.gravity = Vector3(.12, .1, 0); m.scale_min = 1.4 * s; m.scale_max = 2.6 * s
	var c := CurveTexture.new(); var cv := Curve.new(); cv.max_value = 2.0; cv.add_point(Vector2(0, .35)); cv.add_point(Vector2(1, 1.8)); c.curve = cv; m.scale_curve = c; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = .3 * s; p.process_material = m
	var q := QuadMesh.new(); q.size = Vector2.ONE; p.draw_pass_1 = q; p.material_override = WorldStream._mat("smoke"); p.visibility_aabb = AABB(Vector3(-20, -5, -5), Vector3(40, 50, 10)); p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return p
func _lava(x: float, y: float, h: float) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 14; var p := paint(Color.WHITE)
	for i in n:
		var a := -h + 2.0 * h * i / n; var b := a + 2.0 * h / n
		poly(st, [Vector3(a, 0, -11), Vector3(b, 0, -11), Vector3(b, 0, 2.2), Vector3(a, 0, 2.2)], p); poly(st, [Vector3(a, 0, 2.2), Vector3(b, 0, 2.2), Vector3(b, -4, 2.2), Vector3(a, -4, 2.2)], p)
	var mi := instance(st, WorldStream._mat("lava")); mi.position = Vector3(x, y, 0); _place(mi, Vector2(x, y), h + 4); _wall(Vector2(x, y - 2.6), Vector2(h, 2.4))

# ------------------------------------------------------------------ the Marigold
func _wreck(w: Dictionary) -> void:
	var n := Node3D.new(); var rc: Array = w.rect; var c := Vector2((rc[0] + rc[2]) * .5, (rc[1] + rc[3]) * .5); var sz := Vector2(rc[2] - rc[0], rc[3] - rc[1])
	var im := Image.new(); im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://world/wreck.png")); var tex := ImageTexture.create_from_image(im); var mats := []
	for i in 4: mats.append(WorldStream._mat("hull", {"mode": i, "wreck": tex, "rect": Vector4(rc[0], rc[1], rc[2], rc[3])}))
	for q in [[0, 1.0], [1, .5], [2, -9.0]]:
		var mi := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = sz; mi.mesh = qm; mi.position = Vector3(c.x, c.y, q[1]); mi.material_override = mats[q[0]]; mi.extra_cull_margin = 50; n.add_child(mi)
	for k in ["deck", "plate"]:
		var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, stream._mesh_arrays(w[k])); var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = mats[3]; mi.extra_cull_margin = 20; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(mi)
	var g := {}
	for p in w.props:
		if not g.has(p[0]): g[p[0]] = []
		g[p[0]].append([p[1], p[2], p[3], p[4], p[5], p[6], .5])
	stream._add_props(g, n, Transform3D.IDENTITY, 12); var rust := WorldStream._mat("kit")
	for p in w.ports:
		var a: bool = p[3] == "A"; var at := Vector3(p[0], p[1], -8.85); var r: float = p[2] * (1.35 if a else 1.05)
		var d := ring(0, r, paint(Color(.30, .94, .99) if a else Color(.0, .46, .86), .55 if a else .28), Submarine.rig_mat()); d.position = at; n.add_child(d); var o := ring(r, r * 1.32, paint(Color("7a5a44") if not a else Color("2f6a7c"), 0, 1), rust); o.position = at + Vector3(0, 0, .1); n.add_child(o)
		for i in 10: var rv := ring(0, r * .06, paint(Color("b8835a")), Submarine.rig_mat(), 6); rv.position = at + Vector3(cos(i * TAU / 10) * r * 1.16, sin(i * TAU / 10) * r * 1.16, .16); n.add_child(rv)
		if a: var h := Submarine.halo(Color("38d8ff"), r * 5.5); h.position = at + Vector3(0, 0, .3); h.material_override.set_shader_parameter("power", .5); n.add_child(h)
		var s := shaft(r * 1.5, r * 5.5, 9.0 if a else 7.0, .34, Color("35c4f0") if a else Color("2a86d8"), .42 if a else .22); s.position = at + Vector3(0, 0, .4); n.add_child(s)
	_place(n, c, 58)
	for l in w.lights: _lamp(l[0], l[1], l[2], l[3], l[4], l[5])
	for q in w.weak:
		var s := slab(Vector3(q.w * 2, q.h * 2, 6.0), Color("8a5a48"), 1.0, rust); s.position = Vector3(q.x, q.y, -2.0); add_child(s); var x := slab(Vector3(q.w * 2 + .12, .12, .1), Color("ffb84a"), 0.0, Submarine.rig_mat()); x.position = Vector3(0, 0, 3.05); s.add_child(x); var x2: Node3D = x.duplicate(); x2.position.y = q.h * .6; s.add_child(x2); var x3: Node3D = x.duplicate(); x3.position.y = -q.h * .6; s.add_child(x3)
		main.salvage.weak.append({"id": q.id, "at": Vector2(q.x, q.y), "half": Vector2(q.w, q.h), "hp": 2.6, "node": s, "body": _wall(Vector2(q.x, q.y), Vector2(q.w, q.h))})

func breach(w: Dictionary) -> void:
	Game.p.flags["cut_" + w.id] = true; w.body.collision_layer = 0; Sfx.play("creak", .9); Game.thump.emit(.5); Game.puff.emit(w.at, 1.4)
	var t := create_tween().set_parallel(); t.tween_property(w.node, "position:y", w.node.position.y - 7.0, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); t.tween_property(w.node, "rotation:z", 1.1, 2.0); t.chain().tween_callback(func(): w.node.visible = false)

# ------------------------------------------------------------------ per frame
func _pose_vault() -> void:
	for i in 8:
		var a := (i + .5) / 8.0 * TAU + .25; var k := smoothstep(0, 1, _vault_k); var b: Node3D = vault.get_node("Blade%d" % i); b.position = Vector3(cos(a) * 4.5 * k, sin(a) * 4.5 * k, -.5 * k); b.rotation.z = -.5 * k; b.visible = _vault_k < .98
	vault.get_node("Hub").visible = _vault_k < .15; vault_body.collision_layer = 0 if _vault_k > .6 else 1

func step(dt: float) -> void:
	var sub: Submarine = main.sub; var pos := sub.planar(); var t: float = main._t
	for c in clams:
		if not c.node.visible: continue
		var near: bool = pos.distance_to(c.at) < 9.0; c.shy = maxf(c.shy - dt, 0)
		if near and sub.noise > .52: c.shy = maxf(c.shy, 3.5)
		var want := 0.0 if c.shy > 0 else .72 + .28 * sin(t * .6 + c.ph)
		if c.shy > 0 and c.open > .5 and near: Sfx.play("thud", .3, 1.4)
		c.open = move_toward(c.open, want, dt * (3.2 if want < c.open and c.shy > 0 else .35)); c.upper.rotation.x = -.08 - c.open * .72
	# sound wakes the stones; three awake open the door
	var lit := 0; var son: Sonar = main.sonar
	for l in locks:
		var d: float = son.pulse_at.distance_to(l.at)
		if not l.lit and son.pulse_r > d and d < 13.0:
			l.lit = true; Sfx.play("discover", .7, .7 + .12 * locks.find(l)); Game.toast.emit("The stone answers", "good")
		lit += 1 if l.lit else 0; l.mat.set_shader_parameter("glow", 1.4 if l.lit else .12 + .06 * sin(t * 2)); l.light.light_energy = move_toward(l.light.light_energy, 3.2 if l.lit else .3, dt * 4)
	if lit == locks.size() and not Game.p.flags.get("vault", false): Game.p.flags.vault = true; Sfx.play("rumble", .9); Game.thump.emit(.6); Game.toast.emit("Something very large is moving", "warn")
	if Game.p.flags.get("vault", false) and _vault_k < 1.0: _vault_k = minf(_vault_k + dt / 4.5, 1.0); _pose_vault()
	# heat and eruptions
	_heat_said -= dt
	for h in stream.index.heat:
		var k: float = 1.0 - pos.distance_to(Vector2(h[0], h[1])) / float(h[2])
		if k > 0 and not sub.def.heat:
			sub.hurt(dt * (2.0 + 13.0 * k), "heat", true); main.hud.hit()
			if _heat_said <= 0: _heat_said = 5.0; Game.toast.emit("Hull temperature climbing", "warn"); Sfx.play("creak", .7, 1.2)
	_erupt -= dt; _blast.light_energy = move_toward(_blast.light_energy, 0, dt * 2.6)
	if _erupt < 0:
		_erupt = randf_range(11, 19); var d := pos.distance_to(Vector2(1336, -300))
		if d < 110: _bombs.restart(); _bombs.emitting = true; _blast.light_energy = 7.0; Game.thump.emit(clampf(1.0 - d / 90.0, .1, .7)); Sfx.play("rumble", clampf(1.2 - d / 90.0, .2, 1.0))
		if d < 22 and pos.y > -304 and not sub.def.heat: sub.hurt(9, "lava bomb")

func show_near(cam: Vector2, half: Vector2) -> void:
	for s in sets: var d: Vector2 = (s[1] - cam).abs() - half; s[0].visible = maxf(d.x, d.y) < float(s[2]) + 10.0
