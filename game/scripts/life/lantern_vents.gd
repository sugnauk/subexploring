class_name LanternVents
extends PaintedPlace
## The vents of 4,820 m and the string of lanterns above them (art/paint/vents.py). The string answers sound with light, and comes down to boats that put their lamps out.
## Two seams of gold can be worked loose by hand.

const SEAMS := {"gold_a": Vector2(1385, 610), "gold_b": Vector2(1490, 505)}
const CRABS := {"crab_a": 26.0, "crab_b": 18.0, "crab_c": 20.0, "crab_d": 24.0, "crab_e": 14.0}
const THROATS := [Vector2(1015, 440), Vector2(1300, 235)]
var wave := -1.0
var low := 0.0
var dark_t := 0.0
var work := {"gold_a": 0.0, "gold_b": 0.0}
var _walk := {}
var _pull := 0.0

func names() -> Dictionary: return {"calm": "drifting", "near": "investigating"}
func build() -> void:
	open_at(Vector2(1312, -383.9), "vents", {"string": [60, 8]}); for k in CRABS: _walk[k] = [0.0, 0.0, rng.randf_range(0, 6)]
	var done := int(Game.p.flags.get("seams", 0)); if done & 1: work.gold_a = 1.0
	if done & 2: work.gold_b = 1.0
func seam(sp: Vector2) -> String:
	for k in SEAMS: if work[k] < 1.0 and world(SEAMS[k]).distance_to(sp) < 4.4: return k
	return ""
func can_tug(sp: Vector2) -> bool: return seam(sp) != ""
func tug_text() -> String: return "Work the gold loose  %d%%" % int(work.get(seam(eco.sub.planar()), 0.0) * 100)
func tug(dt: float) -> void:
	var k := seam(eco.sub.planar()); if k == "": return
	var was: float = work[k]; work[k] = minf(was + dt / 3.4, 1.0); _pull = .2; if int(was * 5) != int(work[k] * 5): Sfx.play("creak", .4, 1.6); Game.puff.emit(world(SEAMS[k]), .5)
	if work[k] >= 1.0:
		Game.p.flags["seams"] = int(Game.p.flags.get("seams", 0)) | (1 if k == "gold_a" else 2); Sfx.play("discover", .7); Game.thump.emit(.25); tale("seam"); var w := world(SEAMS[k]); for i in 2: gift("ore" if i else "sulphur", w + Vector2(-1.2 + i * 2.2, .8), 4)
func mind(dt: float, sp: Vector2, ping: bool) -> void:
	var sub := eco.sub; var inside := here(sp); _pull -= dt
	if wave >= 0: wave += dt * 520.0; if wave > 2000: wave = -1.0
	if inside and ping and wave < 0: wave = 0.0; Sfx.play("whale", .5, 2.2); tale("answer")
	var dark: bool = inside and not sub.lights and sub.noise < .5; low = move_toward(low, 1.0 if dark else 0.0, dt * (.22 if dark else .4)); state = "near" if low > .5 else "calm"
	dark_t = dark_t + dt if low > .9 else 0.0
	if low > .9: sub.battery = minf(sub.battery + dt * 3.0, float(sub.def.battery))
	if dark_t > 3.0: tale("dark")
	if inside:
		if low > .1: hint = "It is coming down to you"
		elif not "dark" in Game.findings(id) and sub.lights and absf(sp.x - world(Vector2(560, 0)).x) < 12.0: hint = "It keeps away from your lamps. Put them out (%s)" % Settings.key_name("lights")
		for th in THROATS:
			var w := world(th); var d := sp - w; if absf(d.x) < 1.8 and d.y > -.5 and d.y < 9.0: shove(Vector2(d.x * 1.5, 13.0 * (1.0 - d.y / 10.0))); if d.y < 3.0 and not sub.def.heat: sub.hurt(dt * 7.0, "heat", true); hint = "Boiling water. It will throw you upward"
	for k in CRABS:
		var c: Array = _walk[k]; var home_: Vector2 = bits[k].pv; var gap := world(home_ + Vector2(c[0], 0)).x - sp.x; var fear := inside and world(home_).distance_to(sp) < 5.0; c[2] -= dt
		if fear: c[1] = signf(gap) * 34.0
		elif c[2] < 0: c[2] = rng.randf_range(1.5, 5.0); c[1] = [0.0, 0.0, 11.0, -11.0].pick_random()
		c[0] = clampf(c[0] + c[1] * dt, -CRABS[k], CRABS[k]); if absf(c[0]) >= CRABS[k] and not fear: c[1] = 0.0
func step_body(_dt: float) -> void:
	var g := eco.time; for k in CRABS: var c: Array = _walk[k]; var go := absf(c[1]) > 1.0; place(k, (bits[k].pv as Vector2) + Vector2(roundf(c[0]), -absf(sin(g * 11.0)) * 2.0 if go else 0.0), sin(g * 11.0) * .03 if go else 0.0)
	var dn := low * 150.0; place("string", (bits.string.pv as Vector2) + Vector2(sin(g * .11) * 26.0, dn + sin(g * .23) * 8.0)); var L: Array = []
	for i in 3: L.append([Vector2(420 - i * 160, 170 + i * 20), Vector2(-1, .1), 200.0, sin(g * .5 + i * 1.1) * .07 - low * .05]); L.append([Vector2(700 + i * 190, 110), Vector2(1, 0), 220.0, sin(g * .5 + 2.0 + i * 1.1) * .06 + low * .04])
	bends("string", L); var m: ShaderMaterial = bits.string.m; m.set_shader_parameter("run", Vector3(wave, 170.0, 2.2 if wave >= 0 else 0.0)); m.set_shader_parameter("glow", .1 + low * .5 + flush * .3); pos = Vector3(world(Vector2(520, 130 + dn)).x, world(Vector2(520, 130 + dn)).y, -4.2); position = pos; frame = centre - Vector2(pos.x, pos.y)
	for k in SEAMS: bits[k].m.set_shader_parameter("gone", work[k] * .98); bits[k].n.visible = work[k] < 1.0; bits[k].m.set_shader_parameter("shine", 1.0 if _pull > 0 else 0.0)
