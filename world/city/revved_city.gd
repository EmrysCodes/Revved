extends Node3D
## A Hartford-inspired night city built from a clean street grid.
## Roads, sidewalks, buildings and props are placed from the same measurements so they do not overlap.

const ROAD := 16.0
const WALK := 3.4
const BLOCK := 96.0
const CURB := 0.14
const PAINT_Y := 0.03

var car: CharacterBody3D
var map_roads: Array[PackedVector3Array] = []
var highway_roads: Array[PackedVector3Array] = []
var ramp_roads: Array[PackedVector3Array] = []
var driven := 0.0
var readout: Label
var spawn := Vector3(-96.0, 0.2, 318.0)

var _road_mat: StandardMaterial3D
var _walk_mat: StandardMaterial3D
var _line_mat: StandardMaterial3D
var _block_mats: Array[StandardMaterial3D] = []

func _ready() -> void:
	name = "RevvedCity"
	_make_materials()
	_build_ground()
	_build_river()
	_build_streets()
	_build_blocks()
	_build_props()
	_spawn_car()
	_build_hud()
	_build_night()
	call_deferred("_add_race")
	call_deferred("_add_traffic")

func _physics_process(delta: float) -> void:
	if not is_instance_valid(car):
		return
	driven += Vector2(car.velocity.x, car.velocity.z).length() * delta
	if car.position.y < -2.0 or absf(car.position.x) > 1280.0 or absf(car.position.z) > 620.0:
		car.call("_reset_car")
	_update_readout()

func _make_materials() -> void:
	_road_mat = _mat(Color("1b1e22"), 0.92)
	_walk_mat = _mat(Color("8d8a82"), 0.88)
	_line_mat = _mat(Color("d8c27a"), 0.55)
	_line_mat.emission_enabled = true
	_line_mat.emission = Color("6a5a28")
	_line_mat.emission_energy_multiplier = 0.15
	for color in [Color("6d5a52"), Color("4e5d6a"), Color("7a6a58"), Color("3f4c58"), Color("8a7564")]:
		_block_mats.append(_mat(color, 0.78))

func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat

func _downtown_x() -> Array[float]:
	var values: Array[float] = []
	var x := -480.0
	while x <= 288.0:
		values.append(x)
		x += BLOCK
	return values

func _east_x() -> Array[float]:
	var values: Array[float] = []
	var x := 560.0
	while x <= 1040.0:
		values.append(x)
		x += BLOCK
	return values

func _zs() -> Array[float]:
	var values: Array[float] = []
	var z := -384.0
	while z <= 384.0:
		values.append(z)
		z += BLOCK
	return values

func _build_ground() -> void:
	_box("Ground", Vector3(0, -0.6, 0), Vector3(2800, 1.0, 1400), _mat(Color("243028"), 1.0), true)

func _build_river() -> void:
	var water := _mat(Color("16384c"), 0.12)
	water.metallic = 0.35
	_box("River", Vector3(424, -1.4, 0), Vector3(78, 1.2, 1100), water, false)
	_box("WestBank", Vector3(372, -0.2, 0), Vector3(28, 0.8, 1100), _mat(Color("3d4a3a"), 1.0), true)
	_box("EastBank", Vector3(476, -0.2, 0), Vector3(28, 0.8, 1100), _mat(Color("3d4a3a"), 1.0), true)

func _build_streets() -> void:
	var roads := Node3D.new()
	roads.name = "Roads"
	add_child(roads)
	for x in _downtown_x():
		_avenue(roads, Vector3(x, 0, -384), Vector3(x, 0, 384), "Downtown")
	for z in _zs():
		_avenue(roads, Vector3(-480, 0, z), Vector3(288, 0, z), "Downtown")
	for x in _east_x():
		_avenue(roads, Vector3(x, 0, -288), Vector3(x, 0, 288), "Eastside")
	for z in [-288.0, -192.0, -96.0, 0.0, 96.0, 192.0, 288.0]:
		_avenue(roads, Vector3(560, 0, z), Vector3(1040, 0, z), "Eastside")
	_avenue(roads, Vector3(288, 0, 0), Vector3(560, 0, 0), "Bridge", 18.0)
	_bridge_rails()

func _avenue(parent: Node3D, a: Vector3, b: Vector3, district: String, width: float = ROAD) -> void:
	var line := PackedVector3Array([a + Vector3(0, PAINT_Y, 0), b + Vector3(0, PAINT_Y, 0)])
	map_roads.append(line)
	var delta := b - a
	var length := delta.length()
	var dir := delta / length
	var right := Vector3(-dir.z, 0, dir.x)
	var center := (a + b) * 0.5
	var yaw := atan2(dir.x, dir.z)
	_slab(parent, center + Vector3(0, PAINT_Y, 0), Vector3(width, 0.08, length), yaw, _road_mat, true)
	var cursor := 18.0
	while cursor < length - 18.0:
		var span := minf(BLOCK - 36.0, length - 18.0 - cursor)
		if span > 8.0:
			var mid := a + dir * (cursor + span * 0.5)
			_slab(parent, mid + right * (width * 0.5 + WALK * 0.5) + Vector3(0, CURB, 0), Vector3(WALK, 0.12, span), yaw, _walk_mat, true)
			_slab(parent, mid - right * (width * 0.5 + WALK * 0.5) + Vector3(0, CURB, 0), Vector3(WALK, 0.12, span), yaw, _walk_mat, true)
		cursor += BLOCK
	_slab(parent, center + Vector3(0, 0.08, 0), Vector3(0.18, 0.02, length * 0.92), yaw, _line_mat, false)
	parent.set_meta(district, true)

func _bridge_rails() -> void:
	var rail := _mat(Color("c5c0b4"), 0.4)
	_box("BridgeRailL", Vector3(424, 0.7, -9.4), Vector3(250, 1.1, 0.28), rail, true)
	_box("BridgeRailR", Vector3(424, 0.7, 9.4), Vector3(250, 1.1, 0.28), rail, true)

func _build_blocks() -> void:
	var buildings := Node3D.new()
	buildings.name = "Buildings"
	add_child(buildings)
	_fill_blocks(buildings, _downtown_x(), _zs(), 0)
	_fill_blocks(buildings, _east_x(), [-288.0, -192.0, -96.0, 0.0, 96.0, 192.0, 288.0], 2)

func _fill_blocks(parent: Node3D, xs: Array, zs: Array, tint: int) -> void:
	var inset := ROAD * 0.5 + WALK + 4.0
	for ix in range(xs.size() - 1):
		for iz in range(zs.size() - 1):
			var x0: float = xs[ix]
			var x1: float = xs[ix + 1]
			var z0: float = zs[iz]
			var z1: float = zs[iz + 1]
			var width := (x1 - x0) - inset * 2.0
			var depth := (z1 - z0) - inset * 2.0
			if width < 12.0 or depth < 12.0:
				continue
			var height := 14.0 + float((ix * 3 + iz * 5 + tint) % 7) * 4.0
			if absf((x0 + x1) * 0.5) < 40.0 and absf((z0 + z1) * 0.5) < 40.0:
				height += 16.0
			var center := Vector3((x0 + x1) * 0.5, height * 0.5, (z0 + z1) * 0.5)
			var mat: StandardMaterial3D = _block_mats[(ix + iz + tint) % _block_mats.size()]
			_box("Block", center, Vector3(width, height, depth), mat, true, parent)
			_windows(parent, center, Vector3(width, height, depth))

func _windows(parent: Node3D, center: Vector3, size: Vector3) -> void:
	var glass := _mat(Color("d7c48a"), 0.35)
	glass.emission_enabled = true
	glass.emission = Color("c8a45a")
	glass.emission_energy_multiplier = 0.55
	var rows := int(size.y / 4.0)
	for row in range(1, rows):
		var y := -size.y * 0.5 + float(row) * 4.0
		_box("Window", center + Vector3(0, y, size.z * 0.5 + 0.04), Vector3(size.x * 0.72, 1.1, 0.06), glass, false, parent)
		_box("Window", center + Vector3(0, y, -size.z * 0.5 - 0.04), Vector3(size.x * 0.72, 1.1, 0.06), glass, false, parent)

func _build_props() -> void:
	var props := Node3D.new()
	props.name = "Props"
	add_child(props)
	var pole := _mat(Color("2c3338"), 0.5)
	var lamp := _mat(Color("ffe2a8"), 0.3)
	lamp.emission_enabled = true
	lamp.emission = Color("ffd089")
	lamp.emission_energy_multiplier = 2.2
	for x in _downtown_x():
		var z := -360.0
		while z <= 360.0:
			if not _near_crossing(z):
				_lamp(props, Vector3(x + ROAD * 0.5 + WALK * 0.55, 0, z), pole, lamp)
			z += 32.0
	for x in _east_x():
		var z := -264.0
		while z <= 264.0:
			if not _near_crossing(z):
				_lamp(props, Vector3(x - ROAD * 0.5 - WALK * 0.55, 0, z), pole, lamp)
			z += 32.0

func _near_crossing(z: float) -> bool:
	for cross in _zs():
		if absf(z - cross) < 14.0:
			return true
	return false

func _lamp(parent: Node3D, at: Vector3, pole: Material, lamp: Material) -> void:
	_box("LampPole", at + Vector3(0, 3.2, 0), Vector3(0.16, 6.4, 0.16), pole, false, parent)
	_box("LampHead", at + Vector3(0, 6.3, 0), Vector3(0.7, 0.16, 0.35), lamp, false, parent)

func _spawn_car() -> void:
	var spawn_node := Node3D.new()
	spawn_node.name = "VehicleSpawn"
	add_child(spawn_node)
	car = load("res://vehicles/arcade_car.tscn").instantiate()
	car.name = "PlayerCar"
	car.position = spawn
	car.rotation.y = 0.0
	spawn_node.add_child(car)
	car.align_to_slopes = false

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "CityHUD"
	add_child(layer)
	var screen := Control.new()
	screen.name = "Screen"
	layer.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	readout = Label.new()
	readout.name = "Readout"
	screen.add_child(readout)
	readout.position = Vector2(24, 20)
	readout.add_theme_font_size_override("font_size", 18)
	readout.add_theme_color_override("font_color", Color("f2cc8a"))
	_update_readout()

func _update_readout() -> void:
	if readout == null or car == null:
		return
	var district := "DOWNTOWN HARTFORD"
	if car.position.x > 520.0:
		district = "EASTSIDE / FOUNDERS"
	elif car.position.x > 300.0:
		district = "RIVER BRIDGE"
	readout.text = "%s\nDriven  %s\nR recover   Esc pause" % [district, GameSettings.format_distance(driven)]

func _build_night() -> void:
	var env := WorldEnvironment.new()
	env.name = "WorldEnvironment"
	add_child(env)
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	add_child(moon)
	var night := Node3D.new()
	night.set_script(load("res://world/night_lighting.gd"))
	add_child(night)
	car.get_node("CameraArm/FollowCamera").far = 1800.0

func _add_race() -> void:
	for i in range(4):
		await get_tree().physics_frame
	if get_node_or_null("CityRace") != null:
		return
	add_child(load("res://racing/capital_run.tscn").instantiate())
	if StreetProfile.launch_mode in ["single", "career", "series"]:
		get_node("CityRace").start_race()
	elif StreetProfile.launch_mode == "garage":
		car.get_node("PauseMenu").open_menu()
		car.get_node("PauseMenu").call("_open_garage")

func _add_traffic() -> void:
	if get_meta("disable_population", false):
		return
	await get_tree().physics_frame
	var traffic := Node3D.new()
	traffic.name = "CityTraffic"
	traffic.set_script(load("res://world/city/city_traffic_loop.gd"))
	add_child(traffic)

func _box(node_name: String, center: Vector3, size: Vector3, mat: Material, solid: bool, parent: Node = null) -> void:
	var host := parent if parent else self
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = center
	host.add_child(mesh)
	if solid:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		body.add_child(shape)
		body.position = center
		host.add_child(body)

func _slab(parent: Node3D, center: Vector3, size: Vector3, yaw: float, mat: Material, solid: bool) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = center
	mesh.rotation.y = yaw
	parent.add_child(mesh)
	if solid:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		body.add_child(shape)
		body.position = center
		body.rotation.y = yaw
		parent.add_child(body)
