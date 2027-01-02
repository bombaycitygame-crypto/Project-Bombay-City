extends Node3D

# PROJECT BOMBAY CITY - CONNECTED WORLD BLOCKOUT V2
# Godot 4.4 / 4.5. One unit = one metre.
# This is a procedural, scalable blockout: it creates the land, water,
# connected roads, district buildings, forest, airport, harbour and landmarks.
# It is not a finished AAA asset set; replace blockout meshes with art assets later.

const WORLD_BUILD_ID: String = "2027-01-01-BOMBAY-CITY-MASTER-MAP-V6"
const WORLD_WIDTH: float = 12500.0
const WORLD_DEPTH: float = 10000.0
const BUILDING_TARGET: int = 7000
const SMALL_STRUCTURE_TARGET: int = 3000
const FOREST_TREE_TARGET: int = 1200
const ROAD_Y: float = 0.07
const WATER_Y: float = -1.25
const DHARAVI_ALLEY_WIDTH: float = 5.0

var _rng := RandomNumberGenerator.new()
var _world_root: Node3D
var _camera_pivot: Node3D
var _game_camera: Camera3D
var _player_body: CharacterBody3D
var _camera_yaw: float = 0.0
var _camera_pitch: float = -0.20
var _camera_dragging: bool = false
var _camera_mode: int = 1
var _building_count: int = 0
var _small_structure_count: int = 0
var _land_polygons: Array[PackedVector2Array] = []
# Real road centerline segments are captured while building the street network.
# Rail overpasses are planned from exact intersections with these segments.
var _road_segments_for_rail: Array[Dictionary] = []
var _rail_bridge_intervals: Array[Dictionary] = []
var _cached_rail_route: PackedVector2Array = PackedVector2Array()
var _rail_track_offset_cache: Dictionary = {}
const RAIL_BASE_DECK_HEIGHT: float = 0.43
const RAIL_BRIDGE_DECK_HEIGHT: float = 9.0
const RAIL_RAMP_LENGTH: float = 145.0
const RAIL_BRIDGE_HALF_SPAN: float = 46.0

var _camera_modes: Array[Dictionary] = [
	{"name": "Close", "offset": Vector3(0.0, 2.6, 6.0), "pitch": -0.40, "fov": 68.0},
	{"name": "Third Person", "offset": Vector3(0.0, 3.4, 8.5), "pitch": -0.39, "fov": 72.0},
	{"name": "Wide", "offset": Vector3(0.0, 4.8, 12.5), "pitch": -0.38, "fov": 75.0},
	{"name": "Cinematic", "offset": Vector3(0.0, 7.0, 18.0), "pitch": -0.37, "fov": 78.0},
	{"name": "Local Overview", "offset": Vector3(0.0, 72.0, 0.1), "pitch": -1.52, "fov": 62.0}
]


func _ready() -> void:
	_rng.seed = 20261228
	build_world()
	call_deferred("_configure_existing_player_camera")


# CameraPivot is a child of Danny, so it follows his retained heading.
# Mouse drag remains a local orbit around Danny in _unhandled_input.

func build_world() -> void:
	if has_node("GeneratedBombayWorld"):
		return

	_road_segments_for_rail.clear()
	_rail_bridge_intervals.clear()
	_world_root = Node3D.new()
	_world_root.name = "GeneratedBombayWorld"
	add_child(_world_root)

	_setup_evening_environment()
	# Do not create ocean surfaces until the coastline is authored as a real
	# boundary. This prevents any water plane appearing inside the city blockout.
	_create_continuous_city_land_base()
	_create_landmasses()
	_create_danny_starting_ground()
	_create_district_roads()
	_create_district_grid_connectors()
	_create_interdistrict_roads_and_bridges()
	_create_transit_network()
	_create_district_buildings()
	_create_urban_fill_blocks()
	_create_additional_small_structures()
	_create_forest_reserve()
	_create_airport()
	_create_port_and_dockyard()
	_create_civic_landmarks_and_special_districts()
	_create_beaches_and_coastal_details()

	print("PROJECT BOMBAY CITY BUILD: " + WORLD_BUILD_ID)
	print("PROJECT BOMBAY CITY: connected world blockout generated.")
	print("Building placements: %d / %d target" % [_building_count, BUILDING_TARGET])
	print("Small-structure placements: %d / %d target" % [_small_structure_count, SMALL_STRUCTURE_TARGET])
	print("World design envelope: %.1f km x %.1f km = %.1f km2" % [WORLD_WIDTH / 1000.0, WORLD_DEPTH / 1000.0, WORLD_WIDTH * WORLD_DEPTH / 1000000.0])


# -----------------------------------------------------------------------------
# DISTRICT DATA
# Coordinates use X/Z. North is -Z, South is +Z, West is -X, East is +X.
# -----------------------------------------------------------------------------

func _district_specs() -> Array[Dictionary]:
	# Sixteen road-bounded neighbourhoods fill the reference-map urban footprint.
	# Each lot grid uses the exact same origin and spacing as its road grid.
	# Count total remains 7,000 so the build stays suitable for the target laptop.
	return [
		{"name": "North Mumbai", "center": Vector2(-3900, -3650), "size": Vector2(2500, 1100), "count": 556, "spacing": 34.0, "road_spacing": 130.0, "road_width": 9.0, "w_min": 12.0, "w_max": 27.0, "d_min": 11.0, "d_max": 24.0, "floors_min": 1, "floors_max": 8, "kind": "suburban"},
		{"name": "Borivali", "center": Vector2(-5200, -2700), "size": Vector2(1100, 900), "count": 300, "spacing": 34.0, "road_spacing": 120.0, "road_width": 8.0, "w_min": 12.0, "w_max": 26.0, "d_min": 11.0, "d_max": 23.0, "floors_min": 1, "floors_max": 7, "kind": "suburban"},
		{"name": "West Mumbai", "center": Vector2(-4550, -1550), "size": Vector2(1400, 1200), "count": 550, "spacing": 30.0, "road_spacing": 120.0, "road_width": 9.0, "w_min": 12.0, "w_max": 25.0, "d_min": 10.0, "d_max": 23.0, "floors_min": 2, "floors_max": 9, "kind": "residential"},
		{"name": "Andheri-Bandra", "center": Vector2(-3300, -1350), "size": Vector2(1000, 1250), "count": 400, "spacing": 30.0, "road_spacing": 110.0, "road_width": 8.0, "w_min": 12.0, "w_max": 27.0, "d_min": 11.0, "d_max": 24.0, "floors_min": 2, "floors_max": 10, "kind": "commercial"},
		{"name": "Film City", "center": Vector2(-2000, -3000), "size": Vector2(900, 650), "count": 150, "spacing": 30.0, "road_spacing": 90.0, "road_width": 8.0, "w_min": 12.0, "w_max": 28.0, "d_min": 12.0, "d_max": 25.0, "floors_min": 1, "floors_max": 4, "kind": "studio"},
		{"name": "Dharavi", "center": Vector2(-1800, -500), "size": Vector2(1350, 1000), "count": 900, "spacing": 22.0, "road_spacing": 75.0, "road_width": 5.0, "w_min": 7.0, "w_max": 15.0, "d_min": 7.0, "d_max": 16.0, "floors_min": 1, "floors_max": 4, "kind": "dharavi"},
		{"name": "Mahim-Sion", "center": Vector2(-2300, 700), "size": Vector2(1050, 1100), "count": 344, "spacing": 20.0, "road_spacing": 105.0, "road_width": 8.0, "w_min": 12.0, "w_max": 25.0, "d_min": 11.0, "d_max": 23.0, "floors_min": 2, "floors_max": 9, "kind": "residential"},
		{"name": "Central Mumbai", "center": Vector2(0, 360), "size": Vector2(2160, 2160), "count": 930, "spacing": 30.0, "road_spacing": 120.0, "road_width": 10.0, "w_min": 14.0, "w_max": 30.0, "d_min": 12.0, "d_max": 28.0, "floors_min": 3, "floors_max": 15, "kind": "commercial"},
		{"name": "Worli-Lower Parel", "center": Vector2(250, 1900), "size": Vector2(1300, 800), "count": 250, "spacing": 32.0, "road_spacing": 115.0, "road_width": 9.0, "w_min": 14.0, "w_max": 30.0, "d_min": 12.0, "d_max": 28.0, "floors_min": 3, "floors_max": 16, "kind": "commercial"},
		{"name": "South Mumbai", "center": Vector2(300, 3150), "size": Vector2(1600, 1450), "count": 550, "spacing": 34.0, "road_spacing": 125.0, "road_width": 9.0, "w_min": 16.0, "w_max": 34.0, "d_min": 14.0, "d_max": 30.0, "floors_min": 3, "floors_max": 18, "kind": "heritage_cbd"},
		{"name": "Colaba-Coastal", "center": Vector2(700, 4400), "size": Vector2(1000, 600), "count": 170, "spacing": 22.0, "road_spacing": 115.0, "road_width": 8.0, "w_min": 14.0, "w_max": 30.0, "d_min": 12.0, "d_max": 26.0, "floors_min": 2, "floors_max": 10, "kind": "heritage_cbd"},
		{"name": "East Mumbai", "center": Vector2(3700, 100), "size": Vector2(1750, 1950), "count": 550, "spacing": 34.0, "road_spacing": 125.0, "road_width": 9.0, "w_min": 13.0, "w_max": 32.0, "d_min": 12.0, "d_max": 30.0, "floors_min": 2, "floors_max": 13, "kind": "industrial_residential"},
		{"name": "Chembur-Harbour", "center": Vector2(4950, 1700), "size": Vector2(950, 1100), "count": 250, "spacing": 32.0, "road_spacing": 115.0, "road_width": 9.0, "w_min": 13.0, "w_max": 30.0, "d_min": 12.0, "d_max": 28.0, "floors_min": 2, "floors_max": 12, "kind": "industrial_residential"},
		{"name": "Navi Mumbai", "center": Vector2(4500, -2100), "size": Vector2(1700, 1100), "count": 450, "spacing": 36.0, "road_spacing": 130.0, "road_width": 10.0, "w_min": 15.0, "w_max": 34.0, "d_min": 14.0, "d_max": 30.0, "floors_min": 3, "floors_max": 15, "kind": "modern"},
		{"name": "Thane Extension", "center": Vector2(3100, -3300), "size": Vector2(1300, 850), "count": 250, "spacing": 34.0, "road_spacing": 120.0, "road_width": 8.0, "w_min": 13.0, "w_max": 28.0, "d_min": 12.0, "d_max": 24.0, "floors_min": 2, "floors_max": 10, "kind": "suburban"},
		{"name": "Eastern Expressway", "center": Vector2(4700, -3300), "size": Vector2(1400, 800), "count": 400, "spacing": 32.0, "road_spacing": 115.0, "road_width": 9.0, "w_min": 13.0, "w_max": 30.0, "d_min": 12.0, "d_max": 27.0, "floors_min": 2, "floors_max": 11, "kind": "modern"}
	]


func get_world_map_districts() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for spec in _district_specs():
		result.append({
			"name": str(spec["name"]),
			"center": spec["center"],
			"size": spec["size"],
			"spacing": float(spec["spacing"]),
			"road_spacing": float(spec["road_spacing"]),
			"road_width": float(spec["road_width"]),
			"color": _district_map_color(str(spec["kind"]))
		})
	return result


func _create_urban_fill_blocks() -> void:
	# Fill unused spaces between the named district lots with low-rise Mumbai
	# neighbourhoods, while leaving the wildlife reserve and airport/port pads.
	var fill_root := Node3D.new()
	fill_root.name = "Connected_Urban_Fill_Neighbourhoods"
	_world_root.add_child(fill_root)
	var fill_zones: Array[Dictionary] = [
		{"name": "West_Suburban_Fill", "center": Vector2(-5650.0, -900.0), "size": Vector2(650.0, 1350.0), "spacing": 36.0},
		{"name": "West_North_Residential_Fill", "center": Vector2(-5000.0, -4100.0), "size": Vector2(700.0, 520.0), "spacing": 40.0},
		{"name": "West_Central_Residential_Fill", "center": Vector2(-3100.0, 250.0), "size": Vector2(580.0, 620.0), "spacing": 35.0},
		{"name": "Mahim_Central_Fill", "center": Vector2(-1250.0, 750.0), "size": Vector2(420.0, 520.0), "spacing": 30.0},
		{"name": "Central_Worli_Fill", "center": Vector2(950.0, 1950.0), "size": Vector2(620.0, 650.0), "spacing": 34.0},
		{"name": "Central_East_Fill", "center": Vector2(2050.0, 900.0), "size": Vector2(520.0, 780.0), "spacing": 32.0},
		{"name": "East_Chembur_Fill", "center": Vector2(5550.0, 900.0), "size": Vector2(520.0, 700.0), "spacing": 38.0},
		{"name": "Thane_North_Fill", "center": Vector2(4800.0, -3900.0), "size": Vector2(600.0, 300.0), "spacing": 38.0},
		{"name": "Navi_East_Fill", "center": Vector2(5900.0, -1800.0), "size": Vector2(250.0, 850.0), "spacing": 40.0},
		{"name": "South_Coastal_Fill", "center": Vector2(1050.0, 3800.0), "size": Vector2(520.0, 520.0), "spacing": 36.0}
	]
	var fill_count := 0
	for zone in fill_zones:
		fill_count += _create_urban_fill_zone(fill_root, zone)
	print("Urban infill lots created: %d" % fill_count)


func _create_urban_fill_zone(parent: Node3D, zone: Dictionary) -> int:
	var zone_root := Node3D.new()
	zone_root.name = str(zone["name"])
	parent.add_child(zone_root)
	var center: Vector2 = zone["center"]
	var dimensions: Vector2 = zone["size"]
	var spacing := float(zone["spacing"])
	var body_transforms: Array[Transform3D] = []
	var body_colors: Array[Color] = []
	var roof_transforms: Array[Transform3D] = []
	var roof_colors: Array[Color] = []
	var windows: Array[Transform3D] = []
	var window_colors: Array[Color] = []
	var doors: Array[Transform3D] = []
	var door_colors: Array[Color] = []
	var collision_faces := PackedVector3Array()
	var columns := int(floor(dimensions.x / spacing))
	var rows := int(floor(dimensions.y / spacing))
	for row in range(rows):
		for column in range(columns):
			var x := center.x - dimensions.x * 0.5 + (float(column) + 0.5) * spacing
			var z := center.y - dimensions.y * 0.5 + (float(row) + 0.5) * spacing
			if _near_major_road(x, z, 12.0):
				continue
			if _near_railway_corridor(x, z, 105.0):
				continue
			if _is_reserved_civic_lot(x, z):
				continue
			var width := _rng.randf_range(12.0, minf(24.0, spacing * 0.78))
			var depth := _rng.randf_range(10.0, minf(22.0, spacing * 0.78))
			var floors := _rng.randi_range(1, 5)
			var height := float(floors) * 3.1
			var body_size := Vector3(width, height, depth)
			var body_pos := Vector3(x, height * 0.5, z)
			var roof_size := Vector3(width + 0.6, 0.35, depth + 0.6)
			var roof_pos := Vector3(x, height + 0.175, z)
			var tint := _rng.randi_range(0, 3)
			var colours: Array[Color] = [Color(0.68, 0.62, 0.53), Color(0.76, 0.73, 0.65), Color(0.60, 0.66, 0.65), Color(0.81, 0.75, 0.64)]
			body_transforms.append(_scaled_transform(body_pos, body_size))
			body_colors.append(colours[tint])
			roof_transforms.append(_scaled_transform(roof_pos, roof_size))
			roof_colors.append(Color(0.27, 0.29, 0.30))
			doors.append(_scaled_transform(Vector3(x, 1.1, z + depth * 0.5 + 0.08), Vector3(minf(1.7, width * 0.18), 2.2, 0.14)))
			door_colors.append(Color(0.22, 0.13, 0.08))
			for side in [-1.0, 1.0]:
				windows.append(_scaled_transform(Vector3(x + side * width * 0.23, 2.0, z + depth * 0.5 + 0.09), Vector3(1.4, 1.0, 0.12)))
				window_colors.append(Color(0.07, 0.23, 0.32))
			_append_box_faces(collision_faces, body_pos, body_size)
			_append_box_faces(collision_faces, roof_pos, roof_size)
	_add_colored_multimesh(zone_root, "Infill_Buildings", body_transforms, body_colors, center, dimensions, 24.0)
	_add_colored_multimesh(zone_root, "Infill_Roofs", roof_transforms, roof_colors, center, dimensions, 24.0)
	_add_colored_multimesh(zone_root, "Infill_Windows", windows, window_colors, center, dimensions, 24.0)
	_add_colored_multimesh(zone_root, "Infill_Doors", doors, door_colors, center, dimensions, 24.0)
	_add_concave_collision(zone_root, "Infill_Building_Collisions", collision_faces)
	return body_transforms.size()


func _create_ground_detail_fill() -> void:
	# Subdivide the world ground into subtle varied neighbourhood surfaces so
	# the overview's empty green base does not dominate between districts.
	var ground_root := Node3D.new()
	ground_root.name = "Urban_Ground_Detail"
	_world_root.add_child(ground_root)
	var colours: Array[Color] = [
		Color(0.30, 0.36, 0.29), Color(0.32, 0.37, 0.30),
		Color(0.34, 0.38, 0.31), Color(0.29, 0.35, 0.28)
	]
	for x_index in range(25):
		for z_index in range(20):
			var x := -6000.0 + float(x_index) * 500.0
			var z := -4750.0 + float(z_index) * 500.0
			if _point_inside_forest_reserve(Vector2(x, z)) or _point_in_airport_or_port(Vector2(x, z)):
				continue
			var patch := MeshInstance3D.new()
			patch.name = "District_Ground_Patch"
			var mesh := PlaneMesh.new()
			mesh.size = Vector2(500.0, 500.0)
			patch.mesh = mesh
			patch.position = Vector3(x + 250.0, 0.004, z + 250.0)
			patch.material_override = _make_material(colours[(x_index + z_index) % colours.size()], 1.0, 0.0)
			ground_root.add_child(patch)


func _point_inside_forest_reserve(point: Vector2) -> bool:
	return point.x < -3200.0 and point.y > 1050.0 and point.y < 4900.0 and point.x > -6200.0


func _point_in_airport_or_port(point: Vector2) -> bool:
	var airport := point.x > -1250.0 and point.x < 2300.0 and point.y > -4300.0 and point.y < -1900.0
	var port := point.x > 3900.0 and point.x < 5600.0 and point.y > 1950.0 and point.y < 2700.0
	return airport or port


func _district_map_color(kind: String) -> Color:
	match kind:
		"dharavi":
			return Color(0.10, 0.34, 0.60, 0.88)
		"commercial":
			return Color(0.62, 0.47, 0.30, 0.82)
		"heritage_cbd":
			return Color(0.68, 0.52, 0.34, 0.84)
		"industrial_residential":
			return Color(0.47, 0.52, 0.48, 0.84)
		"modern":
			return Color(0.35, 0.52, 0.58, 0.84)
		"studio":
			return Color(0.35, 0.49, 0.35, 0.80)
		_:
			return Color(0.43, 0.53, 0.38, 0.82)


func get_world_map_landmasses() -> Array[Dictionary]:
	return [
		{"name": "West_North_Mumbai_Land", "points": PackedVector2Array([Vector2(-6150, -4650), Vector2(-3600, -4850), Vector2(-2350, -4450), Vector2(-1550, -3500), Vector2(-1450, -2200), Vector2(-1050, -1000), Vector2(-1150, 250), Vector2(-2250, 1350), Vector2(-4400, 1550), Vector2(-5900, 700), Vector2(-6200, -1800)]), "color": Color(0.28, 0.40, 0.27)},
		{"name": "Central_South_Mumbai_Land", "points": PackedVector2Array([Vector2(-1350, -1150), Vector2(1750, -1250), Vector2(2050, -550), Vector2(1900, 650), Vector2(2250, 2050), Vector2(1500, 4400), Vector2(650, 4850), Vector2(-600, 4650), Vector2(-1650, 3450), Vector2(-1900, 1550), Vector2(-1350, 250)]), "color": Color(0.36, 0.42, 0.32)},
		{"name": "East_Navi_Thane_Land", "points": PackedVector2Array([Vector2(2250, -4050), Vector2(5900, -3900), Vector2(6200, -2450), Vector2(6200, -700), Vector2(6100, 1500), Vector2(5300, 3400), Vector2(3450, 3750), Vector2(2250, 2600), Vector2(2050, 1000), Vector2(2350, -900)]), "color": Color(0.34, 0.42, 0.32)},
		{"name": "Airport_Island", "points": PackedVector2Array([Vector2(-1050, -4300), Vector2(1900, -4300), Vector2(2300, -3450), Vector2(1900, -2450), Vector2(1050, -1900), Vector2(-550, -2050), Vector2(-1250, -3150)]), "color": Color(0.34, 0.40, 0.30)},
		{"name": "Bombay_Wildlife_Forest_Island", "points": PackedVector2Array([Vector2(-6200, 1300), Vector2(-3200, 1050), Vector2(-2400, 1950), Vector2(-2550, 3800), Vector2(-3450, 4850), Vector2(-5350, 4900), Vector2(-6200, 3650)]), "color": Color(0.12, 0.31, 0.15)},
		{"name": "Harbour_Islet", "points": PackedVector2Array([Vector2(600, 4850), Vector2(1500, 4780), Vector2(1900, 4900), Vector2(1600, 4950), Vector2(750, 4950)]), "color": Color(0.30, 0.40, 0.30)}
	]


func _create_ocean() -> void:
	# Intentionally disabled in the current blockout. The final sea must be
	# generated from an authored shoreline polygon, never as an overlay below
	# urban lots. Small authored lakes remain separate park/forest features.
	return


func _add_water_patch(patch_name: String, world_position: Vector3, dimensions: Vector3, water_color: Color) -> void:
	var ocean := MeshInstance3D.new()
	ocean.name = patch_name
	var ocean_mesh := BoxMesh.new()
	ocean_mesh.size = dimensions
	ocean.mesh = ocean_mesh
	ocean.position = world_position
	ocean.material_override = _make_material(water_color, 0.22, 0.18)
	_world_root.add_child(ocean)


func _create_continuous_city_land_base() -> void:
	# A single continuous, opaque, walkable ground plane spans the full city.
	# District terrain polygons and streets are layered above this surface.
	var land_body := StaticBody3D.new()
	land_body.name = "Continuous_City_Land_Base"
	# Continuous collision floor sits just below the visible grass.
	land_body.position = Vector3(0.0, -0.20, 0.0)
	land_body.collision_layer = 1
	land_body.collision_mask = 1
	_world_root.add_child(land_body)

	var land_shape := BoxShape3D.new()
	land_shape.size = Vector3(WORLD_WIDTH, 0.50, WORLD_DEPTH)
	var land_collision := CollisionShape3D.new()
	land_collision.shape = land_shape
	land_body.add_child(land_collision)

	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(WORLD_WIDTH, WORLD_DEPTH)
	var ground_visual := MeshInstance3D.new()
	ground_visual.name = "Continuous_City_Ground_Visual"
	ground_visual.mesh = ground_mesh
	ground_visual.position = Vector3(0.0, 0.002, 0.0)
	ground_visual.material_override = _make_material(Color(0.27, 0.34, 0.24), 1.0, 0.0)
	_world_root.add_child(ground_visual)
	_create_ground_detail_fill()


func _create_landmasses() -> void:
	for landmass in get_world_map_landmasses():
		_add_land_polygon(str(landmass["name"]), landmass["points"], landmass["color"])


func _add_land_polygon(polygon_name: String, points: PackedVector2Array, land_color: Color) -> void:
	var indices := Geometry2D.triangulate_polygon(points)
	if indices.is_empty():
		push_warning("Could not triangulate land polygon: " + polygon_name)
		return

	_land_polygons.append(points)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var collision_faces := PackedVector3Array()

	for i in range(0, indices.size(), 3):
		var a := Vector3(points[indices[i]].x, 0.0, points[indices[i]].y)
		var b := Vector3(points[indices[i + 1]].x, 0.0, points[indices[i + 1]].y)
		var c := Vector3(points[indices[i + 2]].x, 0.0, points[indices[i + 2]].y)
		if (b - a).cross(c - a).y < 0.0:
			var swap_point := b
			b = c
			c = swap_point
		surface.set_normal(Vector3.UP)
		surface.add_vertex(a)
		surface.set_normal(Vector3.UP)
		surface.add_vertex(b)
		surface.set_normal(Vector3.UP)
		surface.add_vertex(c)
		collision_faces.append(a)
		collision_faces.append(b)
		collision_faces.append(c)

	var land_mesh := surface.commit()
	var land_body := StaticBody3D.new()
	land_body.name = polygon_name + "_Collision"
	_world_root.add_child(land_body)
	var land_collision := CollisionShape3D.new()
	var land_shape := ConcavePolygonShape3D.new()
	land_shape.set_faces(collision_faces)
	land_collision.shape = land_shape
	land_body.add_child(land_collision)

	var land_visual := MeshInstance3D.new()
	land_visual.name = polygon_name + "_Visual"
	land_visual.mesh = land_mesh
	land_visual.material_override = _make_material(land_color, 1.0, 0.0)
	_world_root.add_child(land_visual)


# -----------------------------------------------------------------------------
# DISTRICT ROAD GRIDS AND INTER-DISTRICT CONNECTORS
# -----------------------------------------------------------------------------

func _create_district_roads() -> void:
	for spec in _district_specs():
		var center: Vector2 = spec["center"]
		var size: Vector2 = spec["size"]
		var spacing: float = float(spec["road_spacing"])
		var width: float = float(spec["road_width"])
		var min_x := center.x - size.x * 0.5
		var max_x := center.x + size.x * 0.5
		var min_z := center.y - size.y * 0.5
		var max_z := center.y + size.y * 0.5
		var district_tag := str(spec["name"]).replace(" ", "_")
		var is_central := str(spec["name"]) == "Central Mumbai"

		# Road grid and building lots share the same district origin and spacing.
		# The two central avenues are widened and marked on the exact grid axes.
		var x := min_x
		var road_index := 0
		while x <= max_x + 0.01:
			var primary_axis := is_central and absf(x) < 0.01
			var segment_width := maxf(width, 22.0) if primary_axis else width
			_add_road_segment(_world_root, Vector2(x, min_z), Vector2(x, max_z), segment_width, ROAD_Y, district_tag + "_North_South_Road_" + str(road_index), Color(0.075, 0.085, 0.095) if primary_axis else Color(0.105, 0.115, 0.125), primary_axis, false)
			x += spacing
			road_index += 1

		var z := min_z
		road_index = 0
		while z <= max_z + 0.01:
			var primary_axis := is_central and absf(z) < 0.01
			var segment_width := maxf(width, 22.0) if primary_axis else width
			_add_road_segment(_world_root, Vector2(min_x, z), Vector2(max_x, z), segment_width, ROAD_Y, district_tag + "_East_West_Road_" + str(road_index), Color(0.075, 0.085, 0.095) if primary_axis else Color(0.105, 0.115, 0.125), primary_axis, false)
			z += spacing
			road_index += 1


# A clear, visible street junction around Danny so the first playable view
# immediately shows roads instead of an empty-looking starting patch.
func _create_spawn_neighbourhood_roads() -> void:
	_add_road_path(
		"Danny_Central_Avenue_East_West",
		PackedVector2Array([Vector2(-420.0, 0.0), Vector2(420.0, 0.0)]),
		16.0, ROAD_Y, Color(0.075, 0.085, 0.095), true, false
	)
	_add_road_path(
		"Danny_Central_Avenue_North_South",
		PackedVector2Array([Vector2(0.0, -420.0), Vector2(0.0, 420.0)]),
		16.0, ROAD_Y + 0.01, Color(0.075, 0.085, 0.095), true, false
	)
	_add_road_path(
		"Danny_Central_Street_North",
		PackedVector2Array([Vector2(-320.0, -150.0), Vector2(320.0, -150.0)]),
		10.0, ROAD_Y, Color(0.11, 0.12, 0.13), false, false
	)
	_add_road_path(
		"Danny_Central_Street_South",
		PackedVector2Array([Vector2(-320.0, 150.0), Vector2(320.0, 150.0)]),
		10.0, ROAD_Y, Color(0.11, 0.12, 0.13), false, false
	)


func _create_district_grid_connectors() -> void:
	_connect_district_grid_pair("Borivali", "North Mumbai")
	_connect_district_grid_pair("Borivali", "West Mumbai")
	_connect_district_grid_pair("North Mumbai", "Film City")
	_connect_district_grid_pair("North Mumbai", "Thane Extension")
	_connect_district_grid_pair("West Mumbai", "Andheri-Bandra")
	_connect_district_grid_pair("Andheri-Bandra", "Dharavi")
	_connect_district_grid_pair("Andheri-Bandra", "Mahim-Sion")
	_connect_district_grid_pair("Film City", "Dharavi")
	_connect_district_grid_pair("Dharavi", "Mahim-Sion")
	_connect_district_grid_pair("Dharavi", "Central Mumbai")
	_connect_district_grid_pair("Mahim-Sion", "Central Mumbai")
	_connect_district_grid_pair("Central Mumbai", "Worli-Lower Parel")
	_connect_district_grid_pair("Worli-Lower Parel", "South Mumbai")
	_connect_district_grid_pair("South Mumbai", "Colaba-Coastal")
	_connect_district_grid_pair("Central Mumbai", "East Mumbai")
	_connect_district_grid_pair("East Mumbai", "Chembur-Harbour")
	_connect_district_grid_pair("East Mumbai", "Navi Mumbai")
	_connect_district_grid_pair("Chembur-Harbour", "South Mumbai")
	_connect_district_grid_pair("Navi Mumbai", "Thane Extension")
	_connect_district_grid_pair("Navi Mumbai", "Eastern Expressway")
	_connect_district_grid_pair("Thane Extension", "Eastern Expressway")


func _connect_district_grid_pair(first_name: String, second_name: String) -> void:
	var first_spec := _district_spec_by_name(first_name)
	var second_spec := _district_spec_by_name(second_name)
	if first_spec.is_empty() or second_spec.is_empty():
		push_warning("Missing district for connector: " + first_name + " / " + second_name)
		return
	var first_center: Vector2 = first_spec["center"]
	var second_center: Vector2 = second_spec["center"]
	var start := _nearest_district_grid_intersection(first_spec, second_center)
	var finish := _nearest_district_grid_intersection(second_spec, first_center)
	if start.distance_to(finish) < 1.0:
		return
	var road_name := "Grid_Link_" + first_name.replace(" ", "_") + "_to_" + second_name.replace(" ", "_")
	# Keep the connector orthogonal: it leaves the first real grid intersection
	# along its street, turns once, then enters the second district on its street.
	var corner := Vector2(finish.x, start.y)
	var route := PackedVector2Array([start])
	if start.distance_to(corner) >= 1.0 and corner.distance_to(finish) >= 1.0:
		route.append(corner)
	if route[route.size() - 1].distance_to(finish) >= 1.0:
		route.append(finish)
	if route.size() >= 2:
		_add_road_path(road_name, route, 16.0, ROAD_Y, Color(0.085, 0.095, 0.105), true, false)


func _is_reserved_civic_lot(x: float, z: float) -> bool:
	# Keep dedicated commercial and industrial landmarks free of random lot
	# placement so the large destinations have clear footprints and access.
	var reserved_areas: Array[Dictionary] = [
		{"center": Vector2(-4200.0, -1185.0), "half": Vector2(64.0, 76.0)},
		{"center": Vector2(1020.0, 1020.0), "half": Vector2(68.0, 78.0)},
		{"center": Vector2(345.0, 2470.0), "half": Vector2(62.0, 72.0)},
		{"center": Vector2(4450.0, 100.0), "half": Vector2(104.0, 78.0)},
		{"center": Vector2(4885.0, -1935.0), "half": Vector2(66.0, 76.0)},
		{"center": Vector2(3110.0, -3185.0), "half": Vector2(62.0, 72.0)},
		{"center": Vector2(0.0, 220.0), "half": Vector2(190.0, 190.0)}
	]
	for area in reserved_areas:
		var area_center: Vector2 = area["center"]
		var half_size: Vector2 = area["half"]
		if absf(x - area_center.x) <= half_size.x and absf(z - area_center.y) <= half_size.y:
			return true
	return false


func _district_spec_by_name(district_name: String) -> Dictionary:
	for spec in _district_specs():
		if str(spec["name"]) == district_name:
			return spec
	return {}


func _nearest_district_grid_intersection(spec: Dictionary, target: Vector2) -> Vector2:
	var center: Vector2 = spec["center"]
	var size: Vector2 = spec["size"]
	var spacing: float = float(spec["road_spacing"])
	var min_x := center.x - size.x * 0.5
	var min_z := center.y - size.y * 0.5
	var max_column := int(floor(size.x / spacing))
	var max_row := int(floor(size.y / spacing))
	var column := clampi(roundi((target.x - min_x) / spacing), 0, max_column)
	var row := clampi(roundi((target.y - min_z) / spacing), 0, max_row)
	return Vector2(min_x + float(column) * spacing, min_z + float(row) * spacing)


func _create_interdistrict_roads_and_bridges() -> void:
	_add_road_path("Bombay_Outer_Expressway", PackedVector2Array([
		Vector2(-5000, -1200), Vector2(-4500, -2500), Vector2(-3400, -3900),
		Vector2(-1800, -3900), Vector2(100, -3800), Vector2(1500, -3400),
		Vector2(3000, -3300), Vector2(4700, -2500), Vector2(5200, -800),
		Vector2(5000, 900), Vector2(3900, 2600), Vector2(2100, 3500),
		Vector2(500, 3900), Vector2(-1200, 3000), Vector2(-2200, 1200),
		Vector2(-3500, 300), Vector2(-5000, -1200)
	]), 28.0, 0.12, Color(0.065, 0.075, 0.085), true, true)

	_add_road_path("West_Central_Arterial", PackedVector2Array([
		Vector2(-5000, -900), Vector2(-3650, -700), Vector2(-2600, -500),
		Vector2(-1500, -350), Vector2(-850, -250), Vector2(150, -150)
	]), 20.0, ROAD_Y, Color(0.09, 0.10, 0.11), true, false)

	_add_road_path("Central_East_Harbour_Bridge", PackedVector2Array([
		Vector2(850, 300), Vector2(1550, 250), Vector2(2350, 250), Vector2(3100, 180)
	]), 24.0, 0.12, Color(0.085, 0.095, 0.105), true, true)

	_add_road_path("Airport_Link", PackedVector2Array([
		Vector2(-800, -1100), Vector2(-650, -1850), Vector2(100, -2450), Vector2(950, -2850)
	]), 18.0, ROAD_Y, Color(0.09, 0.10, 0.11), true, false)

	_add_road_path("North_East_Connector", PackedVector2Array([
		Vector2(-3100, -3900), Vector2(-1800, -4300), Vector2(0, -4300),
		Vector2(1800, -4100), Vector2(3000, -3450), Vector2(4200, -2850)
	]), 22.0, 0.12, Color(0.075, 0.085, 0.095), true, true)

	_add_road_path("South_Mumbai_Boulevard", PackedVector2Array([
		Vector2(-300, 900), Vector2(350, 1650), Vector2(650, 2500),
		Vector2(450, 3450), Vector2(100, 4300)
	]), 18.0, ROAD_Y, Color(0.09, 0.10, 0.11), true, false)

	_add_road_path("East_Port_Connector", PackedVector2Array([
		Vector2(4200, 150), Vector2(4850, 950), Vector2(4750, 1850), Vector2(4200, 2700)
	]), 20.0, ROAD_Y, Color(0.075, 0.085, 0.095), true, false)

	_add_road_path("Wildlife_Forest_Access_Bridge", PackedVector2Array([
		Vector2(-5000, 1000), Vector2(-4950, 1450), Vector2(-4800, 1850)
	]), 14.0, 0.12, Color(0.10, 0.11, 0.12), true, true)

	_add_road_path("West_Coastal_Road", PackedVector2Array([
		Vector2(-5850, -2500), Vector2(-5700, -1200), Vector2(-5550, 100),
		Vector2(-5100, 1100), Vector2(-4300, 1600)
	]), 16.0, ROAD_Y, Color(0.09, 0.10, 0.11), true, false)


	_add_road_path("Borivali_North_Link", PackedVector2Array([
		Vector2(-5600, -2800), Vector2(-5200, -2850), Vector2(-4800, -3300), Vector2(-4200, -3750), Vector2(-3500, -3650)
	]), 18.0, ROAD_Y, Color(0.075, 0.085, 0.095), true, false)

	_add_road_path("Western_Suburban_Arterial", PackedVector2Array([
		Vector2(-5300, -1650), Vector2(-4550, -1550), Vector2(-3900, -1450), Vector2(-3300, -1350), Vector2(-2750, -800), Vector2(-2200, 100), Vector2(-1500, 400)
	]), 20.0, ROAD_Y, Color(0.075, 0.085, 0.095), true, false)

	_add_road_path("Central_Worli_South_Connector", PackedVector2Array([
		Vector2(250, 1050), Vector2(250, 1500), Vector2(250, 1900), Vector2(300, 2450), Vector2(300, 3150), Vector2(700, 4400)
	]), 18.0, ROAD_Y, Color(0.075, 0.085, 0.095), true, false)

	_add_road_path("Eastern_Expressway_Arterial", PackedVector2Array([
		Vector2(3100, -3600), Vector2(4000, -3500), Vector2(4700, -3300), Vector2(5050, -2650), Vector2(4700, -2050), Vector2(4200, -1200), Vector2(3900, 100), Vector2(4950, 1700), Vector2(4550, 2500)
	]), 22.0, ROAD_Y, Color(0.075, 0.085, 0.095), true, false)


func _add_road_path(road_name: String, points: PackedVector2Array, width: float, height: float, road_color: Color, add_marking: bool, is_bridge: bool = false) -> void:
	for i in range(points.size() - 1):
		for piece in _clip_road_segment_around_stations(points[i], points[i + 1], width * 0.5 + 3.0):
			_add_road_segment(_world_root, piece["start"], piece["finish"], width, height, road_name, road_color, add_marking, is_bridge)
	for point in points:
		if not _near_station_precinct(point, width * 0.5 + 3.0):
			_add_road_junction_disc(road_name + "_Junction", point, width, height, road_color)


func _clip_road_segment_around_stations(start: Vector2, finish: Vector2, clearance: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var route: PackedVector2Array = get_world_rail_routes()[0]["points"]
	var delta := finish - start
	var blocked: Array[Vector2] = []
	for station in get_world_rail_stations():
		var station_position: Vector2 = station["position"]
		var route_index := int(station["route_index"])
		var before := route[maxi(0, route_index - 1)]
		var after := route[mini(route_index + 1, route.size() - 1)]
		if route_index == 0:
			before = route[route.size() - 2]
		var axis := (after - before).normalized()
		var lateral := Vector2(-axis.y, axis.x)
		var local_start := start - station_position
		var t0 := 0.0
		var t1 := 1.0
		for item in [
			{"origin": local_start.dot(axis), "delta": delta.dot(axis), "half": 112.0 + clearance},
			{"origin": local_start.dot(lateral), "delta": delta.dot(lateral), "half": 82.0 + clearance}
		]:
			var origin := float(item["origin"])
			var change := float(item["delta"])
			var half_extent := float(item["half"])
			if absf(change) < 0.0001:
				if absf(origin) > half_extent:
					t0 = 1.0
					t1 = 0.0
					break
			else:
				var a := (-half_extent - origin) / change
				var b := (half_extent - origin) / change
				t0 = maxf(t0, minf(a, b))
				t1 = minf(t1, maxf(a, b))
		if t0 < t1 and t1 > 0.0 and t0 < 1.0:
			blocked.append(Vector2(clampf(t0, 0.0, 1.0), clampf(t1, 0.0, 1.0)))
	if blocked.is_empty():
		result.append({"start": start, "finish": finish})
		return result
	blocked.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var merged: Array[Vector2] = []
	for interval in blocked:
		if merged.is_empty() or interval.x > merged[merged.size() - 1].y:
			merged.append(interval)
		else:
			var prior := merged[merged.size() - 1]
			merged[merged.size() - 1] = Vector2(prior.x, maxf(prior.y, interval.y))
	var cursor := 0.0
	for interval in merged:
		if interval.x > cursor + 0.0001:
			result.append({"start": start.lerp(finish, cursor), "finish": start.lerp(finish, interval.x)})
		cursor = maxf(cursor, interval.y)
	if cursor < 0.9999:
		result.append({"start": start.lerp(finish, cursor), "finish": finish})
	return result


func _add_road_junction_disc(road_name: String, point: Vector2, width: float, height: float, road_color: Color) -> void:
	var junction_body := StaticBody3D.new()
	junction_body.name = road_name + "_Surface"
	junction_body.position = Vector3(point.x, height, point.y)
	_world_root.add_child(junction_body)
	var junction_mesh := CylinderMesh.new()
	junction_mesh.top_radius = width * 0.5
	junction_mesh.bottom_radius = width * 0.5
	junction_mesh.height = 0.12
	junction_mesh.radial_segments = 20
	var junction_visual := MeshInstance3D.new()
	junction_visual.name = "Road_Junction_Surface"
	junction_visual.mesh = junction_mesh
	junction_visual.material_override = _make_material(road_color, 0.96, 0.0)
	junction_body.add_child(junction_visual)
	var junction_collision := CollisionShape3D.new()
	var junction_shape := CylinderShape3D.new()
	junction_shape.radius = width * 0.5
	junction_shape.height = 0.12
	junction_collision.shape = junction_shape
	junction_body.add_child(junction_collision)


func _add_road_segment(parent: Node3D, start: Vector2, finish: Vector2, width: float, height: float, road_name: String, road_color: Color, add_marking: bool, is_bridge: bool) -> void:
	var delta := finish - start
	var length := delta.length()
	if length < 1.0:
		return
	# Keep a source-of-truth road graph for rail crossing detection and lot clearance.
	if parent == _world_root and width >= 5.0 and not _near_station_precinct((start + finish) * 0.5, width * 0.5 + 3.0):
		_road_segments_for_rail.append({
			"start": start,
			"finish": finish,
			"width": width,
			"height": height,
			"name": road_name,
			"is_bridge": is_bridge
		})
	var midpoint := (start + finish) * 0.5
	var yaw := atan2(delta.x, delta.y)

	# Each road segment has matching visible geometry and a walkable/driveable collider.
	var road_body := StaticBody3D.new()
	road_body.name = road_name + "_Segment_" + str(roundi(start.x)) + "_" + str(roundi(start.y)) + "_to_" + str(roundi(finish.x)) + "_" + str(roundi(finish.y))
	road_body.position = Vector3(midpoint.x, height, midpoint.y)
	road_body.rotation.y = yaw
	parent.add_child(road_body)

	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(width, 0.12, length)
	var road_visual := MeshInstance3D.new()
	road_visual.name = "Road_Surface"
	road_visual.mesh = road_mesh
	road_visual.material_override = _make_material(road_color, 0.96, 0.0)
	road_body.add_child(road_visual)

	var road_collision := CollisionShape3D.new()
	var road_shape := BoxShape3D.new()
	road_shape.size = Vector3(width, 0.12, length)
	road_collision.shape = road_shape
	road_body.add_child(road_collision)
	road_body.collision_layer = 1
	road_body.collision_mask = 1

	# Raised footpaths create a clear street edge on larger urban roads.
	if width >= 8.0:
		for side in [-1.0, 1.0]:
			var footpath_mesh := BoxMesh.new()
			footpath_mesh.size = Vector3(2.8, 0.16, length)
			var footpath := MeshInstance3D.new()
			footpath.name = "Concrete_Footpath"
			footpath.mesh = footpath_mesh
			footpath.position = Vector3(side * (width * 0.5 + 1.42), 0.005, 0.0)
			footpath.material_override = _make_material(Color(0.39, 0.40, 0.39), 0.98, 0.0)
			road_body.add_child(footpath)

	if add_marking and width >= 14.0:
		var stripe_mesh := BoxMesh.new()
		stripe_mesh.size = Vector3(0.22, 0.025, length * 0.84)
		var stripe := MeshInstance3D.new()
		stripe.name = "Centre_Lane_Marking"
		stripe.mesh = stripe_mesh
		stripe.position = Vector3(0.0, 0.073, 0.0)
		stripe.material_override = _make_material(Color(0.95, 0.78, 0.28), 0.8, 0.0)
		road_body.add_child(stripe)

	if is_bridge:
		for side in [-1.0, 1.0]:
			var rail_mesh := BoxMesh.new()
			rail_mesh.size = Vector3(0.32, 1.25, length)
			var rail := MeshInstance3D.new()
			rail.name = "Bridge_Safety_Rail"
			rail.mesh = rail_mesh
			rail.position = Vector3(side * (width * 0.5 - 0.16), 0.68, 0.0)
			rail.material_override = _make_material(Color(0.48, 0.50, 0.51), 0.65, 0.25)
			road_body.add_child(rail)


# -----------------------------------------------------------------------------
# BUILDINGS: varied district silhouettes, windows, doors and balconies
# -----------------------------------------------------------------------------

func _create_district_buildings() -> void:
	for spec in _district_specs():
		_create_one_district_buildings(spec)
	print("Actual district building placements: %d / %d requested." % [_building_count, BUILDING_TARGET])
	if _building_count < BUILDING_TARGET:
		push_warning("Building target not reached. Expand lot areas or add more districts before claiming 7,000 buildings.")


func _create_one_district_buildings(spec: Dictionary) -> void:
	var district_root := Node3D.new()
	district_root.name = "District_" + str(spec["name"]).replace(" ", "_")
	_world_root.add_child(district_root)

	var center: Vector2 = spec["center"]
	var size: Vector2 = spec["size"]
	var spacing: float = float(spec["spacing"])
	var road_spacing: float = float(spec["road_spacing"])
	var road_width: float = float(spec["road_width"])
	var min_x := center.x - size.x * 0.5
	var min_z := center.y - size.y * 0.5
	var max_x := center.x + size.x * 0.5
	var max_z := center.y + size.y * 0.5
	var setback := maxf(road_width * 0.5 + 4.0, 24.0 if str(spec["name"]) != "Dharavi" else 12.0)
	var candidates: Array[Vector2] = []

	# Build lots inside each road-bounded city block. Lot centres are inset
	# from both road edges by a controlled setback, instead of using a global
	# grid whose first row was either overlapping roads or sitting far away.
	var block_columns := int(ceil(size.x / road_spacing))
	var block_rows := int(ceil(size.y / road_spacing))
	for block_x in range(block_columns):
		var block_start_x := min_x + float(block_x) * road_spacing
		var block_width := minf(road_spacing, max_x - block_start_x)
		var usable_width := block_width - setback * 2.0
		if usable_width < 1.0:
			continue
		var lot_columns := maxi(1, int(floor(usable_width / spacing)) + 1)
		var lot_step_x := usable_width / float(maxi(1, lot_columns - 1))
		for block_z in range(block_rows):
			var block_start_z := min_z + float(block_z) * road_spacing
			var block_depth := minf(road_spacing, max_z - block_start_z)
			var usable_depth := block_depth - setback * 2.0
			if usable_depth < 1.0:
				continue
			var lot_rows := maxi(1, int(floor(usable_depth / spacing)) + 1)
			var lot_step_z := usable_depth / float(maxi(1, lot_rows - 1))
			for row in range(lot_rows):
				for column in range(lot_columns):
					var x := block_start_x + setback + float(column) * lot_step_x
					var z := block_start_z + setback + float(row) * lot_step_z
					if _near_local_road(x, z, center, size, road_spacing, road_width):
						continue
					if _near_railway_corridor(x, z, 105.0):
						continue
					if _is_reserved_civic_lot(x, z):
						continue
					# Preserve a slim service verge beside expressways while
					# allowing normal urban buildings to front smaller streets.
					if _near_major_road(x, z, 15.0):
						continue
					if str(spec["name"]) == "Central Mumbai" and Vector2(x, z).length() < 65.0:
						continue
					candidates.append(Vector2(x, z))
	_shuffle_vector2_array(candidates)

	var body_transforms: Array[Transform3D] = []
	var body_colors: Array[Color] = []
	var roof_transforms: Array[Transform3D] = []
	var roof_colors: Array[Color] = []
	var window_transforms: Array[Transform3D] = []
	var window_colors: Array[Color] = []
	var door_transforms: Array[Transform3D] = []
	var door_colors: Array[Color] = []
	var shopfront_transforms: Array[Transform3D] = []
	var shopfront_colors: Array[Color] = []
	var awning_transforms: Array[Transform3D] = []
	var awning_colors: Array[Color] = []
	var parapet_transforms: Array[Transform3D] = []
	var parapet_colors: Array[Color] = []
	var side_window_transforms: Array[Transform3D] = []
	var side_window_colors: Array[Color] = []
	var rooftop_tank_transforms: Array[Transform3D] = []
	var rooftop_tank_colors: Array[Color] = []
	var heritage_cornice_transforms: Array[Transform3D] = []
	var heritage_cornice_colors: Array[Color] = []
	var modern_glass_band_transforms: Array[Transform3D] = []
	var modern_glass_band_colors: Array[Color] = []
	var industrial_door_transforms: Array[Transform3D] = []
	var industrial_door_colors: Array[Color] = []
	var balcony_transforms: Array[Transform3D] = []
	var balcony_colors: Array[Color] = []
	var rail_transforms: Array[Transform3D] = []
	var rail_colors: Array[Color] = []
	var collision_faces := PackedVector3Array()

	var requested_count: int = int(spec["count"])
	var placed_count: int = mini(requested_count, candidates.size())
	var max_floors: int = int(spec["floors_max"])
	var kind: String = str(spec["kind"])

	for index in range(placed_count):
		var base_pos := candidates[index]
		var x := base_pos.x
		var z := base_pos.y
		var width := minf(_rng.randf_range(float(spec["w_min"]), float(spec["w_max"])), spacing * 0.82)
		var depth := minf(_rng.randf_range(float(spec["d_min"]), float(spec["d_max"])), spacing * 0.82)
		var floors := _rng.randi_range(int(spec["floors_min"]), max_floors)
		if kind == "dharavi":
			floors = _rng.randi_range(1, 4)
		if kind == "heritage_cbd" and index % 7 == 0:
			floors = _rng.randi_range(12, 18)

		var height := float(floors) * 3.25
		var body_size := Vector3(width, height, depth)
		var body_pos := Vector3(x, height * 0.5, z)
		body_transforms.append(_scaled_transform(body_pos, body_size))
		body_colors.append(_district_wall_color(kind, index))

		var roof_size := Vector3(width + 0.8, 0.40, depth + 0.8)
		var roof_pos := Vector3(x, height + 0.20, z)
		roof_transforms.append(_scaled_transform(roof_pos, roof_size))
		roof_colors.append(_district_roof_color(kind, index))
		_append_box_faces(collision_faces, body_pos, body_size)
		_append_box_faces(collision_faces, roof_pos, roof_size)

		# Front entrance and windows face +Z. These are visual details; the main shell collides.
		door_transforms.append(_scaled_transform(Vector3(x, 1.20, z + depth * 0.5 + 0.09), Vector3(minf(1.9, width * 0.20), 2.4, 0.16)))
		door_colors.append(Color(0.25, 0.12, 0.065))

		# Indian street frontage: shop fascia, projecting shade/awning and
		# terrace parapet. These details are batched to keep draw calls low.
		if kind == "commercial" or kind == "heritage_cbd" or kind == "industrial_residential" or index % 6 == 0:
			var fascia_width := width * 0.68
			var fascia_pos := Vector3(x, 2.85, z + depth * 0.5 + 0.16)
			shopfront_transforms.append(_scaled_transform(fascia_pos, Vector3(fascia_width, 0.48, 0.16)))
			shopfront_colors.append(_shopfront_color(index, kind))
			var awning_pos := Vector3(x, 2.25, z + depth * 0.5 + 0.58)
			awning_transforms.append(_scaled_transform(awning_pos, Vector3(fascia_width * 0.94, 0.16, 0.90)))
			awning_colors.append(_awning_color(index, kind))
		var parapet_pos := Vector3(x, height + 0.62, z + depth * 0.5)
		parapet_transforms.append(_scaled_transform(parapet_pos, Vector3(width + 0.5, 0.72, 0.18)))
		parapet_colors.append(Color(0.68, 0.67, 0.62))

		var visible_floors := mini(floors, 7)
		var window_width := minf(2.2, width * 0.16)
		for floor_index in range(visible_floors):
			var window_y := float(floor_index) * 3.25 + 2.0
			for side in [-1.0, 1.0]:
				var window_pos := Vector3(x + side * width * 0.25, window_y, z + depth * 0.5 + 0.10)
				window_transforms.append(_scaled_transform(window_pos, Vector3(window_width, 1.25, 0.12)))
				window_colors.append(Color(0.07, 0.23, 0.34))
			# Side-facing windows make buildings read as complete structures
			# when viewed along streets, not as blank wall slabs.
			if index % 2 == 0:
				for side in [-1.0, 1.0]:
					var side_window_pos := Vector3(x + side * (width * 0.5 + 0.08), window_y, z + depth * 0.22)
					side_window_transforms.append(_scaled_transform(side_window_pos, Vector3(0.14, 1.20, window_width)))
					side_window_colors.append(Color(0.055, 0.19, 0.29) if kind == "modern" else Color(0.08, 0.22, 0.30))

		# Mumbai rooftops: tanks and district-specific skyline features.
		if kind != "dharavi" and floors >= 2 and index % 9 == 0:
			var tank_pos := Vector3(x + width * 0.22, height + 1.10, z - depth * 0.18)
			rooftop_tank_transforms.append(_scaled_transform(tank_pos, Vector3(1.25, 1.55, 1.25)))
			rooftop_tank_colors.append(Color(0.68, 0.76, 0.79) if kind != "industrial_residential" else Color(0.57, 0.62, 0.64))

		if kind == "heritage_cbd" and index % 2 == 0:
			var cornice_pos := Vector3(x, height - 0.28, z + depth * 0.5 + 0.16)
			heritage_cornice_transforms.append(_scaled_transform(cornice_pos, Vector3(width + 0.8, 0.38, 0.34)))
			heritage_cornice_colors.append(Color(0.60, 0.49, 0.36))
			for side in [-1.0, 1.0]:
				var pilaster_pos := Vector3(x + side * (width * 0.5 - 0.45), height * 0.5, z + depth * 0.5 + 0.18)
				heritage_cornice_transforms.append(_scaled_transform(pilaster_pos, Vector3(0.32, height * 0.86, 0.28)))
				heritage_cornice_colors.append(Color(0.72, 0.63, 0.49))

		if kind == "modern" and index % 2 == 0:
			for side in [-1.0, 1.0]:
				var glass_band_pos := Vector3(x + side * (width * 0.5 - 0.28), height * 0.52, z + depth * 0.5 + 0.16)
				modern_glass_band_transforms.append(_scaled_transform(glass_band_pos, Vector3(0.30, height * 0.78, 0.12)))
				modern_glass_band_colors.append(Color(0.12, 0.36, 0.49))

		if kind == "industrial_residential" and index % 3 == 0:
			var loading_pos := Vector3(x, 1.55, z + depth * 0.5 + 0.12)
			industrial_door_transforms.append(_scaled_transform(loading_pos, Vector3(minf(4.2, width * 0.42), 3.0, 0.18)))
			industrial_door_colors.append(Color(0.27, 0.29, 0.28))

		if floors >= 2 and index % 3 == 0 and kind != "dharavi":
			var balcony_y := 3.35
			var balcony_depth := 1.15
			var balcony_width := width * 0.62
			var balcony_pos := Vector3(x, balcony_y, z + depth * 0.5 + balcony_depth * 0.45)
			var balcony_size := Vector3(balcony_width, 0.20, balcony_depth)
			balcony_transforms.append(_scaled_transform(balcony_pos, balcony_size))
			balcony_colors.append(Color(0.77, 0.75, 0.69))
			_append_box_faces(collision_faces, balcony_pos, balcony_size)
			rail_transforms.append(_scaled_transform(Vector3(x, balcony_y + 0.53, z + depth * 0.5 + balcony_depth * 0.90), Vector3(balcony_width, 0.85, 0.12)))
			rail_colors.append(Color(0.16, 0.19, 0.21))

	_add_colored_multimesh(district_root, "Building_Bodies", body_transforms, body_colors, center, size, 110.0)
	_add_colored_multimesh(district_root, "Building_Roofs", roof_transforms, roof_colors, center, size, 110.0)
	_add_colored_multimesh(district_root, "Building_Windows", window_transforms, window_colors, center, size, 110.0)
	_add_colored_multimesh(district_root, "Building_Doors", door_transforms, door_colors, center, size, 110.0)
	_add_colored_multimesh(district_root, "Indian_Shopfront_Signs", shopfront_transforms, shopfront_colors, center, size, 110.0)
	_add_colored_multimesh(district_root, "Street_Awnings", awning_transforms, awning_colors, center, size, 110.0)
	_add_colored_multimesh(district_root, "Terrace_Parapets", parapet_transforms, parapet_colors, center, size, 110.0)
	_add_colored_multimesh(district_root, "Side_Facade_Windows", side_window_transforms, side_window_colors, center, size, 110.0)
	_add_colored_multimesh(district_root, "Heritage_Cornices_And_Pilasters", heritage_cornice_transforms, heritage_cornice_colors, center, size, 110.0)
	_add_colored_multimesh(district_root, "Navi_Mumbai_Glass_Bands", modern_glass_band_transforms, modern_glass_band_colors, center, size, 110.0)
	_add_colored_multimesh(district_root, "Industrial_Loading_Doors", industrial_door_transforms, industrial_door_colors, center, size, 110.0)
	_add_colored_multimesh(district_root, "Mumbai_Rooftop_Water_Tanks", rooftop_tank_transforms, rooftop_tank_colors, center, size, 110.0, _make_rooftop_tank_mesh())
	_add_colored_multimesh(district_root, "Building_Balconies", balcony_transforms, balcony_colors, center, size, 110.0)
	_add_colored_multimesh(district_root, "Balcony_Rails", rail_transforms, rail_colors, center, size, 110.0)
	_add_concave_collision(district_root, "Building_Collisions", collision_faces)

	_building_count += placed_count
	if placed_count < requested_count:
		push_warning("District %s placed %d of %d requested buildings." % [str(spec["name"]), placed_count, requested_count])


func _near_local_road(x: float, z: float, center: Vector2, size: Vector2, road_spacing: float, road_width: float) -> bool:
	var local_x := x - (center.x - size.x * 0.5)
	var local_z := z - (center.y - size.y * 0.5)
	var rem_x := fposmod(local_x, road_spacing)
	var rem_z := fposmod(local_z, road_spacing)
	var dx := minf(rem_x, road_spacing - rem_x)
	var dz := minf(rem_z, road_spacing - rem_z)
	# Include half the largest building footprint plus a clear pedestrian verge.
	var lot_clearance := road_width * 0.5 + 3.0
	return dx < lot_clearance or dz < lot_clearance


func _near_major_road(x: float, z: float, clearance: float) -> bool:
	var routes: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(-5000, -1200), Vector2(-4500, -2500), Vector2(-3400, -3900), Vector2(-1800, -3900), Vector2(100, -3800), Vector2(1500, -3400), Vector2(3000, -3300), Vector2(4700, -2500), Vector2(5200, -800), Vector2(5000, 900), Vector2(3900, 2600), Vector2(2100, 3500), Vector2(500, 3900), Vector2(-1200, 3000), Vector2(-2200, 1200), Vector2(-3500, 300), Vector2(-5000, -1200)]),
		PackedVector2Array([Vector2(-5000, -900), Vector2(-3650, -700), Vector2(-2600, -500), Vector2(-1500, -350), Vector2(-850, -250), Vector2(150, -150)]),
		PackedVector2Array([Vector2(850, 300), Vector2(1550, 250), Vector2(2350, 250), Vector2(3100, 180)]),
		PackedVector2Array([Vector2(-800, -1100), Vector2(-650, -1850), Vector2(100, -2450), Vector2(950, -2850)]),
		PackedVector2Array([Vector2(-3100, -3900), Vector2(-1800, -4300), Vector2(0, -4300), Vector2(1800, -4100), Vector2(3000, -3450), Vector2(4200, -2850)]),
		PackedVector2Array([Vector2(-300, 900), Vector2(350, 1650), Vector2(650, 2500), Vector2(450, 3450), Vector2(100, 4300)]),
		PackedVector2Array([Vector2(4200, 150), Vector2(4850, 950), Vector2(4750, 1850), Vector2(4200, 2700)]),
		PackedVector2Array([Vector2(-5000, 1000), Vector2(-4950, 1450), Vector2(-4800, 1850)]),
		PackedVector2Array([Vector2(-5850, -2500), Vector2(-5700, -1200), Vector2(-5550, 100), Vector2(-5100, 1100), Vector2(-4300, 1600)])
	]
	var road_half_widths: Array[float] = [14.0, 10.0, 12.0, 9.0, 11.0, 9.0, 10.0, 7.0, 8.0]
	var sample := Vector2(x, z)
	for route_index in range(routes.size()):
		var route := routes[route_index]
		for segment_index in range(route.size() - 1):
			var closest := Geometry2D.get_closest_point_to_segment(sample, route[segment_index], route[segment_index + 1])
			if sample.distance_to(closest) < clearance + road_half_widths[route_index]:
				return true
	return false


func _near_station_precinct(point: Vector2, clearance: float = 0.0) -> bool:
	var route: PackedVector2Array = get_world_rail_routes()[0]["points"]
	for station in get_world_rail_stations():
		var station_position: Vector2 = station["position"]
		var route_index := int(station["route_index"])
		var before := route[maxi(0, route_index - 1)]
		var after := route[mini(route_index + 1, route.size() - 1)]
		if route_index == 0:
			before = route[route.size() - 2]
		var axis := (after - before).normalized()
		var lateral := Vector2(-axis.y, axis.x)
		var relative := point - station_position
		if absf(relative.dot(axis)) <= 112.0 + clearance and absf(relative.dot(lateral)) <= 82.0 + clearance:
			return true
	return false


func _near_railway_corridor(x: float, z: float, clearance: float) -> bool:
	var sample := Vector2(x, z)
	for route_data in get_world_rail_routes():
		var points: PackedVector2Array = route_data["points"]
		for segment_index in range(points.size() - 1):
			var nearest := Geometry2D.get_closest_point_to_segment(sample, points[segment_index], points[segment_index + 1])
			if sample.distance_to(nearest) < clearance:
				return true
	return false


func _near_any_district_road(point: Vector2, clearance: float) -> bool:
	for spec in _district_specs():
		var center: Vector2 = spec["center"]
		var dimensions: Vector2 = spec["size"]
		if absf(point.x - center.x) > dimensions.x * 0.5 or absf(point.y - center.y) > dimensions.y * 0.5:
			continue
		if _near_local_road(point.x, point.y, center, dimensions, float(spec["road_spacing"]), maxf(float(spec["road_width"]), clearance)):
			return true
	return _near_major_road(point.x, point.y, clearance)


func _make_rooftop_tank_mesh() -> Mesh:
	var tank := CylinderMesh.new()
	tank.top_radius = 0.78
	tank.bottom_radius = 0.82
	tank.height = 1.0
	tank.radial_segments = 10
	return tank


func _shopfront_color(index: int, kind: String) -> Color:
	var colors: Array[Color] = [
		Color(0.72, 0.19, 0.12), Color(0.10, 0.33, 0.55),
		Color(0.78, 0.54, 0.13), Color(0.13, 0.40, 0.28),
		Color(0.48, 0.22, 0.48), Color(0.72, 0.69, 0.56)
	]
	if kind == "dharavi":
		return Color(0.06, 0.28, 0.58)
	return colors[index % colors.size()]


func _awning_color(index: int, kind: String) -> Color:
	if kind == "dharavi":
		return Color(0.08, 0.27, 0.52)
	var colors: Array[Color] = [
		Color(0.78, 0.69, 0.50), Color(0.65, 0.18, 0.13),
		Color(0.16, 0.34, 0.39), Color(0.78, 0.72, 0.61)
	]
	return colors[index % colors.size()]


func _district_wall_color(kind: String, index: int) -> Color:
	var palettes: Dictionary = {
		"residential": [Color(0.83, 0.72, 0.59), Color(0.76, 0.79, 0.73), Color(0.91, 0.85, 0.73), Color(0.69, 0.60, 0.52)],
		"suburban": [Color(0.86, 0.80, 0.68), Color(0.78, 0.82, 0.76), Color(0.73, 0.75, 0.80), Color(0.91, 0.88, 0.79)],
		"studio": [Color(0.47, 0.49, 0.48), Color(0.63, 0.61, 0.55), Color(0.76, 0.70, 0.59)],
		"dharavi": [Color(0.66, 0.58, 0.48), Color(0.72, 0.68, 0.58), Color(0.56, 0.61, 0.57), Color(0.79, 0.69, 0.57)],
		"commercial": [Color(0.66, 0.72, 0.75), Color(0.83, 0.83, 0.78), Color(0.71, 0.69, 0.63), Color(0.57, 0.64, 0.68)],
		"heritage_cbd": [Color(0.79, 0.69, 0.57), Color(0.70, 0.65, 0.57), Color(0.82, 0.78, 0.69), Color(0.62, 0.59, 0.53)],
		"industrial_residential": [Color(0.69, 0.70, 0.66), Color(0.76, 0.72, 0.64), Color(0.58, 0.63, 0.64)],
		"modern": [Color(0.70, 0.75, 0.76), Color(0.83, 0.81, 0.75), Color(0.63, 0.70, 0.70), Color(0.87, 0.85, 0.79)]
	}
	var palette: Array = palettes.get(kind, [Color(0.78, 0.72, 0.64)])
	return palette[index % palette.size()]


func _district_roof_color(kind: String, index: int) -> Color:
	if kind == "dharavi":
		var blue_roofs: Array[Color] = [Color(0.035, 0.22, 0.62), Color(0.04, 0.32, 0.78), Color(0.08, 0.42, 0.82), Color(0.10, 0.27, 0.55)]
		return blue_roofs[index % blue_roofs.size()]
	if kind == "heritage_cbd":
		return Color(0.34, 0.25, 0.18)
	return Color(0.31, 0.32, 0.33)


# -----------------------------------------------------------------------------
# EXTRA SMALL BUILDINGS: Dharavi blue-roof cluster, kiosks and sheds.
# No rooftop water tanks are created.
# -----------------------------------------------------------------------------

func _create_additional_small_structures() -> void:
	_create_small_cluster("Dharavi_Blue_Roof_Structures", Vector2(-3000, -500), Vector2(800, 800), 1800, 16.0, true)
	_create_small_cluster("Central_Market_Kiosks", Vector2(1000, 650), Vector2(500, 450), 500, 20.0, false)
	_create_small_cluster("East_Market_Shops", Vector2(5900, 800), Vector2(520, 520), 350, 24.0, false)
	_create_small_cluster("Port_Storage_Sheds", Vector2(4550, 2500), Vector2(700, 500), 250, 30.0, false)
	_create_small_cluster("Forest_Ranger_Huts", Vector2(-4300, 3200), Vector2(1100, 850), 100, 75.0, false)
	print("Actual additional small structures: %d / %d requested." % [_small_structure_count, SMALL_STRUCTURE_TARGET])
	if _small_structure_count < SMALL_STRUCTURE_TARGET:
		push_warning("Small-structure target not reached. More valid lots are needed; no structures were forced to overlap.")


func _create_small_cluster(cluster_name: String, center: Vector2, size: Vector2, requested_count: int, spacing: float, blue_roofs: bool) -> void:
	var cluster := Node3D.new()
	cluster.name = cluster_name
	_world_root.add_child(cluster)
	var rows := int(floor(size.y / spacing))
	var columns := int(floor(size.x / spacing))
	var candidates: Array[Vector2] = []
	for row in range(rows):
		for column in range(columns):
			var x := center.x - size.x * 0.5 + (float(column) + 0.5) * spacing
			var z := center.y - size.y * 0.5 + (float(row) + 0.5) * spacing
			if _near_railway_corridor(x, z, 105.0):
				continue
			candidates.append(Vector2(x, z))
	_shuffle_vector2_array(candidates)

	var body_transforms: Array[Transform3D] = []
	var body_colors: Array[Color] = []
	var roof_transforms: Array[Transform3D] = []
	var roof_colors: Array[Color] = []
	var collision_faces := PackedVector3Array()
	var placed := mini(requested_count, candidates.size())
	if placed == 0:
		push_warning("Small cluster %s has no valid placement cells." % cluster_name)
	for i in range(placed):
		var base := candidates[i]
		var width := minf(_rng.randf_range(5.0, 11.0), spacing * 0.82)
		var depth := minf(_rng.randf_range(5.0, 11.0), spacing * 0.82)
		var height := _rng.randf_range(2.8, 6.8)
		var body_pos := Vector3(base.x, height * 0.5, base.y)
		var body_size := Vector3(width, height, depth)
		body_transforms.append(_scaled_transform(body_pos, body_size))
		body_colors.append(Color(0.66, 0.59, 0.49) if blue_roofs else Color(0.68, 0.66, 0.58))
		var roof_size := Vector3(width + 0.45, 0.30, depth + 0.45)
		var roof_pos := Vector3(base.x, height + 0.15, base.y)
		roof_transforms.append(_scaled_transform(roof_pos, roof_size))
		_append_box_faces(collision_faces, body_pos, body_size)
		_append_box_faces(collision_faces, roof_pos, roof_size)
		if blue_roofs:
			roof_colors.append(Color(0.035, 0.24 + _rng.randf_range(0.0, 0.16), 0.68 + _rng.randf_range(0.0, 0.22)))
		else:
			roof_colors.append(Color(0.30, 0.30, 0.28))

	_add_colored_multimesh(cluster, "Small_Structure_Bodies", body_transforms, body_colors, center, size, 12.0)
	_add_colored_multimesh(cluster, "Small_Structure_Roofs", roof_transforms, roof_colors, center, size, 12.0)
	_add_concave_collision(cluster, "Small_Structure_Collisions", collision_faces)
	_small_structure_count += placed
	if placed < requested_count:
		push_warning("Small cluster %s placed %d of %d requested structures." % [cluster_name, placed, requested_count])


# -----------------------------------------------------------------------------
# FOREST RESERVE, HILLS, LAKES AND SAFARI TRACK
# -----------------------------------------------------------------------------

func _create_forest_reserve() -> void:
	var forest_root := Node3D.new()
	forest_root.name = "Bombay_Wildlife_Forest_Reserve"
	_world_root.add_child(forest_root)
	var center := Vector2(-4550, 3250)
	var half_size := Vector2(1000, 820)
	_add_flat_ellipsoid(forest_root, "Forest_Hill_West", Vector3(-5350, 8.0, 3300), Vector3(155, 8.0, 115), Color(0.15, 0.30, 0.13))
	_add_flat_ellipsoid(forest_root, "Forest_Hill_North", Vector3(-4550, 12.0, 3900), Vector3(185, 12.0, 135), Color(0.13, 0.28, 0.12))
	_add_flat_ellipsoid(forest_root, "Forest_Hill_East", Vector3(-3750, 7.0, 3200), Vector3(145, 7.0, 105), Color(0.17, 0.32, 0.14))

	var trunk_transforms: Array[Transform3D] = []
	var trunk_colors: Array[Color] = []
	var canopy_transforms: Array[Transform3D] = []
	var canopy_colors: Array[Color] = []
	for i in range(FOREST_TREE_TARGET):
		var angle := _rng.randf_range(0.0, TAU)
		var radius := sqrt(_rng.randf())
		var x := center.x + cos(angle) * half_size.x * radius
		var z := center.y + sin(angle) * half_size.y * radius
		var tree_height := _rng.randf_range(5.0, 10.5)
		var trunk_width := _rng.randf_range(0.35, 0.65)
		trunk_transforms.append(_scaled_transform(Vector3(x, tree_height * 0.35, z), Vector3(trunk_width, tree_height * 0.70, trunk_width)))
		trunk_colors.append(Color(0.25, 0.15, 0.08))
		canopy_transforms.append(_scaled_transform(Vector3(x, tree_height * 0.78, z), Vector3(tree_height * 0.75, tree_height * 0.68, tree_height * 0.75)))
		canopy_colors.append(_forest_green(i))

	_add_colored_multimesh(forest_root, "Forest_Tree_Trunks", trunk_transforms, trunk_colors, center, Vector2(2400, 2000), 30.0, CylinderMesh.new())
	_add_colored_multimesh(forest_root, "Forest_Tree_Canopies", canopy_transforms, canopy_colors, center, Vector2(2400, 2000), 30.0, SphereMesh.new())
	_add_flat_ellipsoid(forest_root, "Forest_Lake_One", Vector3(-4700, 0.06, 3150), Vector3(360, 0.08, 180), Color(0.06, 0.34, 0.43))
	_add_flat_ellipsoid(forest_root, "Forest_Lake_Two", Vector3(-3900, 0.06, 3600), Vector3(230, 0.08, 145), Color(0.06, 0.34, 0.43))
	_add_road_path("Forest_Safari_Track", PackedVector2Array([
		Vector2(-5550, 2650), Vector2(-5200, 3150), Vector2(-4750, 3700),
		Vector2(-4250, 3800), Vector2(-3700, 3400), Vector2(-3350, 2850)
	]), 7.0, ROAD_Y, Color(0.30, 0.25, 0.16), false, false)


func _forest_green(index: int) -> Color:
	var greens: Array[Color] = [Color(0.07, 0.25, 0.11), Color(0.10, 0.34, 0.14), Color(0.15, 0.40, 0.17), Color(0.19, 0.31, 0.12)]
	return greens[index % greens.size()]


func _add_flat_ellipsoid(parent: Node3D, node_name: String, world_position: Vector3, scale_value: Vector3, color: Color) -> void:
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	visual.mesh = mesh
	visual.position = world_position
	visual.scale = scale_value
	visual.material_override = _make_material(color, 0.25, 0.0)
	parent.add_child(visual)


# -----------------------------------------------------------------------------
# AIRPORT, PORT, CONTAINERS AND COAST
# -----------------------------------------------------------------------------

func _create_airport() -> void:
	var airport := Node3D.new()
	airport.name = "Mumbai_International_Airport"
	_world_root.add_child(airport)
	_add_special_solid(airport, "Airport_Runway", Vector3(300, 0.0, -3050), Vector3(1650, 0.18, 85), Color(0.12, 0.13, 0.14))
	_add_box_visual(airport, "Runway_Centre_Marking", Vector3(1450, 0.035, 0.7), Vector3(300, 0.12, -3050), Color(0.95, 0.94, 0.80))
	_add_special_solid(airport, "Airport_Terminal", Vector3(700, 0.0, -2550), Vector3(420, 22, 110), Color(0.68, 0.72, 0.73))
	_add_box_visual(airport, "Airport_Terminal_Glass", Vector3(350, 8, 4), Vector3(700, 15, -2493), Color(0.12, 0.35, 0.48))
	_add_box_visual(airport, "Airport_Parking", Vector3(340, 0.12, 100), Vector3(700, 0.18, -2430), Color(0.18, 0.19, 0.20))


func _create_port_and_dockyard() -> void:
	var port := Node3D.new()
	port.name = "Bombay_Port_And_Dockyard"
	_world_root.add_child(port)
	_add_special_solid(port, "Port_Quay", Vector3(4550, 0.0, 2550), Vector3(1000, 1.0, 220), Color(0.35, 0.36, 0.35))
	_add_special_solid(port, "Container_Terminal", Vector3(4600, 0.0, 2200), Vector3(600, 0.8, 370), Color(0.24, 0.26, 0.27))
	var container_colors: Array[Color] = [Color(0.65, 0.17, 0.10), Color(0.12, 0.28, 0.48), Color(0.70, 0.55, 0.14), Color(0.22, 0.40, 0.29)]
	for row in range(4):
		for column in range(10):
			var color := container_colors[(row + column) % container_colors.size()]
			_add_box_visual(port, "Shipping_Container", Vector3(48, 12, 12), Vector3(4300 + float(column) * 55.0, 7.0 + float(row % 2) * 12.0, 2050 + float(row) * 17.0), color)
	for crane_index in range(4):
		var crane_x := 4050.0 + float(crane_index) * 260.0
		_add_box_visual(port, "Port_Crane_Leg_Left", Vector3(7, 65, 7), Vector3(crane_x, 32.5, 2450), Color(0.88, 0.40, 0.12))
		_add_box_visual(port, "Port_Crane_Leg_Right", Vector3(7, 65, 7), Vector3(crane_x + 90, 32.5, 2450), Color(0.88, 0.40, 0.12))
		_add_box_visual(port, "Port_Crane_Top", Vector3(110, 7, 7), Vector3(crane_x + 45, 65, 2450), Color(0.88, 0.40, 0.12))


func _create_beaches_and_coastal_details() -> void:
	# North-coast beach facing the sheltered water channel below the airport.
	# The shallow bay is kept inside the open water gap between the airport
	# island and Central Mumbai; the sand is placed on the southern shoreline.
	_add_water_patch("Central_North_Beach_Bay_Water", Vector3(250.0, WATER_Y, -1575.0), Vector3(2050.0, 0.18, 520.0), Color(0.035, 0.28, 0.48))
	_add_box_visual(_world_root, "Central_North_Beach_Sand", Vector3(1780.0, 0.16, 92.0), Vector3(300.0, 0.09, -1288.0), Color(0.88, 0.79, 0.57))
	_add_box_visual(_world_root, "Central_North_Beach_Shoreline", Vector3(1780.0, 0.08, 12.0), Vector3(300.0, 0.19, -1338.0), Color(0.72, 0.67, 0.53))
	_add_box_visual(_world_root, "Juhu_Beach_Sand", Vector3(950, 0.12, 95), Vector3(-5350, 0.05, -1600), Color(0.83, 0.76, 0.56))
	_add_box_visual(_world_root, "Versova_Beach_Sand", Vector3(700, 0.12, 75), Vector3(-5800, 0.05, -500), Color(0.86, 0.78, 0.58))
	_add_box_visual(_world_root, "Worli_Sea_Face_Promenade", Vector3(700, 0.20, 28), Vector3(-800, 0.14, 2100), Color(0.56, 0.57, 0.55))
	_add_box_visual(_world_root, "South_Coast_Beach", Vector3(900, 0.12, 85), Vector3(950, 0.05, 4400), Color(0.84, 0.77, 0.57))
	# Small beach access promenade and palms make the new shoreline readable.
	for index in range(9):
		var x := -500.0 + float(index) * 200.0
		_add_box_visual(_world_root, "Central_Beach_Promenade_Light_Base_%02d" % index, Vector3(1.4, 0.16, 1.4), Vector3(x, 0.16, -1222.0), Color(0.34, 0.32, 0.27))


# -----------------------------------------------------------------------------
# MUMBAI LOCAL RAILWAY: ONE SHARED SOURCE FOR TRACKS, TRAINS AND BOTH GPS MAPS
# Elevated viaduct keeps the train physically separated from street traffic.
# -----------------------------------------------------------------------------

const RAIL_CURVE_SUBDIVISIONS: int = 32

func _rail_control_points() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(-3900, -3650),
		Vector2(-5200, -2700),
		Vector2(-4550, -1550),
		Vector2(-3300, -1350),
		Vector2(-2000, -3000),
		Vector2(1750, -2600),
		Vector2(2600, -3600),
		Vector2(4700, -3300),
		Vector2(4500, -2100),
		Vector2(4950, 1700),
		Vector2(3700, 100),
		Vector2(-250, 360),
		Vector2(-1800, -500),
		Vector2(-2300, 700),
		Vector2(250, 1900),
		Vector2(1050, 3150),
		Vector2(-200, 4400)
	])


func _rail_route_control_points() -> PackedVector2Array:
	# Keep all 17 named station anchors unchanged. These additional coastal
	# alignment points replace the old Colaba-to-North-Mumbai diagonal closure,
	# which crossed the railway corridor through the western city.
	var controls := _rail_control_points()
	controls.append_array(PackedVector2Array([
		Vector2(-1100, 4100),
		Vector2(-2300, 3150),
		Vector2(-3700, 1900),
		Vector2(-5000, 450),
		Vector2(-5900, -1050),
		Vector2(-6000, -2250),
		Vector2(-5200, -3200)
	]))
	return controls


func _smooth_closed_rail_route() -> PackedVector2Array:
	# Cubic Bezier spans with tangent-aligned handles pass through every named
	# station control point while the west-coast closure avoids the city interior.
	var controls := _rail_route_control_points()
	var count := controls.size()
	var result := PackedVector2Array()
	for index in range(count):
		var previous := controls[posmod(index - 1, count)]
		var start := controls[index]
		var finish := controls[(index + 1) % count]
		var following := controls[(index + 2) % count]
		var incoming := (start - previous).normalized()
		var outgoing := (finish - start).normalized()
		var next_outgoing := (following - finish).normalized()
		var start_tangent := (incoming + outgoing).normalized()
		var finish_tangent := (outgoing + next_outgoing).normalized()
		if start_tangent.length_squared() < 0.001:
			start_tangent = outgoing
		if finish_tangent.length_squared() < 0.001:
			finish_tangent = outgoing
		var segment_length := start.distance_to(finish)
		var handle_length := minf(segment_length * 0.48, minf(previous.distance_to(start), finish.distance_to(following)) * 0.70)
		var control_a := start + start_tangent * handle_length
		var control_b := finish - finish_tangent * handle_length
		for sample_index in range(RAIL_CURVE_SUBDIVISIONS):
			var t := float(sample_index) / float(RAIL_CURVE_SUBDIVISIONS)
			var inverse := 1.0 - t
			var point := (
				(inverse * inverse * inverse) * start
				+ (3.0 * inverse * inverse * t) * control_a
				+ (3.0 * inverse * t * t) * control_b
				+ (t * t * t) * finish
			)
			result.append(point)
	result.append(controls[0])
	return result


func _get_cached_rail_route() -> PackedVector2Array:
	if _cached_rail_route.is_empty():
		_cached_rail_route = _smooth_closed_rail_route()
	return _cached_rail_route


func _get_offset_rail_route(points: PackedVector2Array, offset: float) -> PackedVector2Array:
	var cache_key := str(snappedf(offset, 0.01))
	if _rail_track_offset_cache.has(cache_key):
		return _rail_track_offset_cache[cache_key]
	if points.size() < 3:
		return points
	var unique_count := points.size() - 1
	var result := PackedVector2Array()
	for index in range(unique_count):
		var previous := points[posmod(index - 1, unique_count)]
		var current := points[index]
		var following := points[(index + 1) % unique_count]
		var incoming := (current - previous).normalized()
		var outgoing := (following - current).normalized()
		var normal_in := Vector2(incoming.y, -incoming.x)
		var normal_out := Vector2(outgoing.y, -outgoing.x)
		var miter := (normal_in + normal_out).normalized()
		if miter.length_squared() < 0.001:
			miter = normal_out
		var denominator := miter.dot(normal_out)
		if absf(denominator) < 0.5:
			denominator = 0.5 if denominator >= 0.0 else -0.5
		var miter_distance := clampf(offset / denominator, -absf(offset) * 2.2, absf(offset) * 2.2)
		result.append(current + miter * miter_distance)
	result.append(result[0])
	_rail_track_offset_cache[cache_key] = result
	return result


func _sample_offset_rail_route(centerline: PackedVector2Array, offset_line: PackedVector2Array, distance: float) -> Dictionary:
	var remaining := clampf(distance, 0.0, _rail_route_length(centerline))
	for index in range(centerline.size() - 1):
		var segment_length := centerline[index].distance_to(centerline[index + 1])
		if remaining <= segment_length or index == centerline.size() - 2:
			var t := clampf(remaining / maxf(segment_length, 0.001), 0.0, 1.0)
			var start := offset_line[index]
			var finish := offset_line[index + 1]
			return {
				"position": start.lerp(finish, t),
				"direction": (finish - start).normalized()
			}
		remaining -= segment_length
	return {"position": offset_line[0], "direction": Vector2(0.0, 1.0)}


func get_world_rail_track_sample_at_distance(distance: float, track_offset: float) -> Dictionary:
	var route := _get_cached_rail_route()
	var offset_route := _get_offset_rail_route(route, track_offset)
	return _sample_offset_rail_route(route, offset_route, distance)


func _count_rail_route_self_intersections(points: PackedVector2Array) -> int:
	var intersections := 0
	var segment_count := points.size() - 1
	for first_index in range(segment_count):
		for second_index in range(first_index + 2, segment_count):
			# Adjacent segments share an endpoint by design, including the loop closure.
			if first_index == 0 and second_index == segment_count - 1:
				continue
			var hit: Variant = Geometry2D.segment_intersects_segment(
				points[first_index], points[first_index + 1],
				points[second_index], points[second_index + 1]
			)
			if hit is Vector2:
				intersections += 1
	return intersections


func get_world_rail_routes() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	result.append({"name": "Mumbai Local", "points": _get_cached_rail_route(), "height": 0.85})
	return result


func get_world_rail_stations() -> Array[Dictionary]:
	var controls := _rail_control_points()
	var station_names: Array[String] = [
		"North Mumbai", "Borivali", "West Mumbai", "Andheri-Bandra",
		"Film City", "Airport Terminal", "Thane Extension",
		"Eastern Expressway", "Navi Mumbai", "Chembur Harbour",
		"East Mumbai", "Central Mumbai", "Dharavi", "Mahim-Sion",
		"Worli-Lower Parel", "South Mumbai", "Colaba-Coastal"
	]
	var result: Array[Dictionary] = []
	for index in range(controls.size()):
		result.append({
			"name": station_names[index],
			"route_index": index * RAIL_CURVE_SUBDIVISIONS,
			"position": controls[index]
		})
	return result

func _create_transit_network() -> void:
	var rail_root := Node3D.new()
	rail_root.name = "Mumbai_Local_Railway"
	_world_root.add_child(rail_root)
	var routes := get_world_rail_routes()
	var stations := get_world_rail_stations()
	var route_data: Dictionary = routes[0]
	var points: PackedVector2Array = route_data["points"]
	var left_track_points := _get_offset_rail_route(points, -5.0)
	var right_track_points := _get_offset_rail_route(points, 5.0)
	var route_intersections := _count_rail_route_self_intersections(points)

	# Detect crossings from actual road segments, not by sampling arbitrary
	# points along the railway. The road geometry is never moved or cut.
	_rail_bridge_intervals = _build_rail_bridge_intervals(points)
	_add_rail_path(rail_root, "Mumbai_Local_Main_Line_Left", points, left_track_points, Color(0.34, 0.38, 0.42), true)
	_add_rail_path(rail_root, "Mumbai_Local_Main_Line_Right", points, right_track_points, Color(0.34, 0.38, 0.42), true)
	print("Mumbai Local route self-intersections: %d" % route_intersections)
	if route_intersections > 0:
		push_error("Mumbai Local route must not self-intersect.")

	# Stations remain at street/ground level. Crossing bridges are suppressed
	# around station approaches so the platforms and concourses stay accessible.
	for station in stations:
		_create_railway_station(rail_root, station, RAIL_BASE_DECK_HEIGHT + 0.42, points)
	print("Mumbai Local railway geometry: %d stations, two parallel running lines, matching track gauge and smooth curve." % stations.size())
	print("Mumbai Local railway: %d ground-level stations; %d grade-separated train overpasses; existing roads left continuous." % [stations.size(), _rail_bridge_intervals.size()])


func _build_rail_bridge_intervals(points: PackedVector2Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var total_length := _rail_route_length(points)
	if points.size() < 2 or total_length < 1.0:
		return result

	var station_distances: Array[float] = []
	for station in get_world_rail_stations():
		var station_index := clampi(int(station["route_index"]), 0, points.size() - 2)
		var station_distance := 0.0
		for index in range(station_index):
			station_distance += points[index].distance_to(points[index + 1])
		station_distances.append(station_distance)

	var crossing_distances: Array[float] = []
	var cumulative_distance := 0.0
	for rail_index in range(points.size() - 1):
		var rail_start := points[rail_index]
		var rail_finish := points[rail_index + 1]
		var rail_length := rail_start.distance_to(rail_finish)
		if rail_length < 1.0:
			continue
		for road_data in _road_segments_for_rail:
			# Existing road bridges already pass over obstacles; do not stack
			# another structure on top of those spans.
			if bool(road_data["is_bridge"]):
				continue
			var road_start: Vector2 = road_data["start"]
			var road_finish: Vector2 = road_data["finish"]
			var hit: Variant = Geometry2D.segment_intersects_segment(rail_start, rail_finish, road_start, road_finish)
			if not (hit is Vector2):
				continue
			var hit_point: Vector2 = hit
			var distance := cumulative_distance + rail_start.distance_to(hit_point)
			if distance < 90.0 or total_length - distance < 90.0:
				continue

			var near_station := false
			for station_distance in station_distances:
				var gap := absf(distance - station_distance)
				gap = minf(gap, total_length - gap)
				if gap < 155.0:
					near_station = true
					break
			if near_station:
				continue

			var duplicate := false
			for existing_distance in crossing_distances:
				if absf(existing_distance - distance) < 5.0:
					duplicate = true
					break
			if not duplicate:
				crossing_distances.append(distance)
		cumulative_distance += rail_length

	crossing_distances.sort()
	for distance in crossing_distances:
		var ramp_start := maxf(0.0, distance - RAIL_RAMP_LENGTH)
		var bridge_start := maxf(0.0, distance - RAIL_BRIDGE_HALF_SPAN)
		var bridge_end := minf(total_length, distance + RAIL_BRIDGE_HALF_SPAN)
		var ramp_end := minf(total_length, distance + RAIL_RAMP_LENGTH)
		if not result.is_empty():
			var last_index := result.size() - 1
			var last: Dictionary = result[last_index]
			if ramp_start <= float(last["ramp_end"]) + 18.0:
				last["bridge_end"] = maxf(float(last["bridge_end"]), bridge_end)
				last["ramp_end"] = maxf(float(last["ramp_end"]), ramp_end)
				result[last_index] = last
				continue
		result.append({
			"ramp_start": ramp_start,
			"bridge_start": bridge_start,
			"bridge_end": bridge_end,
			"ramp_end": ramp_end
		})
	return result


func get_world_rail_height_at_distance(distance: float) -> float:
	# This is the deck centre height; both track geometry and the train service
	# read the same profile so trains cannot float or sink at bridge approaches.
	var total_length := 0.0
	var routes := get_world_rail_routes()
	if routes.is_empty():
		return RAIL_BASE_DECK_HEIGHT
	var points: PackedVector2Array = routes[0]["points"]
	total_length = _rail_route_length(points)
	var sample_distance := clampf(distance, 0.0, total_length)
	for interval in _rail_bridge_intervals:
		var ramp_start := float(interval["ramp_start"])
		var bridge_start := float(interval["bridge_start"])
		var bridge_end := float(interval["bridge_end"])
		var ramp_end := float(interval["ramp_end"])
		if sample_distance < ramp_start or sample_distance > ramp_end:
			continue
		if sample_distance < bridge_start:
			var t_up := inverse_lerp(ramp_start, bridge_start, sample_distance)
			return lerpf(RAIL_BASE_DECK_HEIGHT, RAIL_BRIDGE_DECK_HEIGHT, t_up)
		if sample_distance <= bridge_end:
			return RAIL_BRIDGE_DECK_HEIGHT
		var t_down := inverse_lerp(bridge_end, ramp_end, sample_distance)
		return lerpf(RAIL_BRIDGE_DECK_HEIGHT, RAIL_BASE_DECK_HEIGHT, t_down)
	return RAIL_BASE_DECK_HEIGHT


func _create_railway_station(parent: Node3D, station: Dictionary, rail_height: float, route: PackedVector2Array) -> void:
	var station_name := str(station["name"])
	var route_index := int(station["route_index"])
	var station_position: Vector2 = station["position"]
	var previous_point := route[maxi(0, route_index - 1)]
	var next_point := route[mini(route_index + 1, route.size() - 1)]
	if route_index == 0:
		previous_point = route[route.size() - 2]
	var direction := (next_point - previous_point).normalized()
	var yaw := atan2(direction.x, direction.y)
	var station_root := Node3D.new()
	station_root.name = "Station_" + station_name.replace(" ", "_").replace("-", "_")
	station_root.position = Vector3(station_position.x, 0.0, station_position.y)
	station_root.rotation.y = yaw
	parent.add_child(station_root)
	var platform_top_y := rail_height + 0.52
	station_root.set_meta("station_name", station_name)
	station_root.set_meta("platform_top_y", platform_top_y)
	station_root.set_meta("station_axis", direction)

	# The running rails, sleepers and track bed are rendered once by the shared
	# mitered route. Do not redraw straight station-only rails over that route:
	# duplicated pieces caused visible overlaps at both platform approaches.
	for track_side in [-1.0, 1.0]:
		var platform_center: float = track_side * 13.0
		var platform_body := StaticBody3D.new()
		platform_body.name = "Passenger_Platform_%s" % ("East" if track_side > 0.0 else "West")
		platform_body.position = Vector3(platform_center, platform_top_y - 0.25, 0.0)
		platform_body.collision_layer = 1
		platform_body.collision_mask = 1
		station_root.add_child(platform_body)
		var platform_shape := BoxShape3D.new()
		platform_shape.size = Vector3(11.0, 0.5, 165.0)
		var platform_collision := CollisionShape3D.new()
		platform_collision.shape = platform_shape
		platform_body.add_child(platform_collision)
		var platform_visual := MeshInstance3D.new()
		var platform_mesh := BoxMesh.new()
		platform_mesh.size = platform_shape.size
		platform_visual.name = "Concrete_Platform"
		platform_visual.mesh = platform_mesh
		platform_visual.material_override = _make_material(Color(0.49, 0.49, 0.45), 0.94, 0.0)
		platform_body.add_child(platform_visual)
		var safety_strip := MeshInstance3D.new()
		var strip_mesh := BoxMesh.new()
		strip_mesh.size = Vector3(0.34, 0.045, 160.0)
		safety_strip.mesh = strip_mesh
		safety_strip.position = Vector3(-track_side * 5.0, 0.285, 0.0)
		safety_strip.material_override = _make_material(Color(0.92, 0.69, 0.13), 0.88, 0.0)
		platform_body.add_child(safety_strip)
		var canopy := MeshInstance3D.new()
		var canopy_mesh := BoxMesh.new()
		canopy_mesh.size = Vector3(12.0, 0.28, 130.0)
		canopy.mesh = canopy_mesh
		canopy.position = Vector3(platform_center, platform_top_y + 5.8, 0.0)
		canopy.material_override = _make_material(Color(0.13, 0.22, 0.27), 0.72, 0.18)
		station_root.add_child(canopy)
		for post_offset in [-54.0, -27.0, 0.0, 27.0, 54.0]:
			var post := MeshInstance3D.new()
			var post_mesh := BoxMesh.new()
			post_mesh.size = Vector3(0.22, 5.5, 0.22)
			post.mesh = post_mesh
			post.position = Vector3(platform_center, platform_top_y + 2.75, post_offset)
			post.material_override = _make_material(Color(0.38, 0.41, 0.41), 0.78, 0.0)
			station_root.add_child(post)
		for passenger_index in range(18):
			var passenger := Node3D.new()
			passenger.name = "Waiting_Passenger_%02d_%s" % [passenger_index, ("East" if track_side > 0.0 else "West")]
			passenger.add_to_group("station_waiting_passengers")
			passenger.set_meta("station_name", station_name)
			passenger.set_meta("platform_side", -2.0 if track_side < 0.0 else 1.0)
			passenger.set_meta("passenger_state", "waiting_on_platform")
			passenger.position = Vector3(track_side * _rng.randf_range(9.0, 15.0), platform_top_y + 0.10, _rng.randf_range(-72.0, 72.0))
			var body := MeshInstance3D.new()
			var body_mesh := CapsuleMesh.new()
			body_mesh.radius = 0.25
			body_mesh.height = 1.05
			body.mesh = body_mesh
			body.position.y = 0.43
			body.material_override = _make_material(_rng_from_station_color(passenger_index + (1 if track_side > 0.0 else 0)), 0.85, 0.0)
			passenger.add_child(body)
			var head := MeshInstance3D.new()
			var head_mesh := SphereMesh.new()
			head_mesh.radius = 0.18
			head_mesh.height = 0.36
			head.position.y = 1.00
			head.mesh = head_mesh
			head.material_override = _make_material(Color(0.48, 0.31, 0.22), 0.9, 0.0)
			passenger.add_child(head)
			station_root.add_child(passenger)
		var hall := Node3D.new()
		hall.name = "Large_Station_Concourse"
		hall.position = Vector3(track_side * 44.0, 0.0, 0.0)
		station_root.add_child(hall)
		var floor := MeshInstance3D.new()
		var floor_mesh := BoxMesh.new()
		floor_mesh.size = Vector3(40.0, 0.22, 62.0)
		floor.mesh = floor_mesh
		floor.position.y = 0.11
		floor.material_override = _make_material(Color(0.55, 0.54, 0.49), 0.96, 0.0)
		hall.add_child(floor)
		var roof := MeshInstance3D.new()
		var roof_mesh := BoxMesh.new()
		roof_mesh.size = Vector3(42.0, 0.55, 64.0)
		roof.mesh = roof_mesh
		roof.position.y = 6.8
		roof.material_override = _make_material(Color(0.13, 0.21, 0.25), 0.72, 0.12)
		hall.add_child(roof)
		for x_side in [-19.0, 19.0]:
			for z_side in [-26.0, 26.0]:
				var column := MeshInstance3D.new()
				var column_mesh := BoxMesh.new()
				column_mesh.size = Vector3(0.65, 6.5, 0.65)
				column.mesh = column_mesh
				column.position = Vector3(x_side, 3.25, z_side)
				column.material_override = _make_material(Color(0.77, 0.75, 0.68), 0.88, 0.0)
				hall.add_child(column)
		var shop_names: Array[String] = ["TEA & SNACKS", "TICKETS", "LOCAL MARKET"]
		for shop_index in range(shop_names.size()):
			var shop := Node3D.new()
			shop.name = "Station_Shop_%02d" % shop_index
			shop.position = Vector3(0.0, 0.0, -18.0 + float(shop_index) * 18.0)
			hall.add_child(shop)
			var shop_body := MeshInstance3D.new()
			var shop_mesh := BoxMesh.new()
			shop_mesh.size = Vector3(7.0, 2.8, 5.0)
			shop_body.mesh = shop_mesh
			shop_body.position.y = 1.4
			shop_body.material_override = _make_material(Color(0.69, 0.61, 0.45), 0.9, 0.0)
			shop.add_child(shop_body)
			var awning := MeshInstance3D.new()
			var awning_mesh := BoxMesh.new()
			awning_mesh.size = Vector3(7.4, 0.22, 5.3)
			awning.mesh = awning_mesh
			awning.position = Vector3(0.0, 2.75, 0.0)
			awning.material_override = _make_material(Color(0.76, 0.23, 0.12), 0.84, 0.0)
			shop.add_child(awning)
			var sign := Label3D.new()
			sign.text = shop_names[shop_index]
			sign.font_size = 28
			sign.pixel_size = 0.024
			sign.position = Vector3(0.0, 3.35, 2.5)
			sign.modulate = Color(1.0, 0.9, 0.64)
			shop.add_child(sign)
		var station_sign := Label3D.new()
		station_sign.name = "Station_Name_Sign"
		station_sign.text = station_name.to_upper()
		station_sign.font_size = 64
		station_sign.pixel_size = 0.018
		station_sign.position = Vector3(platform_center, platform_top_y + 7.2, 62.0)
		station_sign.rotation.y = PI
		station_sign.modulate = Color(1.0, 0.84, 0.37)
		station_root.add_child(station_sign)
	# Raised pedestrian footbridge at the end of the platforms.
	# Island passengers reach the street-side concourse without crossing either rail line.
	var footbridge := StaticBody3D.new()
	footbridge.name = "Station_Pedestrian_Footbridge"
	footbridge.position = Vector3(0.0, platform_top_y + 5.0, 90.0)
	footbridge.collision_layer = 1
	footbridge.collision_mask = 1
	station_root.add_child(footbridge)
	var footbridge_shape := BoxShape3D.new()
	footbridge_shape.size = Vector3(92.0, 0.5, 6.0)
	var footbridge_collision := CollisionShape3D.new()
	footbridge_collision.shape = footbridge_shape
	footbridge.add_child(footbridge_collision)
	var footbridge_visual := MeshInstance3D.new()
	var footbridge_mesh := BoxMesh.new()
	footbridge_mesh.size = footbridge_shape.size
	footbridge_visual.mesh = footbridge_mesh
	footbridge_visual.material_override = _make_material(Color(0.48, 0.50, 0.50), 0.88, 0.0)
	footbridge.add_child(footbridge_visual)
	var island_access_ramp := MeshInstance3D.new()
	var island_ramp_mesh := BoxMesh.new()
	island_ramp_mesh.size = Vector3(3.0, 5.2, 10.0)
	island_access_ramp.mesh = island_ramp_mesh
	island_access_ramp.position = Vector3(0.0, platform_top_y + 2.5, 84.0)
	island_access_ramp.material_override = _make_material(Color(0.48, 0.50, 0.50), 0.88, 0.0)
	station_root.add_child(island_access_ramp)
	var street_access_ramp := MeshInstance3D.new()
	var street_ramp_mesh := BoxMesh.new()
	street_ramp_mesh.size = Vector3(10.0, platform_top_y + 5.0, 6.0)
	street_access_ramp.mesh = street_ramp_mesh
	street_access_ramp.position = Vector3(50.0, (platform_top_y + 5.0) * 0.5, 90.0)
	street_access_ramp.material_override = _make_material(Color(0.48, 0.50, 0.50), 0.88, 0.0)
	station_root.add_child(street_access_ramp)
	# Shared island platform beside the inner side of the +5 m running line.
	var island_body := StaticBody3D.new()
	island_body.name = "Passenger_Platform_Island"
	island_body.position = Vector3(0.0, platform_top_y - 0.25, 0.0)
	island_body.collision_layer = 1
	island_body.collision_mask = 1
	station_root.add_child(island_body)
	var island_shape := BoxShape3D.new()
	island_shape.size = Vector3(5.0, 0.5, 165.0)
	var island_collision := CollisionShape3D.new()
	island_collision.shape = island_shape
	island_body.add_child(island_collision)
	var island_visual := MeshInstance3D.new()
	var island_mesh := BoxMesh.new()
	island_mesh.size = island_shape.size
	island_visual.name = "Island_Platform_Concrete"
	island_visual.mesh = island_mesh
	island_visual.material_override = _make_material(Color(0.49, 0.49, 0.45), 0.94, 0.0)
	island_body.add_child(island_visual)
	for edge_x in [-2.30, 2.30]:
		var island_safety := MeshInstance3D.new()
		var island_strip := BoxMesh.new()
		island_strip.size = Vector3(0.20, 0.045, 160.0)
		island_safety.mesh = island_strip
		island_safety.position = Vector3(edge_x, 0.285, 0.0)
		island_safety.material_override = _make_material(Color(0.92, 0.69, 0.13), 0.88, 0.0)
		island_body.add_child(island_safety)
	for passenger_index in range(18):
		var passenger := Node3D.new()
		passenger.name = "Waiting_Passenger_Island_%02d" % passenger_index
		passenger.add_to_group("station_waiting_passengers")
		passenger.set_meta("station_name", station_name)
		passenger.set_meta("platform_side", -1.0)
		passenger.set_meta("passenger_state", "waiting_on_platform")
		passenger.position = Vector3(_rng.randf_range(-1.55, 1.55), platform_top_y + 0.10, _rng.randf_range(-72.0, 72.0))
		var passenger_body := MeshInstance3D.new()
		var passenger_mesh := CapsuleMesh.new()
		passenger_mesh.radius = 0.25
		passenger_mesh.height = 1.05
		passenger_body.mesh = passenger_mesh
		passenger_body.position.y = 0.43
		passenger_body.material_override = _make_material(_rng_from_station_color(passenger_index + 2), 0.85, 0.0)
		passenger.add_child(passenger_body)
		var passenger_head := MeshInstance3D.new()
		var passenger_head_mesh := SphereMesh.new()
		passenger_head_mesh.radius = 0.18
		passenger_head_mesh.height = 0.36
		passenger_head.mesh = passenger_head_mesh
		passenger_head.position.y = 1.00
		passenger_head.material_override = _make_material(Color(0.48, 0.31, 0.22), 0.9, 0.0)
		passenger.add_child(passenger_head)
		station_root.add_child(passenger)
	var main_sign := Label3D.new()
	main_sign.text = station_name.to_upper() + " LOCAL STATION"
	main_sign.font_size = 76
	main_sign.pixel_size = 0.018
	main_sign.position = Vector3(0.0, platform_top_y + 9.0, -94.0)
	main_sign.modulate = Color(1.0, 0.84, 0.37)
	station_root.add_child(main_sign)


func _rng_from_station_color(index: int) -> Color:
	var palette: Array[Color] = [
		Color(0.10, 0.30, 0.62), Color(0.65, 0.18, 0.13),
		Color(0.12, 0.39, 0.25), Color(0.78, 0.58, 0.16),
		Color(0.38, 0.22, 0.52), Color(0.70, 0.68, 0.61)
	]
	return palette[posmod(index, palette.size())]


func _add_rail_path(parent: Node3D, rail_name: String, points: PackedVector2Array, offset_points: PackedVector2Array, rail_color: Color, add_sleepers: bool) -> void:
	var breakpoints: Array[float] = [0.0]
	var total_length := _rail_route_length(points)
	var cumulative := 0.0
	for index in range(points.size() - 1):
		cumulative += points[index].distance_to(points[index + 1])
		breakpoints.append(cumulative)
	for interval in _rail_bridge_intervals:
		breakpoints.append(float(interval["ramp_start"]))
		breakpoints.append(float(interval["bridge_start"]))
		breakpoints.append(float(interval["bridge_end"]))
		breakpoints.append(float(interval["ramp_end"]))
	breakpoints.sort()

	var unique_breakpoints: Array[float] = []
	for value in breakpoints:
		var bounded := clampf(value, 0.0, total_length)
		if unique_breakpoints.is_empty() or absf(bounded - unique_breakpoints[unique_breakpoints.size() - 1]) > 0.1:
			unique_breakpoints.append(bounded)

	for index in range(unique_breakpoints.size() - 1):
		var distance_a := unique_breakpoints[index]
		var distance_b := unique_breakpoints[index + 1]
		if distance_b - distance_a < 1.0:
			continue
		var sample_a := _sample_offset_rail_route(points, offset_points, distance_a)
		var sample_b := _sample_offset_rail_route(points, offset_points, distance_b)
		var start_point: Vector2 = sample_a["position"]
		var finish_point: Vector2 = sample_b["position"]
		var start_height := get_world_rail_height_at_distance(distance_a)
		var finish_height := get_world_rail_height_at_distance(distance_b)
		_add_rail_segment_3d(parent, rail_name, start_point, finish_point, start_height, finish_height, rail_color, add_sleepers)


func _add_rail_segment_3d(parent: Node3D, rail_name: String, start: Vector2, finish: Vector2, start_height: float, finish_height: float, rail_color: Color, add_sleepers: bool) -> void:
	var start_3d := Vector3(start.x, start_height, start.y)
	var finish_3d := Vector3(finish.x, finish_height, finish.y)
	var delta := finish_3d - start_3d
	var length := delta.length()
	if length < 1.0:
		return
	var midpoint := (start_3d + finish_3d) * 0.5
	var basis := Basis.looking_at(delta.normalized(), Vector3.UP)
	var segment_root := Node3D.new()
	segment_root.name = rail_name + "_Track_Segment"
	segment_root.transform = Transform3D(basis, midpoint)
	parent.add_child(segment_root)

	var elevated_segment := maxf(start_height, finish_height) > RAIL_BASE_DECK_HEIGHT + 0.65
	var deck_width := 4.6
	var deck := StaticBody3D.new()
	deck.name = rail_name + ("_Overpass_Deck" if elevated_segment else "_Ground_Track_Bed")
	segment_root.add_child(deck)
	var deck_mesh := BoxMesh.new()
	deck_mesh.size = Vector3(deck_width, 0.36, length)
	var deck_visual := MeshInstance3D.new()
	deck_visual.name = "Concrete_Rail_Bed"
	deck_visual.mesh = deck_mesh
	deck_visual.material_override = _make_material(Color(0.16, 0.18, 0.20), 0.9, 0.0)
	deck.add_child(deck_visual)
	var deck_collision := CollisionShape3D.new()
	var deck_shape := BoxShape3D.new()
	deck_shape.size = deck_mesh.size
	deck_collision.shape = deck_shape
	deck.add_child(deck_collision)

	var rail_material := _make_material(rail_color, 0.42, 0.55)
	for side in [-1.0, 1.0]:
		var rail := MeshInstance3D.new()
		rail.name = "Steel_Rail"
		var rail_mesh := BoxMesh.new()
		rail_mesh.size = Vector3(0.28, 0.24, length)
		rail.mesh = rail_mesh
		rail.position = Vector3(side * 1.15, 0.29, 0.0)
		rail.material_override = rail_material
		segment_root.add_child(rail)

	if elevated_segment:
		# Raised rail spans have broad shoulders and physical parapets. These
		# stay on the train deck, while the road below remains untouched.
		for side in [-1.0, 1.0]:
			var parapet_body := StaticBody3D.new()
			parapet_body.name = "Train_Overpass_Parapet"
			parapet_body.position = Vector3(side * (deck_width * 0.5 - 0.22), 0.48, 0.0)
			segment_root.add_child(parapet_body)
			var parapet_mesh := BoxMesh.new()
			parapet_mesh.size = Vector3(0.34, 0.88, length)
			var parapet_visual := MeshInstance3D.new()
			parapet_visual.mesh = parapet_mesh
			parapet_visual.material_override = _make_material(Color(0.48, 0.51, 0.52), 0.82, 0.0)
			parapet_body.add_child(parapet_visual)
			var parapet_collision := CollisionShape3D.new()
			var parapet_shape := BoxShape3D.new()
			parapet_shape.size = parapet_mesh.size
			parapet_collision.shape = parapet_shape
			parapet_body.add_child(parapet_collision)

	if add_sleepers:
		var sleeper_count := maxi(1, int(length / 7.0))
		for sleeper_index in range(sleeper_count):
			var t := (float(sleeper_index) + 0.5) / float(sleeper_count)
			var sleeper := MeshInstance3D.new()
			sleeper.name = "Rail_Sleeper"
			var sleeper_mesh := BoxMesh.new()
			sleeper_mesh.size = Vector3(3.5, 0.14, 0.55)
			sleeper.mesh = sleeper_mesh
			sleeper.position = Vector3(0.0, 0.18, (t - 0.5) * length)
			sleeper.material_override = rail_material
			segment_root.add_child(sleeper)


func _rail_route_length(points: PackedVector2Array) -> float:
	var total := 0.0
	for index in range(points.size() - 1):
		total += points[index].distance_to(points[index + 1])
	return total


func _rail_distance_at_index(points: PackedVector2Array, route_index: int) -> float:
	var distance := 0.0
	var last_index := clampi(route_index, 0, points.size() - 1)
	for index in range(last_index):
		distance += points[index].distance_to(points[index + 1])
	return distance


func _sample_rail_route(points: PackedVector2Array, distance: float) -> Dictionary:
	var total := _rail_route_length(points)
	var remaining := clampf(distance, 0.0, maxf(total, 0.001))
	for index in range(points.size() - 1):
		var start := points[index]
		var finish := points[index + 1]
		var segment_length := start.distance_to(finish)
		if remaining <= segment_length or index == points.size() - 2:
			var direction := (finish - start).normalized()
			var t := clampf(remaining / maxf(segment_length, 0.001), 0.0, 1.0)
			return {"position": start.lerp(finish, t), "direction": direction}
		remaining -= segment_length
	return {"position": points[0], "direction": Vector2(0.0, 1.0)}


# -----------------------------------------------------------------------------
# CIVIC LANDMARKS AND CITY DESTINATIONS
# -----------------------------------------------------------------------------

func _create_civic_landmarks_and_special_districts() -> void:
	var special_root := Node3D.new()
	special_root.name = "Civic_Landmarks_Malls_And_Nightlife"
	_world_root.add_child(special_root)
	_add_special_solid(special_root, "Bombay_City_Hospital", Vector3(650, 0.0, 900), Vector3(100, 30, 78), Color(0.83, 0.84, 0.80))
	_add_special_solid(special_root, "Central_Police_Station", Vector3(-650, 0.0, 900), Vector3(72, 18, 58), Color(0.62, 0.69, 0.73))
	_add_special_solid(special_root, "Central_School_College", Vector3(-650, 0.0, 150), Vector3(100, 16, 70), Color(0.80, 0.72, 0.57))
	# Commercial destinations are created below in reserved city blocks.
	_add_special_solid(special_root, "Gateway_Landmark_Left_Pillar", Vector3(650, 0.0, 4100), Vector3(9, 34, 10), Color(0.70, 0.59, 0.43))
	_add_special_solid(special_root, "Gateway_Landmark_Right_Pillar", Vector3(690, 0.0, 4100), Vector3(9, 34, 10), Color(0.70, 0.59, 0.43))
	_add_special_solid(special_root, "Gateway_Landmark_Arch", Vector3(670, 31.0, 4100), Vector3(55, 6, 12), Color(0.73, 0.62, 0.47))
	_add_special_solid(special_root, "Heritage_Terminal_Main", Vector3(50, 0.0, 2850), Vector3(155, 30, 72), Color(0.70, 0.61, 0.47))
	_add_special_solid(special_root, "Heritage_Terminal_Tower_Left", Vector3(-18, 0.0, 2850), Vector3(22, 52, 24), Color(0.68, 0.57, 0.43))
	_add_special_solid(special_root, "Heritage_Terminal_Tower_Right", Vector3(118, 0.0, 2850), Vector3(22, 52, 24), Color(0.68, 0.57, 0.43))
	_add_special_solid(special_root, "Bombay_City_Stadium", Vector3(1200, 0.0, 3700), Vector3(190, 24, 135), Color(0.54, 0.58, 0.56))
	_add_special_solid(special_root, "Navi_Mumbai_IT_Tower_One", Vector3(4900, 0.0, -1800), Vector3(48, 105, 48), Color(0.47, 0.58, 0.65))
	_add_special_solid(special_root, "Navi_Mumbai_IT_Tower_Two", Vector3(5000, 0.0, -1800), Vector3(48, 82, 48), Color(0.55, 0.65, 0.70))
	_add_special_solid(special_root, "East_Industrial_Warehouse", Vector3(5350, 0.0, 1650), Vector3(145, 18, 85), Color(0.57, 0.57, 0.52))
	_add_special_solid(special_root, "Film_City_Sound_Stage_A", Vector3(-2050, 0.0, -2850), Vector3(100, 16, 72), Color(0.43, 0.45, 0.45))
	_add_special_solid(special_root, "Film_City_Sound_Stage_B", Vector3(-1700, 0.0, -3150), Vector3(85, 14, 65), Color(0.50, 0.48, 0.43))
	_add_special_solid(special_root, "West_Coast_Hotel", Vector3(-5200, 0.0, -1550), Vector3(58, 34, 65), Color(0.74, 0.67, 0.55))
	_add_special_solid(special_root, "West_Coast_Club_One", Vector3(-5050, 0.0, -1450), Vector3(42, 14, 38), Color(0.30, 0.23, 0.37))
	_add_special_solid(special_root, "West_Coast_Club_Two", Vector3(-4950, 0.0, -1550), Vector3(38, 12, 34), Color(0.32, 0.20, 0.29))
	_add_emissive_sign(special_root, "West_Club_Neon_Sign", Vector3(-5050, 10.0, -1429), Vector3(22, 3, 0.35), Color(0.95, 0.20, 0.55))
	_add_emissive_sign(special_root, "Central_Market_Sign", Vector3(1000, 12.0, 1152), Vector3(35, 3, 0.35), Color(1.0, 0.55, 0.15))
	_add_flat_ellipsoid(special_root, "Central_City_Park_Pond", Vector3(1300, 0.06, 1450), Vector3(110, 0.08, 70), Color(0.06, 0.30, 0.39))
	_add_box_visual(special_root, "Central_City_Park_Green", Vector3(260, 0.10, 190), Vector3(1300, 0.02, 1450), Color(0.12, 0.34, 0.15))
	_create_commercial_landmarks(special_root)


func _create_commercial_landmarks(parent: Node3D) -> void:
	# These large complexes occupy reserved blocks in the district grids.
	# They add recognisable city destinations instead of repeating house-sized
	# blocks across every neighbourhood.
	_create_shopping_complex(parent, "West_Mumbai_Shopping_Mall", Vector2(-4200.0, -1185.0), Vector2(100.0, 82.0), 7, Color(0.88, 0.36, 0.18))
	_create_shopping_complex(parent, "Central_Mumbai_Mega_Mall", Vector2(1020.0, 1020.0), Vector2(108.0, 88.0), 8, Color(0.95, 0.64, 0.18))
	_create_shopping_complex(parent, "South_Mumbai_Heritage_Arcade", Vector2(345.0, 2470.0), Vector2(94.0, 78.0), 5, Color(0.72, 0.48, 0.26))
	_create_shopping_complex(parent, "Navi_Mumbai_City_Centre", Vector2(4885.0, -1935.0), Vector2(102.0, 84.0), 8, Color(0.20, 0.65, 0.78))
	_create_shopping_complex(parent, "Thane_Regional_Mall", Vector2(3110.0, -3185.0), Vector2(92.0, 76.0), 6, Color(0.30, 0.67, 0.46))

	# A real industrial cluster: production hall, dispatch warehouse,
	# loading docks and two exhaust stacks, grouped in East Mumbai.
	var factory_center := Vector2(4450.0, 100.0)
	_add_special_solid(parent, "East_Mumbai_Manufacturing_Plant", Vector3(factory_center.x, 0.0, factory_center.y), Vector3(82.0, 24.0, 60.0), Color(0.48, 0.52, 0.50))
	_add_special_solid(parent, "East_Mumbai_Dispatch_Warehouse", Vector3(factory_center.x, 0.0, factory_center.y + 43.0), Vector3(70.0, 15.0, 28.0), Color(0.58, 0.57, 0.51))
	_add_special_solid(parent, "East_Mumbai_Factory_Stack_A", Vector3(factory_center.x - 28.0, 24.0, factory_center.y - 20.0), Vector3(7.0, 38.0, 7.0), Color(0.39, 0.42, 0.41))
	_add_special_solid(parent, "East_Mumbai_Factory_Stack_B", Vector3(factory_center.x - 10.0, 24.0, factory_center.y - 20.0), Vector3(7.0, 31.0, 7.0), Color(0.43, 0.44, 0.41))
	_add_box_visual(parent, "East_Factory_Loading_Bay_Red", Vector3(25.0, 7.0, 0.24), Vector3(factory_center.x - 18.0, 6.0, factory_center.y + 30.3), Color(0.68, 0.22, 0.13))
	_add_box_visual(parent, "East_Factory_Loading_Bay_Blue", Vector3(25.0, 7.0, 0.24), Vector3(factory_center.x + 18.0, 6.0, factory_center.y + 30.3), Color(0.16, 0.34, 0.53))


func _create_shopping_complex(parent: Node3D, complex_name: String, center: Vector2, footprint: Vector2, floors: int, sign_color: Color) -> void:
	var building_height := float(floors) * 3.8
	var main_width := footprint.x * 0.78
	var main_depth := footprint.y * 0.68
	var building_size := Vector3(main_width, building_height, main_depth)
	var base_color := Color(0.56, 0.61, 0.63) if floors >= 7 else Color(0.69, 0.61, 0.50)
	_add_special_solid(parent, complex_name + "_Main_Building", Vector3(center.x, 0.0, center.y), building_size, base_color)

	# Layered glass frontage and horizontal floor bands make these read as
	# shopping destinations rather than one unbroken rectangular block.
	_add_box_visual(parent, complex_name + "_Glass_Front", Vector3(main_width * 0.82, building_height * 0.60, 0.42), Vector3(center.x, building_height * 0.55, center.y + main_depth * 0.5 + 0.25), Color(0.12, 0.28, 0.36))
	_add_box_visual(parent, complex_name + "_Lower_Shopfront", Vector3(main_width * 0.88, 3.2, 0.48), Vector3(center.x, 2.0, center.y + main_depth * 0.5 + 0.30), Color(0.20, 0.30, 0.34))
	_add_box_visual(parent, complex_name + "_Roof_Parapet", Vector3(main_width + 1.2, 1.2, main_depth + 1.2), Vector3(center.x, building_height + 0.6, center.y), Color(0.39, 0.43, 0.45))
	_add_emissive_sign(parent, complex_name + "_Main_Sign", Vector3(center.x, building_height - 2.0, center.y + main_depth * 0.5 + 0.56), Vector3(main_width * 0.58, 1.9, 0.22), sign_color)

	# Low retail wings sit within the same road-bounded block, leaving the
	# surrounding carriageways and footpaths unobstructed.
	var wing_width := footprint.x * 0.25
	var wing_depth := footprint.y * 0.18
	var wing_offset_x := footprint.x * 0.28
	var wing_center_z := center.y + main_depth * 0.5 + wing_depth * 0.5 + 0.8
	_add_special_solid(parent, complex_name + "_Retail_Wing_Left", Vector3(center.x - wing_offset_x, 0.0, wing_center_z), Vector3(wing_width, 7.0, wing_depth), Color(0.72, 0.70, 0.64))
	_add_special_solid(parent, complex_name + "_Retail_Wing_Right", Vector3(center.x + wing_offset_x, 0.0, wing_center_z), Vector3(wing_width, 7.0, wing_depth), Color(0.67, 0.69, 0.68))


func _add_special_solid(parent: Node3D, node_name: String, center: Vector3, dimensions: Vector3, color: Color) -> void:
	# Keep all major authored buildings and landmark footprints clear of the
	# railway envelope. Airport runway/terminal and port infrastructure are
	# explicitly exempt because they are separate transport precincts.
	var transport_infrastructure := node_name.begins_with("Airport_") or node_name.begins_with("Port_")
	if not transport_infrastructure:
		var rail_clearance := maxf(dimensions.x, dimensions.z) * 0.5 + 38.0
		if _near_railway_corridor(center.x, center.z, rail_clearance):
			push_warning("Skipped %s: its footprint overlaps the Mumbai Local rail safety corridor." % node_name)
			return
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	parent.add_child(body)
	var collision := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = dimensions
	collision.shape = box_shape
	collision.position = Vector3(0.0, dimensions.y * 0.5, 0.0)
	body.add_child(collision)
	var visual := MeshInstance3D.new()
	visual.name = node_name + "_Visual"
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	visual.mesh = mesh
	visual.position = Vector3(0.0, dimensions.y * 0.5, 0.0)
	visual.material_override = _make_material(color, 0.88, 0.0)
	body.add_child(visual)

func _add_emissive_sign(parent: Node3D, node_name: String, world_position: Vector3, dimensions: Vector3, color: Color) -> void:
	var sign_mesh := MeshInstance3D.new()
	sign_mesh.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	sign_mesh.mesh = mesh
	sign_mesh.position = world_position
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.3
	material.roughness = 0.45
	sign_mesh.material_override = material
	parent.add_child(sign_mesh)


# -----------------------------------------------------------------------------
# EVENING SKY AND SUN
# -----------------------------------------------------------------------------

func _setup_evening_environment() -> void:
	var scene_root := get_tree().current_scene
	var world_environment: WorldEnvironment = null
	if scene_root != null:
		world_environment = scene_root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if world_environment == null:
		world_environment = WorldEnvironment.new()
		world_environment.name = "Bombay_Evening_WorldEnvironment"
		_world_root.add_child(world_environment)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.67, 0.73)
	environment.ambient_light_energy = 0.78
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color(0.58, 0.67, 0.75)
	environment.fog_depth_begin = 1800.0
	environment.fog_depth_end = 5200.0
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = environment

	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.28, 0.50)
	sky_material.sky_horizon_color = Color(0.58, 0.72, 0.82)
	sky_material.ground_bottom_color = Color(0.16, 0.19, 0.22)
	sky_material.ground_horizon_color = Color(0.48, 0.56, 0.62)
	sky.sky_material = sky_material
	environment.sky = sky
	world_environment.environment = environment

	var sun: DirectionalLight3D = null
	if scene_root != null:
		sun = scene_root.find_child("Sun", true, false) as DirectionalLight3D
	if sun == null:
		sun = DirectionalLight3D.new()
		sun.name = "Bombay_Evening_Sun"
		_world_root.add_child(sun)
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.light_energy = 1.15
	sun.shadow_enabled = true


# -----------------------------------------------------------------------------
# PLAYER CAMERA: uses the existing CameraPivot and Camera3D in player.tscn.
# -----------------------------------------------------------------------------

func _configure_existing_player_camera() -> void:
	var scene_root := get_tree().current_scene
	if scene_root == null:
		return
	_camera_pivot = scene_root.find_child("CameraPivot", true, false) as Node3D
	_player_body = scene_root.find_child("Danny", true, false) as CharacterBody3D
	_game_camera = scene_root.find_child("Camera3D", true, false) as Camera3D
	if _camera_pivot == null or _game_camera == null:
		push_warning("CameraPivot / Camera3D not found; keeping the scene camera settings.")
		return
	_camera_pivot.position = Vector3(0.0, 1.35, 0.0)
	_camera_yaw = _camera_pivot.rotation.y
	_apply_camera_mode()
	print("Bombay City: third-person camera configured.")


func _apply_camera_mode() -> void:
	if _game_camera == null:
		return
	var mode: Dictionary = _camera_modes[_camera_mode]
	_game_camera.position = mode["offset"]
	_camera_pitch = float(mode["pitch"])
	_game_camera.rotation = Vector3(_camera_pitch, 0.0, 0.0)
	_camera_pivot.rotation.y = _camera_yaw
	_game_camera.fov = float(mode["fov"])
	_game_camera.near = 0.10
	_game_camera.far = 3000.0
	_game_camera.current = true


func _unhandled_input(event: InputEvent) -> void:
	if _camera_pivot == null or _game_camera == null:
		return
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_RIGHT:
			_camera_dragging = mouse_button.pressed
	elif event is InputEventMouseMotion and _camera_dragging:
		var mouse_motion := event as InputEventMouseMotion
		_orbit_camera(mouse_motion.relative)
	elif event is InputEventScreenDrag:
		var screen_drag := event as InputEventScreenDrag
		_orbit_camera(screen_drag.relative)
	elif event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_C:
			_camera_mode = (_camera_mode + 1) % _camera_modes.size()
			_apply_camera_mode()


func _orbit_camera(relative_motion: Vector2) -> void:
	_camera_yaw -= relative_motion.x * 0.004
	_camera_pitch = clampf(_camera_pitch - relative_motion.y * 0.003, deg_to_rad(-38.0), deg_to_rad(-5.0))
	_camera_pivot.rotation.y = _camera_yaw
	_game_camera.rotation = Vector3(_camera_pitch, 0.0, 0.0)


# -----------------------------------------------------------------------------
# PLAYER START AREA: collision only. The land material remains continuous,
# so there is no contrasting square platform under Danny.
# -----------------------------------------------------------------------------

func _create_danny_starting_ground() -> void:
	# Collision-only safety surface; all visible ground remains part of the map.
	var ground := StaticBody3D.new()
	ground.name = "Danny_Starting_Ground_Collision"
	ground.position = Vector3(0.0, -0.55, 0.0)
	_world_root.add_child(ground)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(920.0, 1.0, 920.0)
	collision.shape = shape
	ground.add_child(collision)


# -----------------------------------------------------------------------------
# SHARED MESH / COLLISION HELPERS
# -----------------------------------------------------------------------------

func _add_colored_multimesh(parent: Node3D, batch_name: String, transforms: Array[Transform3D], colors: Array[Color], center: Vector2, bounds: Vector2, max_height: float, source_mesh: Mesh = null) -> void:
	if transforms.is_empty():
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	if source_mesh == null:
		var box := BoxMesh.new()
		box.size = Vector3.ONE
		multimesh.mesh = box
	else:
		multimesh.mesh = source_mesh
	multimesh.instance_count = transforms.size()
	var center_offset := Vector3(center.x, 0.0, center.y)
	for i in range(transforms.size()):
		var local_transform := transforms[i]
		local_transform.origin -= center_offset
		multimesh.set_instance_transform(i, local_transform)
		multimesh.set_instance_color(i, colors[i] if i < colors.size() else Color.WHITE)
	multimesh.custom_aabb = AABB(Vector3(-bounds.x * 0.5, -2.0, -bounds.y * 0.5), Vector3(bounds.x, max_height + 8.0, bounds.y))
	var instance := MultiMeshInstance3D.new()
	instance.name = batch_name
	instance.multimesh = multimesh
	instance.position = center_offset
	instance.material_override = _make_vertex_color_material()
	instance.visibility_range_end = 3000.0
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)


func _make_vertex_color_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.WHITE
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.88
	return material


func _scaled_transform(world_position: Vector3, dimensions: Vector3) -> Transform3D:
	return Transform3D(Basis.from_scale(dimensions), world_position)


func _append_box_faces(faces: PackedVector3Array, center: Vector3, size: Vector3) -> void:
	var half := size * 0.5
	var p: Array[Vector3] = [
		center + Vector3(-half.x, -half.y, -half.z),
		center + Vector3(half.x, -half.y, -half.z),
		center + Vector3(half.x, half.y, -half.z),
		center + Vector3(-half.x, half.y, -half.z),
		center + Vector3(-half.x, -half.y, half.z),
		center + Vector3(half.x, -half.y, half.z),
		center + Vector3(half.x, half.y, half.z),
		center + Vector3(-half.x, half.y, half.z)
	]
	var triangle_indices: Array[int] = [0, 2, 1, 0, 3, 2, 4, 5, 6, 4, 6, 7, 0, 1, 5, 0, 5, 4, 2, 3, 7, 2, 7, 6, 1, 2, 6, 1, 6, 5, 3, 0, 4, 3, 4, 7]
	for index in triangle_indices:
		faces.append(p[index])


func _add_concave_collision(parent: Node3D, collision_name: String, faces: PackedVector3Array) -> void:
	if faces.is_empty():
		return
	var body := StaticBody3D.new()
	body.name = collision_name
	parent.add_child(body)
	var collision := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	collision.shape = shape
	body.add_child(collision)


func _add_box_visual(parent: Node3D, node_name: String, dimensions: Vector3, world_position: Vector3, color: Color) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	visual.mesh = mesh
	visual.position = world_position
	visual.material_override = _make_material(color, 0.90, 0.0)
	parent.add_child(visual)
	return visual


func _make_material(color: Color, roughness_value: float, metallic_value: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness_value
	material.metallic = metallic_value
	return material


func _shuffle_vector2_array(values: Array[Vector2]) -> void:
	for i in range(values.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var temporary := values[i]
		values[i] = values[j]
		values[j] = temporary
