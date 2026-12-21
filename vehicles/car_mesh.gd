extends RefCounted
## Original REVVED bodywork. Meshes are authored in code so every part can be swapped.

static func paint_material(color: Color, metallic: float = 0.62, roughness: float = 0.28) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	mat.resource_name = "Car"
	return mat

static func solid(color: Color, metallic: float = 0.15, roughness: float = 0.55) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	return mat

static func glass() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.08, 0.12, 1.0)
	mat.metallic = 0.55
	mat.roughness = 0.12
	return mat

static func lamp(color: Color, energy: float = 2.4) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.2
	return mat

static func mesh_from(tool: SurfaceTool, material: Material) -> ArrayMesh:
	tool.generate_normals()
	tool.index()
	var mesh := tool.commit()
	if mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, material)
	return mesh

static func box(size: Vector3, material: Material) -> ArrayMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	var arrays := mesh.get_mesh_arrays()
	var built := ArrayMesh.new()
	built.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	built.surface_set_material(0, material)
	return built

static func loft(stations: Array, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(stations.size() - 1):
		var a: PackedVector3Array = _ring(stations[i])
		var b: PackedVector3Array = _ring(stations[i + 1])
		for k in range(a.size()):
			var n := (k + 1) % a.size()
			# Godot front faces are clockwise. Reverse the loft so the shell is solid from outside.
			_tri(tool, a[k], b[n], b[k])
			_tri(tool, a[k], a[n], b[n])
	_cap(tool, _ring(stations[0]), false)
	_cap(tool, _ring(stations[stations.size() - 1]), true)
	return mesh_from(tool, material)

static func _ring(station: Dictionary) -> PackedVector3Array:
	var z: float = station.z
	var half: float = station.half
	var y0: float = station.y0
	var y1: float = station.y1
	var roof: float = station.get("roof", half * 0.72)
	var shoulder: float = lerpf(y0, y1, 0.62)
	return PackedVector3Array([
		Vector3(-half, y0, z),
		Vector3(-half, shoulder, z),
		Vector3(-roof, y1, z),
		Vector3(roof, y1, z),
		Vector3(half, shoulder, z),
		Vector3(half, y0, z),
	])

static func _cap(tool: SurfaceTool, ring: PackedVector3Array, front: bool) -> void:
	var center := Vector3.ZERO
	for p in ring:
		center += p
	center /= float(ring.size())
	for k in range(ring.size()):
		var n := (k + 1) % ring.size()
		if front:
			_tri(tool, center, ring[n], ring[k])
		else:
			_tri(tool, center, ring[k], ring[n])

static func _tri(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)

static func wheel(style: int, radius: float, width: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tire := solid(Color(0.03, 0.03, 0.035), 0.05, 0.82)
	var rim_color := Color(0.72, 0.74, 0.76) if style != 2 else Color(0.18, 0.18, 0.2)
	var rim := solid(rim_color, 0.85, 0.22)
	_cylinder(tool, radius, width, 18, tire)
	var dish_scale: float = [0.62, 0.58, 0.7, 0.55, 0.64][clampi(style, 0, 4)]
	var dish: float = radius * dish_scale
	_cylinder(tool, dish, width * 0.42, 16, rim)
	var spokes: int = [5, 10, 6, 8, 4][clampi(style, 0, 4)]
	for i in range(spokes):
		var angle := TAU * float(i) / float(spokes)
		var dir := Vector3(cos(angle), sin(angle), 0.0)
		_spoke(tool, dir, dish * 0.22, dish * 0.92, width * 0.18, rim)
	var mesh := mesh_from(tool, tire)
	# Surface materials cannot differ inside one generated mesh easily, so the
	# rim reads through vertex-independent geometry and a shared darker tire.
	mesh.surface_set_material(0, tire)
	return mesh

static func _cylinder(tool: SurfaceTool, radius: float, width: float, segments: int, _material: Material) -> void:
	var half := width * 0.5
	for i in range(segments):
		var a0 := TAU * float(i) / float(segments)
		var a1 := TAU * float(i + 1) / float(segments)
		var p0 := Vector3(cos(a0) * radius, sin(a0) * radius, -half)
		var p1 := Vector3(cos(a1) * radius, sin(a1) * radius, -half)
		var p2 := Vector3(cos(a1) * radius, sin(a1) * radius, half)
		var p3 := Vector3(cos(a0) * radius, sin(a0) * radius, half)
		_tri(tool, p0, p1, p2)
		_tri(tool, p0, p2, p3)
		_tri(tool, Vector3(0, 0, -half), p1, p0)
		_tri(tool, Vector3(0, 0, half), p3, p2)

static func _spoke(tool: SurfaceTool, dir: Vector3, inner: float, outer: float, half_w: float, _material: Material) -> void:
	var side := Vector3(-dir.y, dir.x, 0.0) * half_w
	var z := 0.02
	var a := dir * inner + side + Vector3(0, 0, z)
	var b := dir * inner - side + Vector3(0, 0, z)
	var c := dir * outer - side + Vector3(0, 0, z)
	var d := dir * outer + side + Vector3(0, 0, z)
	_tri(tool, a, b, c)
	_tri(tool, a, c, d)
	var back := Vector3(0, 0, -0.04)
	_tri(tool, a + back, c + back, b + back)
	_tri(tool, a + back, d + back, c + back)
