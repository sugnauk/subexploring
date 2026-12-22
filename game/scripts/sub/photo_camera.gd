class_name PhotoCamera
extends Node
## Hull camera: aim, zoom, hold focus, set exposure, shoot. Scores are explained to the player part by part.

signal taken(shot: Dictionary, img: Image, news: Dictionary)
const REACH := 13.0
var main: Node
var on := false
var center := Vector2.ZERO
var size := 11.0
var focus := 0.0              # 0..1 sharpness of the held subject
var ev := 0.0
var target := {}
var hold := 0.0
var _cool := 0.0

func toggle(v: bool) -> void:
	on = v; focus = 0; target = {}; ev = 0.0
	if on: center = main.sub.nose() + Vector2(main.sub.face_dir * 5.0, 0); size = 11.0
	Sfx.play("ui", .7)

func min_size() -> float: return 7.0 / float(main.sub.def.zoom)
## Viewfinder in world units: a 3:2 frame filling 72% of the view height.
func frame() -> Rect2: var h := size * .72; return Rect2(center - Vector2(h * .75, h * .5), Vector2(h * 1.5, h))

func step(dt: float, aim: Vector2) -> void:
	_cool -= dt; var o: Vector2 = main.sub.planar()
	var want := o + (aim - o).limit_length(REACH)
	center = center.lerp(want, clampf(dt * 5.0, 0, 1))
	if Input.is_action_just_pressed("zoom_in"): size = maxf(size * .88, min_size())
	if Input.is_action_just_pressed("zoom_out"): size = minf(size / .88, 14.0)
	ev = clampf(ev + Input.get_axis("rotate_right", "rotate_left") * dt * 1.6, -2, 2)
	target = _pick()
	hold = move_toward(hold, 1.0 if Input.is_action_pressed("secondary") else 0.0, dt * 5)
	# autofocus drifts to ~60%; holding focus on a steady subject brings it in
	var shake: float = main.sub.velocity().length() * .10 + (target.speed * .05 if not target.is_empty() else 0.0)
	var goal := 0.0 if target.is_empty() else clampf((.62 + .42 * hold) - shake * (1.0 - .55 * hold), .1, 1.0)
	focus = move_toward(focus, goal, dt * (.9 if goal > focus else 1.6))

func _pick() -> Dictionary:
	var f := frame(); var best := {}; var bs := 0.0
	for s in main.eco.subjects():
		var q: Vector2 = main.view.warp(s.at); var r: float = s.r * main.view.warp_scale(s.at.z)
		if not f.grow(r * .3).has_point(q) or s.at.z < -34.0 and s.r < 4: continue
		var k: float = (r + .25) / (1.0 + q.distance_to(center) * .8) * (.25 if s.camo > .6 else 1.0) * (1.0 + float(Ecosystem.RARITY[Data.species[s.id].rarity]) * .12)
		if k > bs: bs = k; best = s; best.q = q; best.rr = r
	return best

func light_at(p: Vector2) -> float:
	var sub: Submarine = main.sub
	var amb: float = main.mood.brightness(p.y)
	var to := p - sub.nose(); var lit := 0.0
	if sub.lights and to.x * sub.face_dir > 0 and to.length() < 17 and absf(to.y) < 1.2 + absf(to.x) * .34: lit = .75 * (1.0 - to.length() / 19.0)
	return clampf(amb + lit, 0, 1.2)

func ideal_ev(p: Vector2) -> float: return lerpf(1.7, 0.0, smoothstep(0.0, .75, light_at(p)))

func assess() -> Dictionary:
	if target.is_empty(): return {}
	var f := frame(); var t := target; var d: Dictionary = Data.species[t.id]
	var fill := clampf(t.rr * 2.0 / f.size.x, 0, 2); var parts := {}
	parts["Size in frame"] = clampf(fill / .42, 0, 1) if fill < .8 else clampf(1.6 - fill * .75, .3, 1)
	parts["Focus"] = clampf(focus, 0, 1)
	var u: Vector2 = ((t.q - f.position) / f.size - Vector2(.5, .5)).abs()
	var thirds := Vector2(absf(u.x - .167), absf(u.y - .167)).length()
	parts["Framing"] = clampf(1.0 - minf(u.length(), thirds) * 2.6, .1, 1)
	parts["Exposure"] = clampf(1.0 - absf(ev - ideal_ev(t.q)) * .55, .1, 1)
	var hid: float = t.camo * .5
	if main.stream.clearance(Vector2(t.at.x, t.at.y)) < -.6: hid = .7
	parts["Clear view"] = 1.0 - hid
	var n := 0
	for s in main.eco.subjects(): if s.id == t.id and f.has_point(main.view.warp(s.at)): n += 1
	var sc: float = parts["Size in frame"] * 28 + parts["Focus"] * 26 + parts["Framing"] * 18 + parts["Exposure"] * 16 + parts["Clear view"] * 12
	var special: bool = t.state in ["hunting", "feeding", "breathing", "camouflaged", "scattering", "defending territory", "buried", "following", "displaying", "stalking"]
	if special: sc += 8
	if n > 4: sc += 3
	return {"species": t.id, "score": int(clampf(sc, 1, 100)), "parts": parts, "state": t.state, "variant": t.variant, "count": n, "depth": Data.depth_of(t.at.y), "cm": snappedf(float(d.size_cm) * t.size, .1), "hour": main.mood.hour, "x": t.at.x, "y": t.at.y}

func shoot() -> void:
	if _cool > 0: return
	_cool = .9; Sfx.play("shutter")
	var shot := assess(); var img: Image = main.view.grab_rect(frame(), ev)
	main.flash = .8
	if shot.is_empty(): Game.toast.emit("Nothing identifiable in frame", "info"); return
	var news := Game.add_photo(shot, img)
	taken.emit(shot, img, news)
