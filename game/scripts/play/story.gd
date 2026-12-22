class_name Story
extends Node3D
## The Halcyon's atlas (data/story.json): eleven recordings, each handed over where one of the great animals lives, once it has let the boat close, by patience or by nerve.
## Progress is Game.p.story: open, step (recordings taken), paid, told (harbour scenes seen), done. Everything asked for is a finding, so whatever was learnt earlier counts.

const REACH := 2.8
const PACE := 40.0                       # characters a second
var main: Node
var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json"))
var now := {}                            # the recording being heard: {n, title, lines, i, t}
var reel: Node3D                         # the one waiting to be taken
var at := Vector2.ZERO
var queue: Array = []                    # harbour scene: [page, who, words]
var after := "harbour"
var song := -1.0                         # seconds into the answer at the end, or -1
var _wait := 0.0
var _heard := false
var _shapes: Array = []
var _t := 0.0

func s() -> Dictionary: return Game.p.story
func count() -> int: return book.steps.size()
func step_i() -> int: return int(s().step)
func live() -> bool: return s().open and not s().done
func current() -> Dictionary: return book.steps[step_i()] if live() and step_i() < count() else {}
static func page(id: String) -> Texture2D: return load("res://art/story/page_%s.png" % id)

func place(q: Dictionary) -> Dictionary: return main.nav.place(q.place)
func close_to(q: Dictionary, sp: Vector2) -> bool: var l := place(q); return Vector2(l.x, l.y).distance_to(sp) < float(l.r) + (4.0 if q.has("ping") else 30.0)
func met(q: Dictionary) -> bool: return _heard if q.has("ping") else Game.findings(q.of).any(func(k): return k in q.keys)

## For the course keeper.
func goal() -> Dictionary:
	if not live(): return {}
	if step_i() >= count(): return main.nav._home("The Atlas", "Take the last recording home")
	var q := current(); var l := place(q); var title := "The Atlas   %d of %d" % [step_i() + 1, count()]
	if reel: return {"title": title, "name": "A recording", "at": at, "r": 1.0, "do": "Pick it up", "home": false, "site": true}
	return {"title": title, "name": l.name, "at": Vector2(l.x, l.y), "r": float(l.r), "do": q.do, "home": false}

# ------------------------------------------------------------ in the water
func step(dt: float) -> void:
	_t += dt; _play(dt); if song >= 0: _answer(dt)
	var q := current(); var sp: Vector2 = main.sub.planar(); if q.is_empty(): _drop_reel(); return
	if not now.is_empty() or reel: main.calls.wait = maxf(main.calls.wait, 5.0)
	if reel and at.distance_to(sp) > 60: _drop_reel()
	if not close_to(q, sp): _wait = 0; _heard = false
	elif not reel and song < 0:
		if q.has("ping") and main.sonar.pulse_r >= 0 and main.sonar.pulse_r < 2.0: _heard = true
		_wait = _wait + dt if met(q) and now.is_empty() else 0.0
		if _wait > 2.5:
			_wait = 0
			if q.has("chorus") and not s().get("sung", false): _begin_song()
			else: _show_reel(sp)
	if reel:
		var d := at.distance_to(sp); if d < 9.0: at = at.move_toward(sp, dt * 1.6)
		reel.position = Vector3(at.x, at.y + sin(_t * 1.4) * .25, .6); reel.rotation = Vector3(0, sin(_t * .7) * .5, sin(_t * .9) * .14)
		if d < REACH: take()

func _show_reel(sp: Vector2) -> void:
	var f: float = main.sub.face_dir; at = sp + Vector2(0, 2)
	for o: Vector2 in [Vector2(8 * f, 2.5), Vector2(-8 * f, 2.5), Vector2(6 * f, 0), Vector2(-6 * f, 0), Vector2(0, 6), Vector2(4 * f, 1), Vector2(-4 * f, 1)]:
		if main.stream.clearance(sp + o) > 1.6 and main.stream.clearance(sp + o * .5) > 1.0: at = sp + o; break
	reel = Node3D.new(); add_child(reel); var m: Node3D = (load("res://models/loot_recorder.glb") as PackedScene).instantiate(); m.scale = Vector3.ONE * 1.5; reel.add_child(m)
	var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/kit.gdshader"); for c in m.find_children("*", "MeshInstance3D", true, false): c.material_override = mt; c.extra_cull_margin = 6
	reel.add_child(Submarine.halo(Color(1, .78, .36), 4.2)); reel.position = Vector3(at.x, at.y, .6); Sfx.play("echo", .8, 1.3); Game.puff.emit(at, .5); Game.toast.emit("Something small is ticking nearby", "info")
func _drop_reel() -> void: if reel: reel.queue_free(); reel = null
func take() -> void:
	var q := current(); _drop_reel(); hear(step_i()); s().step = step_i() + 1; _heard = false; Game.gain(80); Sfx.play("rare", .7); Game.changed.emit(); main.nav.refresh()
	Game.toast.emit("Atlas page found: %s" % q.title if q.id != "arch" and q.id != "orchard" else "Recording found: %s" % q.title, "good")

func hear(i: int) -> void: var q: Dictionary = book.steps[i]; now = {"n": i + 1, "title": q.title, "lines": q.lines, "i": 0, "t": -1.0}
func _play(dt: float) -> void:
	if now.is_empty(): return
	var was: float = now.t; now.t += dt; var l: String = now.lines[now.i]; if int(was * 9) != int(now.t * 9) and now.t > 0 and now.t * PACE < l.length(): Sfx.play("ui", .10, 1.5 + randf() * .5)
	if now.t < l.length() / PACE + 2.6: return
	now.t = -.35; now.i += 1; if now.i >= now.lines.size(): now = {}; Sfx.play("ui", .4, .6)

# ------------------------------------------------------------ when they answer
func _begin_song() -> void:
	song = 0.0; Sfx.play("discover", 1.0, .5); Game.thump.emit(.3)
	for i in book.answers.size():
		var n := Sprite3D.new(); n.texture = load("res://art/story/shape_%s.png" % book.answers[i][0]); n.shaded = false; n.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; n.pixel_size = 17.0 / n.texture.get_width(); n.modulate = Color(1, 1, 1, 0); n.render_priority = 4; n.extra_cull_margin = 40; add_child(n); _shapes.append(n)
func _answer(dt: float) -> void:
	var was := song; song += dt; var c := place(book.steps[-1]); var mid := Vector2(c.x, c.y); var g: Giant = main.eco.giant_near(main.sub.planar()); if g is PaintedScene and g.id == "ghost_ray": for k in g.ring_glow: g.ring_glow[k] = maxf(g.ring_glow[k], 1.2 + sin(song * 2.0) * .6)
	for i in _shapes.size():
		var t0 := i * 3.0; var q: Array = book.answers[i]; var u := (song - t0) / 9.0; var n: Sprite3D = _shapes[i]; if was <= t0 and song > t0: Sfx.play(q[2], .9, q[3]); main.hud.announce(q[1]); Game.thump.emit(.12); main.sonar.pulse_at = mid
		var way := 1.0 if i % 2 else -1.0; n.visible = u > 0 and u < 1; n.flip_h = way > 0; n.position = Vector3(mid.x + way * lerpf(-13, 13, clampf(u, 0, 1)), mid.y + [4, -3, 3, -2, -4, 3, 0][i] + sin(song * .6 + i) * .7, -2.6 - i * .05)
		var gold := Color(1.0, .86, .55) if i % 3 == 0 else (Color(.55, .95, 1.0) if i % 3 == 1 else Color(.86, .74, 1.0)); n.modulate = Color(gold, .62 * smoothstep(0, .22, u) * smoothstep(1.0, .7, u))
	if song > _shapes.size() * 3.0 + 7.0: song = -1.0; s().sung = true; _clear_shapes()

## Leaving the water: whatever was half heard can be read in the atlas.
func quiet() -> void: now = {}; _drop_reel(); song = -1.0; _clear_shapes()
func _clear_shapes() -> void:
	for n in _shapes: n.queue_free()
	_shapes.clear()

# ------------------------------------------------------------ at the harbour
## Grants for what came home; paid once.
func settle() -> Array:
	var o: Array = []
	while int(s().paid) < step_i(): var q: Dictionary = book.steps[int(s().paid)]; s().paid = int(s().paid) + 1; Game.p.money += int(q.reward); o.append(["The Atlas: %s" % q.title, int(q.reward)])
	return o
## Is there something to be said? Fills the queue.
func pending() -> bool:
	if s().done or main.dev.on: return false
	queue.clear()
	if not s().open:
		if int(Game.p.stats.expeditions) < 1: return false
		for l in book.intro: queue.append(["", l[0], l[1]])
		return true
	for i in range(int(s().told), step_i()): for l in book.steps[i].home: queue.append([book.steps[i].id, l[0], l[1]])
	if step_i() >= count(): for l in book.ending: queue.append(["orchard", l[0], l[1]])
	return queue.size() > 0
func go_on() -> void:
	queue.pop_front(); if queue.size(): main.screens.open("scene"); return
	said()
func said() -> void:
	queue.clear(); if not s().open: s().open = true; Game.p.nav = {"mode": "story", "id": ""}; main.nav.refresh()
	s().told = step_i(); var over := step_i() >= count(); if over: s().done = true; if Game.p.nav.mode == "story": Game.p.nav = {"mode": "contract", "id": ""}
	Game.save(); if over: Sfx.play("rare", 1.0)
	main.screens.open("ending" if over else after)
