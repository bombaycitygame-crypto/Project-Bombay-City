extends Control

# Project Bombay City V5 master-map GPS.
# Both GPS modes use the district and landmass data exposed by city.gd so the
# map stays aligned with the actual generated streets and playable world.

const WORLD_WIDTH: float = 12500.0
const WORLD_DEPTH: float = 10000.0
const LOCAL_RANGE_METRES: float = 430.0
const GPS_RED: Color = Color(1.0, 0.24, 0.17)
const ROAD_MAJOR: Color = Color(0.96, 0.78, 0.28, 0.98)
const ROAD_LOCAL: Color = Color(0.88, 0.91, 0.82, 0.76)

var _target: Node3D
var _facing_node: Node3D
var _expanded: bool = false
var _redraw_elapsed: float = 0.0
var _last_position: Vector3 = Vector3(INF, INF, INF)
var _last_heading: Vector2 = Vector2(INF, INF)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_resolve_target()
	_set_compact_layout()
	queue_redraw()


func _process(delta: float) -> void:
	if not is_instance_valid(_target):
		_resolve_target()
	_redraw_elapsed += delta
	if _redraw_elapsed < 0.08:
		return
	_redraw_elapsed = 0.0
	if not is_instance_valid(_target):
		queue_redraw()
		return
	var current_position := _target.global_position
	var current_heading := _local_heading()
	if _expanded or current_position.distance_to(_last_position) > 0.05 or current_heading.distance_to(_last_heading) > 0.002:
		_last_position = current_position
		_last_heading = current_heading
		queue_redraw()


func _resolve_target() -> void:
	var scene_root := get_tree().current_scene
	if scene_root == null:
		return
	_target = scene_root.find_child("Danny", true, false) as Node3D
	_facing_node = null
	if is_instance_valid(_target):
		_facing_node = _target.find_child("CharacterVisual", true, false) as Node3D
	if _facing_node == null:
		_facing_node = _target


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed:
			_toggle_map()
			accept_event()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_toggle_map()
			accept_event()


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo:
			if key.keycode == KEY_M:
				_toggle_map()
				get_viewport().set_input_as_handled()
			elif key.keycode == KEY_ESCAPE and _expanded:
				_set_compact_layout()
				queue_redraw()
				get_viewport().set_input_as_handled()


func _toggle_map() -> void:
	if _expanded:
		_set_compact_layout()
	else:
		_set_expanded_layout()
	queue_redraw()


func _set_compact_layout() -> void:
	_expanded = false
	anchor_left = 1.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 0.0
	offset_left = -174.0
	offset_top = 12.0
	offset_right = -12.0
	offset_bottom = 160.0
	z_index = 10


func _set_expanded_layout() -> void:
	_expanded = true
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = 12.0
	offset_top = 12.0
	offset_right = -12.0
	offset_bottom = -12.0
	z_index = 100


func _draw() -> void:
	if _expanded:
		_draw_full_map()
	else:
		_draw_local_gps()


# ---------------------------------------------------------------------------
# Compact live GPS. Danny remains in the centre while the road/building plan
# scrolls beneath him. The arrow rotates with his actual character heading.
# ---------------------------------------------------------------------------

func _draw_local_gps() -> void:
	var panel_rect := Rect2(Vector2.ZERO, size)
	draw_style_box(_panel_style(), panel_rect)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(10.0, 16.0), "DANNY GPS", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.93, 0.97, 0.95))
	draw_string(font, Vector2(size.x - 18.0, 16.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.WHITE)

	var map_rect := Rect2(Vector2(7.0, 23.0), Vector2(size.x - 14.0, size.y - 43.0))
	draw_rect(map_rect, Color(0.075, 0.16, 0.12, 1.0), true)
	draw_rect(map_rect, Color(0.34, 0.66, 0.60, 0.95), false, 1.0)
	var center := map_rect.get_center()
	var scale := minf(map_rect.size.x, map_rect.size.y) / (LOCAL_RANGE_METRES * 2.0)
	var target_position := Vector2.ZERO
	if is_instance_valid(_target):
		target_position = Vector2(_target.global_position.x, _target.global_position.z)

	var districts := _districts()
	for district in districts:
		_draw_local_district(map_rect, district, target_position, center, scale)

	_draw_local_major_roads(target_position, center, scale)
	_draw_local_railways(target_position, center, scale, map_rect)
	_draw_danny_arrow(center, _local_heading(), 10.5)
	var district_label := _district_name_at(target_position, districts)
	draw_string(font, Vector2(9.0, size.y - 7.0), district_label.to_upper() + "  •  TAP TO OPEN CITY MAP", HORIZONTAL_ALIGNMENT_LEFT, size.x - 14.0, 7, Color(0.88, 0.94, 0.89))


func _draw_local_district(map_rect: Rect2, district: Dictionary, target_position: Vector2, map_center: Vector2, scale: float) -> void:
	var district_center: Vector2 = district["center"]
	var district_size: Vector2 = district["size"]
	var bounds_radius := district_size.length() * 0.5
	if district_center.distance_to(target_position) > LOCAL_RANGE_METRES + bounds_radius:
		return
	var half := district_size * 0.5
	var first := _local_point(district_center - half, target_position, map_center, scale)
	var second := _local_point(district_center + half, target_position, map_center, scale)
	var zone_rect := Rect2(first, second - first).abs()
	draw_rect(zone_rect, Color(0.15, 0.25, 0.18, 0.26), true)
	_draw_urban_blocks(map_rect, district, target_position, map_center, scale, true)
	_draw_local_district_roads(map_rect, district, target_position, map_center, scale)


func _draw_urban_blocks(map_rect: Rect2, district: Dictionary, target_position: Vector2, map_center: Vector2, scale: float, local_only: bool) -> void:
	var center: Vector2 = district["center"]
	var dimensions: Vector2 = district["size"]
	var road_spacing := float(district["road_spacing"])
	var lot_spacing := float(district["spacing"])
	var road_width := float(district["road_width"])
	var min_x := center.x - dimensions.x * 0.5
	var min_z := center.y - dimensions.y * 0.5
	var block_columns := int(ceil(dimensions.x / road_spacing))
	var block_rows := int(ceil(dimensions.y / road_spacing))
	var margin := road_width * 0.5 + 5.0
	var district_color: Color = district["color"]
	for block_x in range(block_columns):
		var block_start_x := min_x + float(block_x) * road_spacing
		var block_width := minf(road_spacing, center.x + dimensions.x * 0.5 - block_start_x)
		if block_width <= margin * 2.0:
			continue
		for block_z in range(block_rows):
			var block_start_z := min_z + float(block_z) * road_spacing
			var block_depth := minf(road_spacing, center.y + dimensions.y * 0.5 - block_start_z)
			if block_depth <= margin * 2.0:
				continue
			var block_center := Vector2(block_start_x + block_width * 0.5, block_start_z + block_depth * 0.5)
			if local_only and block_center.distance_to(target_position) > LOCAL_RANGE_METRES + road_spacing:
				continue
			var usable_start := Vector2(block_start_x + margin, block_start_z + margin)
			var usable_end := Vector2(block_start_x + block_width - margin, block_start_z + block_depth - margin)
			var screen_start := _local_point(usable_start, target_position, map_center, scale)
			var screen_end := _local_point(usable_end, target_position, map_center, scale)
			var block_rect := Rect2(screen_start, screen_end - screen_start).abs()
			if not block_rect.intersects(map_rect):
				continue
			draw_rect(block_rect, Color(0.11, 0.19, 0.16, 0.72), true)
			var tile_width := minf(lot_spacing * 0.62, (usable_end.x - usable_start.x) * 0.42)
			var tile_depth := minf(lot_spacing * 0.62, (usable_end.y - usable_start.y) * 0.42)
			for row in range(2):
				for column in range(2):
					var tile_center := Vector2(
						lerpf(usable_start.x, usable_end.x, 0.28 + float(column) * 0.44),
						lerpf(usable_start.y, usable_end.y, 0.28 + float(row) * 0.44)
					)
					var tile_a := _local_point(tile_center - Vector2(tile_width, tile_depth) * 0.5, target_position, map_center, scale)
					var tile_b := _local_point(tile_center + Vector2(tile_width, tile_depth) * 0.5, target_position, map_center, scale)
					var tile_rect := Rect2(tile_a, tile_b - tile_a).abs()
					var palette_index: int = (block_x + block_z + row + column) % 3
					var tile_color: Color = Color(0.60, 0.65, 0.58, 0.92) if palette_index == 0 else Color(0.48, 0.56, 0.50, 0.92)
					draw_rect(tile_rect, tile_color, true)


func _draw_local_district_roads(map_rect: Rect2, district: Dictionary, target_position: Vector2, map_center: Vector2, scale: float) -> void:
	var center: Vector2 = district["center"]
	var dimensions: Vector2 = district["size"]
	var spacing := float(district["road_spacing"])
	var min_x := center.x - dimensions.x * 0.5
	var max_x := center.x + dimensions.x * 0.5
	var min_z := center.y - dimensions.y * 0.5
	var max_z := center.y + dimensions.y * 0.5
	var road_width := float(district["road_width"])
	var line_width := clampf(road_width * scale * 0.38, 0.75, 2.4)
	var x := min_x
	while x <= max_x + 0.1:
		if absf(x - target_position.x) < LOCAL_RANGE_METRES + 80.0:
			draw_line(_local_point(Vector2(x, min_z), target_position, map_center, scale), _local_point(Vector2(x, max_z), target_position, map_center, scale), ROAD_LOCAL, line_width, true)
		x += spacing
	var z := min_z
	while z <= max_z + 0.1:
		if absf(z - target_position.y) < LOCAL_RANGE_METRES + 80.0:
			draw_line(_local_point(Vector2(min_x, z), target_position, map_center, scale), _local_point(Vector2(max_x, z), target_position, map_center, scale), ROAD_LOCAL, line_width, true)
		z += spacing


func _draw_local_major_roads(target_position: Vector2, map_center: Vector2, scale: float) -> void:
	for route in _major_routes():
		var points: PackedVector2Array = route["points"]
		for index in range(points.size() - 1):
			if Geometry2D.get_closest_point_to_segment(target_position, points[index], points[index + 1]).distance_to(target_position) <= LOCAL_RANGE_METRES + 90.0:
				draw_line(_local_point(points[index], target_position, map_center, scale), _local_point(points[index + 1], target_position, map_center, scale), ROAD_MAJOR, 2.2, true)


# ---------------------------------------------------------------------------
# Expanded reference-style world GPS.
# ---------------------------------------------------------------------------

func _draw_full_map() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.025, 0.04, 0.985), true)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(22.0, 34.0), "PROJECT BOMBAY CITY  /  WORLD GPS", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(0.94, 0.97, 0.93))
	draw_string(font, Vector2(size.x - 186.0, 34.0), "TAP MAP OR ESC TO CLOSE", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.70, 0.85, 0.81))

	var map_rect := Rect2(Vector2(18.0, 52.0), Vector2(size.x * 0.70, size.y - 70.0))
	draw_rect(map_rect, Color(0.035, 0.15, 0.24, 1.0), true)
	draw_rect(map_rect, Color(0.31, 0.67, 0.70, 0.95), false, 2.0)

	# Land polygons are fetched from the same city generator that creates
	# collisions and playable terrain, preventing a decorative-only coastline.
	# Fill the visual map footprint with a neutral, populated urban matrix.
	# Special reserves/airport/harbour polygons are drawn over this matrix below.
	_draw_urban_backdrop(map_rect)

	for landmass in _landmasses():
		_draw_full_land(map_rect, landmass["points"], landmass["color"])

	var districts := _districts()
	for district in districts:
		_draw_full_district_blocks(map_rect, district)
	for district in districts:
		_draw_full_district_roads(map_rect, district)
	_draw_full_major_roads(map_rect)
	_draw_transit_lines(map_rect)
	_draw_full_district_labels(map_rect, districts)
	_draw_full_landmarks(map_rect)
	_draw_map_compass(map_rect)
	_draw_full_danny_marker(map_rect)
	_draw_map_key(map_rect)

	var panel_x := map_rect.end.x + 14.0
	var panel_width := size.x - panel_x - 18.0
	var panel_rect := Rect2(Vector2(panel_x, map_rect.position.y), Vector2(panel_width, map_rect.size.y))
	draw_style_box(_panel_style(), panel_rect)
	_draw_world_overview_panel(panel_rect, districts)


func _draw_urban_backdrop(map_rect: Rect2) -> void:
	# City-wide fine street blocks remove the large green empty areas from the
	# overview, then landmass parks/airport areas are rendered above it.
	var cell_width := 84.0
	var cell_depth := 84.0
	for x_index in range(150):
		for z_index in range(120):
			var world_x := -6250.0 + float(x_index) * cell_width
			var world_z := -5000.0 + float(z_index) * cell_depth
			var centre := Vector2(world_x + cell_width * 0.5, world_z + cell_depth * 0.5)
			var point_a := _world_to_full_map(Vector2(world_x, world_z), map_rect)
			var point_b := _world_to_full_map(Vector2(world_x + cell_width - 5.0, world_z + cell_depth - 5.0), map_rect)
			var cell_rect := Rect2(point_a, point_b - point_a).abs()
			var in_forest := centre.x < -3200.0 and centre.y > 1050.0 and centre.y < 4900.0 and centre.x > -6200.0
			var in_airport := centre.x > -1250.0 and centre.x < 2300.0 and centre.y > -4300.0 and centre.y < -1900.0
			var in_port := centre.x > 3900.0 and centre.x < 5600.0 and centre.y > 1950.0 and centre.y < 2700.0
			if in_forest or in_airport or in_port:
				continue
			var variation := int(x_index * 7 + z_index * 3) % 4
			var building_palette: Array[Color] = [Color(0.36, 0.42, 0.34, 0.98), Color(0.39, 0.44, 0.36, 0.98), Color(0.34, 0.40, 0.33, 0.98), Color(0.41, 0.45, 0.37, 0.98)]
			var building_tone: Color = building_palette[variation]
			draw_rect(cell_rect, building_tone, true)
			# Small road channels between all city blocks.
			var road_a := _world_to_full_map(Vector2(world_x + cell_width - 2.0, world_z), map_rect)
			var road_b := _world_to_full_map(Vector2(world_x + cell_width, world_z + cell_depth), map_rect)
			draw_rect(Rect2(road_a, road_b - road_a).abs(), Color(0.15, 0.17, 0.16, 0.95), true)
			var cross_a := _world_to_full_map(Vector2(world_x, world_z + cell_depth - 2.0), map_rect)
			var cross_b := _world_to_full_map(Vector2(world_x + cell_width, world_z + cell_depth), map_rect)
			draw_rect(Rect2(cross_a, cross_b - cross_a).abs(), Color(0.15, 0.17, 0.16, 0.95), true)


func _draw_full_land(map_rect: Rect2, points: PackedVector2Array, color: Color) -> void:
	var screen_points := PackedVector2Array()
	for point in points:
		screen_points.append(_world_to_full_map(point, map_rect))
	draw_colored_polygon(screen_points, color)


func _draw_full_district_blocks(map_rect: Rect2, district: Dictionary) -> void:
	var center: Vector2 = district["center"]
	var dimensions: Vector2 = district["size"]
	var road_spacing := float(district["road_spacing"])
	var spacing := float(district["spacing"])
	var road_width := float(district["road_width"])
	var min_x := center.x - dimensions.x * 0.5
	var min_z := center.y - dimensions.y * 0.5
	var block_columns := int(ceil(dimensions.x / road_spacing))
	var block_rows := int(ceil(dimensions.y / road_spacing))
	var margin := road_width * 0.5 + 5.0
	var district_color: Color = district["color"]
	for block_x in range(block_columns):
		var block_start_x := min_x + float(block_x) * road_spacing
		var block_width := minf(road_spacing, center.x + dimensions.x * 0.5 - block_start_x)
		if block_width <= margin * 2.0:
			continue
		for block_z in range(block_rows):
			var block_start_z := min_z + float(block_z) * road_spacing
			var block_depth := minf(road_spacing, center.y + dimensions.y * 0.5 - block_start_z)
			if block_depth <= margin * 2.0:
				continue
			var block_start := Vector2(block_start_x + margin, block_start_z + margin)
			var block_end := Vector2(block_start_x + block_width - margin, block_start_z + block_depth - margin)
			var rect := Rect2(_world_to_full_map(block_start, map_rect), _world_to_full_map(block_end, map_rect) - _world_to_full_map(block_start, map_rect)).abs()
			draw_rect(rect, Color(0.12, 0.19, 0.17, 0.84), true)
			# Four footprint marks per road-bounded block stand in for rows of
			# generated building lots without turning the GPS into a solid texture.
			var tile_width := minf(spacing * 0.62, (block_end.x - block_start.x) * 0.42)
			var tile_depth := minf(spacing * 0.62, (block_end.y - block_start.y) * 0.42)
			for row in range(2):
				for column in range(2):
					var tile_center := Vector2(
						lerpf(block_start.x, block_end.x, 0.28 + float(column) * 0.44),
						lerpf(block_start.y, block_end.y, 0.28 + float(row) * 0.44)
					)
					var tile_a := _world_to_full_map(tile_center - Vector2(tile_width, tile_depth) * 0.5, map_rect)
					var tile_b := _world_to_full_map(tile_center + Vector2(tile_width, tile_depth) * 0.5, map_rect)
					var tile_rect := Rect2(tile_a, tile_b - tile_a).abs()
					var shade: float = 0.82 + float((block_x + block_z + row + column) % 3) * 0.06
					draw_rect(tile_rect, Color(district_color.r * shade, district_color.g * shade, district_color.b * shade, 0.92), true)


func _draw_full_district_roads(map_rect: Rect2, district: Dictionary) -> void:
	var center: Vector2 = district["center"]
	var dimensions: Vector2 = district["size"]
	var spacing := float(district["road_spacing"])
	var min_x := center.x - dimensions.x * 0.5
	var max_x := center.x + dimensions.x * 0.5
	var min_z := center.y - dimensions.y * 0.5
	var max_z := center.y + dimensions.y * 0.5
	var px_per_metre := map_rect.size.x / WORLD_WIDTH
	var width := clampf(float(district["road_width"]) * px_per_metre * 0.42, 0.8, 2.0)
	var x := min_x
	while x <= max_x + 0.1:
		draw_line(_world_to_full_map(Vector2(x, min_z), map_rect), _world_to_full_map(Vector2(x, max_z), map_rect), Color(0.88, 0.88, 0.78, 0.85), width, true)
		x += spacing
	var z := min_z
	while z <= max_z + 0.1:
		draw_line(_world_to_full_map(Vector2(min_x, z), map_rect), _world_to_full_map(Vector2(max_x, z), map_rect), Color(0.88, 0.88, 0.78, 0.85), width, true)
		z += spacing


func _draw_full_major_roads(map_rect: Rect2) -> void:
	for route in _major_routes():
		var points: PackedVector2Array = route["points"]
		var color: Color = route["color"]
		var thickness := float(route["thickness"])
		for index in range(points.size() - 1):
			draw_line(_world_to_full_map(points[index], map_rect), _world_to_full_map(points[index + 1], map_rect), color, thickness, true)


func _draw_transit_lines(map_rect: Rect2) -> void:
	for route_data in _rail_routes():
		var points: PackedVector2Array = route_data["points"]
		for index in range(points.size() - 1):
			draw_line(_world_to_full_map(points[index], map_rect), _world_to_full_map(points[index + 1], map_rect), Color(0.77, 0.87, 0.94, 0.98), 2.0, true)
	for station in _rail_stations():
		var world_position: Vector2 = station["position"]
		var marker := _world_to_full_map(world_position, map_rect)
		draw_circle(marker, 3.2, Color(0.04, 0.08, 0.11, 0.95))
		draw_circle(marker, 2.2, Color(0.97, 0.87, 0.52, 1.0))


func _draw_local_railways(target_position: Vector2, map_center: Vector2, scale: float, map_rect: Rect2) -> void:
	for route_data in _rail_routes():
		var points: PackedVector2Array = route_data["points"]
		for index in range(points.size() - 1):
			var nearest := Geometry2D.get_closest_point_to_segment(target_position, points[index], points[index + 1])
			if nearest.distance_to(target_position) <= LOCAL_RANGE_METRES + 100.0:
				draw_line(_local_point(points[index], target_position, map_center, scale), _local_point(points[index + 1], target_position, map_center, scale), Color(0.75, 0.87, 0.96, 0.98), 2.0, true)
	for station in _rail_stations():
		var point: Vector2 = station["position"]
		if point.distance_to(target_position) <= LOCAL_RANGE_METRES + 70.0:
			draw_circle(_local_point(point, target_position, map_center, scale), 2.5, Color(1.0, 0.86, 0.45, 1.0))


func _draw_full_district_labels(map_rect: Rect2, districts: Array[Dictionary]) -> void:
	var font := ThemeDB.fallback_font
	for district in districts:
		var label := str(district["name"]).to_upper()
		var center: Vector2 = district["center"]
		var point := _world_to_full_map(center, map_rect)
		var width := minf(150.0, maxf(56.0, float(label.length()) * 5.2 + 14.0))
		var label_rect := Rect2(point - Vector2(width * 0.5, 9.0), Vector2(width, 18.0))
		draw_rect(label_rect, Color(0.015, 0.035, 0.05, 0.78), true)
		draw_rect(label_rect, Color(0.82, 0.86, 0.78, 0.65), false, 0.8)
		draw_string(font, point + Vector2(0.0, 3.5), label, HORIZONTAL_ALIGNMENT_CENTER, width - 4.0, 8, Color(0.97, 0.97, 0.89))


func _draw_full_landmarks(map_rect: Rect2) -> void:
	_draw_landmark(map_rect, Vector2(350, -3000), "MUMBAI AIRPORT", Color(0.93, 0.93, 0.80))
	_draw_landmark(map_rect, Vector2(4550, 2500), "PORT & DOCKYARD", Color(0.95, 0.75, 0.42))
	_draw_landmark(map_rect, Vector2(-4550, 3250), "WILDLIFE RESERVE", Color(0.55, 0.86, 0.48))
	_draw_landmark(map_rect, Vector2(-2000, -3000), "FILM CITY", Color(0.90, 0.83, 0.55))
	_draw_landmark(map_rect, Vector2(-5300, -1600), "JUHU BEACH", Color(0.36, 0.80, 0.91))
	_draw_landmark(map_rect, Vector2(650, 4250), "SOUTH COAST", Color(0.36, 0.80, 0.91))
	_draw_landmark(map_rect, Vector2(1300, 1450), "CENTRAL PARK", Color(0.55, 0.86, 0.48))
	_draw_landmark(map_rect, Vector2(4800, 1200), "CHEMBUR", Color(0.91, 0.84, 0.50))


func _draw_landmark(map_rect: Rect2, world_position: Vector2, label_text: String, color: Color) -> void:
	var point := _world_to_full_map(world_position, map_rect)
	draw_circle(point, 3.2, color)
	draw_string(ThemeDB.fallback_font, point + Vector2(5.0, 3.0), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)


func _draw_map_compass(map_rect: Rect2) -> void:
	var point := map_rect.position + Vector2(22.0, 28.0)
	draw_circle(point, 15.0, Color(0.02, 0.06, 0.08, 0.8))
	draw_line(point + Vector2(0, 10), point + Vector2(0, -12), Color(0.95, 0.96, 0.88), 1.7, true)
	draw_colored_polygon(PackedVector2Array([point + Vector2(0, -15), point + Vector2(-4, -4), point + Vector2(4, -4)]), Color(0.96, 0.91, 0.72))
	draw_string(ThemeDB.fallback_font, point + Vector2(-3.0, -19.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)


func _draw_map_key(map_rect: Rect2) -> void:
	var origin := map_rect.position + Vector2(12.0, map_rect.size.y - 58.0)
	draw_rect(Rect2(origin, Vector2(178.0, 48.0)), Color(0.015, 0.035, 0.05, 0.84), true)
	draw_line(origin + Vector2(9.0, 13.0), origin + Vector2(31.0, 13.0), ROAD_MAJOR, 3.0, true)
	draw_string(ThemeDB.fallback_font, origin + Vector2(37.0, 16.0), "HIGHWAY", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
	draw_line(origin + Vector2(93.0, 13.0), origin + Vector2(115.0, 13.0), ROAD_LOCAL, 2.0, true)
	draw_string(ThemeDB.fallback_font, origin + Vector2(121.0, 16.0), "CITY ROAD", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
	draw_circle(origin + Vector2(16.0, 33.0), 4.0, GPS_RED)
	draw_string(ThemeDB.fallback_font, origin + Vector2(27.0, 36.0), "DANNY", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
	draw_line(origin + Vector2(92.0, 33.0), origin + Vector2(115.0, 33.0), Color(0.74, 0.79, 0.85), 1.5, true)
	draw_string(ThemeDB.fallback_font, origin + Vector2(121.0, 36.0), "RAIL / METRO", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)


func _draw_world_overview_panel(panel_rect: Rect2, districts: Array[Dictionary]) -> void:
	var font := ThemeDB.fallback_font
	var x := panel_rect.position.x + 10.0
	var width := panel_rect.size.x - 20.0
	var y := panel_rect.position.y + 20.0
	var line_gap := 16.0
	draw_string(font, Vector2(x, y), "WORLD OVERVIEW", HORIZONTAL_ALIGNMENT_LEFT, width, 12, Color(1.0, 0.80, 0.34))
	y += 20.0
	_draw_panel_row(x, y, width, "BUILDINGS", "7,000")
	y += line_gap
	_draw_panel_row(x, y, width, "SMALL STRUCTURES", "3,000")
	y += line_gap
	_draw_panel_row(x, y, width, "DISTRICTS", str(districts.size()))
	y += line_gap
	_draw_panel_row(x, y, width, "WORLD FOOTPRINT", "125 km²")
	y += 10.0
	draw_line(Vector2(x, y), Vector2(x + width, y), Color(0.36, 0.57, 0.54, 0.8), 1.0)
	y += 18.0

	draw_string(font, Vector2(x, y), "KEY LOCATIONS", HORIZONTAL_ALIGNMENT_LEFT, width, 12, Color(1.0, 0.80, 0.34))
	y += 20.0
	var keys := ["AIRPORT  •  FILM CITY", "DHARAVI  •  CENTRAL", "BEACHES  •  COAST", "WILDLIFE  •  PARKS", "PORT  •  DOCKYARD", "MUMBAI LOCAL  •  17 STATIONS", "TRAIN HEADWAY  •  7 MINUTES"]
	for entry in keys:
		draw_string(font, Vector2(x, y), entry, HORIZONTAL_ALIGNMENT_LEFT, width, 8, Color(0.86, 0.92, 0.88))
		y += 13.0
	y += 5.0
	draw_line(Vector2(x, y), Vector2(x + width, y), Color(0.36, 0.57, 0.54, 0.8), 1.0)
	y += 17.0

	draw_string(font, Vector2(x, y), "CITY REGIONS", HORIZONTAL_ALIGNMENT_LEFT, width, 12, Color(1.0, 0.80, 0.34))
	y += 17.0
	for district in districts:
		if y > panel_rect.end.y - 32.0:
			break
		var district_color: Color = district["color"]
		draw_rect(Rect2(Vector2(x, y - 8.0), Vector2(7.0, 7.0)), district_color, true)
		draw_string(font, Vector2(x + 12.0, y), str(district["name"]), HORIZONTAL_ALIGNMENT_LEFT, width - 12.0, 8, Color(0.88, 0.92, 0.88))
		y += 14.0
	draw_string(font, Vector2(x, panel_rect.end.y - 12.0), "RED ARROW = DANNY LIVE GPS", HORIZONTAL_ALIGNMENT_LEFT, width, 8, Color(0.96, 0.58, 0.43))


func _draw_panel_row(x: float, y: float, width: float, label_text: String, value_text: String) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x, y), label_text, HORIZONTAL_ALIGNMENT_LEFT, width * 0.70, 8, Color(0.82, 0.88, 0.84))
	draw_string(ThemeDB.fallback_font, Vector2(x + width * 0.72, y), value_text, HORIZONTAL_ALIGNMENT_RIGHT, width * 0.28, 9, Color(0.98, 0.97, 0.88))


func _draw_full_danny_marker(map_rect: Rect2) -> void:
	if not is_instance_valid(_target):
		return
	var position := _world_to_full_map(Vector2(_target.global_position.x, _target.global_position.z), map_rect)
	draw_circle(position, 14.0, Color(1.0, 0.31, 0.19, 0.18))
	_draw_danny_arrow(position, _local_heading(), 11.0)


func _draw_danny_arrow(marker: Vector2, heading: Vector2, arrow_size: float) -> void:
	var facing := heading.normalized()
	if facing.length_squared() < 0.01:
		facing = Vector2(0.0, -1.0)
	var side := Vector2(-facing.y, facing.x)
	var tip := marker + facing * arrow_size
	var rear := marker - facing * arrow_size * 0.72
	draw_colored_polygon(PackedVector2Array([
		tip,
		rear + side * arrow_size * 0.58,
		rear - side * arrow_size * 0.58
	]), GPS_RED)
	draw_circle(marker, arrow_size * 0.24, Color(1.0, 0.96, 0.82))


func _local_heading() -> Vector2:
	if not is_instance_valid(_facing_node):
		return Vector2(0.0, -1.0)
	var forward := -_facing_node.global_transform.basis.z
	return Vector2(forward.x, forward.z).normalized()


func _local_point(world_point: Vector2, target_position: Vector2, map_center: Vector2, scale: float) -> Vector2:
	return map_center + (world_point - target_position) * scale


func _world_to_full_map(world_point: Vector2, map_rect: Rect2) -> Vector2:
	return Vector2(
		map_rect.position.x + (world_point.x / WORLD_WIDTH + 0.5) * map_rect.size.x,
		map_rect.position.y + (world_point.y / WORLD_DEPTH + 0.5) * map_rect.size.y
	)


func _district_name_at(world_point: Vector2, districts: Array[Dictionary]) -> String:
	for district in districts:
		var center: Vector2 = district["center"]
		var dimensions: Vector2 = district["size"]
		if absf(world_point.x - center.x) <= dimensions.x * 0.5 and absf(world_point.y - center.y) <= dimensions.y * 0.5:
			return str(district["name"])
	return "BOMBAY CITY"


func _districts() -> Array[Dictionary]:
	var scene_root := get_tree().current_scene
	if scene_root != null and scene_root.has_method("get_world_map_districts"):
		var live_data: Array = scene_root.call("get_world_map_districts")
		var result: Array[Dictionary] = []
		for item in live_data:
			if item is Dictionary:
				result.append(item)
		if not result.is_empty():
			return result
	return []


func _landmasses() -> Array[Dictionary]:
	var scene_root := get_tree().current_scene
	if scene_root != null and scene_root.has_method("get_world_map_landmasses"):
		var live_data: Array = scene_root.call("get_world_map_landmasses")
		var result: Array[Dictionary] = []
		for item in live_data:
			if item is Dictionary:
				result.append(item)
		if not result.is_empty():
			return result
	return []


func _rail_routes() -> Array[Dictionary]:
	var scene_root := get_tree().current_scene
	if scene_root != null and scene_root.has_method("get_world_rail_routes"):
		var live_data: Array = scene_root.call("get_world_rail_routes")
		var result: Array[Dictionary] = []
		for item in live_data:
			if item is Dictionary:
				result.append(item)
			return result
	return []


func _rail_stations() -> Array[Dictionary]:
	var scene_root := get_tree().current_scene
	if scene_root != null and scene_root.has_method("get_world_rail_stations"):
		var live_data: Array = scene_root.call("get_world_rail_stations")
		var result: Array[Dictionary] = []
		for item in live_data:
			if item is Dictionary:
				result.append(item)
			return result
	return []


func _major_routes() -> Array[Dictionary]:
	return [
		{"points": PackedVector2Array([Vector2(-5000, -1200), Vector2(-4500, -2500), Vector2(-3400, -3900), Vector2(-1800, -3900), Vector2(100, -3800), Vector2(1500, -3400), Vector2(3000, -3300), Vector2(4700, -2500), Vector2(5200, -800), Vector2(5000, 900), Vector2(3900, 2600), Vector2(2100, 3500), Vector2(500, 3900), Vector2(-1200, 3000), Vector2(-2200, 1200), Vector2(-3500, 300), Vector2(-5000, -1200)]), "color": ROAD_MAJOR, "thickness": 3.0},
		{"points": PackedVector2Array([Vector2(-5600, -2800), Vector2(-5200, -2850), Vector2(-4800, -3300), Vector2(-4200, -3750), Vector2(-3500, -3650)]), "color": Color(0.95, 0.80, 0.42), "thickness": 2.2},
		{"points": PackedVector2Array([Vector2(-5300, -1650), Vector2(-4550, -1550), Vector2(-3900, -1450), Vector2(-3300, -1350), Vector2(-2750, -800), Vector2(-2200, 100), Vector2(-1500, 400)]), "color": Color(0.95, 0.80, 0.42), "thickness": 2.2},
		{"points": PackedVector2Array([Vector2(-5000, -900), Vector2(-3650, -700), Vector2(-2600, -500), Vector2(-1500, -350), Vector2(-850, -250), Vector2(150, -150)]), "color": ROAD_LOCAL, "thickness": 1.8},
		{"points": PackedVector2Array([Vector2(850, 300), Vector2(1550, 250), Vector2(2350, 250), Vector2(3100, 180)]), "color": ROAD_LOCAL, "thickness": 2.0},
		{"points": PackedVector2Array([Vector2(-300, 900), Vector2(350, 1650), Vector2(650, 2500), Vector2(450, 3450), Vector2(100, 4300)]), "color": ROAD_LOCAL, "thickness": 2.0},
		{"points": PackedVector2Array([Vector2(3100, -3600), Vector2(4000, -3500), Vector2(4700, -3300), Vector2(5050, -2650), Vector2(4700, -2050), Vector2(4200, -1200), Vector2(3900, 100), Vector2(4950, 1700), Vector2(4550, 2500)]), "color": Color(0.95, 0.80, 0.42), "thickness": 2.4}
	]


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.035, 0.05, 0.96)
	style.border_color = Color(0.30, 0.72, 0.68, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 5.0
	style.content_margin_right = 5.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 5.0
	return style
