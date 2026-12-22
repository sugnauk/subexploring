class_name OldWhale
extends Giant
## Grandmother. She keeps the graveyard, and comes to look at anything that hangs still in it.
## away -> coming -> watching -> leaving -> away

const K := 1.12
const EYE := Vector3(4.1, -1.0, 3.55)
const FAR := Vector3(948, -246, -34)
var body: Node3D
var jaw: MeshInstance3D
var fins: Array = []
var eyes: Array = []
var tilt := .27
var _still := 0.0
var _gaze := 0.0
var _speak := 0.0

func names() -> Dictionary: return {"away": "migrating", "coming": "investigating", "watching": "investigating", "leaving": "migrating"}
func radius() -> float: return 8.0
func heard() -> bool: return true
func eye_at() -> Vector2: var p := transform * (EYE * K * Vector3(1, 1, -1)); return Vector2(p.x, p.y)
func build() -> void:
	state = "away"; pos = FAR; veil = 1.0; stage = Rect2(806, -290, 186, 52); frame = Vector2(-10, -3); view_size = 30.0; body = Node3D.new(); body.scale = Vector3.ONE * K; add_child(body); var R := PackedVector4Array()
	for q in [[13.8, 1.9, .62], [11.4, -.3, .44], [15.0, -.2, .34], [9.6, 2.7, .55], [7.6, .4, .36], [12.5, 3.3, .30], [6.4, 3.0, .28], [1.4, 1.6, .46], [-3.5, .4, .4]]: R.append(Vector4(q[0], q[1], q[2], 1))
	for q in [[10.4, 1.4, 3.2, .06], [12.8, .9, 2.4, .12], [8.6, -.2, 2.2, .20], [6.6, 2.2, 2.8, .10], [13.4, 2.8, 2.0, .28], [2.0, 2.6, 3.0, .07], [-1.0, -1.2, 2.4, .16]]: R.append(Vector4(q[0], q[1], q[2], q[3]))
	mat = skin({"rig": 0, "skin": 3, "rings": R, "grain": .1, "body": 43.0, "amp": .05, "beat": .8}); mesh = part(parts.Body, mat, body); jaw = part(parts.Jaw, mat, body); jaw.position = Vector3(2.7, -2.75, 0)
	for s in [1.0, -1.0]:
		var f := part(parts.Fin, mat, body); f.position = Vector3(-2.2, -2.4, 3.3 * s); fins.append(f); var h := Node3D.new(); h.position = EYE * Vector3(1, 1, s); h.rotation.y = 0.0 if s > 0 else PI; body.add_child(h); part(parts.Eye, skin({"key": .45, "glow": 1.0}), h); eyes.append(h)

func mind(dt: float, sp: Vector2, ping: bool) -> void:
	var sub := eco.sub; var here := stage.has_point(sp) and not sub.docked; var quiet := sub.noise < .4; var spot := Vector3(clampf(sp.x + 9.5, 872, 916), clampf(sp.y + 6.6, -266, -257), -8.0)
	_speak -= dt
	match state:
		"away":
			pos = pos.lerp(FAR + Vector3(sin(eco.time * .11) * 12, sin(eco.time * .2) * 2, 0), minf(dt * .4, 1)); veil = move_toward(veil, .86, dt * .1); _still = _still + dt if here and quiet else maxf(_still - dt, 0); _gaze = 0
			if ping and here: _answer(sp); _still += 4.0
			if _still > 8.0 and cool <= 0: _enter("coming"); Sfx.play("whale", .9, .8)
		"coming":
			veil = move_toward(veil, 0, dt / 7.0); vel = vel.lerp(Vector2(spot.x - pos.x, spot.y - pos.y).limit_length(5.5), minf(dt * .6, 1)); pos += Vector3(vel.x, vel.y, 0) * dt; pos.z = lerpf(pos.z, spot.z, minf(dt * .45, 1)); trust = 0
			if ping: _answer(sp)
			if t > 9.0: _enter("watching")
		"watching":
			vel = vel.lerp((Vector2(spot.x - pos.x, spot.y - pos.y) * .35).limit_length(2.2), minf(dt * .6, 1)); pos += Vector3(vel.x, vel.y, 0) * dt; pos.z = lerpf(pos.z, spot.z, minf(dt * .5, 1)); veil = move_toward(veil, 0, dt); temper = maxf(temper + dt * (maxf(sub.noise - .55, 0) * .5 - .03), 0)
			if ping: _answer(sp)
			_gaze = _gaze + dt if sp.distance_to(eye_at()) < 15.0 and quiet else maxf(_gaze - dt * .5, 0)
			if _gaze > 6.0: tale("gaze")
			if _speak <= 0: _speak = 11.0; Sfx.play("clicks", .7, .7)
			if temper > 1.0 or t > 75.0 or not here and t > 8.0: _enter("leaving"); Sfx.play("whale", .8, .7)
		"leaving":
			vel = vel.lerp(Vector2(FAR.x - pos.x, FAR.y - pos.y).limit_length(4.0), minf(dt * .4, 1)); pos += Vector3(vel.x, vel.y, 0) * dt; pos.z = lerpf(pos.z, FAR.z, minf(dt * .22, 1)); veil = move_toward(veil, .9, dt / 9.0); temper = 0
			if t > 14.0: _enter("away"); cool = 40.0; _still = 0
	if veil < .5 and pos.z > -14.0: for x in [15.0, 10.5, 6.0]: var q := transform * (Vector3(x, 0, 0) * K); solid(Vector2(q.x, q.y), 3.6, 5.0)

## She answers a sonar pulse with her own, and hers is far better.
func _answer(sp: Vector2) -> void:
	Sfx.play("clicks", 1.0, .55); Game.thump.emit(.25); eco.charted.emit(sp, 92.0); if state != "away": tale("song")

func step_body(dt: float) -> void:
	var g := eco.time; var sw := sin(g * .5); tilt = lerpf(tilt, .27 + sw * .02, minf(dt, 1)); transform = Transform3D(Basis(Vector3.BACK, PI + tilt) * Basis(Vector3.RIGHT, PI + sin(g * .31) * .05), pos + Vector3(0, sin(g * .43) * .35, 0)); mesh.visible = veil < .97; visible = mesh.visible
	jaw.rotation.z = -.06 - .05 * (1.0 + sin(g * .4)); for i in 2: var s := 1.0 if i == 0 else -1.0; (fins[i] as Node3D).rotation = Vector3(s * (-.42 + sw * .14), s * .2, -.40 + sin(g * .5 + 1.0) * .10)
	var bl := fmod(g, 7.3); for h in eyes: h.scale.y = 1.0 if bl > .35 else .12
	mat.set_shader_parameter("hide", veil * .92 if veil > .02 else 0.0); mat.set_shader_parameter("key", .36 * (1.0 - veil)); for h in eyes: h.visible = veil < .7
