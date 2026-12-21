extends Node3D
## A few original cars looping the downtown and eastside grids.

var agents: Array[CharacterBody3D] = []

func _ready() -> void:
	var loops := [
		PackedVector3Array([Vector3(-288, 0.2, -192), Vector3(0, 0.2, -192), Vector3(0, 0.2, 96), Vector3(-288, 0.2, 96), Vector3(-288, 0.2, -192)]),
		PackedVector3Array([Vector3(656, 0.2, -96), Vector3(944, 0.2, -96), Vector3(944, 0.2, 192), Vector3(656, 0.2, 192), Vector3(656, 0.2, -96)]),
	]
	var serial := 0
	for loop in loops:
		for i in range(3):
			var car := CharacterBody3D.new()
			car.set_script(load("res://world/traffic_car.gd"))
			car.fleet = self
			car.serial = serial
			car.path = loop
			car.distances = _distances(loop)
			car.route_length = car.distances[car.distances.size() - 1]
			car.along = car.route_length * float(i) / 3.0
			car.lane = 2.4
			add_child(car)
			agents.append(car)
			serial += 1

func should_stop(_point: Vector3, _direction: Vector3) -> bool:
	return false

func _distances(path: PackedVector3Array) -> PackedFloat64Array:
	var distances := PackedFloat64Array([0.0])
	for i in range(1, path.size()):
		distances.append(distances[i - 1] + path[i - 1].distance_to(path[i]))
	return distances
