extends Node3D

# Mumbai Local railway service for Project Bombay City.
# One six-car local train departs Central Mumbai every seven real-time minutes.
# Press E at an open station platform to board; press E again while stopped to exit.

const RAIL_HEIGHT: float = 0.96
const TRAIN_HEADWAY_SECONDS: float = 420.0
const TRAIN_SPEED: float = 25.0
const STATION_DWELL_SECONDS: float = 60.0
const MAX_ACTIVE_TRAINS: int = 7
const COACH_COUNT: int = 6
const COACH_SPACING: float = 19.0
const TRAIN_TRACK_OFFSET: float = 5.0
const DOOR_ANIMATION_SECONDS: float = 0.55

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
var _boarded_door_z: float = 0.0
var _boarded_station_name: String = ""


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
	print("Mumbai Local service online: %d ground-level stations, two-track alignment, six-car passenger trains, 7-minute headway, 60-second station stops." % _stations.size())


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
		# Distance is the centre of the six-coach train, aligned to the station.
		"distance": _station_distances[start_index],
		"next_station": (start_index + 1) % _stations.size(),
		"stopped_station": start_index,
		"dwell": STATION_DWELL_SECONDS,
		"speed": TRAIN_SPEED,
		"door_open_amount": 0.0,
		"exchange_started": false
	}
	_trains.append(state)
	_update_train_coaches(state)
	print("Mumbai Local %02d staged at %s; six passenger coaches ready." % [_service_number, str(_stations[start_index]["name"])])


func _advance_train(state: Dictionary, delta: float) -> void:
	var dwell := float(state["dwell"])
	var door_amount := float(state["door_open_amount"])
	if dwell > 0.0:
		door_amount = move_toward(door_amount, 1.0, delta / DOOR_ANIMATION_SECONDS)
		state["door_open_amount"] = door_amount
		_set_train_doors(state, door_amount)
		if not bool(state["exchange_started"]) and door_amount >= 0.9:
			_begin_station_exchange(state)
			state["exchange_started"] = true
		state["dwell"] = maxf(0.0, dwell - delta)
	else:
		# Close all doors completely before the train begins moving.
		if door_amount > 0.0:
			door_amount = move_toward(door_amount, 0.0, delta / DOOR_ANIMATION_SECONDS)
			state["door_open_amount"] = door_amount
			_set_train_doors(state, door_amount)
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
				state["exchange_started"] = false
				print("Mumbai Local %02d arrived at %s; doors opening for 60 seconds." % [_service_number, str(_stations[next_station]["name"])])
			else:
				state["distance"] = fposmod(float(state["distance"]) + advance, _total_route_length)
	_update_train_coaches(state)


func _set_train_doors(state: Dictionary, amount: float) -> void:
	var coaches: Array = state["coaches"]
	for coach_value in coaches:
		var coach := coach_value as Node3D
		if coach == null:
			continue
		for child in coach.get_children():
			if child is Node3D and child.has_meta("door_closed_position"):
				var closed_position: Vector3 = child.get_meta("door_closed_position")
				var slide_direction := float(child.get_meta("door_slide_direction", 0.0))
				child.position = closed_position + Vector3(0.0, 0.0, slide_direction * 0.58 * amount)


func _update_train_coaches(state: Dictionary) -> void:
	var coaches: Array = state["coaches"]
	var centre_distance := float(state["distance"])
	for coach_index in range(coaches.size()):
		var coach := coaches[coach_index] as Node3D
		if coach == null:
			continue
		# Spread the six carriages evenly around the station centre. This keeps
		# the complete train alongside the long platforms instead of hanging
		# half the train beyond one end of the station.
		var coach_offset := (float(COACH_COUNT - 1) * 0.5 - float(coach_index)) * COACH_SPACING
		var coach_distance := fposmod(centre_distance + coach_offset, _total_route_length)
		var sample := _sample_route(coach_distance)
		var point: Vector2 = sample["position"]
		var direction: Vector2 = sample["direction"]
		if is_instance_valid(_scene_root) and _scene_root.has_method("get_world_rail_track_sample_at_distance"):
			var aligned_sample: Dictionary = _scene_root.call("get_world_rail_track_sample_at_distance", coach_distance, TRAIN_TRACK_OFFSET)
			point = aligned_sample["position"]
			direction = aligned_sample["direction"]
		var deck_height := 0.43
		if is_instance_valid(_scene_root) and _scene_root.has_method("get_world_rail_height_at_distance"):
			deck_height = float(_scene_root.call("get_world_rail_height_at_distance", coach_distance))
		# Wheel bottoms now sit on the rail deck and the coach floor aligns with
		# the raised passenger-platform surface.
		coach.global_position = Vector3(point.x, deck_height + 0.11, point.y)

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

	# Leave real door openings in both carriage sides. The wall is built from
	# three sections rather than hiding door panels over a solid wall.
	for side in [-1.0, 1.0]:
		_add_box(coach, "Lower_Side_Centre", Vector3(0.14, 1.15, 8.6), Vector3(side * 1.34, 1.48, 0.0), Color(0.78, 0.79, 0.73))
		_add_box(coach, "Lower_Side_Front", Vector3(0.14, 1.15, 2.8), Vector3(side * 1.34, 1.48, -7.5), Color(0.78, 0.79, 0.73))
		_add_box(coach, "Lower_Side_Rear", Vector3(0.14, 1.15, 2.8), Vector3(side * 1.34, 1.48, 7.5), Color(0.78, 0.79, 0.73))
		for window_index in range(5):
			var window_z := -7.2 + float(window_index) * 3.6
			_add_box(coach, "Window_Glass", Vector3(0.075, 1.18, 1.55), Vector3(side * 1.405, 2.48, window_z), Color(0.10, 0.28, 0.37, 0.34), glass_material)
			_add_box(coach, "Window_Frame", Vector3(0.10, 1.34, 0.10), Vector3(side * 1.43, 2.48, window_z - 0.82), Color(0.18, 0.22, 0.23))
			_add_box(coach, "Window_Frame", Vector3(0.10, 1.34, 0.10), Vector3(side * 1.43, 2.48, window_z + 0.82), Color(0.18, 0.22, 0.23))

	# Visible passenger silhouettes are parented as single NPCs, so they can
	# physically leave at a stop or board from the platform.
	for side_index in range(2):
		var side: float = -1.0 if side_index == 0 else 1.0
		for passenger_index in range(5):
			var passenger := Node3D.new()
			passenger.name = "Train_Passenger_%02d_%02d" % [side_index, passenger_index]
			passenger.add_to_group("train_passengers")
			passenger.set_meta("passenger_state", "on_train")
			var window_z := -7.2 + float(passenger_index) * 3.6
			passenger.position = Vector3(side * 0.66, 0.84, window_z)
			var body := MeshInstance3D.new()
			var body_mesh := CapsuleMesh.new()
			body_mesh.radius = 0.18
			body_mesh.height = 0.86
			body.mesh = body_mesh
			body.position.y = 0.43
			body.material_override = _material(shirt_palette[(coach_index + passenger_index + side_index) % shirt_palette.size()])
			passenger.add_child(body)
			var head := MeshInstance3D.new()
			var head_mesh := SphereMesh.new()
			head_mesh.radius = 0.14
			head_mesh.height = 0.28
			head.mesh = head_mesh
			head.position.y = 1.02
			head.material_override = _material(Color(0.55, 0.35, 0.24))
			passenger.add_child(head)
			coach.add_child(passenger)

	# Each carriage has two sliding doorways on both sides. The two panels of
	# each doorway move apart when a train is stopped at a station.
	for side in [-1.0, 1.0]:
		for door_index in range(2):
			var door_z: float = -5.2 if door_index == 0 else 5.2
			_add_sliding_door_panel(coach, "DoorPanel_%s_%d_A" % [str(side), door_index], Vector3(side * 1.43, 2.05, door_z - 0.35), -1.0)
			_add_sliding_door_panel(coach, "DoorPanel_%s_%d_B" % [str(side), door_index], Vector3(side * 1.43, 2.05, door_z + 0.35), 1.0)
			_add_box(coach, "Door_Frame", Vector3(0.12, 2.05, 0.12), Vector3(side * 1.44, 2.05, door_z - 0.88), Color(0.30, 0.33, 0.34))
			_add_box(coach, "Door_Frame", Vector3(0.12, 2.05, 0.12), Vector3(side * 1.44, 2.05, door_z + 0.88), Color(0.30, 0.33, 0.34))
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


func _add_sliding_door_panel(coach: Node3D, panel_name: String, panel_position: Vector3, slide_direction: float) -> void:
	var panel := MeshInstance3D.new()
	panel.name = panel_name
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.08, 1.90, 0.72)
	panel.mesh = mesh
	panel.position = panel_position
	panel.material_override = _material(Color(0.82, 0.79, 0.68), 0.78)
	panel.set_meta("door_closed_position", panel_position)
	panel.set_meta("door_slide_direction", slide_direction)
	coach.add_child(panel)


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


func _begin_station_exchange(state: Dictionary) -> void:
	var station_index := int(state["stopped_station"])
	var station: Dictionary = _stations[station_index]
	var station_root := _get_station_root(station)
	if station_root == null:
		push_warning("Mumbai Local: station node not found for passenger exchange.")
		return
	var platform_top_y := float(station_root.get_meta("platform_top_y", 1.37))
	var coaches: Array = state["coaches"]
	var boarded_count := 0
	var alighted_count := 0

	for coach_index in range(coaches.size()):
		var coach := coaches[coach_index] as Node3D
		if coach == null:
			continue
		var side: float = 1.0 if coach_index % 2 == 0 else -1.0
		var door_z: float = -5.2 if coach_index % 4 < 2 else 5.2

		var onboard: Array[Node3D] = []
		for child in coach.get_children():
			if child is Node3D and child.is_in_group("train_passengers"):
				onboard.append(child as Node3D)
		if not onboard.is_empty() and randf() < 0.72:
			var leaving_passenger := onboard[randi_range(0, onboard.size() - 1)]
			_start_alighting_passenger(leaving_passenger, coach, station_root, side, door_z, platform_top_y)
			alighted_count += 1

		var waiting_passenger := _find_waiting_passenger(station_root, side)
		if waiting_passenger != null:
			_start_boarding_passenger(waiting_passenger, coach, side, door_z)
			boarded_count += 1

	print("Mumbai Local passenger exchange at %s: %d boarding, %d alighting." % [str(station["name"]), boarded_count, alighted_count])


func _get_station_root(station: Dictionary) -> Node3D:
	if not is_instance_valid(_scene_root):
		return null
	var node_name := "Station_" + str(station["name"]).replace(" ", "_").replace("-", "_")
	return _scene_root.find_child(node_name, true, false) as Node3D


func _find_waiting_passenger(station_root: Node3D, side: float) -> Node3D:
	for child in station_root.get_children():
		var passenger := child as Node3D
		if passenger == null or not passenger.is_in_group("station_waiting_passengers"):
			continue
		if bool(passenger.get_meta("transfer_in_progress", false)):
			continue
		if is_equal_approx(float(passenger.get_meta("platform_side", 0.0)), side):
			passenger.set_meta("transfer_in_progress", true)
			return passenger
	return null


func _start_alighting_passenger(passenger: Node3D, coach: Node3D, station_root: Node3D, side: float, door_z: float, platform_top_y: float) -> void:
	var door_world := coach.to_global(Vector3(side * 1.58, 1.45, door_z))
	passenger.reparent(station_root, true)
	passenger.global_position = door_world
	passenger.set_meta("passenger_state", "alighting")
	var door_local := station_root.to_local(door_world)
	var platform_x := 0.0 if side < 0.0 else 12.0
	var platform_position := Vector3(platform_x, platform_top_y, clampf(door_local.z, -78.0, 78.0))
	var tween := create_tween()
	tween.tween_property(passenger, "position", platform_position, 1.0)
	tween.tween_callback(Callable(self, "_walk_alighting_passenger_to_ramp").bind(passenger, station_root, side, platform_top_y))


func _walk_alighting_passenger_to_ramp(passenger: Node3D, station_root: Node3D, side: float, platform_top_y: float) -> void:
	if not is_instance_valid(passenger) or not is_instance_valid(station_root):
		return
	var tween := create_tween()
	if side < 0.0:
		# Island passengers keep to the platform, rise onto the end footbridge,
		# cross above the rails, then descend to the street-side concourse.
		tween.tween_property(passenger, "position", Vector3(0.0, platform_top_y, 82.0), 1.2)
		tween.tween_property(passenger, "position", Vector3(0.0, platform_top_y + 5.0, 90.0), 1.4)
		tween.tween_property(passenger, "position", Vector3(44.0, platform_top_y + 5.0, 90.0), 2.0)
		tween.tween_property(passenger, "position", Vector3(50.0, 0.0, 90.0), 2.0)
		tween.tween_property(passenger, "position", Vector3(72.0, 0.0, 110.0), 1.6)
	else:
		tween.tween_property(passenger, "position", Vector3(28.0, platform_top_y, 0.0), 1.2)
		tween.tween_property(passenger, "position", Vector3(42.0, 0.0, 0.0), 2.2)
		tween.tween_property(passenger, "position", Vector3(65.0, 0.0, 35.0), 1.6)
	tween.tween_callback(Callable(self, "_finish_alighting_passenger").bind(passenger))


func _finish_alighting_passenger(passenger: Node3D) -> void:
	if not is_instance_valid(passenger):
		return
	if is_instance_valid(_scene_root):
		passenger.reparent(_scene_root, true)
	passenger.remove_from_group("station_waiting_passengers")
	passenger.add_to_group("station_exited_passengers")
	passenger.set_meta("passenger_state", "left_station")


func _start_boarding_passenger(passenger: Node3D, coach: Node3D, side: float, door_z: float) -> void:
	var door_world := coach.to_global(Vector3(side * 1.12, 1.45, door_z))
	var tween := create_tween()
	tween.tween_property(passenger, "global_position", door_world, 1.2)
	tween.tween_callback(Callable(self, "_finish_boarding_passenger").bind(passenger, coach))


func _finish_boarding_passenger(passenger: Node3D, coach: Node3D) -> void:
	if not is_instance_valid(passenger) or not is_instance_valid(coach):
		return
	passenger.reparent(coach, true)
	passenger.remove_from_group("station_waiting_passengers")
	passenger.add_to_group("train_passengers")
	passenger.set_meta("passenger_state", "on_train")
	passenger.set_meta("transfer_in_progress", false)
	passenger.position = Vector3(randf_range(-0.55, 0.55), 0.84, randf_range(-7.0, 7.0))
	passenger.rotation = Vector3.ZERO


func _try_board_train() -> void:
	if not is_instance_valid(_player):
		return
	for state in _trains:
		if float(state["dwell"]) <= 0.0 or float(state["door_open_amount"]) < 0.9:
			continue
		var station_index := int(state["stopped_station"])
		var station: Dictionary = _stations[station_index]
		var station_root := _get_station_root(station)
		if station_root == null:
			continue
		var platform_local := station_root.to_local(_player.global_position)
		# Station platforms extend from 6.5 to 17.5 metres on each side.
		# Door proximity below is the final boarding gate.
		# Require Danny to be on one of the two raised platforms. Standing on
		# the tracks beside a carriage is deliberately not a boarding position.
		var on_island := absf(platform_local.x) <= 2.3
		var on_outer := platform_local.x >= 6.5 and platform_local.x <= 17.5
		if (not on_island and not on_outer) or absf(platform_local.z) > 82.0:
			continue
		var side: float = -1.0 if on_island else 1.0
		var platform_top_y := float(station_root.get_meta("platform_top_y", 1.37))
		if absf(platform_local.y - (platform_top_y + 0.78)) > 1.7:
			continue

		var best_car: Node3D = null
		var best_door_z := 0.0
		var best_distance := 9.0
		for coach_value in state["coaches"]:
			var coach := coach_value as Node3D
			if coach == null:
				continue
			for door_z in [-5.2, 5.2]:
				var door_world := coach.to_global(Vector3(side * 1.43, 2.05, float(door_z)))
				var horizontal_distance := Vector2(
					door_world.x - _player.global_position.x,
					door_world.z - _player.global_position.z
				).length()
				if horizontal_distance < best_distance and absf(door_world.y - _player.global_position.y) < 3.0:
					best_distance = horizontal_distance
					best_car = coach
					best_door_z = float(door_z)
		if best_car == null:
			continue

		_boarded_side = Vector2(side, 0.0)
		_boarded_door_z = best_door_z
		_boarded_station_name = str(station["name"])
		_boarded_train_root = state["root"] as Node3D
		_boarded_car = best_car
		_player.reparent(best_car, true)
		_player.position = Vector3(0.0, 1.78, best_door_z)
		_player.rotation = Vector3.ZERO
		_player.velocity = Vector3.ZERO
		_player.visible = true
		_player.set_physics_process(false)
		print("Danny boarded Mumbai Local through an open side door at %s." % _boarded_station_name)
		return
	print("Mumbai Local: stand on a station platform beside an open train door, then press E. Do not board from the tracks.")


func _try_exit_train() -> void:
	if not is_instance_valid(_player) or not is_instance_valid(_boarded_train_root):
		return
	var found_state: Dictionary = {}
	for state in _trains:
		if state["root"] == _boarded_train_root:
			found_state = state
			break
	if found_state.is_empty() or float(found_state["dwell"]) <= 0.0 or float(found_state["door_open_amount"]) < 0.9:
		print("Danny: wait until the train is stopped and its doors are open at the next station.")
		return
	var station_index := int(found_state["stopped_station"])
	var station: Dictionary = _stations[station_index]
	var station_root := _get_station_root(station)
	if station_root == null:
		push_warning("Mumbai Local: cannot find the station platform for Danny to exit.")
		return
	var platform_top_y := float(station_root.get_meta("platform_top_y", 1.37))
	var side := _boarded_side.x
	var exit_x := 0.0 if side < 0.0 else 12.0
	var local_exit := Vector3(exit_x, platform_top_y + 0.78, _boarded_door_z)
	var exit_transform := station_root.global_transform * Transform3D(Basis.IDENTITY, local_exit)
	_player.reparent(_scene_root, true)
	_player.global_transform = exit_transform
	_player.velocity = Vector3.ZERO
	_player.visible = true
	_player.set_physics_process(true)
	print("Danny exited onto the %s platform at %s station." % [("island" if side < 0.0 else "outer"), str(station["name"])])
	_boarded_car = null
	_boarded_train_root = null
	_boarded_station_name = ""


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
