class_name School
extends Node3D
## A shoal rendered as one MultiMesh. Members hold elastic slots around a wandering leader and
## scatter from threats, so dozens stay cheap while still reading as individuals.

var eco: Ecosystem
var id: String
var def: Dictionary
var home: Vector2
var center: Vector2
var lead_vel := Vector2.ZERO
var state := "schooling"
var n := 0
var variant_of := -1         # index of an unusual individual, if any
var variant := 0
var size_k := 1.0
var alarm := 0.0
var rng := RandomNumberGenerator.new()
var P := PackedVector3Array()
var V := PackedVector3Array()
var slot := PackedVector3Array()
var face := PackedFloat32Array()
var ph := PackedFloat32Array()
var sz := PackedFloat32Array()
var mm: MultiMesh
var _goal := Vector2.ZERO
var _t := 0.0
var _threat_at := Vector2.ZERO
var _tight := 1.0
var fixed_n := 0              # aquarium shoals are exactly as large as the player made them
var taken := 0
var painted := false

func setup(e: Ecosystem, sid: String, at: Vector2, sd: int) -> void:
	eco = e; id = sid; def = Data.species[sid]; painted = PaintedSkin.has(sid); home = at; center = at; _goal = at; rng.seed = sd
	n = rng.randi_range(int(def.group[0]), int(def.group[1])) if fixed_n == 0 else fixed_n; size_k = clampf(rng.randfn(1, .07), .8, 1.25)
	if fixed_n == 0 and rng.randf() < .10 * minf(n / 8.0, 1.6): variant = Ecosystem.roll_variant(rng, 5.0); if variant: variant_of = rng.randi() % n
	mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true; mm.mesh = PaintedSkin.quad(id) if PaintedSkin.has(id) else eco.mesh_of(id); mm.instance_count = n; for i in n: mm.set_instance_color(i, Color.WHITE)
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.extra_cull_margin = 60; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = eco.school_material(id); add_child(mi)
	var sp := float(def.scale) * (1.15 if n < 12 else .95); var spread := pow(n, .5) * sp * .8
	for i in n:
		var a := rng.randf() * TAU; var r := sqrt((i + .5) / n)
		slot.append(Vector3(cos(a) * r * spread * 1.55, sin(a) * r * spread * .72, rng.randf_range(def.z[0], def.z[1]) if i % 4 else rng.randf_range(-1, 1)))
		P.append(Vector3(at.x, at.y, 0) + slot[i]); V.append(Vector3.ZERO); face.append(1.0); ph.append(rng.randf()); sz.append(clampf(rng.randfn(1, .10), .7, 1.4))

## One fish leaves with the bell. The rest close up.
func take(i: int) -> int:
	var v := variant if i == variant_of else 0
	P.remove_at(i); V.remove_at(i); slot.remove_at(i); face.remove_at(i); ph.remove_at(i); sz.remove_at(i)
	n -= 1; taken += 1; mm.instance_count = n
	if i == variant_of: variant_of = -1
	elif i < variant_of: variant_of -= 1
	return v

func threat(p: Vector2, amount: float) -> void:
	_threat_at = p; alarm = maxf(alarm, amount)

func radius() -> float: return float(def.scale) * .5

func step(dt: float) -> void:
	_t += dt; alarm = maxf(alarm - dt * .45, 0)
	var sub := eco.sub; var sp := float(def.speed); var ds := center.distance_to(sub.planar())
	var push := sub.noise * float(def.skit) * (1.7 if sub.boosting else 1.0) + (absf(float(def.light)) * .6 if float(def.light) < 0 and sub.lights and ds < 13 else 0.0)
	if ds < 5.0 + push * 7.0 and push > .22: threat(sub.planar(), clampf(push * 1.5, 0, 1))
	if _t > 9.0 or center.distance_to(_goal) < 1.5:
		_t = 0
		for k in 6:
			var g := home + Vector2(rng.randf_range(-1, 1), rng.randf_range(-.4, .4)) * float(def.radius)
			g = eco.within(g, 1.5) if eco.pen.has_area() else Vector2(g.x, clampf(g.y, def.y[0], def.y[1]))
			if eco.stream.clearance(g) > (2.0 if not eco.pen.has_area() else 1.1): _goal = g; break
	state = "scattering" if alarm > .55 else "schooling"
	var want := (_goal - center).normalized() * sp * (.35 if not eco.is_awake(def) else .75)
	if alarm > .1: want += (center - _threat_at).normalized() * sp * 1.8 * alarm
	want += eco.avoid(center, 3.0) * sp * 1.5
	lead_vel = lead_vel.lerp(want, dt * 1.6); center += lead_vel * dt
	_tight = lerpf(_tight, 1.0 + (1.3 if alarm > .55 else -.25 * alarm), dt * 2.0)
	var ang := lead_vel.angle() if lead_vel.x > 0 else PI - lead_vel.angle(); ang = clampf(wrapf(ang, -PI, PI), -.6, .6) * signf(lead_vel.x)
	var c := cos(ang); var s := sin(ang); var t := eco.time; var scl := (1.0 if painted else float(def.scale)) * size_k; var sp2 := sub.planar()
	for i in n:
		var o := slot[i] * _tight; var p := P[i]
		var wob := Vector2(sin(t * .7 + ph[i] * 40.0), cos(t * .53 + ph[i] * 57.0)) * .45
		var tx := center.x + o.x * c - o.y * s + wob.x; var ty := center.y + o.x * s + o.y * c + wob.y
		var ax := (tx - p.x) * 2.2; var ay := (ty - p.y) * 2.2
		if absf(p.z) < 3.5:           # part around the hull
			var dx := p.x - sp2.x; var dy := p.y - sp2.y; var d2 := dx * dx * .35 + dy * dy
			if d2 < 7.0: var k := (7.0 - d2) * 2.6 / sqrt(d2 + .1); ax += dx * k; ay += dy * k * 1.6
		if alarm > .3:
			var ex := p.x - _threat_at.x; var ey := p.y - _threat_at.y; var e2 := ex * ex + ey * ey
			if e2 < 40.0: var q := alarm * 60.0 / (e2 + 3.0); ax += ex * q; ay += ey * q
		var v := V[i]; v.x += (ax - v.x * 1.9) * dt; v.y += (ay - v.y * 2.2) * dt
		var lim := sp * (3.4 if alarm > .4 else 1.7); var l := Vector2(v.x, v.y).length()
		if l > lim: v *= lim / l
		p.x += v.x * dt; p.y += v.y * dt; p.z += (o.z - p.z) * dt * .4
		P[i] = p; V[i] = v
		var ds_ := v.x if absf(v.x) > .3 else face[i]
		face[i] = move_toward(face[i], signf(ds_), dt * 4.0)
		var yaw := (1.0 - face[i]) * PI * .5 - .2 * face[i]; var pit := clampf(v.y / (absf(v.x) + 1.4), -.7, .7)
		var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, pit)
		mm.set_instance_transform(i, Transform3D(b.scaled_local(Vector3.ONE * scl * sz[i]), p))
		mm.set_instance_custom_data(i, Color(ph[i], clampf(l / sp, .25, 2.0), (1.0 + variant) if i == variant_of else ph[i] * .99, 0))
