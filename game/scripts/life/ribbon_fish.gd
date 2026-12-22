class_name RibbonFish
extends PaintedGiant
## The oarfish of Ribbon Deep, cut from its painting (art/paint/oarfish.py). Its body is one painted strip that follows wherever its neck has been.
## At rest that trail is the curve it was painted along. A quiet visitor is taken for a ride: keep to its wake. A loud one gets a ring drawn round it, and the ring closes.
## hanging -> leading -> settling -> hanging | warning -> ringing -> settling

const STEP := 10.0                           # painting pixels between trail points
const NODES := 35
const FACE := [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, 1, 1, 1, 1, 1, 1, 1, 1]      # which edge carries the fin: the strip is twisted once, and turns back at the tail
const TOUR := [Vector2(700, 440), Vector2(150, 300), Vector2(-420, 40), Vector2(-900, 330), Vector2(-420, 690), Vector2(240, 500), Vector2(800, 210), Vector2(1400, -60), Vector2(1980, 160), Vector2(2280, 480), Vector2(1850, 760), Vector2(1300, 660)]
const RIDE := 15.0                           # seconds in the wake
const WAKE := 300.0
const RING := 330.0
const TELL := 2.2
const SHUT := 3.6                            # from the start of the ring until it fires
var rest: Array[Vector3] = []                # x, y, heading of each node as painted
var arc := PackedFloat32Array()
var rail := PackedVector2Array()             # the painted curve, tail first: the way home
var trail := PackedVector2Array()            # where the neck has been, newest first
var course := PackedVector2Array()
var along := 0.0
var speed := 0.0
var loose := 0.0                             # 0 as painted, 1 swimming free
var ride := 0.0
var lost_t := 0.0
var ring := Vector2.ZERO
var ring_t := -1.0
var flash := 0.0
var cur: Array = []                          # per node: Vector4(x, y, heading, mirror)
var _shock := 0.0
var _caught := false
var _trust := 0.0

func names() -> Dictionary: return {"hanging": "resting", "leading": "roaming", "settling": "roaming", "warning": "displaying", "ringing": "defending territory"}
func radius() -> float: return 10.0
func build() -> void:
	centre = Vector2(1130, -454.1); state = "hanging"; stage = Rect2(1068, -470, 124, 46); view_size = 28.6; pin = .85
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/oarfish/rig.json"))._; load_rig("oarfish", {"crest": [20, 14], "fins": [12, 6], "loop": [30, 6], "spark_a": [16, 4], "spark_b": [16, 4], "spark_c": [20, 6], "spark_d": [12, 3], "gel0": [3, 8], "gel1": [3, 8], "gel2": [3, 8], "gel3": [3, 8], "gel4": [4, 10], "gel5": [3, 8], "gel6": [3, 8]}); mesh = bits.body.n; mat = bits.body.m
	var c: Array = info.body; var s := 0.0
	for i in NODES:
		var a := _v(c[maxi(i - 1, 0)]); var b := _v(c[mini(i + 1, NODES - 1)]); var h := (b - a).angle(); if i > 0: h = rest[i - 1].z + wrapf(h - rest[i - 1].z, -PI, PI); s += _v(c[i]).distance_to(_v(c[i - 1]))
		rest.append(Vector3(c[i][0], c[i][1], h)); arc.append(s); cur.append(Vector4(c[i][0], c[i][1], h, 1.0))
	bits.head.m.set_shader_parameter("crisp", .42); _strip(info.edge); trail = _even(PackedVector2Array(rest.map(func(q): return Vector2(q.x, q.y)))); rail = trail.duplicate(); rail.reverse()
static func _v(a: Array) -> Vector2: return Vector2(a[0], a[1])
static func _even(P: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([P[0]]); var left := STEP
	for i in P.size() - 1:
		var a := P[i]; var b := P[i + 1]; var d := a.distance_to(b)
		while d >= left and d > 0: a = a.move_toward(b, left); out.append(a); d -= left; left = STEP
		left -= d
	return out

## The strip: vertices keep their painted place (metres from the pivot) and their position along the body.
func _strip(edge: Array) -> void:
	var b: Dictionary = bits.body; var q: Dictionary = rig.body; var u := 1.0 / ppm / deep(b.z); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in NODES - 1:
		for sub in 4:
			for v in 6:
				for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
					var s: float = i + (sub + c.x) / 4.0; var f: float = (sub + c.x) / 4.0; var w: float = (v + c.y) / 6.0; var p := _v(edge[i][0]).lerp(_v(edge[i + 1][0]), f).lerp(_v(edge[i][1]).lerp(_v(edge[i + 1][1]), f), w)
					st.set_uv(Vector2((p.x - q.at[0]) / q.at[2], (p.y - q.at[1]) / q.at[3])); st.set_normal(Vector3.BACK); var o := (p - (b.pv as Vector2)) * u; st.add_vertex(Vector3(o.x, -o.y, s))
	(b.n as MeshInstance3D).mesh = st.commit(); var R := PackedVector4Array(); for r in rest: R.append(Vector4(r.x - b.pv.x, r.y - b.pv.y, r.z, 0))
	b.m.set_shader_parameter("rig", 4); b.m.set_shader_parameter("mpp", u); b.m.set_shader_parameter("rest", R)

# ---------------------------------------------------------------- the mind
func neck() -> Vector2: return trail[0]
func wake(q: Vector2) -> float:               # how far from the front half of its body
	var best := 1e9; for i in 16: best = minf(best, Vector2(cur[i].x, cur[i].y).distance_to(q))
	return best
func mind(dt: float, sp: Vector2, ping: bool) -> void:
	var sub := eco.sub; var here := stage.has_point(sp) and not sub.docked; var q := paint_px(sp); flash = move_toward(flash, 0, dt * 1.6); _shock -= dt
	match state:
		"hanging":
			loose = move_toward(loose, 0, dt); speed = 0; var calm := here and sub.noise < .4
			temper = maxf(temper + (dt * maxf(sub.noise - .46, 0) * .7 if here else 0.0) + (.5 if ping and here else 0.0) - dt * .05, 0)
			_trust = _trust + dt if calm and q.distance_to(Vector2(960, 480)) < 1000.0 else maxf(_trust - dt, 0)
			if calm and t > 3.0: hint = "It is looking you over. Keep the motors quiet"
			if temper > .8 and cool <= 0: _enter("warning"); Sfx.play("creak", .9, 1.7); Game.thump.emit(.3)
			elif _trust > 7.0 and cool <= 0: _trust = 0; tale("watch"); _lead()
		"leading":
			loose = move_toward(loose, 1.0, dt * .5); var d := wake(q); var close := d < WAKE; ride += dt if close else 0.0; lost_t = 0.0 if close or not here else lost_t + dt
			speed = lerpf(speed, 330.0 if close else 130.0 if d < 900.0 else 80.0, minf(dt * 1.2, 1)); hint = "Stay in its wake  %d%%" % int(clampf(ride / RIDE, 0, 1) * 100) if close else "It is leading you somewhere. Catch up and stay close"
			if close and sub.battery < sub.def.battery: sub.battery = minf(sub.battery + dt * 3.0, float(sub.def.battery))
			if ride >= RIDE and not "ride" in Game.findings(id): tale("ride"); Game.toast.emit("It has shown you its road", "good"); Sfx.play("whale", .8, 1.6); flash = 1.0; _given = 0; for i in 3: gift(["lumen", "golden_pearl", "lumen"][i], sp + Vector2(3.0 + i * 1.6, sin(i * 2.0) * 1.5), 9)
			if _advance(dt): _home()
		"warning":
			hint = "Its crest is up. Go silent, or be ready to run"; speed = 0; if not here or t > 1.4 and sub.noise < .2: temper = 0; _enter("hanging")
			elif t > TELL: _ring(q)
		"ringing":
			loose = move_toward(loose, 1.0, dt * 1.4); speed = lerpf(speed, 980.0, minf(dt * 1.6, 1)); var done := _advance(dt)
			if ring_t < 0 and along * STEP > _approach: ring_t = 0
			if ring_t >= 0:
				ring_t += dt; var inside := q.distance_to(ring) < RING; hint = "It is closing a ring round you. Get out, or dash through its body" if inside else "Outside the ring. Keep away from it"
				if ring_t < SHUT and ring_t + dt >= SHUT:
					flash = 1.6; Sfx.play("thud", 1.0, 1.6); Sfx.play("jet", 1.0, 1.8); Game.thump.emit(.9); _caught = inside
					if inside: sub.hurt(14.0, "shock"); sub.battery = maxf(sub.battery - 30.0, 5.0); Game.toast.emit("It has emptied itself into your hull", "bad")
					else: tale("ring"); Game.toast.emit("Slipped the ring", "good")
			if ring_t < SHUT and loose > .8 and _shock <= 0 and sub.safe <= 0:
				for i in range(0, 24):
					if Vector2(cur[i].x, cur[i].y).distance_to(q) < 62.0 + float(sub.rig.radius) * ppm * .6: _shock = 1.2; sub.hurt(5.0, "shock"); flash = maxf(flash, .7); var a := (q - Vector2(cur[i].x, cur[i].y)).normalized(); sub.apply_central_impulse(Vector3(a.x, -a.y, 0) * 5.0 * sub.mass); Sfx.play("deny", .8, 1.6); break
			if done or ring_t > SHUT + .8: temper = 0; cool = 16.0; _home()
		"settling":
			speed = lerpf(speed, 420.0, minf(dt * .8, 1)); var left := (course.size() - along) * STEP; loose = move_toward(loose, clampf(left / 1200.0, 0, 1), dt * .8)
			if _advance(dt): trail = rail.duplicate(); trail.reverse(); _enter("hanging"); cool = maxf(cool, 8.0)
	flush = move_toward(flush, {"warning": .5, "ringing": .7}.get(state, 0.0), dt)
var _approach := 0.0

## Moves the neck along its course, laying trail. True at the end of it.
func _advance(dt: float) -> bool:
	along += speed * dt / STEP; var n := mini(int(along), course.size() - 1)
	while _laid < n: _laid += 1; trail.insert(0, course[_laid])
	if trail.size() > 420: trail.resize(420)
	return along >= course.size() - 1
var _laid := 0
func _go(P: PackedVector2Array) -> void:
	# a smooth line through the points, starting where the neck is and the way it is heading
	var out := PackedVector2Array(); var head := (trail[0] - trail[4]).normalized(); var K := PackedVector2Array([trail[0] - head * 200.0, trail[0], trail[0] + head * 160.0]); K.append_array(P)
	for i in range(1, K.size() - 2): for j in 12: out.append(K[i].cubic_interpolate(K[i + 1], K[i - 1], K[i + 2], j / 12.0))
	out.append(K[K.size() - 2]); course = _even(out); along = 0.0; _laid = 0
func _lead() -> void: ride = 0; lost_t = 0; _enter("leading"); _go(PackedVector2Array(TOUR)); Sfx.play("whale", .6, 1.8)
func _home() -> void:
	_enter("settling"); var a := rail[0]; var d := (rail[6] - rail[0]).normalized(); var side := trail[0]; var P := PackedVector2Array(); if side.x < a.x + 300.0: P.append(Vector2(a.x + 420.0, clampf(side.y, 420, 800)) if side.x > a.x - 400 else Vector2(a.x - 200, 860)); P.append(a - d * 420.0 + Vector2(120, 60))
	P.append(a - d * 160.0); P.append(a); P.append(a + d * 40.0); _go(P); while course.size() > 0 and course[-1].distance_to(a) > STEP and (course[-1] - a).dot(d) > 0: course.resize(course.size() - 1)
	course.append_array(rail)
func _ring(q: Vector2) -> void:
	_enter("ringing"); ring_t = -1.0; ring = q; _caught = false; var from := (trail[0] - q); var P := PackedVector2Array(); var a0 := from.angle(); var way := 1.0 if from.cross(trail[0] - trail[4]) > 0 else -1.0
	for i in 26: P.append(q + Vector2.from_angle(a0 + way * (.5 + i * .5)) * (RING + 120.0 - minf(i * 6.0, 90.0)))
	_go(P); _approach = maxf(from.length() - RING, 0.0) + 160.0; Sfx.play("jet", .8, .9)

# ---------------------------------------------------------------- the body
func step_body(dt: float) -> void:
	var g := eco.time; var frac := (along - _laid) * STEP if course.size() > 0 and state != "hanging" else 0.0; var amp := lerpf(7.0, 16.0, loose) * (1.0 + flush); var last := 0.0
	for i in NODES:
		var x := maxf(arc[i] - frac, 0.0) / STEP; var k := mini(int(x), trail.size() - 2); var p := trail[k].lerp(trail[k + 1], clampf(x - k, 0, 1)); if arc[i] < frac and k == 0: p = trail[0] + (trail[0] - trail[1]) * ((frac - arc[i]) / STEP)
		var a := trail[maxi(k - 7, 0)]; var b := trail[mini(k + 8, trail.size() - 1)]; var h := (b - a).angle(); if i == 0 and k < 7: h = (trail[8] - trail[0]).angle()
		var ref: float = last if i > 0 else rest[0].z + wrapf(cur[0].z - rest[0].z, -PI, PI); h = ref + wrapf(h - ref, -PI, PI); last = h
		if loose < .999 and state in ["hanging", "warning", "settling"]: h = lerpf(rest[i].z + wrapf(h - rest[i].z, -PI, PI), h, loose) if absf(wrapf(h - rest[i].z, -PI, PI)) > .6 else lerpf(rest[i].z + wrapf(h - rest[i].z, -PI, PI) * loose, h, loose)
		var wave := sin(g * (1.3 + loose * 2.2) - arc[i] * .0052) * amp * smoothstep(0, 500.0, arc[i]) + sin(g * .6 - arc[i] * .0021) * amp * .7; var nrm := Vector2(-sin(h), cos(h)); p += nrm * wave
		var up := -float(FACE[i]) * nrm.y * _side(i); var m := lerpf(1.0, clampf(up * 2.6, -1.0, 1.0), loose); if absf(m) < .16: m = .16 * signf(m + .0001)
		cur[i] = Vector4(p.x, p.y, h, m)
	var C := PackedVector4Array(); var pv: Vector2 = bits.body.pv; for c in cur: C.append(Vector4(c.x - pv.x, c.y - pv.y, c.z, c.w))
	bits.body.m.set_shader_parameter("cur", C); var M := frame_of(0)
	for k in ["head", "crest", "fins"]: _place_m(k, M)
	var q := paint_px(eco.sub.planar()) if eco.sub else Vector2.ZERO; var flare := 1.0 if state in ["warning", "ringing"] else 0.0; var trailing := loose * .22
	bends("crest", [[Vector2(1180, 90), Vector2(1, -.25), 330.0, sin(g * 1.1) * .09 + trailing], [Vector2(985, 300), Vector2(.5, -1), 240.0, sin(g * .8 + .8) * .045 + trailing - flare * (.16 + .05 * sin(g * 14.0))]]); bends("fins", [[Vector2(1180, 420), Vector2(1, .4), 150.0, sin(g * 1.3) * .16], [Vector2(1090, 372), Vector2(1, .5), 110.0, sin(g * 1.0 + 1.0) * .08]])
	pos = Vector3(world(trail[0]).x, world(trail[0]).y, -3.0); position = pos; frame = centre - world(trail[0]); pin = lerpf(.85, .0, loose)
	bends("loop", [[Vector2(760, 180), Vector2(1, 0), 260.0, sin(g * .5) * .07], [Vector2(480, 220), Vector2(-1, .35), 260.0, sin(g * .5 + 1.8) * .09]])
	for i in 4: var k: String = ["spark_a", "spark_b", "spark_c", "spark_d"][i]; var p0: Vector2 = bits[k].pv; place(k, p0 + Vector2(sin(g * .11 + i) * 22.0, sin(g * .17 + i * 2.0) * 10.0)); bends(k, [[p0, Vector2(1, 0), 300.0, sin(g * .4 + i) * .06], [p0, Vector2(-1, 0), 300.0, sin(g * .4 + i + 2.0) * .06]]); bits[k].m.set_shader_parameter("shine", 1.0 + sin(g * 1.4 + i))
	for i in 7: var k := "gel%d" % i; var p0: Vector2 = bits[k].pv; var beat := fmod(g * .45 + i * .37, 1.0); place(k, p0 + Vector2(sin(g * .1 + i) * 16.0, -sin(beat * PI) * 9.0 + sin(g * .07 + i * 1.7) * 20.0), sin(g * .16 + i) * .12, 1, 1.0 + .05 * sin(beat * TAU)); bends(k, [[p0 + Vector2(0, 8), Vector2(0, 1), 40.0, sin(g * .9 + i) * .28]])
	param(["body", "head", "crest", "fins"], "flush", 0.0); param(["body", "head"], "charge", flash + flush * .25 * (1.0 + sin(g * 18.0))); param(["crest", "fins"], "charge", flash + flush * .6)
func _side(i: int) -> float:                 # +1 when the fin edge lies on the node's right-hand normal as painted
	var r := rest[i]; return 1.0 if Vector2(-sin(r.z), cos(r.z)).dot(_fin[i]) > 0 else -1.0
var _fin: Array:
	get:
		if _fin.is_empty(): var e: Array = JSON.parse_string(FileAccess.get_file_as_string("res://art/oarfish/rig.json"))._.edge; for i in NODES: _fin.append((_v(e[i][0]) - _v(e[i][1])).normalized())
		return _fin
## How node i has moved from where it was painted: turn, and mirror across the body.
func frame_of(i: int) -> Transform2D:
	var r := rest[i]; var c: Vector4 = cur[i]; return Transform2D(c.z, Vector2(c.x, c.y)) * Transform2D(0, Vector2(1, c.w), 0, Vector2.ZERO) * Transform2D(-r.z, Vector2.ZERO) * Transform2D(0, -Vector2(r.x, r.y))
func _place_m(k: String, M: Transform2D) -> void:
	var b: Dictionary = bits[k]; var x := M; x.origin = M * (b.pv as Vector2); b.x = x; (b.n as Node3D).transform = Transform3D(Basis(Vector3(x.x.x, -x.x.y, 0), Vector3(-x.y.x, x.y.y, 0), Vector3.BACK), px(x.origin, b.z))
