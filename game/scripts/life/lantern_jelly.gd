class_name LanternJelly
extends Giant
## The Cathedral. Mindless, enormous and lit from within. Its threads fire in waves; between waves they are only light.

const K := .94
const FLOOR := -459.6
const REST := 6.5
const WARN := 1.6
const LIVE := 2.4
var bell: MeshInstance3D
var mats: Array = []
var threads: MultiMeshInstance3D
var tm: ShaderMaterial
var roots: Array = []         # {x, len}
var drag := Vector2(-1.2, 0)
var _last := Vector3.ZERO
var _in := false
var _clean := true
var _sting := 0.0
var _lamp: OmniLight3D
var _side := 0.0
func names() -> Dictionary: return {"drifting": "drifting", "flaring": "defending territory"}
func radius() -> float: return 12.0
func model() -> String: return "lantern_jelly"
func glass(kind: int, order: int, sd := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/medusa.gdshader"); m.render_priority = order; m.set_shader_parameter("kind", kind); m.set_shader_parameter("seed", sd); mats.append(m); return m
func build() -> void:
	state = "drifting"; home = Vector2(1344.5, -446.6); pos = Vector3(home.x, home.y, -9.5); stage = Rect2(1258, -460, 160, 58); frame = Vector2(-6, -4); view_size = 30.0; scale = Vector3.ONE * K; _last = pos
	threads = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = parts.Thread; mm.instance_count = 84; threads.multimesh = mm; tm = glass(3, 1); threads.material_override = tm; threads.custom_aabb = AABB(Vector3(-4000, -4000, -200), Vector3(8000, 8000, 400)); add_child(threads)
	for i in 84:
		var a := i * 2.39996; var r := 12.6 * sqrt((i + .5) / 84.0) * rng.randf_range(.85, 1.05); var p := Vector3(cos(a) * r, -1.2, sin(a) * r * .55); var ln: float = rng.randf_range(.72, 1.02) * (home.y - 1.2 - FLOOR); mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p)); mm.set_instance_custom_data(i, Color(p.x, p.z, ln, rng.randf())); roots.append({"x": p.x, "len": ln, "z": p.z})
	var k := 0
	for q in [["FrillB", 5.4, -1.0, -2.4, 1.0], ["FrillB", 3.0, -1.2, 1.6, .95], ["FrillC", 1.2, -1.0, -1.6, .75], ["FrillA", -3.8, -1.0, -1.0, .92], ["FrillC", -2.6, -1.0, 1.0, .82], ["FrillA", .2, -1.4, 2.2, .86], ["Collar", -4.6, -.6, 2.6, 1.2], ["Collar", 1.8, -.4, 3.2, 1.3], ["Collar", 5.6, -.4, 1.6, 1.1], ["Collar", -1.4, -.4, 3.4, 1.4]]:
		k += 1; var f := part(parts[q[0]], glass(2, 2, k * 1.7), self); f.position = Vector3(q[1], q[2], q[3]); f.scale = Vector3.ONE * float(q[4])
	bell = part(parts.Bell, glass(0, 3), self); mesh = bell; var c := part(parts.Core, glass(1, 4), self); c.position = Vector3(1.6, 3.2, 2.0); c.scale = Vector3.ONE
	_lamp = OmniLight3D.new(); _lamp.light_color = Color("ff70d0"); _lamp.omni_range = 22; _lamp.light_energy = 3.0; add_child(_lamp); _lamp.position = Vector3(1.0, -4.0, 8.0)

func phase() -> float: return fmod(eco.time, REST + WARN + LIVE)
func live() -> bool: return phase() > REST + WARN
func mind(dt: float, sp: Vector2, ping: bool) -> void:
	var sub := eco.sub; state = "flaring" if live() else "drifting"; pos.x = home.x + sin(eco.time * .043) * 5.0; pos.y = home.y + sin(eco.time * .071) * 1.1; var u := sp - plan(); var within_ := absf(u.x) < 12.4 and u.y < -1.0 and u.y > -14 and not sub.docked; _sting -= dt
	if within_:
		if not _in: _clean = true; _side = signf(u.x)
		if live():
			for r in roots:
				if absf(r.z) < 4.6 and absf(r.x * K - u.x - drag.x * .4) < 1.0 and -u.y < r.len and _sting <= 0:
					_sting = .9; _clean = false; sub.hurt(3.0, "collision"); sub.battery = maxf(sub.battery - 7.0, 0); Sfx.play("deny", .7, 1.7); Game.thump.emit(.25); shove(Vector2(0, -20)); break
			hint = "Threads live"
		elif phase() > REST: hint = "The threads are brightening. Hold clear of them"
		if absf(u.x - 1.5) < 4.5 and u.y > -8.0: hint = hint if hint != "" else "Charging from the lantern"; sub.battery = minf(sub.battery + dt * 7.0, float(sub.def.battery)); if t > 0 and _clean: trust += dt; if trust > 3.0: tale("lantern")
	elif _in:
		if _clean and _side != 0 and signf(u.x) != _side: tale("curtain")
		trust = 0
	_in = within_
	if ping and stage.has_point(sp): eco.time += 0.0; flush = 1.0
	flush = move_toward(flush, 0, dt * .4); solid(plan() + Vector2(0, 3.5), 5.0, 3.0); solid(plan() + Vector2(-7, 2.0), 3.6, 3.0); solid(plan() + Vector2(7, 2.0), 3.6, 3.0)

func step_body(dt: float) -> void:
	var g := eco.time; var c := fmod(g / 5.2, 1.0); var beat := pow(sin(clampf(c / .42, 0, 1) * PI), 1.4); var v := (pos - _last) / maxf(dt, .001) if dt > 0 else Vector3.ZERO; _last = pos; drag = drag.lerp(Vector2(-1.3 - v.x * 2.0, beat * .8), minf(dt, 1)); position = pos + Vector3(0, beat * .5, 0); rotation.z = -.05 + sin(g * .13) * .02
	var charge := smoothstep(REST, REST + WARN, phase()) * (1.0 - smoothstep(REST + WARN + LIVE - .4, REST + WARN + LIVE, phase()))
	for m in mats: m.set_shader_parameter("beat", beat); m.set_shader_parameter("glow", .75 + beat * .35 + flush * .8 + charge * .3); m.set_shader_parameter("drag", drag)
	tm.set_shader_parameter("charge", charge); _lamp.light_energy = 2.4 + beat * 1.4 + charge
