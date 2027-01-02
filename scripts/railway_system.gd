extends Node3D

# Mumbai Local railway service for Project Bombay City.
# One six-car local train departs Central Mumbai every seven real-time minutes.
# Press E at an open station platform to board; press E again while stopped to exit.

const RAIL_HEIGHT: float = 0.96
const TRAIN_HEADWAY_SECONDS: float = 420.0
const TRAIN_SPEED: float = 25.0
const STATION_DWELL_SECONDS: float = 60.0
const MAX_ACTIVE_TRAINS: int = 5
const COACH_COUNT: int = 6
const COACH_SPACING: float = 19.0

var _route: PackedVector2Array = PackedVector2Array()
var _stations: Array[Dictionary] = []
var _station_distances: Array[float] = []
var _total_route_length: float = 0.0
var _trains: Array[Dictionary] = []
var _spawn_elapsed: float = 0.0
var _service_number: int = 0
var _scene_root: Node3D
var _player: CharacterBody3D
var _boarded_car: Node3D
var _boarded_train_root: Node3D
var _boarded_side: Vector2 = Vector2.RIGHT


func _ready() -> void:
	set_process(false)
	call_deferred("_start_rail_service")


func _start_rail_service() -> void:
	_scene_root = get_tree().current_scene as Node3D
	if _scene_root == null or not _scene_root.has_method("get_world_rail_routes") or not _scene_root.has_method("get_world_rail_stations"):
		push_warning("Mumbai Local: city rail route data is unavailable.")
		return
	var routes: Array = _scene_root.call("get_world_rail_routes")
	var station_data: Array = _scene_root.call("get_world_rail_stations")
	if routes.is_empty() or station_data.is_empty():
		push_warning("Mumbai Local: no route or station data was generated.")
		return
	var route_info: Dictionary = routes[0]
	_route = route_info["points"]
	for station in station_data:
		if station is Dictionary:
			_stations.append(station)
	_total_route_length = _route_length(_route)
	if _route.size() < 3 or _total_route_length < 100.0 or _stations.is_empty():
		push_warning("Mumbai Local: route geometry is incomplete.")
		return
	_build_station_distances()
	_player = _scene_root.find_child("Danny", true, false) as CharacterBody3D
	_spawn_train(11) # First playable service starts at Central Mumbai.
	_spawn_elapsed = 0.0
	set_process(true)
	print("Mumbai Local service online: %d ground-level stations, six-car passenger trains, live bridge elevation, 7-minute headway, 60-second station stops. Press E at a station to board." % _stations.size())


func _process(delta: float) -> void:
	_spawn_elapsed += delta
	if _spawn_elapsed >= TRAIN_HEADWAY_SECONDS:
		_spawn_elapsed = 0.0
		if _trains.size() < MAX_ACTIVE_TRAINS:
			_spawn_train(11)
	for index in range(_trains.size()):
		var state: Dictionary = _trains[index]
		_advance_train(state, delta)
		_trains[index] = state


func _build_station_distances() -> void:
	_station_distances.clear()
	for station in _stations:
		var route_index := clampi(int(station["route_index"]), 0, _route.size() - 2)
		var distance := 0.0
		for point_index in range(route_index):
			distance += _route[point_index].distance_to(_route[point_index + 1])
		_station_distances.append(distance)


func _spawn_train(start_station_index: int) -> void:
	var start_index := clampi(start_station_index, 0, _stations.size() - 1)
	var train_root := Node3D.new()
	_service_number += 1
	train_root.name = "Mumbai_Local_Train_%02d" % _service_number
	train_root.add_to_group("mumbai_local_trains")
	add_child(train_root)
	var coaches: Array[Node3D] = []
	for coach_index in range(COACH_COUNT):
		var coach := _create_coach(coach_index)
		train_root.add_child(coach)
		coaches.append(coach)
	var state: Dictionary = {
		"root": train_root,
		"coaches": coaches,
		"distance": _station_distances[start_index],
		"next_station": (start_index + 1) % _stations.size(),
		"stopped_station": start_index,
		"dwell": STATION_DWELL_SECONDS,
		"speed": TRAIN_SPEED
	}
	_trains.append(state)
	_update_train_coaches(state)
	print("Mumbai Local %02d departed from %s." % [_service_number, str(_stations[start_index]["name"])])


func _advance_train(state: Dictionary, delta: float) -> void:
	var dwell := float(state["dwell"])
	if dwell > 0.0:
		state["dwell"] = maxf(0.0, dwell - delta)
	else:
		var next_station := int(state["next_station"])
		var target_distance := _station_distances[next_station]
		var gap := fposmod(target_distance - float(state["distance"]), _total_route_length)
		var advance := float(state["speed"]) * delta
		if gap <= advance + 0.02:
			state["distance"] = target_distance
			state["stopped_station"] = next_station
			state["next_station"] = (next_station + 1) % _stations.size()
			state["dwell"] = STATION_DWELL_SECONDS
			_exchange_passengers(state)
		else:
			state["distance"] = fposmod(float(state["distance"]) + advance, _total_route_length)
	_update_train_coaches(state)


func _update_train_coaches(state: Dictionary) -> void:
	var coaches: Array = state["coaches"]
	var front_distance := float(state["distance"])
	for coach_index in range(coaches.size()):
		var coach := coaches[coach_index] as Node3D
		if coach == null:
			continue
		var coach_distance := fposmod(front_distance - float(coach_index) * COACH_SPACING, _total_route_length)
		var sample := _sample_route(coach_distance)
		var point: Vector2 = sample["position"]
		var direction: Vector2 = sample["direction"]
		var deck_height := 0.43
		if is_instance_valid(_scene_root) and _scene_root.has_method("get_world_rail_height_at_distance"):
			deck_height = float(_scene_root.call("get_world_rail_height_at_distance", coach_distance))
		coach.global_position = Vector3(point.x, deck_height + 0.53, point.y)

		# Align each coach to the same rising/falling bridge profile used by the
		# physical track. Each carriage samples its own distance along the route.
		var before_distance := fposmod(coach_distance - 3.0, _total_route_length)
		var after_distance := fposmod(coach_distance + 3.0, _total_route_length)
		var before_height := 0.43
		var after_height := 0.43
		if is_instance_valid(_scene_root) and _scene_root.has_method("get_world_rail_height_at_distance"):
			before_height = float(_scene_root.call("get_world_rail_height_at_distance", before_distance))
			after_height = float(_scene_root.call("get_world_rail_height_at_distance", after_distance))
		var tangent := Vector3(direction.x, (after_height - before_height) / 6.0, direction.y).normalized()
		coach.global_basis = Basis.looking_at(tangent, Vector3.UP)


func _create_coach(coach_index: int) -> Node3D:
	var coach := Node3D.new()
	coach.name = "Local_Coach_%02d" % (coach_index + 1)
	_add_box(coach, "Underframe", Vector3(2.65, 0.55, 17.8), Vector3(0.0, 0.55, 0.0), Color(0.16, 0.18, 0.20))
	_add_box(coach, "Passenger_Floor", Vector3(2.62, 0.18, 17.6), Vector3(0.0, 0.92, 0.0), Color(0.32, 0.34, 0.34))
	_add_box(coach, "Roof", Vector3(2.82, 0.26, 18.0), Vector3(0.0, 3.56, 0.0), Color(0.10, 0.15, 0.18))
	_add_box(coach, "Lower_Side_Left", Vector3(0.14, 1.15, 17.8), Vector3(-1.34, 1.48, 0.0), Color(0.78, 0.79, 0.73))
	_add_box(coach, "Lower_Side_Right", Vector3(0.14, 1.15, 17.8), Vector3(1.34, 1.48, 0.0), Color(0.78, 0.79, 0.73))
	_add_box(coach, "Upper_Side_Left", Vector3(0.14, 0.30, 17.8), Vector3(-1.34, 3.32, 0.0), Color(0.78, 0.79, 0.73))
	_add_box(coach, "Upper_Side_Right", Vector3(0.14, 0.30, 17.8), Vector3(1.34, 3.32, 0.0), Color(0.78, 0.79, 0.73))
	_add_box(coach, "Front_Cab", Vector3(2.72, 2.25, 0.18), Vector3(0.0, 2.12, 8.92), Color(0.73, 0.76, 0.73))
	_add_box(coach, "Rear_Cab", Vector3(2.72, 2.25, 0.18), Vector3(0.0, 2.12, -8.92), Color(0.73, 0.76, 0.73))

	var glass_material := StandardMaterial3D.new()
	glass_material.albedo_color = Color(0.10, 0.28, 0.37, 0.34)
	glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_material.roughness = 0.22
	var shirt_palette: Array[Color] = [
		Color(0.10, 0.32, 0.65), Color(0.72, 0.18, 0.12),
		Color(0.12, 0.42, 0.27), Color(0.78, 0.59, 0.18),
		Color(0.38, 0.22, 0.54), Color(0.70, 0.70, 0.66)
	]
	for side in [-1.0, 1.0]:
		for window_index in range(6):
			var window_z := -7.2 + float(window_index) * 2.4
			_add_box(coach, "Window_Glass", Vector3(0.075, 1.18, 1.55), Vector3(side * 1.405, 2.48, window_z), Color(0.10, 0.28, 0.37, 0.34), glass_material)
			_add_box(coach, "Window_Frame", Vector3(0.10, 1.34, 0.10), Vector3(side * 1.43, 2.48, window_z - 0.82), Color(0.18, 0.22, 0.23))
			_add_box(coach, "Window_Frame", Vector3(0.10, 1.34, 0.10), Vector3(side * 1.43, 2.48, window_z + 0.82), Color(0.18, 0.22, 0.23))
			var passenger := MeshInstance3D.new()
			var passenger_mesh := CapsuleMesh.new()
			passenger.name = "Passenger_Silhouette"
			passenger_mesh.radius = 0.17
			passenger_mesh.height = 0.88
			passenger.mesh = passenger_mesh
			passenger.position = Vector3(side * 0.74, 1.92, window_z)
			passenger.material_override = _material(shirt_palette[(coach_index + window_index + (1 if side > 0.0 else 0)) % shirt_palette.size()])
			coach.add_child(passenger)
			var passenger_head := MeshInstance3D.new()
			var head_mesh := SphereMesh.new()
			head_mesh.radius = 0.14
			head_mesh.height = 0.28
			passenger_head.name = "Passenger_Head"
			passenger_head.mesh = head_mesh
			passenger_head.position = Vector3(side * 0.74, 2.48, window_z)
			passenger_head.material_override = _material(Color(0.55, 0.35, 0.24))
			coach.add_child(passenger_head)

	# Two doors and route signage on each side.
	for side in [-1.0, 1.0]:
		_add_box(coach, "Passenger_Door", Vector3(0.08, 1.9, 1.35), Vector3(side * 1.43, 2.05, -4.8), Color(0.82, 0.79, 0.68))
		_add_box(coach, "Passenger_Door", Vector3(0.08, 1.9, 1.35), Vector3(side * 1.43, 2.05, 4.8), Color(0.82, 0.79, 0.68))
		_add_box(coach, "Door_Stripe", Vector3(0.10, 0.20, 17.7), Vector3(side * 1.45, 1.10, 0.0), Color(0.86, 0.30, 0.12))
	for wheel_z in [-5.7, 5.7]:
		for side in [-1.0, 1.0]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.43
			wheel_mesh.bottom_radius = 0.43
			wheel_mesh.height = 0.24
			wheel_mesh.radial_segments = 12
			wheel.mesh = wheel_mesh
			wheel.rotation.z = PI * 0.5
			wheel.position = Vector3(side * 1.05, 0.32, wheel_z)
			wheel.material_override = _material(Color(0.045, 0.05, 0.055))
			coach.add_child(wheel)
	_add_box(coach, "Front_Local_Livery", Vector3(2.7, 0.28, 0.14), Vector3(0.0, 3.0, 8.96), Color(0.86, 0.28, 0.10))
	return coach


func _add_box(parent: Node3D, box_name: String, dimensions: Vector3, local_position: Vector3, color: Color, override_material: Material = null) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = box_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	mesh_instance.position = local_position
	mesh_instance.material_override = override_material if override_material != null else _material(color)
	parent.add_child(mesh_instance)


func _material(color: Color, roughness: float = 0.78) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _exchange_passengers(state: Dictionary) -> void:
	# Simulate a busy local: some riders leave and new riders board at each stop.
	var alighted := 0
	var boarded := 0
	for coach_value in state["coaches"]:
		var coach := coach_value as Node3D
		if coach == null:
			continue
		for child in coach.get_children():
			if child is MeshInstance3D and (child.name == "Passenger_Silhouette" or child.name == "Passenger_Head"):
				var visible_now := _rng_passenger_roll() > 0.22
				if child.visible and not visible_now:
					alighted += 1
				elif not child.visible and visible_now:
					boarded += 1
				child.visible = visible_now
	print("Mumbai Local passenger exchange: %d boarded, %d alighted." % [boarded, alighted])


func _rng_passenger_roll() -> float:
	return randf()


func _try_board_train() -> void:
	if not is_instance_valid(_player):
		return
	var best_car: Node3D = null
	var best_state: Dictionary = {}
	var best_distance := 16.0
	for state in _trains:
		if float(state["dwell"]) <= 0.0:
			continue
		var coaches: Array = state["coaches"]
		for coach_value in coaches:
			var coach := coach_value as Node3D
			if coach == null:
				continue
			var distance := coach.global_position.distance_to(_player.global_position)
			if distance < best_distance:
				best_distance = distance
				best_car = coach
				best_state = state
	if best_car == null:
		print("Mumbai Local: move onto a station platform beside a stopped train, then press E.")
		return
	var stopped_station := int(best_state["stopped_station"])
	var station: Dictionary = _stations[stopped_station]
	var station_position: Vector2 = station["position"]
	var tangent := _sample_route(_station_distances[stopped_station])
	var direction: Vector2 = tangent["direction"]
	var side := Vector2(-direction.y, direction.x).normalized()
	var player_offset := Vector2(_player.global_position.x - station_position.x, _player.global_position.z - station_position.y)
	if player_offset.dot(side) < 0.0:
		side = -side
	_boarded_side = side
	_boarded_train_root = best_state["root"] as Node3D
	_boarded_car = best_car
	_player.reparent(best_car, true)
	_player.global_position = best_car.global_position + Vector3(0.0, 1.35, 0.0)
	_player.velocity = Vector3.ZERO
	_player.set_physics_process(false)
	_player.visible = false
	print("Danny boarded Mumbai Local. Press E again while the train is stopped to exit.")


func _try_exit_train() -> void:
	if not is_instance_valid(_player) or not is_instance_valid(_boarded_train_root):
		return
	var found_state: Dictionary = {}
	for state in _trains:
		if state["root"] == _boarded_train_root:
			found_state = state
			break
	if found_state.is_empty() or float(found_state["dwell"]) <= 0.0:
		print("Wait until the next station stop before exiting.")
		return
	var station_index := int(found_state["stopped_station"])
	var station: Dictionary = _stations[station_index]
	var station_position: Vector2 = station["position"]
	var exit_position := Vector3(
		station_position.x + _boarded_side.x * 10.0,
		1.0,
		station_position.y + _boarded_side.y * 10.0
	)
	_player.reparent(_scene_root, true)
	_player.global_position = exit_position
	_player.velocity = Vector3.ZERO
	_player.visible = true
	_player.set_physics_process(true)
	_boarded_car = null
	_boarded_train_root = null
	print("Danny exited at %s station." % str(station["name"]))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_E:
			if is_instance_valid(_boarded_train_root):
				_try_exit_train()
			else:
				_try_board_train()
			get_viewport().set_input_as_handled()


func _route_length(points: PackedVector2Array) -> float:
	var total := 0.0
	for index in range(points.size() - 1):
		total += points[index].distance_to(points[index + 1])
	return total


func _sample_route(distance: float) -> Dictionary:
	var remaining := fposmod(distance, maxf(_total_route_length, 0.001))
	for index in range(_route.size() - 1):
		var start := _route[index]
		var finish := _route[index + 1]
		var segment_length := start.distance_to(finish)
		if remaining <= segment_length or index == _route.size() - 2:
			var direction := (finish - start).normalized()
			return {"position": start.lerp(finish, clampf(remaining / maxf(segment_length, 0.001), 0.0, 1.0)), "direction": direction}
		remaining -= segment_length
	return {"position": _route[0], "direction": Vector2(0.0, 1.0)}
