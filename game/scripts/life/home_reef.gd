class_name HomeReef
extends PaintedPlace
## The Overlook as it was painted. Only scenery: the turtle, the octopus and the angelfish in front of it are the living ones.

func raise(e: Ecosystem) -> void:
	eco = e; id = "home_reef"; open_at(PaintedScene.REEF, "reef")
	for k in bits: bits[k].m.set_shader_parameter("day", .95)
func stir(_dt: float) -> void:
	place("ember", (bits.ember.pv as Vector2) + Vector2(sin(eco.time * .3) * 26.0, sin(eco.time * .47) * 9.0))
