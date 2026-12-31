extends Control

# Project Bombay City GPS.
# Small mode is a Danny-centred, scrolling street map. Tap it (or press M)
# to open the full district overview. The red arrow always indicates Danny's
# facing direction; the local streets scroll as he walks.

const WORLD_WIDTH: float = 12500.0
const WORLD_DEPTH: float = 10000.0
const LOCAL_RANGE_METRES: float = 430.0

var _target: Node3D
var _facing_node: Node3D
var _expanded: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_resolve_target()
	_set_compact_layout()
	queue_redraw()


func _process(_delta: float) -> void:
	if not is_instance_valid(_target):
		_resolve_target()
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
	offset_left = -184.0
	offset_top = 12.0
	offset_right = -12.0
	offset_bottom = 184.0
	z_index = 10


func _set_expanded_layout() -> void:
	_expanded = true
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = 18.0
	offset_top = 18.0
	offset_right = -18.0
	offset_bottom = -18.0
	z_index = 100


func _draw() -> void:
	if _expanded:
		_draw_full_map()
	else:
		_draw_local_gps()


func _draw_local_gps() -> void:
	var panel_rect := Rect2(Vector2.ZERO, size)
	draw_style_box(_panel_style(), panel_rect)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(10, 17), "DANNY GPS", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.93, 0.97, 0.95))
	draw_string(font, Vector2(size.x - 20, 17), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)

	var map_rect := Rect2(Vector2(8, 25), Vector2(size.x - 16, size.y - 33))
	draw_rect(map_rect, Color(0.055, 0.13, 0.12, 1.0), true)
	draw_rect(map_rect, Color(0.34, 0.66, 0.60, 0.95), false, 1.0)
	var center := map_rect.get_center()
	var scale := minf(map_rect.size.x, map_rect.size.y) / (LOCAL_RANGE_METRES * 2.0)
	var target_position := Vector2.ZERO
	if is_instance_valid(_target):
		target_position = Vector2(_target.global_position.x, _target.global_position.z)

	# District blocks and road grids are drawn relative to Danny, so the map
	# scrolls under the player marker as he walks around the city.
	var districts := _districts()
	for district in districts:
		var district_center: Vector2 = district["center"]
		var district_size: Vector2 = district["size"]
		var half := district_size * 0.5
		var a := _local_point(district_center - half, target_position, center, scale)
		var b := _local_point(district_center + half, target_position, center, scale)
		var zone_rect := Rect2(a, b - a).abs()
		draw_rect(zone_rect, district["color"], true)
		draw_rect(zone_rect, Color(0.50, 0.70, 0.62, 0.55), false, 1.0)

	for district in districts:
		var district_center: Vector2 = district["center"]
		var district_size: Vector2 = district["size"]
		var spacing: float = float(district["spacing"])
		var min_x := district_center.x - district_size.x * 0.5
		var max_x := district_center.x + district_size.x * 0.5
		var min_z := district_center.y - district_size.y * 0.5
		var max_z := district_center.y + district_size.y * 0.5
		var x := min_x
		while x <= max_x + 0.1:
			var start := _local_point(Vector2(x, min_z), target_position, center, scale)
			var finish := _local_point(Vector2(x, max_z), target_position, center, scale)
			draw_line(start, finish, Color(0.81, 0.83, 0.74, 0.88), 1.5, true)
			x += spacing
		var z := min_z
		while z <= max_z + 0.1:
			var start_z := _local_point(Vector2(min_x, z), target_position, center, scale)
			var finish_z := _local_point(Vector2(max_x, z), target_position, center, scale)
			draw_line(start_z, finish_z, Color(0.81, 0.83, 0.74, 0.88), 1.5, true)
			z += spacing

	# Danny stays in the centre; his arrow rotates with the character.
	_draw_danny_arrow(center, _local_heading(), 12.0)
	draw_string(font, Vector2(10, size.y - 7), "TAP TO OPEN CITY MAP", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.84, 0.91, 0.88))


func _draw_full_map() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.025, 0.04, 0.97), true)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(28, 38), "PROJECT BOMBAY CITY  /  WORLD GPS", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.94, 0.97, 0.93))
	draw_string(font, Vector2(size.x - 190, 38), "TAP MAP OR ESC TO CLOSE", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.70, 0.85, 0.81))

	var map_rect := Rect2(Vector2(24, 58), Vector2(size.x * 0.72, size.y - 84.0))
	draw_rect(map_rect, Color(0.035, 0.18, 0.27, 1.0), true)
	draw_rect(map_rect, Color(0.31, 0.67, 0.70, 0.95), false, 2.0)

	# Main connected mainland and green reserve shapes give the overview a
	# readable coastal/island silhouette similar to the supplied master map.
	_draw_full_land(map_rect, PackedVector2Array([
		Vector2(-6150, -4650), Vector2(-3600, -4850), Vector2(-2350, -4450),
		Vector2(-1550, -3500), Vector2(-1450, -2200), Vector2(-1050, -1000),
		Vector2(-1150, 250), Vector2(-2250, 1350), Vector2(-4400, 1550),
		Vector2(-5900, 700), Vector2(-6200, -1800)
	]), Color(0.28, 0.43, 0.31))
	_draw_full_land(map_rect, PackedVector2Array([
		Vector2(-1350, -1150), Vector2(1750, -1250), Vector2(2050, -550),
		Vector2(1900, 650), Vector2(2250, 2050), Vector2(1500, 4400),
		Vector2(650, 4850), Vector2(-600, 4650), Vector2(-1650, 3450),
		Vector2(-1900, 1550), Vector2(-1350, 250)
	]), Color(0.35, 0.45, 0.33))
	_draw_full_land(map_rect, PackedVector2Array([
		Vector2(2250, -4050), Vector2(5900, -3900), Vector2(6200, -2450),
		Vector2(6200, -700), Vector2(6100, 1500), Vector2(5300, 3400),
		Vector2(3450, 3750), Vector2(2250, 2600), Vector2(2050, 1000),
		Vector2(2350, -900)
	]), Color(0.32, 0.44, 0.33))
	_draw_full_land(map_rect, PackedVector2Array([
		Vector2(-1050, -4300), Vector2(1900, -4300), Vector2(2300, -3450),
		Vector2(1900, -2450), Vector2(1050, -1900), Vector2(-550, -2050),
		Vector2(-1250, -3150)
	]), Color(0.37, 0.45, 0.34))
	_draw_full_land(map_rect, PackedVector2Array([
		Vector2(-6200, 1300), Vector2(-3200, 1050), Vector2(-2400, 1950),
		Vector2(-2550, 3800), Vector2(-3450, 4850), Vector2(-5350, 4900),
		Vector2(-6200, 3650)
	]), Color(0.12, 0.34, 0.18))

	# Fine road lattice inside each neighbourhood, overlaid on the land shapes
	# so the full GPS reads as connected districts rather than isolated pins.
	for district in _districts():
		var district_center: Vector2 = district["center"]
		var district_size: Vector2 = district["size"]
		var spacing: float = float(district["spacing"])
		var min_x := district_center.x - district_size.x * 0.5
		var max_x := district_center.x + district_size.x * 0.5
		var min_z := district_center.y - district_size.y * 0.5
		var max_z := district_center.y + district_size.y * 0.5
		var grid_x := min_x
		while grid_x <= max_x:
			draw_line(_world_to_full_map(Vector2(grid_x, min_z), map_rect), _world_to_full_map(Vector2(grid_x, max_z), map_rect), Color(0.72, 0.78, 0.69, 0.48), 0.8, true)
			grid_x += spacing
		var grid_z := min_z
		while grid_z <= max_z:
			draw_line(_world_to_full_map(Vector2(min_x, grid_z), map_rect), _world_to_full_map(Vector2(max_x, grid_z), map_rect), Color(0.72, 0.78, 0.69, 0.48), 0.8, true)
			grid_z += spacing

	# District footprints and labels.
	_draw_full_zone(map_rect, Vector2(-4300, -1200), Vector2(1450, 1400), Color(0.55, 0.48, 0.34, 0.62), "WEST MUMBAI")
	_draw_full_zone(map_rect, Vector2(-3800, -3300), Vector2(2100, 1200), Color(0.43, 0.56, 0.38, 0.62), "NORTH MUMBAI")
	_draw_full_zone(map_rect, Vector2(-2000, -3000), Vector2(900, 650), Color(0.30, 0.47, 0.31, 0.65), "FILM CITY")
	_draw_full_zone(map_rect, Vector2(-1800, -500), Vector2(1350, 1000), Color(0.08, 0.28, 0.48, 0.72), "DHARAVI")
	_draw_full_zone(map_rect, Vector2(0, 360), Vector2(2160, 2160), Color(0.55, 0.46, 0.32, 0.65), "CENTRAL")
	_draw_full_zone(map_rect, Vector2(300, 3000), Vector2(1600, 1450), Color(0.60, 0.47, 0.32, 0.64), "SOUTH MUMBAI")
	_draw_full_zone(map_rect, Vector2(3700, 100), Vector2(1750, 1950), Color(0.46, 0.51, 0.39, 0.64), "EAST MUMBAI")
	_draw_full_zone(map_rect, Vector2(4500, -2100), Vector2(1700, 1100), Color(0.40, 0.54, 0.47, 0.64), "NAVI MUMBAI")
	_draw_full_zone(map_rect, Vector2(3100, -3300), Vector2(1300, 850), Color(0.39, 0.52, 0.38, 0.64), "THANE")

	# Major links, airport/port and forest approach.
	_draw_full_route(map_rect, PackedVector2Array([
		Vector2(-5000, -1200), Vector2(-4500, -2500), Vector2(-3400, -3900),
		Vector2(-1800, -3900), Vector2(100, -3800), Vector2(1500, -3400),
		Vector2(3000, -3300), Vector2(4700, -2500), Vector2(5200, -800),
		Vector2(5000, 900), Vector2(3900, 2600), Vector2(2100, 3500),
		Vector2(500, 3900), Vector2(-1200, 3000), Vector2(-2200, 1200),
		Vector2(-3500, 300), Vector2(-5000, -1200)
	]), Color(1.0, 0.83, 0.43), 3.0)
	_draw_full_route(map_rect, PackedVector2Array([
		Vector2(-5000, -900), Vector2(-3650, -700), Vector2(-2600, -500),
		Vector2(-1500, -350), Vector2(-850, -250), Vector2(150, -150)
	]), Color(0.91, 0.92, 0.82), 2.0)
	_draw_full_route(map_rect, PackedVector2Array([
		Vector2(850, 300), Vector2(1550, 250), Vector2(2350, 250), Vector2(3100, 180)
	]), Color(0.91, 0.92, 0.82), 2.0)
	_draw_full_route(map_rect, PackedVector2Array([
		Vector2(-300, 900), Vector2(350, 1650), Vector2(650, 2500), Vector2(450, 3450), Vector2(100, 4300)
	]), Color(0.91, 0.92, 0.82), 2.0)

	_draw_landmark(map_rect, Vector2(350, -3000), "AIRPORT", Color(0.93, 0.93, 0.80))
	_draw_landmark(map_rect, Vector2(4550, 2500), "PORT", Color(0.95, 0.75, 0.42))
	_draw_landmark(map_rect, Vector2(-4550, 3250), "WILDLIFE", Color(0.55, 0.86, 0.48))
	_draw_full_danny_marker(map_rect)

	# Right-side legend inspired by the reference map information panel.
	var legend_x := map_rect.position.x + map_rect.size.x + 18.0
	var legend_width := size.x - legend_x - 24.0
	var legend_rect := Rect2(Vector2(legend_x, map_rect.position.y), Vector2(legend_width, map_rect.size.y))
	draw_style_box(_panel_style(), legend_rect)
	var rows := [
		"REGIONS", "WEST  /  NORTH", "DHARAVI  /  CENTRAL",
		"SOUTH  /  EAST", "NAVI MUMBAI  /  THANE",
		"", "SPECIAL AREAS", "AIRPORT", "PORT & DOCKYARD",
		"WILDLIFE RESERVE", "FILM CITY", "BEACHES & COAST",
		"", "GPS", "RED ARROW = DANNY"
	]
	var y := legend_rect.position.y + 28.0
	for index in range(rows.size()):
		var row_text: String = rows[index]
		var color := Color(0.87, 0.93, 0.89)
		var font_size := 11
		if row_text == "REGIONS" or row_text == "SPECIAL AREAS" or row_text == "GPS":
			color = Color(0.94, 0.77, 0.35)
			font_size = 13
		draw_string(font, Vector2(legend_x + 14.0, y), row_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		y += 25.0

	draw_string(font, Vector2(legend_x + 14.0, legend_rect.end.y - 24.0), "TAP TO RETURN", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.54, 0.85, 0.78))


func _draw_full_land(map_rect: Rect2, points: PackedVector2Array, color: Color) -> void:
	var screen_points := PackedVector2Array()
	for point in points:
		screen_points.append(_world_to_full_map(point, map_rect))
	draw_colored_polygon(screen_points, color)


func _draw_full_zone(map_rect: Rect2, center: Vector2, dimensions: Vector2, color: Color, label_text: String) -> void:
	var half := dimensions * 0.5
	var points := PackedVector2Array([
		_world_to_full_map(center + Vector2(-half.x, -half.y), map_rect),
		_world_to_full_map(center + Vector2(half.x, -half.y), map_rect),
		_world_to_full_map(center + Vector2(half.x, half.y), map_rect),
		_world_to_full_map(center + Vector2(-half.x, half.y), map_rect)
	])
	draw_colored_polygon(points, color)
	draw_polyline(PackedVector2Array([points[0], points[1], points[2], points[3], points[0]]), Color(0.88, 0.89, 0.76, 0.65), 1.1, true)
	var label_pos := _world_to_full_map(center, map_rect) + Vector2(0.0, 4.0)
	draw_string(ThemeDB.fallback_font, label_pos, label_text, HORIZONTAL_ALIGNMENT_CENTER, -1, 10, Color(0.97, 0.97, 0.88))


func _draw_full_route(map_rect: Rect2, points: PackedVector2Array, color: Color, thickness: float) -> void:
	for index in range(points.size() - 1):
		draw_line(_world_to_full_map(points[index], map_rect), _world_to_full_map(points[index + 1], map_rect), color, thickness, true)


func _draw_landmark(map_rect: Rect2, world_position: Vector2, label_text: String, color: Color) -> void:
	var point := _world_to_full_map(world_position, map_rect)
	draw_circle(point, 4.0, color)
	draw_string(ThemeDB.fallback_font, point + Vector2(7.0, 4.0), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.WHITE)


func _draw_full_danny_marker(map_rect: Rect2) -> void:
	if not is_instance_valid(_target):
		return
	var position := _world_to_full_map(Vector2(_target.global_position.x, _target.global_position.z), map_rect)
	_draw_danny_arrow(position, _local_heading(), 12.0)
	draw_circle(position, 17.0, Color(1.0, 0.31, 0.19, 0.16))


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
	]), Color(1.0, 0.26, 0.18))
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


func _districts() -> Array[Dictionary]:
	return [
		{"center": Vector2(-4300, -1200), "size": Vector2(1450, 1400), "spacing": 110.0, "color": Color(0.35, 0.43, 0.31, 0.75)},
		{"center": Vector2(-3800, -3300), "size": Vector2(2100, 1200), "spacing": 120.0, "color": Color(0.35, 0.48, 0.34, 0.75)},
		{"center": Vector2(-2000, -3000), "size": Vector2(900, 650), "spacing": 90.0, "color": Color(0.25, 0.38, 0.26, 0.75)},
		{"center": Vector2(-1800, -500), "size": Vector2(1350, 1000), "spacing": 75.0, "color": Color(0.10, 0.27, 0.40, 0.82)},
		{"center": Vector2(0, 360), "size": Vector2(2160, 2160), "spacing": 120.0, "color": Color(0.43, 0.40, 0.32, 0.75)},
		{"center": Vector2(300, 3000), "size": Vector2(1600, 1450), "spacing": 130.0, "color": Color(0.46, 0.40, 0.32, 0.75)},
		{"center": Vector2(3700, 100), "size": Vector2(1750, 1950), "spacing": 250.0, "color": Color(0.39, 0.44, 0.35, 0.75)},
		{"center": Vector2(4500, -2100), "size": Vector2(1700, 1100), "spacing": 130.0, "color": Color(0.35, 0.44, 0.40, 0.75)},
		{"center": Vector2(3100, -3300), "size": Vector2(1300, 850), "spacing": 120.0, "color": Color(0.32, 0.43, 0.34, 0.75)}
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
