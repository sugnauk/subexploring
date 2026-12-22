extends Node
## Audio director: crossfades beds and music by depth, plays one-shots, drives the motor.

var beds := {}
var _pool: Array[AudioStreamPlayer] = []
var _i := 0
var _streams := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Music", "Sfx"]:
		AudioServer.add_bus(); var i := AudioServer.bus_count - 1; AudioServer.set_bus_name(i, b); AudioServer.set_bus_send(i, "Master")
	for n in ["motor", "amb_reef", "amb_deep", "mus_reef", "mus_deep", "mus_harbour", "torch"]:
		var a := AudioStreamPlayer.new(); var s: AudioStreamOggVorbis = load("res://audio/%s.ogg" % n); s.loop = true; a.stream = s
		a.bus = "Music" if n.begins_with("mus") else "Sfx"; a.volume_db = -80; add_child(a); beds[n] = [a, 0.0, 0.0]
	for i in 12: var a := AudioStreamPlayer.new(); a.bus = "Sfx"; add_child(a); _pool.append(a)

func play(n: String, vol := 1.0, pitch := 1.0, pan_x := 0.0) -> void:
	if not _streams.has(n): _streams[n] = load("res://audio/%s.ogg" % n)
	var a := _pool[_i]; _i = (_i + 1) % _pool.size()
	a.stream = _streams[n]; a.volume_db = linear_to_db(clampf(vol * (1.0 - .25 * absf(pan_x)), .001, 1.5)); a.pitch_scale = pitch; a.play()

func bed(n: String, target: float, pitch := 1.0) -> void:
	beds[n][2] = target; (beds[n][0] as AudioStreamPlayer).pitch_scale = pitch

func _process(dt: float) -> void:
	for n in beds:
		var b: Array = beds[n]; var a: AudioStreamPlayer = b[0]
		b[1] = move_toward(b[1], b[2], dt * (3.0 if n in ["motor", "torch"] else .35))
		if b[1] > .001 and not a.playing: a.play()
		elif b[1] <= .001 and a.playing: a.stop()
		a.volume_db = linear_to_db(maxf(b[1], .0001))

## depth01: 0 surface .. 1 basin
func scene(where: String, depth01 := 0.0) -> void:
	var out := where == "sea"
	bed("amb_reef", (1.0 - smoothstep(.15, .6, depth01)) * .8 if out else .25); bed("amb_deep", smoothstep(.2, .7, depth01) * .9 if out else 0.0)
	# music breathes: long phrases with silence between them
	var ph := fmod(Time.get_ticks_msec() / 1000.0, 230.0); var on := 1.0 if ph < 140.0 else 0.0
	bed("mus_reef", (1.0 - smoothstep(.25, .5, depth01)) * .7 * on if out else 0.0); bed("mus_deep", smoothstep(.35, .6, depth01) * .75 * on if out else 0.0)
	bed("mus_harbour", 0.0 if out else .8)
	if where != "sea": bed("motor", 0.0); bed("torch", 0.0)
