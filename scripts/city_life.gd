extends Node3D

# Lightweight visible city-life prototype: looping cars on the central road
# grid and pedestrians walking along the central sidewalks.
# This is a blockout simulation, not production traffic AI yet.

var _vehicles: Array[Dictionary] = []
var _pedestrians: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

var _vehicle_routes: Array[PackedVector3Array] = [
	# Central grid loops.
	PackedVector3Array([
		Vector3(-360, 0.18, -360), Vector3(360, 0.18, -360),
		Vector3(360, 0.18, 360), Vector3(-360, 0.18, 360),
		Vector3(-360, 0.18, -360)
	]),
	PackedVector3Array([
		Vector3(-720, 0.18, -720), Vector3(720, 0.18, -720),
		Vector3(720, 0.18, 1080), Vector3(-720, 0.18, 1080),
		Vector3(-720, 0.18, -720)
	]),
	PackedVector3Array([
		Vector3(-5000, 0.18, -900), Vector3(-3650, 0.18, -700),
		Vector3(-2600, 0.18, -500), Vector3(-1500, 0.18, -350),
		Vector3(-850, 0.18, -250), Vector3(150, 0.18, -150),
		Vector3(-850, 0.18, -250), Vector3(-1500, 0.18, -350),
		Vector3(-2600, 0.18, -500), Vector3(-3650, 0.18, -700),
		Vector3(-5000, 0.18, -900)
	]),
	PackedVector3Array([
		Vector3(-800, 0.18, -1100), Vector3(-650, 0.18, -1850),
		Vector3(100, 0.18, -2450), Vector3(950, 0.18, -2850),
		Vector3(100, 0.18, -2450), Vector3(-650, 0.18, -1850),
		Vector3(-800, 0.18, -1100)
	]),
	PackedVector3Array([
		Vector3(-300, 0.18, 900), Vector3(350, 0.18, 1650),
		Vector3(650, 0.18, 2500), Vector3(450, 0.18, 3450),
		Vector3(100, 0.18, 4300), Vector3(450, 0.18, 3450),
		Vector3(650, 0.18, 2500), Vector3(350, 0.18, 1650),
		Vector3(-300, 0.18, 900)
	]),
	PackedVector3Array([
		Vector3(4200, 0.18, 150), Vector3(4850, 0.18, 950),
		Vector3(4750, 0.18, 1850), Vector3(4200, 0.18, 2700),
		Vector3(4750, 0.18, 1850), Vector3(4850, 0.18, 950),
		Vector3(4200, 0.18, 150)
	]),
	PackedVector3Array([
		Vector3(-3100, 0.18, -3900), Vector3(-1800, 0.18, -4300),
		Vector3(0, 0.18, -4300), Vector3(1800, 0.18, -4100),
		Vector3(3000, 0.18, -3450), Vector3(4200, 0.18, -2850),
		Vector3(3000, 0.18, -3450), Vector3(1800, 0.18, -4100),
		Vector3(0, 0.18, -4300), Vector3(-1800, 0.18, -4300),
		Vector3(-3100, 0.18, -3900)
	])
]

var _pedestrian_routes: Array[PackedVector3Array] = [
	PackedVector3Array([Vector3(-13, 0.18, -520), Vector3(-13, 0.18, 520)]),
	PackedVector3Array([Vector3(13, 0.18, 520), Vector3(13, 0.18, -520)]),
	PackedVector3Array([Vector3(-520, 0.18, -13), Vector3(520, 0.18, -13)]),
	PackedVector3Array([Vector3(520, 0.18, 13), Vector3(-520, 0.18, 13)]),
	PackedVector3Array([Vector3(-373, 0.18, -680), Vector3(-373, 0.18, 1040)]),
	PackedVector3Array([Vector3(373, 0.18, 1040), Vector3(373, 0.18, -680)]),
	PackedVector3Array([Vector3(-1794, 0.18, -900), Vector3(-1794, 0.18, -100)]),
	PackedVector3Array([Vector3(-2400, 0.18, -545), Vector3(-1200, 0.18, -545)]),
	PackedVector3Array([Vector3(373, 0.18, 40), Vector3(373, 0.18, 650)]),
	PackedVector3Array([Vector3(40, 0.18, 373), Vector3(650, 0.18, 373)])
]


func _ready() -> void:
	_rng.seed = 20261231
	_build_traffic()
	_build_pedestrians()
	print("Bombay City life: %d traffic vehicles and %d pedestrians spawned." % [_vehicles.size(), _pedestrians.size()])


func _process(delta: float) -> void:
	_update_agents(_vehicles, delta)
	_update_agents(_pedestrians, delta)


func _build_traffic() -> void:
	var vehicle_colors: Array[Color] = [
		Color(0.72, 0.13, 0.10), Color(0.10, 0.23, 0.70),
		Color(0.82, 0.76, 0.59), Color(0.12, 0.13, 0.15),
		Color(0.72, 0.72, 0.69), Color(0.12, 0.43, 0.28)
	]
	for index in range(15):
		var route_index := index % _vehicle_routes.size()
		var route := _vehicle_routes[route_index]
		var route_length := _route_length(route)
		var distance := route_length * float(index) / 10.0
		var vehicle_color := Color(0.88, 0.66, 0.12) if index % 3 == 2 else vehicle_colors[index % vehicle_colors.size()]
		var vehicle := _make_vehicle(index, vehicle_color, index % 3 == 2)
		add_child(vehicle)
		_vehicles.append({
			"node": vehicle,
			"route": route,
			"distance": distance,
			"speed": _rng.randf_range(8.0, 13.0),
			"length": route_length
		})


func _make_vehicle(index: int, body_color: Color, is_auto: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "Traffic_Car_%02d" % index
	root.add_to_group("city_traffic")

	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(1.55, 0.82, 2.8) if is_auto else Vector3(2.0, 0.82, 4.0)
	body.mesh = body_mesh
	body.position = Vector3(0.0, 0.78, 0.0)
	body.material_override = _material(body_color, 0.55)
	root.add_child(body)

	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.25, 0.82, 1.55) if is_auto else Vector3(1.55, 0.72, 1.82)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(0.0, 1.55, -0.05) if is_auto else Vector3(0.0, 1.48, -0.12)
	cabin.material_override = _material(Color(0.12, 0.22, 0.29), 0.24)
	root.add_child(cabin)

	var bumper := MeshInstance3D.new()
	var bumper_mesh := BoxMesh.new()
	bumper_mesh.size = Vector3(1.82, 0.18, 0.20)
	bumper.mesh = bumper_mesh
	bumper.position = Vector3(0.0, 0.42, 2.02)
	bumper.material_override = _material(Color(0.18, 0.18, 0.18), 0.78)
	root.add_child(bumper)

	var wheel_positions: Array[Vector3] = []
	if is_auto:
		wheel_positions = [Vector3(0.0, 0.38, 0.92), Vector3(-0.68, 0.38, -0.70), Vector3(0.68, 0.38, -0.70)]
	else:
		wheel_positions = [Vector3(-1.02, 0.39, -1.30), Vector3(1.02, 0.39, -1.30), Vector3(-1.02, 0.39, 1.30), Vector3(1.02, 0.39, 1.30)]
	for wheel_position in wheel_positions:
		var wheel := MeshInstance3D.new()
		var wheel_mesh := CylinderMesh.new()
		wheel_mesh.top_radius = 0.34 if is_auto else 0.38
		wheel_mesh.bottom_radius = wheel_mesh.top_radius
		wheel_mesh.height = 0.24 if is_auto else 0.28
		wheel.mesh = wheel_mesh
		wheel.rotation.z = PI * 0.5
		wheel.position = wheel_position
		wheel.material_override = _material(Color(0.035, 0.04, 0.045), 0.96)
		root.add_child(wheel)

	return root


func _build_pedestrians() -> void:
	var shirt_palette: Array[Color] = [
		Color(0.10, 0.34, 0.68), Color(0.72, 0.20, 0.12),
		Color(0.17, 0.46, 0.28), Color(0.78, 0.62, 0.22),
		Color(0.42, 0.22, 0.52), Color(0.72, 0.72, 0.68)
	]
	for index in range(20):
		var route_index := index % _pedestrian_routes.size()
		var route := _ping_pong_route(_pedestrian_routes[route_index])
		if index < _pedestrian_routes.size():
			_build_sidewalk(route, index)
		var npc := _make_pedestrian(index, shirt_palette[index % shirt_palette.size()])
		add_child(npc)
		_pedestrians.append({
			"node": npc,
			"route": route,
			"distance": _rng.randf_range(0.0, _route_length(route)),
			"speed": _rng.randf_range(1.0, 1.55),
			"length": _route_length(route)
		})


func _build_sidewalk(route: PackedVector3Array, index: int) -> void:
	# Give the pedestrian paths a visible pavement strip so they read as
	# footpaths rather than NPCs wandering across the green terrain.
	for segment_index in range(route.size() - 1):
		var start := route[segment_index]
		var finish := route[segment_index + 1]
		var segment := finish - start
		var segment_length := segment.length()
		if segment_length < 1.0:
			continue
		var pavement := MeshInstance3D.new()
		pavement.name = "Footpath_%02d_%02d" % [index, segment_index]
		var mesh := BoxMesh.new()
		mesh.size = Vector3(3.2, 0.12, segment_length + 0.8)
		pavement.mesh = mesh
		pavement.position = (start + finish) * 0.5 + Vector3(0.0, -0.10, 0.0)
		pavement.rotation.y = atan2(segment.x, segment.z)
		pavement.material_override = _material(Color(0.60, 0.59, 0.54), 0.94)
		add_child(pavement)


func _make_pedestrian(index: int, shirt_color: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "Pedestrian_%02d" % index
	root.add_to_group("city_pedestrians")

	var torso := MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.22
	torso_mesh.height = 0.88
	torso.mesh = torso_mesh
	torso.position.y = 0.92
	torso.material_override = _material(shirt_color, 0.9)
	root.add_child(torso)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.15
	head_mesh.height = 0.30
	head.mesh = head_mesh
	head.position.y = 1.48
	head.material_override = _material(Color(0.58, 0.36, 0.24), 0.92)
	root.add_child(head)

	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var leg_mesh := CapsuleMesh.new()
		leg_mesh.radius = 0.09
		leg_mesh.height = 0.62
		leg.mesh = leg_mesh
		leg.position = Vector3(side * 0.11, 0.34, 0.0)
		leg.material_override = _material(Color(0.10, 0.12, 0.16), 0.94)
		root.add_child(leg)

	return root


func _update_agents(agents: Array[Dictionary], delta: float) -> void:
	for agent in agents:
		var route: PackedVector3Array = agent["route"]
		var route_length: float = float(agent["length"])
		var distance: float = float(agent["distance"]) + float(agent["speed"]) * delta
		distance = fposmod(distance, route_length)
		agent["distance"] = distance
		var sample := _sample_route(route, distance)
		var actor := agent["node"] as Node3D
		actor.position = sample["position"]
		var direction: Vector3 = sample["direction"]
		if direction.length_squared() > 0.001:
			actor.rotation.y = atan2(direction.x, direction.z)


func _ping_pong_route(source: PackedVector3Array) -> PackedVector3Array:
	var result := source.duplicate()
	if source.size() >= 2:
		for index in range(source.size() - 2, -1, -1):
			result.append(source[index])
	return result


func _route_length(route: PackedVector3Array) -> float:
	var total := 0.0
	for index in range(route.size() - 1):
		total += route[index].distance_to(route[index + 1])
	return maxf(total, 0.001)


func _sample_route(route: PackedVector3Array, distance: float) -> Dictionary:
	var remaining := distance
	for index in range(route.size() - 1):
		var start := route[index]
		var finish := route[index + 1]
		var segment_length := start.distance_to(finish)
		if remaining <= segment_length:
			var direction := (finish - start).normalized()
			return {"position": start.lerp(finish, remaining / maxf(segment_length, 0.001)), "direction": direction}
		remaining -= segment_length
	var last_direction := (route[route.size() - 1] - route[route.size() - 2]).normalized()
	return {"position": route[route.size() - 1], "direction": last_direction}


func _material(color: Color, roughness_value: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness_value
	return material
