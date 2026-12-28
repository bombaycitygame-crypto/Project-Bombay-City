extends Node3D

# PROJECT BOMBAY CITY - WORLD BLOCKOUT V1
# Godot 4.4 / 4.5 compatible GDScript.
# Scale: 1 Godot unit = 1 metre. Danny remains approximately 1.8 m tall.
# World envelope: 12,500 m x 10,000 m = 125 km^2 (design target envelope).
# The 5x Vice City comparison is a project target, not a verified Rockstar measurement.

const WORLD_WIDTH := 12500.0
const WORLD_DEPTH := 10000.0
const BUILDING_TARGET := 7000
const SMALL_STRUCTURE_TARGET := 3000
const FOREST_TREE_TARGET := 1200
const ROAD_Y := 0.04
const WATER_Y := -1.25
const CELL_ROAD_WIDTH := 9.0
const DHARAVI_ALLEY_WIDTH := 5.0

var _rng := RandomNumberGenerator.new()
var _world_root: Node3D
var _camera_pivot: Node3D
var _game_camera: Camera3D
var _camera_yaw := 0.0
var _camera_pitch := -0.20
var _camera_dragging := false
var _camera_mode := 1
var _camera_modes: Array[Dictionary] = [
    {"name": "Close", "offset": Vector3(0.0, 2.6, 6.0), "pitch": -0.40, "fov": 68.0},
    {"name": "Third Person", "offset": Vector3(0.0, 3.4, 8.5), "pitch": -0.39, "fov": 72.0},
    {"name": "Wide", "offset": Vector3(0.0, 4.8, 12.5), "pitch": -0.38, "fov": 75.0},
    {"name": "Cinematic", "offset": Vector3(0.0, 7.0, 18.0), "pitch": -0.37, "fov": 78.0},
    {"name": "Local Overview", "offset": Vector3(0.0, 72.0, 0.1), "pitch": -1.52, "fov": 62.0}
]


func _ready() -> void:
    _rng.seed = 20261226
    build_world()
    call_deferred("_configure_existing_player_camera")


func build_world() -> void:
    if has_node("GeneratedBombayWorld"):
        reture

    _world_root = Node3D.new()
    _world_root.name = "GeneratedBombayWorld"
    add_child(_world_root)

    _setup_evening_environment()
    _create_ocean()
    _create_landmasses()
    _create_danny_starting_ground()
    _create_district_roads()
    _create_district_grid_connectors()
    _create_interdistrict_roads_and_bridges()
    _create_district_buildings()
    _create_additional_small_structures()
    _create_forest_reserve()
    _create_airport()
    _create_port_and_dockyard()
    _create_transit_network()
    _create_civic_landmarks_and_special_districts()
    _create_beaches_and_coastal_details()

    print("PROJECT BOMBAY CITY: world blockout generated.")
    print("Building target created: %d / %d" % [_building_count, BUILDING_TARGET])
    print("Small structure target created: %d / %d" % [_small_structure_count, SMALL_STRUCTURE_TARGET])
    print("Map envelope: %.1f km x %.1f km (%.1f km^2)." % [WORLD_WIDTH / 1000.0, WORLD_DEPTH / 1000.0, WORLD_WIDTH * WORLD_DEPTH / 1000000.0])


var _building_count := 0
var _small_structure_count := 0
var _land_polygons: Array[PackedVector2Array] = []


# -----------------------------------------------------------------------------
# MAP LAND / WATER
# -----------------------------------------------------------------------------

func _create_ocean() -> void:
    var ocean_body := StaticBody3D.new()
    ocean_body.name = "Arabian_Sea_Water"
    _world_root.add_child(ocean_body)

    var ocean_mesh := BoxMesh.new()
    ocean_mesh.size = Vector3(WORLD_WIDTH, 0.35, WORLD_DEPTH)

    var ocean_visual := MeshInstance3D.new()
    ocean_visual.name = "Ocean_Surface"
    ocean_visual.mesh = ocean_mesh
    ocean_visual.position = Vector3(0.0, WATER_Y, 0.0)
    ocean_visual.material_override = _make_material(Color(0.025, 0.20, 0.30), 0.22, 0.18)
    ocean_body.add_child(ocean_visual)


func _create_landmasses() -> void:
    # Coordinates are X/Z metres. North is -Z, South is +Z, West is -X, East is +X.
    _add_land_polygon("West_North_Mumbai_Land", PackedVector2Array([
        Vector2(-6150, -4650), Vector2(-3600, -4850), Vector2(-2350, -4450),
        Vector2(-1550, -3500), Vector2(-1450, -2200), Vector2(-1050, -1000),
        Vector2(-1150, 250), Vector2(-2250, 1350), Vector2(-4400, 1550),
        Vector2(-5900, 700), Vector2(-6200, -1800)
    ]), Color(0.25, 0.39, 0.25))

    _add_land_polygon("Central_South_Mumbai_Land", PackedVector2Array([
        Vector2(-1350, -1150), Vector2(1750, -1250), Vector2(2050, -550),
        Vector2(1900, 650), Vector2(2250, 2050), Vector2(1500, 4400),
        Vector2(650, 4850), Vector2(-600, 4650), Vector2(-1650, 3450),
        Vector2(-1900, 1550), Vector2(-1350, 250)
    ]), Color(0.39, 0.43, 0.34))

    _add_land_polygon("East_Navi_Thane_Land", PackedVector2Array([
        Vector2(2250, -4050), Vector2(5900, -3900), Vector2(6200, -2450),
        Vector2(6200, -700), Vector2(6100, 1500), Vector2(5300, 3400),
        Vector2(3450, 3750), Vector2(2250, 2600), Vector2(2050, 1000),
        Vector2(2350, -900)
    ]), Color(0.37, 0.43, 0.34))

    _add_land_polygon("Airport_Island", PackedVector2Array([
        Vector2(-1050, -4300), Vector2(1900, -4300), Vector2(2300, -3450),
        Vector2(1900, -2450), Vector2(1050, -1900), Vector2(-550, -2050),
        Vector2(-1250, -3150)
    ]), Color(0.36, 0.40, 0.32))

    _add_land_polygon("Bombay_Wildlife_Forest_Island", PackedVector2Array([
        Vector2(-6200, 1300), Vector2(-3200, 1050), Vector2(-2400, 1950),
        Vector2(-2550, 3800), Vector2(-3450, 4850), Vector2(-5350, 4900),
        Vector2(-6200, 3650)
    ]), Color(0.12, 0.32, 0.15))

    _add_land_polygon("Harbour_Islet", PackedVector2Array([
        Vector2(600, 4850), Vector2(1500, 4780), Vector2(1900, 4900),
        Vector2(1600, 4950), Vector2(750, 4950)
    ]), Color(0.30, 0.40, 0.30))


func _add_land_polygon(
    polygon_name: String,
    points: PackedVector2Array,
    land_color: Color
) -> void:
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
# DISTRICTS AND ROAD NETWORK
# -----------------------------------------------------------------------------

func _district_specs() -> Array[Dictionary]:
    return [
        {"name": "West Mumbai", "center": Vector2(-4300, -1200), "size": Vector2(1450, 1400), "count": 900, "spacing": 38.0, "road_spacing": 220.0, "road_width": 9.0, "w_min": 12.0, "w_max": 25.0, "d_min": 10.0, "d_max": 23.0, "floors_min": 2, "floors_max": 8, "kind": "residential"},
        {"name": "North Mumbai", "center": Vector2(-3800, -3300), "size": Vector2(2100, 1200), "count": 800, "spacing": 43.0, "road_spacing": 240.0, "road_width": 10.0, "w_min": 12.0, "w_max": 27.0, "d_min": 11.0, "d_max": 24.0, "floors_min": 1, "floors_max": 7, "kind": "suburban"},
        {"name": "Film City", "center": Vector2(-2000, -3000), "size": Vector2(900, 650), "count": 200, "spacing": 30.0, "road_spacing": 180.0, "road_width": 10.0, "w_min": 12.0, "w_max": 28.0, "d_min": 12.0, "d_max": 25.0, "floors_min": 1, "floors_max": 4, "kind": "studio"},
        {"name": "Dharavi", "center": Vector2(-1800, -500), "size": Vector2(1350, 1000), "count": 1500, "spacing": 25.0, "road_spacing": 150.0, "road_width": DHARAVI_ALLEY_WIDTH, "w_min": 7.0, "w_max": 15.0, "d_min": 7.0, "d_max": 16.0, "floors_min": 1, "floors_max": 4, "kind": "dharavi"},
        {"name": "Central Mumbai", "center": Vector2(0, 500), "size": Vector2(1550, 1400), "count": 1100, "spacing": 38.0, "road_spacing": 240.0, "road_width": 11.0, "w_min": 14.0, "w_max": 30.0, "d_min": 12.0, "d_max": 28.0, "floors_min": 3, "floors_max": 13, "kind": "commercial"},
        {"name": "South Mumbai", "center": Vector2(300, 3000), "size": Vector2(1600, 1450), "count": 800, "spacing": 43.0, "road_spacing": 250.0, "road_width": 12.0, "w_min": 16.0, "w_max": 34.0, "d_min": 14.0, "d_max": 30.0, "floors_min": 3, "floors_max": 18, "kind": "heritage_cbd"},
        {"name": "East Mumbai", "center": Vector2(3700, 100), "size": Vector2(1750, 1950), "count": 900, "spacing": 43.0, "road_spacing": 250.0, "road_width": 11.0, "w_min": 13.0, "w_max": 32.0, "d_min": 12.0, "d_max": 30.0, "floors_min": 2, "floors_max": 12, "kind": "industrial_residential"},
        {"name": "Navi Mumbai", "center": Vector2(4500, -2100), "size": Vector2(1700, 1100), "count": 600, "spacing": 46.0, "road_spacing": 260.0, "road_width": 11.0, "w_min": 15.0, "w_max": 34.0, "d_min": 14.0, "d_max": 30.0, "floors_min": 3, "floors_max": 14, "kind": "modern"},
        {"name": "Thane Extension", "center": Vector2(3100, -3300), "size": Vector2(1300, 850), "count": 200, "spacing": 40.0, "road_spacing": 230.0, "road_width": 10.0, "w_min": 13.0, "w_max": 28.0, "d_min": 12.0, "d_max": 24.0, "floors_min": 2, "floors_max": 9, "kind": "suburban"}
    ]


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

        var x := min_x
        while x <= max_x:
            _add_road_segment(_world_root, Vector2(x, min_z), Vector2(x, max_z), width, ROAD_Y, "Local_Road_" + str(spec["name"]).replace(" ", "_"), Color(0.12, 0.13, 0.14), false, false)
            x += spacing

        var z := min_z
        while z <= max_z:
            _add_road_segment(_world_root, Vector2(min_x, z), Vector2(max_x, z), width, ROAD_Y, "Local_Road_" + str(spec["name"]).replace(" ", "_"), Color(0.12, 0.13, 0.14), false, false)
            z += spacing


func _create_interdistrict_roads_and_bridges() -> void:
    # Main expressway ring: connects West, North, Airport, Navi, East and South.
    _add_road_path("Bombay_Outer_Expressway", PackedVector2Array([
        Vector2(-5000, -1200), Vector2(-4500, -2500), Vector2(-3400, -3900),
        Vector2(-1800, -3900), Vector2(100, -3800), Vector2(1500, -3400),
        Vector2(3000, -3300), Vector2(4700, -2500), Vector2(5200, -800),
        Vector2(5000, 900), Vector2(3900, 2600), Vector2(2100, 3500),
        Vector2(500, 3900), Vector2(-1200, 3000), Vector2(-2200, 1200),
        Vector2(-3500, 300), Vector2(-5000, -1200)
    ]), 28.0, 0.04, Color(0.075, 0.085, 0.095), true, true)

    # West to Central: main arterial and bridge across the channel.
    _add_road_path("West_Central_Arterial", PackedVector2Array([
        Vector2(-5000, -900), Vector2(-3650, -700), Vector2(-2600, -500),
        Vector2(-1500, -350), Vector2(-850, -250), Vector2(150, -150)
    ]), 20.0, 0.04, Color(0.10, 0.11, 0.12), true)

    # Central to East harbour bridge.
    _add_road_path("Central_East_Harbour_Bridge", PackedVector2Array([
        Vector2(850, 300), Vector2(1550, 250), Vector2(2350, 250), Vector2(3100, 180)
    ]), 24.0, 0.04, Color(0.10, 0.11, 0.12), true, true)

    # Airport link road.
    _add_road_path("Airport_Link", PackedVector2Array([
        Vector2(-800, -1100), Vector2(-650, -1850), Vector2(100, -2450), Vector2(950, -2850)
    ]), 18.0, 0.04, Color(0.10, 0.11, 0.12), true, true)

    # North / Thane / Navi connection.
    _add_road_path("North_East_Connector", PackedVector2Array([
        Vector2(-3100, -3900), Vector2(-1800, -4300), Vector2(0, -4300),
        Vector2(1800, -4100), Vector2(3000, -3450), Vector2(4200, -2850)
    ]), 22.0, 0.04, Color(0.09, 0.10, 0.11), true, true)

    # Central to South Mumbai coastal boulevard.
    _add_road_path("South_Mumbai_Boulevard", PackedVector2Array([
        Vector2(-300, 900), Vector2(350, 1650), Vector2(650, 2500),
        Vector2(450, 3450), Vector2(100, 4300)
    ]), 18.0, 0.04, Color(0.10, 0.11, 0.12), true)

    # East industrial / port connector.
    _add_road_path("East_Port_Connector", PackedVector2Array([
        Vector2(4200, 150), Vector2(4850, 950), Vector2(4750, 1850), Vector2(4200, 2700)
    ]), 20.0, 0.04, Color(0.09, 0.10, 0.11), true)

    # Forest reserve access bridge.
    _add_road_path("Wildlife_Forest_Access_Bridge", PackedVector2Array([
        Vector2(-5000, 1000), Vector2(-4950, 1450), Vector2(-4800, 1850)
    ]), 14.0, 0.04, Color(0.12, 0.13, 0.14), true, true)

    # Juhu / Versova / Worli coastal road.
    _add_road_path("West_Coastal_Road", PackedVector2Array([
        Vector2(-5850, -2500), Vector2(-5700, -1200), Vector2(-5550, 100),
        Vector2(-5100, 1100), Vector2(-4300, 1600)
    ]), 16.0, 0.04, Color(0.11, 0.12, 0.13), true)


func _add_road_path(
    road_name: String,
    points: PackedVector2Array,
    width: float,
    height: float,
    road_color: Color,
    add_marking: bool,
    is_bridge: bool = false
) -> void:
    for i in range(points.size() - 1):
        _add_road_segment(_world_root, points[i], points[i + 1], width, height, road_name, road_color, add_marking, is_bridge)


func _add_road_segment(
    parent: Node3D,
    start: Vector2,
    finish: Vector2,
    width: float,
    height: float,
    road_name: String,
    road_color: Color,
    add_marking: bool,
    is_bridge: bool
) -> void:
    var delta := finish - start
    var length := delta.length()
    if length < 1.0:
        return

    var midpoint := (start + finish) * 0.5
    var yaw := atan2(delta.x, delta.y)
    var road_size := Vector3(width, 0.08, length)

    var road_visual := MeshInstance3D.new()
    road_visual.name = road_name
    var road_mesh := BoxMesh.new()
    road_mesh.size = road_size
    road_visual.mesh = road_mesh
    road_visual.position = Vector3(midpoint.x, height, midpoint.y)
    road_visual.rotation.y = yaw
    road_visual.material_override = _make_material(road_color, 0.95, 0.0)
    parent.add_child(road_visual)

    if is_bridge:
        var bridge_body := StaticBody3D.new()
        bridge_body.name = road_name + "_Collision"
        bridge_body.position = Vector3(midpoint.x, height, midpoint.y)
        bridge_body.rotation.y = yaw
        parent.add_child(bridge_body)

        var bridge_collision := CollisionShape3D.new()
        var bridge_shape := BoxShape3D.new()
        bridge_shape.size = Vector3(width, 0.08, length)
        bridge_collision.shape = bridge_shape
        bridge_body.add_child(bridge_collision)

    if add_marking and width >= 16.0:
        var stripe := MeshInstance3D.new()
        stripe.name = road_name + "_Centre_Line"
        var stripe_mesh := BoxMesh.new()
        stripe_mesh.size = Vector3(0.32, 0.025, length * 0.82)
        stripe.mesh = stripe_mesh
        stripe.position = Vector3(midpoint.x, height + 0.055, midpoint.y)
        stripe.rotation.y = yaw
        stripe.material_override = _make_material(Color(0.95, 0.78, 0.28), 0.8, 0.0)
        parent.add_child(stripe)


# -----------------------------------------------------------------------------
# BUILDINGS: 7,000 DISTINCT PLACEMENTS, DRAWN IN DISTRICT BATCHES
# -----------------------------------------------------------------------------

func _create_district_buildings() -> void:
    for spec in _district_specs():
        _create_one_district_buildings(spec)


func _create_one_district_buildings(spec: Dictionary) -> void:
    var district_root := Node3D.new()
    district_root.name = "District_" + str(spec["name"]).replace(" ", "_")
    _world_root.add_child(district_root)

    var center: Vector2 = spec["center"]
    var size: Vector2 = spec["size"]
    var spacing := float(spec["spacing"])
    var rows := int(floor(size.y / spacing))
    var columns := int(floor(size.x / spacing))
    var candidates: Array[Vector2] = []

    for row in range(rows):
        for column in range(columns):
            var x := center.x - size.x * 0.5 + (float(column) + 0.5) * spacing
            var z := center.y - size.y * 0.5 + (float(row) + 0.5) * spacing
            if _near_local_road(x, z, center, size, float(spec["road_spacing"]), float(spec["road_width"])):
                continue
            # Keep Danny's existing spawn point at the world origin clear.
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
    var balcony_transforms: Array[Transform3D] = []
    var balcony_colors: Array[Color] = []
    var balcony_rail_transforms: Array[Transform3D] = []
    var balcony_rail_colors: Array[Color] = []
    var collision_faces := PackedVector3Array()

    var requested_count := int(spec["count"])
    var placed_count := mini(requested_count, candidates.size())
    var max_floors := int(spec["floors_max"])
    var kind := str(spec["kind"])

    for index in range(placed_count):
        var base_pos := candidates[index]
        var jitter_x := _rng.randf_range(-spacing * 0.12, spacing * 0.12)
        var jitter_z := _rng.randf_range(-spacing * 0.12, spacing * 0.12)
        var x := base_pos.x + jitter_x
        var z := base_pos.y + jitter_z

        var width := minf(_rng.randf_range(float(spec["w_min"]), float(spec["w_max"])), spacing * 0.82)
        var depth := minf(_rng.randf_range(float(spec["d_min"]), float(spec["d_max"])), spacing * 0.82)
        var floors := _rng.randi_range(int(spec["floors_min"]), max_floors)
        if kind == "dharavi":
            floors = _rng.randi_range(1, 4)
        if kind == "heritage_cbd" and index % 7 == 0:
            floors = _rng.randi_range(12, 18)

        var height := float(floors) * 3.25
        var wall_color := _district_wall_color(kind, index)
        var roof_color := _district_roof_color(kind, index)
        var body_size := Vector3(width, height, depth)
        var body_pos := Vector3(x, height * 0.5, z)

        body_transforms.append(_scaled_transform(body_pos, body_size))
        body_colors.append(wall_color)
        var roof_size := Vector3(width + 0.8, 0.40, depth + 0.8)
        var roof_pos := Vector3(x, height + 0.20, z)
        roof_transforms.append(_scaled_transform(roof_pos, roof_size))
        roof_colors.append(roof_color)
        _append_box_faces(collision_faces, body_pos, body_size)
        _append_box_faces(collision_faces, roof_pos, roof_size)

        # Front entrance and windows. The building faces +Z.
        door_transforms.append(_scaled_transform(Vector3(x, 1.20, z + depth * 0.5 + 0.09), Vector3(minf(1.9, width * 0.20), 2.4, 0.16)))
        door_colors.append(Color(0.27, 0.13, 0.075))

        var visible_floors := mini(floors, 6)
        var window_width := minf(2.2, width * 0.16)
        for floor_index in range(visible_floors):
            var window_y := float(floor_index) * 3.25 + 2.0
            for side in [-1.0, 1.0]:
                var window_pos := Vector3(
                    x + side * width * 0.25,
                    window_y,
                    z + depth * 0.5 + 0.10
                )
                window_transforms.append(_scaled_transform(window_pos, Vector3(window_width, 1.25, 0.12)))
                window_colors.append(Color(0.10, 0.31, 0.43))

        # Balconies appear on selected buildings, not every building.
        if floors >= 2 and index % 3 == 0 and kind != "dharavi":
            var balcony_y := 3.35
            var balcony_depth := 1.15
            var balcony_width := width * 0.62
            var balcony_pos := Vector3(
                x, balcony_y, z + depth * 0.5 + balcony_depth * 0.45
            )
            var balcony_size := Vector3(balcony_width, 0.20, balcony_depth)
            balcony_transforms.append(_scaled_transform(balcony_pos, balcony_size))
            _append_box_faces(collision_faces, balcony_pos, balcony_size)
            balcony_colors.append(Color(0.78, 0.76, 0.70))
            balcony_rail_transforms.append(_scaled_transform(
                Vector3(x, balcony_y + 0.53, z + depth * 0.5 + balcony_depth * 0.90),
                Vector3(balcony_width, 0.85, 0.12)
            ))
            balcony_rail_colors.append(Color(0.18, 0.21, 0.23))

    _add_colored_multimesh(district_root, "Building_Bodies", body_transforms, body_colors, center, size, 110.0)
    _add_colored_multimesh(district_root, "Building_Roofs", roof_transforms, roof_colors, center, size, 110.0)
    _add_colored_multimesh(district_root, "Building_Windows", window_transforms, window_colors, center, size, 110.0)
    _add_colored_multimesh(district_root, "Building_Doors", door_transforms, door_colors, center, size, 110.0)
    _add_colored_multimesh(district_root, "Building_Balconies", balcony_transforms, balcony_colors, center, size, 110.0)
    _add_colored_multimesh(district_root, "Balcony_Rails", balcony_rail_transforms, balcony_rail_colors, center, size, 110.0)
    _add_concave_collision(district_root, "Building_Collisions", collision_faces)

    _building_count += placed_count
    if placed_count < requested_count:
        push_warning("District %s placed %d of %d requested buildings. Increase its lot area or reduce spacing." % [str(spec["name"]), placed_count, requested_count])


func _near_local_road(
    x: float,
    z: float,
    center: Vector2,
    size: Vector2,
    road_spacing: float,
    road_width: float
) -> bool:
    var local_x := x - (center.x - size.x * 0.5)
    var local_z := z - (center.y - size.y * 0.5)
    var rem_x := fposmod(local_x, road_spacing)
    var rem_z := fposmod(local_z, road_spacing)
    var dx := minf(rem_x, road_spacing - rem_x)
    var dz := minf(rem_z, road_spacing - rem_z)
    return dx < road_width * 0.5 + 3.0 or dz < road_width * 0.5 + 3.0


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
# ADDITIONAL 3,000 SMALL STRUCTURES (DHARAVI SHACKS / KIOSKS / SHEDS)
# -----------------------------------------------------------------------------

func _create_additional_small_structures() -> void:
    _create_small_cluster("Dharavi_Blue_Roof_Structures", Vector2(-3000, -500), Vector2(800, 800), 1800, 16.0, true)
    _create_small_cluster("Central_Market_Kiosks", Vector2(1000, 650), Vector2(500, 450), 500, 20.0, false)
    _create_small_cluster("East_Market_Shops", Vector2(4700, 900), Vector2(520, 520), 350, 24.0, false)
    _create_small_cluster("Port_Storage_Sheds", Vector2(4550, 2500), Vector2(700, 500), 250, 30.0, false)
    _create_small_cluster("Forest_Ranger_Huts", Vector2(-4300, 3200), Vector2(1100, 850), 100, 75.0, false)


func _create_small_cluster(
    cluster_name: String,
    center: Vector2,
    size: Vector2,
    requested_count: int,
    spacing: float,
    blue_roofs: bool
) -> void:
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
            candidates.append(Vector2(x, z))
    _shuffle_vector2_array(candidates)

    var body_transforms: Array[Transform3D] = []
    var body_colors: Array[Color] = []
    var roof_transforms: Array[Transform3D] = []
    var roof_colors: Array[Color] = []
    var collision_faces := PackedVector3Array()
    var placed := mini(requested_count, candidates.size())

    for i in range(placed):
        var base := candidates[i]
        var width := minf(_rng.randf_range(5.0, 11.0), spacing * 0.82)
        var depth := minf(_rng.randf_range(5.0, 11.0), spacing * 0.82)
        var height := _rng.randf_range(2.8, 6.8)
        var pos := Vector3(base.x, height * 0.5, base.y)
        body_transforms.append(_scaled_transform(pos, Vector3(width, height, depth)))
        body_colors.append(Color(0.66, 0.59, 0.49) if blue_roofs else Color(0.68, 0.66, 0.58))
        var small_roof_size := Vector3(width + 0.45, 0.30, depth + 0.45)
        var small_roof_pos := Vector3(base.x, height + 0.15, base.y)
        roof_transforms.append(_scaled_transform(small_roof_pos, small_roof_size))
        _append_box_faces(collision_faces, small_roof_pos, small_roof_size)
        if blue_roofs:
            roof_colors.append(Color(0.035, 0.24 + _rng.randf_range(0.0, 0.16), 0.68 + _rng.randf_range(0.0, 0.22)))
        else:
            roof_colors.append(Color(0.30, 0.30, 0.28))
        _append_box_faces(collision_faces, pos, Vector3(width, height, depth))

    _add_colored_multimesh(cluster, "Small_Structure_Bodies", body_transforms, body_colors, center, size, 12.0)
    _add_colored_multimesh(cluster, "Small_Structure_Roofs", roof_transforms, roof_colors, center, size, 12.0)
    _add_concave_collision(cluster, "Small_Structure_Collisions", collision_faces)

    _small_structure_count += placed
    if placed < requested_count:
        push_warning("Small cluster %s placed %d of %d requested structures." % [cluster_name, placed, requested_count])


# -----------------------------------------------------------------------------
# FOREST / WILDLIFE RESERVE / LAKES / SAFARI TRACKS
# -----------------------------------------------------------------------------

func _create_forest_reserve() -> void:
    var forest_root := Node3D.new()
    forest_root.name = "Bombay_Wildlife_Forest_Reserve"
    _world_root.add_child(forest_root)

    var center := Vector2(-4550, 3250)
    var half_size := Vector2(1000, 820)

    # Low forested hill forms give the reserve a little terrain relief.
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

        trunk_transforms.append(_scaled_transform(
            Vector3(x, tree_height * 0.35, z),
            Vector3(trunk_width, tree_height * 0.70, trunk_width)
        ))
        trunk_colors.append(Color(0.25, 0.15, 0.08))

        canopy_transforms.append(_scaled_transform(
            Vector3(x, tree_height * 0.78, z),
            Vector3(tree_height * 0.75, tree_height * 0.68, tree_height * 0.75)
        ))
        canopy_colors.append(_forest_green(i))

    _add_colored_multimesh(forest_root, "Forest_Tree_Trunks", trunk_transforms, trunk_colors, center, Vector2(2400, 2000), 30.0, CylinderMesh.new())
    _add_colored_multimesh(forest_root, "Forest_Tree_Canopies", canopy_transforms, canopy_colors, center, Vector2(2400, 2000), 30.0, SphereMesh.new())

    # Two blue-green lakes inside the forest reserve.
    _add_flat_ellipsoid(forest_root, "Forest_Lake_One", Vector3(-4700, 0.06, 3150), Vector3(360, 0.08, 180), Color(0.06, 0.34, 0.43))
    _add_flat_ellipsoid(forest_root, "Forest_Lake_Two", Vector3(-3900, 0.06, 3600), Vector3(230, 0.08, 145), Color(0.06, 0.34, 0.43))

    # Winding safari access road / forest trail.
    _add_road_path("Forest_Safari_Track", PackedVector2Array([
        Vector2(-5550, 2650), Vector2(-5200, 3150), Vector2(-4750, 3700),
        Vector2(-4250, 3800), Vector2(-3700, 3400), Vector2(-3350, 2850)
    ]), 7.0, 0.13, Color(0.30, 0.25, 0.16), false, false)


func _forest_green(index: int) -> Color:
    var greens: Array[Color] = [
        Color(0.07, 0.25, 0.11),
        Color(0.10, 0.34, 0.14),
        Color(0.15, 0.40, 0.17),
        Color(0.19, 0.31, 0.12)
    ]
    return greens[index % greens.size()]


func _add_flat_ellipsoid(
    parent: Node3D,
    node_name: String,
    position: Vector3,
    scale_value: Vector3,
    color: Color
) -> void:
    var lake := MeshInstance3D.new()
    lake.name = node_name
    var mesh := SphereMesh.new()
    mesh.radius = 1.0
    mesh.height = 2.0
    lake.mesh = mesh
    lake.position = position
    lake.scale = scale_value
    lake.material_override = _make_material(color, 0.18, 0.05)
    parent.add_child(lake)


# -----------------------------------------------------------------------------
# AIRPORT / PORT / BEACHES
# -----------------------------------------------------------------------------

func _create_airport() -> void:
    var airport := Node3D.new()
    airport.name = "Mumbai_International_Airport"
    _world_root.add_child(airport)

    _add_box_visual(airport, "Airport_Runway", Vector3(1650, 0.18, 85), Vector3(300, 0.20, -3050), Color(0.12, 0.13, 0.14))
    _add_box_visual(airport, "Runway_Centre_Marking", Vector3(1450, 0.035, 0.7), Vector3(300, 0.31, -3050), Color(0.95, 0.94, 0.80))
    _add_box_visual(airport, "Airport_Terminal", Vector3(420, 22, 110), Vector3(700, 11.5, -2550), Color(0.68, 0.72, 0.73))
    _add_box_visual(airport, "Airport_Terminal_Glass", Vector3(350, 8, 4), Vector3(700, 15, -2493), Color(0.12, 0.35, 0.48))
    _add_box_visual(airport, "Airport_Parking", Vector3(340, 0.12, 100), Vector3(700, 0.18, -2430), Color(0.18, 0.19, 0.20))

    var airport_body := StaticBody3D.new()
    airport_body.name = "Airport_Runway_Collision"
    airport.add_child(airport_body)
    var airport_collision := CollisionShape3D.new()
    var airport_shape := BoxShape3D.new()
    airport_shape.size = Vector3(1650, 0.5, 85)
    airport_collision.shape = airport_shape
    airport_collision.position = Vector3(300, 0.0, -3050)
    airport_body.add_child(airport_collision)


func _create_port_and_dockyard() -> void:
    var port := Node3D.new()
    port.name = "Bombay_Port_And_Dockyard"
    _world_root.add_child(port)

    _add_box_visual(port, "Port_Quay", Vector3(1000, 1.0, 220), Vector3(4550, 0.15, 2550), Color(0.35, 0.36, 0.35))
    _add_box_visual(port, "Container_Terminal", Vector3(600, 0.8, 370), Vector3(4600, 0.65, 2200), Color(0.24, 0.26, 0.27))

    var container_colors: Array[Color] = [
        Color(0.65, 0.17, 0.10), Color(0.12, 0.28, 0.48),
        Color(0.70, 0.55, 0.14), Color(0.22, 0.40, 0.29)
    ]
    for row in range(4):
        for column in range(10):
            var color := container_colors[(row + column) % container_colors.size()]
            _add_box_visual(
                port,
                "Shipping_Container",
                Vector3(48, 12, 12),
                Vector3(4300 + float(column) * 55.0, 7.0 + float(row % 2) * 12.0, 2050 + float(row) * 17.0),
                color
            )

    # Container crane frames.
    for crane_index in range(4):
        var crane_x := 4050.0 + float(crane_index) * 260.0
        _add_box_visual(port, "Port_Crane_Leg_Left", Vector3(7, 65, 7), Vector3(crane_x, 32.5, 2450), Color(0.88, 0.40, 0.12))
        _add_box_visual(port, "Port_Crane_Leg_Right", Vector3(7, 65, 7), Vector3(crane_x + 90, 32.5, 2450), Color(0.88, 0.40, 0.12))
        _add_box_visual(port, "Port_Crane_Top", Vector3(110, 7, 7), Vector3(crane_x + 45, 65, 2450), Color(0.88, 0.40, 0.12))


func _create_beaches_and_coastal_details() -> void:
    _add_box_visual(_world_root, "Juhu_Beach_Sand", Vector3(950, 0.12, 95), Vector3(-5350, 0.05, -1600), Color(0.83, 0.76, 0.56))
    _add_box_visual(_world_root, "Versova_Beach_Sand", Vector3(700, 0.12, 75), Vector3(-5800, 0.05, -500), Color(0.86, 0.78, 0.58))
    _add_box_visual(_world_root, "Worli_Sea_Face_Promenade", Vector3(700, 0.20, 28), Vector3(-800, 0.14, 2100), Color(0.56, 0.57, 0.55))
    _add_box_visual(_world_root, "South_Coast_Beach", Vector3(900, 0.12, 85), Vector3(950, 0.05, 4400), Color(0.84, 0.77, 0.57))


# -----------------------------------------------------------------------------
# MESH BATCHING AND COLLISION HELPERS
# -----------------------------------------------------------------------------

func _add_colored_multimesh(
    parent: Node3D,
    batch_name: String,
    transforms: Array[Transform3D],
    colors: Array[Color],
    center: Vector2,
    bounds: Vector2,
    max_height: float,
    source_mesh: Mesh = null
) -> void:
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
        if i < colors.size():
            multimesh.set_instance_color(i, colors[i])
        else:
            multimesh.set_instance_color(i, Color.WHITE)

    # The batch is placed at its district centre, so its bounds and visibility
    # range are local to that district rather than the entire world origin.
    multimesh.custom_aabb = AABB(
        Vector3(-bounds.x * 0.5, -2.0, -bounds.y * 0.5),
        Vector3(bounds.x, max_height + 8.0, bounds.y)
    )

    var instance := MultiMeshInstance3D.new()
    instance.name = batch_name
    instance.multimesh = multimesh
    instance.position = center_offset
    instance.material_override = _make_vertex_color_material()
    instance.visibility_range_end = 2300.0
    instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(instance)


func _make_vertex_color_material() -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = Color.WHITE
    material.vertex_color_use_as_albedo = true
    material.roughness = 0.88
    return material


func _scaled_transform(position: Vector3, dimensions: Vector3) -> Transform3D:
    return Transform3D(Basis.from_scale(dimensions), position)


func _append_box_faces(
    faces: PackedVector3Array,
    center: Vector3,
    size: Vector3
) -> void:
    var half := size * 0.5
    var p: Array[Vector3] = [
        center + Vector3(-half.x, -half.y, -half.z),
        center + Vector3( half.x, -half.y, -half.z),
        center + Vector3( half.x,  half.y, -half.z),
        center + Vector3(-half.x,  half.y, -half.z),
        center + Vector3(-half.x, -half.y,  half.z),
        center + Vector3( half.x, -half.y,  half.z),
        center + Vector3( half.x,  half.y,  half.z),
        center + Vector3(-half.x,  half.y,  half.z)
    ]
    var triangle_indices: Array[int] = [
        0, 2, 1, 0, 3, 2,
        4, 5, 6, 4, 6, 7,
        0, 1, 5, 0, 5, 4,
        2, 3, 7, 2, 7, 6,
        1, 2, 6, 1, 6, 5,
        3, 0, 4, 3, 4, 7
    ]
    for index in triangle_indices:
        faces.append(p[index])


func _add_concave_collision(
    parent: Node3D,
    collision_name: String,
    faces: PackedVector3Array
) -> void:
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


func _add_box_visual(
    parent: Node3D,
    node_name: String,
    dimensions: Vector3,
    position: Vector3,
    color: Color
) -> MeshInstance3D:
    var visual := MeshInstance3D.new()
    visual.name = node_name
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    visual.mesh = mesh
    visual.position = position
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


# -----------------------------------------------------------------------------
# RAILWAY / METRO NETWORK
# -----------------------------------------------------------------------------

func _create_transit_network() -> void:
    var rail_root := Node3D.new()
    rail_root.name = "Mumbai_Railway_And_Metro_Network"
    _world_root.add_child(rail_root)

    var railway_path := PackedVector2Array([
        Vector2(-5550, -3000), Vector2(-4650, -1850), Vector2(-3500, -1000),
        Vector2(-2200, -450), Vector2(-900, 250), Vector2(250, 950),
        Vector2(1050, 1900), Vector2(1150, 2850), Vector2(2500, 2200),
        Vector2(3650, 900), Vector2(4550, -500), Vector2(4750, -2050)
    ])
    _add_rail_path(rail_root, "Western_Eastern_Railway", railway_path, 0.18, Color(0.25, 0.27, 0.29), true)

    var metro_path := PackedVector2Array([
        Vector2(-4000, -3500), Vector2(-3000, -2450), Vector2(-1800, -1600),
        Vector2(-350, -850), Vector2(1100, -200), Vector2(2600, -450),
        Vector2(3850, -1500), Vector2(4850, -2300)
    ])
    _add_rail_path(rail_root, "Elevated_Metro_Line", metro_path, 5.8, Color(0.34, 0.37, 0.40), false)

    # Representative stations along the rail / metro corridors.
    _add_special_solid(rail_root, "Andheri_Railway_Station", Vector3(-4100, 0.0, -1550), Vector3(95, 12, 42), Color(0.72, 0.68, 0.57))
    _add_special_solid(rail_root, "Central_Interchange_Station", Vector3(-250, 0.0, 600), Vector3(110, 15, 48), Color(0.72, 0.70, 0.62))
    _add_special_solid(rail_root, "South_Terminus_Station", Vector3(900, 0.0, 2850), Vector3(105, 18, 50), Color(0.68, 0.62, 0.51))
    _add_special_solid(rail_root, "Navi_Mumbai_Metro_Station", Vector3(4700, 0.0, -2150), Vector3(100, 13, 42), Color(0.66, 0.73, 0.75))


func _add_rail_path(
    parent: Node3D,
    rail_name: String,
    points: PackedVector2Array,
    rail_height: float,
    rail_color: Color,
    add_sleepers: bool
) -> void:
    var rail_material := _make_material(rail_color, 0.42, 0.55)
    for i in range(points.size() - 1):
        var start := points[i]
        var finish := points[i + 1]
        var delta := finish - start
        var length := delta.length()
        if length < 2.0:
            continue
        var perpendicular := Vector2(-delta.y, delta.x).normalized() * 1.15
        _add_road_segment(parent, start + perpendicular, finish + perpendicular, 0.30, rail_height, rail_name + "_Rail_Left", rail_color, false, false)
        _add_road_segment(parent, start - perpendicular, finish - perpendicular, 0.30, rail_height, rail_name + "_Rail_Right", rail_color, false, false)

        if add_sleepers:
            var sleeper_count := int(length / 24.0)
            var yaw := atan2(delta.x, delta.y)
            for sleeper_index in range(sleeper_count):
                var t := (float(sleeper_index) + 0.5) / maxf(1.0, float(sleeper_count))
                var point := start.lerp(finish, t)
                var sleeper := MeshInstance3D.new()
                sleeper.name = rail_name + "_Sleeper"
                var sleeper_mesh := BoxMesh.new()
                sleeper_mesh.size = Vector3(3.2, 0.12, 0.42)
                sleeper.mesh = sleeper_mesh
                sleeper.position = Vector3(point.x, rail_height - 0.13, point.y)
                sleeper.rotation.y = yaw
                sleeper.material_override = rail_material
                parent.add_child(sleeper)


# -----------------------------------------------------------------------------
# CIVIC BUILDINGS / LANDMARKS / MARKET / NIGHTLIFE BLOCKOUT
# -----------------------------------------------------------------------------

func _create_civic_landmarks_and_special_districts() -> void:
    var special_root := Node3D.new()
    special_root.name = "Civic_Landmarks_Malls_And_Nightlife"
    _world_root.add_child(special_root)

    # Civic services in Central Mumbai.
    _add_special_solid(special_root, "Bombay_City_Hospital", Vector3(650, 0.0, 900), Vector3(100, 30, 78), Color(0.83, 0.84, 0.80))
    _add_special_solid(special_root, "Central_Police_Station", Vector3(-650, 0.0, 900), Vector3(72, 18, 58), Color(0.62, 0.69, 0.73))
    _add_special_solid(special_root, "Central_School_College", Vector3(-650, 0.0, 150), Vector3(100, 16, 70), Color(0.80, 0.72, 0.57))
    _add_special_solid(special_root, "Central_City_Mall", Vector3(1000, 0.0, 1100), Vector3(125, 30, 100), Color(0.63, 0.69, 0.72))

    # South Mumbai heritage waterfront landmarks: original generic silhouettes.
    _add_special_solid(special_root, "Gateway_Landmark_Left_Pillar", Vector3(650, 0.0, 4100), Vector3(9, 34, 10), Color(0.70, 0.59, 0.43))
    _add_special_solid(special_root, "Gateway_Landmark_Right_Pillar", Vector3(690, 0.0, 4100), Vector3(9, 34, 10), Color(0.70, 0.59, 0.43))
    _add_special_solid(special_root, "Gateway_Landmark_Arch", Vector3(670, 31.0, 4100), Vector3(55, 6, 12), Color(0.73, 0.62, 0.47))
    _add_special_solid(special_root, "Heritage_Terminal_Main", Vector3(50, 0.0, 2850), Vector3(155, 30, 72), Color(0.70, 0.61, 0.47))
    _add_special_solid(special_root, "Heritage_Terminal_Tower_Left", Vector3(-18, 0.0, 2850), Vector3(22, 52, 24), Color(0.68, 0.57, 0.43))
    _add_special_solid(special_root, "Heritage_Terminal_Tower_Right", Vector3(118, 0.0, 2850), Vector3(22, 52, 24), Color(0.68, 0.57, 0.43))

    # Stadium and modern IT park.
    _add_special_solid(special_root, "Bombay_City_Stadium", Vector3(1200, 0.0, 3700), Vector3(190, 24, 135), Color(0.54, 0.58, 0.56))
    _add_special_solid(special_root, "Navi_Mumbai_IT_Tower_One", Vector3(4900, 0.0, -1800), Vector3(48, 105, 48), Color(0.47, 0.58, 0.65))
    _add_special_solid(special_root, "Navi_Mumbai_IT_Tower_Two", Vector3(5000, 0.0, -1800), Vector3(48, 82, 48), Color(0.55, 0.65, 0.70))
    _add_special_solid(special_root, "East_Industrial_Warehouse", Vector3(5350, 0.0, 1650), Vector3(145, 18, 85), Color(0.57, 0.57, 0.52))

    # Film City sound stages.
    _add_special_solid(special_root, "Film_City_Sound_Stage_A", Vector3(-2050, 0.0, -2850), Vector3(100, 16, 72), Color(0.43, 0.45, 0.45))
    _add_special_solid(special_root, "Film_City_Sound_Stage_B", Vector3(-1900, 0.0, -3000), Vector3(85, 14, 65), Color(0.50, 0.48, 0.43))

    # Beachside hotels / entertainment strip; warm sign panels are emissive.
    _add_special_solid(special_root, "West_Coast_Hotel", Vector3(-5200, 0.0, -1550), Vector3(58, 34, 65), Color(0.74, 0.67, 0.55))
    _add_special_solid(special_root, "West_Coast_Club_One", Vector3(-5050, 0.0, -1450), Vector3(42, 14, 38), Color(0.30, 0.23, 0.37))
    _add_special_solid(special_root, "West_Coast_Club_Two", Vector3(-4950, 0.0, -1550), Vector3(38, 12, 34), Color(0.32, 0.20, 0.29))
    _add_emissive_sign(special_root, "West_Club_Neon_Sign", Vector3(-5050, 10.0, -1429), Vector3(22, 3, 0.35), Color(0.95, 0.20, 0.55))
    _add_emissive_sign(special_root, "Central_Market_Sign", Vector3(1000, 12.0, 1152), Vector3(35, 3, 0.35), Color(1.0, 0.55, 0.15))

    # Small parks / garden islands in the urban districts.
    _add_flat_ellipsoid(special_root, "Central_City_Park_Pond", Vector3(1300, 0.06, 1450), Vector3(110, 0.08, 70), Color(0.06, 0.30, 0.39))
    _add_box_visual(special_root, "Central_City_Park_Green", Vector3(260, 0.10, 190), Vector3(1300, 0.02, 1450), Color(0.12, 0.34, 0.15))


func _add_special_solid(
    parent: Node3D,
    node_name: String,
    center: Vector3,
    dimensions: Vector3,
    color: Color
) -> void:
    var body := StaticBody3D.new()
    body.name = node_name
    body.position = Vector3(center.x, center.y, center.z)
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


func _add_emissive_sign(
    parent: Node3D,
    node_name: String,
    position: Vector3,
    dimensions: Vector3,
    color: Color
) -> void:
    var sign := MeshInstance3D.new()
    sign.name = node_name
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    sign.mesh = mesh
    sign.position = position

    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.emission_enabled = true
    material.emission = color
    material.emission_energy_multiplier = 1.3
    material.roughness = 0.45
    sign.material_override = material
    parent.add_child(sign)


# -----------------------------------------------------------------------------
# EVENING LIGHTING / SKY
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
    environment.ambient_light_color = Color(0.45, 0.48, 0.62)
    environment.ambient_light_energy = 0.55
    environment.ambient_light_sky_contribution = 0.20
    environment.fog_enabled = true
    environment.fog_mode = Environment.FOG_MODE_DEPTH
    environment.fog_light_color = Color(0.68, 0.43, 0.34)
    environment.fog_depth_begin = 700.0
    environment.fog_depth_end = 2300.0
    environment.fog_sky_affect = 0.30
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.tonemap_exposure = 1.0

    var sky := Sky.new()
    var sky_material := ProceduralSkyMaterial.new()
    sky_material.sky_top_color = Color(0.055, 0.12, 0.28)
    sky_material.sky_horizon_color = Color(0.95, 0.42, 0.22)
    sky_material.ground_bottom_color = Color(0.10, 0.13, 0.18)
    sky_material.ground_horizon_color = Color(0.55, 0.27, 0.20)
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

    sun.rotation_degrees = Vector3(-24.0, -32.0, 0.0)
    sun.light_color = Color(1.0, 0.63, 0.40)
    sun.light_energy = 0.85
    sun.shadow_enabled = true


# -----------------------------------------------------------------------------
# THIRD-PERSON CAMERA SUPPORT
# Uses the existing CameraPivot and Camera3D already in player.tscn.
# Right mouse drag / touch drag orbits. Press C to cycle camera distances.
# -----------------------------------------------------------------------------

func _configure_existing_player_camera() -> void:
    var scene_root := get_tree().current_scene
    if scene_root == null:
        return

    _camera_pivot = scene_root.find_child("CameraPivot", true, false) as Node3D
    _game_camera = scene_root.find_child("Camera3D", true, false) as Camera3D

    if _camera_pivot == null or _game_camera == null:
        push_warning("Bombay City camera: existing CameraPivot / Camera3D not found. Existing camera was left unchanged.")
        return

    _camera_pivot.position = Vector3(0.0, 1.35, 0.0)
    _camera_yaw = _camera_pivot.rotation.y
    _apply_camera_mode()
    print("Bombay City camera: third-person follow camera configured.")


func _apply_camera_mode() -> void:
    if _game_camera == null:
        return
    var mode: Dictionary = _camera_modes[_camera_mode]
    _game_camera.position = mode["offset"]
    _camera_pitch = float(mode["pitch"])
    _game_camera.rotation = Vector3(_camera_pitch, 0.0, 0.0)
    _game_camera.fov = float(mode["fov"])
    _game_camera.near = 0.10
    _game_camera.far = 2300.0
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
    _camera_pitch = clampf(
        _camera_pitch - relative_motion.y * 0.003,
        deg_to_rad(-38.0),
        deg_to_rad(-5.0)
    )
    _camera_pivot.rotation.y = _camera_yaw
    _game_camera.rotation.x = _camera_pitch
    
func _create_danny_starting_ground() -> void:
    var ground := StaticBody3D.new()
    ground.name = "Danny_Starting_Ground"
    ground.position = Vector3(0.0, -0.5, 0.0)
    _world_root.add_child(ground)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(200.0, 1.0, 200.0)
    collision.shape = shape
    ground.add_child(collision)

    var visual := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(200.0, 1.0, 200.0)
    visual.mesh = mesh
    visual.material_override = _make_material(
        Color(0.35, 0.38, 0.32), 1.0, 0.0
    )
    ground.add_child(visual)
