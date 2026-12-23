class_name Fx
extends RefCounted
## World-space event effects: sediment, ink, ambient marine snow and coral bubbles.
var root: Node3D
var snow: GPUParticles3D
static var keep: Fx

func attach(r: Node3D) -> void:
	keep = self; root = r; Game.puff.connect(_puff); Game.ink.connect(_ink)
	snow = flakes(); root.add_child(snow)
	var t := Timer.new(); t.wait_time = .5; t.autostart = true; root.add_child(t)
	t.timeout.connect(func(): var c := root.get_viewport().get_camera_3d(); if c: snow.global_position = Vector3(c.position.x, c.position.y, 0))

static func flakes() -> GPUParticles3D:
	var snow := GPUParticles3D.new(); snow.amount = 170; snow.lifetime = 14; snow.preprocess = 14; snow.local_coords = false; snow.visibility_aabb = AABB(Vector3(-60, -40, -30), Vector3(120, 80, 60))
	var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(34, 20, 5); m.gravity = Vector3(.03, -.03, 0); m.initial_velocity_min = .05; m.initial_velocity_max = .25; m.spread = 180; m.scale_min = .03; m.scale_max = .075
	m.color = Color(.75, .95, .95, .55); m.turbulence_enabled = true; m.turbulence_noise_strength = .25; m.turbulence_noise_scale = 5; snow.process_material = m; _draw(snow, 2); return snow

static func _draw(p: GPUParticles3D, kind: int) -> void:
	var q := QuadMesh.new(); p.draw_pass_1 = q; var s := ShaderMaterial.new(); s.shader = load("res://shaders/bubble.gdshader"); s.set_shader_parameter("kind", kind); p.material_override = s; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _burst(at: Vector2, n: int, life: float, c: Color, sz: Vector2, v: float, kind := 1) -> void:
	var p := GPUParticles3D.new(); p.one_shot = true; p.explosiveness = .92; p.amount = n; p.lifetime = life; p.position = Vector3(at.x, at.y, .6)
	var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = .4; m.spread = 180; m.flatness = .6; m.initial_velocity_min = v * .3; m.initial_velocity_max = v; m.damping_min = v * .5; m.damping_max = v; m.gravity = Vector3(0, .12, 0); m.scale_min = sz.x; m.scale_max = sz.y; m.color = c
	var g := GradientTexture1D.new(); var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 1)); gr.set_color(1, Color(1, 1, 1, 0)); g.gradient = gr; m.color_ramp = g; p.process_material = m; _draw(p, kind); root.add_child(p); p.emitting = true; p.finished.connect(p.queue_free)

func _puff(at: Vector2, k: float) -> void: _burst(at, int(10 + 14 * k), 2.6, Color(.5, .5, .4, .8), Vector2(.7, 1.9) * (0.7 + k * .5), 1.8 * k)
func _ink(at: Vector2) -> void: _burst(at, 22, 4.5, Color(.03, .02, .07, .9), Vector2(2.2, 5.5), 4.5, 3); Sfx.play("boost", .35, .7)
