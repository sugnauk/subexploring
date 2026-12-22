extends Node
## Read-only game definitions (res://data/*.json) and unit conversions.

var species := {}; var subs := {}; var upgrades := {}; var contracts := {}; var items := {}; var aquarium := {}

func _ready() -> void:
	species = _load("species"); subs = _load("submarines"); upgrades = _load("upgrades"); contracts = _load("contracts"); items = _load("items"); aquarium = _load("aquarium")

func _load(n: String) -> Dictionary:
	var p := "res://data/%s.json" % n
	return JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else {}

## World metres -> fictional gauge depth. Shallow water is 2:1; deeper regions compress further
## so descending stays brisk while the gauge reads true to the region (see ARCHITECTURE.md).
const DEPTH := [[0, 0], [-40, 80], [-130, 300], [-220, 700], [-350, 2340], [-470, 11000], [-481, 11620], [-504, 12700]]
func depth_of(y: float) -> float:
	for i in DEPTH.size() - 1:
		if y >= DEPTH[i + 1][0]: return maxf(0, remap(y, DEPTH[i][0], DEPTH[i + 1][0], DEPTH[i][1], DEPTH[i + 1][1]))
	return DEPTH[-1][1]
