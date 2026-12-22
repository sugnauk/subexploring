extends Node
var view: PixelView; var stream: WorldStream; var mood: WaterMood; var sub: Submarine
var cam := Vector2.ZERO
func _ready():
	for a in ["move_left","move_right","move_up","move_down","rotate_left","rotate_right","boost","brake"]:
		InputMap.add_action(a)
	view = PixelView.new(); add_child(view)
	stream = WorldStream.new(); view.vp.add_child(stream)
	mood = WaterMood.new(); view.vp.add_child(mood)
	sub = Submarine.new(); sub.setup(Data.subs.minnow); sub.position = Vector3(92.6,-11.0,0); view.vp.add_child(sub)
	var a := OS.get_cmdline_user_args(); var p := Vector2(100,-11.3); var s := 22.5; var o := "o.png"
	for x in a:
		if x.begins_with("pos="): var q = x.substr(4).split(","); p = Vector2(float(q[0]), float(q[1])); s = float(q[2]) if q.size()>2 else s
		if x.begins_with("sub="): var q = x.substr(4).split(","); sub.position = Vector3(float(q[0]), float(q[1]),0)
		if x.begins_with("out="): o = x.substr(4)
		if x.begins_with("h="): view.set_internal_height(int(x.substr(2)))
		if x.begins_with("hour="): mood.hour = float(x.substr(5))
	view.place(p, s); mood.apply(p.y); stream.update_view(p, view.half(), true)
	print('ready ', Time.get_ticks_msec())
	for i in 7:
		Game.time += .1; RenderingServer.global_shader_parameter_set("g_time", Game.time)
		await RenderingServer.frame_post_draw
		print(i,' ',Time.get_ticks_msec(),' d',RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_viewport().get_texture().get_image().save_png(o); get_tree().quit()
