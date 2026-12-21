extends RefCounted
## Four original REVVED cars. Every car is available without external packs.

const CARS: Array[Dictionary] = [
	{"id": 0, "name": "Vesper", "role": "Compact hatch", "length": 3.72, "width": 1.72, "height": 1.28, "wheelbase": 2.38, "track": 1.5, "radius": 0.31, "nose": 0.42, "cabin": 0.18, "roof": 1.18, "speed": 0.96, "accel": 1.06, "grip": 1.02},
	{"id": 1, "name": "Kestrel", "role": "Street coupe", "length": 4.18, "width": 1.82, "height": 1.18, "wheelbase": 2.62, "track": 1.58, "radius": 0.33, "nose": 0.34, "cabin": 0.02, "roof": 1.08, "speed": 1.0, "accel": 1.0, "grip": 1.0},
	{"id": 2, "name": "Marlow", "role": "Night sedan", "length": 4.46, "width": 1.84, "height": 1.32, "wheelbase": 2.78, "track": 1.58, "radius": 0.33, "nose": 0.4, "cabin": 0.08, "roof": 1.22, "speed": 0.98, "accel": 0.96, "grip": 1.06},
	{"id": 3, "name": "Brava", "role": "Widebody", "length": 4.28, "width": 1.96, "height": 1.22, "wheelbase": 2.66, "track": 1.7, "radius": 0.34, "nose": 0.36, "cabin": 0.0, "roof": 1.12, "speed": 1.05, "accel": 0.94, "grip": 0.97},
]

const HOODS: Array[String] = ["Stock hood", "Vented hood", "Cowl hood"]
const BUMPERS: Array[String] = ["Street", "Aero", "Splitter"]
const SKIRTS: Array[String] = ["Street", "Aero", "Widebody"]
const WHEELS: Array[String] = ["Five spoke", "Mesh", "Deep dish", "Turbine", "Classic"]
const SPOILERS: Array[String] = ["None", "Lip", "Wing"]
const PAINT_NAMES: Array[String] = ["Electric blue", "Racing red", "Midnight black", "Pearl white", "Sunburst yellow", "Violet"]
const PAINT_COLORS: Array[Color] = [Color(0.02, 0.12, 0.58), Color(0.68, 0.04, 0.05), Color(0.02, 0.022, 0.028), Color(0.82, 0.84, 0.86), Color(0.9, 0.52, 0.04), Color(0.28, 0.05, 0.62)]

static func count() -> int:
	return CARS.size()

static func spec(id: int) -> Dictionary:
	return CARS[clampi(id, 0, CARS.size() - 1)]

static func title(id: int) -> String:
	var car := spec(id)
	return "%s  /  %s" % [car.name, car.role]

static func available(id: int) -> bool:
	return id >= 0 and id < CARS.size()

static func customization(_id: int) -> bool:
	return true

static func paint_customization(_id: int) -> bool:
	return true

static func path_for(_id: int) -> String:
	return "res://vehicles/revved_visual.tscn"
