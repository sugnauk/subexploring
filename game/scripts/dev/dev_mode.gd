class_name DevMode
extends Node
## See everything: a separate company with all of it unlocked, a panel (T) that goes anywhere and starts anything, and G for the next sight.
## Its save and photographs live apart from the player's. Leaving for the title puts everything back.

const SAVE := "user://dev_company.json"
const PHOTOS := "user://dev_photos/"
const PAGES := ["Places", "Bosses", "Animals", "Events", "Vessel", "World", "Story"]
## name, species, where the boat waits, what to do on arrival
const BOSSES := [
	["City Octopus, asleep", "ruin_octopus", Vector2(1039, -120), ""], ["City Octopus, waking", "ruin_octopus", Vector2(1039, -120), "wake"], ["City Octopus, angry", "ruin_octopus", Vector2(1036, -121), "rage"],
	["Sawfish, at its rounds", "breaker", Vector2(486, -85), ""], ["Sawfish, charging", "breaker", Vector2(486, -86), "charge"], ["Sawfish, saw wedged", "breaker", Vector2(486, -89), "caught"],
	["Giant Squid, in its court", "giant_squid", Vector2(1538, -351), ""], ["Anvil Crab, at work", "anvil_crab", Vector2(1121, -370), "work"], ["Anvil Crab, holding still", "anvil_crab", Vector2(1121, -370), "show"], ["Anvil Crab, angry", "anvil_crab", Vector2(1121, -370), "fight"],
	["The Old Whale, coming close", "old_whale", Vector2(874, -269), "come"], ["Oarfish, at rest", "oarfish", Vector2(1118, -454), ""], ["Oarfish, taking you along", "oarfish", Vector2(1118, -454), "lead"], ["Oarfish, closing the ring", "oarfish", Vector2(1118, -454), "ring"], ["String of Lanterns, the vents", "lantern_string", Vector2(1303, -384.5), ""], ["Star-Drawn Ray, the orchard", "ghost_ray", Vector2(1328, -480.6), ""], ["The great coral trees", "garden_ray", Vector2(796.5, -27), ""], ["The kelp clearing", "kelp_dancer", Vector2(635.5, -16.1), ""], ["The Andromeda", "deck_mackerel", Vector2(617, -149.3), ""], ["The boiler room", "stoker", Vector2(664.3, -156.6), ""], ["The engine hold", "purser", Vector2(708.4, -156.6), ""], ["Mount Cinder", "young_cone", Vector2(1300, -279), ""], ["The Magma Chamber", "magma_heart", Vector2(1374, -374), ""], ["The great door", "doorkeeper", Vector2(1131.5, -233), ""], ["Cathedral Fish, the cavern", "cave_shoal", Vector2(705.5, -59.2), ""], ["Cathedral Jelly", "lantern_jelly", Vector2(1321, -448.7), ""]]
const EVENTS := {"drop": "Supply drop", "poachers": "Netted turtle and drones", "run": "Buoy run", "hunt": "Buried strongbox", "photo": "Picture wanted"}
const STOCK := [["reef", "angelfish", 7], ["reef", "anthias", 9], ["reef", "blue_tang", 4], ["reef", "octopus", 1], ["reef", "parrotfish", 1], ["midnight", "moon_jelly", 4], ["midnight", "crown_jelly", 4], ["midnight", "lanternfish", 6], ["kelp", "sardine", 14], ["kelp", "garibaldi", 4], ["kelp", "rockfish", 1], ["lumen", "lumen_jelly", 6], ["lumen", "lumen_tetra", 10]]

var main: Node
var on := false
var safe := true                # no damage, nothing runs out, any depth
var calm := true                # live events only when asked for
var page := "Places"
var _was := []
var _next := -1
var _hint: Label

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; var l := CanvasLayer.new(); l.layer = 6; add_child(l); _hint = Style.label("DEV    T  panel    G  next sight", 22, Style.AMBER); _hint.add_theme_font_override("font", Style.font()); _hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); _hint.position += Vector2(32, -48); _hint.visible = false; l.add_child(_hint)

func enter() -> void:
	_was = [Game.save_path, Game.photo_dir]; Game.save_path = SAVE; Game.photo_dir = PHOTOS; Game.reset(); on = true; safe = true; calm = true; _next = -1; _unlock(); main.begin(); go(Vector2(100, -11)); open()

func leave() -> void:
	if not on: return
	on = false; _hint.visible = false; main.hud.visible = true; main._want_size = 22.5; Game.save_path = _was[0]; Game.photo_dir = _was[1]; Game.reset(); main._place_sub(Vector2(99.5, -11.0))

func _unlock() -> void:
	Game.p.money = 500000; Game.p.subs = Data.subs.keys(); Game.p.upgrades = Data.upgrades.keys(); Game.p.stats.expeditions = 1; Game.p.visited = Game.landmarks.map(func(l): return l.id)
	for s in Data.species: var r := Game.record(s); r.seen = 1; r.first = "Dev mode"; r.behaviours = Game.behaviours_for(s).duplicate()

func _physics_process(_dt: float) -> void:
	if not on or main.sub == null: return
	if calm: main.calls.wait = 9.0; Game.p.picks = 0 if main.screens.current != "rank" else Game.p.picks
	if safe: var s: Submarine = main.sub; s.def.max_depth = 12000.0; s.def.heat = true; s.hull = 100.0; s.battery = s.def.battery; s.oxygen = 100.0; s.dashes = float(s.def.dash)

func _process(_dt: float) -> void: _hint.visible = on and main.hud.visible and main.playing and main.screens.current == ""

func _unhandled_key_input(e: InputEvent) -> void:
	if not on or main.hall.on or not e.is_pressed() or e.is_echo(): return
	var k: int = e.physical_keycode
	if k == KEY_T:
		if main.screens.current == "dev": main.resume()
		elif main.screens.current in ["", "harbour", "report"]: main.hud.visible = true; open()
	elif k == KEY_G and main.screens.current == "": next()

func open() -> void: main.pause_with("dev")

# ------------------------------------------------------------ going there
func go(at: Vector2, say := "") -> void:
	main.trench.finish(false)          # leaving a dive half way
	get_tree().paused = false; main.screens.close(); main.calls.clear()
	if not main.playing: main.cast_off()
	main.hud.toasts.clear(); var o: Vector2 = main.nav.open_water(at) if main.stream.clearance(at) < 1.0 else at; main._place_sub(o); main._cam = o; main.eco.update_sites(o)
	if say != "": main.hud.announce(say)

func boss(q: Array) -> void:
	go(q[2], q[0].get_slice(",", 0)); main.sub.lights = false
	for s in main.eco.sites:
		if s.id != q[1] or s.node == null: continue
		var g = s.node; g.cool = 0.0
		match q[3]:
			"wake": g._enter("stirring")
			"rage": g._enter("stirring"); _skip(g, 6.4); g._rage()
			"work", "show", "fight": g.soil(); g._enter({"work": "digging", "show": "showing", "fight": "warning"}[q[3]])
			"charge": g.soil(); g._enter("warning")
			"caught": g.soil(); g.broken = 7; g._show(); g.wedge = "mast"; g._enter("caught")
			"lead": g._lead()
			"ring": g._enter("warning"); g._enter("warning"); main.sub.noise = 1.2; g._ring(g.paint_px(main.sub.planar()))
			"come": g.soil(); g._enter("coming"); _skip(g, 6.0)

func _skip(g: Giant, sec: float) -> void:
	for i in int(sec * 60): main.eco.time += 1.0 / 60; g.step(1.0 / 60)

func animal(id: String) -> void:
	var d: Dictionary = Data.species[id]; var from: Vector2 = main.sub.planar(); var best := Vector2.INF
	for s in main.eco.sites: if s.id == id and s.at.distance_to(from) < best.distance_to(from): best = s.at
	if best == Vector2.INF: return
	if d.active == "night": hour(23.0)
	elif d.active == "day": hour(12.0)
	go(best - Vector2(6, 0), d.name)

## A dive from its last door on. Damage counts there, or there would be nothing to see.
func dive(to: String, past := false) -> void:
	main.trench.finish(false); main.resume(); safe = false; main.trench.jump(to)
	if past: main.trench.zone.opened = true; main.trench.zone.bar("gate", false); main.trench.zone.done.append_array(Quarter.HALL.keys()); main._place_sub(Vector2(1006, -108)); main._cam = Vector2(1010, -110)
## The Breaker where it lives, with what the Sleeping City gives already aboard.
func sawfish() -> void:
	main.trench.finish(false); main.resume(); var q := Quarter.fresh(); for k in ["winch", "ink", "won", "taught"]: q[k] = true
	Game.p.quarter = q; for k in ["saw_beat", "saw_freed"]: Game.p.flags[k] = false
	Game.p.flags["saw_stage"] = 0; go(Vector2(490, -84), "The Breakers' Shelf")
	for i in 60:
		await get_tree().physics_frame
		for a in main.eco.active: if a is Breaker and main.trench.may_duel(): a.freed = false; safe = false; main.trench.duel(a); return
## The Emperor, with everything the first two gave.
func squid() -> void:
	main.trench.finish(false); main.resume(); var q := Quarter.fresh(); for k in ["winch", "ink", "won", "taught"]: q[k] = true
	Game.p.quarter = q; Game.p.flags["saw_beat"] = true; Game.p.flags["squid_beat"] = false; Game.p.flags["squid_stage"] = 0; go(Vector2(1500, -284), "Midnight Canyon")
	for i in 60:
		await get_tree().physics_frame; var e: Emperor = main.eco.emperor()
		if e and main.trench.may_duel("squid"): safe = false; main.trench.duel(e); return
func sights() -> Array: return Game.landmarks.filter(func(l): return l.id != "harbour").map(func(l): return func(): go(Vector2(l.x, l.y), l.name)) + BOSSES.map(func(q): return func(): boss(q))
func next() -> void: var l := sights(); _next = (_next + 1) % l.size(); (l[_next] as Callable).call()

func event(k: String) -> void:
	go(main.sub.planar() if main.playing else Vector2(100, -12))
	for i in 30: if main.calls.start(k): return
	go(Vector2(100, -12))                      # no room for it here: the reef always has some
	for i in 40: if main.calls.start(k): return
	Game.toast.emit("No room for that here. Try another place", "warn")

func hunted() -> void:
	go(main.sub.planar() if main.playing else Vector2(100, -12)); Game.p.mult = 3.0; Game.p.haul = maxi(Game.p.haul, 300)
	for i in 4: var d: Drone = main.calls._drone(main.nav.open_water(main.sub.planar() + Vector2(16 + i * 2, 3 - i * 2)), Vector2.INF, i == 2); d.chase = true

func hour(h: float) -> void: main.mood.hour = h; Game.p.hour = h

func vessel(id: String) -> void:
	Game.p.sub = id; var at: Vector2 = main.sub.planar(); var d: bool = main.sub.docked; main._place_sub(at); main.sub.docked = d; main.sub.control = not d; main.resume()

static func stock(tanks: Array) -> void:
	for t in tanks: Aquarium.build(t)
	for q in STOCK:
		if not Aquarium.built(q[0]): continue
		for i in q[2]: Game.p.nursery.append({"id": q[1], "variant": 0}); Aquarium.add(q[0], q[1])

func aquarium() -> void:
	get_tree().paused = false
	if not Aquarium.any_built(): stock(["reef", "midnight", "kelp", "lumen"])
	if main.playing: main.dock()
	main.enter_hall()

func harbour() -> void:
	get_tree().paused = false
	if main.playing: main.dock()
	main.screens.open("harbour")

func payday() -> void:
	get_tree().paused = false
	if not main.playing: main.cast_off()
	Game.p.haul += 400; Game.p.mult = 2.5; main.dock()

## The story from any chapter: what it asks for is already done, so the recording turns up at once.
func chapter(i: int) -> void:
	var st: Story = main.story; st.quiet(); Game.p.story = {"open": true, "step": i, "paid": i, "told": i, "done": false}; var q: Dictionary = st.book.steps[i]; var l := st.place(q); go(Vector2(l.x, l.y), l.name); Game.p.nav = {"mode": "story", "id": ""}; main.nav.refresh()
	if q.has("ping"): st._heard = true
	elif q.of == "emperor": Game.aim(q.keys[0])
	else: Game.tale(q.of, q.keys[0])
func finale() -> void: chapter(main.story.count() - 1)
func talk(i: int) -> void:
	get_tree().paused = false; Game.p.story = {"open": i >= 0, "step": maxi(i, 0), "paid": maxi(i, 0), "told": maxi(i, 0), "done": false}; Game.p.stats.expeditions = maxi(int(Game.p.stats.expeditions), 1)
	if main.playing: main.dock()
	on = false; main.story.pending(); on = true; main.story.after = "harbour"; main.screens.open("scene")

func by_themselves() -> void:
	calm = not calm; if not calm: main.calls.wait = 3.0
	main.screens.open("dev")

func chart() -> void:
	var c: Chart = main.chart
	for i in c.mask.size(): if c.mask[i] == 0: c.mask[i] = 1; c.fresh.append(i)
	main.screens.open("map")

# ------------------------------------------------------------ the panel
func build(s: Screens) -> void:
	var v := s.panel(Vector2(1240, 0)); var top := HBoxContainer.new(); v.add_child(top); var t := Style.label("Dev mode", 33, Style.AMBER); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(t); top.add_child(Style.button("Back to the sea", main.resume))
	var tabs := HBoxContainer.new(); v.add_child(tabs)
	for n in PAGES:
		var b := Style.button(n, func(): page = n; s.open("dev")); if n == page: b.add_theme_stylebox_override("normal", Style.box(Color(.10, .36, .48), Style.CYAN, 3)); s._first = b
		tabs.add_child(b)
	var l := s.scroller(v, Vector2(1180, 560)); var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 14); g.add_theme_constant_override("v_separation", 12); l.add_child(g); var add := func(name: String, cb: Callable, lit := false) -> void:
		var b := Style.button(name, cb); b.custom_minimum_size = Vector2(380, 0); g.add_child(b); if lit: b.add_theme_stylebox_override("normal", Style.box(Color(.34, .22, .05), Style.AMBER, 3))
	var again := func() -> void: s.open("dev")
	match page:
		"Places": for q in Game.landmarks: add.call(q.name, func(): go(Vector2(q.x, q.y), q.name))
		"Bosses":
			add.call("The Breaker, in the open sea", sawfish); add.call("The Emperor, in the open sea", squid); add.call("Trench dive: the Breaker", func(): dive("The sawfish")); add.call("The Drowned Quarter, explored", func(): main.trench.finish(false); main.resume(); safe = false; main.trench.explore()); add.call("Trench dive: the Drowned Quarter", func(): dive("The sleeping city")); add.call("Trench dive: the Sleeping City itself", func(): dive("The sleeping city", true))
			for q in BOSSES: add.call(q[0], func(): boss(q))
		"Animals": for id in Data.species: if not Data.species[id].kind in ["giant", "emperor"]: add.call(Data.species[id].name, func(): animal(id))
		"Events":
			for k in EVENTS: add.call(EVENTS[k], func(): event(k))
			add.call("Hunted by drones", hunted); add.call("Rank up", func(): Game.gain(Game.need()); s.open("rank")); add.call("Payday screen", payday)
			add.call("Events by themselves: %s" % ("off" if calm else "on"), by_themselves, not calm)
		"Vessel":
			for id in Data.subs: add.call(Data.subs[id].name, vessel.bind(id), Game.p.sub == id)
			add.call("Can't be hurt: %s" % ("on" if safe else "off"), func(): safe = not safe; main.sub.def = Game.sub_def(); again.call(), safe); add.call("All perks to the top", func(): for k in Game.PERKS: Game.p.perks[k] = Game.PERK_MAX; main.apply_perks(); again.call(), Game.PERKS.keys().all(func(k): return Game.perk(k) == Game.PERK_MAX))
			add.call("Perks back to none", func(): Game.p.perks = {}; main.apply_perks(); again.call())
		"World":
			for q in [["Dawn", 6.5], ["Midday", 12.0], ["Dusk", 18.5], ["Night", 23.5]]: add.call(q[0], func(): hour(q[1]); main.resume())
			add.call("Whole chart", chart); add.call("Aquarium, full of life", aquarium); add.call("Harbour", harbour)
			add.call("Wide view: %s" % ("on" if main._want_size > 33 else "off"), func(): main._want_size = 22.5 if main._want_size > 33 else 42.0; main.resume(), main._want_size > 33); add.call("Hide the display (T brings it back)", func(): main.hud.visible = false; main.resume()); add.call("Everything unlocked again", func(): _unlock(); again.call())
		"Story":
			var st: Story = main.story
			for i in st.count(): add.call("%d  %s" % [i + 1, st.book.steps[i].title], chapter.bind(i), Game.p.story.open and st.step_i() == i)
			add.call("The seven answer", finale); add.call("First scene", talk.bind(-1)); add.call("Last scene and the end", talk.bind(st.count()))
	v.add_child(Style.label("T opens and closes this. G steps through every place and boss. Your own save is not touched.", 22, Style.DIM))
