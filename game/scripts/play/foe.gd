class_name Foe
extends Node3D
## A Harrow machine in the trench. Each kind asks a different question, always with a warning first:
## In the Drowned Quarter (play/quarter.gd) also: arm (part of the city, across the street) and wall (cracked, for throwing things through). stone is what the city throws.
## collector (move off its line), ram (let it hit a wall), bulwark (get behind the plate, or pull it aside), layer (use its mines). mine and scrap are things to throw.

const BODY := {"collector": "play_drone", "ram": "play_drone", "bulwark": "play_bulwark", "layer": "play_layer", "mine": "play_mine", "scrap": "loot_safe"}
const HP := {"collector": 13.0, "ram": 16.0, "bulwark": 26.0, "layer": 14.0, "mine": 1.0, "scrap": 30.0, "arm": 32.0, "wall": 12.0, "stone": 9.0}
const R := {"collector": 1.3, "ram": 1.45, "bulwark": 1.8, "layer": 1.35, "mine": .95, "scrap": 1.1, "arm": 1.9, "wall": 1.4, "stone": .95}
const TELL := {"collector": .70, "ram": .80, "bulwark": .85, "layer": .5, "arm": 1.0}
const FIXED := ["arm", "wall"]
const BRIGHT := 1.5
var tr: Trench
var kind := "collector"
var at := Vector2.ZERO
var vel := Vector2.ZERO
var look := Vector2.LEFT           # where it faces, and where its attack will go
var hp := 3.0
var stun := 0.0
var wind := -1.0
var cool := 1.5
var blind := 0.0                   # seconds without a clear line to the boat
var lunge := 0.0
var held := false
var thrown := 0.0
var open := 0.0                    # a bulwark with its plate pulled aside
var fuse := -1.0
var fall := -1.0                   # scrap: seconds until it drops, then falling
var gone := false
var seg: Array = []                # an arm or a wall lies between two points
var tag := ""
var ache := 0.0
var caught := 0.0                  # an arm that swung through where the boat had been, and cannot get back
var home := Rect2()                # a patrol keeps to its room
var age := 0.0
var _cut := 0.0                    # a dash hurts once
var _side := 1.0
var _face := 1.0
var _eye: ShaderMaterial
var _skin: ShaderMaterial
var _model: Node3D
var _halo: MeshInstance3D

func setup(t: Trench, k: String, p: Vector2) -> void:
	tr = t; kind = k; at = p; hp = HP[k]; cool = randf_range(.5, 1.6); _side = 1.0 if randf() < .5 else -1.0; age = randf() * 9.0
	if not BODY.has(k): _bare(); return
	_model = (load("res://models/%s.glb" % BODY[k]) as PackedScene).instantiate(); add_child(_model); _skin = WorldStream._mat("kit", {"key": BRIGHT}); _eye = WorldStream._mat("kit", {"glow": 1.0})
	for q in _model.find_children("*", "MeshInstance3D", true, false): q.material_override = _eye if q.name == "Eye" else _skin; q.extra_cull_margin = 8
	_model.scale = Vector3.ONE * float({"ram": 1.5, "scrap": 1.6, "collector": 1.3, "layer": 1.25, "mine": 1.15}.get(k, 1.15)); _halo = Submarine.halo(Color(1, .7, .25) if k in ["mine", "layer"] else Color(1, .22, .12), 2.6); _halo.position = Vector3(.95 if k in ["collector", "ram"] else 0.0, 0, .9); _model.add_child(_halo); _halo.visible = k != "scrap"; position = Vector3(at.x, at.y, 0)

## The city shows these itself, except the stone, which is one of its own.
func _bare() -> void:
	_model = tr.boss.a_stone() if kind == "stone" and tr.boss is RuinOctopus else Node3D.new(); add_child(_model); _skin = ShaderMaterial.new(); _skin.shader = load("res://shaders/kit.gdshader"); _skin.set_shader_parameter("key", BRIGHT); _eye = _skin; _halo = Submarine.halo(Style.AMBER, 3.0); add_child(_halo); _halo.visible = kind == "stone"; position = Vector3(at.x, at.y, 0)

func radius() -> float: return R[kind]
func alive() -> bool: return not gone and not kind in ["mine", "scrap", "wall", "stone"]
func counts() -> bool: return alive() and kind != "arm"          # a room is won without the arms
## Water between p and its skin.
func gap(p: Vector2) -> float: return (Geometry2D.get_closest_point_to_segment(p, seg[0], seg[1]) if seg.size() else at).distance_to(p) - radius()
func busy() -> bool: return wind >= 0 or lunge > 0
## The plate stops whatever comes from in front of it.
func blocks(dir: Vector2) -> bool: return kind == "bulwark" and open <= 0 and stun <= 0 and not held and dir.dot(look) < -.25

func hit(d: float, push := Vector2.ZERO) -> void:
	if gone: return
	if kind == "mine": blow(); return
	if kind == "wall" and d < 4.0: Sfx.play("claw", .3, 2.0); Fx.keep._burst(at, 3, .3, Color(.8, .8, .6), Vector2(.12, .25), 4.0, 0); return
	if kind in FIXED: push = Vector2.ZERO; ache = 1.0
	if kind == "arm" and not tr.winch: Sfx.play("slap", .3, 1.6); return          # nothing on this boat can shift it yet
	hp -= d; vel += push; _skin.set_shader_parameter("key", 3.2); Sfx.play("claw", .4, 1.5)
	if d >= 4.0 and not kind in ["bulwark", "arm"]: wind = -1.0
	if hp <= 0: _die()
func shock(sec: float) -> void:
	if kind == "stone": if cool > 0 and thrown <= 0 and not held: _die()
	if kind in ["mine", "scrap", "stone", "wall"]: return
	if kind == "arm": wind = -1.0; cool = maxf(cool, sec + 1.0); ache = 1.0; return
	stun = maxf(stun, sec); wind = -1.0; lunge = 0.0
func _die() -> void:
	if seg.size(): gone = true; tr.killed(self); tr.main.freeze(90); tr.zone.lost(self); queue_free(); return
	if kind == "stone": gone = true; Game.puff.emit(at, .8); Fx.keep._burst(at, 12, .6, Color(.75, .72, .58), Vector2(.15, .5), 5.0, 0); Sfx.play("thud", .5, 1.3); queue_free(); return
	gone = true; tr.killed(self); Game.puff.emit(at, 1.4); Game.thump.emit(.35); Sfx.play("thud", .8, .8); Sfx.play("jet", .3, 1.4); tr.main.freeze(55); _halo.visible = false; _eye.set_shader_parameter("glow", 0.0)
	var t := create_tween().set_parallel(); t.tween_property(self, "position", position + Vector3(vel.x * .2, -8, -1.5), 1.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); t.tween_property(self, "rotation:z", 2.6 * _side, 1.6); t.tween_property(self, "scale", Vector3.ONE * .5, 1.6); t.chain().tween_callback(queue_free)
func blow() -> void:
	if gone: return
	gone = true; tr.blast(at, 4.6, 13.0, 16.0); queue_free()

func step(dt: float) -> void:
	if gone: return
	age += dt; stun -= dt; cool -= dt; open -= dt; _cut -= dt; thrown -= dt; var s: Submarine = tr.main.sub; var real := s.planar(); var pos := tr.prey(real) if not kind in ["wall", "arm", "stone"] else real; var to := pos - at; var d := to.length(); var dir := to / maxf(d, .01); var want := Vector2.ZERO; var speed := 7.0; var grip := 2.6
	ache = move_toward(ache, 0, dt * 3.0)
	if kind == "wall": _ram(pos); return
	if kind == "arm": _guard(dt, pos); return
	if kind == "scrap" and fall > -1.0: _drop(dt, pos); _pose(dt); return
	if held: _pose(dt); return
	if thrown > 0: _fly(dt); _pose(dt); return
	if kind == "stone": _hurl(dt, pos); _pose(dt); return
	match kind:
		"mine":
			want = Vector2(0, sin(age * 1.4) * .06); grip = 1.6
			if fuse < 0 and d < 3.4: fuse = .75; Sfx.play("ui", .8, .8)
			if fuse >= 0: fuse -= dt; if fuse <= 0: blow(); return
		"scrap": want = Vector2(0, -.25); if age > 14.0: queue_free(); gone = true; return
		_:
			if stun > 0: want = Vector2(0, -.10); look = look.lerp(Vector2(look.x, -.5).normalized(), dt)
			elif lunge > 0: lunge -= dt; want = look; speed = 25.0; grip = 9.0; cool = 2.0
			elif wind >= 0:
				wind += dt; want = -look * .3
				if wind < TELL[kind] * .62: look = look.slerp(dir, minf(dt * 7.0, 1.0))        # after this it is committed
				if wind > TELL[kind]: _strike(dir)
			else:
				var c: Array = _think(dir, d, pos); want = c[0]; speed = c[1]; look = look.slerp(dir, minf(dt * (1.5 if kind == "bulwark" else 6.0), 1.0)) if look.dot(dir) > -.99 else look.rotated(.1)
				if cool <= 0 and d < c[2] and tr.may_strike(self) and tr.march(at, dir, d) >= d - 1.0: wind = 0.0; Sfx.play("ui", .7, .55)
	if kind != "mine" and kind != "scrap":
		blind = 0.0 if tr.march(at, dir, d) >= d - 1.0 else blind + dt
		if blind > 6.0: blind = 0.0; Game.puff.emit(at, .8); at = tr._anywhere(8.0) if not home.has_area() else tr.somewhere(home, 0.0); Game.puff.emit(at, .8); vel = Vector2.ZERO; cool = 1.2          # never sulks behind a rock
		for o in tr.foes: if o != self and not o.gone and o.at.distance_to(at) < 3.0 and lunge <= 0: want += (at - o.at).normalized() * .7
		if home.has_area() and not home.grow(4.0).has_point(at): want = (home.get_center() - at).normalized()
	vel = vel.lerp(want * speed, 1.0 - exp(-dt * grip)); _go(dt)
	if real.distance_to(at) < float(s.rig.length) * .42 + radius(): _touch(s, (real - at).normalized())
	_pose(dt)

## An arm across the street: it feels for whatever comes close, shows where, and swats.
func _guard(dt: float, pos: Vector2) -> void:
	var g := gap(pos); lunge -= dt; caught -= dt; if caught > 0: ache = maxf(ache, .5); _ram(pos); return
	if wind > TELL.arm - .24 and wind - dt <= TELL.arm - .24 and tr.in_swat(self, pos): tr.teach()
	if wind >= 0:
		wind += dt; if wind > TELL.arm:
			wind = -1.0; lunge = .45; cool = 2.4; Sfx.play("slap", .8, .7); Game.thump.emit(.4); var q := pos - at
			if g < 9.5 and tr.main.sub.dash_t > -.14 and tr.winch: caught = 3.2; cool = 1.6; ache = 1.0; tr.main.sub.safe = maxf(tr.main.sub.safe, .5); tr.slipped(); tr.say(at, "Stuck!"); Sfx.play("creak", 1.0, 1.2); tr.learnt()
			elif tr.in_swat(self, pos): tr.hurt(15.0 if tr.taught() else 8.0, look * 15.0 + Vector2(0, q.y).limit_length(3.0))
	elif g < 6.0 and cool <= 0 and tr.live(): wind = 0.0; look = look * signf(look.dot(pos - at) + .001); Sfx.play("squid", .5, .8)
	_ram(pos)
## Something that will not move out of the way of a dash. The nose is well ahead of the middle of the boat.
func _ram(pos: Vector2) -> void:
	if gap(pos) > 2.7 or tr.main.sub.dash_t < -.16 or _cut > 0: return
	_cut = .5; Sfx.play("slap" if kind == "arm" else "thud", .7, 1.0); Game.thump.emit(.35); tr.main.sub.linear_velocity *= -.6; hit(maxf(tr.cut(), 4.0))
## A stone of the city: lifted, held, thrown. Taken with the harpoon it is yours.
func _hurl(dt: float, pos: Vector2) -> void:
	if lunge > 0:
		lunge -= dt; at += vel * dt
		if at.distance_to(pos) < radius() + float(tr.main.sub.rig.radius) + .2:
			if tr.main.sub.dash_t > -.16: fling(tr.main.sub.velocity().normalized() * 34.0); return
			tr.hurt(11.0, vel * .3); _die(); return
		if lunge <= 0 or tr.clear(at) < .4 or not tr.inside(at, -1.0): _die()
		return
	at = at.lerp(tr.centre + Vector2(tag.to_float() * 5.2, tr.half.y - 3.4 + sin(age * 2.0) * .4), 1.0 - exp(-dt * 3.0)); look = (pos + tr.main.sub.velocity() * .35 - at).normalized() if cool > .3 else look
	if cool <= 0: lunge = 2.2; vel = look * 23.0; Sfx.play("jet", .5, 1.4)

## Where to be, how fast, and from how far it strikes.
func _think(dir: Vector2, d: float, pos: Vector2) -> Array:
	var orbit := dir.orthogonal() * _side; if fmod(age, 5.0) < .02: _side = -_side
	match kind:
		"collector": return [(dir * clampf((d - 11.0) * .3, -1, 1) + orbit * .5).limit_length(), 7.0, 19.0]
		"ram": return [(dir * clampf((d - 9.0) * .3, -1, 1) + orbit * .8).limit_length(), 8.5, 15.0]
		"bulwark": return [dir * clampf(d - 3.0, -.3, 1), 3.6, 5.6]
		"layer": return [(-dir * clampf((13.0 - d) * .3, 0, 1) + orbit * .8 + (tr.centre - at) * .05).limit_length(), 7.5, 30.0]
	return [Vector2.ZERO, 0.0, 0.0]

func _strike(dir: Vector2) -> void:
	wind = -1.0; cool = randf_range(1.5, 2.4)
	match kind:
		"collector": for k: float in ([-.20, 0.0, .20] if tr.room > 1 else [0.0]): tr.fire(at + look * 1.4, look.rotated(k) * 15.0, true, 10.0)
		"ram": lunge = .85; vel = look * 25.0; Sfx.play("boost", .6, 1.2)
		"bulwark":
			Sfx.play("thud", .8, .6); Game.thump.emit(.3); Game.puff.emit(at + look * 2.4, 1.0); var s: Submarine = tr.main.sub; var q := s.planar() - at
			if q.length() < 6.0 and q.normalized().dot(look) > .45: tr.hurt(14.0, look * 15.0)
		"layer": cool = randf_range(2.4, 3.2); if tr.foes.filter(func(o): return o.kind == "mine" and not o.gone).size() < 6: var m := tr.spawn("mine", at + Vector2(0, -1.2)); m.vel = dir * 5.0 + Vector2(0, -3)

func _go(dt: float) -> void:
	var nx := at + vel * dt; var free: bool = tr.clear(nx) > radius() * .55 and tr.inside(nx, radius())
	if free: at = nx; return
	if lunge > 0: lunge = 0.0; shock(2.2); Game.puff.emit(at, 1.0); Game.thump.emit(.4); Sfx.play("thud", .8, .7); tr.say(at, "Stunned"); vel = -vel * .25; return
	var n := _away(nx); vel = vel.slide(n) + n * 1.5; if tr.clear(at) < .2 or not tr.inside(at, 0): at = at.lerp(tr.centre, dt * 2.0)
func _away(p: Vector2) -> Vector2:
	var g := Vector2(tr.clear(p + Vector2(1, 0)) - tr.clear(p - Vector2(1, 0)), tr.clear(p + Vector2(0, 1)) - tr.clear(p - Vector2(0, 1))); if not tr.inside(p, radius()): g += (tr.centre - p) * .2
	return g.normalized() if g.length() > .01 else Vector2.UP

## Let go at speed: the first thing in the way pays for it, and so does this.
func fling(v: Vector2) -> void: held = false; thrown = .95; vel = v; stun = maxf(stun, 1.2); fuse = -1.0
func _fly(dt: float) -> void:
	var a := at; at += vel * dt; vel *= 1.0 - dt * .35; var hard: float = tr.slam()
	for o in tr.foes.duplicate():
		if o == self or o.gone or o.gap(Geometry2D.get_closest_point_to_segment(o.at, a, at) if o.seg.is_empty() else at) > radius() + .2: continue
		tr.crash(at); if kind == "mine": blow(); return
		o.open = 2.0; o.shock(1.8); o.hit(hard, vel * .35); thrown = 0.0; vel *= -.2; shock(1.8); hit(hard); return
	if tr.boss and tr.boss.body_at(at, radius()) in ["body", "lid"]: tr.strike_boss(hard * (1.4 if kind in ["scrap", "stone"] else .9), at, true); tr.crash(at); thrown = 0.0; vel *= -.3; hit(99.0); return
	if tr.clear(at) < radius() * .5 or not tr.inside(at, radius() * .5):
		at = a; tr.crash(at); if kind == "mine": blow(); return
		thrown = 0.0; vel = _away(at) * 4.0; shock(1.8); hit(hard)

func _drop(dt: float, pos: Vector2) -> void:
	if fall > 0: fall -= dt; return
	vel.y = move_toward(vel.y, -22.0, dt * 60.0); at.y += vel.y * dt
	if at.distance_to(pos) < radius() + 1.3 and vel.y < -4 and _cut <= 0: _cut = 9.0; tr.hurt(14.0, Vector2(signf(pos.x - at.x + .01) * 7.0, -4))
	if tr.clear(at) < .8 or at.y < tr.centre.y - tr.half.y + 1.0: fall = -2.0; vel = Vector2.ZERO; age = 0.0; Game.puff.emit(at, 1.2); Game.thump.emit(.25); Sfx.play("thud", .7, .7)

func _touch(s: Submarine, dir: Vector2) -> void:
	if s.dash_t > -.16:
		if _cut > 0: return
		if blocks(s.velocity().normalized()): s.linear_velocity = Vector3(-dir.x, -dir.y, 0) * -9.0; s.dash_t = -1; Sfx.play("claw", .9, .7); Game.thump.emit(.4); _cut = .5; return
		if kind == "mine": fling(s.velocity().normalized() * 24.0); _cut = .5; return
		_cut = .5; hit(tr.cut(), s.velocity() * .3); shock(.5); Game.thump.emit(.3); if gone: s.dashes += 1.0
	elif lunge > 0: lunge = 0.0; cool = 2.2; vel = -look * 6.0; tr.hurt(18.0, look * 12.0)

func _pose(dt: float) -> void:
	if absf(look.x) > .15: _face = move_toward(_face, signf(look.x), dt * 6.0)
	var shake := sin(age * 60.0) * .06 if wind >= 0 or fuse >= 0 else 0.0; position = Vector3(at.x + shake, at.y, 0); var spun := kind in ["mine", "scrap", "stone"]
	if thrown > 0 or held and spun: _model.rotation.z += dt * (11.0 if thrown > 0 else 1.5)
	elif spun: _model.rotation.z = sin(age * .8) * .2
	else: _model.rotation.y = (1.0 - _face) * PI * .5; _model.rotation.z = lerp_angle(_model.rotation.z, clampf(asin(clampf(look.y, -1, 1)), -1.1, 1.1) * (1.0 if kind != "layer" else .15) + (sin(age * 30.0) * .12 if stun > 0 else 0.0), minf(dt * 9, 1))
	if kind == "bulwark": var sh: Node3D = _model.get_node("Shield"); sh.rotation.z = lerpf(sh.rotation.z, 1.9 if open > 0 or stun > 0 else (sin(wind * 7.0) * .25 if wind >= 0 else 0.0), minf(dt * 10, 1))
	var k := 1.0; if wind >= 0: k = 1.5 + 3.0 * wind + (1.5 if fmod(age * 8.0, 1.0) > .5 else 0.0)
	if fuse >= 0: k = 4.0 if fmod(fuse * 9.0, 1.0) > .5 else .4
	if stun > 0: k = .15 + .5 * float(fmod(age * 9.0, 1.0) > .7)
	_eye.set_shader_parameter("glow", k); _halo.material_override.set_shader_parameter("power", minf(k * .6, 1.0)); _skin.set_shader_parameter("key", move_toward(float(_skin.get_shader_parameter("key")), BRIGHT, dt * 11.0))
