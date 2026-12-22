class_name Chart
extends Node
## Persistent explored mask at 2 m per cell, revealed by presence and by sonar.

const CELL := 2.0
var bounds: Rect2
var w := 0
var h := 0
var mask := PackedByteArray()
var img: Image
var tex: ImageTexture
var fresh := PackedInt32Array()      # cells seen since the sheet was last inked
var stream: WorldStream

func setup(s: WorldStream) -> void:
	stream = s; bounds = s.bounds; w = int(bounds.size.x / CELL); h = int(bounds.size.y / CELL); mask.resize(w * h)
	if Game.p.explored != "":
		var d := Marshalls.base64_to_raw(Game.p.explored).decompress_dynamic(-1, FileAccess.COMPRESSION_DEFLATE)
		if d.size() == w * h: mask = d
		elif d.size() == 224 * 76:      # charts from before the sea grew: same corner, smaller sheet
			for y in 76:
				for x in 224: mask[y * w + x] = d[y * 224 + x]
	img = Image.create(w, h, false, Image.FORMAT_RGBA8); tex = ImageTexture.create_from_image(img); fresh.clear()
	for i in mask.size(): if mask[i]: fresh.append(i)

func pack() -> void: Game.p.explored = Marshalls.raw_to_base64(mask.compress(FileAccess.COMPRESSION_DEFLATE))

func _mark(p: Vector2) -> void:
	var x := int((p.x - bounds.position.x) / CELL); var y := int((bounds.end.y - p.y) / CELL)
	if x >= 0 and y >= 0 and x < w and y < h and mask[y * w + x] == 0: mask[y * w + x] = 1; fresh.append(y * w + x)

func see(p: Vector2, r: float) -> void:
	var n := int(r / CELL)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1): if i * i + j * j <= n * n: _mark(p + Vector2(i, j) * CELL)

func reveal(o: Vector2, r: float, rays: Array) -> void:
	for q in rays:
		var d := minf(r, float(q[1]) + 2.0)
		if r < float(q[1]) + 4.0: for k in 3: _mark(o + Vector2.from_angle(q[0] + .02 * k) * maxf(d - k * 1.2, 0))

func texture() -> ImageTexture:
	if fresh.size():
		for i in fresh:
			var x := i % w; var y := i / w; var wp := Vector2(bounds.position.x + (x + .5) * CELL, bounds.end.y - (y + .5) * CELL); var q := stream.clearance(wp); var c: Color
			if wp.y > 0: c = Color(.55, .85, .95, .5)
			elif q < 0: c = Color("2a5568") if q < -1.4 else Color("63c7cf")
			else: c = Color("0d5f86").lerp(Color("051a38"), clampf(-wp.y / 260.0, 0, 1))
			img.set_pixel(x, y, c)
		fresh.clear(); tex.update(img)
	return tex

func percent() -> float:
	var open := 0; var seen := 0
	for y in range(0, h, 2):
		for x in range(0, w, 2):
			var wp := Vector2(bounds.position.x + (x + .5) * CELL, bounds.end.y - (y + .5) * CELL)
			if wp.y < 0 and stream.clearance(wp) > 0: open += 1; seen += mask[y * w + x]
	return 100.0 * seen / maxf(open, 1)
