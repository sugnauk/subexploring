extends Node
## Expedition controller: owns the world, camera direction, input routing and game flow.

const HARBOUR := Vector2(30, -6)
var view: PixelView; var stream: WorldStream; var mood: WaterMood; var eco: Ecosystem; var chart: Chart
var sub: Submarine; var cam_tool: PhotoCamera; var sonar: Sonar; var hud: Hud; var screens: Screens
var playing := false          # a dive is in progress (world simulates)
var prompt := ""
var flash := 0.0
var unpub := 0
var aim := Vector2.ZERO
var _cam := Vector2(100, -11.3)
var _size := 22.5
var _want_size := 22.5
var _look := Vector2.ZERO
var _kick := 0.0
var _t := 0.0
var _near := ""
var _last := Vector2.ZERO
var _hyd := 0.0
var _title_t := 0.0
var world_root: Node3D
var hall: Hall
var scenery: Scenery; var salvage: Salvage; var nav: Nav; var seeds: Seeds; var calls: Calls; var story: Story; var trench: Trench
var _pick_t := 0.0
var dev: DevMode
var quiet := false            # playtests: no live calls or rank choices unless they are what is tested
var act := Callable()          # what the interact key does right now

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	view = PixelView.new(); add_child(view)
	world_root = Node3D.new(); world_root.process_mode = PROCESS_MODE_PAUSABLE; view.vp.add_child(world_root)
	stream = WorldStream.new(); world_root.add_child(stream); mood = WaterMood.new(); world_root.add_child(mood)
	eco = Ecosystem.new(); eco.stream = stream; world_root.add_child(eco); Fx.new().attach(world_root)
	salvage = Salvage.new(); salvage.main = self; world_root.add_child(salvage); scenery = Scenery.new(); scenery.main = self; scenery.stream = stream; world_root.add_child(scenery); scenery.build()
	chart = Chart.new(); add_child(chart); sonar = Sonar.new(); sonar.main = self; add_child(sonar); cam_tool = PhotoCamera.new(); cam_tool.main = self; add_child(cam_tool)
	seeds = Seeds.new(); seeds.main = self; world_root.add_child(seeds); calls = Calls.new(); calls.main = self; world_root.add_child(calls); story = Story.new(); story.main = self; world_root.add_child(story); trench = Trench.new(); eco.trench = trench; trench.main = self; world_root.add_child(trench); nav = Nav.new(); nav.main = self; add_child(nav); Game.landmarks = stream.index.landmarks; _build_harbour()
	hall = Hall.new(); hall.main = self; add_child(hall)
	var ui := CanvasLayer.new(); ui.layer = 5; add_child(ui); hud = Hud.new(); hud.main = self; ui.add_child(hud); screens = Screens.new(); screens.main = self; ui.add_child(screens)
	cam_tool.taken.connect(_on_photo); Game.thump.connect(func(k): _kick = maxf(_kick, k)); Settings.applied.connect(_apply_settings); _apply_settings()
	dev = DevMode.new(); dev.main = self; add_child(dev)
	_load_world(); _place_sub(Vector2(99.5, -11.0)); to_title()

func _apply_settings() -> void:
	if view.want_h != int(Settings.v.px): view.set_internal_height(int(Settings.v.px))
	mood.sun.shadow_enabled = Settings.v.shadows

func _load_world() -> void:
	for a in eco.active: a.queue_free()
	eco.active.clear(); eco.sites.clear(); eco.populate(int(Game.p.seed)); chart.mask = PackedByteArray(); chart.setup(stream); salvage.populate(); scenery.reset(); seeds.populate(int(Game.p.seed)); calls.clear()
	if not eco.shed.is_connected(salvage.spawn): eco.shed.connect(salvage.spawn); eco.charted.connect(func(at, r): for i in 40: chart.see(at + Vector2.from_angle(i * 2.4) * r * sqrt(i / 40.0), 16.0))

func _place_sub(at: Vector2) -> void:
	if sub: sub.queue_free()
	sub = Submarine.new(); sub.setup(Game.p.sub, Game.sub_def()); sub.battery = sub.def.battery; sub.position = Vector3(at.x, at.y, 0); world_root.add_child(sub); eco.sub = sub; _last = at
	sub.bumped.connect(func(a): _kick = maxf(_kick, .25 + a * .03); Sfx.play("thud", clampf(.35 + a * .05, 0, 1)); if a > 0: hud.hit())
	sub.dashed.connect(func(d): _kick = maxf(_kick, .22); Sfx.play("boost", .6, 1.35); Fx.keep._burst(sub.planar() - d * sub.rig.length * .4, 26, .8, Color(.8, .97, 1, .9), Vector2(.25, .7), 5.0, 0))
	sub.died.connect(_on_death); sub.dashed.connect(trench.dashed)

func refit() -> void:
	var at := sub.planar(); _place_sub(at); sub.docked = true

func apply_perks() -> void:
	var d := Game.sub_def(); var add: float = maxf(d.battery - float(sub.def.battery), 0); sub.def = d; sub.battery += add; salvage.bags = maxi(salvage.bags, 0)

## A beat of stillness when something breaks.
var _still := 0
func freeze(ms: int, k := .06) -> void: if not quiet: Engine.time_scale = k; _still = Time.get_ticks_msec() + ms

func _build_harbour() -> void:
	var s: Node3D = (load("res://models/harbour.glb") as PackedScene).instantiate(); s.position = Vector3(HARBOUR.x, HARBOUR.y, 0); world_root.add_child(s)
	for c in s.find_children("*", "MeshInstance3D", true, false): c.material_override = Submarine.rig_mat({"grain": .25}); c.extra_cull_margin = 10
	for q in [[-6.0, 2.0], [0.0, 2.9], [6.0, 2.0], [9.4, 3.0]]:
		var h := Submarine.halo(Color(1, .74, .36), 3.4); h.position = Vector3(q[0], q[1] + .1, -1.6); s.add_child(h)
		var o := OmniLight3D.new(); o.position = Vector3(q[0], q[1], .5); o.omni_range = 7; o.light_color = Color("ffc978"); o.light_energy = 1.6; s.add_child(o)

# ------------------------------------------------------------ flow
func to_title() -> void: trench.finish(false); dev.leave(); playing = false; get_tree().paused = false; sub.control = false; screens.open("title"); _title_t = 0

func begin() -> void: _load_world(); mood.hour = Game.p.hour; dock(true)

func dock(first := false) -> void:
	if first: _place_sub(HARBOUR)
	calls.clear(); calls.wait = 4.0; seeds.chain = 0; playing = false; cam_tool.on = false; sub.docked = true; sub.control = false; sub.silent = false; sub.hull = 100.0
	salvage.drop()
	if Game.p.hold.size():
		var got: Array = Game.p.hold.duplicate(); Game.p.hold.clear(); Game.land(got); Game.toast.emit("%d item%s landed at the warehouse" % [got.size(), "" if got.size() == 1 else "s"], "good"); screens._tab = "Market"
	if Game.p.livewell.size(): var k: int = Game.p.livewell.size(); Game.p.nursery.append_array(Game.p.livewell); Game.p.livewell.clear(); Game.toast.emit("%d specimen%s moved to the aquarium nursery" % [k, "" if k == 1 else "s"], "good")
	Game.p.hour = mood.hour; Aquarium.settle(); var till := Aquarium.collect(); if till > 0: Game.toast.emit("Aquarium takings %s" % Style.money(till), "good")
	if Aquarium.maybe_rescue(): Game.toast.emit("An injured turtle has come to the aquarium. Your notes will see it right", "good")
	var paid := _payday(first); chart.pack(); Game.p.hour = mood.hour; Game.save(); story.quiet(); for q in story.settle(): Game.toast.emit("%s  %s" % [q[0], Style.money(q[1])], "good")
	story.after = "report" if paid else "harbour"; Game.save(); screens.open("scene" if not quiet and story.pending() else story.after); Sfx.play("creak", .4)

## Home: the haul is banked, and pictures, cargo and finished contracts are settled in one go.
var report := {}
func _payday(first: bool) -> bool:
	var m: float = Game.p.mult; var raw: int = Game.p.haul; var before: int = Game.p.money; var got := Game.bank()
	if first or quiet: return false
	var l: Array = []
	if raw: l.append(["Haul  %d x %.1f" % [raw, m], got])
	var n := Game.unpublished().size(); if n: l.append(["%d photograph%s" % [n, "" if n == 1 else "s"], Game.publish_all()])
	n = Game.p.landed.size(); if n: l.append(["%d item%s sold" % [n, "" if n == 1 else "s"], Game.sell()])
	n = Game.p.active.filter(func(c): return Game.is_ready(c)).size(); if n: l.append(["%d contract%s" % [n, "" if n == 1 else "s"], Game.turn_in()])
	l.append_array(story.settle())
	var fresh: Array = []; while Game.p.active.size() < 3 and Game.available().size(): var c: String = Game.available()[0]; Game.accept(c); fresh.append(Data.contracts[c].title)       # never short of something to do
	var t: int = Game.p.money - before; report = {"fresh": fresh, "lines": l, "total": t, "best": t > int(Game.p.best) and int(Game.p.best) > 0, "shown": false, "lost": _lost}; _lost = 0; Game.p.best = maxi(int(Game.p.best), t); return true
var _lost := 0

func cast_off() -> void:
	screens.close(); salvage.bags = int(sub.def.bags); sub.docked = false; sub.control = true; playing = true; Game.p.stats.expeditions += 1; hud.announce("Emerald Reef"); nav.refresh(); nav.plan()
	_near = "harbour"; unpub = Game.unpublished().size()
	if Game.p.stats.expeditions == 1:
		Game.toast.emit("%s%s%s%s to steer, tap %s to dash, hold it to boost" % [Settings.key_name("move_up"), Settings.key_name("move_left"), Settings.key_name("move_down"), Settings.key_name("move_right"), Settings.key_name("boost")], "info"); Game.toast.emit("%s raises the camera, %s sends a sonar pulse" % [Settings.key_name("camera"), Settings.key_name("sonar")], "info"); Game.toast.emit("What you gather is yours once you are home. Stay out longer and it multiplies", "good")

func enter_hall() -> void: screens.close(); view.visible = false; view.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; hall.enter(); Sfx.play("creak", .3, 1.4)
func leave_hall() -> void: hall.leave(); view.visible = true; view.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; Game.p.hour = mood.hour; Game.save(); screens._tab = "Aquarium"; screens.open("harbour")

func pause_with(n: String) -> void: get_tree().paused = true; screens.open(n)
func resume() -> void:
	get_tree().paused = false
	if not playing and sub.docked: screens.open("harbour")
	else: screens.close()
func quit_to_title() -> void: get_tree().paused = false; chart.pack(); Game.p.hour = mood.hour; Game.save(); _place_sub(Vector2(99.5, -11.0)); to_title()
func tow_home() -> void: get_tree().paused = false; screens.close(); _recover("Towed home", .0)
func _on_death(cause: String) -> void:
	if trench.on: trench.fall.call_deferred(); return
	_recover.call_deferred({"pressure": "Pressure hull lost. The rescue float brought you up", "oxygen": "Air exhausted. The rescue float brought you up", "heat": "Hull seams softened. The rescue float brought you up"}.get(cause, "Hull breached. The rescue float brought you up"), .20)

## Failure costs money, never knowledge: photographs and the journal always survive.
func _recover(msg: String, k: float) -> void:
	var lost: int = Game.p.hold.size() if k > .15 else 0
	Game.p.livewell.clear(); calls.heat_t = 0; _lost = Game.haul_worth() if k > .15 else Game.haul_worth() - int(Game.haul_worth() * .5); if k > .15: Game.p.haul = 0
	else: Game.p.haul = int(Game.p.haul * .5)
	if lost: Game.p.hold.clear(); Game.toast.emit("%d item%s went back to the sea. You know where" % [lost, "" if lost == 1 else "s"], "warn")
	var fee := int(Game.p.money * k); Game.p.money -= fee; mood.hour = fmod(mood.hour + 3.0, 24.0); _place_sub(HARBOUR); _cam = HARBOUR; dock(); Game.toast.emit(msg + (". Recovery fee %s" % Style.money(fee) if fee else ""), "warn")

func _on_photo(shot: Dictionary, img: Image, news: Dictionary) -> void:
	hud.show_shot(shot, img); unpub += 1; Game.gain(25 if news.first else 5); if news.first: Game.heat(.25)
	calls.photographed(shot)
	if shot.variant > 0 and news.variant or news.first and Data.species[shot.species].rarity in ["epic", "legendary"]: Sfx.play("rare", .9)
	elif news.first: Sfx.play("discover", .8)

# ------------------------------------------------------------ frame
func _unhandled_input(e: InputEvent) -> void:
	if hall.on:
		if e.is_action_pressed("pause") or screens.current == "tank" and e.is_action_pressed("interact"):
			if screens.current != "": screens.close()
			else: leave_hall()
		elif e.is_action_pressed("interact") and screens.current == "": hall.interact()
		return
	if e.is_action_pressed("pause"):
		if screens.current in ["pause", "journal", "map", "hold", "rank", "dev", "atlas"]: resume()
		elif playing and cam_tool.on: cam_tool.toggle(false)
		elif playing and screens.current == "": pause_with("pause")
		return
	if trench.on:
		if screens.current == "" and e.is_action_pressed("sonar"): sonar.ping()
		return
	if screens.current == "hold" and e.is_action_pressed("inventory"): resume(); return
	if screens.current in ["journal", "map"] and (e.is_action_pressed("journal") or e.is_action_pressed("map")): resume(); return
	if screens.current == "harbour":
		if e.is_action_pressed("journal") or e.is_action_pressed("map"): screens.open("journal" if e.is_action_pressed("journal") else "map")
		elif e.is_action_pressed("rotate_left") or e.is_action_pressed("rotate_right"): screens.turn_tab(-1 if e.is_action_pressed("rotate_left") else 1)
	if not playing or screens.current != "": return
	if e.is_action_pressed("journal"): pause_with("journal")
	elif e.is_action_pressed("map"): pause_with("map")
	elif e.is_action_pressed("course"): nav.cycle(); Sfx.play("ui", .6)
	elif e.is_action_pressed("camera"): cam_tool.toggle(not cam_tool.on)
	elif e.is_action_pressed("lights"): sub.lights = not sub.lights; Sfx.play("ui", .5, .8)
	elif e.is_action_pressed("silent"): sub.silent = not sub.silent; Sfx.play("ui", .5, .6)
	elif e.is_action_pressed("sonar"): sonar.ping()
	elif cam_tool.on and e.is_action_pressed("primary"): cam_tool.shoot()
	elif e.is_action_pressed("equipment"): salvage.cycle()
	elif e.is_action_pressed("inventory"): pause_with("hold")
	elif e.is_action_pressed("primary") and not calls.hostile(sub.planar()): salvage.primary()
	elif e.is_action_pressed("secondary") and salvage.towing: salvage.drop()
	elif e.is_action_pressed("interact") and act.is_valid(): act.call()

func _physics_process(dt: float) -> void:
	if get_tree().paused or hall.on: return
	eco.hour = mood.hour; eco.night = mood.night; sub.current = eco.current_at(sub.planar()) if not sub.docked else Vector2.ZERO; eco.update_sites(_cam); eco.step(dt)
	eco.torch = salvage.burning
	_silt(dt); if trench.on: trench.step(dt); return
	if playing: trench.sea(dt)
	if playing and not sub.docked: salvage.step(dt); scenery.step(dt); seeds.step(dt); story.step(dt)
	if not quiet: calls.step(dt)
	if sub.docked: sub.linear_velocity = Vector3((HARBOUR.x - sub.position.x) * 1.5, (HARBOUR.y + sin(_t) * .08 - sub.position.y) * 1.5, 0); sub.face_dir = 1

## Close over the ground, the boat raises the bottom.
var _silt_t := 0.0
func _silt(dt: float) -> void:
	_silt_t -= dt; if _silt_t > 0 or not playing or sub.docked: return
	var v := sub.velocity(); if v.length() < 6.0: return
	var p := sub.planar(); var d := stream.march(p, Vector2(0, -1), 4.6); if d >= 4.5: return
	_silt_t = .11; var at := p + Vector2(-signf(v.x) * .8, .3 - d); Game.puff.emit(at, clampf((v.length() - 4.0) * .025, .1, .5) * (1.3 - d * .2)); Fx.keep._burst(at, 3, .9, Color(.72, .80, .70, .55), Vector2(.10, .28), clampf(v.length() * .2, 1.0, 4.0), 0)

func _process(dt: float) -> void:
	if Engine.time_scale < 1.0 and Time.get_ticks_msec() > _still: Engine.time_scale = 1.0
	dt = minf(dt, .1); var paused := get_tree().paused
	if not paused: _t += dt; RenderingServer.global_shader_parameter_set("g_time", _t)
	if hall.on: mood.hour = fmod(mood.hour + dt / 50.0, 24.0); hall.step(dt); Sfx.scene("harbour"); return
	flash = move_toward(flash, 0, dt * 3.5); var pos := Submarine.to2(sub.get_global_transform_interpolated().origin) if sub.is_inside_tree() else sub.planar()
	if not paused:
		if Settings.using_pad and Input.get_connected_joypads().size(): var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), -Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); aim = pos + (j * 12.0 if j.length() > .2 else Vector2(sub.face_dir * 8.0, 0))
		else: aim = view.screen_to_world(get_viewport().get_mouse_position())
		sub.aim = aim if playing else pos + Vector2(sub.face_dir * 8, 1)
		if trench.on: sonar.step(dt); prompt = ""; act = Callable(); _last = pos
		elif playing: _dive(dt, pos)
		if playing or screens.current == "harbour": mood.hour = fmod(mood.hour + dt / 50.0, 24.0)       # one day = 20 minutes
		if playing and mood.hour < Game.p.hour - 12: Game.p.days += 1
		if playing: Game.p.hour = mood.hour
	Soft.flush(Engine.get_physics_interpolation_fraction()); _camera(dt, pos, paused); mood.apply(_cam); scenery.show_near(_cam, view.half()); stream.update_view(_cam, view.half())
	view.grade(flash, cam_tool.ev if cam_tool.on else 0.0); var deep := clampf(-_cam.y / 130.0, 0, 1)
	Sfx.scene("sea" if playing else "harbour", deep)
	if playing: Sfx.bed("motor", (.10 + clampf(sub.throttle.length(), 0, 1) * .32 + (.2 if sub.boosting else 0.0)) * (.35 if sub.silent else 1.0) * (0.0 if sub.battery <= 0 else 1.0), .8 + sub.throttle.length() * .35 + (.35 if sub.boosting else 0.0))

func _dive(dt: float, pos: Vector2) -> void:
	sonar.step(dt); nav.step(dt)
	_pick_t = _pick_t + dt if Game.p.picks > 0 and not quiet and not calls.hostile(pos) and not cam_tool.on else 0.0
	if _pick_t > .9: Sfx.play("rare", .8); pause_with("rank")
	if cam_tool.on: cam_tool.step(dt, aim)
	elif Input.is_action_just_pressed("zoom_in"): _want_size = maxf(_want_size - 2, 16.5)
	elif Input.is_action_just_pressed("zoom_out"): _want_size = minf(_want_size + 2, 32.5)
	chart.see(pos, 13.0); Game.p.stats.distance += pos.distance_to(_last); _last = pos; Game.p.stats.deepest = maxf(Game.p.stats.deepest, sub.depth())
	prompt = "%s  Dock at Lantern Harbour%s" % [Settings.key_name("interact") if not Settings.using_pad else "B", "   bank %s" % Style.money(Game.haul_worth()) if Game.p.haul else ""] if pos.distance_to(HARBOUR) < 7.5 else ""
	act = dock if prompt != "" else Callable()
	if salvage.towing: prompt = salvage.prompt(); act = salvage.bag if salvage.can_bag() else Callable()
	elif prompt == "" and pos.y > -2.6: prompt = "%s  Signal the tender for a lift home" % (Settings.key_name("interact") if not Settings.using_pad else "B"); act = _tender
	_emperor(pos); var big := eco.giant_near(pos); if big and big.can_tug(pos):
		prompt = "Hold %s  %s" % [Settings.key_name("interact") if not Settings.using_pad else "B", big.tug_text()]; act = Callable()
		if Input.is_action_pressed("interact"): big.tug(dt)
	elif big and big.hint != "" and prompt == "": prompt = big.hint
	var here := ""
	for l in stream.index.landmarks: if pos.distance_to(Vector2(l.x, l.y)) < l.r: here = l.id
	if here != "" and here != _near:
		if not here in Game.p.visited and here != "harbour": Sfx.play("discover", .5)
		hud.announce(Game.place_name(here)); Game.visit(here)
	if here != "": _near = here
	_hyd -= dt
	if _hyd <= 0:
		_hyd = 13.0
		for a in eco.active:
			if a.def.kind == "giant" and not a.heard(): continue
			if a.def.kind in ["whale", "emperor", "giant"] and a.mesh.visible: var d: float = a.plan().distance_to(pos); if d < 170: Sfx.play("whale" if randf() < .6 and a.id in ["sperm_whale", "old_whale"] else ("clicks" if a.id in ["sperm_whale", "old_whale"] else {"anvil_crab": "creak", "lantern_jelly": "whale"}.get(a.id, "squid")), (1.0 - d / 175.0) * clampf(1.25 - sub.noise, .25, 1) * .9)
		if sub.depth() > sub.def.max_depth * .9: Sfx.play("creak", .7)

## From open water at the surface the harbour tender brings boat and cargo home.
func _tender() -> void: mood.hour = fmod(mood.hour + 1.0, 24.0); _place_sub(HARBOUR); _cam = HARBOUR; dock(); Game.toast.emit("The Halcyon brought you in" if Game.p.story.done else "The tender brought you in", "info")
func depart(id: String) -> void:
	for l in stream.index.landmarks:
		if l.id == id: cast_off(); if id != "harbour": var o := nav.open_water(Vector2(l.x, l.y)); _place_sub(o); _cam = o; _near = id; nav.plan(); hud.announce(l.name)

## What the giant allows right now, in words.
func _emperor(pos: Vector2) -> void:
	var e := eco.emperor(); mood.murk = 0.0
	if e == null: return
	if e.murk > 0 and e.ink_at.is_finite(): mood.murk = e.murk * smoothstep(34.0, 14.0, pos.distance_to(e.ink_at))
	if e.state == "lair" and e.near() and pos.distance_to(e.plan()) < 27.0: Game.aim("court")
	if e.state == "grip":
		var load: bool = Game.p.hold.size() > 0; prompt = "Held %d%%   Boost, flash the lamps or ping%s" % [int(minf(e.struggle, 1) * 100), "   %s  Let cargo go" % (Settings.key_name("interact") if not Settings.using_pad else "B") if load else ""]
		act = (func(): Game.p.hold.pop_back(); Game.toast.emit("It takes the cargo and lets you go", "info"); e.release()) if load else Callable()
	elif not "tag" in Game.p.emperor.aims and e.in_reach(pos): prompt = "%s  Plant the tracking tag" % (Settings.key_name("interact") if not Settings.using_pad else "B"); act = func(): Game.aim("tag"); e.temper += .25; Sfx.play("claw", .6)
	elif prompt == "" and e.state in ["inspect", "display"] and trench.may_duel("squid"): prompt = "It is weighing you up. Boost or ping, and it will fight"

func _camera(dt: float, pos: Vector2, paused: bool) -> void:
	var want := pos; var size := _want_size
	if screens.current == "title" or not playing and not sub.docked: _title_t += dt; want = Vector2(100 + sin(_title_t * .10) * 1.6, -11.3 + sin(_title_t * .13) * .25); size = 22.5
	elif sub.docked: want = pos + Vector2(6.2, .6); size = 21.0
	elif trench.on: want = trench.cam(pos); size = trench.cam_size(); view.pick_out(.001)
	elif cam_tool.on: want = cam_tool.center; size = cam_tool.size
	else:
		var v := sub.velocity(); var peek := (aim - pos).limit_length(14.0) * Vector2(.22, .16)
		_look = _look.lerp(Vector2(sub.face_dir * 3.6 + clampf(v.x * .42, -8, 8), clampf(v.y * .45, -4, 4)) + peek, clampf(dt * 1.5, 0, 1)); want = pos + _look
		var e := eco.emperor()
		if e and e.veil < .97 and e.state != "flee" and pos.distance_to(e.plan()) < 62.0:
			var low: bool = e.state == "lair"; size = maxf(size, 24.0 if low else 33.5); var h := size * view.aspect() * .5; want = pos + Vector2(clampf((e.pos.x - pos.x) * .54, -h + 9.0, h - 9.0), clampf((e.pos.y - pos.y) * .3, -6, 6)) + _look * .3
		size += clampf((v.length() - 13.0) * .5, 0, 7)       # room to see ahead at speed
		var gi := eco.giant_near(pos)
		if gi and gi.veil < .9: size = maxf(size, gi.view_size); var h := size * view.aspect() * .5; var o := Vector2(gi.pos.x, gi.pos.y) + gi.frame - pos; want = pos + Vector2(clampf(o.x * gi.pin, -h + 9.0, h - 9.0), clampf(o.y * gi.pin, -size * .5 + 6.0, size * .5 - 6.0)) + _look * .25
		view.pick_out(move_toward(view.contour, .001 if (gi and (gi.veil < .9 or gi is PaintedGiant or gi is AnvilCrab)) or (eco.reef and eco.reef.stage.grow(4).has_point(pos)) else 1.0, dt * .7))
		for a in eco.active:       # pull back for giants
			if a.def.kind == "whale" and a.mesh.visible and a.pos.z > -30 and absf(a.pos.x - pos.x) < 45: size = maxf(size, 33.0); want.y += (view.warp(a.pos).y - pos.y) * .3
	if pos.y < stream.floor_y(pos.x) and not trench.on: var down := stream.march(pos, Vector2.DOWN * -1.0, 40.0); if down < 40.0: want.y = maxf(want.y, minf(pos.y - down - 4.0 + size * .5, pos.y + size * .5 - 5.0))      # a cavern floor is worth a strip of the picture, not half of it
	if not paused: _size = lerpf(_size, size, 1.0 - exp(-dt * (4.0 if cam_tool.on else 1.3))); if absf(_size - size) < .12: _size = move_toward(_size, size, dt * .3)
	if not paused: _cam = _cam.lerp(want, 1.0 - exp(-dt * (9.0 if cam_tool.on else 6.0 if trench.on else 3.4)))
	var half := Vector2(_size * view.aspect(), _size) * .5; _cam.y = minf(_cam.y, .7 - half.y)
	var b := stream.bounds; _cam.x = clampf(_cam.x, b.position.x + half.x, b.end.x - half.x); var fl := stream.floor_y(_cam.x); var low := fl + half.y - 5.0
	if pos.y < fl: low = maxf(pos.y + lerpf(half.y - 5.0, -half.y, smoothstep(0, 14, fl - pos.y)), b.position.y + half.y)       # the deep places lie under the sea bed: go down with the boat
	if not trench.on: _cam.y = maxf(_cam.y, minf(low, .7 - half.y))
	_kick = move_toward(_kick, 0, dt * 1.6); var sh: float = _kick * float(Settings.v.shake) * .5
	var follow := (playing or trench.on) and not cam_tool.on; view.place(_cam + Vector2(sin(_t * 71.0), cos(_t * 57.0)) * sh, _size, sub if follow else null, pos, dt)
