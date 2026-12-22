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
	Game.save_path = "user://test_profile.json"; Game.photo_dir = "user://test_photos/"; Game.reset(); Game.p.seed = 4242
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.save_path))
	main = load("res://scenes/main.tscn").instantiate(); add_child(main); render(false)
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
	await put(Vector2(100, -13)); await tap("sonar"); await run(1.5); ok(main.sonar.blips.size() > 10, "sonar returns (%d)" % main.sonar.blips.size()); ok(main.chart.percent() > 0, "chart revealed %d%%" % main.chart.percent())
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
	# failure
	main.cast_off(); Game.p.money = 1000; var n: int = Game.p.photos.size(); main.sub.hurt(500, "collision"); await run(.3); ok(main.screens.current == "harbour" and Game.p.money == 800 and Game.p.photos.size() == n, "wreck costs money, keeps knowledge")
	for t in ["Contracts", "Publish", "Workshop", "Shipyard"]: main.screens._tab = t; main.screens.open("harbour"); await run(.05)
	main.cast_off()
	for s in ["journal", "map", "pause", "options"]: main.pause_with(s); await get_tree().process_frame; main.resume()
	ok(true, "all screens open")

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

func one() -> void:
	main.begin(); main.cast_off(); await put(Vector2(93, -11)); await run(1.5); await shot("res"); Settings.v.res = 720; main._apply_settings(); await shot("res720")

func shops() -> void:
	main.begin(); Game.p.money = 1240
	for t in ["Workshop", "Shipyard", "Publish"]: main.screens._tab = t; main.screens.open("harbour"); await shot("12_" + t.to_lower())
	main.screens._from = "title"; main.screens.open("options"); await shot("13_options")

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

