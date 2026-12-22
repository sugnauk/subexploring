class_name PaintedScene
extends PaintedPlace
## The painted places that share one set of rules, told apart by the table below. All positions are painting pixels.
## resident: keeps to its painted spot, comes to a quiet boat, answers sonar, flees noise. seams: things worked loose by hand, once. chimes: things that ring when touched; ring them all.

const BOOK := {
	"ghost_ray": {"art": "orchard", "at": Vector2(1338, -480.5), "act": "roaming",
		"res": {"bits": ["ray"], "face": 1, "beside": Vector2(150, -190), "speed": 240.0, "roam": [120.0, 26.0, .16], "glow": .05,
			"bends": [[Vector2(1210, 170), Vector2(-1, .1), 240.0, .13, 1.1, 0.0], [Vector2(1010, 210), Vector2(-1, .15), 150.0, .16, 1.1, 1.2], [Vector2(1240, 130), Vector2(-.8, -1), 150.0, -.15, 1.1, .4], [Vector2(1330, 110), Vector2(-.3, -1), 60.0, .12, 1.1, 1.0]]},
		"seams": {"pearl": {"at": Vector2(1273, 732), "secs": 2.6, "items": ["golden_pearl"], "text": "Lift the light out of its shell", "tale": "pearl"}},
		"chimes": {"bits": ["globe_a", "globe_b", "globe_c", "bigtree"], "at": [Vector2(640, 224), Vector2(200, 346), Vector2(330, 257), Vector2(982, 510)], "r": 2.6, "tale": "chord", "gift": "lumen", "hint": "The globes ring when you touch them. %d of %d"},
		"sway": {"globe_a": [.030, .6], "globe_b": [.045, .8], "globe_c": [.05, .9]}, "grid": {"ray": [44, 18]}},
	"cave_shoal": {"art": "cavern", "at": Vector2(715, -59), "act": "roaming",
		"res": {"bits": ["shoal"], "face": -1, "beside": Vector2(60, -120), "speed": 190.0, "roam": [70.0, 22.0, .22], "glow": .0, "bends": [[Vector2(1190, 270), Vector2(1, -.3), 240.0, .10, .7, 0.0], [Vector2(1190, 270), Vector2(-1, .3), 240.0, .10, .7, 1.4]]},
		"seams": {"gem": {"at": Vector2(1540, 505), "secs": 3.2, "items": ["amethyst", "amethyst"], "text": "Free the amethyst", "tale": "geode"}}, "grid": {"shoal": [24, 12]}},
	"young_cone": {"art": "volcano", "at": Vector2(1262, -349.6), "act": "resting", "own": true,
		"seams": {"crys_a": {"at": Vector2(170, 560), "secs": 2.4, "items": ["obsidian"], "text": "Work the crystal loose", "tale": "crystal"}, "crys_b": {"at": Vector2(455, 770), "secs": 2.4, "items": ["amethyst"], "text": "Work the crystal loose", "tale": "crystal"}, "crys_c": {"at": Vector2(215, 680), "secs": 2.4, "items": ["amethyst"], "text": "Work the crystal loose", "tale": "crystal"}}},
	"doorkeeper": {"art": "vault", "at": Vector2(1141.3, -233.3), "act": "roaming",
		"res": {"bits": ["shoal"], "face": 1, "beside": Vector2(70, -100), "speed": 260.0, "roam": [130.0, 30.0, .2], "glow": .0, "bends": [[Vector2(552, 284), Vector2(1, -.2), 90.0, .08, 1.1, 0.0], [Vector2(552, 284), Vector2(-1, .2), 90.0, .08, 1.1, 1.4]]}, "grid": {"shoal": [16, 8]}},
	"deck_mackerel": {"art": "liner", "at": Vector2(625, -149.2), "act": "roaming", "drift": {"whale": [90.0, 14.0, .06]},
		"res": {"bits": ["shoal"], "face": -1, "beside": Vector2(150, -60), "speed": 260.0, "roam": [150.0, 26.0, .16], "glow": .0, "bends": [[Vector2(1460, 590), Vector2(1, -.35), 200.0, .10, .9, 0.0], [Vector2(1460, 590), Vector2(-1, .35), 200.0, .10, .9, 1.4]]},
		"seams": {"wheel": {"at": Vector2(1155, 712), "secs": 2.6, "turn": 1.25, "items": ["sextant"], "text": "Turn the wheel", "tale": "wheel"}}, "grid": {"shoal": [20, 10]}},
	"stoker": {"art": "boiler", "at": Vector2(672, -157.5), "act": "roaming",
		"res": {"bits": ["shoal"], "face": 1, "beside": Vector2(60, -60), "speed": 0.0, "roam": [0.0, 0.0, .2], "glow": .0, "bends": []},
		"seams": {"valve_a": {"at": Vector2(116, 687), "secs": 2.2, "turn": 1.0, "items": [], "text": "Open the feed valve", "tale": "valve"}, "valve_b": {"at": Vector2(408, 505), "secs": 2.2, "turn": 1.0, "items": [], "text": "Open the steam valve", "tale": "valve"}, "locker": {"at": Vector2(1560, 410), "secs": 2.8, "items": ["diving_helmet", "gold_bars"], "text": "Empty the paymaster's locker", "tale": "locker"}}},
	"purser": {"art": "hold", "at": Vector2(718, -158.2), "act": "roaming",
		"res": {"bits": ["shoal"], "face": 1, "beside": Vector2(60, -60), "speed": 0.0, "roam": [0.0, 0.0, .2], "glow": .0, "bends": []},
		"seams": {"winch": {"at": Vector2(1248, 345), "secs": 5.0, "turn": 3.0, "items": [], "text": "Wind the winch", "tale": "winch"}}},
}
var book: Dictionary
var off := Vector2.ZERO                       # how far the resident is from where it was painted
var drift := Vector2.ZERO
var face := 1.0
var calm_t := 0.0
var with_t := 0.0
var shy := 0.0
var ring_of := {}
var ring_glow := {}
var work := {}
var _pull := 0.0

static func owns(p: Vector2) -> bool:
	for k in BOOK: if Rect2(BOOK[k].at - Vector2(21, 13), Vector2(42, 26)).has_point(p): return true
	return false
func names() -> Dictionary: return {"calm": book.get("act", "roaming"), "visiting": "investigating", "away": "fleeing"}
func build() -> void:
	book = BOOK[id]; open_at(book.at, book.art, book.get("grid", {})); for k in book.get("seams", {}): work[k] = 1.0 if Game.p.flags.get(_flag(k), false) else 0.0
	for k in book.get("chimes", {}).get("bits", []): ring_glow[k] = 0.0
func _flag(k: String) -> String: return "%s_%s" % [id, k]
func main_bit() -> String: return book.res.bits[0]
func spot() -> Vector2: return (bits[main_bit()].pv as Vector2) + off

func seam(sp: Vector2) -> String:
	for k in work: if work[k] < 1.0 and world(book.seams[k].at).distance_to(sp) < 4.4: return k
	return ""
func can_tug(sp: Vector2) -> bool: return seam(sp) != ""
func tug_text() -> String:
	var k := seam(eco.sub.planar()); return "" if k == "" else "%s  %d%%" % [book.seams[k].text, int(work[k] * 100)]
func tug(dt: float) -> void:
	var k := seam(eco.sub.planar()); if k == "": return
	var q: Dictionary = book.seams[k]; var was: float = work[k]; work[k] = minf(was + dt / float(q.secs), 1.0); _pull = .2; if int(was * 5) != int(work[k] * 5): Sfx.play("creak", .4, 1.6); Game.puff.emit(world(q.at), .5)
	if work[k] >= 1.0: Game.p.flags[_flag(k)] = true; Sfx.play("discover", .7); Game.thump.emit(.25); tale(q.tale); loosened(k); for i in q.items.size(): gift(q.items[i], world(q.at) + Vector2(-.8 + i * 1.8, 1.0), 6)
func loosened(_k: String) -> void: pass

func mind(dt: float, sp: Vector2, ping: bool) -> void:
	var sub := eco.sub; var inside := here(sp); var r: Dictionary = book.res; _pull -= dt; shy = maxf(shy - dt, 0); var want := Vector2(sin(eco.time * float(r.roam[2])) * float(r.roam[0]), sin(eco.time * float(r.roam[2]) * 1.7 + 1.0) * float(r.roam[1]))
	if inside and ping: flush = 1.0; tale("answer"); Sfx.play("whale", .45, 1.7)
	flush = move_toward(flush, 0, dt * .35)
	if inside and sub.noise > .72 and world(spot()).distance_to(sp) < 13.0 and shy <= 0: shy = 7.0
	calm_t = calm_t + dt if inside and sub.noise < .42 and shy <= 0 else 0.0
	if shy > 0 and float(r.speed) > 0.0: state = "away"; want += Vector2(signf(world(spot()).x - sp.x) * 420.0, -40)
	elif calm_t > 2.0 and float(r.speed) > 0.0: state = "visiting"; var side := signf(spot().x - paint_px(sp).x + .01); want = paint_px(sp) + Vector2(r.beside.x * side, r.beside.y) - (bits[main_bit()].pv as Vector2)
	else: state = "calm"
	var go := (want - off).limit_length(float(r.speed) * (1.7 if shy > 0 else 1.0)); drift = drift.lerp(go, 1.0 - exp(-dt * 1.3)); off += drift * dt
	if absf(drift.x) > 26.0: face = move_toward(face, signf(drift.x) * float(r.face), dt * 2.4)
	elif state == "calm": face = move_toward(face, 1.0, dt * 1.2)
	var close := world(spot()).distance_to(sp) < 7.5; with_t = with_t + dt if state == "visiting" and close else 0.0
	if with_t > 3.0: tale("visit")
	if inside:
		if state == "visiting": hint = "Keep quiet: it is coming to look at you" if not close else ""
		_chimes(sp)
	for k in ring_glow: ring_glow[k] = move_toward(ring_glow[k], .22 if ring_of.has(k) else 0.0, dt * .8)
	extra(dt, sp, ping, inside)
func extra(_dt: float, _sp: Vector2, _ping: bool, _inside: bool) -> void: pass

func _chimes(sp: Vector2) -> void:
	var c: Dictionary = book.get("chimes", {}); if c.is_empty(): return
	for i in c.bits.size():
		var k: String = c.bits[i]; var near := world(c.at[i]).distance_to(sp) < float(c.r)
		if near and not ring_of.has(k):
			ring_of[k] = true; ring_glow[k] = 1.6; Sfx.play("discover", .5, [.75, .94, 1.12, 1.5, 1.68][i]); Game.puff.emit(world(c.at[i]), .6)
			if ring_of.size() == c.bits.size(): tale(c.tale); for q in ring_glow: ring_glow[q] = 2.4
			if ring_of.size() == c.bits.size() and not Game.p.flags.get(_flag("chimes"), false): Game.p.flags[_flag("chimes")] = true; gift(c.gift, sp + Vector2(0, 2.4), 6)
	if hint == "" and ring_of.size() > 0 and ring_of.size() < c.bits.size(): hint = c.hint % [ring_of.size(), c.bits.size()]

func step_body(_dt: float) -> void:
	var g := eco.time; var r: Dictionary = book.res; var f := signf(face) * maxf(absf(face), .12)
	for k in r.bits:
		place(k, (bits[k].pv as Vector2) + off, clampf(drift.y * .0011, -.3, .3) * f * float(r.face), f); var L: Array = []
		for q in r.bends: L.append([q[0], q[1], q[2], sin(g * float(q[4]) * (1.0 + drift.length() * .003) + float(q[5])) * float(q[3])])
		if L.size(): bends(k, L)
		bits[k].m.set_shader_parameter("glow", float(r.glow) + flush * .9)
	for k in book.get("sway", {}): var q: Array = book.sway[k]; place(k, bits[k].pv, sin(g * float(q[1]) + bits[k].pv.x) * float(q[0]) * (1.0 + float(ring_glow.get(k, 0.0)) * 1.5))
	for k in ring_glow: bits[k].m.set_shader_parameter("glow", ring_glow[k])
	for k in book.get("drift", {}): var q: Array = book.drift[k]; place(k, (bits[k].pv as Vector2) + Vector2(sin(g * float(q[2])) * float(q[0]), sin(g * float(q[2]) * 2.3) * float(q[1])), sin(g * float(q[2]) * 2.3 + 1.2) * .03); bits[k].m.set_shader_parameter("glow", flush * .35)
	for k in work:
		bits[k].m.set_shader_parameter("shine", 1.0 if _pull > 0 else 0.0); var q: Dictionary = book.seams[k]
		if q.has("turn"): place(k, bits[k].pv, work[k] * TAU * float(q.turn))
		else: bits[k].m.set_shader_parameter("gone", work[k] * .98); bits[k].n.visible = work[k] < 1.0
	var w := world(spot()); pos = Vector3(w.x, w.y, -4.0); position = pos; frame = centre - w
