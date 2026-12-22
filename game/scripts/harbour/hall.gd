class_name Hall
extends CanvasLayer
## The public aquarium, a real room on the harbour front. You walk it; the town walks it with you.

const H0 := 19.6              # metres of hall in view
const EYE := 6.15             # camera height
const ORDER := ["reef", "midnight", "kelp", "lumen"]
const T0 := 1.62; const T1 := 12.42
const FOLK := ["hall_mother", "hall_girl", "hall_sailor", "hall_aunt", "hall_boy"]
const REMARKS := {"any": ["Look at the light on the floor.", "I could stand here all day.", "Mama, that one looked at me."], "octopus": ["It just changed colour. Did you see?", "Which arm is it thinking with?"], "turtle": ["She was hurt, they say. Not any more.", "How old is she?"], "moon_jelly": ["They are mostly water.", "Is it asleep?"], "crown_jelly": ["Like a lamp somebody dropped."], "angelfish": ["The striped ones always turn together."], "lionfish": ["Do not touch that one."], "viperfish": ["All teeth.", "I will dream about that."], "sardine": ["One fish made of forty."], "lumen_tetra": ["Stars, but wet."], "lumen_jelly": ["Nobody said the bottom was beautiful."], "empty": ["When does it open?", "What will they put in here?"]}
var main: Node
var vp: SubViewport
var cam: Camera3D
var rect: ColorRect
var root: Node3D
var tanks := {}               # id -> Tank
var bays := {}                # id -> {x0, x1, desk, glass, icon}
var width := 0.0
var sel := ""                 # tank whose desk you stand at
var player: Dictionary
var folk: Array = []
var on := false
var _mats: Array = []         # everything lit by lamps and tanks
var _t := 0.0
var _turn := 0
var _cx := 12.0
var _front: Node3D
var _tick := 0.0
var _prompt: Label
var _box: PanelContainer
var _say: Label
var _sayer: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _blank: ImageTexture
var _wait: Array = []         # tanks still to be filled, out of sight

func _init() -> void:
	layer = 1; visible = false
	vp = SubViewport.new(); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(vp)
	rect = ColorRect.new(); rect.set_anchors_preset(Control.PRESET_FULL_RECT); rect.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://shaders/upscale.gdshader"); m.set_shader_parameter("levels", 40.0); m.set_shader_parameter("crisp", .25); rect.material = m; add_child(rect)

func _ready() -> void:
	(rect.material as ShaderMaterial).set_shader_parameter("world", vp.get_texture()); var im := Image.create(4, 4, false, Image.FORMAT_RGB8); _blank = ImageTexture.create_from_image(im)
	_box = PanelContainer.new(); _box.theme = Style.theme(); _box.anchor_left = .5; _box.anchor_right = .5; _box.anchor_top = 1; _box.anchor_bottom = 1; _box.offset_bottom = -34; _box.offset_top = -34; _box.grow_horizontal = Control.GROW_DIRECTION_BOTH; _box.grow_vertical = Control.GROW_DIRECTION_BEGIN; _box.add_theme_stylebox_override("panel", Style.box(Style.PANEL, Style.LINE, 3, 20)); add_child(_box)
	_prompt = Style.label("", 22); _box.add_child(_prompt); _say = Style.label("", 22, Style.TEXT); _say.theme = Style.theme(); _say.add_theme_color_override("font_shadow_color", Color(0, .05, .12, .95)); _say.add_theme_constant_override("shadow_offset_x", 3); _say.add_theme_constant_override("shadow_offset_y", 3); add_child(_say)

func _build() -> void:
	root = Node3D.new(); root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; vp.add_child(root); cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.near = .5; cam.far = 120; cam.position = Vector3(12, EYE, 60); vp.add_child(cam)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("04101f"); env.glow_enabled = true; env.glow_intensity = .5; env.glow_bloom = .02; env.glow_hdr_threshold = 1.0; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN; env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	_prop("hall_door", Vector3(0, 0, 0)); var x := 6.4; var lamps := PackedVector4Array(); var rects := PackedVector4Array()
	for i in ORDER.size():
		var id: String = ORDER[i]; var wide: bool = Data.aquarium[id].bay == "w"; var W := 22.6 if wide else 11.0; var tw := 20.46 if wide else 9.3; _prop("hall_bay_w" if wide else "hall_bay_n", Vector3(x, 0, 0))
		var a := x + (W - .95 - tw) * .5; rects.append(Vector4(a, a + tw, T0, T1)); var desk := x + (W * .385 if wide else W * .40)
		var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(tw + .1, T1 - T0 + .1); q.mesh = qm; q.position = Vector3(a + tw * .5, (T0 + T1) * .5, .06); var gm := _mat(2, {"which": i, "dry": 1.0}); q.material_override = gm; root.add_child(q)
		_prop("hall_console", Vector3(desk, 0, .7)); for lx in ([.19, .76] if wide else [.46]): lamps.append(Vector4(x + W * lx, 13.9, 1.0, 0)); _lamp(x + W * lx)
		_prop("hall_sconce", Vector3(x + W - .475, 5.0, .5)); _prop("hall_planter", Vector3(x + W - (2.7 if wide else 1.0), 0, 1.3))
		if wide: _prop("hall_bench", Vector3(x + W * .74, 0, .9))
		bays[id] = {"x0": x, "x1": x + W, "desk": desk, "glass": gm, "a": a, "tw": tw, "icon": null}; x += W
	width = x; while lamps.size() < 12: lamps.append(Vector4.ZERO)
	_prop("hall_planter", Vector3(5.2, 0, 1.3)); _prop("hall_sconce", Vector3(5.92, 5.0, .5))
	var f := MeshInstance3D.new(); var fm := PlaneMesh.new(); fm.size = Vector2(width + 80, 13); f.mesh = fm; f.position = Vector3(width * .5, 0, 7.1); f.material_override = _mat(1); root.add_child(f)
	var side := MeshInstance3D.new(); var sm := BoxMesh.new(); sm.size = Vector3(40, 30, 12); side.mesh = sm; side.position = Vector3(width + 20, 8, 5); side.material_override = _mat(4); root.add_child(side); var s2: MeshInstance3D = side.duplicate(); s2.position.x = -20; root.add_child(s2)
	for m in _mats: m.set_shader_parameter("lamps", lamps); m.set_shader_parameter("rects", rects)
	_front = Node3D.new(); root.add_child(_front)       # planting nearest the eye
	for c in [[-15.6, .9], [15.4, 1.05]]:
		for k in [["boulder_b", 0, -.6, 2.6], ["boulder_b", -2.6 * signf(c[0]), -1.5, 1.9], ["stag_orange_a", .4 * signf(c[0]), .7, 1.5], ["stag_purple_a", -1.6 * signf(c[0]), .1, 1.05], ["tube_violet", -3.3 * signf(c[0]), -.4, 1.1]]:
			var mi := MeshInstance3D.new(); mi.mesh = WorldStream.glb_mesh("res://models/%s.glb" % k[0]); mi.position = Vector3(c[0] + k[1], -3.4 + k[2] + 12 * .36, 14); mi.scale = Vector3.ONE * float(k[3]) * c[1]; mi.rotation.y = float(k[1]); mi.material_override = _mat(4, {"dry": 1.0 if k[0] in ["tube_violet", "stag_purple_a"] else 0.0}); _front.add_child(mi)
	player = _person("hall_player", 9.0, 3.4, 1.62); player.you = true

func _mat(kind: int, p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/hall.gdshader"); m.set_shader_parameter("kind", kind); for k in p: m.set_shader_parameter(k, p[k])
	if kind != 5: m.render_priority = 0
	_mats.append(m); return m

func _prop(n: String, at: Vector3) -> Node3D:
	var s: Node3D = (load("res://models/%s.glb" % n) as PackedScene).instantiate(); s.position = at; root.add_child(s); var m := _mat(0)
	for c in s.find_children("*", "MeshInstance3D", true, false): c.material_override = m; c.extra_cull_margin = 20
	return s

func _lamp(x: float) -> void:
	_prop("hall_lamp", Vector3(x, 13.9, 1.1)); var c := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(9, 5); q.center_offset = Vector3(0, -2.5, 0); c.mesh = q; c.position = Vector3(x, 13.82, 1.2); var m := ShaderMaterial.new(); m.shader = load("res://shaders/hall_cone.gdshader"); c.material_override = m; root.add_child(c)

func _person(n: String, x: float, z: float, h: float) -> Dictionary:
	var mi := MeshInstance3D.new(); mi.mesh = WorldStream.glb_mesh("res://models/%s.glb" % n); var m := _mat(3, {"t": h / 1.7}); mi.material_override = m; mi.extra_cull_margin = 6; root.add_child(mi)
	return {"n": n, "mesh": mi, "mat": m, "x": x, "z": z, "dir": 1.0, "yaw": 0.0, "goal": x, "wait": 0.0, "stride": _rng.randf() * 6.0, "gait": 0.0, "point": 0.0, "you": false, "speed": _rng.randf_range(1.0, 1.5), "kid": null, "lead": null}

# ---------------------------------------------------------------- opening hours
func enter() -> void:
	if root == null: _build()
	on = true; visible = true; Aquarium.settle(main.mood.hour); _resize(); _cx = clampf(player.x, 0, width); _place(1.0); _wait = ORDER.filter(func(i): return Aquarium.built(i) and not _seen(i)); for i in ORDER: if not i in _wait: refresh(i)
	_crowd(); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; _place(1.0)

func leave() -> void:
	on = false; visible = false; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for t: Tank in tanks.values(): t.queue_free()          # a tank is a whole sea: only kept while someone is looking
	tanks.clear()

var _rows := 540.0
func pixels() -> float: return _rows
func _resize() -> void:
	var q := PixelView.fit(get_tree().root.size, maxi(int(Settings.v.px), 540)); _rows = q.rows; vp.size = q.size; q.apply.call(rect.material)
func aspect() -> float: return float(maxi(get_tree().root.size.x, 1)) / maxi(get_tree().root.size.y, 1)

## Brings the room in line with the book after any change.
func refresh(only := "") -> void:
	for id in ORDER:
		if only != "" and id != only: continue
		var b: Dictionary = bays[id]
		if Aquarium.built(id):
			if not tanks.has(id): var t := Tank.new(); add_child(t); t.setup(id, Vector2i(int(b.tw / H0 * pixels()), int((T1 - T0) / H0 * pixels()))); tanks[id] = t
			tanks[id].restock()
		_icon(id)
	_light()

func _light() -> void:
	var tint := PackedVector4Array()
	for i in ORDER.size():
		var id: String = ORDER[i]; var c := {"reef": Color(.16, .62, .66), "midnight": Color(.10, .16, .62), "kelp": Color(.16, .50, .26), "lumen": Color(.34, .22, .78)}[id] as Color; tint.append(Vector4(c.r, c.g, c.b, (1.0 if id in ["reef", "kelp"] else .7) if tanks.has(id) else 0.0)); bays[id].glass.set_shader_parameter("dry", 0.0 if tanks.has(id) else 1.0)
	for m in _mats:
		m.set_shader_parameter("tints", tint)
		for i in 4: m.set_shader_parameter("tank%d" % i, tanks[ORDER[i]].vp.get_texture() if tanks.has(ORDER[i]) else _blank)

func _icon(id: String) -> void:      # the desk shows its most celebrated resident
	var b: Dictionary = bays[id]; if b.icon: b.icon.queue_free(); b.icon = null
	var s: Dictionary = Aquarium.rec(id).get("stock", {}); var best := ""
	for k in s: if best == "" or Ecosystem.RARITY[Data.species[k].rarity] > Ecosystem.RARITY[Data.species[best].rarity]: best = k
	if best == "": return
	var mi := MeshInstance3D.new(); mi.mesh = WorldStream.glb_mesh("res://models/%s.glb" % best); var a := mi.mesh.get_aabb(); var k := .62 / maxf(a.size.x, a.size.y); mi.scale = Vector3(k, k, .02); mi.position = Vector3(b.desk - .52 - a.get_center().x * k, 1.42 - a.get_center().y * k, 1.75); mi.material_override = _mat(6); root.add_child(mi); b.icon = mi

func _crowd() -> void:
	for f in folk: f.mesh.queue_free(); _mats.erase(f.mat)
	folk.clear(); if not Aquarium.any_built(): return
	_rng.seed = hash(Game.p.days); var n := clampi(2 + int(Aquarium.visitors() / 7.0), 2, 11); var open := ORDER.filter(Aquarium.built)
	for i in n:
		var k: String = FOLK[i % FOLK.size()]; var id: String = open[_rng.randi() % open.size()]; var x := _rng.randf_range(bays[id].x0 + 1.5, bays[id].x1 - 2.0); var f := _person(k, x, _rng.randf_range(1.9, 3.0), {"hall_mother": 1.7, "hall_girl": 1.5, "hall_sailor": 1.7, "hall_aunt": 1.6, "hall_boy": 1.25}[k]); f.wait = _rng.randf_range(0, 9); f.goal = x; folk.append(f)
		if k == "hall_mother": var c := _person("hall_child", x + .7, f.z + .2, 1.12); c.lead = f; folk.append(c)
	if Aquarium.book().keeper: var kp := _person("hall_keeper", bays[open[0]].desk + 2.4, 2.2, 1.7); kp.keeper = true; folk.append(kp)

# ---------------------------------------------------------------- every frame
func step(dt: float) -> void:
	if _wait.size(): refresh(_wait.pop_front())
	_t += dt; var free: bool = main.screens.current == ""; var ax := Input.get_axis("move_left", "move_right") if free else 0.0
	player.x = clampf(player.x + ax * dt * (6.6 if Input.is_action_pressed("boost") else 3.5), 1.6, width - 1.6); player.gait = move_toward(player.gait, 1.0 if absf(ax) > .1 else 0.0, dt * 6); if absf(ax) > .1: player.dir = signf(ax)
	player.stride += dt * (13.0 if Input.is_action_pressed("boost") else 8.0) * absf(ax); _show(player, dt)
	for f in folk: _walk(f, dt)
	for t: Tank in tanks.values(): if _seen(t.id): t.step(minf(dt, .05))
	var vis := ORDER.filter(func(i): return tanks.has(i) and _seen(i))
	if vis.size(): _turn = (_turn + 1) % vis.size(); tanks[vis[_turn]].draw()
	sel = ""
	for id in ORDER: if absf(player.x - bays[id].desk) < 2.6: sel = id
	var key: String = Settings.key_name("interact") if not Settings.using_pad else "B"
	_prompt.text = "%s  Step outside" % key if player.x < 4.2 else ("%s  %s" % [key, Data.aquarium[sel].name + ("" if Aquarium.built(sel) else ", waiting for a patron")] if sel != "" else "%s%s to walk" % [Settings.key_name("move_left"), Settings.key_name("move_right")]); _box.visible = free
	_place(dt); _talk(dt); _tick -= dt
	if _tick <= 0: _tick = 2.0; Aquarium.settle(main.mood.hour)

func _seen(id: String) -> bool: var h := H0 * aspect() * .5; return bays[id].a < _cx + h and bays[id].a + bays[id].tw > _cx - h

func _place(dt: float) -> void:
	var h := H0 * aspect() * .5; var want: float = clampf(player.x + player.dir * 1.5, h, width - h) if width > h * 2 else width * .5; _cx = lerpf(_cx, want, 1.0 - exp(-dt * 2.6)) if dt < 1 else want
	var tx := H0 / pixels(); var s := floorf(_cx / tx) * tx; cam.position = Vector3(s, EYE, 60); cam.size = H0 + tx * 4; (rect.material as ShaderMaterial).set_shader_parameter("scroll", Vector2((_cx - s) / tx, 0)); _front.position.x = s

func _show(f: Dictionary, dt: float) -> void:
	var to := (0.0 if f.dir > 0 else PI) if f.gait > .1 or f.point > .1 else (.55 if f.dir > 0 else PI - .55) ; f.yaw = lerp_angle(f.yaw, to, minf(dt * 9, 1)); f.mesh.position = Vector3(f.x, 0, f.z); f.mesh.rotation.y = f.yaw
	f.mat.set_shader_parameter("stride", f.stride); f.mat.set_shader_parameter("gait", f.gait); f.mat.set_shader_parameter("point", f.point)

func _walk(f: Dictionary, dt: float) -> void:
	if f.lead: f.goal = f.lead.x + .75 * f.lead.dir; f.wait = 0.0 if absf(f.goal - f.x) > .5 else 1.0
	elif f.has("keeper"): if f.wait <= 0 and absf(f.goal - f.x) < .1: f.wait = 14.0; var o := ORDER.filter(Aquarium.built); f.goal = bays[o[_rng.randi() % o.size()]].desk + 2.2
	elif f.wait <= 0 and absf(f.goal - f.x) < .1:
		if _rng.randf() < .75: f.wait = _rng.randf_range(5, 15); f.look = _rng.randf() < .4
		var o := ORDER.filter(Aquarium.built); if o.is_empty(): return
		var b: Dictionary = bays[o[_rng.randi() % o.size()]]; f.goal = _rng.randf_range(b.x0 + 1.5, b.x1 - 2.0)
	f.wait -= dt; var go: bool = f.wait <= 0 and absf(f.goal - f.x) > .08; f.gait = move_toward(f.gait, 1.0 if go else 0.0, dt * 5)
	if go: f.dir = signf(f.goal - f.x); f.x += f.dir * f.speed * dt * (1.5 if f.lead else 1.0); f.stride += dt * f.speed * 5.6
	f.point = move_toward(f.point, 1.0 if not go and (f.n == "hall_child" or f.get("look", false)) and fmod(_t + f.speed * 40.0, 9.0) < 3.5 else 0.0, dt * 4); _show(f, dt)

## Now and then somebody says something about what is really in front of them.
func _talk(dt: float) -> void:
	if _sayer.is_empty():
		_say.visible = false; if folk.is_empty() or _rng.randf() > dt * .22: return
		var f: Dictionary = folk[_rng.randi() % folk.size()]; if f.gait > .1 or absf(f.x - _cx) > 13: return
		var pool: Array = REMARKS.any.duplicate()
		for id in ORDER: 
			if f.x < bays[id].x0 or f.x > bays[id].x1: continue
			for sp in Aquarium.rec(id).get("stock", {}): pool.append_array(REMARKS.get(sp, [])); pool.append_array(REMARKS.get(sp, []))
		_sayer = {"f": f, "t": 4.5}; _say.text = pool[_rng.randi() % pool.size()]; return
	_sayer.t -= dt; var w := get_viewport().get_visible_rect().size; var u := Vector2((_sayer.f.x - _cx) / (H0 * aspect()) + .5, .5 - (2.05 - _sayer.f.z * .36 - EYE) / H0) * w
	_say.visible = main.screens.current == ""; _say.modulate.a = clampf(_sayer.t * 2.0, 0, 1); _say.position = (u - Vector2(_say.size.x * .5, _say.size.y + 6)).clamp(Vector2(10, 0), Vector2(w.x - _say.size.x - 10, w.y)); if _sayer.t <= 0: _sayer = {}

func interact() -> void:
	if player.x < 4.2: main.leave_hall()
	elif sel != "": main.screens.open("tank"); Sfx.play("ui", .6)
