class_name Sonar
extends Node
## Active pulse: paints returns on radar, chart and rock as the wavefront reaches them. Passive: bearings only.

const SPEED := 34.0
var main: Node
var pulse_at := Vector2.ZERO
var pulse_r := -1.0
var reach := 46.0
var blips: Array = []          # {at, kind, life, size}
var bearings: Array = []       # {ang, kind, life, vol}
var sweep := 0.0
var cool := 0.0
var _rays: Array = []
var _bio: Array = []
var _lt := 0.0

func ping() -> void:
	var s: Submarine = main.sub
	if cool > 0 or s.battery < 3: Sfx.play("deny", .6); return
	cool = 2.6; s.battery -= 2.5; main.eco.pinged = true; reach = 46.0 * float(s.def.sonar); pulse_at = s.planar(); pulse_r = 0.0; Sfx.play("ping", .8); s.noise = minf(s.noise + .35, 1.4)
	main.calls.pinged(pulse_at); if main.trench.on: main.trench.pinged(pulse_at)
	_rays.clear(); _bio.clear()
	for i in 96:
		var a := TAU * i / 96.0; var d: float = main.stream.march(pulse_at, Vector2.from_angle(a), reach)
		_rays.append([a, d])
	for q in main.eco.active:
		var c := Ecosystem._pos(q); var dd := c.distance_to(pulse_at); var sz: float = 1.6 if q is School else q.radius()
		if q is Creature and not q.mesh.visible: continue
		if dd < reach * (1.5 if sz > 4 else 1.0) and main.stream.march(pulse_at, (c - pulse_at).normalized(), dd) >= dd - 1.6: _bio.append([dd, c, sz, q])

	for l: Loot in main.salvage.live.values():
		var dd := l.plan().distance_to(pulse_at)
		if dd < reach and main.stream.march(pulse_at, (l.plan() - pulse_at).normalized(), dd) >= dd - 1.8: _bio.append([dd, l.plan(), .8, l])

func step(dt: float) -> void:
	cool -= dt; sweep = fmod(sweep + dt * 1.5, TAU)
	if pulse_r >= 0:
		var a := pulse_r; pulse_r += SPEED * dt
		for r in _rays:
			if r[1] < reach and r[1] >= a and r[1] < pulse_r: blips.append({"at": pulse_at + Vector2.from_angle(r[0]) * r[1], "kind": "rock", "life": 7.0, "size": 1.0})
		for b in _bio:
			if b[0] >= a and b[0] < pulse_r:
				blips.append({"at": b[1], "kind": "metal" if is_instance_valid(b[3]) and b[3] is Loot else "life", "life": 7.0, "size": clampf(b[2], .8, 5)}); Sfx.play("echo", clampf(1.0 - b[0] / 80.0, .15, .8), clampf(1.5 - b[2] * .12, .45, 1.5))
				if not is_instance_valid(b[3]): pass
				elif b[3] is School: b[3].threat(pulse_at, .35)
				elif b[2] > 5: Game.toast.emit("Very large contact", "info")
		main.chart.reveal(pulse_at, pulse_r, _rays)
		if pulse_r > reach * 1.5: pulse_r = -1.0
	RenderingServer.global_shader_parameter_set("g_sonar", Vector4(pulse_at.x, pulse_at.y, maxf(pulse_r, 0), 0.0 if pulse_r < 0 else clampf(1.3 - pulse_r / reach, 0, 1)))
	for b in blips: b.life -= dt
	blips = blips.filter(func(b): return b.life > 0)
	for b in bearings: b.life -= dt
	bearings = bearings.filter(func(b): return b.life > 0)
	_lt -= dt
	if _lt <= 0: _lt = .7; _listen()

## Passive listening: own noise masks everything, so it rewards drifting.
func _listen() -> void:
	var s: Submarine = main.sub; var hush := clampf(1.2 - s.noise * 2.4, 0, 1)
	for q in main.eco.active:
		var c := Ecosystem._pos(q); var d := c.distance_to(s.planar()); var kind := ""; var rng := 0.0
		if q.id == "sperm_whale" or q is Giant and q.heard() or q is Emperor and (q.state != "lair" or "tag" in Game.p.emperor.aims): kind = "song"; rng = 170
		elif q.id == "parrotfish" and q.state == "feed": kind = "crunch"; rng = 24
		elif q.id == "reef_shark" and q.state == "hunt": kind = "thrash"; rng = 40
		elif q is School and q.state == "scattering": kind = "rush"; rng = 32
		elif q.id == "crab": kind = "click"; rng = 14
		elif q.id == "grouper": kind = "drum"; rng = 26
		if kind == "" or d > rng: continue
		if q is Creature and q.def.kind == "whale" and not q.mesh.visible: continue
		if s.def.hydro: bearings.append({"ang": (c - s.planar()).angle(), "kind": kind, "life": .9, "vol": hush * (1.0 - d / rng)})
