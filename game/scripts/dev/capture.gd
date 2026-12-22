extends Node
## Developer capture rig. godot --path game res://scenes/dev/capture.tscn -- pos=100,-11.3,22.5 sub=92,-11 out=a.png
## Options: h=<internal height> hour=<0-24> frames=<n> fleet=1 only=<sub id>
var view: PixelView; var stream: WorldStream; var mood: WaterMood
var opt := {"out": "o.png", "pos": "100,-11.3,22.5", "sub": "93.0,-11.0", "h": "360", "hour": "10", "frames": "5", "only": "minnow"}

func _ready() -> void:
	for x in OS.get_cmdline_user_args(): opt[x.get_slice("=", 0)] = x.get_slice("=", 1)
	view = PixelView.new(); view.internal_h = int(opt.h); add_child(view)
	mood = WaterMood.new(); view.vp.add_child(mood); mood.hour = float(opt.hour)
	var q: PackedStringArray = opt.pos.split(","); var p := Vector2(float(q[0]), float(q[1])); var s := float(q[2]) if q.size() > 2 else 22.5
	view.place(p, s); mood.apply(p.y)
	if not opt.has("fleet") and not opt.has("bestiary"):
		stream = WorldStream.new(); view.vp.add_child(stream); stream.update_view(p, view.half(), true)
	var ids: Array = Data.subs.keys() if opt.has("fleet") else [opt.only]
	if opt.has("bestiary"): ids = []
	for i in ids.size():
		var sb := Submarine.new(); sb.setup(ids[i], Data.subs[ids[i]]); sb.control = false; sb.process_mode = Node.PROCESS_MODE_DISABLED
		var o: PackedStringArray = opt.sub.split(",")
		sb.position = Vector3(p.x - 14 + (i % 2) * 19, p.y + 7.6 - (i / 2) * 5.6, 0) if opt.has("fleet") else Vector3(float(o[0]), float(o[1]), 0)
		view.vp.add_child(sb); sb.aim = sb.planar() + Vector2(20, 1); sb._process(.016)
	if opt.has("bestiary"): _bestiary(p)
	for i in int(opt.frames):
		RenderingServer.global_shader_parameter_set("g_time", 20.0 + i * .1); await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(opt.out)
	print("prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " ms ", Time.get_ticks_msec()); get_tree().quit()

func _bestiary(c: Vector2) -> void:
	var small := ["angelfish", "anthias", "blue_tang", "yellow_tang", "parrotfish", "butterflyfish", "lionfish", "grouper", "sardine", "fusilier", "triggerfish", "barracuda", "lanternfish", "hatchetfish"]
	var rigs := {"turtle": 2, "octopus": 7, "crab": 6, "eagle_ray": 5, "manta_ray": 5, "moon_jelly": 3, "crown_jelly": 3, "reef_shark": 1, "sperm_whale": 4}
	for i in small.size(): _actor(small[i], 1, 2.0, c + Vector2(-9.5 + (i % 7) * 3.1, 4.8 - (i / 7) * 2.0))
	var x := [[-8.5, .2, 1.5], [-3.5, .2, 1.3], [.4, -.4, 1.0], [4.0, .4, 1.3], [8.3, .4, 1.3], [-9, -4.0, 1.0], [-6.8, -3.6, 1.2], [-2.5, -4.2, 1.5], [5.5, -4.0, .55]]
	var k := rigs.keys()
	for i in k.size(): _actor(k[i], rigs[k[i]], x[i][2], c + Vector2(x[i][0], x[i][1]))

func _actor(id: String, rig: int, s: float, at: Vector2) -> void:
	var m := MeshInstance3D.new(); m.mesh = WorldStream.glb_mesh("res://models/%s.glb" % id); m.position = Vector3(at.x, at.y, 0); m.scale = Vector3.ONE * s
	m.rotation = Vector3(.12, -.35, 0)
	m.material_override = Submarine.rig_mat({"rig": rig, "body": 13.0 if id == "sperm_whale" else (2.2 if rig != 1 or id == "reef_shark" else 1.0), "custom": Vector4(.3, 0.0 if rig == 7 else 1.0, .5, 0)}); view.vp.add_child(m)
