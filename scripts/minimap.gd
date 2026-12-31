extends Control

# Project Bombay City - compact GPS / minimap overlay.
# World coordinates: X east/west, Z north/south. Danny is tracked in real time.

@export var target_path: NodePath = NodePath("../../Danny")
@export var world_width: float = 12500.0
@export var world_depth: float = 10000.0

var _target: Node3D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_target = get_node_or_null(target_path) as Node3D
	queue_redraw()


func _process(_delta: float) -> void:
	if not is_instance_valid(_target):
		_target = get_node_or_null(target_path) as Node3D
	queue_redraw()


func _world_to_map(world_x: float, world_z: float, map_center: Vector2, map_radius: float) -> Vector2:
	var usable := map_radius * 2.0
	return map_center + Vector2(world_x / world_width * usable, world_z / world_depth * usable)


func _draw() -> void:
	var panel := Rect2(Vector2.ZERO, size)
	draw_style_box(_panel_style(), panel)
	var map_center := Vector2(size.x * 0.5, size.y * 0.56)
	var radius := minf(size.x, size.y) * 0.39
	draw_circle(map_center, radius + 3.0, Color(0.025, 0.045, 0.065, 0.96))
	draw_circle(map_center, radius, Color(0.12, 0.22, 0.19, 1.0))

	# District footprints: simplified, stable GPS overview of the planned city.
	_draw_zone(map_center, radius, Vector2(-4300, -1200), Vector2(1450, 1400), Color(0.27, 0.42, 0.31))
	_draw_zone(map_center, radius, Vector2(-3800, -3300), Vector2(2100, 1200), Color(0.31, 0.47, 0.34))
	_draw_zone(map_center, radius, Vector2(-2000, -3000), Vector2(900, 650), Color(0.22, 0.36, 0.25))
	_draw_zone(map_center, radius, Vector2(-1800, -500), Vector2(1350, 1000), Color(0.10, 0.29, 0.42))
	_draw_zone(map_center, radius, Vector2(0, 360), Vector2(2160, 2160), Color(0.42, 0.39, 0.31))
	_draw_zone(map_center, radius, Vector2(300, 3000), Vector2(1600, 1450), Color(0.48, 0.40, 0.29))
	_draw_zone(map_center, radius, Vector2(3700, 100), Vector2(1750, 1950), Color(0.40, 0.43, 0.34))
	_draw_zone(map_center, radius, Vector2(4500, -2100), Vector2(1700, 1100), Color(0.34, 0.43, 0.39))
	_draw_zone(map_center, radius, Vector2(3100, -3300), Vector2(1300, 850), Color(0.32, 0.45, 0.36))

	# Main connected road corridors.
	_draw_route(map_center, radius, PackedVector2Array([
		Vector2(-5000, -1200), Vector2(-3400, -3900), Vector2(100, -3800),
		Vector2(3000, -3300), Vector2(5200, -800), Vector2(3900, 2600),
		Vector2(500, 3900), Vector2(-2200, 1200), Vector2(-5000, -1200)
	]), Color(0.92, 0.83, 0.56), 2.4)
	_draw_route(map_center, radius, PackedVector2Array([
		Vector2(-5000, -900), Vector2(-2600, -500), Vector2(-850, -250), Vector2(150, -150)
	]), Color(0.88, 0.88, 0.78), 1.8)
	_draw_route(map_center, radius, PackedVector2Array([
		Vector2(850, 300), Vector2(1550, 250), Vector2(2350, 250), Vector2(3100, 180)
	]), Color(0.88, 0.88, 0.78), 1.8)
	_draw_route(map_center, radius, PackedVector2Array([
		Vector2(-300, 900), Vector2(350, 1650), Vector2(650, 2500), Vector2(100, 4300)
	]), Color(0.88, 0.88, 0.78), 1.8)

	# North marker and GPS title.
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(12, 19), "BOMBAY GPS", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.92, 0.96, 0.93))
	draw_string(font, Vector2(size.x - 20, 19), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)

	# Danny marker follows his actual world position and facing direction.
	if is_instance_valid(_target):
		var marker := _world_to_map(_target.global_position.x, _target.global_position.z, map_center, radius)
		var forward := -_target.global_transform.basis.z
		var heading := Vector2(forward.x, forward.z).normalized()
		var tip := marker + Vector2(heading.x, heading.y) * 9.0
		var side := Vector2(-heading.y, heading.x) * 5.0
		draw_colored_polygon(PackedVector2Array([tip, marker - heading * 6.0 + side, marker - heading * 6.0 - side]), Color(1.0, 0.30, 0.20))
		draw_circle(marker, 3.2, Color(1.0, 0.95, 0.78))
	else:
		draw_circle(map_center, 4.0, Color(1.0, 0.30, 0.20))


func _draw_zone(map_center: Vector2, radius: float, center: Vector2, footprint: Vector2, color: Color) -> void:
	var half := footprint * 0.5
	var corners := PackedVector2Array([
		_world_to_map(center.x - half.x, center.y - half.y, map_center, radius),
		_world_to_map(center.x + half.x, center.y - half.y, map_center, radius),
		_world_to_map(center.x + half.x, center.y + half.y, map_center, radius),
		_world_to_map(center.x - half.x, center.y + half.y, map_center, radius)
	])
	draw_colored_polygon(corners, color)


func _draw_route(map_center: Vector2, radius: float, points: PackedVector2Array, color: Color, thickness: float) -> void:
	for index in range(points.size() - 1):
		var start := _world_to_map(points[index].x, points[index].y, map_center, radius)
		var finish := _world_to_map(points[index + 1].x, points[index + 1].y, map_center, radius)
		draw_line(start, finish, color, thickness, true)


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.035, 0.05, 0.94)
	style.border_color = Color(0.30, 0.72, 0.68, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 5.0
	style.content_margin_right = 5.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 5.0
	return style
