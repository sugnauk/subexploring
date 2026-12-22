class_name YoungVolcano
extends PaintedScene
## Mount Cinder (art/paint/volcano.py): the painted summit, sixty metres of mountain built from its lava, and the arch beside it. It breathes in for a while and then throws its stones at whatever is in the open; the lava arch is the one roof in the place.

const VENT := Vector2(1240, 470)
const ARCH := Rect2(190, 300, 500, 290)          # painting pixels in which the arch keeps stones off
const REST := 15.0
const TELL := 3.2
const BLOW := 8.4
const FLY := 2.8
var hits := 0
var hid := 0.0
var fire := 0.0
var stones := {}                                  # name -> {from, to, high, t0, hot}

func build() -> void:
	super(); stage = Rect2(1270, -332, 134, 116); view_size = 46.0; pin = .3; param(["cone", "left"], "crisp", .22); place("far", Vector2(1100, 1385), 0.0, 1.0, 1.9)
func radius() -> float: return 9.0
func names() -> Dictionary: return {"resting": "resting", "rumbling": "about to blow", "blowing": "erupting"}
func label() -> String: return names().get(state, "resting")
func roofed(p: Vector2) -> bool: return ARCH.has_point(p)
func enter(s: String) -> void:
	state = s; act_t = 0.0
	if s == "rumbling": Sfx.play("rumble", .7, 1.3)
	if s != "blowing": return
	hits = 0; hid = 0.0; Game.thump.emit(.5); Sfx.play("rumble", 1.0); var me := paint_px(eco.sub.planar()); var i := 0; stones.clear()
	for k in bits:
		if not k.begins_with("bomb"): continue
		var there := me + Vector2(rng.randf_range(-60, 60), 0) if i % 3 == 0 else me + Vector2(rng.randf_range(-620, 620), rng.randf_range(-60, 260)); stones[k] = {"to": there, "high": rng.randf_range(330, 420), "t0": .35 * i, "hit": false, "aim": i % 3 == 0}; i += 1
func mind(dt: float, sp: Vector2, ping: bool) -> void:
	var inside := here(sp); var me := paint_px(sp); _pull -= dt; fire = move_toward(fire, {"rumbling": .5, "blowing": 1.0}.get(state, 0.0), dt * .7)
	if inside and ping: tale("answer"); hint = "Pressure under the cone. It blows again soon"
	if not inside:
		if state != "resting": enter("resting"); stones.clear()
		return
	match state:
		"calm", "resting":
			state = "resting"; if act_t > REST: enter("rumbling")
		"rumbling":
			hint = "It is about to blow. Get under the arch" if not roofed(me) else "It is about to blow. Stay under the arch"; if int(act_t * 5) != int((act_t - dt) * 5): Game.thump.emit(.06 + act_t * .03)
			if act_t > TELL: enter("blowing")
		"blowing":
			hid += dt if roofed(me) else 0.0
			for k in stones: _fall(k, stones[k], me)
			if act_t > BLOW: tale("eruption" if hits == 0 else "burnt"); if hid > BLOW * .8: tale("shelter")
			if act_t > BLOW: enter("resting"); stones.clear()
	if me.distance_to(Vector2(1235, 440)) < 150 and not eco.sub.def.heat: eco.sub.hurt(dt * 8.0, "heat", true); hint = "Too hot. The hull is taking it"
func at_time(q: Dictionary, u: float) -> Vector2: return VENT.lerp(q.to, u) + Vector2(0, -float(q.high) * 4.0 * u * (1.0 - u))
func _fall(k: String, q: Dictionary, me: Vector2) -> void:
	var u: float = (act_t - float(q.t0)) / FLY; if u <= .25 or u >= 1.0 or q.hit: return
	var p := at_time(q, u)
	if roofed(p) and u > .5: q.hit = true; Game.puff.emit(world(p), .7); Sfx.play("thud", .4, 1.4)
	elif p.distance_to(me) < 58: q.hit = true; hits += 1; eco.sub.hurt(11.0, "rock"); shove((sp_dir(me - p)) * 26.0); Game.thump.emit(.4); Sfx.play("thud", .8)
func sp_dir(d: Vector2) -> Vector2: return Vector2(d.x, -d.y).normalized()

func step_body(_dt: float) -> void:
	var g := eco.time; var i := 0
	for k in bits:
		if not k.begins_with("bomb"): continue
		var pv: Vector2 = bits[k].pv; var out := 1.0; var to := pv + Vector2(sin(g * .5 + i) * 5.0, sin(g * .8 + i * 2.0) * 9.0); var ang := sin(g * .4 + i) * .16; i += 1
		if state == "rumbling": out = clampf(1.0 - act_t * 1.4, 0, 1)          # the last lot settles before the next goes up
		elif state == "resting": out = clampf(act_t * .8, 0, 1)
		elif stones.has(k): var q: Dictionary = stones[k]; var u: float = (act_t - float(q.t0)) / FLY; out = 1.0 if u > 0 and u < 1.0 and not q.hit else 0.0; to = at_time(q, clampf(u, 0, 1)); ang = u * 9.0
		place(k, to, ang); bits[k].n.visible = out > .02; bits[k].m.set_shader_parameter("gone", (1.0 - out) * .98)
	for k in ["fire", "smoke", "haze"]: bits[k].m.set_shader_parameter("glow", fire * (.35 if k == "fire" else .05))
	bits.cone.m.set_shader_parameter("ember", .15 + fire * .9); place("fire", (bits.fire.pv as Vector2), 0.0, 1.0, 1.0 + fire * .12 + sin(g * 5.0) * .012 * (1.0 + fire))
	for k in work: bits[k].m.set_shader_parameter("gone", work[k] * .98); bits[k].n.visible = work[k] < 1.0; bits[k].m.set_shader_parameter("shine", 1.0 if _pull > 0 else 0.0)
	var w := world(Vector2(1240, 430)); pos = Vector3(w.x, w.y, -4.0); position = pos; frame = Vector2(-4, -14)
