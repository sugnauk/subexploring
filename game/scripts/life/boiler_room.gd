class_name BoilerRoom
extends PaintedScene
## The Andromeda's boiler room (art/paint/boiler.py): with both valves open the old boiler draws breath once more, and throws the boat upward.

var breath := -1.0

func loosened(k: String) -> void:
	if k == "locker" or work.valve_a < 1.0 or work.valve_b < 1.0: return
	breath = 0.0; tale("steam"); Sfx.play("rumble", .8, 1.4); Game.thump.emit(.5); gift("pressure_gauge", world(Vector2(240, 560)), 6); gift("copper_coil", world(Vector2(560, 470)), 6)
func extra(dt: float, sp: Vector2, _ping: bool, inside: bool) -> void:
	if breath >= 0.0 and breath < 3.5:
		breath += dt; if int(breath * 12) != int((breath - dt) * 12): Game.puff.emit(world(Vector2(rng.randf_range(380, 620), rng.randf_range(430, 560))), rng.randf_range(.5, 1.1))
		var d := paint_px(sp) - Vector2(500, 480); if absf(d.x) < 190 and d.y < 60: shove(Vector2(0, 15.0 * (1.0 - breath / 3.5)))
	if inside and hint == "" and (work.valve_a >= 1.0) != (work.valve_b >= 1.0): hint = "Something in the boiler is stirring. There is another valve"
