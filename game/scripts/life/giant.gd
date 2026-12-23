class_name Giant
extends Creature
## Shared body for the four colossi: parts, spine limbs, jointed limbs, temper and the hooks other systems ask about.
## A giant is never on a leash: each has a place, a mood, and things it will only do for a careful visitor.

const N := 24
var parts := {}
var limbs: Array = []         # {P, mat, mesh, dt}
var veil := 0.0               # 1 lost in the dark
var temper := 0.0             # 0 content .. 1 has had enough
var trust := 0.0
var flush := 0.0
var cool := 0.0
var act_t := 0.0
var stage := Rect2()          # water in which it takes notice
var frame := Vector2.ZERO     # what the camera should include, relative to pos
var view_size := 30.0
var pin := .62               # how firmly the camera keeps to that framing
var hint := ""
var _given := 0

func setup(e: Ecosystem, sid: String, at: Vector2, sd: int) -> void:
	eco = e; id = sid; def = Data.species[sid]; home = at; rng.seed = sd; size_k = 1.0; variant = 0; pos = Vector3(at.x, at.y, -8.0); mat = skin({})
	if model() != "":
		var s: Node3D = (load("res://models/%s.glb" % model()) as PackedScene).instantiate()
		for c in s.find_children("*", "MeshInstance3D", true, false): parts[String(c.name)] = c.mesh
		s.free()
	build(); step_body(0.0)

func model() -> String: return id
func build() -> void: pass
func mind(_dt: float, _sp: Vector2, _ping: bool) -> void: pass
func step_body(_dt: float) -> void: pass
func names() -> Dictionary: return {}
func label() -> String: return names().get(state, "resting")
func near() -> bool: return veil < .6
func heard() -> bool: return near()

func skin(params: Dictionary) -> ShaderMaterial:
	var none := PackedVector4Array(); none.resize(16); var m := Submarine.rig_mat({"rings": none}); for k in params: m.set_shader_parameter(k, params[k])
	return m
func part(m: Mesh, mt: Material, to: Node3D) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mt; i.custom_aabb = AABB(Vector3(-4000, -4000, -200), Vector3(8000, 8000, 400)); to.add_child(i); return i

func step(dt: float) -> void:
	t += dt; cool = maxf(cool - dt, 0); act_t += dt; var ping: bool = eco.pinged; var sub := eco.sub; hint = ""
	mind(dt, sub.planar(), ping and not sub.docked); step_body(dt)

func tale(k: String) -> void: Game.tale(id, k)
func calm_near(sp: Vector2, r: float) -> bool: return sp.distance_to(plan()) < r and eco.sub.noise < .36
func lit(p: Vector2) -> bool:          # is the headlamp on it?
	var s := eco.sub; var d := p - s.planar(); return s.lights and s.battery > 0 and d.x * s.face_dir > 0 and d.length() < 22.0 and absf(d.y) < 2.0 + absf(d.x) * .34
func shove(v: Vector2) -> void: eco.sub.apply_central_force(Vector3(v.x, v.y, 0) * eco.sub.mass)
func gift(item: String, at: Vector2, most := 1) -> void:
	if _given >= most: return
	_given += 1; eco.shed.emit(item, "%s_%d_%d" % [id, Game.p.days, _given], at)

## Soft body: keeps the hull out of a circle.
func solid(c: Vector2, r: float, k := 9.0) -> bool:
	var d := eco.sub.planar() - c; var gap: float = d.length() - r - float(eco.sub.rig.radius)
	if gap > 0 or eco.sub.docked: return false
	shove(d.normalized() * k * clampf(.35 - gap, .2, 2.0)); return true

## Something a pilot can hold on to and pull.
func can_tug(_sp: Vector2) -> bool: return false
func tug_text() -> String: return ""
func tug(_dt: float) -> void: pass

# ------------------------------------------------------------ at the end of a trench dive (play/trench.gd)
var tr: Trench
func challenge(t_: Trench) -> void: tr = t_
func recall() -> void: tr = null
func soft() -> float: return 1.0
func body_at(_p: Vector2, _r: float) -> String: return ""          # "body" can be hurt, anything else turns blows aside
func wound(_d: float) -> void: pass
func strike(d: float, _at: Vector2, _heavy: bool) -> float: wound(d); return d * soft()
func dodged() -> void: pass                                       # the boat slipped a blow
func hooks() -> Array: return []                                  # what the winch can take hold of: {at, kind}
func hooked(_kind: String) -> Dictionary: return {}               # the boat has come up the line: struck, or the next hold
func signs(_h: Hud, _s: Callable, _m: float) -> void: pass
## The bar across the top.
static func plate(h: Hud, name_: String, note: String, k: float, soft_: bool) -> void:
	var w := 720.0; var x := (h.size.x - w) * .5; h.plate(Rect2(x, 24, w, 62)); h.txt(Vector2(x + 20, 50), name_ + ("   " + note if note != "" else ""), 22, Style.AMBER if soft_ else Style.TEXT); h.draw_rect(Rect2(x + 20, 60, w - 40, 14), Color(.03, .12, .20)); h.draw_rect(Rect2(x + 20, 60, (w - 40) * k, 14), Style.AMBER if soft_ else Style.RED)
	for i in [1, 2]: h.draw_rect(Rect2(x + 20 + (w - 40) * i / 3.0 - 2, 58, 4, 18), Color(.03, .10, .22))

# ------------------------------------------------------------ boneless limbs
func limb(m: Mesh, mt: ShaderMaterial) -> Dictionary:
	var mi := part(m, mt, self); mi.top_level = true; mi.global_transform = Transform3D.IDENTITY; var P := PackedVector3Array(); P.resize(N); var V := PackedVector3Array(); V.resize(N); var a := {"P": P, "V": V, "mat": mt, "mesh": mi, "new": true}; limbs.append(a); return a

## Lays a limb along control points (Catmull-Rom), each part on its own spring: the root leads, the tip follows late, runs past and comes back.
func lay(a: Dictionary, K: PackedVector3Array, dt: float, quick := 1.0) -> void:
	var P: PackedVector3Array = a.P; var V: PackedVector3Array = a.V; var last := K.size() - 1; var S := PackedVector4Array(); S.resize(N)
	for j in N:
		var u := float(j) / (N - 1) * last; var i := mini(int(u), last - 1); var f := u - i; var p1 := K[i]; var p2 := K[i + 1]; var p0 := K[i - 1] if i > 0 else p1 * 2.0 - p2; var p3 := K[i + 2] if i < last - 1 else p2 * 2.0 - p1
		var q := p1.cubic_interpolate(p2, p0, p3, f); 
		if a.new or dt <= 0.0: P[j] = q; V[j] = Vector3.ZERO
		else: var c := Soft.coil(quick * lerpf(6.0, 2.1, float(j) / (N - 1)), lerpf(.95, .72, float(j) / (N - 1)), dt); var d := P[j] - q; var v := V[j]; P[j] = q + d * c.x + v * c.y; V[j] = d * c.z + v * c.w
		S[j] = Vector4(P[j].x, P[j].y, P[j].z, 0)
	a.P = P; a.V = V; if a.new: Soft.live.erase(a.mat)
	a.new = false; Soft.put(a.mat, "spine", S)
func nearest(a: Dictionary, sp: Vector2, depth := 2.6) -> Array:      # [distance, index] among the parts in the plane of play
	var best := 1e9; var k := -1; var P: PackedVector3Array = a.P
	for j in N: if absf(P[j].z) < depth: var d := Vector2(P[j].x, P[j].y).distance_to(sp); if d < best: best = d; k = j
	return [best, k]

# ------------------------------------------------------------ jointed limbs
## Places a bone modelled along +X between two points. Bones reaching left are mirrored so their backs stay up.
func bone(m: Node3D, a: Vector3, b: Vector3, length: float, girth: float, up := 1.0) -> void:
	var d := b - a; var x := d.normalized(); var z := (Vector3.BACK - x * x.z).normalized(); var y := z.cross(x); if y.y * up < 0: y = -y
	m.transform = Transform3D(Basis(x * d.length() / length, y * girth, z * girth), a)
static func knee(a: Vector3, b: Vector3, l1: float, l2: float, bend: Vector3) -> Vector3:
	var d := b - a; var L := clampf(d.length(), absf(l1 - l2) + .01, l1 + l2 - .01); var x := d.normalized(); var h := (l1 * l1 - l2 * l2 + L * L) / (2 * L); var n := (bend - x * bend.dot(x)).normalized(); return a + x * h + n * sqrt(maxf(l1 * l1 - h * h, 0))
