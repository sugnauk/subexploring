class_name Seeds
extends Node3D
## Sunseeds: strings of drifting lights along walls, arches and tunnels. Worth a little each, more in a chain; they feed the battery.

const GAP := 2.1
var main: Node
var strings: Array = []         # {id, pts, at, got}
var loose: Array = []           # [pos, vel, age]: shaken out of something
var chain := 0
var chain_t := 0.0
var _mm := MultiMesh.new()
var _t := 0.0

func _ready() -> void:
	_mm.transform_format = MultiMesh.TRANSFORM_3D; _mm.use_custom_data = true; _mm.use_colors = true; _mm.mesh = WorldStream.glb_mesh("res://models/play_sunseed.glb"); _mm.instance_count = 160; _mm.visible_instance_count = 0
	for i in 160: _mm.set_instance_color(i, Color.WHITE)
	var mi := MultiMeshInstance3D.new(); mi.multimesh = _mm; mi.material_override = Submarine.rig_mat({"glow": .8, "key": .5}); mi.extra_cull_margin = 16384; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

const STAGE := [Rect2(474, -104, 58, 32), Rect2(860, -284, 60, 32), Rect2(1022, -138, 56, 32), Rect2(1110, -387, 60, 34), Rect2(1308, -459, 60, 34), Rect2(1102, -469, 56, 32), Rect2(1292, -395, 40, 23), Rect2(1318, -492, 40, 23), Rect2(695, -71, 40, 23), Rect2(1274, -330, 126, 90), Rect2(1350, -402, 68, 40), Rect2(1121, -245, 40, 23), Rect2(605, -170, 134, 33), Rect2(81, -23, 38, 21), Rect2(787, -37, 38, 22), Rect2(626, -27, 38, 22)]
func populate(world_seed: int) -> void:
	strings.clear(); loose.clear(); var s: WorldStream = main.stream; var r := RandomNumberGenerator.new(); r.seed = world_seed + 77; var b := s.bounds; var tries := 0
	# the first string leads out of the harbour, so nobody has to be told what they are for
	strings.append({"id": "first", "pts": range(7).map(func(i): return Vector2(42 + i * 2.3, -8.5 + sin(i * .7) * 1.4)), "at": Vector2(49, -8), "got": {}})
	while strings.size() < 330 and tries < 70000:
		tries += 1; var p := Vector2(r.randf_range(b.position.x + 20, b.end.x - 20), r.randf_range(b.position.y + 6, -5)); var c := s.clearance(p)
		if c < 1.3 or c > 3.0: continue          # near a wall: where there is something to look at
		if strings.any(func(q): return q.at.distance_squared_to(p) < 300.0): continue
		var d := Vector2.from_angle(r.randf() * TAU); var bend := r.randf_range(-.22, .22); var pts: Array = [p]; var n := r.randi_range(5, 10)
		while pts.size() < n:
			var ok := false
			for k in 9:          # follow the wall: turn until there is room
				var q: Vector2 = pts[-1] + d.rotated((k + 1) / 2 * .35 * (1 if k % 2 else -1)) * GAP
				if s.clearance(q) > 1.25 and q.y < -2: d = (q - pts[-1]).normalized(); pts.append(q); ok = true; break
			if not ok: break
			d = d.rotated(bend)
		if pts.size() >= 4: strings.append({"id": "s%d" % strings.size(), "pts": pts, "at": pts[pts.size() / 2], "got": {}})
	tries = 0; var walls := strings.size()                    # and out in the blue: arcs, waves and rings to sail through
	while strings.size() < walls + 260 and tries < 9000:
		tries += 1; var p := Vector2(r.randf_range(b.position.x + 60, b.end.x - 20), r.randf_range(b.position.y + 10, -8))
		if s.clearance(p) < 3.0 or strings.any(func(q): return q.at.distance_squared_to(p) < 620.0): continue
		var pts: Array = []; var kind := r.randi() % 3; var tilt := r.randf_range(-.5, .5); var rad := r.randf_range(4.0, 6.0); var n := r.randi_range(7, 11)
		for i in n:
			var u := float(i) - (n - 1) * .5; var q := Vector2(u * GAP, sin(i * .9) * 1.8)
			if kind == 1: q = Vector2.from_angle(PI * i / (n - 1)) * Vector2(rad * 1.5, rad)
			elif kind == 2: q = Vector2.from_angle(TAU * i / n) * rad * .8
			q = p + q.rotated(tilt); if s.clearance(q) > 1.4 and q.y < -2: pts.append(q)
		if pts.size() >= 5: strings.append({"id": "o%d" % (strings.size() - walls), "pts": pts, "at": p, "got": {}})
	strings = strings.filter(func(q): return not STAGE.any(func(z): return z.has_point(q.at)))          # nothing hangs in front of the painted animals
	for q in strings: q.off = Game.p.seeds.has(q.id) and Game.p.days - int(Game.p.seeds[q.id]) < 2

func burst(at: Vector2, n: int) -> void:
	for i in n: loose.append([at, Vector2.from_angle(i * 2.4) * (2.5 + fmod(i * 1.7, 3.0)), 0.0])

func worth(y: float) -> int: return int(ceil((4.0 + Data.depth_of(y) * .035) * (1.0 + mini(chain, 20) * .08) * (1.0 + .3 * Game.perk("rich"))))

func _take(at: Vector2) -> void:
	chain += 1; chain_t = 3.2; var v := worth(at.y); Game.earn(v); main.sub.dashes += .25; main.sub.battery = minf(main.sub.battery + .8, main.sub.def.battery); Game.gain(1); main.hud.pop(at, "+%d" % v)
	Sfx.play("coin", .28, minf(1.0 + chain * .045, 2.1))

func step(dt: float) -> void:
	_t += dt; chain_t -= dt; if chain_t <= 0: chain = 0
	var pos: Vector2 = main.sub.planar(); var pull := 4.5 * (1.0 + .45 * Game.perk("magnet")); var n := 0
	for q in strings:
		if q.off or absf(q.at.x - pos.x) > 52 or absf(q.at.y - pos.y) > 38: continue
		for i in q.pts.size():
			if q.got.has(i): continue
			var p: Vector2 = q.pts[i]; var d := p.distance_to(pos)
			if d < pull: p = p.move_toward(pos, dt * (6.0 + (pull - d) * 7.0)); q.pts[i] = p
			if d < 1.8:
				q.got[i] = true; _take(p)
				if q.got.size() == q.pts.size(): q.off = true; Game.p.seeds[q.id] = Game.p.days; var bonus := int(worth(p.y) * 4); Game.earn(bonus); Game.heat(.1); Game.gain(5); main.hud.pop(p + Vector2(0, 1.4), "Whole string +%d" % bonus); Sfx.play("discover", .35, 1.3)
				continue
			n = _put(n, p, i)
	for q in loose:
		q[2] += dt; q[1] *= exp(-dt * 1.8); q[0] += q[1] * dt; var d: float = q[0].distance_to(pos)
		if q[2] > .5 and d < pull * 1.6: q[0] = q[0].move_toward(pos, dt * (8.0 + q[2] * 5.0))
		if d < 1.8 and q[2] > .35: _take(q[0]); q[2] = 99.0
		else: n = _put(n, q[0], int(q[1].x * 3))
	loose = loose.filter(func(q): return q[2] < 25.0); _mm.visible_instance_count = n

func _put(n: int, p: Vector2, i: int) -> int:
	if n >= _mm.instance_count: return n
	_mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, _t * 1.8 + i) * Basis(Vector3.BACK, sin(_t * 1.3 + i) * .25) * Basis.from_scale(Vector3.ONE * 1.15), Vector3(p.x, p.y + sin(_t * 2.0 + i * .8) * .14, .5))); return n + 1
