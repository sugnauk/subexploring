class_name PaintedPlace
extends PaintedGiant
## A whole painting to sail through, cut into layers (art/paint/place.py): far plate, middle ground, near ground, dark front, and what moves among them.
## The animal painted there is its resident and keeps the records. Pieces say in rig.json how they stir: "flow" [pixels, grain, speed, held at 0 nowhere 1 foot 2 top 5 rising smoke], "glow" [base, swing, rate].

var folder := ""
var room := Vector2(19, 10.6)                # half the water it fills

func radius() -> float: return 6.0
func names() -> Dictionary: return {"calm": "resting"}
func open_at(c: Vector2, art_: String, grids := {}) -> void:
	centre = c; folder = art_; state = "calm"; stage = Rect2(c - room, room * 2.0); view_size = 22.0; pin = .55; load_rig(art_, grids); pos = Vector3(c.x, c.y, -4); position = pos; mesh = bits.values()[0].n; mat = bits.values()[0].m
	for k in rig:
		var q: Dictionary = rig[k]; var m: ShaderMaterial = bits[k].m
		if q.has("flow"): var f: Array = q.flow; m.set_shader_parameter("flow", Vector4(f[0], f[1], f[2], f[3])); m.set_shader_parameter("origin", Vector2(q.at[0], q.at[1]))
		if q.has("flow") and int(q.flow[3]) in [1, 2]: m.set_shader_parameter("stir", 9.0)
		if q.has("glow"): var g: Array = q.glow; m.set_shader_parameter("beat", Vector3(g[0], g[1], g[2]))
func at_(p: Vector2, r: float) -> bool: return world(p).distance_to(eco.sub.planar()) < r and not eco.sub.docked
func here(sp: Vector2) -> bool: return stage.has_point(sp) and not eco.sub.docked
