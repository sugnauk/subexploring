class_name Drone
extends Node3D
## A Harrow collector. Hauls nets, warns with its lens, then fires a shock dart or lunges. A sonar pulse stuns it; arc bolts and ramming break it.

var main: Node
var calls: Calls
var at := Vector2.ZERO
var vel := Vector2.ZERO
var hp := 3.0
var stun := 0.0
var wind := -1.0                # winding up an attack, seconds
var cool := 2.0
var lunge := 0.0
var ram := false                # this one charges instead of shooting
var post := Vector2.INF         # what it guards
var gone := false
var chase := false              # sent after the haul: never loses the scent
var _t := 0.0
var _side := 1.0
var _face := 1.0
var _eye: ShaderMaterial
var _body: ShaderMaterial
var _halo: MeshInstance3D
var _model: Node3D

func setup(c: Calls, p: Vector2, tough: float, charges: bool) -> void:
	calls = c; main = c.main; at = p; hp = tough; ram = charges; _t = randf() * 9; _side = 1.0 if randf() < .5 else -1.0; cool = randf_range(1.2, 2.8)
	_model = (load("res://models/play_drone.glb") as PackedScene).instantiate(); add_child(_model); _body = WorldStream._mat("kit", {"key": .45}); _eye = WorldStream._mat("kit", {"glow": 1.0})
	for q in _model.find_children("*", "MeshInstance3D", true, false): q.material_override = _eye if q.name == "Eye" else _body; q.extra_cull_margin = 8
	if ram: _model.scale = Vector3.ONE * 1.18
	_halo = Submarine.halo(Color(1, .22, .12), 2.6); _halo.position = Vector3(.95, 0, .9); _model.add_child(_halo); position = Vector3(at.x, at.y, 0)

func hit(d: float, push: Vector2) -> void:
	if gone: return
	hp -= d; vel += push; _body.set_shader_parameter("key", 3.0); Game.puff.emit(at, .35); Sfx.play("claw", .5, 1.5); wind = -1.0
	if hp <= 0: _break()

func shock(sec: float) -> void: stun = maxf(stun, sec); wind = -1.0; lunge = 0.0

func _break() -> void:
	gone = true; Game.puff.emit(at, 1.2); Game.thump.emit(.35); Sfx.play("thud", .8, .8); Sfx.play("jet", .3, 1.4); main.seeds.burst(at, 5 + (3 if ram else 0)); Game.gain(8); Game.earn(12 + int(s_depth() * .1)); Game.heat(.1); main.sub.dashes += 1.0; main.freeze(70); Game.tally("drone")
	_halo.visible = false; _eye.set_shader_parameter("glow", 0.0); var t := create_tween().set_parallel(); t.tween_property(self, "position", position + Vector3(vel.x * .3, -9, -1), 2.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); t.tween_property(self, "rotation:z", 2.4 * _side, 2.6); t.chain().tween_callback(queue_free)

func s_depth() -> float: return Data.depth_of(at.y)

func step(dt: float) -> void:
	if gone: return
	_t += dt; stun -= dt; cool -= dt; var s: Submarine = main.sub; var pos := s.planar(); var to := pos - at; var d := to.length(); var dir := to / maxf(d, .01); var want := Vector2.ZERO; var speed := 6.5
	var angry := (chase or d < 26.0) and not s.docked and (post == Vector2.INF or pos.distance_to(post) < 40.0)
	if stun > 0: want = Vector2(0, -.12)
	elif lunge > 0: lunge -= dt; want = vel.normalized(); speed = 19.0
	elif wind >= 0:
		wind += dt; want = -dir * .25
		if wind > (.75 if ram else .6):
			wind = -1.0; cool = randf_range(2.0, 3.2)
			if ram: lunge = .75; vel = dir * 19.0; Sfx.play("boost", .5, 1.3)
			else: calls.fire(at + dir * 1.3, (dir + s.velocity() * .018).normalized() * 15.0, true); vel -= dir * 3.0
	elif angry:
		var keep := 9.0 if not ram else 8.0; var orbit := dir.orthogonal() * _side
		want = (dir * clampf((d - keep) * .35, -1, 1) + orbit * .55 + Vector2(0, sin(_t * 1.7) * .4)).limit_length()
		if cool <= 0 and d < 17.0 and main.stream.march(at, dir, d) >= d - 1.0: wind = 0.0; Sfx.play("ui", .7, .6)
		if fmod(_t, 7.0) < dt: _side = -_side
	elif post != Vector2.INF: var g := post + Vector2.from_angle(_t * .5 + _side) * 4.5; want = ((g - at) * .4).limit_length()
	for o: Drone in calls.drones: if o != self and not o.gone and o.at.distance_to(at) < 3.2: want += (at - o.at).normalized() * .8
	var c: float = main.stream.clearance(at + vel * .25)
	if c < 1.6: want += Vector2(main.stream.clearance(at + Vector2(1, 0)) - main.stream.clearance(at - Vector2(1, 0)), main.stream.clearance(at + Vector2(0, 1)) - main.stream.clearance(at - Vector2(0, 1))).normalized() * 1.6
	vel = vel.lerp(want * speed, 1.0 - exp(-dt * (2.4 if lunge <= 0 else .4))); var nx := at + vel * dt
	if main.stream.clearance(nx) > .7 and nx.y < -1.5: at = nx
	else: vel = -vel * .4; if lunge > 0: lunge = 0.0; shock(1.6); Game.puff.emit(at, .8); Sfx.play("thud", .6)       # it hits the wall: your chance
	# hulls meeting: at speed you win, otherwise it does
	if d < s.rig.length * .5 + .9:
		var rel := (s.velocity() - vel).dot(-dir)
		if s.safe > 0 or s.velocity().length() > 11.0 and lunge <= 0: hit(3.0 + 2.0 * Game.perk("ram"), s.velocity() * .8); s.linear_velocity *= 1.0 if s.safe > 0 else .7; Game.thump.emit(.3)
		elif cool_hit <= 0 and (lunge > 0 or rel > 6): cool_hit = 1.0; lunge = 0.0; s.hurt(12.0, "collision"); s.linear_velocity += Vector3(dir.x, dir.y, 0) * 7.0; vel = -dir * 6.0
	cool_hit -= dt; _pose(dt, dir if angry else vel.normalized())
var cool_hit := 0.0

func _pose(dt: float, look: Vector2) -> void:
	if absf(look.x) > .15: _face = move_toward(_face, signf(look.x), dt * 5.0)
	position = Vector3(at.x, at.y, 0); _model.rotation.y = (1.0 - _face) * PI * .5; _model.rotation.z = lerp_angle(_model.rotation.z, clampf(asin(clampf(look.y, -1, 1)), -.7, .7) + (sin(_t * 30.0) * .12 if stun > 0 else 0.0), minf(dt * 6, 1)); _model.get_node("Fans").rotation.x = 0.0
	var k := 1.0 if wind < 0 else 1.0 + 3.0 * wind + step_flash(); if stun > 0: k = .15 + .5 * float(fmod(_t * 9.0, 1.0) > .7)
	_eye.set_shader_parameter("glow", k); _halo.material_override.set_shader_parameter("power", minf(k * .6, 1.0)); _halo.scale = Vector3.ONE * (1.0 + maxf(wind, 0) * 1.6); _body.set_shader_parameter("key", move_toward(float(_body.get_shader_parameter("key")), .45, dt * 9.0))
func step_flash() -> float: return 1.5 if fmod(_t * 8.0, 1.0) > .5 else 0.0
