class_name EngineHold
extends PaintedScene
## The Andromeda's hold (art/paint/hold.py): wind the winch and the hook goes down to the safe and brings it up.

const DROP := 84.0          # painting pixels from the hook to the ring on the safe
var hung := 0.0

func loosened(_k: String) -> void: tale("safe"); for i in 2: gift("gold_bars", world(Vector2(800 + i * 60, 400)), 2)
func step_body(dt: float) -> void:
	super(dt); var w: float = work.winch; var y := DROP * smoothstep(0.0, .45, w) - 78.0 * smoothstep(.55, 1.0, w); var up := 78.0 * smoothstep(.55, 1.0, w); hung = move_toward(hung, 1.0 if w > .55 else 0.0, dt)
	var sway := sin(eco.time * .9) * (.012 + .02 * hung); place("hook", (bits.hook.pv as Vector2) + Vector2(0, y), sway); place("chain", (bits.chain.pv as Vector2) + Vector2(0, y - 111.0), 0.0)
	var top: Vector2 = bits.safe.pv; place("safe", top + Vector2((786.0 - top.x) * smoothstep(.55, .75, w) - sin(sway) * 384.0 * hung, -up), sway * hung)
