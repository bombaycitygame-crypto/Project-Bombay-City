extends Node3D

# Mumbai street-life prototype: mixed Indian traffic, lane offsets and animated
# pedestrians on district footpaths. This remains a scalable blockout AI layer.

var _vehicles: Array[Dictionary] = []
var _pedestrians: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _player: CharacterBody3D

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
	var scene_root := get_tree().current_scene
	if scene_root != null:
		_player = scene_root.find_child("Danny", true, false) as CharacterBody3D
	_build_traffic()
	_build_pedestrians()
	print("Bombay City life: %d mixed traffic vehicles and %d pedestrians spawned." % [_vehicles.size(), _pedestrians.size()])


func _process(delta: float) -> void:
	_update_agents(_vehicles, delta)
	_update_agents(_pedestrians, delta)


func _build_traffic() -> void:
	var vehicle_colors: Array[Color] = [
		Color(0.72, 0.13, 0.10), Color(0.10, 0.23, 0.70),
		Color(0.82, 0.76, 0.59), Color(0.12, 0.13, 0.15),
		Color(0.72, 0.72, 0.69), Color(0.12, 0.43, 0.28)
	]
	var vehicle_types: Array[String] = ["auto", "motorbike", "car", "delivery", "bus", "car", "motorbike"]
	for index in range(42):
		var route_index := index % _vehicle_routes.size()
		var route := _vehicle_routes[route_index]
		var route_length := _route_length(route)
		var local_index := int(index / _vehicle_routes.size())
		var vehicle_type := vehicle_types[(route_index + local_index * 2) % vehicle_types.size()]
		var vehicle_color := Color(0.88, 0.66, 0.12) if vehicle_type == "auto" else vehicle_colors[index % vehicle_colors.size()]
		var vehicle := _make_vehicle(index, vehicle_color, vehicle_type)
		add_child(vehicle)
		var cruise_speed := _rng.randf_range(11.0, 16.0)
		var vehicle_length := 4.3
		match vehicle_type:
			"auto":
				cruise_speed = _rng.randf_range(8.0, 12.0)
				vehicle_length = 2.8
			"motorbike":
				cruise_speed = _rng.randf_range(12.0, 17.0)
				vehicle_length = 1.9
			"delivery":
				cruise_speed = _rng.randf_range(8.5, 12.0)
				vehicle_length = 5.0
			"bus":
				cruise_speed = _rng.randf_range(7.0, 10.0)
				vehicle_length = 8.0
		var initial_distance := route_length * (float(local_index) + 0.35) / 6.0
		_vehicles.append({
			"node": vehicle,
			"route": route,
			"route_id": route_index,
			"distance": initial_distance,
			"speed": cruise_speed,
			"current_speed": cruise_speed,
			"length": route_length,
			"vehicle_length": vehicle_length,
			"lane_offset": -3.2 if local_index % 2 == 0 else 3.2,
			"vehicle_type": vehicle_type
		})


func _make_vehicle(index: int, body_color: Color, vehicle_type: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Mumbai_Traffic_%02d_%s" % [index, vehicle_type]
	root.add_to_group("city_traffic")

	if vehicle_type == "motorbike":
		_add_vehicle_wheel(root, Vector3(0.0, 0.38, 0.94), 0.34)
		_add_vehicle_wheel(root, Vector3(0.0, 0.38, -0.92), 0.34)
		_add_vehicle_box(root, "Motorcycle_Frame", Vector3(0.38, 0.34, 1.45), Vector3(0.0, 0.72, 0.0), Color(0.12, 0.13, 0.14))
		_add_vehicle_box(root, "Motorcycle_Fuel_Tank", Vector3(0.56, 0.48, 0.62), Vector3(0.0, 1.08, 0.12), body_color)
		_add_vehicle_box(root, "Motorcycle_Seat", Vector3(0.46, 0.15, 0.78), Vector3(0.0, 1.16, -0.38), Color(0.08, 0.08, 0.09))
		_add_vehicle_box(root, "Motorcycle_Handlebar", Vector3(0.95, 0.08, 0.12), Vector3(0.0, 1.35, 0.67), Color(0.12, 0.13, 0.13))
		var rider := MeshInstance3D.new()
		var rider_mesh := CapsuleMesh.new()
		rider_mesh.radius = 0.22
		rider_mesh.height = 0.86
		rider.mesh = rider_mesh
		rider.position = Vector3(0.0, 1.65, -0.12)
		rider.material_override = _material(Color(0.10, 0.22, 0.38), 0.9)
		root.add_child(rider)
		var rider_head := MeshInstance3D.new()
		var rider_head_mesh := SphereMesh.new()
		rider_head_mesh.radius = 0.16
		rider_head_mesh.height = 0.32
		rider_head.mesh = rider_head_mesh
		rider_head.position = Vector3(0.0, 2.22, 0.02)
		rider_head.material_override = _material(Color(0.55, 0.34, 0.23), 0.9)
		root.add_child(rider_head)
		return root

	var body_size := Vector3(2.0, 0.82, 4.0)
	var body_y := 0.78
	var cabin_size := Vector3(1.55, 0.72, 1.82)
	var cabin_y := 1.48
	if vehicle_type == "auto":
		body_size = Vector3(1.55, 0.82, 2.8)
		body_y = 0.78
		cabin_size = Vector3(1.25, 0.82, 1.55)
		cabin_y = 1.55
	elif vehicle_type == "bus":
		body_size = Vector3(2.75, 2.35, 8.0)
		body_y = 1.40
		cabin_size = Vector3(2.55, 1.15, 6.55)
		cabin_y = 2.35
	elif vehicle_type == "delivery":
		body_size = Vector3(2.1, 1.05, 4.9)
		body_y = 0.95
		cabin_size = Vector3(1.85, 0.92, 2.0)
		cabin_y = 1.70

	_add_vehicle_box(root, "Vehicle_Body", body_size, Vector3(0.0, body_y, 0.0), body_color)
	_add_vehicle_box(root, "Vehicle_Glass_Cabin", cabin_size, Vector3(0.0, cabin_y, -0.12), Color(0.12, 0.22, 0.29))
	_add_vehicle_box(root, "Front_Bumper", Vector3(body_size.x * 0.88, 0.18, 0.20), Vector3(0.0, 0.42, body_size.z * 0.5), Color(0.18, 0.18, 0.18))
	_add_vehicle_box(root, "Rear_Bumper", Vector3(body_size.x * 0.88, 0.18, 0.20), Vector3(0.0, 0.42, -body_size.z * 0.5), Color(0.18, 0.18, 0.18))

	var wheel_positions: Array[Vector3] = []
	if vehicle_type == "auto":
		wheel_positions = [
			Vector3(0.0, 0.38, 1.0),
			Vector3(-0.68, 0.38, -0.70),
			Vector3(0.68, 0.38, -0.70)
		]
	elif vehicle_type == "bus":
		for side in [-1.0, 1.0]:
			for axle in [-1.0, 0.0, 1.0]:
				wheel_positions.append(Vector3(side * 1.42, 0.56, axle * 3.0))
	else:
		for side in [-1.0, 1.0]:
			for axle in [-1.0, 1.0]:
				wheel_positions.append(Vector3(side * body_size.x * 0.51, 0.40, axle * body_size.z * 0.32))
	for wheel_position in wheel_positions:
		_add_vehicle_wheel(root, wheel_position, 0.50 if vehicle_type == "bus" else 0.34 if vehicle_type == "auto" else 0.38)
	if vehicle_type == "bus":
		for window_index in range(5):
			var window_z := -2.5 + float(window_index) * 1.25
			for side in [-1.0, 1.0]:
				_add_vehicle_box(root, "Bus_Side_Window", Vector3(0.08, 0.76, 0.88), Vector3(side * 1.39, 2.05, window_z), Color(0.07, 0.19, 0.27))
	_add_vehicle_box(root, "Headlight_Left", Vector3(0.28, 0.18, 0.08), Vector3(-body_size.x * 0.30, body_y, body_size.z * 0.5 + 0.06), Color(0.96, 0.86, 0.56))
	_add_vehicle_box(root, "Headlight_Right", Vector3(0.28, 0.18, 0.08), Vector3(body_size.x * 0.30, body_y, body_size.z * 0.5 + 0.06), Color(0.96, 0.86, 0.56))
	return root


func _add_vehicle_box(parent: Node3D, node_name: String, dimensions: Vector3, position: Vector3, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	mesh_instance.position = position
	mesh_instance.material_override = _material(color, 0.68)
	parent.add_child(mesh_instance)


func _add_vehicle_wheel(parent: Node3D, position: Vector3, radius: float) -> void:
	var wheel := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.24
	mesh.radial_segments = 10
	wheel.mesh = mesh
	wheel.rotation.z = PI * 0.5
	wheel.position = position
	wheel.material_override = _material(Color(0.035, 0.04, 0.045), 0.96)
	parent.add_child(wheel)


func _build_pedestrians() -> void:
	var shirt_palette: Array[Color] = [
		Color(0.10, 0.34, 0.68), Color(0.72, 0.20, 0.12),
		Color(0.17, 0.46, 0.28), Color(0.78, 0.62, 0.22),
		Color(0.42, 0.22, 0.52), Color(0.72, 0.72, 0.68),
		Color(0.10, 0.43, 0.48), Color(0.62, 0.31, 0.16)
	]
	var skin_palette: Array[Color] = [
		Color(0.50, 0.30, 0.20), Color(0.62, 0.39, 0.25),
		Color(0.72, 0.48, 0.32), Color(0.42, 0.25, 0.17)
	]
	for index in range(60):
		var route_index := index % _pedestrian_routes.size()
		var route := _ping_pong_route(_pedestrian_routes[route_index])
		if index < _pedestrian_routes.size():
			_build_sidewalk(route, index)
		var is_woman := index % 3 == 1
		var npc := _make_pedestrian(
			index,
			shirt_palette[index % shirt_palette.size()],
			skin_palette[index % skin_palette.size()],
			is_woman
		)
		add_child(npc)
		var pedestrian_length := _route_length(route)
		var pedestrian_slot := int(index / _pedestrian_routes.size())
		var distance_fraction := (float(pedestrian_slot) + _rng.randf_range(0.12, 0.78)) / 6.0
		_pedestrians.append({
			"node": npc,
			"route": route,
			"distance": pedestrian_length * distance_fraction,
			"speed": _rng.randf_range(1.0, 1.75),
			"length": pedestrian_length,
			"gait_phase": _rng.randf_range(0.0, TAU)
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


func _make_pedestrian(index: int, shirt_color: Color, skin_color: Color, is_woman: bool) -> Node3D:
	var root := Node3D.new()
	root.name = "Pedestrian_%02d" % index
	root.add_to_group("city_pedestrians")
	root.scale = Vector3.ONE * _rng.randf_range(0.92, 1.08)

	var torso := MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.22
	torso_mesh.height = 0.88
	torso.mesh = torso_mesh
	torso.position.y = 0.92
	torso.material_override = _material(shirt_color, 0.9)
	root.add_child(torso)

	if is_woman:
		var kurta := MeshInstance3D.new()
		var kurta_mesh := CapsuleMesh.new()
		kurta_mesh.radius = 0.25
		kurta_mesh.height = 1.08
		kurta.mesh = kurta_mesh
		kurta.position.y = 0.72
		kurta.material_override = _material(Color(0.70, 0.32, 0.18) if index % 2 == 0 else Color(0.26, 0.37, 0.64), 0.94)
		root.add_child(kurta)
		var dupatta := MeshInstance3D.new()
		var dupatta_mesh := BoxMesh.new()
		dupatta_mesh.size = Vector3(0.16, 0.82, 0.07)
		dupatta.mesh = dupatta_mesh
		dupatta.position = Vector3(0.20, 0.98, 0.23)
		dupatta.material_override = _material(Color(0.89, 0.68, 0.30), 0.9)
		root.add_child(dupatta)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.15
	head_mesh.height = 0.30
	head.mesh = head_mesh
	head.position.y = 1.48
	head.material_override = _material(skin_color, 0.92)
	root.add_child(head)

	if index % 4 == 0:
		var hair := MeshInstance3D.new()
		var hair_mesh := SphereMesh.new()
		hair_mesh.radius = 0.155
		hair_mesh.height = 0.18
		hair.mesh = hair_mesh
		hair.position = Vector3(0.0, 1.59, -0.025)
		hair.material_override = _material(Color(0.08, 0.065, 0.055), 0.98)
		root.add_child(hair)

	for side in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		arm.name = "LeftArm" if side < 0.0 else "RightArm"
		var arm_mesh := CapsuleMesh.new()
		arm_mesh.radius = 0.075
		arm_mesh.height = 0.68
		arm.mesh = arm_mesh
		arm.position = Vector3(side * 0.30, 0.91, 0.0)
		arm.material_override = _material(skin_color, 0.94)
		root.add_child(arm)

		var leg := MeshInstance3D.new()
		leg.name = "LeftLeg" if side < 0.0 else "RightLeg"
		var leg_mesh := CapsuleMesh.new()
		leg_mesh.radius = 0.09
		leg_mesh.height = 0.62
		leg.mesh = leg_mesh
		leg.position = Vector3(side * 0.11, 0.34, 0.0)
		leg.material_override = _material(Color(0.10, 0.12, 0.16), 0.94)
		root.add_child(leg)

	if index % 5 == 0:
		var backpack := MeshInstance3D.new()
		var pack_mesh := BoxMesh.new()
		pack_mesh.size = Vector3(0.38, 0.48, 0.20)
		backpack.mesh = pack_mesh
		backpack.position = Vector3(0.0, 0.95, -0.24)
		backpack.material_override = _material(Color(0.18, 0.17, 0.14), 0.95)
		root.add_child(backpack)

	return root


func _update_agents(agents: Array[Dictionary], delta: float) -> void:
	# Snapshot vehicle positions before moving any driver this frame.
	var traffic_snapshot: Array[Dictionary] = []
	for snapshot_agent in agents:
		var snapshot_actor := snapshot_agent.get("node") as Node3D
		if snapshot_actor == null or not snapshot_actor.is_in_group("city_traffic"):
			continue
		traffic_snapshot.append({
			"node": snapshot_actor,
			"route_id": int(snapshot_agent.get("route_id", -1)),
			"distance": float(snapshot_agent.get("distance", 0.0)),
			"lane_offset": float(snapshot_agent.get("lane_offset", 0.0)),
			"vehicle_length": float(snapshot_agent.get("vehicle_length", 4.0))
		})

	for agent in agents:
		var route: PackedVector3Array = agent["route"]
		var route_length: float = float(agent["length"])
		var actor := agent["node"] as Node3D
		var current_distance := float(agent["distance"])
		var next_distance := current_distance

		if actor.is_in_group("city_traffic"):
			var desired_speed := float(agent["speed"])
			var current_speed := float(agent.get("current_speed", desired_speed))
			var route_id := int(agent.get("route_id", -1))
			var lane_offset := float(agent.get("lane_offset", 0.0))
			var nearest_gap := INF
			var nearest_vehicle_length := 4.0

			for other in traffic_snapshot:
				if other["node"] == actor:
					continue
				if int(other["route_id"]) != route_id:
					continue
				if absf(float(other["lane_offset"]) - lane_offset) > 0.25:
					continue
				var gap := fposmod(float(other["distance"]) - current_distance, route_length)
				if gap > 0.05 and gap < route_length * 0.5 and gap < nearest_gap:
					nearest_gap = gap
					nearest_vehicle_length = float(other["vehicle_length"])

			var safe_gap := 0.0
			var player_stop_gap := INF
			var target_speed := desired_speed
			if is_instance_valid(_player):
				var distance_to_danny := actor.global_position.distance_to(_player.global_position)
				if distance_to_danny < 9.0:
					target_speed = 0.0
					player_stop_gap = maxf(0.0, distance_to_danny - 5.0)

			if nearest_gap < INF:
				# One metre of bumper clearance, based on the lengths of both vehicles.
				safe_gap = (float(agent.get("vehicle_length", 4.0)) + nearest_vehicle_length) * 0.5 + 1.0
				var braking_window := safe_gap + maxf(6.0, current_speed * 1.4)
				if nearest_gap <= safe_gap:
					target_speed = 0.0
				elif nearest_gap < braking_window:
					var headway_ratio := clampf((nearest_gap - safe_gap) / maxf(braking_window - safe_gap, 0.1), 0.0, 1.0)
					target_speed = minf(target_speed, desired_speed * headway_ratio)

			var response := 18.0 if target_speed < current_speed else 5.0
			current_speed = move_toward(current_speed, target_speed, response * delta)
			var advance := current_speed * delta
			if nearest_gap < INF:
				advance = minf(advance, maxf(0.0, nearest_gap - safe_gap))
			if player_stop_gap < INF:
				advance = minf(advance, player_stop_gap)
			next_distance = fposmod(current_distance + advance, route_length)
			agent["current_speed"] = current_speed
			agent["distance"] = next_distance
		else:
			next_distance = fposmod(current_distance + float(agent["speed"]) * delta, route_length)
			agent["distance"] = next_distance

		var sample := _sample_route(route, next_distance)
		var direction: Vector3 = sample["direction"]
		var target_position: Vector3 = sample["position"]
		if actor.is_in_group("city_traffic"):
			var lane_side := Vector3(-direction.z, 0.0, direction.x).normalized()
			target_position += lane_side * float(agent.get("lane_offset", 0.0))

		actor.position = target_position
		if direction.length_squared() > 0.001:
			var desired_yaw := atan2(direction.x, direction.z)
			actor.rotation.y = lerp_angle(actor.rotation.y, desired_yaw, minf(1.0, delta * 5.0))

		if actor.is_in_group("city_pedestrians"):
			var phase := next_distance * 0.72 + float(agent.get("gait_phase", 0.0))
			var stride := sin(phase) * 0.42
			var left_leg := actor.get_node_or_null("LeftLeg") as Node3D
			var right_leg := actor.get_node_or_null("RightLeg") as Node3D
			var left_arm := actor.get_node_or_null("LeftArm") as Node3D
			var right_arm := actor.get_node_or_null("RightArm") as Node3D
			if left_leg != null:
				left_leg.rotation.x = stride
			if right_leg != null:
				right_leg.rotation.x = -stride
			if left_arm != null:
				left_arm.rotation.x = -stride * 0.72
			if right_arm != null:
				right_arm.rotation.x = stride * 0.72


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
