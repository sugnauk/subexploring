extends Node
## Options and remappable controls, stored in user://settings.cfg.

signal applied
const PATH := "user://settings.cfg"
# action: [label, key or mouse button (negative), joypad button, joypad axis, axis sign]
const ACTIONS := {
	"move_up": ["Ascend", KEY_W, null, JOY_AXIS_LEFT_Y, -1], "move_down": ["Descend", KEY_S, null, JOY_AXIS_LEFT_Y, 1], "move_left": ["Port", KEY_A, null, JOY_AXIS_LEFT_X, -1], "move_right": ["Starboard", KEY_D, null, JOY_AXIS_LEFT_X, 1],
	"boost": ["Boost", KEY_SHIFT, null, JOY_AXIS_TRIGGER_RIGHT, 1], "brake": ["Brake / stabilise", KEY_SPACE, null, JOY_AXIS_TRIGGER_LEFT, 1], "rotate_left": ["Trim nose up / exposure +", KEY_Q, JOY_BUTTON_LEFT_SHOULDER, null, 0], "rotate_right": ["Trim nose down / exposure -", KEY_E, JOY_BUTTON_RIGHT_SHOULDER, null, 0],
	"primary": ["Use tool / take photograph", -MOUSE_BUTTON_LEFT, JOY_BUTTON_A, null, 0], "secondary": ["Release tow / hold focus", -MOUSE_BUTTON_RIGHT, JOY_BUTTON_X, null, 0], "interact": ["Interact", KEY_F, JOY_BUTTON_B, null, 0], "sonar": ["Active sonar", KEY_R, JOY_BUTTON_Y, null, 0],
	"equipment": ["Next tool", KEY_TAB, JOY_BUTTON_DPAD_RIGHT, null, 0], "inventory": ["Cargo hold", KEY_I, null, null, 0],
	"camera": ["Camera", KEY_C, JOY_BUTTON_DPAD_UP, null, 0], "lights": ["Headlights", KEY_L, JOY_BUTTON_DPAD_LEFT, null, 0], "silent": ["Silent running", KEY_X, JOY_BUTTON_DPAD_DOWN, null, 0], "course": ["Next course", KEY_N, null, null, 0], "map": ["Chart", KEY_M, JOY_BUTTON_BACK, null, 0], "journal": ["Research journal", KEY_J, null, null, 0],
	"zoom_in": ["Zoom in", -MOUSE_BUTTON_WHEEL_UP, JOY_BUTTON_RIGHT_STICK, null, 0], "zoom_out": ["Zoom out", -MOUSE_BUTTON_WHEEL_DOWN, JOY_BUTTON_LEFT_STICK, null, 0], "pause": ["Pause", KEY_ESCAPE, JOY_BUTTON_START, null, 0]}
var v := {"master": .9, "music": .6, "sfx": .9, "res": 360, "shake": .6, "fullscreen": false, "shadows": true, "vsync": true, "guide": true}
var keys := {}
var using_pad := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		for k in v: v[k] = c.get_value("options", k, v[k])
		for a in ACTIONS: if c.has_section_key("keys", a): keys[a] = c.get_value("keys", a)
	for a in ACTIONS: _bind(a)
	apply.call_deferred()

func _bind(a: String) -> void:
	if not InputMap.has_action(a): InputMap.add_action(a, .3)
	InputMap.action_erase_events(a); var d: Array = ACTIONS[a]; InputMap.action_add_event(a, _event(int(keys.get(a, d[1]))))
	if d[2] != null: var j := InputEventJoypadButton.new(); j.button_index = d[2]; InputMap.action_add_event(a, j)
	if d[3] != null: var m := InputEventJoypadMotion.new(); m.axis = d[3]; m.axis_value = d[4]; InputMap.action_add_event(a, m)

func _event(code: int) -> InputEvent:
	if code < 0: var m := InputEventMouseButton.new(); m.button_index = -code as MouseButton; return m
	var k := InputEventKey.new(); k.physical_keycode = code as Key; return k

func rebind(a: String, e: InputEvent) -> bool:
	var code := 0
	if e is InputEventKey: code = e.physical_keycode
	elif e is InputEventMouseButton: code = -e.button_index
	if code == 0: return false
	var old := int(keys.get(a, ACTIONS[a][1]))
	for o in ACTIONS: if o != a and int(keys.get(o, ACTIONS[o][1])) == code: keys[o] = old; _bind(o)    # swap, never leave two actions on one key
	keys[a] = code; _bind(a); store(); return true

func key_name(a: String) -> String:
	var code := int(keys.get(a, ACTIONS[a][1]))
	if code < 0: return {1: "LMB", 2: "RMB", 3: "MMB", 4: "Wheel up", 5: "Wheel down"}.get(-code, "Mouse %d" % -code)
	return OS.get_keycode_string(code)

func set_opt(k: String, x) -> void: v[k] = x; apply(); store()
func store() -> void:
	var c := ConfigFile.new()
	for k in v: c.set_value("options", k, v[k])
	for a in keys: c.set_value("keys", a, keys[a])
	c.save(PATH)

func apply() -> void:
	for b in [["Master", "master"], ["Music", "music"], ["Sfx", "sfx"]]:
		var i := AudioServer.get_bus_index(b[0]); if i >= 0: AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v[b[1]], .0001)))
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if v.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if v.fullscreen != (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN): DisplayServer.window_set_mode(want)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v.vsync else DisplayServer.VSYNC_DISABLED)
	applied.emit()

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > .4): using_pad = true
	elif e is InputEventKey or e is InputEventMouse: using_pad = false
