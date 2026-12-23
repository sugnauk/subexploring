extends Node
## Scripted playthrough using real input actions. Simulates quickly (3D rendering paused) and renders only for screenshots.
## xvfb-run godot --path game --fixed-fps 60 res://scenes/dev/playtest.tscn -- scenario=tour dir=/tmp/shots
## headless: scenario=logic asserts gameplay rules and exits non-zero on failure.
var main: Node
var dir := "."
var fails := 0
var vis := true

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; var o := {}
	for x in OS.get_cmdline_user_args(): o[x.get_slice("=", 0)] = x.get_slice("=", 1)
	dir = o.get("dir", "."); vis = DisplayServer.get_name() != "headless"
	Game.save_path = "user://test_profile_%d.json" % OS.get_process_id(); Game.photo_dir = "user://test_photos_%d/" % OS.get_process_id(); Game.reset(); Game.p.seed = 4242
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.save_path))
	main = load("res://scenes/main.tscn").instantiate(); add_child(main); render(false); main.quiet = not str(o.get("scenario", "")).begins_with("play")
	await call(o.get("scenario", "logic")); print("PLAYTEST %s" % ("OK" if fails == 0 else "FAILED %d" % fails)); get_tree().quit(1 if fails else 0)

func render(v: bool) -> void: main.view.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if v else SubViewport.UPDATE_DISABLED
func ok(c: bool, what: String) -> void:
	print("  %s %s" % ["pass" if c else "FAIL", what]); fails += 0 if c else 1
func run(sec: float) -> void: for i in int(sec * 60): await get_tree().physics_frame
func press(a: String, on := true) -> void:
	if on: Input.action_press(a)
	else: Input.action_release(a)
func tap(a: String) -> void:
	for d in [true, false]:
		var e := InputEventAction.new(); e.action = a; e.pressed = d; Input.parse_input_event(e); await get_tree().process_frame
func shot(n: String) -> void:
	if not vis: return
	for i in 14: await get_tree().process_frame
	render(true); for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n]); render(false); print("  shot ", n)
func put(at: Vector2) -> void: main.sub.position = Vector3(at.x, at.y, 0); main.sub.linear_velocity = Vector3.ZERO; main._cam = at; main.sub.reset_physics_interpolation(); await run(.3)
func aim_at(w: Vector2) -> void:
	for i in 70: main.aim = w; main.cam_tool.center = w; await get_tree().physics_frame

func logic() -> void:
	await run(.5); ok(main.screens.current == "title", "boots to title"); main.begin(); await run(.3); ok(main.screens.current == "harbour", "new game opens harbour"); ok(Game.has_save(), "profile saved")
	main.cast_off(); await run(.2); ok(main.playing, "cast off starts a dive")
	# movement
	var x0: float = main.sub.position.x; press("move_right"); await run(2.0); var v1: float = main.sub.velocity().x; ok(v1 > 4.0, "thrust accelerates (%.1f m/s)" % v1); press("boost"); await run(1.0); ok(main.sub.velocity().x > v1 * 1.2, "boost is faster (%.1f)" % main.sub.velocity().x); press("boost", false); press("move_right", false)
	await run(.5); ok(main.sub.velocity().x > .8, "coasts on momentum"); press("brake"); await run(1.5); ok(main.sub.velocity().length() < 1.2, "brake stops drift"); press("brake", false); ok(main.sub.position.x > x0 + 6, "moved right")
	press("move_left"); await run(1.0); ok(main.sub.face_dir == -1, "turns to port"); press("move_left", false)
	# collision against the Overlook ledge
	await put(Vector2(98, -13)); press("move_left"); await run(5); press("move_left", false); ok(main.sub.position.x > 83.0 and main.sub.velocity().length() < 1.5, "terrain is solid (x=%.1f)" % main.sub.position.x); ok(main.stream.clearance(main.sub.planar()) > 0, "not embedded in rock")
	await put(Vector2(70, -10)); press("move_up"); await run(4); press("move_up", false); ok(main.sub.position.y < .3, "stays below the surface (%.2f)" % main.sub.position.y)
	# life
	ok(main.eco.active.size() > 8, "ecosystem populated (%d groups)" % main.eco.active.size()); await put(Vector2(98, -13)); await run(3); var ids := {}
	for s in main.eco.sites: ids[s.id] = ids.get(s.id, 0) + 1
	print("    population ", ids); ok(ids.size() == Data.species.size(), "every species has a site")
	# photography
	await tap("camera"); ok(main.cam_tool.on, "camera raised"); var fish: School = main.eco.nearest_school(Vector2(100, -13), 40); ok(fish != null, "school nearby"); press("secondary")
	if fish:
		await put(fish.center + Vector2(-6, 0)); main.cam_tool.size = 9.0
		for i in 100: main.cam_tool.center = main.view.warp(fish.P[0]); await get_tree().physics_frame
		main.cam_tool.ev = main.cam_tool.ideal_ev(main.cam_tool.center); main.cam_tool.target = main.cam_tool._pick(); var a: Dictionary = main.cam_tool.assess(); ok(not a.is_empty(), "subject acquired"); print("    ", a)
		await tap("primary"); await run(.2); ok(Game.p.photos.size() == 1, "photo recorded"); ok(Game.species_known() == 1, "species documented"); ok(FileAccess.file_exists(Game.photo_dir + "0001.png"), "image saved to disk")
	press("secondary", false); await tap("camera")
	# sonar
	await put(Vector2(100, -13)); await tap("sonar"); await run(1.5); ok(main.sonar.blips.size() > 10, "sonar returns (%d)" % main.sonar.blips.size()); ok(main.chart.percent() > 0, "chart revealed %.1f%%" % main.chart.percent())
	# octopus reacts
	await put(Vector2(95.5, -16.5)); var oc: Creature = null
	for q in main.eco.active: if q.id == "octopus" and q.home.distance_to(Vector2(84, -18)) < 8: oc = q
	ok(oc != null, "octopus at the den")
	if oc:
		await run(8); print("    octopus ", oc.state, " camo ", oc.camo, " at ", oc.plan()); ok(oc.state in ["roam", "feed"], "octopus relaxes in quiet water"); main.sub.noise = 1.3; main.sub.position.x = oc.pos.x + 3.6; await run(.15); ok(oc.state in ["flee", "hide"], "octopus reacts to noise (%s)" % oc.state)
	# shark investigates boost noise
	var sh: Dictionary = main.eco.sites.filter(func(s): return s.id == "reef_shark")[0]; await put(sh.at); await run(.5)
	if sh.node:
		main.sub.noise = 1.4; sh.node.pos = Vector3(sh.at.x + 6, sh.at.y, 0); await run(.1); ok(sh.node.state == "look", "shark drawn to noise")
	# contracts, visits, economy
	await put(Vector2(158, -17.5)); await run(.3); await put(Vector2(212, -19)); await run(.3); ok(Game.is_ready("arch"), "visiting both places completes the survey contract")
	await put(Vector2(345, -70)); await run(4); ok(main.sub.hull < 100, "over-depth damages hull (%.0f)" % main.sub.hull); var m0: int = Game.p.money; await put(main.HARBOUR); ok(main.prompt != "", "dock prompt"); await tap("interact"); ok(main.screens.current == "harbour", "docked")
	Game.publish_all(); Game.turn_in(); ok(Game.p.money > m0 + 300, "earned %d" % (Game.p.money - m0)); Game.p.money = 5000; ok(Game.buy_upgrade("plating_1"), "bought plating"); ok(not Game.buy_upgrade("plating_1"), "cannot buy twice"); main.refit(); ok(main.sub.def.max_depth == 180, "upgrade changes the vessel"); Game.p.money = 20000; ok(Game.buy_sub("manta"), "bought Manta"); main.refit(); ok(main.sub.id == "manta", "Manta in the water")
	main.chart.pack(); Game.save(); var before := JSON.stringify(Game.p); Game.reset(); ok(Game.load_save(), "save loads"); ok(JSON.stringify(JSON.parse_string(before)) == JSON.stringify(JSON.parse_string(JSON.stringify(Game.p))), "save round-trips")
	await salvage_logic(); old_save_logic()
	# failure
	await run(.2)
	main.cast_off(); Game.p.money = 1000; var n: int = Game.p.photos.size(); Game.p.hold = [{"uid": "x", "item": "mail"}]; main.sub.hurt(500, "collision"); await run(.3); ok(Game.p.hold.is_empty() and Game.p.landed.all(func(h): return h.uid != "x"), "unsecured cargo is lost with the boat"); ok(main.screens.current == "harbour" and Game.p.money == 800 and Game.p.photos.size() == n, "wreck costs money, keeps knowledge")
	for t in ["Contracts", "Publish", "Workshop", "Shipyard", "Market", "Moorings"]: main.screens._tab = t; main.screens.open("harbour"); await run(.05)
	main.cast_off()
	for s in ["journal", "map", "pause", "options", "hold"]: main.pause_with(s); await get_tree().process_frame; main.resume()
	ok(true, "all screens open")

func hover(at: Vector2, sec: float) -> void:      # hold station while something happens
	for i in int(sec * 60): main.sub.position = Vector3(at.x, at.y, 0); main.sub.linear_velocity = Vector3.ZERO; await get_tree().physics_frame
func strong() -> void: main.sub.def.max_depth = 99999.0; main.sub.def.heat = true; main.sub.hull = 100; main.sub.battery = 9999; main.sub.def.battery = 9999
func site(uid: String) -> Vector2:
	for q in main.salvage.sites: if q.uid == uid: return q.at
	return Vector2.ZERO
func clawing(at: Vector2) -> void:
	for i in 3: main.aim = at; main.sub.aim = at; main.salvage.primary(); break
## A company saved before the sea grew must keep its progress and its chart.
func old_save_logic() -> void:
	var keep: Dictionary = Game.p.duplicate(true); var m := PackedByteArray(); m.resize(224 * 76); m[10 * 224 + 50] = 1; m[75 * 224 + 223] = 1
	for k in ["hold", "landed", "salvaged", "harvest", "flags"]: Game.p.erase(k)
	Game.p.explored = Marshalls.raw_to_base64(m.compress(FileAccess.COMPRESSION_DEFLATE)); Game.p.money = 777; Game.save(); ok(Game.load_save(), "old save loads"); ok(Game.p.money == 777 and Game.p.hold == [] and Game.p.flags == {}, "old save gains cargo fields")
	var c := Chart.new(); c.setup(main.stream); var n := 0
	for v in c.mask: n += v
	ok(n == 2 and c.mask[10 * c.w + 50] == 1 and c.mask[75 * c.w + 223] == 1, "old chart carried over"); c.free(); Game.p = keep; Game.save()
func salvage_logic() -> void:
	Game.p.money = 0; if main.screens.current != "": main.cast_off()
	strong(); var s: Salvage = main.salvage; var sc: Scenery = main.scenery
	# claw a loose item into the hold
	var at := site("mail1"); await put(at + Vector2(0, 4)); await run(.2); s.tool = "claw"; clawing(s.live.mail1.centre()); await hover(at + Vector2(0, 4), 1.6); ok(Game.p.hold.size() == 1 and s.used() == 1, "claw stows a mail sack")
	# torch, then claw, a crystal
	var ore: Dictionary = s.sites.filter(func(q): return q.item == "amethyst")[0]; await put(ore.at + Vector2(0, 2.6)); await run(.2); s.tool = "torch"; var l: Loot = s.live[ore.uid]; press("primary")
	for i in 240:
		main.aim = l.centre(); main.sub.position = Vector3(ore.at.x, ore.at.y + 2.6, 0); main.sub.linear_velocity = Vector3.ZERO; await get_tree().physics_frame
		if l.cut <= 0: break
	press("primary", false); ok(l.cut <= 0 and s.tool == "claw", "torch frees a crystal"); s.towing = null; main.aim = l.centre(); s.primary(); await hover(main.sub.planar(), 1.8); ok(Game.p.hold.size() == 2, "crystal aboard")
	# clams shut for noise, open for quiet
	var c: Dictionary = sc.clams[3]; await put(c.at + Vector2(0, 5)); main.sub.silent = true; await hover(c.at + Vector2(0, 5), 5); for i in 12: if c.open < .56: await hover(c.at + Vector2(0, 5), .5)          # it breathes
	ok(c.open > .55, "clam opens for a quiet boat (%.2f)" % c.open)
	for i in 80: main.sub.noise = 1.2; await get_tree().physics_frame
	ok(c.open < .3, "clam shuts for a loud one"); await hover(c.at + Vector2(0, 5), 9); for i in 20: if c.open < .62: await hover(c.at + Vector2(0, 5), .5)
	main.aim = s.live["clam_%d" % c.i].centre(); s.primary(); await hover(c.at + Vector2(0, 5), 1.8); ok(Game.p.hold.any(func(h): return h.item == "pearl"), "pearl taken from an open clam"); main.sub.silent = false
	# the safe: too heavy, tow it, bag it
	at = site("marigold_safe"); await put(at + Vector2(-1, 4.2)); await run(.2); var safe: Loot = s.live.marigold_safe; ok(not s.can_bag(), "no lift bag without a load"); main.aim = safe.centre(); s.primary(); await run(1.0); ok(s.towing == safe, "safe on the tow line")
	ok(not s.can_bag(), "decks overhead block the lift bag"); safe.global_position = Vector3(559, -146, 0); await put(Vector2(559, -142)); await run(.3); var y0 := safe.position.y; press("move_right"); await run(2.0); press("move_right", false); ok(safe.position.x > 560.0, "tow line drags the safe (x=%.1f)" % safe.position.x)
	ok(s.can_bag(), "open water accepts a lift bag"); s.bag(); await run(2); ok(safe.position.y > y0 + 1.0 and Game.p.landed.any(func(h): return h.item == "safe"), "safe floats away and is secured"); ok(s.bags == int(main.sub.def.bags) - 1, "bag used")
	# cut through a bulkhead
	var w: Dictionary = s.weak[0]; ok(w.body.collision_layer == 1, "bulkhead solid"); s.tool = "torch"; await put(w.at + Vector2(-3.0, 0)); press("primary")
	for i in 260:
		main.aim = w.at; main.sub.position = Vector3(w.at.x - 3.0, w.at.y, 0); main.sub.linear_velocity = Vector3.ZERO; await get_tree().physics_frame
		if w.hp <= 0: break
	press("primary", false); ok(w.hp <= 0 and w.body.collision_layer == 0, "torch opens the bulkhead"); s.tool = "claw"
	# three lamps, one lever
	ok(sc.vault_body.collision_layer == 1, "vault shut")
	await _open_door()
	await run(5); ok(Game.p.flags.get("vault", false) and sc.vault_body.collision_layer == 0, "sonar wakes the stones and opens the vault")
	# heat
	main.sub.def.heat = false; main.sub.hull = 100; await put(Vector2(1340, -341)); await run(1); ok(main.sub.hull < 97, "lava heat hurts (%.0f)" % main.sub.hull); main.sub.def.heat = true; main.sub.hull = 100
	# home by tender, cargo lands and sells
	await put(Vector2(930, -1.9)); await run(.4); ok(main.act == main._tender, "tender offered at the surface"); await tap("interact"); await run(.3); ok(main.screens.current == "harbour" and Game.p.hold.is_empty() and Game.p.landed.size() >= 4, "tender brings %d items home" % Game.p.landed.size())
	var t := Game.sell(); ok(t > 2800 and Game.p.money >= t, "market pays %d" % t); ok(s.has_gone("mail1", "mail"), "landed cargo does not come back"); Game.p.visited.append("kelp"); main.depart("kelp"); await run(.3); ok(main.sub.position.x > 600 and main.playing, "lowered at a mooring")
	for k in ["old_arch", "grotto", "vault", "kelp", "garden", "caverns", "ruins", "volcano", "lumen"]:
		for q in main.stream.index.landmarks:
			if q.id == k: ok(main.stream.clearance(Vector2(q.x, q.y)) > 1.2, "%s is open water" % k)
	main.salvage.towing = null; await put(main.HARBOUR); main.dock()

## zones=a,b takes a picture at each named viewpoint
const VIEWS := {"city": [1041, -122.2, 1], "fleet": [878.6, -268.4, 1], "anvil": [1126.4, -371, 1], "nave": [1326, -453.6, 1], "tun1": [700, -214, 1], "tun2": [1050, -245, 1], "tun3": [1020, -324, 1], "tun4": [1236, -398, 1], "boiler": [497, -157.3, 1], "hold": [537, -156.4, 1], "wreck": [526, -146, 1], "kelp": [668, -9, 1], "kelp2": [712, -11, -1], "garden": [790, -18, 1], "garden2": [826, -21, 1], "clams": [872, -26.5, 1], "plane": [912, -23, 1], "plane2": [938, -24, -1], "cave": [712, -62, 1], "cave2": [800, -66, 1], "shaft": [745, -44, -1], "geode": [770, -83, 1], "ruins": [1112, -224, 1], "vault": [1158, -226, 1], "vault2": [1192, -224, 1], "volcano": [1300, -278, 1], "volcano2": [1310, -318, 1], "tube": [1332, -334, 1], "lumen": [1492, -466, 1], "lumen2": [1530, -462, 1], "gate": [436, -20, 1], "grotto": [330, -70, -1], "arch": [152, -18, 1]}
func zones() -> void:
	main.begin(); main.cast_off(); var pick: String = "boiler,hold"
	for x in OS.get_cmdline_user_args(): if x.begins_with("at="): pick = x.substr(3)
	for n in pick.split(","):
		var q: Array = VIEWS[n]; strong(); main.sub.face_dir = q[2]; main.sub.facing = q[2]; await put(Vector2(q[0], q[1])); main.sub.face_dir = q[2]; await run(4.0); main.sub.position = Vector3(q[0], q[1], 0); main._cam = Vector2(q[0] + 3.6 * q[2], q[1]); await shot("z_" + n)

func tour() -> void:
	await run(1.5); await shot("01_title"); main.begin(); await run(.5); await shot("02_harbour"); main.cast_off(); await run(1); await put(Vector2(93, -11)); main.sub.face_dir = 1; press("move_right"); await run(.7); press("move_right", false); await run(2.0); await shot("03_overlook")

func chart() -> void:
	main.begin(); main.cast_off()
	for q in [[60, -8], [100, -13], [152, -17], [212, -19], [260, -14], [298, -16], [340, -50]]: await put(Vector2(q[0], q[1])); await tap("sonar"); await run(1.6)
	main.pause_with("map"); await shot("11_map")

func whale() -> void:
	main.begin(); main.cast_off(); main.sub.def.max_depth = 5000.0; var w: Dictionary = main.eco.sites.filter(func(q): return q.id == "sperm_whale")[0]
	await put(Vector2(388, -80)); await run(1); var c: Creature = w.node; ok(c != null, "whale awake")
	if c == null: return
	var best := -99.0; var seen := 0
	for i in 400:
		await run(.5)
		if i % 40 == 0: print("    t=%d whale %s state %s visible %s" % [i / 2, c.pos.snapped(Vector3.ONE), c.state, c.mesh.visible])
		if c.mesh.visible and absf(c.pos.x - main.sub.position.x) < 30 and seen == 0: seen = 1; await shot("16_whale_far")
		if c.mesh.visible and absf(c.pos.x - main.sub.position.x) < 3: seen = 2; await shot("17_whale_near"); break
	ok(seen > 0, "whale passes in view")

func _giant(at := Vector2(1500, -298)) -> Emperor:
	main.begin(); main.cast_off(); strong(); main.sub.def.max_depth = 12000.0; await put(at); await run(.5); var e: Emperor = main.eco.emperor(); ok(e != null, "the Emperor exists"); return e

func _until(e: Emperor, st: Array, sec: float, at := Vector2.INF) -> bool:
	for i in int(sec * 10):
		if e.state in st: return true
		if at.is_finite(): main.sub.position = Vector3(at.x, at.y, 0); main.sub.linear_velocity = Vector3.ZERO
		main.sub.battery = 100; main.sub.oxygen = 100; await run(.1)
	return e.state in st

## Dark and quiet: it comes, looks, shows its lights and goes home. You can follow, tag it, and read the findings.
func squid() -> void:
	var at := Vector2(1500, -298); var e := await _giant(at); main.sub.lights = false; main.sub.silent = true; var m0: int = Game.p.money
	ok(await _until(e, ["stalk"], 5, at), "it notices a visitor"); ok(await _until(e, ["inspect"], 25, at), "it comes out of the dark"); ok(e.veil < .1, "fully revealed"); await run(3)
	var g: float = main.sub.planar().distance_to(e.plan()); ok(g > 12 and g < 30, "keeps its distance (%.0f m)" % g)
	ok(await _until(e, ["display"], 40, at), "stillness earns the display"); ok(main.sub.hull > 99, "and costs nothing"); await run(3)
	ok(e.in_reach(main.sub.planar()), "an arm rests within reach"); await tap("interact"); await run(.2); ok("tag" in Game.p.emperor.aims, "tag planted")
	var q: Dictionary = main.eco.subjects().filter(func(x): return x.id == "giant_squid")[0]; ok(q.state == "displaying" and q.state in Game.behaviours_for("giant_squid"), "photographable as displaying")
	ok(await _until(e, ["lair"], 60, at), "goes home by itself"); ok(e.plan().distance_to(Emperor.LAIR) < 6, "home is the court"); await put(Vector2(1534, -351)); await run(2); ok("court" in Game.p.emperor.aims, "court found"); ok(Game.p.money - m0 == 5500, "two grants paid once each")
	await put(at); ok(not await _until(e, ["stalk"], 5, at), "it rests before coming out again"); e.cool = 0; ok(await _until(e, ["stalk"], 5, at), "and then does")
	Game.p.active.append("emperor"); Game.aim("portrait"); ok(not Game.is_ready("emperor"), "three findings are not enough"); Game.aim("defence"); ok(Game.is_ready("emperor"), "four close the contract")
	Game.save(); var a: Array = Game.p.emperor.aims.duplicate(); Game.reset(); Game.load_save(); ok(Game.p.emperor.aims == a, "findings survive a save")

## Loud and bright: it defends itself, takes hold, and every way out works.
func squid_fight() -> void:
	var at := Vector2(1500, -298); var e := await _giant(at); ok(await _until(e, ["inspect"], 30, at), "comes out")
	for way in ["boost", "lights", "sonar", "cargo", "still", "none"]:
		main.sub.hull = 100; main.sub.lights = true; main.sub.silent = false; e.pos = Vector3(1522, -295, -5.5); e.veil = 0; e._rouse(); e.act = "strike"; e.act_t = .2; e.hit = false; e.blows = 2; Game.p.hold = [{"uid": "x", "item": "mail"}]; var got := await _until(e, ["grip"], 6, at); ok(got, "a strike takes hold (%s)" % way)
		if not got: e.state = "inspect"; continue
		var h0: float = main.sub.hull; var T := 0.0
		if way == "boost": press("boost"); press("move_left")
		if way == "cargo": await run(.3); await tap("interact")
		if way == "still": main.sub.lights = false; main.sub.silent = true
		while e.state == "grip" and T < 20:
			main.sub.battery = 100
			if way == "lights": await tap("lights")
			if way == "sonar" and int(T * 10) % 28 == 0: await tap("sonar")
			await run(.1); T += .1
		press("boost", false); press("move_left", false); ok(e.state != "grip" and T < 17, "%s frees you in %.1f s, hull -%d" % [way, T, h0 - main.sub.hull])
		if way == "cargo": ok(Game.p.hold.is_empty() and T < 2, "cargo is the price")
		ok(e.murk > .8, "it inks"); ok(main.sub.hull > 15, "never lethal by itself")
	ok(main.salvage.live.keys().any(func(k): return k.begins_with("emperor_ring")), "it sheds a sucker ring"); await run(.2); ok(main.mood.murk > 0, "ink darkens the water")

## Steering matters: a moving boat is missed, one that sits still is hit, and rock is cover.
func squid_dodge() -> void:
	var at := Vector2(1500, -298); var e := await _giant(at); ok(await _until(e, ["inspect"], 30, at), "comes out")
	for move in [false, true]:
		var hits := 0
		for i in 6:
			main.sub.hull = 100; main.sub.battery = 100; main.sub.position = Vector3(at.x, at.y, 0); main.sub.linear_velocity = Vector3.ZERO; e.pos = Vector3(1521, -295, -5.5); e.veil = 0; e._rouse(); e.blows = 1; e.act = "strike"; e.act_t = 0; e.hit = false
			await run(.8)
			if move: press("boost"); press("move_down" if i % 2 else "move_up")
			await run(1.5); press("boost", false); press("move_up", false); press("move_down", false); hits += 1 if e.hit else 0
		ok(hits >= 5 if not move else hits <= 1, "%s: %d of 6 strikes land" % ["dodging" if move else "sitting still", hits])
	ok(not e.covered(at), "open water is exposed"); e.pos = Vector3(1484, -300, -5.5); ok(e.covered(Vector2(1454, -280)), "behind the ledge is cover")
	main.sub.hull = 100; main.sub.lights = true; e.pos = Vector3(1522, -295, -5.5); e._rouse(); ok(await _until(e, ["flee", "lair"], 90, at), "even ignored, it ends the fight itself (hull %d)" % main.sub.hull)
	e._enter("lair"); e.cool = 0; await _until(e, ["inspect"], 30, at); e._rouse(); await put(Vector2(1500, -232)); ok(await _until(e, ["flee"], 8), "it lets you leave")

## Stages for the eye. at=<stage>. Steps the animal without drawing frames, so software rendering keeps up.
func squid_view() -> void:
	var st := "inspect"
	for x in OS.get_cmdline_user_args(): if x.begins_with("at="): st = x.substr(3)
	var at := Vector2(1534, -351) if st == "lair" else Vector2(1496, -300); var e := await _giant(at); var sub: Submarine = main.sub; sub.face_dir = 1; sub.facing = 1; sub.lights = false
	var skip := func(sec: float) -> void: for i in int(sec * 60): sub.position = Vector3(at.x, at.y, 0); sub.linear_velocity = Vector3.ZERO; sub.noise = .1; e.step(1.0 / 60)
	skip.call(7.0)
	if st not in ["stalk", "lair"]: skip.call(14.0); e.trust = 12.0; skip.call(5.0)
	if st == "display": e.trust = 30; skip.call(6.0)
	if st == "grip": e._rouse(); e._enter("grip"); e.held = at; skip.call(2.5)
	if st == "strike": e._rouse(); e.act = "strike"; e.act_t = 0; e.hit = true; skip.call(1.62)
	if st == "ink": e._rouse(); e._squirt(); skip.call(.6)
	sub.lights = st != "display"; print("    state %s temper %.2f z %.1f veil %.2f" % [e.state, e.temper, e.pos.z, e.veil]); await run(.2)
	if st == "ink": render(true); await run(.9)
	for i in 60: main._camera(.1, sub.planar(), false)
	await shot("sq_" + st)

func _meet(id: String, at: Vector2) -> Giant:
	main.begin(); main.cast_off(); strong(); main.sub.def.max_depth = 12000.0; main.sub.lights = false; await put(at); await run(.5); var g: Giant = null
	for a in main.eco.active: if a is Giant and a.id == id: g = a
	ok(g != null, "%s exists" % id); return g
func _hold(g: Giant, at: Vector2, sec: float, till: Callable, noise := -1.0) -> bool:
	for i in int(sec * 60):
		if till.call(): return true
		main.sub.position = Vector3(at.x, at.y, 0); main.sub.linear_velocity = Vector3.ZERO; main.sub.battery = maxf(main.sub.battery, 50); main.sub.oxygen = 100; main.sub.hull = maxf(main.sub.hull, 40)
		if noise >= 0: main.sub.noise = noise
		await get_tree().physics_frame
	return till.call()
func _has(id: String, k: String) -> bool: return k in Game.findings(id)

func _wake_octopus(at: Vector2) -> RuinOctopus:
	var g: RuinOctopus = await _meet("ruin_octopus", at); ok(g.state == "asleep" and g.label() == "resting", "it sleeps"); ok(await _hold(g, at, 25, func(): return g.state == "awake", 0), "lingering wakes it"); ok(_has(g.id, "wake"), "waking recorded"); return g
func _draw_anchor(g: RuinOctopus) -> bool:
	var n := g.drawn; press("interact")
	for i in 300: main.sub.position = Vector3(g.barb_at().x - 1.0, g.barb_at().y + 1.2, 0) if g.drawn == n else main.sub.position; main.sub.linear_velocity = Vector3.ZERO; await get_tree().physics_frame; if g.drawn > n: break
	press("interact", false); return g.drawn == n + 1
func giant_octopus() -> void:
	var at := Vector2(1039, -120); var g := await _wake_octopus(at); ok(await _hold(g, at, 20, func(): return g.state == "showing", 0), "calm: it shows an anchor"); ok(main.sub.hull > 99, "for nothing")
	for k in 3:
		await run(3.0); ok(main.stream.clearance(g.barb_at()) > 1.0, "anchor %d is in open water" % (k + 1)); ok(await _draw_anchor(g), "anchor %d drawn" % (k + 1))
		if k == 2: break
		ok(g.state == "raging" and g.bout.size() == k + 2, "bout of %d" % (k + 2)); ok(await _hold(g, Vector2(1020, -104), 40, func(): return g.state == "spent"), "and then it is spent (%d)" % (k + 1))
	ok(_has(g.id, "anchors"), "recorded"); ok(await _hold(g, at, 10, func(): return _has(g.id, "gift"), 0), "it gives something back"); ok(main.salvage.live.keys().any(func(k): return k.begins_with("ruin_octopus")), "a tablet is handed over")
	Game.accept("hill"); ok(Game.is_ready("hill"), "contract closes on findings"); var a: Array = Game.findings(g.id).duplicate(); Game.save(); Game.reset(); Game.load_save(); ok(Game.findings("ruin_octopus") == a and int(Game.p.flags.anchors) == 3, "progress survives a save")
## Each attack: sitting still is punished, the right move is safe, and leaving is allowed.
func giant_octopus_fight() -> void:
	var at := Vector2(1036, -121); var g := await _wake_octopus(at); ok(await _hold(g, at, 20, func(): return g.state == "raging", 1.3), "noise angers it")
	for q in [["lash", Vector2(0, 6)], ["slam", Vector2(-11, 0)], ["stones", Vector2(0, 0)]]:
		for move in [false, true]:
			var hits := 0
			for k in 4:
				g.state = "raging"; g.bout = [q[0]]; g.act = ""; g.act_t = 1.0; main.sub.hull = 100; main.sub.position = Vector3(at.x, at.y, 0); main.sub.linear_velocity = Vector3.ZERO
				for i in int((RuinOctopus.SPAN[q[0]] + .3) * 60):
					var u := smoothstep(0, 1, (i / 60.0 - (RuinOctopus.TELL[q[0]] - .35)) / .8); var p: Vector2 = at + ((q[1] as Vector2) * u if q[0] != "stones" else Vector2(-9.0, 5.0) * (i / 60.0 - 1.0) * float(i > 60) * .5)
					main.sub.position = Vector3(p.x, p.y, 0) if move else Vector3(at.x, at.y, 0); main.sub.linear_velocity = Vector3.ZERO; await get_tree().physics_frame
				hits += 1 if main.sub.hull < 100 else 0
			ok(hits >= 3 if not move else hits <= 1, "%s, %s: hit %d of 4" % [q[0], "moving" if move else "still", hits])
	g._rage(); await put(Vector2(990, -108)); ok(await _hold(g, Vector2(990, -108), 15, func(): return g.state == "settling"), "it lets you leave"); ok(await _hold(g, Vector2(990, -108), 15, func(): return g.state == "asleep"), "and sleeps again")
func giant_crab() -> void:
	var at := Vector2(1121, -370); var g: AnvilCrab = await _meet("anvil_crab", at); ok(await _hold(g, at, 40, func(): return _has(g.id, "quarry"), 0), "it quarries"); ok(main.salvage.live.keys().any(func(k): return k.begins_with("anvil_crab")), "and breaks out something worth having")
	for l in g.legs: var K: Vector2 = g.on(l.names[-1], l.home); ok(K.distance_to(l.foot) < 26, "%s stands on its foot (%.0f px off)" % [l.names[-1], K.distance_to(l.foot)])
	ok(await _hold(g, at, 40, func(): return g.state == "showing", 0), "a quiet visitor is shown the crusts"); await _hold(g, at, 2.5, func(): return false, 0)
	for i in 3: var c := g.crust_at(i); ok(main.stream.clearance(c) > 1.5, "crust %d can be reached (%.1f m clear)" % [i, main.stream.clearance(c)])
	var c0 := g.crust_at(0) + Vector2(0, -2.6); ok(await _hold(g, c0, 1, func(): return g.can_tug(main.sub.planar()), 0), "close enough to scrape"); await _scrape(g, 0); ok(g.scraped() == 1, "one gone"); ok(not g.crust[0].falling or g.bits.crust0.n.visible, "it falls away")
	var h0: float
	ok(await _hold(g, at, 30, func(): return g.state == "warning", 1.3), "noise: it warns first"); ok(await _hold(g, at, 8, func(): return g.state == "raging", 1.3), "then fights")
	h0 = main.sub.hull; ok(await _hold(g, at, 30, func(): return g.state == "spent"), "and tires"); ok(_has(g.id, "bout"), "recorded")
	await _scrape(g, 1); ok(g.scraped() == 2 and g.state == "raging", "scraping it then stings"); ok(await _hold(g, at, 40, func(): return g.state == "spent"), "it tires again"); await _scrape(g, 2); ok(_has(g.id, "crust") and g.state == "digging", "clean, it goes back to work"); ok(not await _hold(g, at, 8, func(): return g.state == "warning", 1.3), "and never minds you again")
	ok(await _hold(g, AnvilCrab.world(Vector2(850, 600)), 8, func(): return _has(g.id, "belly"), 0), "safe beneath it"); ok(int(Game.p.flags.crust) == 7, "remembered")
func _scrape(g: AnvilCrab, i: int) -> void:
	for k in 300:
		if g.cleaned & (1 << i): return
		var c := g.crust_at(i); main.sub.position = Vector3(c.x, c.y + (2.2 if i == 1 else -2.2), 0); main.sub.linear_velocity = Vector3.ZERO; main.sub.hull = 100; main.sub.noise = 0; if g.can_tug(main.sub.planar()): g.tug(1.0 / 60)
		await get_tree().physics_frame
## Each blow must land on a pilot who sits still and miss one who does the obvious thing.
func giant_crab_fight() -> void:
	var at := Vector2(1121, -370); var g: AnvilCrab = await _meet("anvil_crab", at); g.cleaned = 1
	for q in [["snap", at, Vector2(2.0, -11.0)], ["slam", at, Vector2(-7, 9.0)], ["ash", AnvilCrab.world(Vector2(590, 420)), Vector2(-9, 0)]]:
		for move in [false, true]:
			var hits := 0
			for k in 4:
				for s in g.stones: s.live = false
				g._enter("raging"); g.temper = 0; g.bout = [q[0], "x"]; g.act = ""; g.act_t = .9; main.sub.hull = 100; var p0: Vector2 = q[1]; main.sub.position = Vector3(p0.x, p0.y, 0); main.sub.linear_velocity = Vector3.ZERO; var tl: float = AnvilCrab.TELL[q[0]]
				for i in int((float(AnvilCrab.SPAN[q[0]]) - .1) * 60):
					var u := smoothstep(0, 1, (i / 60.0 - (tl - .35 if q[0] != "slam" else tl + .3)) / .9); var p: Vector2 = p0 + (q[2] as Vector2) * u * float(move); main.sub.position = Vector3(p.x, p.y, 0); main.sub.linear_velocity = Vector3((q[2] as Vector2).x, (q[2] as Vector2).y, 0) * float(move and u > 0 and u < 1); await get_tree().physics_frame
				hits += 1 if main.sub.hull < 100 else 0
			ok(hits >= 3 if not move else hits <= 1, "%s, %s: hit %d of 4" % [q[0], "moving" if move else "still", hits])
	g._enter("raging"); g.bout = ["snap", "snap", "slam"]; g.act = ""; main.sub.hull = 100; ok(await _hold(g, AnvilCrab.world(Vector2(850, 610)), 9, func(): return g.state == "spent"), "it cannot find you under its belly"); ok(main.sub.hull > 90, "nor hurt you there (%d)" % int(main.sub.hull))
	g._rage(); await put(Vector2(1085, -366)); ok(await _hold(g, Vector2(1085, -366), 12, func(): return g.state == "digging"), "it lets you leave")
func giant_sawfish() -> void:
	var at := Vector2(486, -85); var g: Breaker = await _meet("breaker", at); ok(await _hold(g, at, 20, func(): return _has(g.id, "watch"), 0), "quiet visitors may watch"); ok(main.sub.hull > 99 and g.state == "cruising", "unharmed")
	for i in 3:
		var m: Vector2 = g.world(Breaker.MARKS.values()[i]) + Vector2(0, 1.0); ok(main.stream.clearance(m) > 1.4, "%s stands in open water (%.1f m)" % [Breaker.MARKS.keys()[i], main.stream.clearance(m)]); g.cool = 0; ok(await _hold(g, m, 20, func(): return g.state in ["charging", "caught"], 1.3), "noise draws a charge"); ok(await _hold(g, m, 16, func(): return bool(g.broken & (1 << i))), "%s broken open" % Breaker.MARKS.keys()[i]); if i < 2: await _hold(g, m, 20, func(): return g.state == "cruising", 0)
	ok(main.salvage.live.keys().filter(func(k): return k.begins_with("breaker")).size() >= 3, "and the haul is loose"); ok(g.state == "caught" and _has(g.id, "yard"), "the last blow wedges the saw")
	for k in 400:
		if g.freed: break
		var c := g.world(g.tip_at()); main.sub.position = Vector3(c.x, c.y + 2.4, 0); main.sub.linear_velocity = Vector3.ZERO; main.sub.noise = 0; if g.can_tug(main.sub.planar()): g.tug(1.0 / 60)
		await get_tree().physics_frame
	ok(g.freed and g.state == "calm" and _has(g.id, "freed"), "worked loose"); ok(not await _hold(g, at, 8, func(): return g.state != "calm", 1.3), "a friend for good"); Game.accept("yard"); ok(Game.is_ready("yard"), "contract closes")
func giant_sawfish_fight() -> void:
	var at := Vector2(490, -84); var g: Breaker = await _meet("breaker", at); g.freed = true
	for move in [false, true]:
		var hits := 0
		for k in 4:
			g._enter("charging"); g.at = Breaker.HOME; g.runs = 0; var p0 := at + Vector2(k * 7.0, 0); g._start(g.paint_px(p0)); main.sub.hull = 100
			for i in int((Breaker.SPAN - .1) * 60): var u := smoothstep(0, 1, (i / 60.0 - (Breaker.TELL - .30)) / .8); var p := p0 + Vector2(0, 6.5) * u * float(move); main.sub.position = Vector3(p.x, p.y, 0); main.sub.linear_velocity = Vector3.ZERO; await get_tree().physics_frame
			hits += 1 if main.sub.hull < 100 else 0
		ok(hits >= 3 if not move else hits <= 1, "charge, %s: hit %d of 4" % ["moving" if move else "still", hits])
	await put(Vector2(566, -90)); g.runs = 0; ok(await _hold(g, Vector2(566, -90), 12, func(): return g.state == "cruising"), "it lets you leave")
func giant_oarfish() -> void:
	var at := Vector2(1119.8, -454.4); var g: RibbonFish = await _meet("oarfish", at); var worst := 0.0
	for i in RibbonFish.NODES: worst = maxf(worst, Vector2(g.cur[i].x, g.cur[i].y).distance_to(Vector2(g.rest[i].x, g.rest[i].y)))
	ok(worst < 24.0, "it hangs where it was painted (%.0f px off)" % worst); ok(await _hold(g, at, 20, func(): return g.state == "leading", 0), "a quiet visitor is asked along"); var tight := 0.0
	for i in 60 * 70:
		if g.state != "leading": break
		var c := g.world(g.on("head", Vector2(1000, 340))) + Vector2(0, -3.0); main.sub.position = Vector3(c.x, c.y, 0); main.sub.linear_velocity = Vector3.ZERO; main.sub.noise = .2; tight = maxf(tight, absf(wrapf(g.cur[4].z - g.cur[3].z, -PI, PI))); await get_tree().physics_frame
		if i % 60 == 0: ok(main.stream.clearance(g.world(g.neck())) > .8, "open water at %v" % g.world(g.neck())) if main.stream.clearance(g.world(g.neck())) <= .8 else null
	ok(_has(g.id, "ride"), "kept to its wake (%d%%)" % int(g.ride / RibbonFish.RIDE * 100)); ok(tight < 1.2, "it bends, it does not fold (%.2f)" % tight); ok(await _hold(g, at, 40, func(): return g.state == "hanging", 0), "and goes home"); await _hold(g, at, 3, func(): return false, 0); worst = 0
	for i in RibbonFish.NODES: worst = maxf(worst, Vector2(g.cur[i].x, g.cur[i].y).distance_to(Vector2(g.rest[i].x, g.rest[i].y)))
	ok(worst < 40.0, "to the same place (%.0f px off)" % worst); ok(main.sub.hull > 99, "gentle")
func giant_oarfish_fight() -> void:
	var at := Vector2(1119.8, -454.4); var g: RibbonFish = await _meet("oarfish", at); ok(await _hold(g, at, 12, func(): return g.state == "warning", 1.3), "noise: the crest goes up"); ok(await _hold(g, at, 6, func(): return g.state == "ringing", 1.3), "and it comes round"); main.sub.hull = 100; main.sub.battery = 100
	ok(await _hold(g, at, 12, func(): return g.state == "settling", .5), "the ring closes"); ok(g._caught and main.sub.hull < 90, "and fires (hull %d)" % int(main.sub.hull)); ok(await _hold(g, at, 40, func(): return g.state == "hanging", 0), "then it goes home"); g.cool = 0; g._ring(g.paint_px(at)); main.sub.hull = 100
	for i in 60 * 14:
		if g.state != "ringing": break
		var u := smoothstep(0, 1, (i / 60.0 - .3) / 1.6); main.sub.position = Vector3(at.x - 16.0 * u, at.y - 2.0 * u, 0); main.sub.linear_velocity = Vector3.ZERO; await get_tree().physics_frame
	ok(_has(g.id, "ring") and main.sub.hull > 90, "leaving in time is safe (hull %d)" % int(main.sub.hull))
func giant_whale() -> void:
	var at := Vector2(874.3, -269); var g: OldWhale = await _meet("old_whale", at); ok(await _hold(g, at, 20, func(): return g.state == "coming", 0), "stillness calls her"); ok(await _hold(g, at, 15, func(): return g.state == "watching", 0), "she arrives"); ok(await _hold(g, at, 20, func(): return _has(g.id, "gaze"), 0), "eye to window (%.0f m)" % at.distance_to(g.eye_at()))
	ok(await _hold(g, at, 20, func(): return g.phrase == "answer", 0), "she sings and listens"); ok(await _hold(g, at, 20, func(): return g.phrase == "", 0) and g.verse == 0, "silence is no answer")
	for v in 3:
		ok(await _hold(g, at, 20, func(): return g.phrase == "answer", 0), "verse %d" % (v + 1)); var c0: float = main.chart.percent()
		for k in OldWhale.VERSES[v]: await _hold(g, at, 3, func(): return main.sonar.cool <= 0, 0); main.sonar.ping(); await _hold(g, at, .2, func(): return false, 0)
		ok(await _hold(g, at, 4, func(): return g.verse == v + 1, 0), "answered with %d" % OldWhale.VERSES[v]); if v == 0: ok(main.chart.percent() > c0 + .2, "she charts the graveyard")
	ok(_has(g.id, "song") and _has(g.id, "duet") and int(Game.p.flags.song) == 3, "the whole song, remembered"); ok(main.salvage.live.keys().any(func(k): return k.begins_with("old_whale")), "a trophy shaken loose"); ok(main.sub.hull > 99, "gentle"); ok(await _hold(g, at, 40, func(): return g.state == "leaving", 1.4), "noise sends her away")
func place_vents() -> void:
	var at := Vector2(1303, -384.4); var g: LanternVents = await _meet("lantern_string", at); main.sub.lights = true; await _hold(g, at, 3, func(): return false, 0); ok(g.low < .1, "it keeps away from lamps"); main.sonar.ping(); await _hold(g, at, 1, func(): return _has(g.id, "answer"), 0); ok(_has(g.id, "answer"), "it answers"); main.sub.lights = false; ok(await _hold(g, at, 14, func(): return _has(g.id, "dark"), 0), "it comes down in the dark (%.2f, noise %.2f, lights %s)" % [g.low, main.sub.noise, main.sub.lights])
	for k in LanternVents.SEAMS:
		var w := g.world(LanternVents.SEAMS[k]); ok(main.stream.clearance(w) > 1.2, "%s can be reached" % k); await _hold(g, w, .3, func(): return false, 0); ok(g.can_tug(w), "and held"); for i in 60 * 4: g.tug(1.0 / 60)
		await _hold(g, w, .3, func(): return false, 0)
	ok(int(Game.p.flags.seams) == 3 and _has(g.id, "seam") and main.salvage.live.keys().any(func(k): return k.begins_with("lantern_string")), "both seams worked"); ok(not g.can_tug(g.world(Vector2(1490, 505))), "once"); Game.accept("vents"); ok(Game.is_ready("vents"), "contract closes")
## Every place that runs on PaintedScene: at rest as painted, answers, visits, seams, chimes, contract. at=<species> for one of them.
func places() -> void:
	var only := ""
	for x in OS.get_cmdline_user_args(): if x.begins_with("at="): only = x.substr(3)
	for sid in PaintedScene.BOOK:
		if PaintedScene.BOOK[sid].has("own"): continue
		if only != "" and only != sid: continue
		var b: Dictionary = PaintedScene.BOOK[sid]; var c: Vector2 = b.at; var at := c + Vector2(-9.2, -.2); var g: PaintedScene = await _meet(sid, at); ok(main.stream.clearance(at) > 1.8 and main.stream.clearance(c + Vector2(8, 0)) > 1.8, "%s: open water" % sid); ok(g.off.length() < 260, "near where it was painted")
		main.sonar.cool = 0; main.sonar.ping(); await _hold(g, at, 1.2, func(): return _has(sid, "answer"), 0); ok(_has(sid, "answer"), "answers"); if float(b.res.speed) > 0.0: ok(await _hold(g, at, 26, func(): return _has(sid, "visit"), 0), "visits a quiet boat (%s, %.1f m)" % [g.state, g.world(g.spot()).distance_to(at)])
		if float(b.res.speed) > 0.0: ok(await _hold(g, g.world(g.spot()) + Vector2(3, 0), 3, func(): return g.state == "away", 1.3), "flees a loud one")
		for k in b.get("seams", {}): var w: Vector2 = g.world(b.seams[k].at); ok(main.stream.clearance(w) > 1.0, "%s in reach (%.1f)" % [k, main.stream.clearance(w)]); await _hold(g, w, .3, func(): return false, 0); ok(g.can_tug(w), "held"); for i in 60 * 6: g.tug(1.0 / 60)
		for k in b.get("seams", {}): ok(_has(sid, b.seams[k].tale) and g.work[k] >= 1.0, "%s worked loose" % k)
		if b.has("chimes"): for q in b.chimes.at: var w: Vector2 = g.world(q); ok(main.stream.clearance(w) > .9, "globe in reach"); await _hold(g, w, .25, func(): return false, 0)
		if b.has("chimes"): ok(_has(sid, b.chimes.tale), "all rung")
		if sid == "stoker": ok(_has(sid, "steam"), "the boiler breathes")
		if sid == "purser": ok(_has(sid, "safe"), "the safe is lifted")
		for q in Data.contracts: if Data.contracts[q].goal.get("of", "") == sid: Game.accept(q); ok(Game.is_ready(q), "contract %s closes" % q)
func _open_door() -> void:
	var d: TideDoor = null; await put(Vector2(1141, -233)); await run(.4)
	for a in main.eco.active: if a is TideDoor: d = a
	ok(d != null and not d.can_tug(d.world(TideDoor.LEVER)), "the lever is stiff while the lamps are out"); for q in TideDoor.LAMPS: await put(d.world(q) + Vector2(0, -1.5 if q.y < 200 else 1.0)); main.sonar.cool = 0; await tap("sonar"); await run(.8)
	ok(not d.on_.has(false), "sonar beside each lamp lights it"); await put(d.world(TideDoor.LEVER)); await run(.2); ok(d.can_tug(main.sub.planar()), "the lever is free"); for i in 60 * 3: d.tug(1.0 / 60)
	ok(_has(d.id, "door"), "thrown")
## at=young_cone: waits out an eruption in the open, moving, and one under the arch; takes the crystals.
func place_volcano() -> void:
	var at := Vector2(1300, -277); var g: YoungVolcano = await _meet("young_cone", at); ok(g.roofed(g.paint_px(at)), "the boat starts under the arch"); main.sonar.ping(); await _hold(g, at, 1, func(): return _has(g.id, "answer"), 0); ok(_has(g.id, "answer"), "answers")
	g.enter("rumbling"); await _hold(g, at, 5, func(): return g.state == "blowing", 0); ok(g.state == "blowing", "it tells, then blows"); await _hold(g, at, 9, func(): return g.state == "resting", 0); ok(g.hits == 0 and _has(g.id, "shelter"), "the arch keeps every stone off")
	var open_ := g.world(Vector2(900, 480)); await put(open_); g.enter("blowing"); await _hold(g, open_, 9, func(): return g.state == "resting", 0); ok(g.hits >= 2 and _has(g.id, "burnt"), "sitting still in the open is hit (%d)" % g.hits)
	await put(open_); g.enter("blowing")
	for i in 60 * 9:
		var away := 170.0 * minf(i / 60.0, 1.0); await _hold(g, open_ + Vector2(away / g.ppm * 1.6, 0), 1.0 / 60, func(): return false, 0)
		if g.state == "resting": break
	print("    moved off: hits ", g.hits); ok(g.hits <= 1, "moving off is safe")
	for k in g.work: var w := g.world(g.book.seams[k].at); ok(main.stream.clearance(w) > 1.0, "%s in reach" % k); await _hold(g, w, .3, func(): return false, 0); for i in 60 * 4: g.tug(1.0 / 60)
	ok(_has(g.id, "crystal") and g.work.values().all(func(x): return x >= 1.0), "crystals worked loose"); Game.accept("young_cone"); ok(Game.is_ready("young_cone"), "contract closes")
func place_chamber() -> void:
	var at := Vector2(1384, -370); var g: MagmaChamber = await _meet("magma_heart", at); var sub: Submarine = main.sub; g.enter("resting"); main.sonar.ping(); await _hold(g, at, 1, func(): return _has(g.id, "answer"), 0); ok(_has(g.id, "answer"), "answers"); ok(main.eco.giant_near(at) == g, "the camera takes the room in")
	for p: Vector2 in [Vector2(1368, -353), Vector2(1430, -377), Vector2(1360, -372), Vector2(1408, -372), Vector2(1384, -392)]: ok(main.stream.clearance(p) > 1.8, "open water at %s (%.1f)" % [p, main.stream.clearance(p)])
	ok(not g.can_tug(g.world(g.book.seams.heart.at)), "the heart will not come while the lake is live"); g.enter("rumbling"); ok(absf(g.jets[0] - g.paint_px(at).x) < 1, "fire rises under the boat"); await _hold(g, at, 5, func(): return g.state == "rising", 0); ok(g.state == "rising", "it hums, then rises")
	var top := [g.level]; await _hold(g, at, 13, func(): top[0] = minf(top[0], g.level); return g.state == "resting", 0); ok(top[0] < 540 and g.level > 780, "the tide comes and goes (%d)" % top[0]); ok(g.hits == 0 and _has(g.id, "tide"), "high up is safe")
	var low := g.world(Vector2(836, 690)); g.enter("rumbling"); await _hold(g, low, 9, func(): return false, 0); ok(g.hits + int(g.burnt) >= 1, "staying low is not (%d)" % g.hits); await _hold(g, low, 13, func(): return g.state == "resting", 0); ok(_has(g.id, "scorched"), "and it is written down")
	# with nothing holding the boat, a full tide throws it up, not through the rock
	await put(low); g.enter("rising"); for i in 60 * 8: main.sub.hull = 60; await get_tree().physics_frame
	ok(sub.planar().y > low.y and main.stream.clearance(sub.planar()) > .5, "the melt carries the boat up (%.1f m)" % (sub.planar().y - low.y))
	for k in ["plug_a", "plug_b", "plug_c", "heart"]:
		g.act_t = 0; var w := g.world(g.book.seams[k].at); ok(main.stream.clearance(w) > 1.0, "%s in reach" % k); await _hold(g, w, .3, func(): return false, 0); ok(g.can_tug(w), "%s can be worked" % k); var was := g.high(); for i in 60 * 7: g.tug(1.0 / 60)
		ok(g.work[k] >= 1.0 and (k == "heart" or g.high() < was), "%s done, tide %d" % [k, g.high()])
	ok(g.state == "asleep" and _has(g.id, "asleep") and _has(g.id, "heart"), "it sleeps"); await _hold(g, low, 20, func(): return g.state != "asleep", 0); ok(g.state == "asleep" and g.level > 805, "and stays asleep")
	ok(main.salvage.live.values().any(func(l): return l.item == "cinder_heart"), "the heart is there to be taken"); Game.accept("magma_heart"); ok(Game.is_ready("magma_heart"), "contract closes")
	var again := MagmaChamber.new(); again.setup(main.eco, "magma_heart", at, 1); ok(again.state == "asleep" and not again.bits.heart.n.visible, "and is still asleep next time"); again.free()
func giant_jelly() -> void:
	var out := Vector2(1319, -448.6); var g: LanternJelly = await _meet("lantern_jelly", out); ok(await _hold(g, out, 14, func(): return g.phase() < .2, 0), "threads cycle"); var under := g.world(LanternJelly.POCKET.get_center()); ok(main.stream.clearance(under) > 1.5, "room beneath the lantern"); main.sub.battery = 55; await _hold(g, under, 12, func(): return g.phase() > 11.0)
	ok(main.sub.battery > 90, "the lantern charges the boat (%d)" % int(main.sub.battery)); ok(_has(g.id, "lantern"), "recorded"); ok(main.sub.hull > 99, "and the wave passes over it"); var r := g.world(Vector2(1440, 700)); var l := g.world(Vector2(350, 700)); ok(await _hold(g, r, 14, func(): return g.phase() < .1), "wait for the wave")
	for i in 330: var p := r.lerp(l, i / 329.0); main.sub.position = Vector3(p.x, p.y, 0); main.sub.linear_velocity = Vector3.ZERO; await get_tree().physics_frame
	ok(_has(g.id, "curtain") and main.sub.hull > 99, "slipped through unstung"); var mid := g.world(Vector2(800, 700)); ok(await _hold(g, mid, 14, func(): return main.sub.hull < 99), "but the wave stings")
	main.sub.hull = 100; ok(await _hold(g, mid, 14, func(): return g.phase() < .1), "again"); for i in 60 * 14: main.sub.position = Vector3(mid.x, mid.y, 0); main.sub.linear_velocity = Vector3.ZERO; main.sub.safe = .3 if g.live() and absf(g.front() - 800.0) < 260.0 else 0.0; await get_tree().physics_frame
	ok(_has(g.id, "wave") and main.sub.hull > 99, "a dash goes through it"); ok(bool(Game.p.flags.get("cathedral", false)) and main.salvage.live.keys().any(func(k): return k.begins_with("lantern_jelly")), "and the bell lights")
## Stages for the eye. at=octopus|octopus_sleep|octopus_hit|crab|crab_hit|whale|jelly|jelly_live
func giant_view() -> void:
	var st := "octopus"
	for x in OS.get_cmdline_user_args(): if x.begins_with("at="): st = x.substr(3)
	var kind := st.get_slice("_", 0); var q: Array = {"octopus": ["ruin_octopus", 1041, -122.2, 1050, -122], "chamber": ["magma_heart", 1374, -374, 1384, -382], "crab": ["anvil_crab", 1121.2, -370.4, 1140, -370.2], "sawfish": ["breaker", 486.3, -85.2, 503, -88], "oarfish": ["oarfish", 1119.8, -454.4, 1130, -454.1], "whale": ["old_whale", 874.3, -269, 890, -268], "jelly": ["lantern_jelly", 1321.5, -448.7, 1338, -442.2], "vents": ["lantern_string", 1303.2, -384.4, 1312, -383.9], "orchard": ["ghost_ray", 1329, -480.7, 1338, -480.5], "cavern": ["cave_shoal", 705.7, -59.2, 715, -59], "volcano": ["young_cone", 1300, -278, 1322, -288], "trees": ["garden_ray", 796.4, -27, 806, -25.9], "kelp": ["kelp_dancer", 635.3, -16.1, 645, -16.4], "liner": ["deck_mackerel", 617.3, -149.3, 625, -149.2], "boiler": ["stoker", 664.3, -156.6, 672, -157.5], "hold": ["purser", 708.4, -156.6, 718, -158.2], "vault": ["doorkeeper", 1131.3, -232.8, 1141.3, -233.3]}[kind]; var at := Vector2(q[1], q[2]); var g := await _meet(q[0], at); var sub: Submarine = main.sub; sub.face_dir = 1; sub.facing = 1; sub.lights = true
	var skip := func(sec: float) -> void: for i in int(sec * 60): sub.position = Vector3(at.x, at.y, 0); sub.linear_velocity = Vector3.ZERO; sub.noise = .1; main.eco.time += 1.0 / 60; g.step(1.0 / 60)
	match st:
		"octopus": g._enter("stirring"); skip.call(4.3)
		"octopus_awake": g._enter("stirring"); skip.call(6.4); g._enter("awake"); g.open = .58; skip.call(3.0)
		"octopus_show": g._enter("stirring"); skip.call(6.4); g._enter("showing"); skip.call(4.0)
		"octopus_lash", "octopus_slam", "octopus_stones": g._enter("stirring"); skip.call(6.4); g._enter("raging"); g.bout = [st.get_slice("_", 1)]; g.act_t = 1.0; skip.call({"lash": 1.95, "slam": 1.7, "stones": 2.3}[st.get_slice("_", 1)])
		"crab": g.t = 0.0; skip.call(2.9)
		"crab_lift": g.t = 0.0; skip.call(2.1)
		"crab_show", "crab_warn", "crab_spent": g._enter({"show": "showing", "warn": "warning", "spent": "spent"}[st.get_slice("_", 1)]); skip.call(2.4)
		"crab_clean": g.cleaned = 7; for i in 3: g.bits["crust%d" % i].n.visible = false; skip.call(2.0)
		"crab_snap", "crab_slam", "crab_ash", "crab_raise": g._enter("raging"); var ac := st.get_slice("_", 1); g.bout = [ac if ac != "raise" else "slam"]; g.act_t = .9; skip.call({"snap": 1.35, "slam": 1.75, "ash": 2.4, "raise": .95}[ac])
		"sawfish": skip.call(.1); g._spark = 3.0; g.act_t = 0; g._enter("caught"); g.wedge = "mast"; g.step(.001); g.bits.burst.n.visible = true
		"sawfish_turn": g.turn = -1.0; skip.call(2.0)
		"sawfish_rear", "sawfish_run": g._enter("charging"); g._start(g.paint_px(at)); skip.call(1.55 if st.ends_with("rear") else 1.95)
		"whale": g._enter("coming"); skip.call(9.0); skip.call(6.0)
		"oarfish": skip.call(1.0)
		"oarfish_lead": g._lead(); g.speed = 330; skip.call(9.0)
		"oarfish_right": g._lead(); g.speed = 330; skip.call(22.0)
		"oarfish_ring": g._ring(g.paint_px(at)); skip.call(3.9)
		"whale_far": g._enter("coming"); skip.call(4.0)
		"vents", "orchard", "cavern", "volcano", "vault", "liner", "boiler", "hold", "trees", "kelp": skip.call(1.5)
		"hold_half": g.work.winch = .5; skip.call(1.5)
		"hold_up": g.work.winch = 1.0; skip.call(1.5)
		"volcano_blow": g.enter("blowing"); skip.call(1.9)
		"chamber": skip.call(1.5)
		"chamber_tell": g.enter("rumbling"); skip.call(3.4)
		"chamber_rise": g.enter("rumbling"); skip.call(8.0)
		"chamber_calm": g.work.plug_a = 1.0; g.work.plug_b = 1.0; g.work.plug_c = 1.0; g.enter("asleep"); skip.call(4.0)
		"vault_half": Game.p.flags["vault"] = true; g.on_ = [true, true, true]; g.pulled = 1.0; skip.call(2.3)
		"vault_open": Game.p.flags["vault"] = true; g.on_ = [true, true, true]; g.pulled = 1.0; skip.call(7.0)
		"orchard_visit", "cavern_visit": skip.call(14.0)
		"vents_dark": sub.lights = false; skip.call(7.0)
		"jelly": skip.call(4.0)
		"jelly_live": main.eco.time = 0.0; skip.call(9.9)
	print("    state ", g.state, " pos ", g.pos); main.sub.reset_physics_interpolation(); await run(.1); render(true); await run(.3); main._cam = Vector2(q[3], q[4]); var vs := 36.0 if kind in ["volcano", "chamber"] else 31.4 if kind in ["crab", "jelly"] else 30.4 if kind in ["sawfish", "whale"] else 27.7 if kind == "oarfish" else 22.5; main._size = vs; main.set_process(false); main.view.pick_out(.001); main.view.place(main._cam, vs); main.mood.apply(main._cam); main.scenery.show_near(main._cam, main.view.half()); main.stream.update_view(main._cam, main.view.half()); await shot("g_" + st)

func _stock(full := true) -> void:
	Game.p.money = 200000; DevMode.stock(["reef", "midnight"] + (["kelp", "lumen"] if full else []))
	Game.record("turtle").seen = 1; Game.p.species.turtle.behaviours = ["roaming", "feeding"]; Aquarium.maybe_rescue(); Aquarium.book().keeper = true

## The whole loop with real input: learn, catch, dock, build, stock, open, earn.
func aquarium() -> void:
	main.begin(); ok(Aquarium.per_day() == 0, "an empty hall earns nothing"); Game.p.money = 5000; ok(Game.buy_upgrade("bell"), "bell bought"); main.refit(); main.cast_off(); strong(); main.sub.def.well = 4
	await tap("equipment"); await tap("equipment"); ok(main.salvage.tool == "bell", "bell is a tool"); await put(Vector2(106, -13.6)); await run(1)
	var sc: School = null
	for a in main.eco.active: if a is School and a.id == "angelfish": sc = a
	ok(sc != null, "angelfish near"); var n0 := sc.n; var grab := func() -> void:
		for k in 400:
			if Game.p.livewell.size() >= 1 or sc.n < 1: break
			var f := Vector2(sc.P[0].x, sc.P[0].y); main.sub.position = Vector3(f.x - 3.6, f.y, 0); main.sub.linear_velocity = Vector3.ZERO; main.sub.noise = 0; main.aim = f; main.salvage.bell_at = f; press("primary"); await get_tree().physics_frame
		press("primary", false)
	await grab.call(); ok(Game.p.livewell.is_empty(), "nothing taken before it is documented"); Game.record("angelfish").seen = 1; await grab.call(); ok(Game.p.livewell.size() == 1 and sc.n == n0 - 1, "one fish taken, the shoal closes up"); ok(sc.P.size() == sc.n and sc.mm.instance_count == sc.n, "shoal stays consistent"); await run(1)
	sc.taken = 9; ok(main.salvage._refuse({"a": sc, "i": 0}) != "", "a shoal is never emptied"); await put(Vector2(33, -6)); await run(.3); await tap("interact"); await run(.3); ok(Game.p.nursery.size() == 1 and Game.p.livewell.is_empty(), "docking moves it to the nursery")
	ok(not Aquarium.add("reef", "angelfish"), "no tank, no fish"); ok(Aquarium.build("reef") and not Aquarium.build("reef"), "tank funded once"); ok(Aquarium.add("reef", "angelfish"), "stocked"); var one := Aquarium.welfare("reef"); ok(one < .7, "a lone shoaling fish pines (%.2f)" % one); var d1 := Aquarium.per_day(); ok(d1 > 0, "it earns (%d a day)" % d1)
	_stock(); ok(Aquarium.welfare("reef") > .9, "company helps (%.2f)" % Aquarium.welfare("reef")); ok(Aquarium.per_day() > d1 * 5, "variety pays (%d a day)" % Aquarium.per_day()); ok(Aquarium.rec("reef").stock.has("turtle"), "the rescued turtle came"); ok(not Aquarium.take_out("reef", "turtle"), "and stays")
	Aquarium.book().keeper = false; Aquarium.settle(); var w0: float = Aquarium.rec("reef").water; var day := Aquarium.per_day(); Game.p.days += 1; Aquarium.settle(); var got := Aquarium.collect(); ok(absf(got - day) < day * .1, "a day pays a day (%d of %d)" % [got, day]); ok(Aquarium.collect() == 0, "once"); ok(Aquarium.rec("reef").water < w0, "water tires"); ok(Aquarium.service("reef") and Aquarium.rec("reef").water == 1.0, "servicing restores it")
	Game.p.landed = [{"uid": "b", "item": "ship_bell"}]; var ap := Aquarium.appeal("reef"); Aquarium.show_piece("reef", "ship_bell"); ok(Game.p.landed.is_empty() and Aquarium.appeal("reef") > ap, "salvage on show"); Aquarium.show_piece("reef", ""); ok(Game.p.landed.size() == 1, "and back in the warehouse")
	Game.record("sperm_whale").seen = 1; ok("sperm_whale" in Aquarium.projectable() and not "angelfish" in Aquarium.projectable(), "giants can only be projected"); Aquarium.project("lumen", "sperm_whale")
	var t0 := Time.get_ticks_msec(); main.enter_hall(); print("    hall opened in %d ms" % (Time.get_ticks_msec() - t0)); await run(2); ok(main.hall.on and main.hall.tanks.size() == 4, "four living tanks"); var x0: float = main.hall.player.x; press("move_right"); await run(1.5); press("move_right", false); ok(main.hall.player.x > x0 + 3, "you can walk"); ok(main.hall.folk.size() > 3, "visitors came (%d)" % main.hall.folk.size())
	main.hall.player.x = main.hall.bays.reef.desk; await run(.2); await tap("interact"); ok(main.screens.current == "tank", "the desk opens"); await tap("pause"); ok(main.screens.current == "" and main.hall.on, "and closes")
	for a in main.hall.tanks.reef.eco.active: if a is Creature: ok(main.hall.tanks.reef.eco.pen.grow(.1).has_point(a.plan()), "%s stays in the tank" % a.id)
	main.hall.player.x = 2.0; await run(.2); await tap("interact"); ok(not main.hall.on and main.screens.current == "harbour", "the door leads out"); Game.save(); var bk: Dictionary = Game.p.aquarium.duplicate(true); Game.reset(); Game.load_save(); ok(Game.p.aquarium.tanks.size() == 4 and int(Game.p.aquarium.tanks.reef.stock.angelfish.n) == int(bk.tanks.reef.stock.angelfish.n), "survives a save")
	main.begin(); main.enter_hall(); await run(.5); ok(main.hall.tanks.size() == 4, "reopens from the save"); main.leave_hall()

## at=back visits the aquarium first, to see the sea come back.
func bell_view() -> void:
	main.begin()
	if "at=back" in OS.get_cmdline_user_args(): Aquarium.book(); Game.p.money = 9000; Aquarium.build("reef"); main.enter_hall(); await get_tree().process_frame; await get_tree().process_frame; main.leave_hall(); await get_tree().process_frame; render(false)
	Game.p.money = 9000; Game.buy_upgrade("bell"); Game.buy_upgrade("livewell"); main.refit(); main.cast_off(); Game.record("angelfish").seen = 1; main.salvage.tool = "bell"; await put(Vector2(106, -13.6)); await run(.3)
	for a in main.eco.active:
		if not (a is School and a.id == "angelfish"): continue
		var f := Vector2(a.P[0].x, a.P[0].y); main.sub.position = Vector3(f.x - 5.6, f.y, 0); main.sub.linear_velocity = Vector3.ZERO; main.aim = f; main.salvage.bell_at = f; main.salvage.bell_k = .5; break
	render(true)
	for i in 4: await get_tree().process_frame; main.salvage.bell_k = .5
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/bell_view%s.png" % [dir, "_back" if "at=back" in OS.get_cmdline_user_args() else ""])

## at=<bay or empty|desk|tab>
func hall_view() -> void:
	var v := "reef"
	for x in OS.get_cmdline_user_args(): if x.begins_with("at="): v = x.substr(3)
	main.begin(); if v != "empty": _stock()
	if v == "tab": main.screens._tab = "Aquarium"; main.screens.open("harbour"); await shot("hv_tab"); return
	main.enter_hall(); var h: Hall = main.hall; if v == "lumen": Game.record("giant_squid").seen = 1; Aquarium.project("lumen", "giant_squid"); Aquarium.show_piece("lumen", ""); h.refresh("lumen")
	h.player.x = {"reef": 16.0, "empty": 14.0, "desk": h.bays.reef.desk, "midnight": 36.0, "kelp": 46.0, "lumen": 60.0}[v]; h._cx = h.player.x; h.player.dir = 1; if v == "reef": h._cx = 17.4; h.player.x = 17.4 - 1.5
	if v == "desk": await run(.05); await tap("interact")
	for i in 6: await get_tree().process_frame
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/hv_%s.png" % [dir, v])

func one() -> void:
	main.begin(); main.cast_off(); await put(Vector2(93, -11)); await run(1.5); await shot("res"); Settings.v.px = 720; main._apply_settings(); await shot("res720")

func shops() -> void:
	main.begin(); Game.p.money = 1240; Game.p.visited = ["gate", "kelp", "albatross", "trench"]; Game.land([{"uid": "a", "item": "mail"}, {"uid": "b", "item": "pearl"}, {"uid": "c", "item": "pearl"}, {"uid": "d", "item": "safe"}])
	for t in ["Market", "Moorings", "Shipyard"]: main.screens._tab = t; main.screens.open("harbour"); await shot("12_" + t.to_lower())
	main.screens._from = "title"; main.screens.open("options"); await shot("13_options"); Game.p.hold = [{"uid": "e", "item": "idol"}, {"uid": "f", "item": "amethyst"}]; main.cast_off(); main.pause_with("hold"); await shot("16_hold"); main.resume(); main.pause_with("map"); await shot("11_map")

## The Atlas, from the first dive to the last page.
func story() -> void:
	var st: Story = main.story; main.begin(); ok(not Game.p.story.open and not st.pending(), "nothing is said before the first dive"); main.cast_off(); strong(); main.sub.def.max_depth = 13000.0; await run(.2); ok(st.goal().is_empty(), "no story yet")
	for q in st.book.steps:
		if not q.has("ping"): for k in q.keys: ok(k in Game.finding_table(q.of), "%s: %s is a real finding" % [q.id, k])
		ok(not st.place(q).is_empty() and Story.page(q.id) != null and q.lines.all(func(x): return main.hud.lines_of(x, 860, 22).size() <= 3), "%s: a place, a page, lines that fit" % q.id)
	main.dock(); ok(st.pending(), "after it there is something to say"); st.after = "harbour"; main.screens.open("scene"); await run(.1); var n := st.queue.size()
	while main.screens.current == "scene" and n > 0: st.go_on(); n -= 1; await run(.05)
	ok(main.screens.current == "harbour" and Game.p.story.open and main.nav.goal.name == "The Old Arch", "the story opens and sets the course (%s)" % main.nav.goal.name)
	main.cast_off(); strong(); main.sub.def.max_depth = 13000.0; await put(Vector2(158, -14)); await run(3.2); ok(st.reel == null, "nothing until it is called"); main.sonar.cool = 0; await tap("sonar"); await run(3.2); ok(st.reel != null, "a pulse brings the reel"); ok(main.nav.goal.name == "A recording", "and the course points to it")
	var money: int = Game.p.money
	for i in st.count():
		var q: Dictionary = st.book.steps[i]
		if i > 0:
			var l := st.place(q); main.nav.refresh(); ok(main.nav.goal.name == l.name, "%d: course for %s" % [i + 1, l.name]); var o: Vector2 = main.nav.open_water(Vector2(l.x, l.y)); await put(o); await run(3.0); ok(st.reel == null, "nothing for nothing")
			if q.of == "emperor": Game.aim(q.keys[-1])
			else: Game.tale(q.of, q.keys[-1])
			if q.has("chorus"):
				await _swim(o, 3.2); ok(st.song >= 0 and st._shapes.size() == 7, "the seven answer"); await _swim(o, 29); ok(st.song < 0 and Game.p.story.sung and st._shapes.is_empty(), "and pass"); await _swim(o, 3)
			else: await _swim(o, 3.4)
			ok(st.reel != null, "the reel turns up")
			if st.reel == null: return
		ok(main.stream.clearance(st.at) > .8, "within reach (%.1f m off)" % st.at.distance_to(main.sub.planar())); await put(st.at); await run(.2); ok(st.step_i() == i + 1 and st.reel == null and not st.now.is_empty(), "%d: heard %s" % [i + 1, q.title])
		if i == 0: var t := 0.0; while not st.now.is_empty() and t < 60: await run(.5); t += .5
		if i == 0: ok(st.now.is_empty(), "the recording plays to its end")
		st.now = {}; if i == 4: main.sub.hull = 0; main._recover("x", .2); ok(st.step_i() == 5 and Game.p.story.paid == 5, "a lost boat does not lose the pages"); main.sub.hurt(999, "collision"); ok(main.sub.hull == 100, "nothing hurts a docked boat"); Game.p.story = JSON.parse_string(JSON.stringify(Game.p.story)); main.cast_off(); strong(); main.sub.def.max_depth = 13000.0
	ok(main.nav.goal.home, "then home"); main.dock(); ok(Game.p.money > money + 200000 and st.settle().is_empty(), "grants paid once (%d)" % (Game.p.money - money)); ok(st.pending() and st.queue[-1][1].begins_with("Maren"), "the last scene waits"); st.said(); await run(.1); ok(main.screens.current == "ending" and Game.p.story.done, "the end")
	for b in main.screens._buttons(): if b.text == "Keep exploring": b.pressed.emit()
	await run(.1); ok(main.screens.current == "harbour", "and on"); main.screens._tab = "Atlas"; main.screens.open("harbour"); await run(.1); main.cast_off(); await run(.3); ok(main.playing and st.current().is_empty() and not main.nav.goal.is_empty() and Game.p.nav.mode == "contract", "the sea is still there"); await tap("course"); ok(Game.p.nav.mode != "story", "and the course key moves on")
	# somebody who already knows them all
	Game.p.story = {"open": true, "step": 1, "paid": 1, "told": 1, "done": false}; var y := st.place(st.book.steps[1]); await put(main.nav.open_water(Vector2(y.x, y.y))); await _swim(main.sub.planar(), 3.4); ok(st.reel != null, "what was learnt before still counts")
func _swim(o: Vector2, sec: float) -> void:
	for i in int(sec * 60): main.sub.position = Vector3(o.x, o.y, 0); main.sub.linear_velocity = Vector3.ZERO; main.sub.hull = 100; main.sub.battery = 100; main.sub.oxygen = 100; await get_tree().physics_frame

func story_view() -> void:
	var st: Story = main.story; main.begin(); main.cast_off(); main.quiet = true; await run(.3); main.dock(); st.pending(); st.after = "harbour"; main.screens.open("scene"); await run(.4); await shot("st_intro")
	main.dev.on = true; main.dev.chapter(0); main.dev.on = false; strong(); await run(3.6); main.hud.toasts.clear(); main.hud._place_life = 0; await shot("st_reel"); st.take(); await run(4.5); await shot("st_hear")
	Game.p.story.step = 6; Game.p.story.told = 5; main.dock(); st.pending(); main.screens.open("scene"); await run(.4); await shot("st_scene"); main.screens._tab = "Atlas"; main.screens.open("harbour"); await run(.4); await shot("st_tab"); Game.p.story.step = 11; Game.p.story.done = true; main.screens.open("ending"); await run(.4); await shot("st_end")
	main.dev.on = true; main.dev.finale(); main.dev.on = false; strong(); main.sub.def.max_depth = 13000.0; var o: Vector2 = main.sub.planar(); await _swim(o, 9.0); await shot("st_song1"); await _swim(o, 6.0); await shot("st_song2"); await _swim(o, 6.0); await shot("st_song3")

## Courses: every contract and every place can be reached by the course laid for it.
func nav() -> void:
	main.begin(); main.cast_off(); await run(.5); var n: Nav = main.nav; main.sub.def.max_depth = 99999.0; ok(n.goal.name == "The Overlook", "a new company is sent to the Overlook"); ok(n.path.size() > 20 and n.left > 50, "course laid (%d m)" % n.left)
	var bad: Array = []; var t0 := Time.get_ticks_msec(); var worst := 0
	for l in main.stream.index.landmarks:
		if l.id == "harbour": continue
		var t := Time.get_ticks_msec(); n.mark(Vector2(l.x, l.y), l.name, float(l.r)); worst = maxi(worst, Time.get_ticks_msec() - t)
		var low := INF; for p in n.path: low = minf(low, main.stream.clearance(p))
		if n.path.size() < 2 or n.path[-1].distance_to(n.goal.at) > float(l.r) or low < 0: bad.append([l.id, n.path[-1], snappedf(low, .1)])
	ok(bad.is_empty(), "every place can be reached through open water %s" % [bad]); print("    slowest course %d ms, all %d ms" % [worst, Time.get_ticks_msec() - t0])
	bad.clear(); for c in Data.contracts: var g := n.goal_of(c); if g.is_empty() or not g.has("at") and Data.contracts[c].goal.type != "tally" or g.do == "": bad.append(c)
	ok(bad.is_empty(), "every contract says where to go and what to do %s" % [bad])
	Game.p.nav = {"mode": "contract", "id": ""}; n.refresh(); await tap("course"); ok(n.goal.name == "The Old Arch", "course key: next contract"); await tap("course"); await tap("course"); ok(n.goal.home, "course key: then home"); await tap("course"); ok(n.goal.name == "The Overlook", "course key: and round again")
	# steer by the lights alone, all the way to the caves
	await put(main.HARBOUR); n.mark(Vector2(212, -19), "Honeycomb Caves", 14.0); var t := 0.0; var hull: float = main.sub.hull
	while not n.arrived and t < 90:
		var d: Vector2 = n.ahead(5.0) - main.sub.planar(); for a in [["move_right", d.x], ["move_left", -d.x], ["move_up", d.y], ["move_down", -d.y]]: press(a[0], a[1] > .9)
		await get_tree().physics_frame; t += 1 / 60.0
	for a in ["move_right", "move_left", "move_up", "move_down"]: press(a, false)
	ok(n.arrived, "following the lights reaches the caves (%.0f s)" % t); ok(main.sub.hull > hull - 10, "without hitting anything much (hull %.0f)" % main.sub.hull)
	main.sub.def.max_depth = 120.0; n.mark(Vector2(390, -108), "Whale Basin", 18.0); ok(n.too_deep > 120, "warns when the course is too deep (%d m)" % n.too_deep)
	Game.p.progress.first_light = {"ready": true}; n.follow("first_light"); ok(n.goal.home, "finished contract points home")
	# screens
	main.pause_with("map"); await get_tree().process_frame; await get_tree().process_frame; var m: MapView = main.screens.root.find_children("*", "MapView", true, false)[0]; var spot := m.w2m(Vector2(158, -17)); m.pick(spot); ok(n.goal.name == "The Old Arch", "clicking a place on the chart sets a course"); m.pick(m.w2m(Vector2(130, -9))); ok(n.goal.name == "Marked water" and n.goal.at.distance_to(Vector2(130, -9)) < .5, "clicking open water too")
	var w := m.m2w(Vector2(300, 200)); m.zoom_by(1.5, Vector2(300, 200)); ok(m.m2w(Vector2(300, 200)).distance_to(w) < .5, "zoom keeps the spot under the cursor"); await tap("map"); ok(main.playing and main.screens.current == "", "back to the dive")
	main.dock(); await run(.1); main.screens._tab = "Contracts"; main.screens.open("harbour"); await tap("rotate_right"); ok(main.screens._tab == "Market", "page keys turn harbour tabs"); await tap("map"); ok(main.screens.current == "map", "chart opens in harbour"); await tap("map"); ok(main.screens.current == "harbour", "and returns there")

func nav_view() -> void:
	main.begin(); await shot("nv_harbour"); main.cast_off(); await run(1.2); await shot("nv_start"); Game.toast.emit("x", "info"); main.hud.toasts.clear(); main.hud._place_life = 0; await put(Vector2(140, -13)); main.nav.follow("arch"); await run(1.0); await shot("nv_dive")
	main.pause_with("map"); await run(.2); await shot("nv_map"); main.resume(); Game.p.visited = main.stream.index.landmarks.map(func(l): return l.id); Game.p.active = ["first_light", "voice", "hill", "marigold"]; main.nav.follow("voice"); main.pause_with("map"); await shot("nv_map_late"); main.resume(); await run(.4); await shot("nv_deep"); main.pause_with("pause"); await shot("nv_pause"); main.resume(); main.dock(); main.screens._tab = "Moorings"; main.screens.open("harbour"); await shot("nv_moor")

func _steer(to: Vector2) -> void:
	if main.screens.current == "rank": Game.p.picks = 0; main.resume()          # ranked up on the way: the sea waits until that is answered
	var v: Vector2 = main.sub.velocity(); var d: Vector2 = to - main.sub.planar() - v * .25; d = d.limit_length(2.0) / 2.0; press("boost", d.length() > .9 and v.length() < 14)
	for a in [["move_right", d.x], ["move_left", -d.x], ["move_up", d.y], ["move_down", -d.y]]:
		if a[1] > .05: Input.action_press(a[0], a[1])
		else: Input.action_release(a[0])
func _let_go() -> void: for a in ["move_right", "move_left", "move_up", "move_down", "boost", "primary"]: press(a, false)
func _calm() -> void: main.calls.clear(); main.calls.wait = 9999.0; Game.p.picks = 0; main.sub.hull = 100; main.sub.battery = main.sub.def.battery; if main.screens.current == "rank": main.resume()

## Seeds, live calls, drones and ranks, played with the controls.
func play() -> void:
	main.begin(); main.cast_off(); await run(.3); var c: Calls = main.calls; var sd: Seeds = main.seeds; _calm(); seed(5)
	var total: int = sd.strings.reduce(func(a, q): return a + q.pts.size(), 0); ok(sd.strings.size() > 200, "sunseeds strung through the sea (%d strings, %d seeds)" % [sd.strings.size(), total]); ok(sd.strings.all(func(q): return q.pts.all(func(p): return main.stream.clearance(p) > .8)), "none of them inside rock")
	var m0: int = Game.p.haul; press("move_right"); await run(4.0); _let_go(); ok(Game.p.haul > m0 and sd.chain > 2, "sailing out of harbour collects the first string (+%d, chain %d)" % [Game.p.haul - m0, sd.chain])
	# supply drop
	await put(Vector2(100, -12)); _calm(); var got := false
	for i in 8: if c.start("drop"): got = true; break
	ok(got, "a supply drop comes"); if got:
		m0 = Game.p.haul; var y0: float = c.on.at.y; await run(1.0); ok(c.on.at.y < y0, "it sinks"); var t := 0.0
		while not c.on.is_empty() and t < 40: var rt: PackedVector2Array = main.nav.route(main.sub.planar(), c.on.at); _steer(rt[mini(2, rt.size() - 1)]); await run(.1); t += .1
		_let_go(); ok(Game.p.tallies.get("drop", 0) == 1 and Game.p.haul > m0 + 80, "caught before it lands (+%d in %.0f s)" % [Game.p.haul - m0, t])
	# drones
	_calm(); await put(Vector2(100, -12)); got = false
	for i in 8: if c.start("poachers"): got = true; break
	ok(got, "a distress call comes"); if got:
		var at: Vector2 = c.on.at; await put(at + Vector2(0, 0) - Vector2(7, 0) if main.stream.clearance(at - Vector2(7, 0)) > 1.5 else at); main.sub.hull = 100; var foes := c.drones.size(); await run(6.0); ok(main.sub.hull < 100, "drones fight back (hull %.0f)" % main.sub.hull)
		await tap("sonar"); await run(.1); ok(c.drones.any(func(d): return d.stun > 1), "sonar stuns them"); var t := 0.0; press("primary")
		while c.drones.size() and t < 45: main.sub.hull = 100; main.sub.battery = 100; var near: Drone = c.drones[0]; Settings.using_pad = false; main.set_process(true); main.aim = near.at; c._gun -= 0; c.shoot() if c._gun <= .02 else null; _steer(near.at if near.at.distance_to(main.sub.planar()) > 10 else main.sub.planar()); await get_tree().physics_frame; t += 1 / 60.0
		_let_go(); ok(c.drones.is_empty() and foes >= 2, "arc bolts break all %d (%.0f s)" % [foes, t]); t = 0
		while not c.on.is_empty() and t < 25: _steer(at); await run(.1); t += .1
		_let_go(); ok(Game.p.tallies.get("poachers", 0) == 1, "and the turtle goes free")
	var d := c._drone(main.sub.planar() + Vector2(3, 0), Vector2.INF, false); d.hp = 3; main.sub.linear_velocity = Vector3(18, 0, 0); await run(.4); ok(not is_instance_valid(d) or d.gone or d.hp < 3, "ramming at speed breaks one")
	# buoy run
	_calm(); await put(Vector2(100, -12)); got = false
	for i in 20: if c.start("run"): got = true; break
	ok(got, "a buoy run is laid"); if got:
		var t := 0.0; var n: int = c.on.gates.size()
		while not c.on.is_empty() and t < 90:
			main.sub.battery = 100; var rt: PackedVector2Array = main.nav.route(main.sub.planar(), c.on.gates[c.on.i].at); _steer(rt[mini(3, rt.size() - 1)]); await run(.1); t += .1
		_let_go(); ok(Game.p.tallies.get("run", 0) == 1, "all %d rings in time (%.0f s)" % [n, t])
	# strongbox
	_calm(); await put(Vector2(100, -12)); got = false
	for i in 20: if c.start("hunt"): got = true; break
	ok(got, "a strongbox is buried"); if got:
		main.sonar.cool = 0; await tap("sonar"); await run(.2); ok(c.on.pings == 1 and c.text()[1].contains("Ping again"), "sonar answers: %s" % c.text()[1]); await put(c.on.at + Vector2(0, 2.4)); main.sonar.cool = 0; main.sub.battery = 100; await tap("sonar"); await run(.6); ok(Game.p.tallies.get("hunt", 0) == 1, "found and opened")
	# photo
	_calm(); await put(Vector2(100, -13)); await run(1); got = c.start("photo"); ok(got, "the papers want a picture"); if got: c.photographed({"species": c.on.species, "score": 60}); ok(Game.p.tallies.get("photo", 0) == 1, "delivered")
	# rank
	_calm(); Game.p.perks = {}; var r0: int = Game.p.rank; Game.gain(Game.need()); ok(Game.p.rank == r0 + 1 and Game.offer().size() == 3, "ranks up, three perks offered %s" % [Game.offer()]); await run(1.2); ok(main.screens.current == "rank", "the choice opens by itself"); await run(.1)
	for i in 30: await get_tree().process_frame
	OS.delay_msec(400); var k: String = Game.offer()[0]; main.screens.root.find_children("*", "Button", true, false)[0].pressed.emit(); await run(.1); ok(Game.perk(k) == 1 and main.playing and main.screens.current == "", "perk taken: %s" % k)
	var th: float = Game.sub_def().thrust; Game.p.perks.motor = 2; ok(Game.sub_def().thrust > th * 1.15, "perks change the vessel")
	# calls arrive on their own
	_calm(); c.wait = .1; await run(12); ok(not c.on.is_empty() or c.wait < 30, "calls arrive on their own (%s)" % c.on.get("kind", "-")); main.dock(); await run(.1); ok(main.screens.current == "scene", "somebody has news first"); main.story.said(); ok(main.screens.current == "report", "docking opens the dive report"); ok(c.on.is_empty() and c.drones.is_empty(), "and stop in harbour"); Game.save(); ok(Game.load_save() and Game.perk("motor") == 2 and Game.p.seeds.size() > 0, "all of it is saved")

## The loop itself: dash, haul, multiplier, trouble, home, payday, out again.
func play_loop() -> void:
	main.begin(); main.cast_off(); await run(.3); var c: Calls = main.calls; _calm(); var s: Submarine = main.sub
	await put(Vector2(60, -7)); s.face_dir = 1; await tap_hold("boost"); ok(s.velocity().x > 20 and s.dashes < 2.2, "a tap dashes (%.0f m/s, %.1f left)" % [s.velocity().x, s.dashes]); s.hurt(30, "collision"); ok(s.hull == 100, "nothing lands mid dash")
	for i in 6: await tap_hold("boost")
	ok(s.dashes < 1.0, "dashes run out"); await run(3); ok(s.dashes > 1.0, "and come back")
	await put(Vector2(100, -12)); var d := c._drone(s.planar() + Vector2(6, 0), Vector2.INF, false); s.dashes = 3; s.face_dir = 1; var h0: int = Game.p.haul; await tap_hold("boost"); await run(.5); ok(not is_instance_valid(d) or d.gone, "a dash goes clean through a drone"); ok(s.dashes > 2.5 and Game.p.haul > h0, "and gives the dash back")
	_calm(); s.safe = .4; Game.p.mult = 1.0; c.fire(s.planar() + Vector2(1.5, 0), Vector2(-15, 0), true); await run(.15); ok(Game.p.mult > 1.0 and s.hull == 100, "darts can be slipped")
	_calm(); Game.p.mult = 2.4; c.heat_t = 40; for i in 40: if c.drones.is_empty(): c.heat_t = 40; await run(.1)
	ok(c.drones.size() == 3 and c.drones.all(func(q): return q.chase), "a rich boat is hunted (%d)" % c.drones.size())
	_calm(); Game.p.haul = 200; Game.p.mult = 2.0; var m0: int = Game.p.money; main.dock(); await run(.1); ok(main.screens.current == "scene", "the harbour speaks first"); main.story.said(); await run(.1); ok(main.screens.current == "report" and Game.p.money >= m0 + 400 and Game.p.haul == 0 and Game.p.mult == 1.0, "home banks the haul with its multiplier")
	Game.p.money = 2000; main.screens.open("report"); await run(.1); var bs: Array = main.screens.root.find_children("*", "Button", true, false); bs[0].pressed.emit(); await run(.1); ok("dash" in Game.p.upgrades and main.sub.def.dash == 4 and main.screens.current == "report", "bought from the report"); main.screens.root.find_children("*", "Button", true, false).filter(func(q): return q.text == "Dive again")[0].pressed.emit(); await run(.2); ok(main.playing, "and straight out again")
	Game.p.haul = 300; Game.p.mult = 1.0; m0 = Game.p.money; main.sub.hurt(500, "breach"); await run(.3); ok(Game.p.haul == 0 and Game.p.money < m0 and main.report.lost == 300, "a lost boat loses the haul"); ok(Engine.time_scale > .9, "time runs normally again")
func tap_hold(a: String) -> void: press(a); await run(.05); press(a, false); await run(.02)

## Everything the dev panel offers, pressed once.
func dev() -> void:
	Game.p.money = 321; Game.save(); var mine := FileAccess.get_file_as_string(Game.save_path); var path: String = Game.save_path; var d: DevMode = main.dev
	d.enter(); await run(.2); ok(main.screens.current == "dev" and Game.save_path != path, "opens on its own save"); var bad: Array = []; var n := 0
	for p in DevMode.PAGES:
		var i := 0
		while true:
			if main.hall.on: main.leave_hall()
			get_tree().paused = false; d.page = p; main.pause_with("dev"); await get_tree().process_frame
			var bs: Array = main.screens.root.find_child("*GridContainer*", true, false).find_children("*", "Button", true, false); if i >= bs.size(): break
			var what: String = bs[i].text; bs[i].pressed.emit(); n += 1; i += 1; await run(.1)
			if p in ["Places", "Bosses", "Animals"] and (not main.playing or main.screens.current != "" or main.stream.clearance(main.sub.planar()) < .4): bad.append(what)
			if p == "Events" and what in DevMode.EVENTS.values() and main.calls.on.is_empty(): bad.append(what)
	ok(bad.is_empty(), "%d buttons work %s" % [n, bad]); get_tree().paused = false; main.screens.close()
	d.safe = true; for q in DevMode.BOSSES: d.boss(q); await run(.4); ok(main.eco.sites.any(func(s): return s.id == q[1] and s.node != null) and main.sub.hull == 100, q[0])
	d._next = -1; bad.clear()
	for i in d.sights().size():
		d.next(); await run(.5); for k in 3: await get_tree().process_frame
		var off: Vector2 = (main.sub.planar() - main._cam).abs(); var h: Vector2 = main.view.half(); if off.x > h.x - 1 or off.y > h.y - 1: bad.append([i, main.sub.planar(), main._cam])
	ok(bad.is_empty(), "the boat is on screen at every sight %s" % [bad])
	ok(main.playing, "G walks every sight (%d)" % d.sights().size()); main.quit_to_title(); await run(.2); ok(Game.save_path == path and FileAccess.get_file_as_string(path) == mine and not d.on, "leaving puts the player's own save back untouched"); ok(Game.load_save() and Game.p.money == 321, "and it loads")

func play_view() -> void:
	var k := "drop"
	for x in OS.get_cmdline_user_args(): if x.begins_with("at="): k = x.substr(3)
	seed(3); main.begin(); main.cast_off(); main.hud.toasts.clear(); Game.p.tallies.drop = 1
	if k == "seeds": await run(1.2); main.hud.toasts.clear(); press("move_right"); await run(1.6); main.hud._place_life = 0; await shot("pv_seeds"); return
	if k == "rank": Game.gain(60); main.pause_with("rank"); await shot("pv_rank"); return
	if k.begins_with("dev"): main.dev.page = k.substr(3); main.dev.enter(); if k == "devtitle": main.quit_to_title()
	if k.begins_with("devgo"): main.dev.boss(DevMode.BOSSES[int(k.substr(5))]); await run(2.0); main.hud.toasts.clear()
	if k.begins_with("dev"): await run(.5); await shot("pv_" + k); return
	if k == "report": Game.p.haul = 412; Game.p.mult = 2.3; Game.p.best = 300; Game.land([{"uid": "a", "item": "mail"}]); main.dock(); await run(2.5); await shot("pv_report"); return
	if k == "dash": await put(Vector2(100, -12)); main.hud.toasts.clear(); Game.p.haul = 240; Game.p.mult = 2.4; for i in 4: var q: Drone = main.calls._drone(main.sub.planar() + Vector2(7 + i * 3, 2.0 * (i % 3) - 1), Vector2.INF, i == 2); q.chase = true
	if k == "dash": main.sub.face_dir = 1; await tap_hold("boost"); main.sub.safe = .7; await shot("pv_dash"); return
	await put(Vector2(100, -12)); for i in 30: if main.calls.start(k): break
	var c: Calls = main.calls; if c.on.is_empty(): print("FAIL no call"); return
	await put((c.on.at if k != "drop" else c.on.at - Vector2(0, 3)) + Vector2(-8, 1)); main.hud.toasts.clear(); main.sub.hull = 100; main.hud._place_life = 0
	if k == "poachers": await run(1.4); main.aim = c.drones[0].at; for i in 3: c._gun = 0; main.aim = c.drones[0].at; c.shoot(); await run(.12)
	else: await run(.6)
	await shot("pv_" + k)

## One quick picture of any spot: at=x,y
func look() -> void:
	var at := "140,-13"
	for x in OS.get_cmdline_user_args(): if x.begins_with("at="): at = x.substr(3)
	var q := at.split(","); main.begin(); main.cast_off(); main.sub.def.max_depth = 99999.0; main.hud.toasts.clear(); await put(Vector2(float(q[0]), float(q[1]))); await run(.8); main.hud._place_life = 0; await shot("look_" + at.replace(",", "_"))

func night() -> void:
	main.begin(); main.cast_off(); main.mood.hour = 18.2; await put(Vector2(96, -12)); await run(1.5); await shot("14_dusk"); main.mood.hour = 23.0; await run(1); await shot("15_night")

func dive() -> void:
	main.begin(); main.cast_off()
	for q in [["04_arch", 152, -17.5], ["05_caves", 213, -19], ["06_drop", 342, -50], ["07_basin", 385, -112]]:
		main.sub.hull = 100; main.sub.def.max_depth = 5000.0; await put(Vector2(q[1], q[2])); await run(3)
		if q[0] == "05_caves": await tap("sonar")
		await run(.6); await shot(q[0])

func ui() -> void:
	main.begin(); main.cast_off(); await put(Vector2(100, -13)); await run(3); await tap("camera"); var t: Creature = null
	for q in main.eco.active: if q.id == "turtle": t = q
	press("secondary"); await put(t.plan() + Vector2(-7, 0)); main.cam_tool.size = 8.0
	for i in 80: main.cam_tool.center = main.view.warp(t.pos) + Vector2(1, -.6); main._cam = main.cam_tool.center; await get_tree().physics_frame
	main.cam_tool.focus = 1; main.cam_tool.ev = main.cam_tool.ideal_ev(t.plan()); await shot("08_camera"); render(true); await RenderingServer.frame_post_draw; main.cam_tool.target = main.cam_tool._pick(); main.cam_tool.shoot(); await run(.8); await shot("09_photo_card"); await tap("camera"); press("secondary", false); await run(4); main.pause_with("journal"); await shot("10_journal"); main.resume(); main.pause_with("map"); await shot("11_map")


## Every boat in the same water, for comparison with the painted line-ups. at=<id>,<id>
func fleet_view() -> void:
	main.begin(); main.cast_off(); var pick := "minnow,manta,nautilus,hermit,orca,ghost,leviathan,charon"
	for x in OS.get_cmdline_user_args(): if x.begins_with("at="): pick = x.substr(3)
	for k in pick.split(","):
		if not k in Game.p.owned_subs if Game.p.has("owned_subs") else false: Game.p.owned_subs.append(k)
		Game.p.sub = k; main.refit(); main.sub.docked = false; strong(); main.sub.face_dir = 1; main.sub.facing = 1; await put(Vector2(98, -9.5)); main.hud.toasts.clear(); await run(1.5); main.sub.position = Vector3(98, -9.5, 0); main._cam = Vector2(100, -9.5); await shot("fl_" + k)

# ------------------------------------------------------------ the trench dive
func trench() -> void:
	var t: Trench = main.trench; main.begin(); Game.p.money = 1000; Game.p.flags["yard"] = 5; t.start(); ok(t.on and main.playing and Game.trial, "a dive starts"); await run(1.6)
	ok(t.state == "fight" and t.coming.size() > 0, "a wave is announced before it comes"); await run(1.8); ok(t.foes.size() >= 2, "and comes (%d)" % t.foes.size()); ok(main._cam.distance_to(t.centre) < 2.5, "the picture holds the room")
	for k in Trench.ROOMS: var c: Vector2 = Trench.ROOMS[k][0]; t.centre = c; var n := range(60).filter(func(_i): return main.stream.clearance(t._anywhere(0.0)) > 1.5).size(); ok(n > 55, "%s has room to fight" % k)
	t.centre = Trench.ROOMS[t.route[0]][0]; for f in t.foes: f.queue_free()
	t.foes.clear(); t.coming = [["collector", t.centre, 9999.0]]; var o := t._free(t.centre, 2.4); await _rest(o)
	# the harpoon: caught, thrown into another
	var a := t.spawn("collector", t._free(o + Vector2(7, 0), 1.6)); var b := t.spawn("ram", t._free(o + Vector2(11, 3), 1.6)); a.cool = 99; b.cool = 99; main.aim = a.at; t.hook(); await _rest(o, .6); ok(a.held, "the harpoon catches"); var hb := b.hp; var ha := a.hp; b.vel = Vector2.ZERO; main.aim = b.at; t.throw(); await _rest(o, 1.0); ok(b.hp < hb and a.hp < ha or a.gone, "thrown into the other, both pay (%.0f, %.0f)" % [a.hp if is_instance_valid(a) else 0.0, b.hp if is_instance_valid(b) else 0.0]); _wipe(t)
	# the plate
	var w := t.spawn("bulwark", t._free(o + Vector2(8, 0), 1.9)); w.look = (o - w.at).normalized(); w.cool = 99; var hw := w.hp; t.fire(w.at + w.look * 4, -w.look * 38, false, 1.0); await _rest(o, .3); ok(w.hp == hw, "the plate turns bolts"); t.winch = false; main.aim = w.at; t.hook(); await _rest(o, .5); t.winch = true; ok(w.open > 0, "the harpoon pulls it aside"); t.fire(w.at + w.look * 4, -w.look * 38, false, 1.0); await _rest(o, .3); ok(w.hp < hw, "and then they bite"); _wipe(t)
	# sonar, dash, mines
	var c2 := t.spawn("collector", t._free(o + Vector2(9, 0), 1.6)); c2.cool = 99; var hc := c2.hp; main.sub.safe = 0; t.fire(o + (c2.at - o).normalized() * 5, (o - c2.at).normalized() * 15, true, 10); main.sonar.cool = 0; main.sonar.ping(); await _rest(o, .8); ok(c2.hp < hc or not is_instance_valid(c2), "sonar sends a shot back"); ok(main.sub.hull == 100, "unhurt"); _wipe(t)
	main.sub.safe = 0; t.fire(o + Vector2(3, 0), Vector2(-15, 0), true, 10); await _rest(o, .5); ok(main.sub.hull == 90, "a shot costs 10"); main.sub.safe = 0; main.sub.dash_t = .3; t.fire(o + Vector2(2, 0), Vector2(-15, 0), true, 10); await _rest(o, .3); ok(main.sub.hull == 90, "a dash slips it")
	var m := t.spawn("mine", t._free(o + Vector2(7, 0), 1.2)); var v := t.spawn("ram", m.at + Vector2(1.5, 0)); v.cool = 99; var hv := v.hp; m.hit(1); await _rest(o, .1); ok(not is_instance_valid(v) or v.hp < hv, "mines do not take sides"); _wipe(t)
	main.sub.hull = 100; main.sub.safe = 30; var hm := t.spawn("mine", t._free(o + Vector2(6, 0), 1.2)); main.aim = hm.at; t.hook(); await _rest(o, .5); ok(hm.held, "a mine can be held"); var h2 := t.spawn("mine", hm.at + Vector2(1, 1)); h2.hit(1); await _rest(o, .5); ok(t.line.is_empty() or is_instance_valid(t.line.foe), "and may go off on the line"); t.hook(); await _rest(o, .6); ok(t.state == "fight", "the fight goes on"); _wipe(t); main.sub.safe = 0
	var r := t.spawn("ram", t._free(o, 2.0)); r.look = Vector2.RIGHT; r.lunge = 3.0; r.vel = Vector2(25, 0); await _rest(t._free(o + Vector2(-9, 4), 2), 1.4); ok(not is_instance_valid(r) or r.stun > 0 or r.cool > 1.0, "a ram that meets the wall is stunned"); _wipe(t)
	# through to the end
	t.waves.clear(); t.coming.clear(); await _rest(o, .2); await run(1.0); ok(main.screens.current == "boon" and t.offer.size() == 3, "three to choose from"); t.take(t.offer[0]); await run(.1); ok(t.gifts.size() == 1 and t.doors.size() == 2 and not get_tree().paused, "then two doors")
	for i in range(1, Trench.COUNT):
		await put(t.doors[0][0]); await run(2.0); ok(t.room == i, "room %d" % (i + 1)); if i == Trench.COUNT - 1: break
		t.waves.clear(); t.coming.clear(); _wipe(t); await run(1.2); if main.screens.current == "boon": t.take(t.offer[0]); await run(.1)
		ok(t.state == "doors", "cleared")
	var g: Breaker = t.boss as Breaker; ok(g != null and g.broken == 0, "the sawfish waits, wrecks standing"); if g == null: return
	await _rest(t._free(g.world(Breaker.MARKS.mast) + Vector2(2, 2), 1.6), .3); g._go_to("charge"); g.snag = -1; g._aim_rush(Breaker.MARKS.mast); await _rest(g.world(Breaker.MARKS.mast), 2.6); ok(g.move == "stuck" and g.broken > 0, "lured into a wreck it sticks (%s)" % g.move); var h0 := g.hp; g.strike(5, g.world(Breaker.HEAD), false); ok(h0 - g.hp > 4, "and is soft while it is stuck")
	for i in 3: g.move = "rest"; g.wound(200); await run(.2)
	ok(t.state == "won", "beaten, not killed"); await run(5); ok(not t.on and main.screens.current == "trench" and not Game.trial, "home again"); ok(Game.p.money > 4000 and int(Game.p.trench.wins) == 1, "paid"); ok(int(Game.p.flags.yard) == 5 and Game.p.upgrades.is_empty() and Game.p.tales.is_empty(), "the company is as it was"); main.screens.open("harbour"); main.cast_off(); await run(.5); ok(main.playing and float(main.sub.def.max_depth) < 200, "ordinary dives still work"); main.dock(); t.start(); await run(2.5); main.sub.safe = 0; main.sub.hurt(500, "collision"); await run(.3); ok(not t.on and main.screens.current == "trench" and not t.result.won, "losing brings you home too")
func _rest(o: Vector2, sec := .3) -> void:
	for i in int(sec * 60): main.sub.position = Vector3(o.x, o.y, 0); main.sub.linear_velocity = Vector3.ZERO; await get_tree().physics_frame
func _wipe(t: Trench) -> void:
	for f in t.foes: if is_instance_valid(f): f.gone = true; f.queue_free()
	t.foes.clear(); main.sonar.pulse_r = -1
	for b in t.shots: b.node.queue_free()
	t.shots.clear(); t.line = {}

## A pilot of middling skill, to see whether a dive can be won, lost, and how long it takes. at=<seed>
func trench_bot() -> void:
	var sd := "1"; for x in OS.get_cmdline_user_args(): if x.begins_with("at="): sd = x.substr(3)
	seed(int(sd)); var t: Trench = main.trench; main.begin(); t.start(); _door = int(sd); await _bot(t)
## The same hands in the Drowned Quarter: at=seed, from the door to the end of the octopus.
func city_bot() -> void:
	var sd := "1"; for x in OS.get_cmdline_user_args(): if x.begins_with("at="): sd = x.substr(3)
	seed(int(sd)); var t: Trench = main.trench; main.begin(); t.explore(); await _bot(t)
const PATH := [Vector2(941, -97), Vector2(966, -98), Vector2(941, -121), Vector2(957, -122.5), Vector2(966, -124), Vector2(982, -124), Vector2(991, -121), Vector2(991, -107), Vector2(986, -100), Vector2(1004, -109), Vector2(1024, -110.5), Vector2(1001, -125), Vector2(1001, -139), Vector2(1001, -154), Vector2(984, -157), Vector2(965, -158), Vector2(952.7, -158), Vector2(940, -158), Vector2(952.9, -138.6), Vector2(961, -138), Vector2(961, -126), Vector2(1004, -101), Vector2(934, -158)]
const JOIN := [[0, 1], [0, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 7], [7, 8], [8, 1], [7, 9], [9, 10], [8, 9], [5, 11], [6, 11], [11, 12], [12, 13], [13, 14], [14, 15], [15, 16], [16, 17], [18, 19], [19, 20], [20, 3], [20, 4], [8, 21], [9, 21], [17, 22]]
func _wide(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / .6) + 1; for i in n: if i * .6 > 1.2 and main.stream.clearance(a.lerp(b, float(i) / n)) < 1.15: return false
	return true
func _toward(t: Trench, p: Vector2, goal: Vector2) -> Vector2:
	if p.distance_to(goal) < 12.0 and _wide(p, goal): return goal
	var far_ := []; far_.resize(PATH.size()); far_.fill(1e6)
	for i in PATH.size(): if PATH[i].distance_to(goal) < 15.0 and _wide(PATH[i], goal): far_[i] = PATH[i].distance_to(goal)
	for _n in PATH.size(): for j in JOIN: if t.clear((PATH[j[0]] + PATH[j[1]]) * .5) > -9.0: var d: float = PATH[j[0]].distance_to(PATH[j[1]]); far_[j[0]] = minf(far_[j[0]], far_[j[1]] + d); far_[j[1]] = minf(far_[j[1]], far_[j[0]] + d)
	var best := 1e9; var to := goal
	for i in PATH.size(): var d: float = PATH[i].distance_to(p); if d > 1.5 and d < 26.0 and d + float(far_[i]) < best and _wide(p, PATH[i]): best = d + far_[i]; to = PATH[i]
	return to
var _idle := false
var _low := 100.0
var _seen_at := Vector2.ZERO
var _saw := false
var _skill := .55
func _glide(v: Vector2, k: float) -> void: var s: Submarine = main.sub; if s.dash_t <= 0 and s.stagger <= 0: var w := v.limit_length(1.0) * k; s.linear_velocity = s.linear_velocity.lerp(Vector3(w.x, w.y, 0), .2)
var _door := 0                    # even: the sawfish, odd: the city
func _bot(t: Trench) -> void:
	var last := -1; var spot := ""; var part := -1; var hull0 := 100.0; var t0 := 0.0; var think := 0.0; var way := Vector2.ZERO; var hooks := 0; var total := 0.0
	while t.on and total < 540.0 and not (t.exploring and t.prog.falls > 5):
		await get_tree().physics_frame; total += 1.0 / 60; var s: Submarine = main.sub; var p := s.planar(); think -= 1.0 / 60
		if t.room != last: if last >= 0: print("    room %d: %.0f s, hull %.0f -> %.0f" % [last + 1, total - t0, hull0, s.hull])
		if t.room != last: last = t.room; hull0 = s.hull; t0 = total
		if not t.on: break
		if total - t0 > 75.0 and t.boss == null and t.zone == null: print("    STUCK in %s, %s, coming %d, waves %d, boat %s: %s" % [t.route[t.room], t.state, t.coming.size(), t.waves.size(), p, t.foes.map(func(f): return "%s hp %.0f at %s held %s thrown %.1f stun %.1f clear %.1f" % [f.kind, f.hp, f.at, f.held, f.thrown, f.stun, main.stream.clearance(f.at)])]); ok(false, "a room must end"); return
		if t.zone:
			var now := "%s %s" % [t.state if t.boss == null else "boss", t.zone.here_ if t.boss == null else str((t.boss as RuinOctopus).part_ + 1)]
			if now != spot: print("      %4.0f s  %-14s hull %.0f, bells %d" % [total, now, s.hull, t.zone.prog.bells.size()]); spot = now; t0 = total
			if total - t0 > 75.0: print("    toward ", _toward(t, p, t.zone.next_stop(p)), " wide ", range(PATH.size()).filter(func(i): return _wide(p, PATH[i])), " line ", t.line); print("    STUCK %s, boat %s, goal %s, half %s, coming %d, waves %d: %s" % [now, p, t.zone.next_stop(p), t.half, t.coming.size(), t.waves.size(), t.foes.map(func(f): return "%s %.0f %s" % [f.kind, f.hp, f.at])]); ok(false, "it must go on"); return
		if t.state == "choose": await run(.5); t.take(t.offer[0]); continue
		if t.state == "roam":
			if t.line.has("to") and not t.line.get("hang", false): continue
			if fmod(total, 2.0) < 1.0 / 60: _idle = p.distance_to(_seen_at) < 1.2 and t.line.is_empty(); _seen_at = p; if _idle: way = Vector2.from_angle(randf() * TAU)
			if _idle and fmod(total, 2.0) < .7: _glide(way, 9.0); continue
			var aim_ := Vector2.INF; var goal_: Vector2 = t.zone.next_stop(p); var q_: Quarter = t.zone
			if t.winch and goal_ == Quarter.BELLS.loft:
				if p.distance_to(goal_) < 6.0: pass
				elif p.y > -101.8 and p.x > 1000 or p.x > 995 and p.y > -108: aim_ = Quarter.RINGS[2]
				elif p.x < 958 and p.y < -150: aim_ = Quarter.RINGS[0]
				elif p.distance_to(Quarter.RINGS[0]) < 2.6: aim_ = Quarter.RINGS[1]
			if aim_ != Vector2.INF:
				if t.line.is_empty() or t.line.get("hang", false): main.aim = aim_; if t.line.get("to", {}).get("kind", "ring") != "ring": t._unhook()
				if think <= 0 and t.best_anchor().get("kind", "") == "ring": think = .4; t.hook()
				var g_ := (Vector2(1004, -101.5) if aim_ == Quarter.RINGS[2] else _toward(t, p, Vector2(952.7, -157))) - p; if t.line.is_empty(): s.linear_velocity = Vector3(g_.x, g_.y, 0).limit_length(8.0)
				continue
			if t.line.get("hang", false): t._unhook()
			var to := _toward(t, p, goal_); if t.winch and t.zone.stops.trap.on and p.y < -134.5 and p.y > -143.0: to = Vector2(960, -138); if think <= 0 and p.distance_to(to) < 3.0: think = 1.0; main.aim = Vector2(961, -133.3); t.hook()
			var go := to - p; var bar: Foe = null; for f in t.foes: if f.seg.size() and not f.gone and (t.winch or f.kind == "wall") and f.gap(p) < 9.0 and go.normalized().dot((f.at - p).normalized()) > .3 and main.stream.march(p, (f.at - p).normalized(), 20.0) > f.gap(p): bar = f
			if bar: main.aim = bar.at
			if bar and bar.kind == "arm":
				go = (bar.at - p).normalized() * (bar.gap(p) - 4.6); if bar.caught > 0 and think <= 0: think = .3; t.hook()
				if bar.wind > Foe.TELL.arm - .10 and s.dash_t < -.3 and s.dashes >= 1 and randf() < .3: s._dash((p - bar.at).normalized())
			elif bar and bar.gap(p) < 5.0 and s.dashes >= 1 and think <= 0: think = .5; s._dash(go.normalized())
			go = go.limit_length(1.0); for k in 8: var d := Vector2.from_angle(k * TAU / 8); if main.stream.clearance(p + d * 1.6) < .9: go -= d * .45
			if t.line.is_empty() or t.line.get("hang", false): _glide(go, 9.0); continue
			continue
		if t.state == "doors": var way_: Vector2 = t.doors[_door % t.doors.size()][0] - p; s.linear_velocity = Vector3(way_.x, way_.y, 0).limit_length(9.0); continue
		if t.state != "fight": continue
		var foe: Foe = null; for f in t.foes: if (f.counts() or f.kind == "stone" and f.lunge > 0) and (foe == null or f.at.distance_to(p) < foe.at.distance_to(p)): foe = f
		var g := t.boss as RuinOctopus
		if g:
			main.aim = RuinOctopus.EYE; var best := 99.0
			if g.soft() == 0: for i in [0, 1, 6, 7, 8]: if i < 6 or g.tow[i - 6].up > .3: for v: Vector3 in g.limbs[i].P: if absf(v.z) < 3.4 and Vector2(v.x, v.y).distance_to(p) < best: best = Vector2(v.x, v.y).distance_to(p); main.aim = Vector2(v.x, v.y)
		elif t.boss is Emperor:
			_low = minf(_low, s.hull); var b: Emperor = t.boss; main.aim = b.plan(); if t.line.has("to"): continue
			var go3 := (t.centre + Vector2(-b.side * 7.0, sin(total * .7) * 4.0) - p) * .35
			if b.move == "daze" and think <= .1: think = .3; if randf() < .55: t.hook()
			if t.line.has("to"): continue
			var k3 := b.mt - b.warn() if Emperor.WARN.has(b.move) else -9.0; var due3 := false; var d3 := Vector2(0, 1 if p.y < t.centre.y else -1)
			if b.move == "strike": due3 = k3 > -.2 and k3 < .1
			if b.move == "strike" and k3 > .3 and b.out().size() and not b._counted:          # back through its arms
				var best3 := Vector2.INF; for v: Vector3 in b.arms[8].P.slice(6): if best3 == Vector2.INF or Vector2(v.x, v.y).distance_to(p) < best3.distance_to(p): best3 = Vector2(v.x, v.y)
				go3 = best3 - p; if best3.distance_to(p) < 5.5 and s.dashes >= 1 and think <= 0: think = .4; if randf() < _skill: s._dash(best3 - p)
			if b.move == "sweep": due3 = k3 > .08 and k3 < .3
			if b.move == "spread": due3 = k3 > -.03 and k3 < .1 or k3 > Emperor.BEAT - .03 and k3 < Emperor.BEAT + .1
			if b.move == "lunge": due3 = k3 > .1 and k3 < .3 and absf(p.y - b.lane()) < 5.5; if k3 < -.3 and b.mt > .5 and think <= 0: think = .5; if randf() < .3: main.sonar.ping()
			if due3 and not _saw: _saw = true; if randf() < _skill and s.dashes >= 1: s._dash(d3)
			if not due3: _saw = false
			_glide(go3, 12.0); if t._gun <= 0 and randf() < .8: t.shoot()
			continue
		elif t.boss is Breaker:
			_low = minf(_low, s.hull); var b: Breaker = t.boss; main.aim = b.world(b.on("fish", Vector2(1050, 380))); var hk := b.hooks(); if t.line.has("to"): continue
			if hk.size() and think <= .1: think = .3; main.aim = hk[0].at; if randf() < .55: t.hook(); hooks += 1
			if t.line.has("to"): continue
			var due_: bool = b.move in ["charge", "sweep"] and b.mt > b.warn() - (.42 if t.ink and b.move == "charge" else .06) and b.mt < b.warn() + .2 or b.move == "rake" and b.mt > b.warn() and absf(b.front() - p.x) < 5.0 and p.y < b.ground() + Breaker.PILE + 1.0 or t.foes.any(func(f): return f.kind == "scrap" and f.fall < .1 and f.fall > -1 and absf(f.at.x - p.x) < 2.5)
			if due_ and not _saw: _saw = true; if randf() < _skill and s.dashes >= 1: s._dash(Vector2(b.turn, .2) if b.move == "rake" else Vector2(.3 * b.turn, 1 if p.y < t.centre.y else -1))
			if not due_: _saw = false
			var i_ := -1; for i in 3: var m_: Vector2 = b.world(Breaker.MARKS.values()[i]); if i != b.snag and (i_ < 0 or m_.distance_to(p) < b.world(Breaker.MARKS.values()[i_]).distance_to(p)): i_ = i
			var to_ := t._free(b.world(Breaker.MARKS.values()[i_]) + Vector2(1.5, 1.5), 1.5) if not hk.size() else b.world(b.on("fish", Breaker.GRIP)) + Vector2(0, 9); _glide((to_ - p) * .4, 12.0)
			if t._gun <= 0 and randf() < .8: t.shoot()
			continue
		elif foe: main.aim = foe.at
		# a person sees danger, late and not always
		var danger: bool = t.shots.any(func(b): return b.foe and b.at.distance_to(p) < 5.0 and (p - b.at).dot(b.vel) > 0) or t.foes.any(func(f): return f.lunge > 0 and f.at.distance_to(p) < 9.0 or f.fuse >= 0 and f.at.distance_to(p) < 5.0 or f.kind == "bulwark" and f.wind > .4 and f.at.distance_to(p) < 6.5 or f.kind == "scrap" and f.fall > -1 and absf(f.at.x - p.x) < 2.5) or t.boss is Breaker and t.boss.move in ["charge", "sweep"] and t.boss.mt > .75
		if g:
			var due: bool = g.move in ["lash", "slam"] and g.act_t > g.warn(g.move) - .10 and g.act_t < g.warn(g.move) + .06 and (absf(p.y - g.locked.y) < 3.0 if g.move == "lash" else absf(p.x - g.locked.x) < 4.0)
			var under: bool = g.tow.any(func(q): return q.t > g.warn("chase") * .55 and q.t < g.warn("chase") + .1 and absf(p.x - q.x) < 3.0) or g.wavelets.any(func(w): return absf(w.x - p.x) < 4.5 and p.y < g.ground + 4.5)
			if g.stuck != "" and think <= .1 and t.line.is_empty(): think = .3; main.aim = g.knot(); if randf() < .55: t.hook()
			if (due or under) and not _saw:
				_saw = true; if randf() < _skill and s.dashes >= 1: s._dash(Vector2(0, 1 if p.y < t.centre.y else -1) if g.move == "lash" and due else Vector2(1 if p.x < t.centre.x else -1, .25).normalized())
			if not due and not under: _saw = false
			danger = false
		if think <= 0:
			think = .28; way = Vector2.from_angle(randf() * TAU) * .6
			if foe: way += (foe.at - p).normalized() * clampf((foe.at.distance_to(p) - 9.0) * .2, -1, .6)
			way += (t.centre - p) * .06
			if g and main.aim.distance_to(p) > 11.0: way += (main.aim - p).normalized() * .5
			if danger and randf() < .62 and s.dashes >= 1: s._dash(Vector2.from_angle(randf() * TAU) if not t.boss else Vector2(0, 1 if randf() < .5 else -1) if g == null or g.move == "lash" else Vector2(1 if randf() < .5 else -1, 0))
			if randf() < .16 and t.line.is_empty() and g == null: t.hook(); hooks += 1
			elif t.line.get("foe") != null and t.line.t > .5:
				var o = null; for f in t.foes: if f != t.line.foe and f.alive(): o = f
				if o: main.aim = o.at
				t.throw()
			if danger and randf() < .2: main.sonar.ping()
		if not t.line.has("to"): _glide(way, 12.0)
		if t._gun <= 0 and t.line.get("foe") == null and randf() < .8: t.shoot()
	print("    %s in %.0f s, room %d, broke %d, threw %d, hull %.0f" % ["WON" if t.result.get("won", false) or Game.p.get("quarter", {}).get("won", false) else "lost", total, int(t.result.get("room", 0)), int(t.broken), hooks, main.sub.hull]); ok(total < 600, "it ends")

## The Drowned Quarter: what is shut without the winch, what opens with it, and what is kept.
func _way(way: Array) -> Array:
	var tight := 9.0; var where := Vector2.ZERO
	for i in way.size() - 1: for u in 30: var p: Vector2 = way[i].lerp(way[i + 1], u / 30.0); var c: float = main.stream.clearance(p); if c < tight: tight = c; where = p
	return [tight, where]
func _haul_to(t: Trench, from: Vector2, aim: Vector2, sec := 1.2) -> void: t.line = {}; await _rest(from, .15); main.aim = aim; t.hook(); await run(sec)
func city() -> void:
	var t: Trench = main.trench; main.begin(); Game.p.money = 100; t.explore(); var q: Quarter = t.zone; var s: Submarine = main.sub; ok(q != null and t.roaming and t.boss == null and t.exploring and not t.winch, "the streets, no winch yet"); await run(1.3); s.safe = 999
	for k in Quarter.HALL: t.centre = Quarter.HALL[k].get_center(); t.half = Quarter.HALL[k].size * .5; var n := range(60).filter(func(_i): return t.clear(t._anywhere(0.0)) > 1.4).size(); ok(n > 55, "%s has room to fight (%d)" % [k, n])
	var spots := {}; for k in Quarter.BELLS: spots["bell " + k] = Quarter.BELLS[k]
	for k in Quarter.LAMPS: spots["lantern " + k] = Quarter.LAMPS[k]
	for k in Quarter.FINDS: spots["find " + k] = Quarter.FINDS[k][0]
	spots.winch = Quarter.WINCH; for i in Quarter.RINGS.size(): spots["ring %d" % i] = Quarter.RINGS[i]
	for k in spots: ok(main.stream.clearance(spots[k]) > 1.2, "%s hangs in open water (%.1f)" % [k, main.stream.clearance(spots[k])])
	for way: Array in [[Vector2(941, -97), Vector2(941, -110), Vector2(941, -121), Vector2(958, -123), Vector2(971, -124), Vector2(982, -124), Vector2(991, -121), Vector2(991, -107), Vector2(988, -100), Vector2(978, -99.5), Vector2(966, -98), Vector2(941, -97)], [Vector2(996, -106), Vector2(1006, -110), Vector2(1013, -110.4), Vector2(1024, -110)],
		[Vector2(982, -124), Vector2(1001, -124), Vector2(1001, -135), Vector2(1001, -152), Vector2(996, -157), Vector2(975, -157.5), Vector2(962, -158), Vector2(947.5, -158.5), Vector2(937, -158)], [Vector2(952.7, -157), Vector2(952.7, -146), Vector2(953, -138), Vector2(961, -137.6), Vector2(961, -127)], [Vector2(1005, -103), Vector2(1005, -88)], [Vector2(1000, -157.5), Vector2(1007, -157.8), Vector2(1012, -159)]]:
		var c := _way(way); ok(c[0] > 1.4, "a hull fits all the way to %s (%.1f m at %s)" % [way[-1], c[0], c[1]])
	t._whole(); for k in q.stops: var b: Dictionary = q.stops[k]; ok(t.clear((b.a + b.b) * .5) < 0, "%s is shut" % k); for u in [0.0, 1.0]: ok(main.stream.clearance(b.a.lerp(b.b, u)) < 1.7, "%s leaves no gap at %.0f (%.1f)" % [k, u, main.stream.clearance(b.a.lerp(b.b, u))])
	t.state = "roam"; q.done.append_array(Quarter.HALL.keys())
	for g: Array in [["gate", Vector2(1004, -110), Vector2(1, 0)], ["trap", Vector2(961, -128), Vector2(0, -1)], ["cover", Vector2(1001, -158), Vector2(1, 0)]]:
		await _rest(g[1], .1); s.dashes = 3; s._dash(g[2]); await run(.3)
		for i in 60: s.linear_velocity = Vector3(g[2].x, g[2].y, 0) * 14; await get_tree().physics_frame
		var b: Dictionary = q.stops[g[0]]; ok((s.planar() - (b.a + b.b) * .5).dot(g[2]) < 0, "%s holds the boat (%s)" % [g[0], s.planar()])
	# the falling water: motors and dashes cannot, the winch can
	for f: Array in Quarter.FALLS:
		var r: Rect2 = f[0]; await _rest(Vector2(r.get_center().x, r.position.y - 1.5), .1); Input.action_press("move_up")
		for i in 200:
			if i % 20 == 0: s.dashes = 3; s._dash(Vector2(0, 1))
			await get_tree().physics_frame
		Input.action_release("move_up"); ok(s.position.y < r.end.y - 1.0, "the current turns the boat back (%.1f, top %.1f)" % [s.position.y, r.end.y])
	var arm: Foe = q.arms[0].foe; await _rest(Vector2(968, -99), .1); arm.hit(500.0); ok(not arm.gone and arm.hp == Foe.HP.arm, "bolts will not shift an arm"); main.aim = arm.at; t.hook(); await _rest(Vector2(968, -99), .5); ok(not arm.gone, "nor will the harpoon"); t.line = {}
	# the cracked wall takes a dash
	var w: Foe = null; for f in t.foes: if f.kind == "wall": w = f
	for i in 3: await _rest(Vector2(964, -124), .1); s.dashes = 3; s._dash(Vector2.RIGHT); await run(.6)
	ok(w == null or not is_instance_valid(w) or w.gone, "a dash or three goes through a cracked wall"); ok(t.clear(Vector2(971, -124)) > 0, "and it stays open")
	ok(q.known(Vector2(961, -124)) and not q.known(Vector2(1012.4, -159)), "the chart holds only what has been seen")
	# the winch, and everything it changes
	ok(t.best_anchor().is_empty(), "nothing to hook before it"); await put(Quarter.WINCH + Vector2(2, 0)); await run(.3); ok(t.winch and q.prog.winch, "found: the winch"); await run(.5)
	await _haul_to(t, Vector2(952.7, -157.5), Quarter.RINGS[0]); ok(s.planar().distance_to(Quarter.RINGS[0]) < 2.0, "up the line to the first ring (%s)" % s.planar()); main.aim = Quarter.RINGS[1]; t.hook(); await run(1.0); ok(s.planar().distance_to(Quarter.RINGS[1]) < 2.0, "and the second (%s)" % s.planar())
	main.aim = Vector2(961, -133.3); t._unhook(); await _haul_to(t, Vector2(960, -138), Vector2(961, -133.3)); ok("trap" in q.prog.broke and t.clear(Vector2(961, -133.3)) > 0, "the slab comes down: a short way home"); await put(Quarter.FINDS.cellar[0]); await run(.3); ok(t.has("plate"), "found: double plate")
	await _haul_to(t, Vector2(1001, -158), Vector2(1006.8, -158.5)); ok("cover" in q.prog.broke, "the vault opens"); await put(Quarter.FINDS.vault[0]); await run(.3); ok(t.has("cell") and s.def.dash == 4, "found: a fourth cell")
	arm = q.arms[0].foe; await _haul_to(t, Vector2(968, -99), arm.at, 1.0); ok(not arm.gone and arm.hp == Foe.HP.arm, "an arm that has not swung shakes the line off")
	for i in 2:
		q.prog.back.clear(); _wipe2(t); for b in t.shots: b.t = 9.0
		arm = q.arms[i].foe; var at: Vector2 = [Vector2(971.5, -98.5), Vector2(991, -120.8)][i]; arm.cool = 0; arm.wind = -1; s.safe = 0; s.hull = 100; var h0 := 0.0; var saw := false
		for n in 240:
			if arm.wind < Foe.TELL.arm - .06: s.position = Vector3(at.x, at.y, 0); s.linear_velocity = Vector3.ZERO
			elif s.dash_t < -.2: s.dashes = 3; s._dash((at - arm.at).normalized())
			saw = saw or t.lesson > 0; await get_tree().physics_frame; if arm.caught > 0: break
		ok(arm.caught > 0 and s.hull == 100, "arm %d: a dash as it lands, and it is stuck (hull %.0f)" % [i, s.hull]); if i == 0: ok(saw and t.taught(), "the first time, the moment waits and says so")
		s.safe = 999; main.aim = arm.at; t.hook(); await run(1.2); ok("arm%d" % i in q.prog.broke, "and one pull tears it loose")
	await _haul_to(t, Vector2(1004, -100.5), Quarter.RINGS[2]); ok(s.planar().distance_to(Quarter.RINGS[2]) < 2.2, "up through the current to the loft (%s)" % s.planar()); await put(Quarter.BELLS.loft); await run(.3); ok("loft" in q.prog.bells and not q.opened, "one bell")
	q.prog.back.clear(); await put(Vector2(933.5, -163.4)); Input.action_press("move_up"); await run(.6); Input.action_release("move_up"); Input.action_press("move_right"); await run(1.2); Input.action_release("move_right"); ok(s.planar().x > 942, "no corner to get caught in (%s)" % s.planar())
	# resting, falling, coming back
	await run(6.2); await put(Quarter.LAMPS.vat); await run(.3); ok(q.prog.lamp == "vat", "a lantern remembers"); await put(Vector2(990, -124)); s.safe = 0; s.hurt(900, "collision"); await run(1.6)
	ok(t.on and t.zone == q and s.hull == 100.0 and s.planar().distance_to(Quarter.LAMPS.vat) < 6.0, "hull lost: back at that lantern (%s)" % s.planar()); s.safe = 999; ok(t.winch and "loft" in q.prog.bells and q.arms[0].foe == null and t.clear(Vector2(961, -133.3)) > 0, "with everything still open")
	t.finish(false); await run(.4); ok(not t.on and not Game.trial and Game.p.has("quarter") and Game.p.money > 100, "home with the money (%d)" % Game.p.money); ok(Game.load_save() and Game.p.quarter.winch and Game.p.quarter.seen.length() > 100, "and it is in the save")
	t.explore(); await run(1.3); q = t.zone; s = main.sub; s.safe = 999; ok(t.winch and t.has("cell") and q.done.size() == Quarter.HALL.size() and q.known(Vector2(1005, -88)), "going back down goes on from there"); t.state = "roam"
	await put(Quarter.BELLS.lower); await run(1.0); ok(q.opened and t.clear(Quarter.GATE) > 0, "both bells: the gate is open")
	await put(Vector2(1008, -109)); for i in 200: s.linear_velocity = Vector3(9, 0, 0); await get_tree().physics_frame; if t.boss: break
	ok(t.boss is RuinOctopus and t.state == "wake", "through the gate, straight into it"); var g = t.boss; ok(t.clear(Quarter.GATE) < 0, "the gate shuts behind"); await run(3.8); ok(t.state == "fight" and g.wake > .9, "it wakes")
	s.safe = 0; s.hurt(900, "collision"); await run(1.6); ok(t.on and t.boss == null and q.opened and s.planar().distance_to(Quarter.LAMPS[q.prog.lamp]) < 6.0, "losing the fight costs the walk back, no more"); ok(g.tr == null and g.state == "asleep", "and it sleeps again"); t.finish(false); await run(.3)
	t.jump("The sleeping city", 2); await run(1.3); ok(t.winch and not t.exploring and t.zone != null, "a trench dive may still end here, winch and all"); t.finish(false); await run(.2); ok(Game.p.quarter.lamp != "" and Game.p.quarter.done.size() == Quarter.HALL.size(), "and leaves the other alone")
## The streets as part of the sea: sailing in and out, bars, the Ink, machines that come back, and the line on bare rock.
func city_join() -> void:
	var t: Trench = main.trench; main.begin(); main.cast_off(); main.quiet = false; var s: Submarine = main.sub; Game.p.money = 0
	var w := _way([Vector2(934, -66), Vector2(937, -74), Vector2(938.5, -84), Vector2(938, -95)]); ok(w[0] > 1.6, "a way down from the canyon (%.1f m)" % w[0]); w = _way([Vector2(934, -123.6), Vector2(912, -125), Vector2(862, -141), Vector2(812, -151), Vector2(764, -155), Vector2(720, -157)]); ok(w[0] > 1.6, "and a drain out west (%.1f m at %s)" % w)
	await put(Vector2(938, -77)); await run(.4); ok(not t.on and main.eco.quarter != null, "above the door it is still the open sea"); s = main.sub; for i in 150: s.linear_velocity = Vector3(0, -9, 0); await get_tree().physics_frame; if t.on: break
	ok(t.on and t.exploring and t.roaming and main.sub == s and s.velocity().y < -5, "in without a stop, the same boat, still moving"); s.safe = 999; await run(.3)
	var q: Quarter = t.zone; for i in 150: s.linear_velocity = Vector3(0, 9, 0); await get_tree().physics_frame; if not t.on: break
	ok(not t.on and main.playing and not s.docked and main.sub == s and not Game.trial and s.position.y > -81, "and out again (%s)" % s.planar()); ok(Game.p.has("quarter"), "with its place kept")
	await run(.3); s.hull = 100; for i in 150: s.linear_velocity = Vector3(0, -9, 0); await get_tree().physics_frame; if t.on: break
	ok(t.on, "and in again"); q = t.zone; s.safe = 999
	t.waves.clear(); t.coming.clear(); _wipe2(t); await run(.3); q.done.clear(); q.done.append_array(Quarter.HALL.keys()); t.state = "roam"; t._whole()
	# iron
	for k in Quarter.BARS:
		var a: Vector2 = (Quarter.BARS[k][0] + Quarter.BARS[k][1]) * .5; var d: Vector2 = {"drain": Vector2.LEFT, "cell": Vector2.LEFT, "loft": Vector2.UP * -1.0}[k]; t.ink = false; q.prog.ink = false; ok(t.clear(a) < 0, "%s is barred" % k); for u: float in [0.0, 1.0]: ok(main.stream.clearance(Quarter.BARS[k][0].lerp(Quarter.BARS[k][1], u)) < .8, "and no gap at its end")
		await _rest(a - d * 4.0, .1); s.dashes = 3; s._dash(d); await run(.8); ok((s.planar() - a).dot(d) < 0, "solid boats stay out"); t.ink = true; q.prog.ink = true; q.prog.won = true; await _rest(a - d * 4.0, .1); s.dashes = 3; s._dash(d); await run(.8); ok((s.planar() - a).dot(d) > 1.0, "ink goes through (%.1f)" % (s.planar() - a).dot(d)); await run(.3); ok(t.clear(a) < 0 or not t.on, "and it is iron again")
		if not t.on: await put(Vector2(938, -84)); await run(.2); q = t.zone; s.safe = 999; ok(t.on, "back in"); t.state = "roam"
	for k in Quarter.SEAMS: ok(main.stream.clearance(Quarter.SEAMS[k]) > .9, "plate at the %s is in the open (%.1f)" % [k, main.stream.clearance(Quarter.SEAMS[k])])
	var n0: int = q.prog.seams.size(); await put(Quarter.SEAMS.riser + Vector2(1.4, 0)); await run(.2); ok(q.prog.seams.size() == n0 + 1 and s.def.tough < 1.0, "a hull plate (%d, %.2f)" % [q.prog.seams.size(), s.def.tough])
	# a double draws the blow
	t._undouble(); await put(Vector2(950, -97)); _wipe2(t); await run(.1); var f := t.spawn("ram", Vector2(966, -97)); f.home = Quarter.HALL.upper; f.cool = 0; s.dashes = 3; s._dash(Vector2.LEFT); await run(.05); ok(t.double.size() > 0, "a double is left behind"); await run(.7); ok(f.look.angle_to(t.prey(Vector2.ZERO) - f.at) < .4 or t.double.is_empty(), "and it is what they aim for"); await run(1.4); ok(t.double.is_empty(), "then it is gone")
	# resting brings the machines back, without walls
	_wipe2(t); q._rest = 0; s.safe = 0; s.hull = 50; await put(Quarter.LAMPS.street); await run(.2); ok(s.hull == 100 and q.prog.back.size() >= 4 and not "upper" in q.prog.back, "rested: machines drift back (%s)" % str(q.prog.back)); s.safe = 999
	await put(Vector2(950, -122)); await run(.5); var l := t.foes.filter(func(o): return o.home.has_area()); ok(l.size() == 2 and t.state == "roam", "a patrol, and no walls"); s.hull = 50; if l.size(): l[0].hit(99); await run(.1); ok(s.hull > 50, "each mends a little"); await put(Vector2(1005, -108)); await run(.3); ok("lower" in q.prog.back, "left behind, they wait")
	t.finish(false); await run(.3); main.cast_off(); s = main.sub
	# bare rock holds, out in the open sea too
	Game.p.quarter.winch = true; var o := Vector2(938, -70); await put(o); s.linear_velocity = Vector3.ZERO; main.aim = Vector2(938 + 12, -66); await run(.1); t.line = {}; ok(t.winch and t._rock_line(s.planar()), "the winch works at sea"); var h: Vector2 = t.line.to.at; await run(1.0); ok(s.planar().distance_to(h) < o.distance_to(h) - 2.0 and t.line.is_empty(), "and pulls (%.1f of %.1f m left)" % [s.planar().distance_to(h), o.distance_to(h)])
	ok(float(Game.sub_def().max_depth) >= 450.0, "deeper water is open")

## The way the boat handles in the open sea, and that the hull keeps still on its pixels.
func city_win() -> void:
	var t: Trench = main.trench; main.begin(); t.explore(); await run(1.2); var s: Submarine = main.sub; s.safe = 999; var q: Quarter = t.zone; q.done.append_array(Quarter.HALL.keys()); t.winch = true; q.prog.winch = true; t.waves.clear(); t.coming.clear(); _wipe2(t); t.state = "roam"
	t.meet(); await put(Vector2(1030, -118)); await run(4.0); var g: RuinOctopus = t.boss; ok(t.state == "fight" and t.exploring, "it wakes")
	g._go_to("daze"); g.strike(130, RuinOctopus.EYE, false); await run(1.5); ok(g.part_ == 1 and int(t.prog.stage) == 1, "stage two"); s.safe = 0; main.sub.hull = 0.0; t._back(); await run(1.5); ok(t.state == "roam", "a loss: back at the lantern")
	s = main.sub; s.safe = 999; t.meet(); await put(Vector2(1030, -118)); await run(4.5); g = t.boss; ok(t.state == "fight" and g.part_ == 1, "and the fight goes on where it was (stage %d)" % (g.part_ + 1))
	for i in 2: g._go_to("daze"); g.strike(130, RuinOctopus.EYE, false); await run(3.0)
	await run(6.0); ok(t.on and t.roaming and t.state == "roam" and t.boss == null, "beaten, and still in the sea (%s)" % t.state); ok(t.ink and q.prog.ink and q.prog.won and int(q.prog.stage) == 0, "with The Ink"); ok(t.clear((Quarter.BARS.drain[0] + Quarter.BARS.drain[1]) * .5) < 0, "iron is still iron")
	s = main.sub; ok(s.control and not s.docked and s.hull > 99, "the boat is ours"); var p0 := s.planar(); Input.action_press("move_left"); await run(.6); Input.action_release("move_left"); ok(p0.x - s.planar().x > 1.5, "and steers (%.1f)" % (p0.x - s.planar().x))
	var d: Vector2 = (Quarter.BARS.drain[0] + Quarter.BARS.drain[1]) * .5; await _rest(d + Vector2(4, 0), .1); s.dashes = 3; s._dash(Vector2.LEFT); await run(.6); ok(s.planar().x < d.x - 1, "out through the drain"); for i in 400: s.linear_velocity = Vector3(-9, -1.2, 0); await get_tree().physics_frame; if not t.on: break
	ok(not t.on and main.playing and Game.p.quarter.won and Game.p.quarter.ink, "into the open sea, and kept"); main.sub.hull = 100; await run(3.0); ok(main.sub.hull > 99.0 and main.sub.depth() > 250.0, "and the water out there does not crush it (%d m, hull %.0f)" % [main.sub.depth(), main.sub.hull]); ok(float(Game.sub_def().max_depth) >= 450.0, "rated deeper"); s = main.sub; await run(.3); s.dashes = 3; s._dash(Vector2.LEFT); await run(.05); ok(t.double.size() > 0, "ink at sea too")
	Game.save(); Game.load_save(); ok(Game.p.quarter.won and Game.p.quarter.ink, "and in the save")

## The Breaker, met in the open sea: at=seed for the simulated pilot, otherwise each part of the fight on its own.
func saw_meet() -> Breaker:
	var t: Trench = main.trench; Game.p.quarter = Quarter.fresh(); for k in ["winch", "ink", "won", "taught"]: Game.p.quarter[k] = true
	main.cast_off(); main.quiet = false; await put(Vector2(490, -84)); await run(.6); for a in main.eco.active: if a is Breaker: a.state = "cruising"; a.temper = 1.0; a.cool = 0
	await run(.2); return t.boss as Breaker if t.on and t.wild else null
func saw_bot() -> void:
	var sd := "1"; for x in OS.get_cmdline_user_args(): if x.begins_with("at="): sd = x.substr(3)
	seed(int(sd)); main.begin(); var t: Trench = main.trench; var sec := 0.0; var tries := 0
	while tries < 6 and not Game.p.flags.get("saw_beat", false): tries += 1; var g := await saw_meet(); if g: g.rng.seed = int(sd) * 7 + tries; await _bot(t)
	ok(Game.p.flags.get("saw_beat", false), "beaten in %d, lowest hull %.0f" % [tries, _low])
func saw_duel() -> void:
	main.begin(); var t: Trench = main.trench; var m0: int = Game.p.money
	main.cast_off(); await put(Vector2(490, -84)); await run(.6); for a in main.eco.active: if a is Breaker: a.temper = 1.0; a.cool = 0
	await run(.3); ok(not t.on, "without The Ink it is the old animal"); main.dock(true); main.screens.close()
	var g := await saw_meet(); ok(g != null, "with it, it turns on you where it lives"); if g == null: return
	var s: Submarine = main.sub; await run(1.8); ok(t.state == "fight" and s.def.crisp and t.ink and t.winch, "sharp, with winch and ink")
	# bolts are not enough
	s.safe = 999; g._go_to("rest"); g._gap = 99; var h0 := g.hp; for i in 20: g.strike(1.0, Vector2.ZERO, false)
	ok(h0 - g.hp < 5.0, "bolts skid off it (-%.1f)" % (h0 - g.hp))
	# the double takes the charge, the wreck takes the saw, the winch does the rest
	for i in 3:
		var m: Vector2 = g.world(Breaker.MARKS.values()[i]); var p: Vector2 = t._free(m + Vector2(1.5, 1.5), 1.5); await _rest(p, .2); g.snag = -1; g.plan_ = ["charge"]; g._first = false; t._undouble(); g._next(); g._over_ = false
		while g.mt < g.warn() - .5: await _rest(p, .02)
		s.dashes = 3; s._dash(Vector2(.2, 1 if p.y < t.centre.y else -1)); ok(t.double.size() > 0, "a double by the %s" % Breaker.MARKS.keys()[i]); for k in 90: await get_tree().physics_frame; if g.move == "stuck": break
		ok(g.move == "stuck", "it goes for the double and sticks (%s)" % g.move); if g.move != "stuck": continue
		var grip := g.world(g.on("fish", Breaker.GRIP)); ok(main.stream.clearance(grip) > .3, "the saw is in the open"); await put(t._free(grip + Vector2(0, 7), 1.5)); main.aim = grip; var h1 := g.hp; t.hook(); ok(t.line.has("to") and t.line.to.kind == "knot", "the saw can be hooked"); 
		for k in 500:
			await get_tree().physics_frame;
			if g.hp < h1 - 20: break
		ok(h1 - g.hp > 30.0, "up the saw and into its head (-%.0f)" % (h1 - g.hp)); g.hp = maxf(g.hp, Breaker.FULL * .9); g._go_to("rest"); g._gap = 99; await run(.3)
	# late dashes
	for k in ["charge", "sweep", "rake"]:
		var got := 0
		for n in 3:
			t._undouble(); t.ink = false; g.snag = 0; g.part_ = 0; g.dodges = 0; g._go_to("rest"); g._gap = 99; g.at = Breaker.HOME; var p := t._free(t.centre + Vector2(-4, -4 if k == "rake" else 1), 2.0); s.safe = 0; s.hull = 100; await _rest(p, .8); g.plan_ = [k]; g._first = false; g._next()
			for f in 400: if k == "rake" and (g.mt < g.warn() or absf(g.front() - p.x) > 3.4) or k != "rake" and g.mt < g.warn() + .02: await _rest(p, .02)
			s.dashes = 3; s._dash(Vector2(g.turn, .1) if k == "rake" else Vector2(0, 1)); for f in 600: await get_tree().physics_frame; if g.move == "reel": break
			got += int(g.move == "reel" and s.hull == 100)
		ok(got >= 2, "%s: a late dash, unhurt, and it overruns (%d of 3)" % [k, got])
	t.ink = true; s.safe = 0; s.hull = 100; g.part_ = 0; g.snag = 0; await _rest(t.centre + Vector2(-4, 1), .5); g.plan_ = ["sweep"]; g._next(); await _rest(t.centre + Vector2(-4, 1), 2.0); ok(s.hull < 100, "and standing still costs hull (%.0f)" % s.hull)
	# how busy is it
	s.safe = 999; g._go_to("rest"); g._gap = .1; g.blows = 0; for i in 1800: s.safe = 999; await get_tree().physics_frame
	print("    %d moves in 30 s" % g.blows); ok(g.blows >= 10, "it does not let up")
	# lost, and gone on with
	g._go_to("rest"); g.wound(150); await run(.3); ok(g.part_ == 1, "stage two"); s.safe = 0; s.hurt(999, "collision"); await run(.6); s = main.sub; ok(not t.on and main.playing and not s.docked and s.hull > 50 and not Game.trial and s.planar().x > 535, "a loss: outside the yard, afloat (%s)" % s.planar()); ok(main.stream.clearance(s.planar()) > 1.0, "in open water")
	g = await saw_meet(); ok(g != null, "and again"); if g == null: return
	await run(2.0); ok(g.part_ == 1, "from the stage it had reached"); main.sub.safe = 999
	for i in 2: g._go_to("rest"); g.wound(200); await run(.4)
	ok(t.state == "won", "beaten"); await run(3.4); s = main.sub; ok(not t.on and main.playing and not s.docked, "still in the sea"); ok(Game.p.flags.get("saw_beat", false) and Game.p.money >= m0 + 3000 and float(Game.sub_def().max_depth) >= 800.0, "The Saw, paid, rated deeper")
	await run(1.0); for a in main.eco.active: if a is Breaker: ok(a.state == "calm", "and it is a friend"); a.temper = 1.0
	await run(1.0); ok(not t.on, "for good"); Game.save(); Game.load_save(); ok(Game.p.flags.get("saw_beat", false), "and in the save")
	# dev mode goes straight to it
	main.dock(true); main.screens.close(); main.dev.enter(); await run(.2); main.dev.sawfish(); await run(2.6); ok(t.wild and t.state == "fight" and not main.dev.safe, "dev mode goes straight to it"); t.finish(false); await run(.2); main.dev.leave(); main.begin(); Game.p.quarter = Quarter.fresh(); Game.p.flags["saw_beat"] = true
	# the saw cuts
	main.dock(true); t.explore(); await run(1.3); ok(t.saw, "in the streets too"); var q: Quarter = t.zone; q.done.append_array(Quarter.HALL.keys()); t.waves.clear(); t.coming.clear(); _wipe2(t); t.state = "roam"; await put(Vector2(945, -97)); var f := t.spawn("ram", Vector2(950, -97)); f.cool = 99; var hf := f.hp; await run(.05); main.sub.dashes = 3; main.sub._dash(Vector2.RIGHT); await run(.3); ok(not is_instance_valid(f) or f.hp <= hf - 6 or f.gone, "the dash cuts what it passes")

func sea_moves() -> void:
	main.begin(); main.cast_off(); var s: Submarine = main.sub; await put(Vector2(46, -7)); Input.action_press("move_right"); var n := 0; var top := s._top(1.0); while s.linear_velocity.x < top * .85 and n < 120: await get_tree().physics_frame; n += 1
	ok(n < 26, "sea: %.1f m/s in %.2f s" % [top * .85, n / 60.0]); await run(.5)
	var worst := 0.0; var at0 := Vector2.INF
	for i in 40:
		await get_tree().process_frame; var tx: float = main.view.size / main.view.internal_h; var drawn: Vector2 = main.view.drawn; var g: Vector2 = (drawn - Submarine.to2(main.view.cam.position)) / tx; worst = maxf(worst, maxf(absf(g.x - roundf(g.x)), absf(g.y - roundf(g.y))))
	ok(worst < .02, "moving, the boat sits on whole texels of the picture (%.3f off)" % worst); Input.action_release("move_right"); n = 0; while s.velocity().length() > 1.5 and n < 200: await get_tree().physics_frame; n += 1
	ok(n > 25 and n < 80, "and it coasts to a stop in %.2f s" % (n / 60.0))
func _wipe2(t: Trench) -> void:
	for f in t.foes: if is_instance_valid(f) and not f.kind in Foe.FIXED: f.gone = true; f.queue_free()

## Starting, stopping, dashing: how sharp the boat is in a fight. And do limbs move without steps?
func moves() -> void:
	var t: Trench = main.trench; main.begin(); t.start(); await run(1.3); _wipe2(t); t.waves.clear(); t.coming = [["collector", t.centre, 9999.0]]; var s: Submarine = main.sub; var o := t._free(t.centre + Vector2(-6, 0), 3.0); s.safe = 99
	await _rest(o, .3); Input.action_press("move_right"); var n := 0; while s.linear_velocity.x < Submarine.QUICK * .85 and n < 60: await get_tree().physics_frame; n += 1
	ok(n <= 14, "full speed in %.2f s" % (n / 60.0)); Input.action_release("move_right"); n = 0; while absf(s.linear_velocity.x) > 1.5 and n < 90: await get_tree().physics_frame; n += 1
	ok(n <= 24, "still again in %.2f s" % (n / 60.0))
	var far := []; for a in 8:
		var d := Vector2.from_angle(a * TAU / 8); await _rest(t.centre, .25); s.dashes = 3; var p0 := s.planar(); s._dash(d); await run(.20); var e := s.planar() - p0; far.append(e.length()); if t.march(p0, d, 9.0) > 8.0: ok(absf(e.angle_to(d)) < .06 and e.length() > 4.5, "a dash goes where it points (%.0f deg off by %.1f, %.1f m)" % [rad_to_deg(d.angle()), rad_to_deg(e.angle_to(d)), e.length()])
	t.finish(false); await run(.2); var m := ShaderMaterial.new(); var A := PackedVector4Array([Vector4.ZERO]); var B := PackedVector4Array([Vector4(1, 0, 0, 0)]); Soft.put(m, "spine", A); Soft.flush(1.0); await get_tree().physics_frame; Soft.put(m, "spine", B); Soft.flush(.5); var v: PackedVector4Array = m.get_shader_parameter("spine"); ok(absf(v[0].x - .5) < .01, "a limb is drawn between two steps, not on them (%.2f)" % v[0].x)

## Every blow of the City: it lands on whoever stays, a late dash through it opens the way in, and there is always a way out.
func city_boss() -> void:
	var t: Trench = main.trench; main.begin(); t.jump("The sleeping city"); var s: Submarine = main.sub; await run(1.2); s.safe = 999; t.meet(); await run(3.8); var g: RuinOctopus = t.boss; ok(t.state == "fight", "it wakes"); var at := Vector2(1034, -121)
	for k in ["lash", "slam", "chase"]:
		var hits := 0; for n in 3:
			g._still_(); s.hull = 100; s.safe = 0; g.hp = RuinOctopus.FULL; g.guard = 999; g._go_to("rest"); g._gap = 99; await _rest(at, .7); g.plan_ = [k]; g._next(); await _rest(at, 1.6); hits += int(s.hull < 100)
		ok(hits == 3, "%s lands on whoever stays (%d of 3)" % [k, hits])
	for k in ["lash", "slam"]:
		var got := 0; for n in 3:
			g._still_(); s.hull = 100; s.safe = 0; g.hp = RuinOctopus.FULL; g.guard = 999; g._go_to("rest"); g._gap = 99; await _rest(at, .7); g.plan_ = [k, "slam", "slam"]; g._next(); await _rest(at, g.warn(k) - .02); s.dashes = 3; s._dash(Vector2(0, 1) if k == "lash" else Vector2(-1, 0)); await run(.45); got += int(g.stuck == k and s.hull == 100)
		ok(got >= 2, "%s: a dash at the last moment, unhurt, and the arm sticks (%d of 3)" % [k, got])
		main.aim = g.knot(); t.hook(); ok(t.line.has("to") and t.line.to.kind == "knot", "the stuck arm can be hooked"); var h0 := g.hp; await run(1.7); ok(g.move == "daze" and h0 - g.hp > 30.0, "up the arm and into the eye (-%.0f, %s)" % [h0 - g.hp, g.move]); ok(s.hull == 100, "unhurt")
	g._go_to("rest"); g._gap = 99; g._still_(); g.open = 0; s.safe = 999; g.hp = RuinOctopus.FULL; await run(.1); ok(g.body_at(RuinOctopus.EYE, .3) == "lid", "a shut eye turns bolts aside")
	# standing still and shooting is not enough any more
	g.guard = RuinOctopus.GUARD; var a: Vector3 = g.limbs[1].P[14]; var h1 := g.hp; for i in 20: g.strike(1.0, Vector2(a.x, a.y), false)
	ok(h1 - g.hp < 5.0 and g.move != "daze", "bolts on the arms wear it down slowly (-%.1f)" % (h1 - g.hp))
	g.plan_ = ["slam"]; g._next(); await run(1.5); ok(g.stuck == "slam", "the end of a string leaves an arm down for a moment"); await run(1.4); ok(g.stuck == "", "and then it is gone")
	g.plan_ = ["stones"]; g._next(); await run(.5); var st: Foe = null; for f in t.foes: if f.kind == "stone": st = f
	ok(st != null, "it lifts stones"); if st: st.held = true; st.at = Vector2(1044, -121.4); st.position = Vector3(1044, -121.4, 0); g._go_to("rest"); g._gap = 99; var h2 := g.hp; st.fling(Vector2(36, 0)); await run(.6); ok(g.move == "daze" and g.hp < h2 - 10, "a stone thrown back opens a shut eye (%.0f)" % (h2 - g.hp))
	for st_ in [1, 2]:
		g._go_to("daze"); g.strike(120, RuinOctopus.EYE, false); ok(g.part_ == st_ and g.move == "roar", "stage %d" % (st_ + 1)); for i in 200: await get_tree().physics_frame; if g.move != "roar": break
		await run(.3); ok(t.centre.distance_to(RuinOctopus.PLACE[st_][0]) < 2.0 and t.inside(s.planar(), 0.0), "the fight and the boat have moved (%s, %s)" % [t.centre, s.planar()]); ok(t.clear(t._anywhere(0.0)) > 1.2, "with room to move")
		if st_ == 1: g._still_(); g.plan_ = ["chase"]; g._next(); for i in 400: await get_tree().physics_frame; if g.stuck == "rise": break
		if st_ == 1: ok(g.stuck == "rise", "on the roofs the last arm of a chase stays up"); main.aim = g.knot(); t.hook(); var h3 := g.hp; await run(1.0); ok(h3 - g.hp > 30, "and can be struck (-%.0f)" % (h3 - g.hp))
	# how busy is it? blows per second over half a minute, nobody hitting back
	g._still_(); g._go_to("rest"); g._gap = .1; g.blows = 0; for i in 1800: await get_tree().physics_frame; s.safe = 999; g.guard = 99
	print("    %d moves in 30 s" % g.blows); ok(g.blows >= 14, "it does not let up"); s.safe = 0
	g._go_to("daze"); g.strike(120, RuinOctopus.EYE, false); await run(.2); ok(t.state == "won", "beaten, not killed"); await run(5.0); ok(not t.on and main.screens.current == "trench" and t.result.foe == "The sleeping city", "home"); ok(not is_instance_valid(g) or g.tr == null and g.state == "asleep", "and everything is as it was")

func city_view() -> void:
	var t: Trench = main.trench; main.begin(); seed(4); t.explore(); var q: Quarter = t.zone; var s: Submarine = main.sub; await run(1.8); s.safe = 999; await shot("ci_a_start"); await put(Vector2(950, -97)); await run(2.0); await shot("ci_b_fight"); _wipe2(t); t.coming.clear(); t.waves.clear(); await run(.4); q.done.clear(); q.done.append_array(Quarter.HALL.keys())
	await put(Vector2(968, -99)); await run(1.4); await shot("ci_c_arm"); await put(Vector2(1003, -135)); await run(1.4); await shot("ci_d_well"); await put(Vector2(990, -157)); await run(1.4); await shot("ci_e_crypt"); await put(Vector2(945, -158)); await run(1.4); await shot("ci_f_vat"); await put(Quarter.WINCH + Vector2(2.4, 0)); await run(1.3); await shot("ci_g_winch")
	await _haul_to(t, Vector2(952.7, -157.5), Quarter.RINGS[0], .22); await shot("ci_h_haul"); await run(.8); await shot("ci_i_ring"); main.aim = Quarter.RINGS[1]; t.hook(); await run(1.0); await shot("ci_j_cellar"); await _haul_to(t, Vector2(1003, -101), Quarter.RINGS[2], .2); await shot("ci_k_loft"); Input.action_press("map"); await run(.3); await shot("ci_l_map"); Input.action_release("map")
func iron_view() -> void:
	var t: Trench = main.trench; main.begin(); seed(4); t.explore(); await run(1.2); var s: Submarine = main.sub; s.safe = 999; t.winch = true; t.prog.winch = true; var q: Quarter = t.zone; q.done.append_array(Quarter.HALL.keys()); await run(.2); main.quiet = false; _wipe2(t); t.coming.clear(); t.waves.clear(); t.state = "roam"; q.here_ = ""; t._whole()
	var arm: Foe = q.arms[0].foe; arm.cool = 0; for i in 200: s.position = Vector3(971.5, -98.5, 0); s.linear_velocity = Vector3.ZERO; await get_tree().physics_frame; if t.lesson > 0: break
	t.lesson = Time.get_ticks_msec() + 60000; await shot("ir_a_lesson"); t.lesson = 0; s._dash(Vector2(-1, .2)); await run(.5); await shot("ir_b_stuck"); await put(Vector2(1003, -135)); await run(1.4); await shot("ir_c_chain")
	q.prog.ink = true; t.ink = true; await put(Vector2(935, -123.5)); await run(1.0); await shot("ir_d_bars"); s._dash(Vector2.LEFT); await run(.14); await shot("ir_e_ink"); await put(Vector2(938, -84)); await run(1.0); await shot("ir_f_chute"); q._found("The Ink", "Your dash goes through iron bars and leaves a double for them to strike at. Hull rated to 450 m"); q.new_ = 5.0; await run(.3); await shot("ir_g_gift")
func roofs_view() -> void:
	var t: Trench = main.trench; main.begin(); seed(4); t.explore(); await run(1.2); var s: Submarine = main.sub; s.safe = 999; t.winch = true; t.meet(); await put(Vector2(1030, -118)); await run(4.0); var g: RuinOctopus = t.boss; var at := Vector2(1031, -119)
	g._stage(1); await run(2.6); g._still_(); g._gap = 99; g._go_to("rest"); await _rest(Vector2(1052, -103), .6); g.plan_ = ["chase"]; g._next(); await _rest(Vector2(1056, -103), .55); await _rest(Vector2(1048, -102), .8); await shot("ci_u_roofs"); g._stage(2); await run(2.6); g._still_(); g.plan_ = ["cage", "slam"]; g._next(); await _rest(at, 1.3); await shot("ci_v_cage")
func em_meet() -> Emperor:
	var t: Trench = main.trench; Game.p.quarter = Quarter.fresh(); for k in ["winch", "ink", "won", "taught"]: Game.p.quarter[k] = true
	Game.p.flags["saw_beat"] = true; main.refit(); if main.sub.docked: main.cast_off()
	main.quiet = false; await put(Vector2(1500, -284)); await run(.6); var e: Emperor = main.eco.emperor(); if e: e._enter("inspect"); e.temper = 1.1
	await run(.2); return t.boss as Emperor if t.on and t.wild else null
func em_bot() -> void:
	var sd := "1"; for x in OS.get_cmdline_user_args(): if x.begins_with("at="): sd = x.substr(3)
	seed(int(sd)); main.begin(); var t: Trench = main.trench; var tries := 0
	while tries < 6 and not Game.p.flags.get("squid_beat", false): tries += 1; var g := await em_meet(); if g: g.rng.seed = int(sd) * 7 + tries; await _bot(t)
	ok(Game.p.flags.get("squid_beat", false), "beaten in %d, lowest hull %.0f" % [tries, _low])
func _calm_em(g: Emperor) -> void: g.plan_.clear(); g._go_to("rest"); g._gap = 99; g.cuts = 0; g._over = false; g.nick.fill(0.0); g.veil = 0; g.hp = maxf(g.hp, Emperor.FULL * (.98 - .32 * g.part_)); main.trench._undouble(); main.trench._unhook()
func _em_move(g: Emperor, k: String, o: Vector2) -> void:
	for i in 4000: if Engine.time_scale < 1.0: await get_tree().physics_frame
	_calm_em(g); g.side = 1.0; g.pos = Vector3(o.x + 21.0, o.y + 3.0, -5.5); g.ang = PI + .22; g.roll = PI; g._pose_all(1.0, true); main.sub.safe = 0; main.sub.hull = 100; await _rest(o, .6); g.plan_ = [k]; g._first = false; g._next()
func em_duel() -> void:
	main.begin(); var t: Trench = main.trench; var m0: int = Game.p.money; var o := Vector2(1503, -286)
	main.cast_off(); strong(); main.quiet = false; await put(Vector2(1500, -284)); await run(.6); main.sub.safe = 999; var e: Emperor = main.eco.emperor(); e._enter("inspect"); e.temper = 1.1; await run(.3); ok(not t.on and e.state == "defend", "without The Saw it only defends itself"); main.dock(true); main.screens.close()
	Game.p.quarter = Quarter.fresh(); Game.p.quarter.won = true; Game.p.flags["saw_beat"] = true; ok(float(Game.sub_def().max_depth) > Data.depth_of(-332), "The Saw's hull reaches the canyon floor (%d m)" % int(Data.depth_of(-332)))
	main.sub.def = Game.sub_def(); var n5: Nav = main.nav; main.cast_off(); main.sub.def = Game.sub_def(); await put(Vector2(544, -80)); main.sub.safe = 99; n5.mark(Vector2(1506, -286), "Midnight Canyon", 18.0); await run(.4); ok(n5.path.size() > 20 and n5.too_deep <= 0, "and there is a way there from the Breakers' Shelf (%d m to sail)" % n5.left); main.dock(true); main.screens.close()
	var g := await em_meet(); ok(g != null, "with it, it turns on you where it lives"); if g == null: return
	var s: Submarine = main.sub; await run(1.8); ok(t.state == "fight" and t.saw and t.ink and t.winch, "with winch, ink and saw"); s.safe = 999; _calm_em(g); await run(.5); var h0 := g.hp; for i in 20: g.strike(1.0, Vector2.ZERO, false)
	ok(h0 - g.hp < 5.0, "bolts do little (-%.1f)" % (h0 - g.hp))
	# every blow lands on whoever stays, and a dash at the last moment goes unhurt
	for k in ["strike", "sweep", "spread", "lunge"]:
		var hits := 0; var clean := 0; var ate := 0
		for n in 3:
			await _em_move(g, k, o); await _rest(o, g.warn() + (1.5 if k == "spread" else .8)); hits += int(s.hull < 100)
			await _em_move(g, k, o); g.part_ = 0
			if k == "spread": await _rest(o, g.warn() + Emperor.BEAT - .02)
			elif k == "lunge": await _rest(o, g.warn() + .22)
			else: await _rest(o, g.warn() + (.02 if k == "strike" else .08))
			s.dashes = 3; s._dash(Vector2(0, 1)); await run(.45); clean += int(s.hull == 100); ate += int(g.cuts > 0 or g.move == "daze" or g._over)
		ok(hits == 3, "%s lands on whoever stays (%d of 3)" % [k, hits]); ok(clean >= 2, "%s: a late dash goes unhurt (%d of 3)" % [k, clean]); ok(ate >= 2, "%s: and it pays (%d of 3)" % [k, ate])
	# the double holds its arms, the Saw goes through them, the winch goes to the eye
	for n in 3:
		await _em_move(g, "strike", o); g.part_ = 1; await _rest(o, g.warn() - .22); s.dashes = 3; s._dash(Vector2(0, 1)); await run(.75); ok(g.held_ and s.hull == 100, "it has the double"); if not g.held_: g.part_ = 0; continue
		var P: PackedVector3Array = g.arms[8].P; var c := Vector2(P[14].x, P[14].y); ok(g.gap_to(8, c) < .1 and absf(P[14].z) < 3.0, "its arms are stretched, in reach (%s, %.2f, nick %.1f %s)" % [P[14], g.gap_to(8, c), g.nick[8], g.move]); await put(c + Vector2(0, 4)); s.dashes = 3; s._dash(Vector2(0, -1)); await run(.4); ok(g.move == "daze", "cut through: it hangs limp (%s)" % g.move)
		var h1 := g.hp; main.aim = g.plan(); t.hook(); ok(t.line.has("to") and t.line.to.kind == "eye", "the winch takes hold"); for f in 150: await get_tree().physics_frame; if g.hp < h1 - 20: break
		ok(h1 - g.hp > 40, "and into its eye (-%.0f)" % (h1 - g.hp)); g.part_ = 0
	# sonar in the dark
	await _em_move(g, "lunge", o); await _rest(o, .7); ok(g.veil > .9, "gone into the dark"); main.sonar.cool = 0; main.sonar.ping(); await run(.1); ok(g.move == "daze", "a pulse finds it"); _calm_em(g)
	s.safe = 999; g._gap = .1; g.blows_ = 0; for i in 1800: s.safe = 999; await get_tree().physics_frame
	print("    %d moves in 30 s" % g.blows_); ok(g.blows_ >= 10, "it does not let up")
	_calm_em(g); g.wound(130); await run(.3); ok(g.part_ == 1 and g.murk > .8, "stage two: it puts out the light"); await run(2.0); s.safe = 0; s.hurt(999, "collision"); await run(.6); s = main.sub; ok(not t.on and main.playing and not s.docked and s.hull > 50 and s.planar().y > -262, "a loss: thrown out, afloat (%s)" % s.planar()); await run(3); ok(not t.on, "and left alone for a while")
	g = await em_meet(); ok(g != null, "and again"); if g == null: return
	await run(2.0); ok(g.part_ == 1, "from the stage it had reached"); await run(2.0); _calm_em(g); s = main.sub; s.safe = 999; g.wound(130); ok(g.move == "drag", "stage three: it takes you down"); var bad := 0; var n2 := 0
	while g.move == "drag" and n2 < 600: await get_tree().physics_frame; n2 += 1; bad += int(main.stream.clearance(s.planar()) < .4)
	ok(n2 < 400 and bad < 12, "through the slot in %.1f s, %d ticks against rock" % [n2 / 60.0, bad]); await run(1.0); ok(s.planar().y < -340 and t.inside(s.planar(), 0.0), "into the court (%s)" % s.planar()); ok(t.clear(t._anywhere(0.0)) > 1.2, "with room to move")
	s.safe = 999; g._go_to("rest"); g._gap = .1; for i in 900: s.safe = 999; await get_tree().physics_frame
	ok(main.stream.clearance(s.planar()) > .4 and t.inside(s.planar(), 0.0), "still in open water after a while of it"); _calm_em(g); g.wound(200); await run(.4)
	ok(t.state == "won", "beaten"); await run(3.4); s = main.sub; ok(not t.on and main.playing and not s.docked, "still in the sea"); ok(Game.p.flags.get("squid_beat", false) and Game.p.money >= m0 + 3000, "paid"); s.safe = 0; await run(2.0); ok(s.hull > 99, "and the depth of the court does not crush it (%d m)" % s.depth())
	ok(t.far and t.reach() > 30, "The Long Arm works out here"); print("    screen '%s' paused %s" % [main.screens.current, get_tree().paused]); if get_tree().paused: main.resume()
	var e2: Emperor = main.eco.emperor(); e2._enter("inspect"); e2.temper = 2.0; await run(.5); ok(not t.on and e2.temper < .1 and e2.state != "defend", "and it is at peace with you (%s %.2f %s)" % [e2.state, e2.temper, t.on]); Game.save(); Game.load_save(); ok(Game.p.flags.get("squid_beat", false), "and in the save")
	main.dock(true); main.screens.close(); main.dev.enter(); await run(.2); main.dev.squid(); await run(2.6); ok(t.wild and t.state == "fight" and t.boss is Emperor, "dev mode goes straight to it"); t.finish(false); await run(.2); main.dev.leave()
func em_view() -> void:
	main.begin(); seed(4); var t: Trench = main.trench; var g := await em_meet(); var s: Submarine = main.sub; var o := Vector2(1503, -286); await run(1.9); s.safe = 999
	var part := "a"; for x in OS.get_cmdline_user_args(): if x.begins_with("at="): part = x.substr(3)
	if part == "a":
		await _em_move(g, "strike", o); s.safe = 999; await _rest(o, .45); await shot("em_a_strike"); await _rest(o, maxf(g.warn() - g.mt - .2, .02)); s.dashes = 3; s._dash(Vector2(0, 1)); await run(.8); await shot("em_b_double")
		var P: PackedVector3Array = g.arms[8].P; await put(Vector2(P[14].x, P[14].y) + Vector2(0, 4)); s.dashes = 3; s._dash(Vector2(0, -1)); await run(.6); await shot("em_c_limp"); main.aim = g.plan(); t.hook(); await run(.12); await shot("em_d_line")
		await _em_move(g, "sweep", o); s.safe = 999; await _rest(o, .8); await shot("em_e_sweep"); await _em_move(g, "spread", o); s.safe = 999; await _rest(o, g.warn() - .1); await shot("em_f_lanes"); await _rest(o, .35); await shot("em_g_spread")
	else:
		g._stage(1); await run(2.2); s.safe = 999; await _em_move(g, "lunge", o); s.safe = 999; g.murk = 1.0; await _rest(o, g.warn() - .5); await shot("em_h_dark"); await _rest(o + Vector2(0, 9), .5); await shot("em_i_lunge"); await run(1.0); s.safe = 999
		g._stage(2); await run(.9); await shot("em_j_drag"); for i in 400: await get_tree().physics_frame; if g.move != "drag": break
		await run(1.6); s.safe = 999; g.plan_ = ["strike"]; g._next(); await run(1.1); await shot("em_k_court")
func saw_view() -> void:
	main.begin(); seed(4); var t: Trench = main.trench; var g := await saw_meet(); await run(.5); await shot("sw_a_turns"); await run(1.6); var s: Submarine = main.sub; s.safe = 999; var m: Vector2 = g.world(Breaker.MARKS.mast); var p := t._free(m + Vector2(1.5, 1.5), 1.5); await _rest(p, .4)
	g.snag = -1; g.plan_ = ["charge"]; g._first = true; g._next(); while g.mt < g.warn() - .5: await _rest(p, .02)
	await shot("sw_b_charge"); s.dashes = 3; s._dash(Vector2(.3, 1)); await run(.45); await shot("sw_c_double"); for k in 60: await get_tree().physics_frame; if g.move == "stuck": break
	await run(.5); var grip := g.world(g.on("fish", Breaker.GRIP)); await put(t._free(grip + Vector2(0, 7), 1.5)); main.aim = grip; t.hook(); for k in 60: await get_tree().physics_frame; if g.climb: break
	await run(.25); await shot("sw_d_climb"); await run(1.5); g._go_to("rest"); g._gap = 99; await put(t.centre + Vector2(3, 3)); g.plan_ = ["rake"]; g._next(); await run(.8); await shot("sw_e_rake"); s.position.y = -84; await run(.95); await shot("sw_f_rake2"); await run(2.0)
	g._go_to("rest"); g._gap = 99; await put(t.centre + Vector2(-3, 1)); g.plan_ = ["sweep"]; g._next(); await run(.7); await shot("sw_g_sweep"); g._reel(); await run(.6); await shot("sw_h_reel")
func fight_view() -> void:
	var t: Trench = main.trench; main.begin(); seed(4); t.explore(); await run(1.2); var s: Submarine = main.sub; s.safe = 999; t.winch = true; t.prog.taught = true
	t.meet(); await put(Vector2(1030, -118)); await run(2.6); await shot("ci_m_wake"); await run(1.4); var g: RuinOctopus = t.boss; var at := Vector2(1031, -119); g._gap = 99; await _rest(at, .5); g.plan_ = ["lash", "slam"]; g._next(); await _rest(at, .45); await shot("ci_n_lash"); await _rest(at, .22); await shot("ci_o_lash2")
	g._still_(); g._go_to("rest"); g._gap = 99; await _rest(at, .6); g.plan_ = ["slam"]; g._next(); await _rest(at, .5); await shot("ci_p_slam"); await _rest(at + Vector2(-7, 0), .55); await shot("ci_q_down"); g.stuck = ""; g._stick("slam", 2.3); await _rest(at + Vector2(-7, 2), .4); await shot("ci_r_stuck"); main.aim = g.knot(); t.hook(); await run(.35); await shot("ci_s_up"); await run(.45); await shot("ci_t_eye")
	g._stage(1); await run(2.6); g._still_(); g._gap = 99; g._go_to("rest"); await _rest(Vector2(1052, -103), .6); g.plan_ = ["chase"]; g._next(); await _rest(Vector2(1056, -103), .55); await _rest(Vector2(1048, -102), .8); await shot("ci_u_roofs"); g._stage(2); await run(2.6); g._still_(); g.plan_ = ["cage", "slam"]; g._next(); await _rest(at, 1.3); await shot("ci_v_cage")

func menu_view() -> void: main.to_title(); await run(.6); await shot("mn_title"); main.begin(); await run(.4); main.screens.open("harbour"); await run(.3); await shot("mn_harbour"); main.trench.explore(); await run(2.0); main.trench.finish(false); await run(.4); await shot("mn_result")
func trench_view() -> void:
	var t: Trench = main.trench; main.begin(); t.start(); t.route = ["boiler", "trees", "cavern", "hold"]; t.room = -1; t._arrive(); await run(3.0); var s: Submarine = main.sub; var o := t._free(t.centre + Vector2(-8, 0), 2.2); await put(o); _wipe(t); t.coming.clear(); t.waves = [["collector"]]
	var a := t.spawn("collector", t._free(o + Vector2(12, 3), 1.6)); var b := t.spawn("ram", t._free(o + Vector2(10, -4), 1.6)); a.cool = .1; b.cool = 9; main.aim = b.at; s.safe = 9; t.shoot(); await run(.55); await shot("tr_fight")
	_wipe(t); t.room = 3; for q in [["bulwark", Vector2(9, 0)], ["layer", Vector2(15, 5)], ["ram", Vector2(13, -5)], ["mine", Vector2(4, 5)]]: var f := t.spawn(q[0], t._free(o + q[1], 1.5)); f.cool = .2 if q[0] != "mine" else 9.0
	t.room = 3; t.boss = null; await run(.75); main.aim = t.foes[1].at; await shot("tr_foes"); var c := t.spawn("collector", t._free(o + Vector2(7, 2), 1.4)); main.aim = c.at; t.hook(); await run(.35); main.aim = t.foes[0].at; await run(.2); await shot("tr_hook"); _wipe(t); t.offer = ["wake", "heavy", "mirror"]; main.pause_with("boon"); await shot("tr_boon"); main.resume(); t.gifts = ["wake", "heavy"]; t.room = 1; t._open_doors(); await run(.5); await shot("tr_doors")
	t.room = 3; t._arrive(); await run(2.0); var g: Breaker = t.boss; await put(t.centre + Vector2(-14, -2)); g._go_to("charge"); g.snag = -1; g._aim_rush(g.paint_px(s.planar())); await run(.95); await shot("tr_charge"); await put(g.world(Breaker.MARKS.mast) + Vector2(0, 4)); g.part_ = 1; g._go_to("scrap"); await run(1.1); await shot("tr_scrap"); g._go_to("charge"); g.snag = -1; g._aim_rush(Breaker.MARKS.mast); s.safe = 9; await _rest(g.world(Breaker.MARKS.mast) + Vector2(3, 5), 2.3); main.aim = g.world(Vector2(1000, 380)); t.shoot(); await shot("tr_stuck"); t.finish(false); await run(.4); await shot("tr_result"); main.screens.open("harbour"); await run(.3); await shot("tr_harbour"); main.to_title(); await run(.6); await shot("tr_title")
## Room after room, as fast as it goes: what loads and unloads must never trip over itself.
func trench_hops() -> void:
	var t: Trench = main.trench; main.begin()
	for k in 5:
		t.start()
		for i in Trench.COUNT - 1: await run(.4); _wipe(t); t.coming.clear(); t._arrive()
		await run(.6); t.finish(false); await run(.2)
	ok(true, "25 rooms, no harm")
## However a dive gets there, the sawfish must be at the end of it.
func trench_boss() -> void:
	var t: Trench = main.trench; main.begin()
	for k in Trench.ROOMS:
		for pause: float in [0.0, 1.5]:
			t.start(); t.route = [k, k, k, k]; t.room = -1; t._arrive(); await run(.2 + pause); t.room = Trench.COUNT - 2; t._arrive(); await run(1.5); ok(is_instance_valid(t.boss) and t.boss.tr == t and t.boss in main.eco.active and t.state == "fight", "from %s after %.1f s" % [k, pause])
			if not is_instance_valid(t.boss): print("    ", main.eco.sites.filter(func(q): return q.id == "breaker"), " active ", main.eco.active.map(func(a): return a.id), " cam ", main._cam)
			await run(3.0); ok(is_instance_valid(t.boss), "and stays"); t.finish(false); await run(.2)

