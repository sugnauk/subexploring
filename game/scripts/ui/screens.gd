class_name Screens
extends Control
## Modal screens: title, pause, options, journal, chart, harbour. Built from data, rebuilt on change.

var main: Node
var current := ""
var root: Control
var _tab := "Contracts"
var _sel := ""
var _capture := ""
var _from := ""
var _key := ""
var _scroll: ScrollContainer
var _first: Button            # what has focus when the screen opens

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); theme = Style.theme(); mouse_filter = MOUSE_FILTER_IGNORE; process_mode = PROCESS_MODE_ALWAYS; texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func open(n: String) -> void:
	var keep := 0; var key := n + (_tab if n == "harbour" else ""); var at := -1             # rebuilt in place: stay where the reader was
	if root and key == _key: if is_instance_valid(_scroll): keep = _scroll.scroll_vertical; var f := get_viewport().gui_get_focus_owner(); at = _buttons().find(f) if f else -1
	_scroll = null; _first = null; _key = key
	close(); current = n; root = Control.new(); root.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(root)
	if n != "title" and n != "harbour" and n != "tank": var dim := ColorRect.new(); dim.color = Color(.0, .04, .09, .62); dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT); root.add_child(dim)
	call("_" + n)
	var b := _buttons(); var want: Button = b[at] if at >= 0 and at < b.size() and not b[at].disabled else _first
	if want == null: for x in b: if not x.disabled: want = x; break
	if want: want.grab_focus.call_deferred()
	if keep > 0 and _scroll: _restore(_scroll, keep)
	if keep > 0 or at >= 0: return
	root.modulate.a = 0; create_tween().tween_property(root, "modulate:a", 1.0, .14)

func _buttons() -> Array: return root.find_children("*", "Button", true, false)
func _restore(s: ScrollContainer, y: int) -> void:
	for i in 2: await get_tree().process_frame
	if is_instance_valid(s): s.scroll_vertical = y

func close() -> void:
	if root: root.queue_free(); root = null
	current = ""

func panel(sz: Vector2, pos_k := Vector2(.5, .5)) -> VBoxContainer:
	var p := PanelContainer.new(); p.custom_minimum_size = sz; p.anchor_left = pos_k.x; p.anchor_right = pos_k.x; p.anchor_top = pos_k.y; p.anchor_bottom = pos_k.y
	p.grow_horizontal = GROW_DIRECTION_BOTH; p.grow_vertical = GROW_DIRECTION_BOTH; root.add_child(p)
	var v := VBoxContainer.new(); p.add_child(v); return v

func scroller(parent: Control, sz: Vector2) -> VBoxContainer:
	var s := ScrollContainer.new(); s.custom_minimum_size = sz; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; parent.add_child(s); s.follow_focus = true; _scroll = s
	var v := VBoxContainer.new(); v.size_flags_horizontal = SIZE_EXPAND_FILL; s.add_child(v); return v

func _title() -> void:
	var v := VBoxContainer.new(); v.position = Vector2(120, 250); v.custom_minimum_size.x = 420; root.add_child(v)
	var t := Style.label("ABYSSAL\nATLAS", 121, Style.TEXT); t.add_theme_constant_override("line_spacing", -26); t.add_theme_color_override("font_shadow_color", Color(0, .08, .18, .85)); t.add_theme_constant_override("shadow_offset_x", 8); t.add_theme_constant_override("shadow_offset_y", 8); v.add_child(t)
	var gap := Control.new(); gap.custom_minimum_size.y = 24; v.add_child(gap)
	if Game.has_save(): v.add_child(Style.button("Continue", func(): if Game.load_save(): main.begin()))
	v.add_child(Style.button("New expedition company", func(): if Game.has_save(): open("confirm") else: Game.reset(); main.begin()))
	v.add_child(Style.button("The Drowned Quarter", main.trench.explore_from_title)); v.add_child(Style.button("Trench dive: five random rooms", main.trench.from_title))
	v.add_child(Style.button("Options", func(): _from = "title"; open("options")))
	v.add_child(Style.button("Dev mode: see everything", main.dev.enter))
	if not OS.has_feature("web"): v.add_child(Style.button("Quit", func(): get_tree().quit()))

func _confirm() -> void:
	var v := panel(Vector2(760, 0)); v.add_child(Style.label("Start over?", 33)); v.add_child(Style.label("Your current company, journal and money will be replaced the next time the game saves.", 22, Style.DIM, 700))
	var h := HBoxContainer.new(); v.add_child(h); h.add_child(Style.button("Keep my company", func(): open("title"))); h.add_child(Style.button("Start over", func(): Game.reset(); main.begin()))

func _pause() -> void:
	if main.trench.on:
		var w := panel(Vector2(460, 0)); w.add_child(Style.label(Trench.WILD[main.trench.wild_].place if main.trench.wild else "The Drowned Quarter" if main.trench.exploring else "Trench dive", 33)); _first = Style.button("Resume", main.resume); w.add_child(_first); w.add_child(Style.button("Options", func(): _from = "pause"; open("options"))); w.add_child(Style.button("Save and leave" if main.trench.exploring else "Give up the dive", func(): get_tree().paused = false; main.trench.finish(false))); return
	var v := panel(Vector2(460, 0)); v.add_child(Style.label("Holding position", 33))
	v.add_child(Style.button("Resume", main.resume)); if main.dev.on: v.add_child(Style.button("Dev panel", func(): open("dev")))
	v.add_child(Style.button("Chart and course", func(): open("map"))); v.add_child(Style.button("Set course for the harbour", func(): main.nav.home(); main.resume())); v.add_child(Style.button("Research journal", func(): open("journal"))); if Game.p.story.open: v.add_child(Style.button("The Atlas", func(): open("atlas"))); v.add_child(Style.button("Cargo hold", func(): open("hold"))); v.add_child(Style.button("Options", func(): _from = "pause"; open("options")))
	v.add_child(Style.button("Call for a tow to harbour", main.tow_home)); v.add_child(Style.label("A tow loses half of this dive's haul.", 22, Style.DIM)); v.add_child(Style.button("Save and quit to title", main.quit_to_title))

func _dev() -> void: main.dev.build(self)

## A new rank: one of three, now.
func _rank() -> void:
	var v := panel(Vector2(1180, 0)); v.add_child(Style.label("Rank %d" % (int(Game.p.rank) - int(Game.p.picks) + 1), 44, Style.AMBER)); v.add_child(Style.label("Choose one. It is yours for good.", 22, Style.DIM)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 20); v.add_child(h)
	var born := Time.get_ticks_msec()
	for k in Game.offer():
		var q: Array = Game.PERKS[k]; var n := Game.perk(k); var b := Style.button("", func():
			if Time.get_ticks_msec() - born < 350: return         # a click meant for the dive never picks a perk
			Game.take_perk(k); main.apply_perks(); Sfx.play("discover", .7); main.resume())
		b.custom_minimum_size = Vector2(360, 220); h.add_child(b)
		var c := VBoxContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.offset_left = 22; c.offset_right = -22; c.offset_top = 20; c.offset_bottom = -18; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_theme_constant_override("separation", 14); b.add_child(c)
		var tl := Style.label(q[0], 33, Style.CYAN); var tx := Style.label(q[1], 22, Style.TEXT, 316); tx.size_flags_vertical = Control.SIZE_EXPAND_FILL; var pips := Style.label("Level %d of %d" % [n + 1, Game.PERK_MAX], 22, Style.AMBER)
		for l in [tl, tx, pips]: l.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(l)

## After a fight in the trench: one of three, for this dive only.
func _boon() -> void:
	var v := panel(Vector2(1180, 0)); v.add_child(Style.label("Choose one", 44, Style.AMBER)); v.add_child(Style.label("It lasts until this dive ends.", 22, Style.DIM)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 20); v.add_child(h); var born := Time.get_ticks_msec()
	for k in main.trench.offer:
		var q: Array = Trench.GIFTS[k]; var b := Style.button("", func(): if Time.get_ticks_msec() - born > 350: main.trench.take(k)); b.custom_minimum_size = Vector2(360, 230); h.add_child(b)
		var c := VBoxContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.offset_left = 22; c.offset_right = -22; c.offset_top = 20; c.offset_bottom = -18; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(c)
		for l in [Style.label(q[0], 22, Trench.DOORS.get(q[0], Style.DIM)), Style.label(q[1], 33, Style.TEXT), Style.label(q[2], 22, Style.DIM, 316)]: l.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(l)

func _trench() -> void:
	var r: Dictionary = main.trench.result; var v := panel(Vector2(1000, 0), Vector2(.62, .5)); v.add_child(Style.label(r.foe + " lets you pass" if r.won else "The Drowned Quarter keeps your place" if r.explore else "The trench keeps this one", 44, Style.AMBER if r.won else Style.CYAN if r.explore else Style.RED))
	_line(v, "Bells rung" if r.explore else "Reached room", "%d of %d" % ([r.prog.bells.size(), Quarter.BELLS.size()] if r.explore else [r.room, Trench.COUNT]), Style.TEXT, 22); _line(v, "Machines broken", str(r.broken), Style.TEXT, 22); _line(v, "Time fighting", "%d:%02d" % [r.secs / 60, r.secs % 60], Style.TEXT, 22); _line(v, "Salvage money", "+" + Style.money(r.pay), Style.AMBER, 33)
	if r.gifts.size(): v.add_child(Style.label("Carried: " + ", ".join(r.gifts.map(func(k): return Trench.GIFTS[k][1])), 22, Style.DIM, 900))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); v.add_child(h); _first = Style.button("Go back down" if r.explore else "Dive again", main.trench.explore if r.explore else main.trench.start.bind(false)); _first.add_theme_stylebox_override("normal", Style.box(Color(.34, .22, .05), Style.AMBER, 3)); h.add_child(_first); h.add_child(Style.button("Into the harbour", func(): open("harbour")))

## Payday: what the dive made, what it buys, and straight back out.
func _report() -> void:
	var r: Dictionary = main.report; var v := panel(Vector2(1000, 0), Vector2(.62, .5)); var top := HBoxContainer.new(); v.add_child(top); var t := Style.label("Dive report", 44, Style.AMBER); t.size_flags_horizontal = SIZE_EXPAND_FILL; top.add_child(t); top.add_child(Style.label("Rank %d" % Game.p.rank, 33, Style.DIM))
	var rows: Array = []
	for q in r.lines: rows.append(_line(v, q[0], "+" + Style.money(q[1]), Style.TEXT, 22))
	if r.lost: rows.append(_line(v, "Lost on the way", "-" + Style.money(r.lost), Style.RED, 22))
	if r.lines.is_empty() and not r.lost: v.add_child(Style.label("Nothing brought home this time.", 22, Style.DIM))
	rows.append(_line(v, "Best dive yet" if r.best else "This dive", "+" + Style.money(r.total), Style.AMBER, 33)); rows.append(_line(v, "In the bank", Style.money(Game.p.money), Style.CYAN, 33))
	if r.fresh.size(): rows.append(_line(v, "New contract%s: %s" % ["" if r.fresh.size() == 1 else "s", ", ".join(r.fresh)], "", Style.TEAL, 22))
	if not r.shown:         # count it out, one line at a time
		r.shown = true; var tw := create_tween()
		for q in rows: q.modulate.a = 0; tw.tween_interval(.22); tw.tween_callback(func(): Sfx.play("coin", .5, 1.0 + .12 * rows.find(q))); tw.tween_property(q, "modulate:a", 1.0, .08)
	var l: Array = Data.upgrades.keys().filter(func(u): return not u in Game.p.upgrades and (not Data.upgrades[u].has("needs") or Data.upgrades[u].needs in Game.p.upgrades)); l.sort_custom(func(a, b): return Data.upgrades[a].price < Data.upgrades[b].price)
	for u in l.slice(0, 3): var d: Dictionary = Data.upgrades[u]; _card(v, d.name, d.desc, "" if Game.p.money >= d.price else "%s to go" % Style.money(int(d.price) - int(Game.p.money)), Style.money(d.price), func(): if Game.buy_upgrade(u): Sfx.play("discover", .6); main.refit(); Game.save(); open("report"), Game.p.money < d.price)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); v.add_child(h); var go := Style.button("Dive again", main.cast_off); go.add_theme_stylebox_override("normal", Style.box(Color(.34, .22, .05), Style.AMBER, 3)); h.add_child(go); h.add_child(Style.button("Into the harbour", func(): open("harbour"))); _first = go

func _line(v: Control, a: String, b: String, col: Color, sz: int) -> Control:
	var h := HBoxContainer.new(); v.add_child(h); var q := Style.label(a, sz, col); q.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(q); h.add_child(Style.label(b, sz, col)); return h

const VOICE := {"Dr. Imke Vasa": Style.CYAN, "Dr. Sena Okafor": Style.TEAL}
## Somebody at the harbour has something to say.
func _scene() -> void:
	var q: Array = main.story.queue[0]; var v := panel(Vector2(980, 0), Vector2(.62, .5))
	if q[0] != "": var t := TextureRect.new(); t.texture = Story.page(q[0]); t.custom_minimum_size = Vector2(880, 496); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; v.add_child(t)
	v.add_child(Style.label(q[1], 22, VOICE.get(q[1], Style.AMBER))); var w := Style.label(q[2], 33, Style.TEXT, 900); w.custom_minimum_size.y = 150; v.add_child(w)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); v.add_child(h); _first = Style.button("Go on", main.story.go_on); h.add_child(_first); if main.story.queue.size() > 1: h.add_child(Style.button("Skip", main.story.said))

func _atlas() -> void:
	var v := panel(Vector2(1180, 880)); var top := HBoxContainer.new(); v.add_child(top); var t := Style.label("The Atlas", 33); t.size_flags_horizontal = SIZE_EXPAND_FILL; top.add_child(t); _first = Style.button("Close", main.resume); top.add_child(_first); _h_atlas(scroller(v, Vector2(1120, 740)))

func _h_atlas(l: Control) -> void:
	var st: Story = main.story
	if not Game.p.story.open: l.add_child(Style.label("An empty binder, stamped HALCYON. Nobody at the harbour remembers whose it was.", 22, Style.DIM, 1000)); return
	if Game.p.story.done: l.add_child(Style.label("Complete. Drawn by Maren of the Halcyon, and finished by you.", 22, Style.AMBER, 1000)); l.add_child(Style.button("See it whole", func(): open("ending")))
	else: var g: Dictionary = st.goal(); var on: bool = Game.p.nav.mode == "story"; _card(l, "%s   %s" % [g.title, g.name], g.do, "", "Course set" if on else "Set course", func(): main.nav.story(); open(current), on)
	for i in range(st.step_i() - 1, -1, -1):
		var q: Dictionary = st.book.steps[i]; var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 24); l.add_child(h); var t := TextureRect.new(); t.texture = Story.page(q.id); t.custom_minimum_size = Vector2(440, 248); t.size_flags_vertical = SIZE_SHRINK_BEGIN; h.add_child(t)
		var v := VBoxContainer.new(); h.add_child(v); v.add_child(Style.label("%d   %s" % [i + 1, q.title], 22, Style.AMBER)); for x in q.lines: v.add_child(Style.label(x, 22, Style.DIM, 600))

func _ending() -> void:
	var v := panel(Vector2(1640, 0)); v.add_child(Style.label("The Atlas", 44, Style.AMBER)); var g := GridContainer.new(); g.columns = 4; v.add_child(g); var best := {}
	for q in main.story.book.steps: var t := TextureRect.new(); t.texture = Story.page(q.id); t.custom_minimum_size = Vector2(384, 216); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; g.add_child(t)
	for x in Game.p.photos: if best.is_empty() or x.score > best.score: best = x
	var last := PanelContainer.new(); last.custom_minimum_size = Vector2(384, 216); last.add_theme_stylebox_override("panel", Style.box(Color("e8dcbc"), Color("0d223a"), 2, 14)); g.add_child(last); var tx := Style.photo(best.get("file", ""))
	if tx: var r := TextureRect.new(); r.texture = tx; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; last.add_child(r)
	else: last.add_child(Style.label("This page is yours.", 22, Color("0d223a")))
	v.add_child(Style.label("The last page is %s. Species met: %d. Places found: %d. Dives: %d. Deepest: %s m. There is still more sea." % ["your best photograph" if tx else "still blank, and yours", Game.species_known(), Game.p.visited.size(), int(Game.p.stats.expeditions), Style.money(int(Game.p.stats.deepest)).trim_suffix(" cr")], 22, Style.TEXT, 1560))
	_first = Style.button("Keep exploring", func(): open(main.story.after if not main.playing else "atlas")); v.add_child(_first)

func _options() -> void:
	var v := panel(Vector2(1120, 0)); v.add_child(Style.label("Options", 33)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 40); v.add_child(h)
	var l := VBoxContainer.new(); l.custom_minimum_size.x = 460; h.add_child(l)
	for o in [["master", "Volume"], ["music", "Music"], ["sfx", "Effects"], ["shake", "Camera shake"]]:
		l.add_child(Style.label(o[1], 22, Style.DIM)); var s := HSlider.new(); s.max_value = 1; s.step = .05; s.value = Settings.v[o[0]]; s.custom_minimum_size.y = 24; s.value_changed.connect(func(x): Settings.set_opt(o[0], x)); l.add_child(s)
	var res := {360: "Pixels: chunky (fastest)", 540: "Pixels: fine", 720: "Pixels: finest"}
	l.add_child(Style.button(res[int(Settings.v.px)], func(): var k := res.keys(); Settings.set_opt("px", k[(k.find(int(Settings.v.px)) + 1) % 3]); open("options")))
	for o in [["fullscreen", "Fullscreen"], ["shadows", "Sun shadows"], ["vsync", "VSync"], ["guide", "Course lights"]]: l.add_child(Style.button("%s: %s" % [o[1], "on" if Settings.v[o[0]] else "off"], func(): Settings.set_opt(o[0], not Settings.v[o[0]]); open("options")))
	var r := VBoxContainer.new(); h.add_child(r); r.add_child(Style.label("Controls (select, then press a key)", 22, Style.DIM)); var g := scroller(r, Vector2(560, 540))
	for a in Settings.ACTIONS:
		var row := HBoxContainer.new(); g.add_child(row); var n := Style.label(Settings.ACTIONS[a][0]); n.size_flags_horizontal = SIZE_EXPAND_FILL; row.add_child(n)
		var b := Style.button("press..." if _capture == a else Settings.key_name(a), func(): _capture = a; open("options")); b.custom_minimum_size.x = 170; row.add_child(b)
	v.add_child(Style.button("Back", func(): _capture = ""; open(_from)))

func _input(e: InputEvent) -> void:
	if _capture == "" or not e.is_pressed() or not (e is InputEventKey or e is InputEventMouseButton): return
	get_viewport().set_input_as_handled(); var a := _capture; _capture = ""
	if not (e is InputEventKey and e.physical_keycode == KEY_ESCAPE and a != "pause"): Settings.rebind(a, e)
	open("options")

func _journal() -> void:
	var v := panel(Vector2(1640, 900)); var top := HBoxContainer.new(); v.add_child(top); var t := Style.label("Research journal", 33); t.size_flags_horizontal = SIZE_EXPAND_FILL; top.add_child(t)
	top.add_child(Style.label("%d of %d species documented" % [Game.species_known(), Data.species.size()], 22, Style.DIM)); top.add_child(Style.button("Close", main.resume))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 32); v.add_child(h); var l := scroller(h, Vector2(560, 760)); var detail := VBoxContainer.new(); detail.custom_minimum_size.x = 960; h.add_child(detail)
	if _sel == "" or not Game.known(_sel): for id in Data.species: if Game.known(id): _sel = id; break
	for id in Data.species:
		var d: Dictionary = Data.species[id]; var k := Game.known(id)
		var b := Style.button(d.name if k else "Undocumented", func(): _sel = id; open("journal"), not k); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; l.add_child(b)
		if k: b.add_theme_color_override("font_color", Style.RARITY[d.rarity])
		if not k: b.text = "Undocumented   %d-%d m" % [int(Data.depth_of(d.y[1])), int(Data.depth_of(d.y[0]))]
	if not Game.known(_sel): detail.add_child(Style.label("Photograph an animal to open its page.\n\nPress %s to raise the camera." % Settings.key_name("camera"), 22, Style.DIM, 800)); return
	var d: Dictionary = Data.species[_sel]; var r: Dictionary = Game.p.species[_sel]
	detail.add_child(Style.label(d.name, 44)); detail.add_child(Style.label("%s   %s" % [d.sci, d.family], 22, Style.DIM))
	var m := HBoxContainer.new(); m.add_theme_constant_override("separation", 28); detail.add_child(m); var tx := Style.photo(r.best_photo)
	if tx: var tr := TextureRect.new(); tr.texture = tx; tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; tr.custom_minimum_size = Vector2(540, 360); m.add_child(tr)
	var f := VBoxContainer.new(); m.add_child(f)
	for q in [["Rarity", d.rarity.capitalize()], ["Best photograph", "%d / 100" % r.best], ["Times photographed", str(int(r.seen))], ["First documented", r.first], ["Largest", "%s cm" % r.max_cm], ["Smallest", "%s cm" % r.min_cm], ["Deepest sighting", "%d m" % r.deepest], ["Diet", d.diet]]:
		f.add_child(Style.label(q[0], 11, Style.DIM)); f.add_child(Style.label(q[1], 22)); f.get_child(-2).add_theme_constant_override("line_spacing", 0)
	f.add_theme_constant_override("separation", 3); detail.add_child(Style.label(d.desc, 22, Style.TEXT, 940))
	if d.tips != "": detail.add_child(Style.label("Field note: " + d.tips, 22, Style.AMBER, 940))
	var bs := Game.behaviours_for(_sel).map(func(b): return b if b in r.behaviours else "?"); detail.add_child(Style.label("Behaviours: " + ", ".join(bs), 22, Style.DIM, 940))
	if _sel == "giant_squid": detail.add_child(Style.label("Findings: " + ", ".join(Game.AIMS.keys().map(func(k): return Game.AIMS[k][0] if k in Game.p.emperor.aims else "?")), 22, Style.RARITY.legendary, 940))
	if Game.TALES.has(_sel): var tb := Game.finding_table(_sel); detail.add_child(Style.label("Findings: " + ", ".join(tb.keys().map(func(k): return tb[k][0] if k in Game.findings(_sel) else "?")), 22, Style.RARITY.legendary, 940))
	if r.variants.size(): detail.add_child(Style.label("Variants: " + ", ".join(r.variants.map(func(x): return Ecosystem.VARIANT[int(x)])), 22, Style.RARITY.legendary))

func _map() -> void:
	var v := panel(Vector2(1720, 0)); var top := HBoxContainer.new(); v.add_child(top); var t := Style.label("Chart of the Atlas Sea", 33); t.size_flags_horizontal = SIZE_EXPAND_FILL; top.add_child(t)
	top.add_child(Style.label("%.1f%% surveyed" % main.chart.percent(), 22, Style.DIM)); var m := MapView.new(); m.main = main
	top.add_child(Style.button("+", func(): m.zoom_by(1.5))); top.add_child(Style.button("-", func(): m.zoom_by(1 / 1.5))); top.add_child(Style.button("Close", main.resume)); main.nav.refresh()
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 24); v.add_child(h); m.custom_minimum_size = Vector2(1240, 1240.0 * 512 / 1600 * 1.85); h.add_child(m)
	var side := VBoxContainer.new(); h.add_child(side); side.add_child(Style.label("Set course for", 22, Style.DIM)); var l := scroller(side, Vector2(400, 690)); var nav: Nav = main.nav; var bs: Array = []
	var ink := func(): for q in bs: q[0].add_theme_color_override("font_color", Style.CYAN if q[1] == nav.goal.get("title", "") + nav.goal.get("name", "") else Style.TEXT)
	var add := func(txt: String, tag: String, cb: Callable) -> void:
		var b := Style.button(txt, func(): cb.call(); ink.call(); m.frame()); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.custom_minimum_size.x = 370; l.add_child(b); bs.append([b, tag]); if _first == null: _first = b
	add.call("Lantern Harbour", "Heading homeLantern Harbour", nav.home)
	if main.story.live(): var sg: Dictionary = main.story.goal(); add.call("%s\n%s" % [sg.title, sg.name], sg.title + sg.name, nav.story)
	if Game.p.active.size(): l.add_child(Style.label("Contracts", 22, Style.DIM))
	for c in Game.p.active: var g := nav.goal_of(c); if not g.is_empty(): add.call(g.title, g.title + g.name, nav.follow.bind(c))
	var been: Array = Game.landmarks.filter(func(q): return q.id in Game.p.visited and q.id != "harbour")
	if been.size(): l.add_child(Style.label("Places", 22, Style.DIM))
	for q in been: add.call(q.name, "Your course" + q.name, nav.mark.bind(Vector2(q.x, q.y), q.name, float(q.r)))
	ink.call(); m.chosen.connect(ink)
	v.add_child(Style.label("Click a place or open water to set a course. Wheel zooms, drag moves the chart.", 22, Style.DIM))

const TABS := ["Contracts", "Market", "Publish", "Workshop", "Shipyard", "Moorings", "Aquarium", "Atlas"]
func turn_tab(d: int) -> void: _tab = TABS[posmod(TABS.find(_tab) + d, TABS.size())]; Sfx.play("ui", .7); open("harbour")

func _harbour() -> void:
	var v := panel(Vector2(1180, 880), Vector2(.655, .5)); var top := HBoxContainer.new(); v.add_child(top); var t := Style.label("Lantern Harbour   Rank %d" % Game.p.rank, 33); t.size_flags_horizontal = SIZE_EXPAND_FILL; top.add_child(t); top.add_child(Style.label(Style.money(Game.p.money), 33, Style.AMBER)); top.add_child(Style.button("Drowned Quarter", main.trench.explore)); top.add_child(Style.button("Trench dive", main.trench.start)); var off := Style.button("Cast off", main.cast_off); off.add_theme_stylebox_override("normal", Style.box(Color(.34, .22, .05), Style.AMBER, 3)); top.add_child(off)
	var tabs := HBoxContainer.new(); tabs.add_theme_constant_override("separation", 6); v.add_child(tabs)
	for n in TABS:
		var b := Style.button(n, func(): _tab = n; open("harbour")); if n == _tab: b.add_theme_stylebox_override("normal", Style.box(Color(.10, .36, .48), Style.CYAN, 3)); _first = b
		tabs.add_child(b)
	var l := scroller(v, Vector2(1120, 660)); call("_h_" + _tab.to_lower(), l)
	var foot := HBoxContainer.new(); v.add_child(foot); var tip := Style.label("%s and %s change page" % ([Settings.key_name("rotate_left"), Settings.key_name("rotate_right")] if not Settings.using_pad else ["LB", "RB"]), 22, Style.DIM); tip.size_flags_horizontal = SIZE_EXPAND_FILL; foot.add_child(tip); foot.add_child(Style.button("Chart", func(): open("map"))); foot.add_child(Style.button("Journal", func(): open("journal")))

func _card(l: Control, title: String, body: String, note: String, btn: String, cb: Callable, dis := false, col := Style.TEXT) -> void:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Style.box(Color(.04, .15, .26, .9), Color("174a66"), 3, 20)); l.add_child(p); var h := HBoxContainer.new(); p.add_child(h); var v := VBoxContainer.new(); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 6); h.add_child(v)
	v.add_child(Style.label(title, 22, col)); v.add_child(Style.label(body, 22, Style.DIM, 760)); if note != "": v.add_child(Style.label(note, 22, Style.AMBER, 760))
	if btn != "": var b := Style.button(btn, cb, dis); b.size_flags_vertical = SIZE_SHRINK_CENTER; b.custom_minimum_size.x = 210; h.add_child(b)

func _h_contracts(l: Control) -> void:
	if Game.p.active.any(func(c): return Game.is_ready(c)): l.add_child(Style.button("Report finished contracts", func(): var g := Game.turn_in(); Sfx.play("coin"); Game.toast.emit("Paid %s" % Style.money(g), "good"); Game.save(); open("harbour")))
	var on: String = main.nav._contract() if Game.p.nav.mode == "contract" else ""
	for c in Game.p.active: var d: Dictionary = Data.contracts[c]; _card(l, "%s   %s" % [d.title, Style.money(d.reward)], "%s\n%s" % [d.who, d.text], Game.progress_text(c), "" if Game.is_ready(c) else ("Course set" if on == c else "Set course"), func(): main.nav.follow(c); Game.save(); open("harbour"), on == c)
	for c in Game.available(): var d: Dictionary = Data.contracts[c]; _card(l, "%s   %s" % [d.title, Style.money(d.reward)], "%s\n%s" % [d.who, d.text], "", "Accept", func(): Game.accept(c); Game.save(); open("harbour"))

func _h_publish(l: Control) -> void:
	var u := Game.unpublished()
	if u.is_empty(): l.add_child(Style.label("Nothing new to publish. Photographs you bring back appear here for sale to journals and collectors.", 22, Style.DIM, 1000))
	else: l.add_child(Style.button("Publish %d photograph%s for %s" % [u.size(), "" if u.size() == 1 else "s", Style.money(u.reduce(func(a, s): return a + int(s.value), 0))], func(): Game.publish_all(); Sfx.play("coin"); Game.save(); open("harbour")))
	var g := GridContainer.new(); g.columns = 4; l.add_child(g); var all: Array = Game.p.photos.duplicate(); all.reverse()
	for s in all.slice(0, 40):
		var v := VBoxContainer.new(); g.add_child(v); var tr := TextureRect.new(); tr.texture = Style.photo(s.file); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; tr.custom_minimum_size = Vector2(258, 172); v.add_child(tr)
		v.add_child(Style.label("%s  %d\n%s" % [Data.species[s.species].name, s.score, "published" if s.published else Style.money(s.value)], 11, Style.DIM if s.published else Style.TEXT))

func _h_workshop(l: Control) -> void:
	for u in Data.upgrades:
		var d: Dictionary = Data.upgrades[u]; var own: bool = u in Game.p.upgrades; var lock: bool = d.has("needs") and not d.needs in Game.p.upgrades
		_card(l, d.name, d.desc, "Fitted" if own else ("Needs %s" % Data.upgrades[d.needs].name if lock else ""), "" if own else Style.money(d.price), func(): if Game.buy_upgrade(u): Sfx.play("coin"); main.refit(); Game.save(); open("harbour"), lock or Game.p.money < d.price)

func _h_moorings(l: Control) -> void:
	l.add_child(Style.label("The tender can lower you anywhere you have already been.", 22, Style.DIM, 1000))
	main.nav.refresh(); var to: Vector2 = main.nav.goal.get("at", main.HARBOUR); var open_to: Array = main.stream.index.landmarks.filter(func(q): return q.id != "harbour" and q.id in Game.p.visited)
	var far := func(q): return Vector2(q.x, q.y).distance_to(to)
	open_to.sort_custom(func(a, b): return far.call(a) < far.call(b)); var near: String = open_to[0].id if open_to.size() and far.call(open_to[0]) < main.HARBOUR.distance_to(to) else ""
	if open_to.is_empty(): l.add_child(Style.label("Nowhere yet. Every place you discover is added here.", 22, Style.DIM, 1000))
	for q in open_to:
		var d := int(Data.depth_of(q.y)); var fee := 20 + int(d * .12); var deep: bool = d > Game.sub_def().max_depth
		_card(l, q.name, "%d m" % d, "Deeper than your hull is rated" if deep else ("Closest to your course: %s" % main.nav.goal.name if q.id == near else ""), "Lower away  %s" % Style.money(fee), func(): Game.p.money -= fee; main.depart(q.id), deep or Game.p.money < fee)

func _h_market(l: Control) -> void:
	if Game.p.landed.is_empty(): l.add_child(Style.label("The warehouse is empty. Whatever you bring back in the hold, or send up on a lift bag, is sold here.", 22, Style.DIM, 1000)); return
	l.add_child(Style.button("Sell everything for %s" % Style.money(Game.p.landed.reduce(func(a, h): return a + int(Data.items[h.item].value), 0)), func(): Game.sell(); Sfx.play("coin"); Game.save(); open("harbour"))); var seen := {}
	for h in Game.p.landed: seen[h.item] = seen.get(h.item, 0) + 1
	for it in seen: var d: Dictionary = Data.items[it]; _card(l, "%s%s" % [d.name, "  x%d" % seen[it] if seen[it] > 1 else ""], d.desc, "", "Sell  %s" % Style.money(d.value * seen[it]), func(): Game.sell(it); Sfx.play("coin"); Game.save(); open("harbour"))

func _hold() -> void:
	var v := panel(Vector2(1000, 0)); var s: Salvage = main.salvage; var top := HBoxContainer.new(); v.add_child(top); var t := Style.label("Cargo hold", 33); t.size_flags_horizontal = SIZE_EXPAND_FILL; top.add_child(t); top.add_child(Style.label("%d of %d spaces" % [s.used(), s.capacity()], 22, Style.DIM)); top.add_child(Style.button("Close", main.resume))
	v.add_child(Style.label("Cargo is safe once it reaches the harbour. Lift bags aboard: %d" % s.bags, 22, Style.DIM, 940)); var l := scroller(v, Vector2(960, 560))
	if Game.p.hold.is_empty(): l.add_child(Style.label("Nothing aboard yet.", 22, Style.DIM))
	for h in Game.p.hold.duplicate(): var d: Dictionary = Data.items[h.item]; _card(l, "%s   %s" % [d.name, Style.money(d.value)], d.desc, "", "Leave behind", func(): Game.p.hold.erase(h); open("hold"))

func _h_aquarium(l: Control) -> void:
	var b := Aquarium.book(); Aquarium.settle(main.mood.hour); var row := HBoxContainer.new(); l.add_child(row); row.add_child(Style.button("Walk the hall", main.enter_hall))
	if int(b.till) > 0: row.add_child(Style.button("Collect takings  %s" % Style.money(b.till), func(): Aquarium.collect(); Sfx.play("coin"); Game.save(); open("harbour")))
	if not Aquarium.any_built(): l.add_child(Style.label("The hall on the quay has stood empty for years. Fund a tank, bring back small animals with a Specimen Bell from the Workshop, and the town will pay to look at what you have seen.", 22, Style.DIM, 1040))
	else: l.add_child(Style.label("About %d visitors a day, worth %s. Earned so far: %s" % [Aquarium.visitors(), Style.money(Aquarium.per_day()), Style.money(b.earned)], 22, Style.AMBER, 1040))
	if Aquarium.any_built(): _card(l, "Head keeper", "Keeps every tank clean, and knows all of them by name.", "At work in the hall" if b.keeper else "", "" if b.keeper else "Hire  %s" % Style.money(Aquarium.KEEPER), func(): if Aquarium.hire(): Sfx.play("coin"); Game.save(); open("harbour"), Game.p.money < Aquarium.KEEPER)
	for t in Hall.ORDER:
		var d: Dictionary = Data.aquarium[t]; var own := Aquarium.built(t); var n := 0
		if own: for s in Aquarium.rec(t).stock.values(): n += int(s.n)
		_card(l, d.name, d.blurb, "%d animals of %d species, welfare %d%%" % [n, Aquarium.rec(t).stock.size(), int(Aquarium.welfare(t) * 100)] if own else d.water, "" if own else "Fund  %s" % Style.money(d.price), func(): if Aquarium.build(t): Sfx.play("coin"); Game.save(); open("harbour"), Game.p.money < d.price)

## The desk in front of a tank: everything about it, and everything you can change.
func _tank() -> void:
	var t: String = main.hall.sel; if t == "": close.call_deferred(); return
	var d: Dictionary = Data.aquarium[t]; var r := Aquarium.rec(t); var redo := func(): main.hall.refresh(t); Game.save(); open("tank")
	var v := panel(Vector2(1000, 0), Vector2(.72, .5)); var top := HBoxContainer.new(); v.add_child(top); var h := Style.label(d.name, 33); h.size_flags_horizontal = SIZE_EXPAND_FILL; top.add_child(h); top.add_child(Style.label(Style.money(Game.p.money), 22, Style.AMBER)); top.add_child(Style.button("Close", close))
	v.add_child(Style.label(d.blurb, 22, Style.DIM, 930)); v.add_child(Style.label("Water: %s" % d.water, 22, Style.DIM, 930))
	if not Aquarium.built(t): v.add_child(Style.button("Fund this tank  %s" % Style.money(d.price), func(): if Aquarium.build(t): Sfx.play("coin"); main.hall.refresh(t); main.hall._crowd(); main.hall._light(); Game.save(); open("tank"), Game.p.money < d.price)); return
	var use := Aquarium.used(t); v.add_child(Style.label("Space %d of %d   Water %d%%   Welfare %d%%   Draws %s a day" % [int(use), int(d.space), int(float(r.water) * 100), int(Aquarium.welfare(t) * 100), Style.money(Aquarium.appeal(t) * 24.0 * (1.0 + .02 * Game.species_known()))], 22, Style.AMBER if use > d.space or Aquarium.welfare(t) < .7 else Style.TEXT, 930))
	if use > d.space: v.add_child(Style.label("Overcrowded. They would be happier with fewer neighbours.", 22, Style.AMBER, 930))
	if float(r.water) < .97: v.add_child(Style.button("Service the water  %s" % Style.money(Aquarium.service_cost(t)), func(): if Aquarium.service(t): Sfx.play("coin"); redo.call(), Game.p.money < Aquarium.service_cost(t)))
	var l := scroller(v, Vector2(940, 470))
	for sp in d.live + (["turtle"] if r.stock.has("turtle") else []):
		var n := int(r.stock[sp].n) if r.stock.has(sp) else 0; var w := Aquarium.waiting(sp).size(); if n == 0 and w == 0 and not Game.known(sp): continue
		var row := HBoxContainer.new(); l.add_child(row); var s: Dictionary = Data.species[sp]; var nm := Style.label(s.name, 22, Style.RARITY[s.rarity] if n > 0 else Style.DIM); nm.size_flags_horizontal = SIZE_EXPAND_FILL; row.add_child(nm)
		var note := "recovering here" if sp == "turtle" else ("%d here" % n if n else "none yet") + (", %d in the nursery" % w if w else ""); if s.kind == "school" and n > 0 and n < 4: note += ", wants company"
		row.add_child(Style.label(note, 22, Style.DIM))
		if sp != "turtle": row.add_child(Style.button("+", func(): if Aquarium.add(t, sp): redo.call() else: Sfx.play("deny"), w == 0)); row.add_child(Style.button("-", func(): if Aquarium.take_out(t, sp): redo.call(), n == 0)); row.add_child(Style.button("Set free", func(): if Aquarium.release(sp): Game.toast.emit("%s returned to the sea" % s.name, "info"); redo.call(), w == 0))
	if l.get_child_count() == 0: l.add_child(Style.label("Photograph what lives in this water, then bring it back with the Specimen Bell.", 22, Style.DIM, 900))
	var bits := HBoxContainer.new(); v.add_child(bits); var pj := [""] + Aquarium.projectable(); var pcs := [""]
	for q in Game.p.landed: if not q.item in pcs: pcs.append(q.item)
	if r.piece != "" and not r.piece in pcs: pcs.append(r.piece)
	bits.add_child(Style.button("Projection: %s" % (Data.species[r.show].name if r.show != "" else "off"), func(): Aquarium.project(t, pj[(pj.find(r.show) + 1) % pj.size()]); redo.call(), pj.size() < 2)); bits.add_child(Style.button("On show: %s" % (Data.items[r.piece].name if r.piece != "" else "nothing"), func(): Aquarium.show_piece(t, pcs[(pcs.find(r.piece) + 1) % pcs.size()]); redo.call(), pcs.size() < 2))

const FOR_SALE := ["minnow", "manta", "nautilus", "hermit", "orca", "ghost", "leviathan", "charon"]
func _h_shipyard(l: Control) -> void:
	for s in Data.subs:
		var d: Dictionary = Data.subs[s]; var own: bool = s in Game.p.subs; var st := "Rated %d m   thrust %d   battery %d   noise %d%%   hold %d" % [int(d.max_depth), int(d.thrust), int(d.battery), int(d.noise * 100), int(d.cargo)]
		if not s in FOR_SALE: _card(l, "%s, %s" % [d.name, d.role.to_lower()], d.blurb, "On the slipway. Launches with its equipment in a later update.", "", Callable(), false, Style.DIM); continue
		_card(l, "%s, %s" % [d.name, d.role.to_lower()], "%s\n%s" % [d.blurb, st], "", ("In service" if Game.p.sub == s else "Take command") if own else Style.money(d.price), func():
			if own: Game.p.sub = s
			elif not Game.buy_sub(s): return
			Sfx.play("coin"); main.refit(); Game.save(); open("harbour"), (own and Game.p.sub == s) or (not own and Game.p.money < d.price))
