extends Node3D
## Builds an original modular car and keeps the wheels steering and rolling.

const CATALOG := preload("res://vehicles/vehicle_catalog.gd")
const MESH := preload("res://vehicles/car_mesh.gd")
const VINYL_SHADER: Shader = preload("res://vehicles/car_vinyl.gdshader")
const VINYL_COLORS: Array[Color] = [Color(0.95, 0.95, 0.95), Color(0.008, 0.008, 0.01), Color(1.0, 0.65, 0.015)]

@export var vehicle_override: int = -1
@export var wheel_radius: float = 0.32
@export var maximum_steer_degrees: float = 30.0

var _roll_angle := 0.0
var _built_key := ""
var _wheels: Array[Node3D] = []
var _spec: Dictionary = {}

func _ready() -> void:
	_ensure_wheels()
	if GameSettings.car_style_changed.is_connected(apply_saved_style) == false:
		GameSettings.car_style_changed.connect(apply_saved_style)
	apply_saved_style()

func apply_saved_style() -> void:
	var id := vehicle_override if vehicle_override >= 0 else GameSettings.vehicle_id
	if not CATALOG.available(id):
		id = 0
	_spec = CATALOG.spec(id)
	wheel_radius = float(_spec.radius)
	var key := "%d:%d:%d:%d:%d:%d:%d:%d:%d:%d" % [id, GameSettings.car_hood, GameSettings.front_bumper, GameSettings.rear_bumper, GameSettings.side_skirts, GameSettings.car_wheels, GameSettings.car_spoiler, GameSettings.spoiler_finish, GameSettings.car_paint, GameSettings.car_vinyl]
	if key == _built_key:
		_paint_body()
		return
	_built_key = key
	_rebuild()

func apply_rival_color(color: Color) -> void:
	for mesh in find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		for surface in range(mesh.mesh.get_surface_count()):
			var source: Material = mesh.get_surface_override_material(surface)
			if source == null:
				source = mesh.mesh.surface_get_material(surface)
			if source is StandardMaterial3D and source.resource_name == "Car":
				var painted: StandardMaterial3D = source.duplicate()
				painted.albedo_color = color
				mesh.set_surface_override_material(surface, painted)

func update_wheels(steering: float, forward_speed: float, delta: float) -> void:
	var angle := -clampf(steering, -1.0, 1.0) * deg_to_rad(maximum_steer_degrees)
	$FrontLeft.rotation.y = angle
	$FrontRight.rotation.y = angle
	_roll_angle = wrapf(_roll_angle - forward_speed * delta / maxf(wheel_radius, 0.05), -PI, PI)
	for wheel in _wheels:
		wheel.rotation.x = _roll_angle

func reset_wheels() -> void:
	_roll_angle = 0.0
	$FrontLeft.rotation = Vector3.ZERO
	$FrontRight.rotation = Vector3.ZERO
	for wheel in _wheels:
		wheel.rotation = Vector3.ZERO

func _ensure_wheels() -> void:
	for side in ["FrontLeft", "FrontRight", "RearLeft", "RearRight"]:
		if get_node_or_null(side) == null:
			var pivot := Node3D.new()
			pivot.name = side
			add_child(pivot)
			var spin := Node3D.new()
			spin.name = "Spin"
			pivot.add_child(spin)
	_wheels = [$FrontLeft/Spin, $FrontRight/Spin, $RearLeft/Spin, $RearRight/Spin]

func _rebuild() -> void:
	for child in get_children():
		if str(child.name) in ["FrontLeft", "FrontRight", "RearLeft", "RearRight"]:
			continue
		remove_child(child)
		child.queue_free()
	var body := Node3D.new()
	body.name = "Body"
	add_child(body)
	var paint := MESH.paint_material(CATALOG.PAINT_COLORS[clampi(GameSettings.car_paint, 0, 5)])
	var trim := MESH.solid(Color(0.04, 0.045, 0.05), 0.3, 0.4)
	body.add_child(_part("Core", MESH.loft(_body_stations(), paint), paint))
	body.add_child(_part("Cabin", MESH.loft(_cabin_stations(), MESH.glass()), MESH.glass()))
	body.add_child(_part("Hood", _hood_mesh(paint), paint))
	body.add_child(_part("FrontBumper", _bumper_mesh(true, trim), trim))
	body.add_child(_part("RearBumper", _bumper_mesh(false, trim), trim))
	body.add_child(_part("SideSkirts", _skirt_mesh(paint), paint))
	body.add_child(_part("Grille", MESH.box(Vector3(float(_spec.width) * 0.42, 0.16, 0.06), trim), trim))
	$Body/Grille.position = Vector3(0.0, 0.42, -float(_spec.length) * 0.5 + 0.02)
	_add_lamps(body)
	if GameSettings.car_spoiler > 0:
		var spoiler := Node3D.new()
		spoiler.name = "Spoiler"
		add_child(spoiler)
		var finish := paint if GameSettings.spoiler_finish == 0 else MESH.solid(Color(0.03, 0.03, 0.035), 0.2, 0.5)
		spoiler.add_child(_part("Wing", _spoiler_mesh(finish), finish))
	_place_wheels()
	_paint_body()
	reset_physics_interpolation()

func _part(part_name: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part_name
	node.mesh = mesh
	if mesh.get_surface_count() > 0 and mesh.surface_get_material(0) == null:
		node.material_override = material
	return node

func _body_stations() -> Array:
	var length := float(_spec.length)
	var half := float(_spec.width) * 0.5
	var nose := float(_spec.nose)
	var stations: Array = []
	var zs := [-0.5, -0.47, -0.38, -0.24, -0.08, 0.1, 0.26, 0.4, 0.5]
	for t in zs:
		var z: float = float(t) * length
		var taper := 1.0
		if t < -0.42:
			taper = 0.72
		elif t < -0.3:
			taper = 0.9
		elif t > 0.42:
			taper = 0.8
		var y1 := nose + 0.18
		if t > -0.18 and t < 0.3:
			y1 = float(_spec.roof) - 0.28
		stations.append({"z": z, "half": half * taper, "y0": 0.2, "y1": y1, "roof": half * taper * 0.7})
	return stations

func _cabin_stations() -> Array:
	var length := float(_spec.length)
	var half := float(_spec.width) * 0.42
	var start := float(_spec.cabin) - 0.15
	var stations: Array = []
	for t in [start, start + 0.1, 0.18, 0.3]:
		var roof := float(_spec.roof) - (0.16 if t == start else (0.1 if t == 0.3 else 0.0))
		stations.append({"z": float(t) * length * 0.46, "half": half, "y0": float(_spec.nose) + 0.16, "y1": roof, "roof": half * 0.78})
	return stations

func _hood_mesh(paint: Material) -> ArrayMesh:
	var style := clampi(GameSettings.car_hood, 0, 2)
	var length := float(_spec.length)
	var width := float(_spec.width) * 0.62
	var height := 0.05 + style * 0.025
	return MESH.loft([
		{"z": -length * 0.16, "half": width * 0.46, "y0": 0.0, "y1": height, "roof": width * 0.4},
		{"z": length * 0.14, "half": width * 0.5, "y0": 0.0, "y1": height + 0.03, "roof": width * 0.42},
	], paint)

func _bumper_mesh(front: bool, paint: Material) -> ArrayMesh:
	var style := GameSettings.front_bumper if front else GameSettings.rear_bumper
	var width := float(_spec.width) * (0.92 + style * 0.04)
	var depth := 0.16 + style * 0.05
	var height := 0.22 + style * 0.03
	return MESH.box(Vector3(width, height, depth), paint)

func _skirt_mesh(paint: Material) -> ArrayMesh:
	var style := clampi(GameSettings.side_skirts, 0, 2)
	return MESH.box(Vector3(float(_spec.width) + 0.04 + style * 0.06, 0.1 + style * 0.03, float(_spec.wheelbase) * 0.72), paint)

func _spoiler_mesh(material: Material) -> ArrayMesh:
	if GameSettings.car_spoiler == 1:
		return MESH.box(Vector3(float(_spec.width) * 0.72, 0.04, 0.16), material)
	return MESH.box(Vector3(float(_spec.width) * 0.78, 0.05, 0.28), material)

func _add_lamps(body: Node3D) -> void:
	var length := float(_spec.length)
	var half := float(_spec.width) * 0.32
	for side in [-1.0, 1.0]:
		var head := _part("Headlamp", MESH.box(Vector3(0.28, 0.1, 0.06), MESH.lamp(Color(0.85, 0.92, 1.0), 3.2)), MESH.lamp(Color(0.85, 0.92, 1.0)))
		head.position = Vector3(side * half, 0.48, -length * 0.5 + 0.04)
		body.add_child(head)
		var tail := _part("TailLamp", MESH.box(Vector3(0.26, 0.08, 0.05), MESH.lamp(Color(0.9, 0.08, 0.06), 2.6)), MESH.lamp(Color(0.9, 0.08, 0.06)))
		tail.position = Vector3(side * half, 0.5, length * 0.5 - 0.03)
		body.add_child(tail)

func _place_wheels() -> void:
	var track := float(_spec.width) * 0.5 - 0.02
	var axle := float(_spec.wheelbase) * 0.5
	var radius := float(_spec.radius)
	$FrontLeft.position = Vector3(-track, radius, -axle)
	$FrontRight.position = Vector3(track, radius, -axle)
	$RearLeft.position = Vector3(-track, radius, axle)
	$RearRight.position = Vector3(track, radius, axle)
	var wheel_mesh := MESH.wheel(GameSettings.car_wheels, radius, 0.22)
	for spin in _wheels:
		for old in spin.get_children():
			spin.remove_child(old)
			old.queue_free()
		var model := MeshInstance3D.new()
		model.name = "Model"
		model.mesh = wheel_mesh
		# Wheel mesh axle is local Z. Yaw 90 degrees puts the axle on X, across the car.
		model.rotation.y = PI * 0.5
		spin.add_child(model)
		var rim := MeshInstance3D.new()
		rim.name = "Rim"
		rim.mesh = MESH.box(Vector3(radius * 1.15, radius * 1.15, 0.05), MESH.solid(Color(0.75, 0.77, 0.8), 0.9, 0.2))
		rim.rotation.y = PI * 0.5
		spin.add_child(rim)
	_hood_and_bumper_offsets()

func _hood_and_bumper_offsets() -> void:
	var length := float(_spec.length)
	$Body/Hood.position = Vector3(0.0, float(_spec.nose) + 0.22 + GameSettings.car_hood * 0.015, -length * 0.3)
	$Body/FrontBumper.position = Vector3(0.0, 0.32, -length * 0.5 + 0.04)
	$Body/RearBumper.position = Vector3(0.0, 0.34, length * 0.5 - 0.04)
	$Body/SideSkirts.position = Vector3(0.0, 0.24, 0.0)
	if has_node("Spoiler"):
		$Spoiler.position = Vector3(0.0, float(_spec.roof) - 0.02, length * 0.42)

func _paint_body() -> void:
	var color: Color = CATALOG.PAINT_COLORS[clampi(GameSettings.car_paint, 0, 5)]
	for mesh in find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		for surface in range(mesh.mesh.get_surface_count()):
			var source: Material = mesh.mesh.surface_get_material(surface)
			if source is StandardMaterial3D and source.resource_name == "Car":
				if GameSettings.car_vinyl != 0 and vehicle_override < 0:
					var vinyl := ShaderMaterial.new()
					vinyl.shader = VINYL_SHADER
					vinyl.set_shader_parameter("base_color", color)
					vinyl.set_shader_parameter("vinyl_color", VINYL_COLORS[clampi(GameSettings.car_vinyl_color, 0, 2)])
					vinyl.set_shader_parameter("vinyl_style", GameSettings.car_vinyl)
					vinyl.set_shader_parameter("base_metallic", source.metallic)
					vinyl.set_shader_parameter("base_roughness", source.roughness)
					vinyl.set_shader_parameter("mesh_to_car", global_transform.affine_inverse() * mesh.global_transform)
					mesh.set_surface_override_material(surface, vinyl)
				else:
					var painted: StandardMaterial3D = source.duplicate()
					painted.albedo_color = color
					mesh.set_surface_override_material(surface, painted)
