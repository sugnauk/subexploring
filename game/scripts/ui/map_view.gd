class_name MapView
extends Control
## Interactive chart: explored geography, depth lines, landmarks, sightings, markers.
var main: Node
func w2m(p: Vector2) -> Vector2: var b: Rect2 = main.stream.bounds; return Vector2((p.x - b.position.x) / b.size.x, (b.end.y - p.y) / b.size.y) * size
func m2w(p: Vector2) -> Vector2: var b: Rect2 = main.stream.bounds; return Vector2(b.position.x + p.x / size.x * b.size.x, b.end.y - p.y / size.y * b.size.y)
func _process(_d: float) -> void: queue_redraw()
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("04101f")); draw_texture_rect(main.chart.texture(), Rect2(Vector2.ZERO, size), false); var f := Style.font()
	for y in [-50, -100, -200, -300, -400]: var a := w2m(Vector2(main.stream.bounds.position.x, y)); draw_dashed_line(a, Vector2(size.x, a.y), Color(Style.CYAN, .16), 2, 10); draw_string(f, a + Vector2(6, -5), "%d m" % int(Data.depth_of(y)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(Style.DIM, .7))
	for l in Game.landmarks:
		if l.id in Game.p.visited or l.id == "harbour": var q := w2m(Vector2(l.x, l.y)); draw_rect(Rect2(q - Vector2(5, 5), Vector2(10, 10)), Style.AMBER); draw_string(f, q + Vector2(12, 7), l.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Style.TEXT)
	for s in Game.p.photos: draw_circle(w2m(Vector2(s.x, s.y)), 4, Style.RARITY[Data.species[s.species].rarity])
	var e: Emperor = main.eco.emperor()
	if e and "tag" in Game.p.emperor.aims: var q := w2m(e.plan()); draw_arc(q, 9, 0, TAU, 20, Style.RARITY.legendary, 3); draw_string(f, q + Vector2(14, 7), "The Emperor", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Style.RARITY.legendary)
	for m in Game.p.markers: var q := w2m(Vector2(m[0], m[1])); draw_colored_polygon(PackedVector2Array([q, q + Vector2(-8, -18), q + Vector2(8, -18)]), Style.RED)
	var s := w2m(main.sub.planar()); draw_circle(s, 9, Color("fbb80c")); draw_arc(s, 14 + 4 * sin(Time.get_ticks_msec() * .004), 0, TAU, 24, Style.TEXT, 2)
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for m in Game.p.markers: if w2m(Vector2(m[0], m[1])).distance_to(e.position + Vector2(0, 9)) < 18: Game.p.markers.erase(m); return
		var w := m2w(e.position); Game.p.markers.append([w.x, w.y])
