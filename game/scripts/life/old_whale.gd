class_name OldWhale
extends PaintedGiant
## Grandmother, cut from her painting (art/paint/old_whale.py). She keeps the graveyard and comes to look at anything that hangs still in it.
## Then she sings: a few clicks, and a wait. Answer with as many pulses of sonar and she trusts you with the next verse. She never fights.
## away -> coming -> watching -> leaving -> away

const MID := Vector2(1090, 250)
const EYE := Vector2(1086, 305)
const CHIN := Vector2(1090, 402)
const SHOULDER := Vector2(1290, 322)
const FAR := Vector2(760, -520)              # where she waits, in painting pixels from where she was painted
const VERSES := [2, 1, 3]
const BEAT := .85
var off := FAR
var tilt := 0.0
var size := .62
var lid := 1.0
var gape := 0.0
var verse := 0                               # verses learned
var phrase := ""                             # "" | sing | answer
var said := 0
var clock := 0.0
var _gaze := 0.0
var _still := 0.0
var _rest := 4.0
var _hush := 0.0
var _note := 0.0
var _sway := {}
const HERS := ["body", "maw", "jaw", "fin", "eye"]

func names() -> Dictionary: return {"away": "migrating", "coming": "investigating", "watching": "investigating", "leaving": "migrating"}
func radius() -> float: return 11.0
func heard() -> bool: return true
func near() -> bool: return veil < .6
func build() -> void:
	centre = Vector2(890, -268); state = "away"; veil = 1.0; stage = Rect2(850, -286, 80, 40); view_size = 31.0; pin = .85; load_rig("whale", {"body": [36, 14], "jaw": [16, 4], "maw": [16, 3], "fin": [10, 12], "mast": [8, 10], "shoal0": [16, 6], "shoal1": [14, 6], "shoal2": [12, 8], "gel0": [4, 8], "gel1": [4, 8], "gel2": [4, 8], "gel3": [4, 8], "gel4": [4, 8]}); mesh = bits.body.n; mat = bits.body.m; verse = int(Game.p.flags.get("song", 0))
func soil() -> void: verse = 0; Game.p.flags["song"] = 0; phrase = ""; _rest = 3.0
func eye_at() -> Vector2: return world(on("eye", EYE))

func mind(dt: float, sp: Vector2, ping: bool) -> void:
	var sub := eco.sub; var here := stage.has_point(sp) and not sub.docked; var quiet := sub.noise < .4; var q := paint_px(sp)
	match state:
		"away":
			veil = move_toward(veil, 1.0, dt * .15); off = off.lerp(FAR + Vector2(sin(eco.time * .11) * 60, 0), minf(dt * .4, 1)); size = lerpf(size, .62, minf(dt, 1)); _still = _still + dt if here and quiet else maxf(_still - dt, 0); _gaze = 0
			if here: hint = "Something is singing far off. Hang still, motors quiet" if quiet else ""
			if ping and here: _answer(sp); _still += 4.0
			if _still > 8.0 and cool <= 0: _enter("coming"); Sfx.play("whale", .9, .8)
		"coming":
			var k := smoothstep(0, 9.0, t); veil = 1.0 - smoothstep(0, 6.0, t); off = FAR.lerp(Vector2.ZERO, k); size = lerpf(.62, 1.0, k); trust = 0
			if ping: _answer(sp)
			if t > 9.0: _enter("watching"); _rest = 5.0; phrase = ""
		"watching":
			veil = 0; size = lerpf(size, 1.0, minf(dt, 1)); var lean := Vector2(clampf((q.x - 350) * .18, -90, 90), clampf((q.y - 500) * .22, -40, 50)) if here else Vector2.ZERO; off = off.lerp(lean, minf(dt * .35, 1)); temper = maxf(temper + dt * (maxf(sub.noise - .75, 0) * .6 - .04), 0)
			_gaze = _gaze + dt if sp.distance_to(eye_at()) < 29.0 and quiet else maxf(_gaze - dt * .5, 0)
			if _gaze > 6.0: tale("gaze")
			if ping: tale("song"); _echo()
			_sing(dt, ping, here, sp)
			if temper > 1.0 or t > 140.0 or not here and t > 8.0: _enter("leaving"); phrase = ""; Sfx.play("whale", .8, .7)
		"leaving":
			var k := smoothstep(0, 13.0, t); off = off.lerp(FAR, minf(dt * .22, 1)); size = lerpf(1.0, .62, k); veil = smoothstep(4.0, 13.0, t); temper = 0
			if t > 14.0: _enter("away"); cool = 40.0; _still = 0
	if veil < .5: for c in [Vector2(560, 360), Vector2(720, 330), Vector2(900, 290)]: solid(world(on("body", c)), 4.2, 5.0)

## She sings a verse and listens. The pilot answers with the same number of pulses.
func _sing(dt: float, ping: bool, here: bool, sp: Vector2) -> void:
	_rest -= dt; clock += dt; _note = move_toward(_note, 0, dt * 2.0)
	if verse >= 3 and phrase == "":
		if _rest <= 0: _rest = 9.0; Sfx.play("whale", .7, 1.0); _note = 1.0
		return
	var n: int = VERSES[mini(verse, 2)]
	match phrase:
		"":
			if _rest <= 0 and here: phrase = "sing"; clock = -.6; said = 0
		"sing":
			hint = "She is singing. Count"
			if clock >= said * BEAT: said += 1; _note = 1.0; Sfx.play("clicks", 1.0, .6 + said * .06); Game.thump.emit(.15)
			if said >= n and clock > n * BEAT + .3: phrase = "answer"; said = 0; clock = 0; _hush = 0
		"answer":
			if ping: said += 1; _hush = 0
			_hush += dt; hint = "She sang %d. Answer with your sonar  %d / %d" % [n, said, n]
			if said > n: _fail("Too many. She will sing it again")
			elif said == n and _hush > 1.2: _learn(sp)
			elif clock > n * 3.4 + 6.0: _fail("She waits, and sings it again")
func _fail(s: String) -> void: phrase = ""; _rest = 3.0; Game.toast.emit(s, "info"); Sfx.play("clicks", .6, .5)
func _learn(sp: Vector2) -> void:
	phrase = ""; _rest = 7.0; verse += 1; Game.p.flags["song"] = verse; Sfx.play("whale", 1.0, 1.1); Game.thump.emit(.4); _gaze += 2.0
	match verse:
		1: Game.toast.emit("She shows you the graveyard", "good"); eco.charted.emit(sp, 92.0)
		2: Game.toast.emit("She shakes an old trophy loose", "good"); gift("sucker_ring", world(on("body", Vector2(700, 300))) + Vector2(0, -6.0), 9)
		3: tale("duet"); Game.toast.emit("You know the whole song now", "good"); eco.charted.emit(centre, 170.0); gift("recorder", sp + Vector2(3.5, -1.0), 9)
func _answer(sp: Vector2) -> void: _echo(); eco.charted.emit(sp, 92.0)
func _echo() -> void: Sfx.play("clicks", 1.0, .55); Game.thump.emit(.25); _note = 1.0

func _her(p: Vector2) -> Vector2: return MID + off + ((p - MID) * size).rotated(tilt)
func step_body(dt: float) -> void:
	var g := eco.time; var u := minf(dt, 1.0); tilt = lerpf(tilt, sin(g * .31) * .014 - off.y * .00012, u); var bob := Vector2(sin(g * .23) * 8.0, sin(g * .43) * 9.0); var o := off; off += bob
	gape = lerpf(gape, _note * .055 + .012 * (1.0 + sin(g * .4)), minf(dt * 4.0, 1.0))
	var tail: Array = [Vector2(1420, 120), Vector2(1, -.32), 700.0, sin(g * .5) * .05]; var nod: Array = [Vector2(1060, 250), Vector2(-1, .12), 420.0, sin(g * .5 + 1.0) * .012]
	place("body", _her(MID), tilt, 1, size); bends("body", [tail, nod]); place("maw", on("body", CHIN), tilt + gape * .4, 1, size); place("jaw", on("body", CHIN), tilt - gape, 1, size); place("fin", on("body", SHOULDER), tilt + sin(g * .5 + .6) * .05, 1, size)
	bends("fin", [[Vector2(1400, 450), Vector2(.6, .8), 170.0, sin(g * .5 - .3) * .10]]); bends("jaw", [[Vector2(900, 440), Vector2(-1, .2), 300.0, -gape * .3]])
	var q := paint_px(eco.sub.planar()) if eco.sub else EYE; var look := (q - on("body", EYE)).limit_length(300.0) / 300.0 * Vector2(3.0, 1.6); var bl := fmod(g, 7.3); lid = lerpf(lid, .10 if bl < .28 else 1.0, minf(dt * 16.0, 1.0)); place("eye", on("body", EYE) + look * size, tilt, 1, size); var e: Node3D = bits.eye.n; e.scale = Vector3(size, size * lid, 1)
	pos = Vector3(world(MID + off).x, world(MID + off).y, -6.0); position = pos; frame = centre - Vector2(pos.x, pos.y); off = o
	param(HERS, "lost", veil); for k in HERS: bits[k].n.visible = veil < .97
	# the rest of the painting is alive too
	for i in 3:
		var k := "shoal%d" % i; var b: Dictionary = bits[k]; var d: Vector2 = q - (b.pv as Vector2); var fright := clampf(1.0 - d.length() / 330.0, 0, 1); _sway[k] = (_sway.get(k, Vector2.ZERO) as Vector2).lerp(-d.normalized() * 110.0 * fright, minf(dt * .9, 1)); place(k, b.pv + _sway[k] + Vector2(sin(g * .13 + i * 2.0) * 46.0, sin(g * .21 + i) * 14.0), sin(g * .17 + i) * .05)
		bends(k, [[b.pv + Vector2(60, 0), Vector2(1, 0), 240.0, sin(g * .8 + i) * .10], [b.pv - Vector2(60, 0), Vector2(-1, 0), 240.0, sin(g * .8 + i + 1.4) * .10]])
	for i in 5: var k := "gel%d" % i; var p0: Vector2 = bits[k].pv; var beat := fmod(g * .45 + i * .37, 1.0); place(k, p0 + Vector2(sin(g * .1 + i) * 16.0, -sin(beat * PI) * 9.0 + sin(g * .07 + i * 1.7) * 20.0), sin(g * .16 + i) * .12, 1, 1.0 + .05 * sin(beat * TAU)); bends(k, [[p0 + Vector2(0, 8), Vector2(0, 1), 40.0, sin(g * .9 + i) * .28]])
	bends("mast", [[Vector2(200, 760), Vector2(-.35, -1), 260.0, sin(g * .27) * .012]])
