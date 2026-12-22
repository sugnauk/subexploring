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
	if not opt.has("fleet"):
		stream = WorldStream.new(); view.vp.add_child(stream); stream.update_view(p, view.half(), true)
	var ids: Array = Data.subs.keys() if opt.has("fleet") else [opt.only]
	for i in ids.size():
		var sb := Submarine.new(); sb.setup(ids[i], Data.subs[ids[i]]); sb.control = false; sb.process_mode = Node.PROCESS_MODE_DISABLED
		var o: PackedStringArray = opt.sub.split(",")
		sb.position = Vector3(p.x - 14 + (i % 2) * 19, p.y + 7.6 - (i / 2) * 5.6, 0) if opt.has("fleet") else Vector3(float(o[0]), float(o[1]), 0)
		view.vp.add_child(sb); sb.aim = sb.planar() + Vector2(20, 1); sb._process(.016)
	if has_method("extra"): call("extra")
	for i in int(opt.frames):
		RenderingServer.global_shader_parameter_set("g_time", 20.0 + i * .1); await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(opt.out)
	print("prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " ms ", Time.get_ticks_msec()); get_tree().quit()
